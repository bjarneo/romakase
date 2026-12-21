-- Run from the repository root with: luajit scripts/test-hyper-zero.lua
package.path = 'games/hyper-zero/?.lua;' .. package.path

local tracks = require('tracks')
local crafts = require('crafts')
local Engine = require('engine')

assert(#tracks.maps == 10, 'Expected exactly 10 maps')
assert(#crafts.list == 4, 'Expected 4 playable hovercrafts')
assert(#Engine.BOT_ROSTER == 15, 'Expected 15 named AI racing bots')

-- 1) Verify all 10 maps build valid closed circuits with exact vertical loop closure
for id = 1, 10 do
  local map = tracks.get(id)
  assert(map.id == id and map.name and map.palette and map.music, 'Invalid map metadata for map ' .. id)
  local segs = tracks.buildCircuit(id)
  assert(#segs >= 250, map.name .. ' circuit too short')
  assert(math.abs(segs[#segs].y2) < 1e-3, map.name .. ' circuit failed vertical loop closure: ' .. tostring(segs[#segs].y2))
  local hasBoost, hasRecharge, hasJump = false, false, false
  for _, s in ipairs(segs) do
    for _, pad in ipairs(s.pads) do
      if pad.kind == 'boost' then hasBoost = true end
      if pad.kind == 'recharge' then hasRecharge = true end
      if pad.kind == 'jump' then hasJump = true end
    end
  end
  assert(hasBoost and hasRecharge and hasJump, map.name .. ' must include boost, recharge and jump pads')
end

-- 2) Verify F-Zero physics across 60, 120, and 144 FPS
for _, fps in ipairs({ 60, 120, 144 }) do
  local dt = 1 / fps
  local eng = Engine.new({ mode = 'race', mapId = 1, craftId = 1, seed = 42 })
  eng.countdown = 0
  for _ = 1, fps * 2 do
    eng:update(dt, { gas = true, steer = 0 })
  end
  assert(eng.player.speed > eng.craft.topSpeed * 0.85, 'Failed to accelerate at ' .. fps .. ' FPS')

  local preBoostSpeed = eng.player.speed
  local preEnergy = eng.player.energy
  for _ = 1, math.floor(fps * 0.6) do
    eng:update(dt, { gas = true, boost = true, steer = 0 })
  end
  assert(eng.player.speed > preBoostSpeed + 1800, 'Turbo boost did not increase speed at ' .. fps .. ' FPS')
  assert(eng.player.energy < preEnergy, 'Turbo boost must consume shield energy')
end

-- 3) Verify hover-drift charge -> mini-turbo release + energy bonus
do
  local eng = Engine.new({ mode = 'race', mapId = 3, craftId = 4, seed = 7 })
  eng.countdown = 0
  eng.player.speed = eng.craft.topSpeed
  eng.player.x = -0.8
  eng.player.energy = 60
  eng.player.invuln = 2.0
  for _ = 1, 40 do
    eng:update(1 / 60, { gas = true, steer = 0.5, drift = true })
  end
  assert(eng.player.drifting and eng.player.driftCharge >= 0.55, 'Drift failed to charge')
  eng:update(1 / 60, { gas = true, steer = 0, drift = false })
  assert(eng.player.miniTurbo > 0.5, 'Releasing charged drift must grant mini-turbo')
  assert(eng.player.energy > 60, 'Drift mini-turbo must restore small energy')
end

-- 4) Verify airborne jump physics and landing
do
  local eng = Engine.new({ mode = 'race', mapId = 9, craftId = 2, seed = 9 })
  eng.countdown = 0
  eng.player.speed = eng.craft.topSpeed
  eng.player.vz = 950
  eng:update(1 / 60, { gas = true })
  assert(eng.player.alt > 0, 'Hovercraft did not lift airborne')
  for _ = 1, 120 do
    eng:update(1 / 60, { gas = true })
  end
  assert(eng.player.alt == 0, 'Hovercraft did not land cleanly')
end

-- 5) Verify combat against named AI bots for all 4 craft weapons + Overdrive missiles + Side-Bash
for craftId = 1, 4 do
  local eng = Engine.new({ mode = 'race', mapId = 1, craftId = craftId, seed = 100 + craftId })
  eng.countdown = 0
  eng.player.speed = eng.craft.topSpeed
  local bot = eng.enemies[1]
  assert(bot.callsign and #bot.callsign > 0, 'AI bot missing callsign')
  bot.x = 0
  bot.z = eng.player.z + 1800
  bot.hp = 35
  eng.player.energy = 60
  local killed = false
  for _ = 1, 80 do
    eng:update(1 / 60, { gas = true, fire = true, steer = 0 })
    if eng.kills > 0 then killed = true; break end
  end
  assert(killed, 'Craft ' .. craftId .. ' failed to destroy targeted AI bot')
  assert(eng.player.energy > 60, 'Destroying a bot must restore shield energy')
  assert(#eng.orbs > 0, 'Destroying a bot must drop an energy orb')
end

-- Verify Overdrive Homing Salvo launches missiles and clears enemy shots
do
  local eng = Engine.new({ mode = 'endless', mapId = 4, craftId = 1, seed = 55 })
  eng.countdown = 0
  eng.player.overdrive = 100
  eng.enemyShots[1] = { x = 0, z = eng.player.z + 1200, speed = 2000, life = 2, color = { 1, 0, 0 } }
  assert(eng:fireOverdrive(), 'Overdrive salvo failed to fire at 100% charge')
  assert(eng.player.overdrive == 0, 'Overdrive meter did not reset')
  assert(#eng.shots == eng.craft.missileCount, 'Expected craft missile salvo count')
  assert(#eng.enemyShots == 0, 'Overdrive EMP must clear incoming enemy shots')
end

-- Verify player destruction at 0 energy
do
  local eng = Engine.new({ mode = 'endless', mapId = 1, craftId = 1, seed = 21 })
  eng.countdown = 0
  eng:damagePlayer(999)
  assert(not eng.player.alive and eng.state == 'exploded', 'Player must explode at 0 energy')
end

-- 6) Verify Endless Highway streams across ALL 10 worlds continuously with bounded memory
do
  local eng = Engine.new({ mode = 'endless', mapId = 1, craftId = 1, seed = 77 })
  eng.countdown = 0
  local seenMaps = { [1] = true }
  -- Drive rapidly through 11 sectors to verify full 10-world wrap and segment pruning!
  for _ = 1, 9000 do
    eng.player.energy = eng.player.maxEnergy
    eng.player.invuln = 1.0
    eng.player.speed = eng.craft.topSpeed * 1.45
    eng:update(1 / 30, { gas = true, steer = 0 })
    seenMaps[eng.mapId] = true
    assert(#eng.segments < 650, 'Endless segment buffer grew unbounded: ' .. #eng.segments)
    if eng.sector >= 11 then break end
  end
  local mapCount = 0
  for i = 1, 10 do
    if seenMaps[i] then mapCount = mapCount + 1 end
  end
  assert(mapCount == 10, 'Endless Highway must warp through all 10 maps, saw ' .. mapCount)
  assert(eng.sector >= 11, 'Endless Highway did not advance past sector 10')
end

-- 7) Verify 3-lap Single Race completion & bot standings leaderboard
do
  local eng = Engine.new({ mode = 'race', mapId = 2, craftId = 2, seed = 33 })
  eng.countdown = 0
  for _ = 1, 4000 do
    eng.player.energy = eng.player.maxEnergy
    eng.player.invuln = 1.0
    eng.player.speed = eng.craft.topSpeed * 1.35
    eng:update(1 / 30, { gas = true, steer = 0 })
    if eng.state == 'finished' then break end
  end
  assert(eng.state == 'finished', 'Single Race failed to finish after 3 laps')
  local standings = eng:getStandings()
  assert(#standings == 16, 'Standings must include player + 15 AI bots')
  for i = 1, #standings - 1 do
    assert(standings[i].dist >= standings[i + 1].dist, 'Standings must be sorted descending')
  end
end

-- 8) Full LÖVE API mock smoke test for main.lua, render.lua and audio.lua across all screens
do
  local noop = function() end
  local keys = {}
  love = {
    graphics = {
      setDefaultFilter = noop, setLineStyle = noop,
      newCanvas = function() return {} end, setCanvas = noop,
      getDimensions = function() return 960, 544 end,
      clear = noop, setColor = noop, push = noop, pop = noop, translate = noop,
      rectangle = noop, polygon = noop, line = noop, circle = noop, ellipse = noop,
      newImageFont = function() return { getWidth = function(_, s) return #s * 6 end } end,
      setFont = noop, print = noop, draw = noop,
    },
    sound = {
      newSoundData = function(n) return { setSample = noop, n = n } end,
    },
    audio = {
      newSource = function()
        local src = { setLooping = noop, setVolume = noop, setPitch = noop, play = noop, stop = noop }
        src.clone = function() return src end
        return src
      end,
    },
    keyboard = { isDown = function(...) for i = 1, select('#', ...) do if keys[select(i, ...)] then return true end end return false end },
    joystick = { getJoysticks = function() return {} end },
    filesystem = { read = function() return nil end, write = function() return true end },
    mouse = { setVisible = noop },
    event = { quit = noop },
  }
  require('main')
  love.load()
  -- Title -> Map Select -> Launch Endless -> Pause -> Resume
  for _ = 1, 10 do love.update(1 / 60); love.draw() end
  keys['return'] = true; love.update(1 / 60); love.draw(); keys['return'] = false
  keys['right'] = true; love.update(1 / 60); love.draw(); keys['right'] = false
  keys['z'] = true; love.update(1 / 60); love.draw(); keys['z'] = false
  for _ = 1, 20 do love.update(1 / 60); love.draw() end
  keys['p'] = true; love.update(1 / 60); love.draw(); keys['p'] = false
  love.update(1 / 60); love.draw()
end

print('Hyper Zero simulation, bot AI, 10-world endless, and UI tests passed!')
