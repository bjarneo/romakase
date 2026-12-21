-- Hyper Zero: Pseudo-3D F-Zero Anti-Gravity Combat Racer for Romakase (LÖVE 11.5)
local tracks = require('tracks')
local crafts = require('crafts')
local Engine = require('engine')
local render = require('render')
local audio = require('audio')

local VW, VH = render.VW, render.VH
local floor, min, max, sin, abs = math.floor, math.min, math.max, math.sin, math.abs

local canvas
local screen = 'title' -- 'title', 'maps', 'garage', 'play', 'pause', 'results', 'gp_final'
local chosenMode = 'endless' -- 'endless', 'gp', 'race'
local titleChoice = 1
local mapChoice = 1
local craftChoice = 1
local pauseChoice = 1
local resultChoice = 1

local eng = nil
local demoEng = nil
local clock = 0
local isGamepad = false
local activePad = nil

-- Grand Prix cup state
local gp = {
  active = false,
  round = 1,
  points = 0,
  botPoints = {},
  lastGain = 0,
}

-- Persistent save profile
local save = {
  craft = 1,
  muted = false,
  autoGas = true,
  endlessBestDist = 0,
  endlessBestScore = 0,
  totalKills = 0,
  gpBestPoints = 0,
  medals = {}, -- mapId -> 1 (Bronze), 2 (Silver), 3 (Gold)
  bestScore = {}, -- mapId -> score
}

local function loadSave()
  local raw = love.filesystem.read('save.txt')
  if not raw then return end
  for k, v in raw:gmatch('([%w_]+)=([%-%d]+)') do
    local n = tonumber(v)
    if k == 'craft' and n >= 1 and n <= #crafts.list then save.craft = n
    elseif k == 'muted' then save.muted = (n == 1)
    elseif k == 'autoGas' then save.autoGas = (n ~= 0)
    elseif k == 'endlessBestDist' then save.endlessBestDist = n
    elseif k == 'endlessBestScore' then save.endlessBestScore = n
    elseif k == 'totalKills' then save.totalKills = n
    elseif k == 'gpBestPoints' then save.gpBestPoints = n
    else
      local mId = k:match('^medal_(%d+)$')
      if mId then save.medals[tonumber(mId)] = n end
      local sId = k:match('^score_(%d+)$')
      if sId then save.bestScore[tonumber(sId)] = n end
    end
  end
  craftChoice = save.craft
  audio.setMuted(save.muted)
end

