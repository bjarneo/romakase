-- Run from the repository root with: luajit scripts/test-hyper-zero.lua
package.path = 'games/hyper-zero/?.lua;' .. package.path

local tracks = require('tracks')
local crafts = require('crafts')
local Engine = require('engine')
local render = require('render')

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
  assert(eng.player.speed > preBoostSpeed + 1200, 'Turbo boost did not increase speed at ' .. fps .. ' FPS')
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
  local longestSector = 0
  for id = 1, 10 do
    local probe = {}
    tracks.appendEndlessSector(probe, id, 11, function() return 0.999 end)
    longestSector = math.max(longestSector, #probe)
  end
  -- Drive rapidly through 11 sectors to verify full 10-world wrap and segment pruning!
  for _ = 1, 9000 do
    eng.player.energy = eng.player.maxEnergy
    eng.player.invuln = 1.0
    eng.player.speed = eng.craft.topSpeed * 1.45
    eng:update(1 / 30, { gas = true, steer = 0 })
    seenMaps[eng.mapId] = true
    assert(#eng.segments < longestSector + 450, 'Endless segment buffer grew unbounded: ' .. #eng.segments)
    local ahead = eng.segOffset + #eng.segments - math.floor(eng.player.z / tracks.SEG_LEN)
    assert(ahead > render.DRAW_DIST, 'Endless road ends inside the draw distance')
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

-- 8) Verify pace and visibility: readable laps, a clear view of the road, and turns that bend the correct way
for id = 1, 10 do
  local eng = Engine.new({ mode = 'race', mapId = id, craftId = 1, seed = 5 })
  local name = eng.map.name
  local cruise = eng.craft.topSpeed
  local lap = eng.trackLength / cruise
  assert(lap > 15 and lap < 25, name .. ' lap time is out of range: ' .. lap)

  local sights = {}
  for i = 1, #eng.segments, 2 do
    eng.player.z = (i - 0.5) * tracks.SEG_LEN
    eng:updateCamera(1)
    local v = render.projectRoad(eng)
    local craftNode = render.CAM_BACK / tracks.SEG_LEN + v.frac
    local sight = render.DRAW_DIST - craftNode
    for n = math.floor(craftNode) + 1, render.DRAW_DIST - 1 do
      local hidden = v.y[n + 1] > v.clip[n] + 0.5
      local offScreen = v.x[n + 1] < 0 or v.x[n + 1] > render.VW
      if hidden or offScreen or v.w[n + 1] < 8 then
        sight = n + 1 - craftNode
        break
      end
    end
    sights[#sights + 1] = sight * tracks.SEG_LEN / cruise

    -- At the top of the highest jump, no nearby arch may drop its crossbar over the road
    eng.player.alt = 1180 ^ 2 / (2 * 2250 * eng.map.gravityMul)
    v = render.projectRoad(eng)
    for n = render.FIRST_SEG, math.floor(craftNode) + 10 do
      local crossbar = v.y[n] - v.w[n] * render.ARCH_RISE
      assert(crossbar <= v.horizonY + 8, name .. ' arch covers the road by ' .. crossbar - v.horizonY)
    end
    eng.player.alt = 0
  end
  table.sort(sights)
  assert(sights[1] >= 1.0, name .. ' hides road that is ' .. sights[1] .. ' seconds away')
  assert(sights[math.floor(#sights / 2)] >= 3.0, name .. ' median view is too short')
end

for _, dir in ipairs({ -1, 1 }) do
  local eng = Engine.new({ mode = 'race', mapId = 1, craftId = 1, seed = 5 })
  for _, seg in ipairs(eng.segments) do seg.curve = 4 * dir end
  eng:updateCamera(1)
  eng.countdown = 0
  local v = render.projectRoad(eng)
  assert((v.x[60] - v.x[12]) * dir > 0, 'The road must bend toward the turn')
  eng.player.speed = eng.craft.topSpeed
  for _ = 1, 20 do eng:update(1 / 60, { gas = true, steer = 0 }) end
  assert(eng.player.x * dir < 0, 'A turn must push the craft toward its outside')
  assert(eng.upcomingTurn * dir > 0, 'The turn warning must match the turn')
end

-- Stacked boosts stay under the limit, and a slow frame does not skip a pad
do
  local eng = Engine.new({ mode = 'race', mapId = 1, craftId = 1, seed = 5 })
  eng.countdown = 0
  eng.enemies = {}
  for _ = 1, 300 do
    eng.player.energy, eng.player.padBoost, eng.player.miniTurbo = 100, 0.5, 0.5
    eng.player.x = 0
    eng:update(1 / 60, { gas = true, boost = true, steer = 0 })
    assert(eng.player.speed < eng.craft.topSpeed * 1.65, 'Stacked boosts are too fast')
  end

  eng = Engine.new({ mode = 'race', mapId = 1, craftId = 1, seed = 5 })
  eng.countdown = 0
  eng.enemies = {}
  for _, seg in ipairs(eng.segments) do seg.pads, seg.curve = {}, 0 end
  eng.segments[41].pads[1] = { x = 0, w = 0.28, kind = 'boost' }
  eng.player.z = 39.9 * tracks.SEG_LEN
  eng.player.speed = eng.craft.topSpeed
  eng:update(0.05, { gas = true, steer = 0 })
  assert(eng.player.z > 41 * tracks.SEG_LEN, 'The test step must cross the pad segment')
  assert(eng.player.padBoost > 0, 'A slow frame skipped a boost pad')
end

-- 9) Full LÖVE API mock smoke test for main.lua, render.lua and audio.lua across all screens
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
