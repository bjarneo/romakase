-- Lava Chicken
-- 16-bit pixel-art canvas (400x225) with wild rigid-body physics chaos.

local VW, VH = 400, 225
local GROUND_Y = 192
local world_width = 4400
local GOAL_X = 4250

local canvas
local world
local state = 'title'
local story = require('story')
local Wild,realms=require 'wild',require 'realms'
local wild,selection,records=nil,1,{}
local run
local checkpoint, bank, retries = 1, 0, 0
local page_time = 0
local t = 0
local score = 0
local best = 0
local combo = 0
local combo_t = 0
local chaos = 0
local rage_t = 0
local wrecked = 0
local total_props = 0
local hitstop = 0
local shake = 0
local cam_x = 0
local art = require('art')

local player = {}
local props = {}
local splinters = {}
local feathers = {}
local popups = {}
local rings = {}
local impacts = {}
local ground_bodies = {}
local audio = require('audio')
local prev_btn = {}
local active_pad = nil

-- ---------------------------------------------------------------------------
-- Particles, Feathers, Shockwaves, Floating Popups
-- ---------------------------------------------------------------------------
local function add_popup(x, y, text, col)
  popups[#popups + 1] = {x = x, y = y, vy = -28, text = text, col = col or {1, 0.9, 0.3}, life = 0.85, maxl = 0.85}
end

local function add_ring(x, y, max_r, col)
  rings[#rings + 1] = {x = x, y = y, r = 4, max_r = max_r, col = col or {1, 0.8, 0.25}}
end

local function spawn_feathers(x, y, n, pink_chance)
  for _ = 1, n do
    local a = math.random() * math.pi * 2
    local spd = 30 + math.random() * 90
    local is_pink = math.random() < (pink_chance or 0.3)
    feathers[#feathers + 1] = {
      x = x, y = y,
      vx = math.cos(a) * spd, vy = math.sin(a) * spd - 40,
      rot = math.random() * 6.28, vr = (math.random() - 0.5) * 10,
      col = is_pink and {1, 0.2, 0.65} or {0.98, 0.96, 0.9},
      life = 0.9 + math.random() * 0.7,
    }
  end
end

local function spawn_splinters(x, y, col, n, spd)
  if wild then n=math.min(math.ceil(n*.65),180-#splinters) end
  for _ = 1, n do
    local a = math.random() * math.pi * 2
    local v = (0.35 + math.random() * 0.85) * (spd or 180)
    splinters[#splinters + 1] = {
      x = x, y = y,
      vx = math.cos(a) * v, vy = math.sin(a) * v - 65,
      w = 2 + math.random(0, 4), h = 2 + math.random(0, 2),
      rot = math.random() * 6.28, vr = (math.random() - 0.5) * 18,
      col = col, life = 0.6 + math.random() * 0.6,
    }
  end
end

local function award(pts, x, y, label, col)
  local mult = (rage_t > 0) and 2 or 1
  combo = math.min(20, combo + 1)
  if combo > 1 and combo % 4 == 0 then
    audio.play('combo', 2 ^ ((combo/4-3) / 6))
  end
  combo_t = 2.6
  local total = pts * mult + (combo > 2 and combo * 10 or 0)
  score = score + total
  if not run and not wild and score > best then
    best = score
    pcall(love.filesystem.write, "best.txt", tostring(best))
  end
  if rage_t <= 0 then
    chaos = math.min(100, chaos + 9)
    if chaos >= 100 then
      rage_t = 6.0
      chaos = 0
      shake = math.max(shake, 8)
      add_ring(player.body:getX(), player.body:getY(), 80, {1, 0.2, 0.65})
      add_popup(player.body:getX(), player.body:getY() - 22, wild and 'PHOENIX RAGE!' or 'PUNK RAGE!', {1, 0.2, 0.65})
      audio.play('rage', 1.0)
    end
  end
  add_popup(x, y - 6, label or ("+" .. total), col)
end

-- ---------------------------------------------------------------------------
-- Wild Box2D Props & Chain-Reaction Explosions
-- ---------------------------------------------------------------------------
local explode_at -- forward declaration

local function add_prop(kind, x, y, w, h)
  -- Anchor the coop so barrel blasts cannot throw it outside the level.
  local body = love.physics.newBody(world, x, y, kind == 'trophy' and 'static' or 'dynamic')
  local shape = kind == 'tire' and love.physics.newCircleShape(w / 2) or love.physics.newRectangleShape(w, h)
  local density = 1.0
  local rest = 0.25
  local hp = 1
  if kind == "crate" then density, rest, hp = 0.9, 0.25, 1
  elseif kind == "hay" then density, rest, hp = 0.55, 0.4, 1
  elseif kind == "barrel" then density, rest, hp = 1.3, 0.3, 1
  elseif kind == "glass" then density, rest, hp = 0.6, 0.1, 1
  elseif kind == "tire" then density, rest, hp = 1.8, 0.95, 999
  elseif kind == "milk" then density, rest, hp = 0.5, 0.35, 1
  elseif kind == "farmer" then density, rest, hp = 1.1, 0.45, 2
  elseif kind == "trophy" then density, rest, hp = 2.0, 0.3, 1
  end
  local fix = love.physics.newFixture(body, shape, density)
  fix:setRestitution(rest)
  fix:setFriction(kind == "tire" and 0.9 or 0.55)
  local p = {
    kind = kind, body = body, shape = shape, fix = fix,
    w = w, h = h, hp = hp, dead = false, dir = -1,
    hit_cd = 0, walk_t = math.random() * 6,
  }
  fix:setUserData(p)
  props[#props + 1] = p
  if kind ~= "tire" then total_props = total_props + 1 end
  return p
end

local function wreck_prop(p)
  if p.dead or p.kind == "tire" then return end
  p.dead = true
  wrecked = wrecked + 1
  local px, py = p.body:getX(), p.body:getY()
  if p.kind == "barrel" then
    explode_at(px, py, 95, 420)
    award(150, px, py, "BOOM!", {1, 0.45, 0.15})
  elseif p.kind == "glass" then
    spawn_splinters(px, py, {0.72, 0.95, 1}, 14, 210)
    audio.play('glass')
    award(80, px, py, "SHATTER!", {0.7, 0.95, 1})
  elseif p.kind == "farmer" then
    spawn_splinters(px, py, {0.95, 0.78, 0.3}, 12, 220)
    spawn_feathers(px, py, 6, 0.5)
    audio.play('bok', 0.75)
    award(200, px, py, "PUNTED!", {1, 0.35, 0.7})
  elseif p.kind == "trophy" then
    explode_at(px, py, 140, 520)
    award(1000, px, py, "COOP WRECKED!", {1, 0.9, 0.2})
    state = "win"
    audio.finish()
  elseif p.kind == "hay" then
    spawn_splinters(px, py, {0.95, 0.8, 0.28}, 12, 175)
    audio.play('wood', 1.2)
    award(60, px, py, "HAY!", {1, 0.85, 0.3})
  elseif p.kind == "milk" then
    spawn_splinters(px, py, {0.96, 0.98, 1}, 10, 160)
    audio.play('glass', 1.3)
    award(75, px, py, "SPLASH!", {0.95, 0.98, 1})
  else
    spawn_splinters(px, py, {0.78, 0.52, 0.26}, 12, 190)
    audio.play('wood')
    award(70, px, py, "SMASH!", {1, 0.8, 0.35})
  end
  p.body:destroy()
end

explode_at = function(x, y, radius, force)
  if wild then wild:blast(x,y,radius) end
  shake = math.max(shake, 10)
  hitstop = math.max(hitstop, 0.035)
  add_ring(x, y, radius, {1, 0.45, 0.15})
  add_ring(x, y, radius * 0.6, {1, 0.95, 0.4})
  spawn_splinters(x, y, {1, 0.4, 0.1}, 18, 280)
  spawn_splinters(x, y, {1, 0.9, 0.3}, 12, 220)
  audio.play('boom')

  local chain = {}
  for _, p in ipairs(props) do
    if not p.dead and p.kind ~= 'trophy' and not p.body:isDestroyed() then
      local px, py = p.body:getX(), p.body:getY()
      local dx, dy = px - x, py - y
      local dist = math.sqrt(dx * dx + dy * dy)
      if dist < radius and dist > 0.1 then
        local falloff = 1 - (dist / radius)
        local nx, ny = dx / dist, (dy / dist) - 0.55
        p.body:applyLinearImpulse(nx * force * falloff, ny * force * falloff)
        p.body:applyAngularImpulse((math.random() - 0.5) * 350 * falloff)
        if p.kind == "barrel" and dist < radius * 0.85 then
          chain[#chain + 1] = p
        elseif dist < radius * 0.55 and p.kind ~= "tire" then
          chain[#chain + 1] = p
        end
      end
    end
  end
  for _, p in ipairs(chain) do
    wreck_prop(p)
  end
end

-- ---------------------------------------------------------------------------
-- Level Builder: 4 escalating chaotic farm-punk zones
-- ---------------------------------------------------------------------------
local function add_static_box(x, y, w, h, kind)
  local body = love.physics.newBody(world, x + w / 2, y + h / 2, "static")
  local shape = love.physics.newRectangleShape(w, h)
  local fix = love.physics.newFixture(body, shape)
  fix:setFriction(0.7)
  fix:setUserData({kind = kind or 'ground', top = y})
  ground_bodies[#ground_bodies + 1] = {body = body, x = x, y = y, w = w, h = h, kind = kind or "ground"}
end

local function add_crate_tower(x, cols, rows, with_barrel)
  for r = 0, rows - 1 do
    for c = 0, cols - 1 do
      local kind = "crate"
      if with_barrel and r == 0 and c == math.floor(cols / 2) then kind = "barrel"
      elseif r == rows - 1 and (c % 2 == 0) then kind = "hay" end
      add_prop(kind, x + c * 19, GROUND_Y - 10 - r * 19, 17, 17)
    end
  end
end

local function build_arcade()
  add_static_box(520, GROUND_Y - 56, 110, 12, "ledge")
  add_static_box(1140, GROUND_Y - 64, 130, 12, "ledge")
  add_static_box(1760, GROUND_Y - 54, 100, 12, "ledge")
  add_static_box(1920, GROUND_Y - 96, 120, 12, "ledge")
  add_static_box(2620, GROUND_Y - 60, 140, 12, "ledge")
  add_static_box(3320, GROUND_Y - 66, 130, 12, "ledge")

  -- ZONE 1: Morning Farmyard (x = 240 .. 1100)
  add_prop("milk", 240, GROUND_Y - 8, 10, 14)
  add_prop("milk", 254, GROUND_Y - 8, 10, 14)
  add_crate_tower(330, 2, 3, false)
  add_prop("tire", 470, GROUND_Y - 12, 22, 22)
  add_prop("barrel", 560, GROUND_Y - 68, 16, 18)
  add_prop("crate", 590, GROUND_Y - 68, 16, 16)
  add_prop("farmer", 690, GROUND_Y - 14, 14, 24)
  add_crate_tower(790, 3, 4, true)
  add_prop("hay", 930, GROUND_Y - 10, 22, 16)
  add_prop("hay", 954, GROUND_Y - 10, 22, 16)
  add_prop("hay", 942, GROUND_Y - 28, 22, 16)

  -- ZONE 2: Barn Alley (x = 1100 .. 2200)
  add_prop("barrel", 1180, GROUND_Y - 76, 16, 18)
  add_prop("milk", 1210, GROUND_Y - 76, 10, 14)
  add_prop("milk", 1226, GROUND_Y - 76, 10, 14)
  add_crate_tower(1320, 3, 5, true)
  add_prop("farmer", 1470, GROUND_Y - 14, 14, 24)
  add_prop("tire", 1600, GROUND_Y - 12, 22, 22)
  add_prop("barrel", 1680, GROUND_Y - 10, 16, 18)
  add_prop("barrel", 1702, GROUND_Y - 10, 16, 18)
  add_crate_tower(1810, 2, 3, false)
  add_prop("crate", 1960, GROUND_Y - 110, 17, 17)
  add_prop("barrel", 1980, GROUND_Y - 110, 16, 18)
  add_prop("farmer", 2060, GROUND_Y - 14, 14, 24)

  -- ZONE 3: Greenhouse Ridge (x = 2200 .. 3400)
  for i = 0, 3 do
    add_prop("glass", 2260 + i * 24, GROUND_Y - 16, 10, 30)
    add_prop("glass", 2260 + i * 24, GROUND_Y - 48, 10, 30)
  end
  add_prop("barrel", 2400, GROUND_Y - 10, 16, 18)
  add_crate_tower(2470, 3, 4, true)
  add_prop("tire", 2580, GROUND_Y - 12, 22, 22)
  add_prop("glass", 2680, GROUND_Y - 76, 10, 28)
  add_prop("barrel", 2710, GROUND_Y - 76, 16, 18)
  add_prop("farmer", 2820, GROUND_Y - 14, 14, 24)
  -- Domino cider barrel chain!
  for i = 0, 4 do
    add_prop("barrel", 2940 + i * 44, GROUND_Y - 10, 16, 18)
    add_prop("crate", 2940 + i * 44, GROUND_Y - 30, 16, 16)
  end
  add_prop("farmer", 3240, GROUND_Y - 14, 14, 24)
  add_prop("glass", 3370, GROUND_Y - 82, 10, 28)
  add_prop("barrel", 3395, GROUND_Y - 82, 16, 18)

  -- ZONE 4: Mayor's Golden Coop Monument (x = 3600 .. 4160)
  add_crate_tower(3620, 4, 5, true)
  add_prop("farmer", 3780, GROUND_Y - 14, 14, 24)
  add_prop("tire", 3880, GROUND_Y - 12, 22, 22)
  add_prop("barrel", 4040, GROUND_Y - 10, 16, 18)
  add_prop("barrel", 4064, GROUND_Y - 10, 16, 18)
  add_crate_tower(4090, 3, 4, true)
  add_prop("trophy", GOAL_X, GROUND_Y - 13, 26, 26)
end

local function build_world()
  if world then world:destroy() end
  love.physics.setMeter(32)
  world = love.physics.newWorld(0, 680, true)
  world_width = wild and wild.width or run and run.level.width or 4400
  props, splinters, feathers, popups, rings, ground_bodies = {}, {}, {}, {}, {}, {}
  score, combo, combo_t, chaos, rage_t, wrecked, total_props = run and bank or 0, 0, 0, 0, 0, 0, 0
  hitstop, shake = 0, 0
  add_static_box(-40, GROUND_Y, world_width + 120, 80, 'ground')
  add_static_box(-30, -200, 30, 420, 'wall')
  add_static_box(world_width, -200, 40, 420, 'wall')
  if wild then
    wild:build(add_static_box,add_crate_tower,add_prop)
  elseif run then
    story.build(run, add_static_box, add_crate_tower, add_prop)
  else
    build_arcade()
  end

  -- Player: Punk Naughty Chicken
  local pbody = love.physics.newBody(world, 90, GROUND_Y - 24, "dynamic")
  pbody:setFixedRotation(true)
  local pshape = love.physics.newCircleShape(9)
  local pfix = love.physics.newFixture(pbody, pshape, 1.5)
  pfix:setFriction(0.15)
  pfix:setRestitution(0.05)
  pfix:setUserData({kind = "player"})

  player = {
    body = pbody, fix = pfix,
    facing = 1, on_ground = false, coyote = 0,
    dash_t = 0, dash_cd = 0, slam = false,
    flap_cd = 0, anim = 0, sqx = 1, sqy = 1,
  }

  -- Keep the impact velocity. Box2D locks the world until the step ends.
  impacts = {}
  local function pass_ledge(a,b)
    if not run and not wild then return false end
    local other = a == player.fix and b or b == player.fix and a
    if not other or other:getUserData().kind ~= 'ledge' then return false end
    local _, vy = player.body:getLinearVelocity()
    return vy < 0 or player.body:getY()+8 > other:getUserData().top
  end
  world:setCallbacks(function(a, b)
    if pass_ledge(a,b) then return end
    local ua, ub = a:getUserData(), b:getUserData()
    if not ua or not ub then return end
    if ub.kind == 'player' then a,b,ua,ub = b,a,ub,ua end
    local vx, vy = a:getBody():getLinearVelocity()
    if ua.kind == 'player' then
      impacts[#impacts+1] = {target=ub, vx=vx, vy=vy}
    else
      local bx, by = b:getBody():getLinearVelocity()
      if (vx-bx)^2 + (vy-by)^2 > 210^2 then
        for _, prop in ipairs({ua, ub}) do
          if prop.kind == 'barrel' or prop.kind == 'glass' or prop.kind == 'milk' then
            impacts[#impacts+1] = {target=prop}
          end
        end
      end
    end
  end, nil, function(a,b,contact)
    if pass_ledge(a,b) then contact:setEnabled(false) end
  end)
  cam_x = 0
end

local function handle_player_hit(other, vx, vy)
  if other.kind == 'wall' or other.dead then return end
  if other.kind == "ground" or other.kind == "ledge" then
    if player.slam then
      player.slam = false
      player.sqx, player.sqy = 1.55, 0.55
      local powered=wild and rage_t>0
      explode_at(player.body:getX(), player.body:getY() + 8, powered and 132 or 92, powered and 490 or 340)
      if wild then
        player.dash_cd=0
        for d=-1,1,2 do wild:fire(player.body:getX(),181,d*300,0,true,true) end
      end
    end
    return
  end
  if other.kind == "tire" then
    player.body:setLinearVelocity(vx * 1.1, -360)
    player.slam = false
    player.sqx, player.sqy = 0.65, 1.45
    shake = math.max(shake, 4)
    audio.play('boing')
    add_popup(other.body:getX(), other.body:getY() - 14, "BOING!", {0.4, 1, 0.6})
    return
  end
  local speed = math.sqrt(vx * vx + vy * vy)
  if other.kind == 'trophy' or player.dash_t > 0 or player.slam or rage_t > 0 or speed > 210 then
    if other.kind == "farmer" and other.hp > 1 and rage_t <= 0 and not player.slam then
      other.hp = other.hp - 1
      other.body:applyLinearImpulse(player.facing * 260, -240)
      other.body:applyAngularImpulse(player.facing * 180)
      shake = math.max(shake, 5)
      audio.play('bok', 1.2)
      add_popup(other.body:getX(), other.body:getY() - 14, "BOK!", {1, 0.3, 0.7})
    else
      wreck_prop(other)
      hitstop = math.max(hitstop, 0.025)
      shake = math.max(shake, 5)
      if player.slam then
        player.body:setLinearVelocity(vx, -200)
        player.slam = false
      end
    end
  else
    -- Even casual bumps nudge props wildly!
    other.body:applyLinearImpulse(vx * 0.65, -45)
  end
end

local function step_world(dt)
  world:update(dt)
  for i, hit in ipairs(impacts) do
    if hit.vx then
      handle_player_hit(hit.target, hit.vx, hit.vy)
    else
      wreck_prop(hit.target)
    end
    impacts[i] = nil
  end
end

-- ---------------------------------------------------------------------------
-- Unified Gamepad + Keyboard Input
-- ---------------------------------------------------------------------------
local function is_down(act)
  local pad = active_pad
  if act == "left" then
    return love.keyboard.isDown("left", "a") or (pad and (pad:isGamepadDown("dpleft") or pad:getGamepadAxis("leftx") < -0.35))
  elseif act == "right" then
    return love.keyboard.isDown("right", "d") or (pad and (pad:isGamepadDown("dpright") or pad:getGamepadAxis("leftx") > 0.35))
  elseif act == "down" then
    return love.keyboard.isDown("down") or (pad and (pad:isGamepadDown("dpdown") or pad:getGamepadAxis("lefty") > 0.45))
  elseif act == "jump" then
    return love.keyboard.isDown("z", "space", "up", "w") or (pad and (pad:isGamepadDown("a") or pad:isGamepadDown("dpup")))
  elseif act == "dash" then
    return love.keyboard.isDown("x", "lshift") or (pad and (pad:isGamepadDown("b") or pad:isGamepadDown("rightshoulder")))
  elseif act == "slam" then
    if wild then return love.keyboard.isDown('s') or (pad and pad:isGamepadDown('x')) end
    return love.keyboard.isDown("s", "c") or (pad and (pad:isGamepadDown("x") or pad:isGamepadDown("y")))
  elseif act == 'roar' then
    return love.keyboard.isDown('c') or (pad and pad:isGamepadDown('y'))
  elseif act == 'accept' then
    return love.keyboard.isDown('return')
  elseif act == 'pause' then
    local mod = pad and (pad:isGamepadDown("back") or pad:isGamepadDown("guide"))
    return love.keyboard.isDown('p') or (pad and (pad:isGamepadDown('leftshoulder') or (not mod and pad:isGamepadDown('start'))))
  elseif act == "quit_combo" then
    local kb = love.keyboard.isDown("rshift") and love.keyboard.isDown("return")
    local gp = pad and (pad:isGamepadDown("back") or pad:isGamepadDown("guide")) and pad:isGamepadDown("start")
    return kb or gp or love.keyboard.isDown("escape")
  end
  return false
end

local function just_pressed(act)
  local now = is_down(act)
  local prev = prev_btn[act] or false
  prev_btn[act] = now
  return now and not prev
end

-- ---------------------------------------------------------------------------
-- LÖVE Lifecycle
-- ---------------------------------------------------------------------------
function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")
  canvas = love.graphics.newCanvas(VW, VH)
  local saved = love.filesystem.read("best.txt")
  if saved then best = tonumber(saved) or 0 end
  for value in (love.filesystem.read('worlds.txt') or ''):gmatch('%d+') do
    records[#records+1]=tonumber(value)
  end
  for i=1,#Wild.maps do records[i]=records[i] or 0 end
  audio.load()
  art.load()
  for _, pad in ipairs(love.joystick.getJoysticks()) do
    if pad:isGamepad() then active_pad = pad break end
  end
  local data = love.filesystem.read('chapter.txt') or ''
  local chapter, points, attempts = data:match('^([2-4]) (%d+) (%d+)$')
  if chapter then checkpoint, bank, retries = tonumber(chapter), tonumber(points), tonumber(attempts) end
end

function love.joystickadded(j)
  if j:isGamepad() then active_pad = j end
end

function love.joystickremoved(j)
  if active_pad ~= j then return end
  active_pad = nil
  for _, pad in ipairs(love.joystick.getJoysticks()) do
    if pad ~= j and pad:isGamepad() then active_pad = pad break end
  end
end

local function title()
  wild,run, state, cam_x, shake = nil,nil, 'title', 0, 0
  audio.start(false,true)
end

local function show_page()
  page_time, state, cam_x, shake = 0, 'scene', 0, 0
  audio.scene(run.level.pages[run.page][5])
end

local function start_level()
  build_world()
  state='play'
  audio.start(wild and selection%2==1 or run and run.index == 4)
end

local function start_wild()
  wild=Wild.new(selection,{award=award,chips=spawn_splinters,popup=add_popup,ring=add_ring,impact=explode_at})
  start_level()
end

local function advance()
  bank = score
  run = story.new(run.index+1)
  if run.index <= 4 then
    checkpoint = run.index
    love.filesystem.write('chapter.txt', table.concat({checkpoint,bank,retries},' '))
  end
  show_page()
end

local function smash_target(x,y,text)
  explode_at(x,y,72,245)
  award(500,x,y,text)
  spawn_feathers(x,y,12,.4)
  audio.play('combo',1.35)
end

function love.update(dt)
  dt = math.min(dt, 1 / 30)
  t = t + dt
  if is_down("quit_combo") then love.event.quit() return end

  local p_jump = just_pressed("jump")
  local p_dash = just_pressed("dash")
  local p_slam = just_pressed("slam")
  local p_roar = just_pressed('roar')
  local accept = just_pressed('accept')
  local pause = just_pressed('pause')
  local p_down = just_pressed('down')
  local left,right=just_pressed('left'),just_pressed('right')

  if state == "title" then
    cam_x = cam_x + 15 * dt
    if left or right then
      selection=(selection-1+(left and -1 or 1))%#Wild.maps+1
      audio.play('tap')
    elseif p_jump or accept then
      start_wild()
    elseif p_dash then
      run = story.new(checkpoint)
      show_page()
    elseif p_slam then
      start_level()
    end
    return
  end

  if state == 'scene' then
    page_time = page_time+dt
    if page_time > .16 and (p_jump or accept or p_dash) then
      if not p_dash and run.page < #run.level.pages then
        run.page = run.page+1
        show_page()
      elseif run.index == 5 then
        state='ending'
        checkpoint, bank = 1,0
        love.filesystem.remove('chapter.txt')
        audio.finish()
      else
        start_level()
      end
    end
    return
  end

  if state == 'ending' then
    if p_jump or p_dash or accept then retries=0; title() end
    return
  end

  if state=='worldclear' then
    if p_dash then title()
    elseif p_jump or accept then selection=selection%#Wild.maps+1 start_wild() end
    return
  end

  if state == 'failed' or state == 'paused' then
    if p_dash then title()
    elseif p_jump or accept or pause then
      if state=='failed' then
        if wild then start_wild() return end
        retries=retries+1
        run=story.new(checkpoint)
        start_level()
      else state='play' end
    end
    return
  elseif state == 'play' and pause then
    state='paused'
    return
  end

  if state == "win" then
    if math.random() < 0.12 then
      spawn_feathers(cam_x + math.random(40, VW - 40), math.random(20, 120), 4, 0.5)
    end
    if p_dash then title(); return end
    if p_jump or accept then start_level(); return end
  end

  if wild then
    if p_roar then player.roarQueued=true end
    if p_dash then player.dashBuffer=.13 end
    if p_jump then player.jumpQueued=true end
    if p_slam or p_down then player.slamQueued=true end
  end
  if hitstop > 0 then
    hitstop = hitstop - dt
    return
  end

  if shake > 0 then shake = math.max(0, shake - 28 * dt) end
  if combo_t > 0 then
    combo_t = combo_t - dt
    if combo_t <= 0 then combo = 0 end
  end
  if rage_t > 0 then rage_t = math.max(0, rage_t - dt) end

  if state == "play" then
    if wild then
      p_roar,p_jump,p_slam=player.roarQueued,player.jumpQueued,player.slamQueued
      player.roarQueued,player.jumpQueued,player.slamQueued=nil,nil,nil
      player.dashBuffer=math.max(0,(player.dashBuffer or 0)-dt)
    end
    audio.update(dt, rage_t > 0 or wild and wild.form~=nil)
    local px, py = player.body:getX(), player.body:getY()
    local vx, vy = player.body:getLinearVelocity()

    -- Ground detection via vertical velocity & contact check
    player.on_ground = false
    for _, c in ipairs(player.body:getContacts()) do
      if c:isTouching() and c:isEnabled() then
        local nx, ny = c:getNormal()
        local fa, fb = c:getFixtures()
        local mul = (fa == player.fix) and -1 or 1
        if ny * mul < -0.45 then player.on_ground = true end
      end
    end
    if player.on_ground then player.coyote = 0.11 else player.coyote = math.max(0, player.coyote - dt) end

    -- Movement
    local move = (is_down("right") and 1 or 0) - (is_down("left") and 1 or 0)
    local max_spd = (rage_t > 0) and 250 or 185
    if wild and wild.form==2 then max_spd=265 end
    if player.dash_t > 0 then
      player.dash_t = player.dash_t - dt
      local speed=wild and rage_t>0 and 455 or 380
      player.body:setLinearVelocity(player.facing * speed, wild and vy<0 and vy or vy*.25)
      if math.random() < 0.65 then spawn_feathers(px - player.facing * 8, py, 1, 0.7) end
    else
      if move ~= 0 then
        player.facing = move
        local target_vx = move * max_spd
        vx = vx + (target_vx - vx) * math.min(1, dt * 13)
        player.anim = player.anim + dt * 14
      else
        vx = vx * math.max(0, 1 - dt * 10)
      end
      player.body:setLinearVelocity(vx, vy)
    end
    if player.dash_cd > 0 then player.dash_cd = player.dash_cd - dt end
    if player.flap_cd > 0 then player.flap_cd = player.flap_cd - dt end

    -- Jump & Wild Flutter-Flap!
    if p_jump then
      if player.on_ground or player.coyote > 0 then
        player.body:setLinearVelocity(vx, (rage_t > 0) and -310 or -285)
        player.coyote = 0
        player.slam = false
        player.sqx, player.sqy = 0.72, 1.35
        spawn_feathers(px, py + 6, 4, 0.35)
        audio.play('bok', 1.15)
      elseif player.flap_cd <= 0 then
        player.body:setLinearVelocity(vx, math.min(vy, wild and wild.form==3 and -222 or -145))
        player.flap_cd = 0.16
        player.slam = false
        player.sqx, player.sqy = 1.25, 0.8
        spawn_feathers(px, py + 4, 3, 0.5)
        audio.play('flap')
      end
    end

    -- Punk Dash-Ram!
    local chain=wild and (player.dashBuffer>0 or is_down('dash') and not player.slam) and player.dash_t<=0
    local startedDash=(p_dash or chain) and player.dash_cd<=0
    if startedDash then
      player.dashBuffer=0
      player.dash_t = 0.2
      player.dash_cd = wild and (rage_t>0 and .31 or .38) or .42
      player.slam = false
      player.sqx, player.sqy = 1.45, 0.68
      shake = math.max(shake, 3)
      spawn_feathers(px, py, 6, 0.8)
      add_ring(px, py, 24, {1, 0.2, 0.65})
      audio.play('dash')
    end

    -- Egg-Bomb Ground Slam!
    if (p_slam or p_down) and not player.on_ground and not player.slam then
      player.slam = true
      player.dash_t = 0
      player.body:setLinearVelocity(vx * 0.2, 460)
      player.sqx, player.sqy = 0.65, 1.5
      audio.play('slam')
    end

    -- Squash/stretch recovery
    player.sqx = player.sqx + (1 - player.sqx) * math.min(1, dt * 12)
    player.sqy = player.sqy + (1 - player.sqy) * math.min(1, dt * 12)

    -- Update farmers patrolling
    for _, p in ipairs(props) do
      if not p.dead and p.kind == "farmer" and not p.body:isDestroyed() then
        p.walk_t = p.walk_t + dt
        local fvx, fvy = p.body:getLinearVelocity()
        if math.abs(fvy) < 10 and math.abs(p.body:getAngle()) < 0.3 then
          local dir = math.sin(p.walk_t * 1.3) >= 0 and 1 or -1
          p.body:setLinearVelocity(dir * 38, fvy)
        end
      end
    end

    local slamming = player.slam
    step_world(dt)
    if player.body:getY() < 54 then
      player.body:setY(54)
      player.body:setLinearVelocity(player.body:getLinearVelocity(), 0)
    end

    if wild then
      local hadRevive=wild.revive
      local result=wild:update(player,dt,slamming,rage_t>0,startedDash,p_roar)
      if hadRevive and not wild.revive then rage_t,chaos=6,0 end
      if result=='failed' then
        state,shake='failed',0
        audio.scene()
        return
      elseif result=='clear' then
        records[selection]=math.max(records[selection],score)
        love.filesystem.write('worlds.txt',table.concat(records,' '))
        state,shake='worldclear',0
        audio.finish()
        return
      end
    elseif run then
      local result = story.update(run,player,dt,player.dash_t>0,slamming,smash_target)
      if run.health <= 0 then
        state='failed'
        shake=0
        audio.scene()
        return
      elseif result=='clear' then
        advance()
        return
      end
    end
    -- Smooth lookahead camera
    local look = player.facing == 1 and 125 or 275
    local target_cx = math.max(0, math.min(world_width - VW, player.body:getX() - look))
    cam_x = cam_x + (target_cx - cam_x) * math.min(1, dt * 7)
  end

  -- Update visual effects
  for i = #splinters, 1, -1 do
    local s = splinters[i]
    s.vy = s.vy + 460 * dt
    s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt
    s.rot = s.rot + s.vr * dt
    s.life = s.life - dt
    if s.life <= 0 then table.remove(splinters, i) end
  end
  for i = #feathers, 1, -1 do
    local f = feathers[i]
    f.vy = math.min(48, f.vy + 140 * dt)
    f.vx = f.vx * (1 - 2.5 * dt) + math.sin(t * 7 + f.rot) * 18 * dt
    f.x, f.y = f.x + f.vx * dt, f.y + f.vy * dt
    f.rot = f.rot + f.vr * dt
    f.life = f.life - dt
    if f.life <= 0 then table.remove(feathers, i) end
  end
  for i = #rings, 1, -1 do
    local r = rings[i]
    r.r = r.r + 240 * dt
    if r.r >= r.max_r then table.remove(rings, i) end
  end
  for i = #popups, 1, -1 do
    local p = popups[i]
    p.y = p.y + p.vy * dt
    p.life = p.life - dt
    if p.life <= 0 then table.remove(popups, i) end
  end
end

function love.draw()
  local g = love.graphics
  g.setCanvas(canvas)
  local sx = math.floor((math.random() - 0.5) * shake + 0.5)
  local sy = math.floor((math.random() - 0.5) * shake + 0.5)
  if wild or state=='title' then
    local map=wild and wild:realm() or selection
    realms.scene(map,cam_x,wild and wild.time or t,sx,sy,wild and wild.titan,wild and player.body:getX())
  else art.landscape(cam_x, t, sx, sy, run and run.index) end
  if state == 'title' then
    realms.title(selection,t,active_pad,checkpoint,best,records)
  elseif state == 'scene' then
    art.scene(run,page_time,active_pad)
  elseif state == 'ending' then
    art.ending(t,score,retries,active_pad)
  else
    g.push()
    g.translate(-math.floor(cam_x) + sx, sy)
    for _, ledge in ipairs(ground_bodies) do
      if ledge.kind == 'ledge' and ledge.x+ledge.w>cam_x-8 and ledge.x<cam_x+VW+8 then
        if wild then realms.ledge(ledge,wild:realm()) else art.ledge(ledge) end
      end
    end
    for _, prop in ipairs(props) do
      if not prop.dead and math.abs(prop.body:getX() - cam_x - VW / 2) < VW / 2 + 40 then
        art.prop(prop, t)
      end
    end
    if run then art.mission(run,player) end
    if wild then realms.actors(wild,cam_x) end
    art.effects(splinters, feathers, rings)
    local immune=wild and wild.immune or run and run.immune or 0
    if wild or math.floor(immune*12)%2 == 0 then art.hero(player,wild and wild.time or t,rage_t,wild) end
    art.popups(popups,wild and player)
    g.pop()
    art.hud(score, combo, chaos, rage_t, wrecked, total_props, run,wild)
    if wild then realms.hud(wild,player,active_pad) end
    if state=='worldclear' then realms.clear(wild,score,active_pad) end
    if state == 'win' then art.win(score, wrecked, total_props, active_pad) end
    if state == 'paused' or state == 'failed' then art.menu(state,active_pad,wild) end
  end
  g.setCanvas()
  local ww, wh = g.getDimensions()
  local scale = math.min(ww / VW, wh / VH)
  g.setColor(1, 1, 1)
  g.draw(canvas, math.floor((ww - VW * scale) / 2), math.floor((wh - VH * scale) / 2), 0, scale, scale)
end