local function flushSave()
  local rows = {
    'craft=' .. floor(save.craft),
    'muted=' .. (save.muted and 1 or 0),
    'autoGas=' .. (save.autoGas and 1 or 0),
    'endlessBestDist=' .. floor(save.endlessBestDist),
    'endlessBestScore=' .. floor(save.endlessBestScore),
    'totalKills=' .. floor(save.totalKills),
    'gpBestPoints=' .. floor(save.gpBestPoints),
  }
  for i = 1, #tracks.maps do
    if save.medals[i] then rows[#rows + 1] = 'medal_' .. i .. '=' .. floor(save.medals[i]) end
    if save.bestScore[i] then rows[#rows + 1] = 'score_' .. i .. '=' .. floor(save.bestScore[i]) end
  end
  pcall(love.filesystem.write, 'save.txt', table.concat(rows, '\n'))
end

-- Unified keyboard + gamepad input polling with edge detection
local held = {}
local prevHeld = {}

local function pollButtons()
  local pads = love.joystick and love.joystick.getJoysticks() or {}
  activePad = nil
  for _, p in ipairs(pads) do
    if p:isGamepad() then
      activePad = p
      break
    end
  end

  local key = love.keyboard.isDown
  local pad = activePad

  -- Standard Romakase quit combos (Escape, RShift+Enter, Back+Start)
  if key('escape')
    or (key('rshift') and key('return'))
    or (pad and pad:isGamepadDown('back') and pad:isGamepadDown('start')) then
    flushSave()
    love.event.quit()
    return false
  end

  local function gpBtn(b)
    return pad and pad:isGamepadDown(b) or false
  end

  local lx, ly = 0, 0
  if pad then
    lx = pad:getGamepadAxis('leftx') or 0
    ly = pad:getGamepadAxis('lefty') or 0
    if abs(lx) > 0.35 or abs(ly) > 0.35
      or gpBtn('a') or gpBtn('b') or gpBtn('x') or gpBtn('y')
      or gpBtn('dpleft') or gpBtn('dpright') or gpBtn('dpup') or gpBtn('dpdown')
      or gpBtn('start') then
      isGamepad = true
    end
  end
  if key('left', 'right', 'up', 'down', 'z', 'x', 'c', 's', 'return', 'space') then
    isGamepad = false
  end

  for k, v in pairs(held) do prevHeld[k] = v end

  held.left    = key('left', 'a') or gpBtn('dpleft') or lx < -0.35
  held.right   = key('right', 'd') or gpBtn('dpright') or lx > 0.35
  held.up      = key('up', 'w') or gpBtn('dpup') or ly < -0.35
  held.down    = key('down') or gpBtn('dpdown') or ly > 0.35
  held.fire    = key('z', 'space') or gpBtn('a')
  held.boost   = key('x', 'lshift') or gpBtn('b')
  held.drift   = key('c', 'lalt') or gpBtn('x') or gpBtn('leftshoulder') or gpBtn('rightshoulder')
  held.missile = key('s', 'v') or gpBtn('y')
  held.confirm = key('z', 'x', 'return', 'space') or gpBtn('a') or gpBtn('b')
  held.back    = key('backspace', 'b') or gpBtn('back')
  held.pause   = key('p') or gpBtn('start')
  held.mute    = key('m')

  local steer = 0
  if pad and abs(lx) > 0.15 then
    steer = lx
  else
    steer = (held.right and 1 or 0) - (held.left and 1 or 0)
  end
  held.steer = steer
  return true
end

local function pressed(name)
  return held[name] and not prevHeld[name]
end

local function startDemo(mapId)
  demoEng = Engine.new({
    mode = 'demo',
    mapId = mapId or 1,
    craftId = craftChoice,
    sound = function() end,
    seed = (mapId or 1) * 131 + 17,
  })
end

local function startRun(mode, mapId)
  chosenMode = mode
  mapChoice = mapId
  save.craft = craftChoice
  flushSave()
  eng = Engine.new({
    mode = mode,
    mapId = mapId,
    craftId = craftChoice,
    autoGas = save.autoGas,
    sound = audio.play,
    seed = floor(clock * 1000) + mapId * 97 + craftChoice * 13,
  })
  screen = 'play'
  audio.play('confirm')
end

local function startGrandPrix()
  gp.active = true
  gp.round = 1
  gp.points = 0
  gp.lastGain = 0
  gp.botPoints = {}
  for i = 1, #Engine.BOT_ROSTER do
    gp.botPoints[i] = 0
  end
  startRun('gp', 1)
end

local function rankPoints(rank)
  local tbl = { 100, 80, 65, 52, 42, 34, 28, 22, 18, 14, 11, 8, 6, 4, 2, 1 }
  return tbl[rank] or 1
end

local function recordResults()
  if not eng then return end
  save.totalKills = save.totalKills + eng.kills
  if eng.isEndless then
    local d = floor(eng.distance)
    if d > save.endlessBestDist then save.endlessBestDist = d end
    if eng.score > save.endlessBestScore then save.endlessBestScore = eng.score end
  else
    if eng.state == 'finished' then
      local medal = (eng.rank == 1) and 3 or ((eng.rank <= 3) and 2 or ((eng.rank <= 6) and 1 or 0))
      if medal > (save.medals[eng.mapId] or 0) then
        save.medals[eng.mapId] = medal
      end
    end
    if eng.score > (save.bestScore[eng.mapId] or 0) then
      save.bestScore[eng.mapId] = eng.score
    end
    if gp.active then
      local standings = eng:getStandings()
      for pos, row in ipairs(standings) do
        local pts = rankPoints(pos)
        if row.isPlayer then
          gp.lastGain = pts
          gp.points = gp.points + pts
        elseif row.id then
          gp.botPoints[row.id] = (gp.botPoints[row.id] or 0) + pts
        end
      end
      if gp.round == #tracks.maps and gp.points > save.gpBestPoints then
        save.gpBestPoints = gp.points
      end
    end
  end
  flushSave()
end

-- ---------------------------------------------------------------------------
-- LÖVE Callbacks
-- ---------------------------------------------------------------------------
function love.load()
  render.load()
  audio.load()
  loadSave()
  canvas = love.graphics.newCanvas(VW, VH)
  if love.mouse and love.mouse.setVisible then
    love.mouse.setVisible(false)
  end
  startDemo(1)
end

local function updateTitle(dt)
  if demoEng then demoEng:update(dt) end
  local opts = { 'ENDLESS HIGHWAY', 'GRAND PRIX (10 MAPS)', 'SINGLE RACE (10 MAPS)', 'GARAGE (4 CRAFTS)' }
  if pressed('up') then
    titleChoice = ((titleChoice - 2) % #opts) + 1
    audio.play('select')
  elseif pressed('down') then
    titleChoice = (titleChoice % #opts) + 1
    audio.play('select')
  elseif pressed('confirm') then
    audio.play('confirm')
    if titleChoice == 1 then
      chosenMode = 'endless'
      gp.active = false
      screen = 'maps'
      startDemo(mapChoice)
    elseif titleChoice == 2 then
      chosenMode = 'gp'
      startGrandPrix()
    elseif titleChoice == 3 then
      chosenMode = 'race'
      gp.active = false
      screen = 'maps'
      startDemo(mapChoice)
    else
      screen = 'garage'
    end
  elseif pressed('mute') then
    save.muted = not save.muted
    audio.setMuted(save.muted)
    flushSave()
  end
end

local function updateMaps(dt)
  if demoEng then demoEng:update(dt) end
  local prev = mapChoice
  if pressed('left') then mapChoice = ((mapChoice - 2) % #tracks.maps) + 1
  elseif pressed('right') then mapChoice = (mapChoice % #tracks.maps) + 1
  elseif pressed('up') then mapChoice = ((mapChoice - 6) % #tracks.maps) + 1
  elseif pressed('down') then mapChoice = ((mapChoice + 4) % #tracks.maps) + 1
  end
  if mapChoice ~= prev then
    audio.play('select')
    startDemo(mapChoice)
  end
  if pressed('confirm') then
    startRun(chosenMode, mapChoice)
  elseif pressed('back') or pressed('pause') then
    audio.play('select')
    screen = 'title'
  end
end

local function updateGarage(dt)
  if demoEng then demoEng:update(dt) end
  if pressed('left') or pressed('up') then
    craftChoice = ((craftChoice - 2) % #crafts.list) + 1
    save.craft = craftChoice
    audio.play('select')
  elseif pressed('right') or pressed('down') then
    craftChoice = (craftChoice % #crafts.list) + 1
    save.craft = craftChoice
    audio.play('select')
  elseif pressed('confirm') or pressed('back') or pressed('pause') then
    flushSave()
    audio.play('confirm')
    startDemo(mapChoice)
    screen = 'title'
  end
end

local function updatePlay(dt)
  if pressed('pause') then
    pauseChoice = 1
    screen = 'pause'
    audio.play('select')
    return
  end

  eng:update(dt, {
    steer = held.steer,
    gas = held.up or save.autoGas,
    up = held.up,
    brake = held.down,
    fire = held.fire,
    boost = held.boost,
    drift = held.drift,
    driftPressed = pressed('drift'),
    missile = pressed('missile'),
  })

  if eng.state ~= 'racing' and eng.finishDelay <= 0 then
    recordResults()
    resultChoice = 1
    screen = 'results'
  end
end

local function updatePause()
  local opts = 4
  if pressed('up') then
    pauseChoice = ((pauseChoice - 2) % opts) + 1
    audio.play('select')
  elseif pressed('down') then
    pauseChoice = (pauseChoice % opts) + 1
    audio.play('select')
  elseif pressed('pause') then
    screen = 'play'
    audio.play('select')
  elseif pressed('confirm') then
    if pauseChoice == 1 then
      screen = 'play'
      audio.play('confirm')
    elseif pauseChoice == 2 then
      save.autoGas = not save.autoGas
      if eng then eng.autoGas = save.autoGas end
      flushSave()
      audio.play('select')
    elseif pauseChoice == 3 then
      save.muted = not save.muted
      audio.setMuted(save.muted)
      flushSave()
      audio.play('select')
    else
      gp.active = false
      startDemo(mapChoice)
      screen = 'title'
      audio.play('select')
    end
  end
end

local function updateResults()
  local isGpNext = gp.active and gp.round < #tracks.maps
  local opts = 2
  if pressed('up') or pressed('down') or pressed('left') or pressed('right') then
    resultChoice = (resultChoice % opts) + 1
    audio.play('select')
  elseif pressed('confirm') then
    audio.play('confirm')
    if resultChoice == 1 then
      if isGpNext then
        gp.round = gp.round + 1
        startRun('gp', gp.round)
      elseif gp.active and gp.round == #tracks.maps then
        screen = 'gp_final'
      else
        startRun(chosenMode, mapChoice)
      end
    else
      gp.active = false
      startDemo(mapChoice)
      screen = 'title'
    end
  end
end

local function updateGpFinal()
  if pressed('confirm') or pressed('back') or pressed('pause') then
    gp.active = false
    startDemo(1)
    screen = 'title'
    audio.play('confirm')
  end
end

function love.update(dt)
  dt = min(dt, 0.05)
  clock = clock + dt
  if not pollButtons() then return end

  if screen == 'title' then updateTitle(dt)
  elseif screen == 'maps' then updateMaps(dt)
  elseif screen == 'garage' then updateGarage(dt)
  elseif screen == 'play' then updatePlay(dt)
  elseif screen == 'pause' then updatePause()
  elseif screen == 'results' then updateResults()
  elseif screen == 'gp_final' then updateGpFinal()
  end

  local activeMap = (screen == 'play' or screen == 'pause' or screen == 'results') and (eng and eng.mapId or 1) or (demoEng and demoEng.mapId or mapChoice)
  local racing = (screen == 'play' and eng and eng.state == 'racing' and eng.countdown <= 0)
  local spdRatio = racing and (eng.player.speed / eng.craft.topSpeed) or 0
  local boosting = racing and (eng.player.boostTimer > 0 or eng.player.padBoost > 0) or false
  audio.update(dt, activeMap, racing, spdRatio, boosting)
end

-- ---------------------------------------------------------------------------
-- Screen Renderers
-- ---------------------------------------------------------------------------
local function panel(g, x, y, w, h, borderCol, alpha)
  g.setColor(0.05, 0.06, 0.15, alpha or 0.86)
  g.rectangle('fill', x, y, w, h)
  local bc = borderCol or { 0.38, 0.96, 1.0 }
  g.setColor(bc[1], bc[2], bc[3], 0.92)
  g.rectangle('line', x + 0.5, y + 0.5, w - 1, h - 1)
  -- Corner tech notches
  g.rectangle('fill', x, y, 5, 2)
  g.rectangle('fill', x + w - 5, y, 5, 2)
  g.rectangle('fill', x, y + h - 2, 5, 2)
  g.rectangle('fill', x + w - 5, y + h - 2, 5, 2)
end

local function drawTitle(g)
  if demoEng then render.drawWorld(demoEng) end
  g.setColor(0.04, 0.04, 0.12, 0.44)
  g.rectangle('fill', 0, 0, VW, VH)

  -- Bold extruded F-Zero style title logo
  local bob = floor(sin(clock * 3.2) * 3)
  local titleY = 22 + bob
  for dy = 4, 1, -1 do
    render.text('HYPER ZERO', 240 + dy, titleY + dy, { 0.95, 0.22, 0.55 }, 3.4, 'center')
  end
  render.text('HYPER ZERO', 240, titleY, { 0.48, 0.98, 1.0 }, 3.4, 'center')
  render.text('ANTI-GRAVITY COMBAT RACING   10 WORLDS   15 AI BOTS', 240, 58, { 1.0, 0.90, 0.36 }, 0.88, 'center')

  -- Menu options
  local opts = {
    { 'ENDLESS HIGHWAY', 'INFINITE SECTORS ACROSS ALL 10 WORLDS' },
    { 'GRAND PRIX CUP',  '10-MAP TOURNAMENT VS 15 NAMED AI BOTS' },
    { 'SINGLE RACE',     'CHOOSE ANY OF 10 MAPS FOR A 3-LAP DUEL' },
    { 'CRAFT GARAGE',    'CRAFT: ' .. crafts.get(craftChoice).name },
  }
  panel(g, 74, 78, 332, 114, { 0.42, 0.96, 1.0 }, 0.84)
  for i, item in ipairs(opts) do
    local y = 86 + (i - 1) * 26
    local sel = (i == titleChoice)
    if sel then
      g.setColor(0.24, 0.72, 1.0, 0.25)
      g.rectangle('fill', 82, y - 3, 316, 22)
      g.setColor(1.0, 0.88, 0.28, 1)
      g.rectangle('fill', 82, y - 3, 3, 22)
    end
    render.text((sel and '> ' or '  ') .. item[1], 90, y, sel and { 1.0, 0.94, 0.38 } or { 0.86, 0.92, 1.0 }, 1)
    render.text(item[2], 102, y + 10, sel and { 0.52, 0.98, 1.0 } or { 0.62, 0.70, 0.86 }, 1)
  end

  -- Records bar
  panel(g, 56, 200, 368, 28, { 1.0, 0.42, 0.72 }, 0.84)
  render.text('BEST DIST: ' .. save.endlessBestDist .. 'M  HI: ' .. save.endlessBestScore .. '  KOS: ' .. save.totalKills, 240, 211, { 1.0, 0.95, 0.82 }, 1, 'center')

  -- Controls footer
  g.setColor(0.04, 0.05, 0.12, 0.82)
  g.rectangle('fill', 0, VH - 18, VW, 18)
  local hint = isGamepad
    and 'DPAD MOVE   A/B SELECT   M MUTE   BACK+START QUIT'
    or 'ARROWS MOVE   Z/X/ENTER SELECT   M ' .. (save.muted and 'UNMUTE' or 'MUTE') .. '   ESC QUIT'
  render.text(hint, 240, VH - 13, { 0.78, 0.90, 1.0 }, 0.82, 'center')
end

local function medalLabel(m)
  if m == 3 then return 'GOLD', { 1.0, 0.88, 0.24 } end
  if m == 2 then return 'SILVER', { 0.82, 0.90, 0.98 } end
  if m == 1 then return 'BRONZE', { 0.95, 0.56, 0.28 } end
  return '--', { 0.52, 0.58, 0.72 }
end

local function drawMaps(g)
  if demoEng then render.drawWorld(demoEng) end
  g.setColor(0.04, 0.04, 0.12, 0.54)
  g.rectangle('fill', 0, 0, VW, VH)

  local map = tracks.get(mapChoice)
  local modeLabel = (chosenMode == 'endless') and 'SELECT STARTING WORLD (ENDLESS)' or 'SELECT CIRCUIT (SINGLE RACE)'
  render.text(modeLabel, 240, 10, { 0.48, 0.98, 1.0 }, 1.25, 'center')

  -- 2x5 grid of all 10 maps
  for i = 1, 10 do
    local m = tracks.get(i)
    local col = (i - 1) % 5
    local row = floor((i - 1) / 5)
    local x = 14 + col * 92
    local y = 30 + row * 68
    local sel = (i == mapChoice)
    panel(g, x, y, 86, 62, sel and { 1.0, 0.90, 0.28 } or m.palette.accent, sel and 0.94 or 0.78)

    -- Mini world sky/ground palette swatch
    g.setColor(m.palette.skyMid)
    g.rectangle('fill', x + 4, y + 4, 78, 16)
    g.setColor(m.palette.skyHorizon)
    g.rectangle('fill', x + 4, y + 14, 78, 6)
    g.setColor(m.palette.sun)
    g.circle('fill', x + 43, y + 14, 5)
    g.setColor(m.palette.groundA)
    g.rectangle('fill', x + 4, y + 20, 78, 8)
    g.setColor(m.palette.roadA)
    g.polygon('fill', x + 28, y + 28, x + 58, y + 28, x + 48, y + 20, x + 38, y + 20)
    render.text(string.format('%02d', i), x + 7, y + 6, { 1, 1, 1 }, 1)

    local shortNames = {
      'MUTE METRO', 'SUNBURST', 'GLACIER', 'MAGMA CORE', 'E. MATRIX',
      'CITADEL', 'SAND VIPER', 'VENOM', 'ORBITAL', 'ZERO OMEGA',
    }
    render.text(shortNames[i] or m.name, x + 43, y + 32, sel and { 1.0, 0.94, 0.36 } or { 0.92, 0.96, 1.0 }, 1, 'center')

    -- Difficulty pips
    for d = 1, 5 do
      g.setColor(d <= m.difficulty and m.palette.accent or { 0.20, 0.22, 0.34 })
      g.rectangle('fill', x + 16 + (d - 1) * 11, y + 43, 8, 4)
    end
    local ml, mc = medalLabel(save.medals[i])
    render.text(ml, x + 43, y + 50, mc, 0.72, 'center')
  end

  -- Selected world detail bar
  panel(g, 14, 170, 452, 74, map.palette.accent, 0.88)
  render.text('WORLD ' .. map.id .. '/10: ' .. map.name .. '  -  ' .. map.world, 24, 178, map.palette.accent, 1.15)
  render.text(map.desc, 24, 194, { 0.96, 0.98, 1.0 }, 0.88)
  local gripTxt = map.gripMul < 0.82 and 'ICE DRIFT' or (map.gravityMul < 0.82 and 'LOW GRAVITY' or 'STANDARD GRIP')
  render.text('SURFACE: ' .. gripTxt .. '    RIVALS: 15 AI BOTS    BEST SCORE: ' .. (save.bestScore[map.id] or 0), 24, 210, { 1.0, 0.90, 0.42 }, 0.82)
  render.text('CRAFT: ' .. crafts.get(craftChoice).name .. '   (Z/X/A TO LAUNCH!)', 24, 226, { 0.48, 0.98, 1.0 }, 0.85)

  g.setColor(0.04, 0.05, 0.12, 0.84)
  g.rectangle('fill', 0, VH - 16, VW, 16)
  render.text('ARROWS/DPAD CHOOSE WORLD   Z/X/A RACE   BACKSPACE/P BACK', 240, VH - 12, { 0.82, 0.90, 1.0 }, 0.82, 'center')
end

local function drawGarage(g)
  if demoEng then render.drawWorld(demoEng) end
  g.setColor(0.04, 0.04, 0.12, 0.60)
  g.rectangle('fill', 0, 0, VW, VH)

  local c = crafts.get(craftChoice)
  render.text('HOVERCRAFT GARAGE', 240, 12, { 0.48, 0.98, 1.0 }, 1.4, 'center')

  -- Selector pills
  for i, cr in ipairs(crafts.list) do
    local x = 18 + (i - 1) * 114
    local sel = (i == craftChoice)
    panel(g, x, 34, 108, 22, sel and { 1.0, 0.90, 0.28 } or cr.colors.hull, sel and 0.95 or 0.72)
    render.text(cr.name, x + 54, 41, sel and { 1.0, 0.95, 0.38 } or { 0.85, 0.90, 0.98 }, 0.78, 'center')
  end

  -- Large animated 3D craft showcase + stat bars
  panel(g, 18, 64, 444, 178, c.colors.hull, 0.88)

  -- Hover pedestal glow
  g.setColor(c.colors.flame[1], c.colors.flame[2], c.colors.flame[3], 0.20)
  g.ellipse('fill', 132, 176, 68, 16)
  g.setColor(c.colors.flame[1], c.colors.flame[2], c.colors.flame[3], 0.55)
  g.ellipse('line', 132, 176, 68, 16)

  render.drawCraft(g, 132, 146 + sin(clock * 4) * 5, 2.25, c.shape, c.colors, sin(clock * 2.1) * 0.55, true, 0, false, true, clock)

  render.text(c.name, 232, 76, c.colors.trim, 1.4)
  render.text(c.role, 232, 94, c.colors.flame, 0.95)
  render.text('WEAPON: ' .. c.weaponName, 232, 108, { 1.0, 0.92, 0.42 }, 0.9)
  render.text(c.desc, 232, 122, { 0.90, 0.95, 1.0 }, 0.78)

  local statRows = {
    { 'TOP SPEED', c.stats.spd, { 0.42, 0.96, 1.0 } },
    { 'ACCEL',     c.stats.acc, { 0.35, 0.95, 0.56 } },
    { 'DRIFT GRIP',c.stats.grp, { 1.0, 0.88, 0.28 } },
    { 'SHIELD',    c.stats.shd, { 1.0, 0.42, 0.72 } },
    { 'FIREPOWER', c.stats.wpn, { 1.0, 0.42, 0.32 } },
  }
  for i, row in ipairs(statRows) do
    local sy = 142 + (i - 1) * 18
    render.text(row[1], 232, sy, { 0.82, 0.88, 0.96 }, 0.82)
    for k = 1, 5 do
      g.setColor(k <= row[2] and row[3] or { 0.16, 0.18, 0.30 })
      g.rectangle('fill', 316 + (k - 1) * 26, sy + 1, 22, 8)
    end
  end

  g.setColor(0.04, 0.05, 0.12, 0.84)
  g.rectangle('fill', 0, VH - 16, VW, 16)
  render.text('LEFT/RIGHT SWITCH CRAFT   Z/X/A CONFIRM AND RETURN', 240, VH - 12, { 0.82, 0.90, 1.0 }, 0.82, 'center')
end

local function drawPause(g)
  render.drawWorld(eng)
  render.drawHUD(eng, isGamepad)
  g.setColor(0.03, 0.04, 0.10, 0.65)
  g.rectangle('fill', 0, 0, VW, VH)

  panel(g, 130, 62, 220, 146, { 0.45, 0.98, 1.0 }, 0.94)
  render.text('PAUSED', 240, 74, { 1.0, 0.92, 0.32 }, 1.6, 'center')
  local items = {
    'RESUME RACE',
    'AUTO-GAS: ' .. (save.autoGas and 'ON' or 'OFF (HOLD UP)'),
    'AUDIO: ' .. (save.muted and 'MUTED' or 'ON'),
    'QUIT TO TITLE',
  }
  for i, label in ipairs(items) do
    local y = 104 + (i - 1) * 24
    local sel = (i == pauseChoice)
    render.text((sel and '> ' or '  ') .. label, 240, y, sel and { 0.45, 0.98, 1.0 } or { 0.85, 0.90, 0.98 }, 1.0, 'center')
  end
end

local function drawResults(g)
  render.drawWorld(eng)
  g.setColor(0.03, 0.04, 0.10, 0.72)
  g.rectangle('fill', 0, 0, VW, VH)

  local isWin = eng.state == 'finished'
  local header = eng.isEndless and 'ENDLESS RUN COMPLETE'
    or (isWin and ('FINISH! ' .. eng:rankLabel(eng.rank) .. ' PLACE') or 'MACHINE DESTROYED')
  local hCol = isWin and { 1.0, 0.92, 0.30 } or { 1.0, 0.35, 0.42 }

  panel(g, 34, 18, 412, 234, hCol, 0.92)
  render.text(header, 240, 28, hCol, 1.5, 'center')
  render.text(eng.map.name .. '  -  ' .. eng.craft.name, 240, 48, { 0.50, 0.98, 1.0 }, 0.92, 'center')

  -- Left stats column
  if eng.isEndless then
    render.text('DISTANCE: ' .. floor(eng.distance) .. ' M', 52, 72, { 1, 1, 1 }, 1.0)
    render.text('SECTORS:  ' .. eng.sector, 52, 88, { 0.48, 0.98, 1.0 }, 1.0)
    render.text('BOT KOS:  ' .. eng.kills, 52, 104, { 1.0, 0.48, 0.56 }, 1.0)
    render.text('SCORE:    ' .. eng.score, 52, 120, { 1.0, 0.92, 0.36 }, 1.0)
    render.text('BEST DIST: ' .. save.endlessBestDist .. ' M', 52, 144, { 0.72, 0.84, 0.96 }, 0.88)
    render.text('BEST SCORE: ' .. save.endlessBestScore, 52, 158, { 0.72, 0.84, 0.96 }, 0.88)
  else
    local medal = isWin and ((eng.rank == 1) and 3 or ((eng.rank <= 3) and 2 or ((eng.rank <= 6) and 1 or 0))) or 0
    local ml, mc = medalLabel(medal)
    render.text('MEDAL:    ' .. ml, 52, 72, mc, 1.05)
    render.text('TIME:     ' .. string.format('%02d:%02d', floor(eng.raceTime / 60), floor(eng.raceTime % 60)), 52, 88, { 1, 1, 1 }, 0.95)
    if eng.bestLap then
      render.text('BEST LAP: ' .. string.format('%.1fS', eng.bestLap), 52, 104, { 0.48, 0.98, 1.0 }, 0.95)
    end
    render.text('BOT KOS:  ' .. eng.kills, 52, 120, { 1.0, 0.48, 0.56 }, 0.95)
    render.text('SCORE:    ' .. eng.score, 52, 136, { 1.0, 0.92, 0.36 }, 0.95)
    if gp.active then
      render.text('CUP PTS:  +' .. gp.lastGain .. ' (' .. gp.points .. ' TOTAL)', 52, 156, { 0.52, 1.0, 0.68 }, 0.92)
      render.text('ROUND:    ' .. gp.round .. ' / ' .. #tracks.maps, 52, 170, { 0.82, 0.90, 1.0 }, 0.88)
    end
  end

  -- Right column: Live AI Bot Standings Leaderboard
  render.text('RACE STANDINGS (AI BOTS)', 248, 70, { 0.48, 0.98, 1.0 }, 0.88)
  local standings = eng:getStandings()
  for i = 1, min(7, #standings) do
    local row = standings[i]
    local col = row.isPlayer and { 1.0, 0.94, 0.34 } or { 0.86, 0.90, 0.98 }
    render.text(string.format('%2d. %s', i, row.shortName), 248, 84 + (i - 1) * 14, col, 0.84)
  end

  -- Action buttons
  local isGpNext = gp.active and gp.round < #tracks.maps
  local primaryLabel = isGpNext and ('NEXT WORLD (' .. (gp.round + 1) .. '/10)')
    or (gp.active and 'VIEW FINAL CUP STANDINGS' or 'RACE AGAIN')
  local btn1Sel = (resultChoice == 1)
  local btn2Sel = (resultChoice == 2)
  panel(g, 62, 206, 186, 30, btn1Sel and { 1.0, 0.90, 0.28 } or { 0.35, 0.45, 0.65 }, 0.94)
  render.text((btn1Sel and '> ' or '') .. primaryLabel, 155, 217, btn1Sel and { 1.0, 0.95, 0.36 } or { 0.82, 0.88, 0.96 }, 0.92, 'center')
  panel(g, 266, 206, 152, 30, btn2Sel and { 1.0, 0.90, 0.28 } or { 0.35, 0.45, 0.65 }, 0.94)
  render.text((btn2Sel and '> ' or '') .. 'TITLE SCREEN', 342, 217, btn2Sel and { 1.0, 0.95, 0.36 } or { 0.82, 0.88, 0.96 }, 0.92, 'center')
end

local function drawGpFinal(g)
  if demoEng then render.drawWorld(demoEng) end
  g.setColor(0.03, 0.04, 0.12, 0.78)
  g.rectangle('fill', 0, 0, VW, VH)

  panel(g, 58, 22, 364, 228, { 1.0, 0.88, 0.28 }, 0.94)
  render.text('GRAND PRIX CHAMPIONSHIP FINAL', 240, 34, { 1.0, 0.92, 0.30 }, 1.25, 'center')

  local board = { { name = 'YOU (' .. crafts.get(craftChoice).name .. ')', pts = gp.points, isPlayer = true } }
  for i, bot in ipairs(Engine.BOT_ROSTER) do
    board[#board + 1] = { name = bot.callsign, pts = gp.botPoints[i] or 0, isPlayer = false }
  end
  table.sort(board, function(a, b) return a.pts > b.pts end)

  local myPos = 1
  for i, row in ipairs(board) do
    if row.isPlayer then myPos = i end
  end
  render.text('FINAL RANK: ' .. eng:rankLabel(myPos) .. '   POINTS: ' .. gp.points, 240, 54, { 0.48, 0.98, 1.0 }, 1.0, 'center')

  for i = 1, min(8, #board) do
    local r = board[i]
    local col = r.isPlayer and { 1.0, 0.94, 0.36 } or { 0.86, 0.92, 1.0 }
    render.text(string.format('%2d. %-18s %4d PTS', i, r.name, r.pts), 240, 76 + (i - 1) * 16, col, 0.92, 'center')
  end

  render.text('PRESS Z/X/A TO RETURN TO TITLE', 240, 224, { 1.0, 0.90, 0.36 }, 0.95, 'center')
end

function love.draw()
  local g = love.graphics
  g.push('all')
  g.setCanvas(canvas)
  g.clear(0.04, 0.04, 0.10, 1)

  if screen == 'title' then drawTitle(g)
  elseif screen == 'maps' then drawMaps(g)
  elseif screen == 'garage' then drawGarage(g)
  elseif screen == 'play' then
    render.drawWorld(eng)
    render.drawHUD(eng, isGamepad)
  elseif screen == 'pause' then drawPause(g)
  elseif screen == 'results' then drawResults(g)
  elseif screen == 'gp_final' then drawGpFinal(g)
  end

  g.pop()

  -- Crisp letterboxed scaling to fit both 640x480 handhelds and 16:9 widescreens
  local w, h = g.getDimensions()
  local scale = min(w / VW, h / VH)
  local ox = floor((w - VW * scale) * 0.5)
  local oy = floor((h - VH * scale) * 0.5)
  g.clear(0, 0, 0, 1)
  g.setColor(1, 1, 1, 1)
  g.draw(canvas, ox, oy, 0, scale, scale)
end

function love.quit()
  flushSave()
end
