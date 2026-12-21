-- Pure Lua pseudo-3D road, F-Zero physics, AI rivals, combat, and endless streaming engine.
local tracks = require('tracks')
local crafts = require('crafts')

local M = {}
M.__index = M

local SEG_LEN = tracks.SEG_LEN
local floor, min, max, abs, sin, cos, sqrt = math.floor, math.min, math.max, math.abs, math.sin, math.cos, math.sqrt

-- Speed added to the craft's top speed. The strongest source counts in full, the others in part.
local PAD_BONUS = 2200
local MINI_TURBO_BONUS = 1200
local BOOST_STACK = 0.35

-- The camera aims at the road this many segments ahead, about 1.3 seconds at cruise speed.
local LOOK_SEGS = 52

-- Rivals enter the track at this distance, where they are only a few pixels wide.
local SPAWN_AHEAD = 20000

local ENEMY_SPECS = {
  interceptor = {
    name = 'INTERCEPTOR',
    hp = 38,
    speedMul = 0.88,
    width = 0.24,
    score = 350,
    fireRate = 0,
    mineRate = 0,
    colorA = { 0.26, 0.72, 1.0 },
    colorB = { 0.08, 0.24, 0.56 },
    trim = { 0.85, 0.96, 1.0 },
  },
  gunship = {
    name = 'GUNSHIP',
    hp = 54,
    speedMul = 0.84,
    width = 0.26,
    score = 550,
    fireRate = 2.6,
    mineRate = 0,
    colorA = { 1.0, 0.24, 0.36 },
    colorB = { 0.52, 0.07, 0.16 },
    trim = { 1.0, 0.82, 0.28 },
  },
  bruiser = {
    name = 'BRUISER',
    hp = 96,
    speedMul = 0.78,
    width = 0.32,
    score = 750,
    fireRate = 0,
    mineRate = 0,
    colorA = { 1.0, 0.62, 0.16 },
    colorB = { 0.55, 0.24, 0.06 },
    trim = { 1.0, 0.94, 0.65 },
  },
  minelayer = {
    name = 'MINELAYER',
    hp = 62,
    speedMul = 0.82,
    width = 0.27,
    score = 650,
    fireRate = 0,
    mineRate = 3.2,
    colorA = { 0.72, 0.28, 1.0 },
    colorB = { 0.30, 0.09, 0.52 },
    trim = { 0.68, 1.0, 0.28 },
  },
  ace = {
    name = 'SECTOR ACE',
    hp = 170,
    speedMul = 0.96,
    width = 0.30,
    score = 2000,
    fireRate = 1.65,
    mineRate = 0,
    colorA = { 1.0, 0.84, 0.22 },
    colorB = { 0.62, 0.16, 0.68 },
    trim = { 0.36, 0.98, 1.0 },
  },
}

local BOT_ROSTER = {
  { callsign = 'CAPTAIN VOLT',  kind = 'interceptor', shape = 'falcon',  skill = 1.00, colorA = { 0.24, 0.76, 1.00 }, colorB = { 0.08, 0.24, 0.56 }, trim = { 1.00, 0.88, 0.30 } },
  { callsign = 'BLAZE KIRA',    kind = 'gunship',     shape = 'viper',   skill = 0.98, colorA = { 1.00, 0.26, 0.38 }, colorB = { 0.52, 0.08, 0.16 }, trim = { 1.00, 0.92, 0.68 } },
  { callsign = 'IRON VEX',      kind = 'bruiser',     shape = 'titan',   skill = 0.95, colorA = { 1.00, 0.62, 0.16 }, colorB = { 0.55, 0.24, 0.06 }, trim = { 1.00, 0.95, 0.65 } },
  { callsign = 'NOVA LYNX',     kind = 'interceptor', shape = 'phantom', skill = 0.99, colorA = { 0.76, 0.36, 1.00 }, colorB = { 0.30, 0.10, 0.54 }, trim = { 0.44, 0.98, 1.00 } },
  { callsign = 'DR. PYRO',      kind = 'minelayer',   shape = 'titan',   skill = 0.94, colorA = { 0.72, 0.28, 1.00 }, colorB = { 0.30, 0.09, 0.52 }, trim = { 0.68, 1.00, 0.28 } },
  { callsign = 'ZERO KANE',     kind = 'gunship',     shape = 'viper',   skill = 0.97, colorA = { 0.98, 0.32, 0.62 }, colorB = { 0.48, 0.09, 0.30 }, trim = { 0.50, 0.98, 1.00 } },
  { callsign = 'VALKYRIE 9',    kind = 'interceptor', shape = 'falcon',  skill = 0.96, colorA = { 0.32, 0.94, 0.82 }, colorB = { 0.09, 0.40, 0.38 }, trim = { 1.00, 0.98, 0.72 } },
  { callsign = 'SHADOW REX',    kind = 'bruiser',     shape = 'titan',   skill = 0.93, colorA = { 0.92, 0.44, 0.20 }, colorB = { 0.42, 0.16, 0.08 }, trim = { 1.00, 0.82, 0.28 } },
  { callsign = 'CYBER JADE',    kind = 'interceptor', shape = 'phantom', skill = 0.95, colorA = { 0.28, 0.88, 0.48 }, colorB = { 0.08, 0.42, 0.24 }, trim = { 0.86, 1.00, 0.42 } },
  { callsign = 'STORM AXIS',    kind = 'gunship',     shape = 'falcon',  skill = 0.96, colorA = { 0.48, 0.54, 1.00 }, colorB = { 0.18, 0.20, 0.56 }, trim = { 1.00, 0.90, 0.32 } },
  { callsign = 'VIPER DART',    kind = 'interceptor', shape = 'viper',   skill = 0.97, colorA = { 1.00, 0.42, 0.22 }, colorB = { 0.52, 0.15, 0.08 }, trim = { 1.00, 0.96, 0.80 } },
  { callsign = 'SOLAR FANG',    kind = 'minelayer',   shape = 'phantom', skill = 0.92, colorA = { 1.00, 0.78, 0.22 }, colorB = { 0.54, 0.36, 0.06 }, trim = { 0.36, 0.96, 0.94 } },
  { callsign = 'CRYO MIRA',     kind = 'interceptor', shape = 'falcon',  skill = 0.94, colorA = { 0.54, 0.92, 1.00 }, colorB = { 0.16, 0.42, 0.64 }, trim = { 1.00, 1.00, 1.00 } },
  { callsign = 'ACID JACK',     kind = 'bruiser',     shape = 'titan',   skill = 0.91, colorA = { 0.68, 0.98, 0.24 }, colorB = { 0.26, 0.46, 0.08 }, trim = { 0.86, 0.38, 1.00 } },
  { callsign = 'OMEGA PRIME',   kind = 'ace',         shape = 'viper',   skill = 1.04, colorA = { 1.00, 0.84, 0.22 }, colorB = { 0.62, 0.16, 0.68 }, trim = { 0.36, 0.98, 1.00 } },
}

M.BOT_ROSTER = BOT_ROSTER
M.ENEMY_SPECS = ENEMY_SPECS

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function ceilStage(t)
  if t <= 0 then return 0 end
  if t <= 0.85 then return 1 end
  if t <= 1.7 then return 2 end
  return 3
end

local function makeRng(seed)
  local s = seed or 1337
  return function()
    s = (s * 1103515245 + 12345) % 2147483648
    return s / 2147483648
  end
end

function M.new(opts)
  opts = opts or {}
  local self = setmetatable({}, M)
  self.mode = opts.mode or 'endless' -- 'endless', 'race', 'gp', 'demo'
  self.mapId = opts.mapId or 1
  self.craftId = opts.craftId or 1
  self.craft = crafts.get(self.craftId)
  self.map = tracks.get(self.mapId)
  self.sound = opts.sound or function() end
  self.autoGas = opts.autoGas ~= false
  self.rng = makeRng(opts.seed or (self.mapId * 7919 + self.craftId * 997 + 42))

  -- Rolling track storage: absIndex -> segments[absIndex - segOffset]
  self.segments = {}
  self.segOffset = 0
  self.totalSegments = 0
  self.sector = 1
  self.nextSectorMapId = (self.mapId % #tracks.maps) + 1
  self.lastWarpAbsIdx = 0

  if self.mode == 'endless' or self.mode == 'demo' then
    self.isEndless = true
    self.lastWarpAbsIdx = tracks.appendEndlessSector(self.segments, self.mapId, 1, self.rng)
    self.totalSegments = #self.segments
    self.trackLength = self.totalSegments * SEG_LEN
  else
    self.isEndless = false
    self.segments = tracks.buildCircuit(self.mapId)
    self.totalSegments = #self.segments
    self.trackLength = self.totalSegments * SEG_LEN
  end

  -- Player state
  self.player = {
    x = 0,
    vx = 0,
    z = 3 * SEG_LEN,
    speed = 0,
    alt = 0,
    vz = 0,
    steer = 0,
    roll = 0,
    driftAngle = 0,
    drifting = false,
    driftCharge = 0,
    miniTurbo = 0,
    boostTimer = 0,
    boosting = false,
    padBoost = 0,
    energy = self.craft.energyMax,
    maxEnergy = self.craft.energyMax,
    overdrive = 35,
    fireCd = 0,
    invuln = 0,
    hitFlash = 0,
    muzzleFlash = 0,
    recharging = false,
    bashTimer = 0,
    bashDir = 0,
    landSquash = 0,
    lockTarget = nil,
    alive = true,
  }

  -- Camera & feel
  self.time = 0
  self.raceTime = 0
  self.lapTime = 0
  self.bestLap = nil
  self.countdown = (self.mode == 'demo') and 0 or 2.6
  self.countdownStage = 3
  self.rocketUsed = false
  self.lap = 1
  self.totalLaps = self.map.laps or 3
  self.distance = 0
  self.score = 0
  self.kills = 0
  self.combo = 0
  self.comboTimer = 0
  self.rank = 1
  self.totalRacers = 16
  self.state = 'racing' -- 'racing', 'finished', 'exploded'
  self.finishDelay = 0
  self.shake = 0
  self.hitstop = 0
  self.warpFlash = 0
  self.bannerText = nil
  self.bannerSub = nil
  self.bannerTimer = 0
  self.bgScroll = 0
  self.fovZoom = 0
  self.camRoll = 0
  self.lookYaw = 0
  self.lookPitch = 0
  self.upcomingTurn = 0
  self.upcomingJump = false
  self.lightningFlash = 0

  -- Entities
  self.enemies = {}
  self.shots = {}
  self.enemyShots = {}
  self.orbs = {}
  self.explosions = {}
  self.popups = {}
  self.sparks = {}
  self.weather = {}
  self.spawnTimer = 0
  self.aceSpawnedSector = 0
  self.sectorStart = 0

  -- Initialize weather particles
  for i = 1, 36 do
    self.weather[i] = {
      x = self.rng() * 480,
      y = self.rng() * 272,
      z = 0.4 + self.rng() * 1.2,
    }
  end

  -- Populate initial AI racing bots
  self.nextBotIdx = 0
  if self.isEndless then
    for i = 1, 9 do
      self:spawnEndlessEnemy(self.player.z + 1200 + i * 2100)
    end
  else
    self:spawnRacePack()
  end

  if self.mode == 'demo' then
    self.player.speed = self.craft.topSpeed * 0.85
  end
  self:updateCamera(1)

  return self
end

function M:getSegment(absIdx)
  if self.isEndless then
    local localIdx = absIdx - self.segOffset
    if localIdx < 1 then localIdx = 1 end
    if localIdx > #self.segments then localIdx = #self.segments end
    return self.segments[localIdx]
  else
    local n = #self.segments
    local idx = ((absIdx - 1) % n) + 1
    return self.segments[idx]
  end
end

function M:segmentAtZ(z)
  local absIdx = floor(z / SEG_LEN) + 1
  return self:getSegment(absIdx), absIdx
end

function M:heightAtZ(z)
  local seg = self:segmentAtZ(z)
  local frac = (z % SEG_LEN) / SEG_LEN
  return seg.y1 + (seg.y2 - seg.y1) * frac
end

function M:wrapDeltaZ(targetZ, baseZ)
  local dz = targetZ - baseZ
  if not self.isEndless then
    local half = self.trackLength * 0.5
    if dz > half then dz = dz - self.trackLength
    elseif dz < -half then dz = dz + self.trackLength end
  end
  return dz
end

function M:showBanner(title, sub, duration)
  self.bannerText = title
  self.bannerSub = sub
  self.bannerTimer = duration or 2.2
end

-- Popups stack in a column above the speedometer, so they never cover the road
function M:addPopup(text, color)
  if self.mode == 'demo' then return end
  if #self.popups >= 4 then
    table.remove(self.popups, 1)
  end
  local py = 200
  local newest = self.popups[#self.popups]
  if newest and newest.y > py - 13 then
    for _, existing in ipairs(self.popups) do
      existing.y = existing.y - (newest.y - (py - 13))
    end
  end
  self.popups[#self.popups + 1] = {
    text = text,
    x = 418,
    y = py,
    vy = -24,
    life = 0.85,
    maxLife = 0.85,
    color = color or { 1.0, 0.92, 0.32 },
  }
end

function M:addExplosion(z, x, alt, size, color)
  self.explosions[#self.explosions + 1] = {
    z = z,
    x = x,
    alt = alt or 0,
    size = size or 1.0,
    t = 0,
    duration = 0.55,
    color = color or { 1.0, 0.52, 0.16 },
  }
end

function M:addSparks(sx, sy, count, color, dirX)
  for _ = 1, count do
    if #self.sparks >= 90 then break end
    local ang = (self.rng() - 0.5) * 2.4 + (dirX or 0)
    local spd = 45 + self.rng() * 115
    self.sparks[#self.sparks + 1] = {
      x = sx,
      y = sy,
      vx = cos(ang) * spd + (dirX or 0) * 50,
      vy = -abs(sin(ang) * spd) - 20 - self.rng() * 40,
      life = 0.18 + self.rng() * 0.25,
      color = color or { 1.0, 0.85, 0.35 },
    }
  end
end

function M:spawnRacePack()
  for i = 1, #BOT_ROSTER do
    local bot = BOT_ROSTER[i]
    local kind = bot.kind
    local spec = ENEMY_SPECS[kind]
    -- Staggered starting grid right ahead of player so bots race off the line with you!
    local z = (6 + i * 5) * SEG_LEN
    local lane = ((i % 3) - 1) * 0.48
    local hpScale = 0.85 + self.map.difficulty * 0.12
    local baseSpd = self.craft.topSpeed * self.map.rivalSpeed * spec.speedMul * bot.skill
    self.enemies[#self.enemies + 1] = {
      id = i,
      callsign = bot.callsign,
      shape = bot.shape,
      colorA = bot.colorA,
      colorB = bot.colorB,
      trim = bot.trim,
      kind = kind,
      x = lane,
      targetX = lane,
      vx = 0,
      z = z,
      totalDist = z,
      speed = 0,
      baseSpeed = baseSpd,
      boostTimer = 0,
      hp = floor(spec.hp * hpScale),
      maxHp = floor(spec.hp * hpScale),
      width = spec.width,
      score = spec.score,
      fireCd = 1.6 + self.rng() * 2.2,
      mineCd = 1.8 + self.rng() * 2.4,
      aiTimer = 0.5 + self.rng() * 1.1,
      hitFlash = 0,
      chargeTelegraph = 0,
      respawnTimer = 0,
      alive = true,
      bank = 0,
      overtaken = false,
      lastDz = z - self.player.z,
    }
  end
end

function M:spawnEndlessEnemy(z, forceKind)
  self.nextBotIdx = (self.nextBotIdx % #BOT_ROSTER) + 1
  local bot = BOT_ROSTER[self.nextBotIdx]
  if forceKind == 'ace' then
    bot = BOT_ROSTER[#BOT_ROSTER]
  end
  local kind = forceKind or bot.kind
  if kind == 'ace' and not forceKind then
    kind = 'gunship'
  end
  local spec = ENEMY_SPECS[kind]
  local tierScale = 1.0 + (self.sector - 1) * 0.10
  local lane = (self.rng() * 1.44) - 0.72
  local spd = self.craft.topSpeed * (0.74 + self.map.difficulty * 0.028) * spec.speedMul * bot.skill * min(1.34, 0.94 + self.sector * 0.04)
  self.enemies[#self.enemies + 1] = {
    id = floor(self.rng() * 100000),
    callsign = forceKind == 'ace' and ('ACE ' .. bot.callsign) or bot.callsign,
    shape = bot.shape,
    colorA = bot.colorA,
    colorB = bot.colorB,
    trim = bot.trim,
    kind = kind,
    x = lane,
    targetX = lane,
    vx = 0,
    z = z,
    totalDist = z,
    speed = spd * 0.9,
    baseSpeed = spd,
    boostTimer = 0,
    hp = floor(spec.hp * tierScale),
    maxHp = floor(spec.hp * tierScale),
    width = spec.width,
    score = floor(spec.score * tierScale),
    fireCd = 1.2 + self.rng() * 2.0,
    mineCd = 1.5 + self.rng() * 2.2,
    aiTimer = 0.4 + self.rng() * 1.1,
    hitFlash = 0,
    chargeTelegraph = 0,
    respawnTimer = 0,
    alive = true,
    bank = 0,
    overtaken = false,
    lastDz = z - self.player.z,
  }
end

function M:getStandings()
  local list = {}
  local myDist = self.isEndless and self.player.z or ((self.lap - 1) * self.trackLength + self.player.z)
  list[1] = {
    isPlayer = true,
    callsign = 'YOU (' .. self.craft.name .. ')',
    shortName = 'YOU',
    dist = myDist,
    alive = self.player.alive,
  }
  for _, e in ipairs(self.enemies) do
    list[#list + 1] = {
      isPlayer = false,
      id = e.id,
      callsign = e.callsign or ENEMY_SPECS[e.kind].name,
      shortName = e.callsign or ENEMY_SPECS[e.kind].name,
      dist = e.totalDist,
      alive = e.alive,
      kind = e.kind,
    }
  end
  table.sort(list, function(a, b) return a.dist > b.dist end)
  return list
end

function M:ensureEndlessRoad()
  if not self.isEndless then return end
  local playerAbs = floor(self.player.z / SEG_LEN) + 1

  -- Prune far-behind segments first to keep memory strictly bounded forever
  local localPlayer = playerAbs - self.segOffset
  if localPlayer > 90 then
    local trim = localPlayer - 40
    local kept = {}
    for i = trim + 1, #self.segments do
      kept[#kept + 1] = self.segments[i]
    end
    self.segments = kept
    self.segOffset = self.segOffset + trim
  end

  local headAbs = self.segOffset + #self.segments
  -- Append next map's sector ahead of the player seamlessly
  while headAbs - playerAbs < 320 do
    local nextSector = self.sector + 1
    local genMapId = self.nextSectorMapId
    local localWarp = tracks.appendEndlessSector(self.segments, genMapId, nextSector, self.rng, self.segOffset)
    self.lastWarpAbsIdx = self.segOffset + localWarp
    self.nextSectorMapId = (genMapId % #tracks.maps) + 1
    headAbs = self.segOffset + #self.segments
    self.totalSegments = headAbs
    self.trackLength = headAbs * SEG_LEN
  end
end

function M:damagePlayer(amount, soundName)
  local p = self.player
  if not p.alive or p.invuln > 0 or self.mode == 'demo' then return end
  p.energy = p.energy - amount
  p.hitFlash = 0.25
  p.invuln = 0.55
  self.shake = max(self.shake, 7)
  self.combo = 0
  self.comboTimer = 0
  self.sound(soundName or 'hit')

  if p.energy <= 0 then
    p.energy = 0
    p.alive = false
    p.speed = 0
    self.state = 'exploded'
    self.finishDelay = 1.6
    self.shake = 14
    self:addExplosion(p.z, p.x, p.alt, 1.8, { 1.0, 0.35, 0.15 })
    self.sound('explode')
    self:showBanner('MACHINE DESTROYED', 'ENERGY DEPLETED', 2.4)
  end
end

function M:killEnemy(e)
  if not e.alive then return end
  e.alive = false
  self.kills = self.kills + 1
  self.combo = min(8, self.combo + 1)
  self.comboTimer = 4.2
  local pts = e.score * self.combo
  self.score = self.score + pts

  local p = self.player
  local energyGain = (e.kind == 'ace') and 45 or (e.kind == 'bruiser' and 26 or 18)
  p.energy = min(p.maxEnergy, p.energy + energyGain)
  p.overdrive = min(100, p.overdrive + (e.kind == 'ace' and 100 or 26))

  self.shake = max(self.shake, e.kind == 'ace' and 8 or 3)
  self.hitstop = 0.025
  self:addExplosion(e.z, e.x, 0, e.kind == 'ace' and 1.7 or 1.25, ENEMY_SPECS[e.kind].colorA)
  self:addPopup('+' .. pts .. (self.combo > 1 and (' X' .. self.combo) or ' KO!'), { 1.0, 0.9, 0.28 })
  self.sound('explode')

  if e.kind == 'ace' then
    self:showBanner('SECTOR ACE DESTROYED!', '+' .. pts .. ' BOUNTY', 1.8)
  end

  -- Drop collectible energy orb on the track
  self.orbs[#self.orbs + 1] = {
    z = e.z + 320,
    x = clamp(e.x, -0.78, 0.78),
    value = 22,
    t = 0,
    alive = true,
  }

  -- Splash damage to nearby enemies
  for _, other in ipairs(self.enemies) do
    if other.alive and other ~= e then
      local dz = abs(self:wrapDeltaZ(other.z, e.z))
      if dz < 650 and abs(other.x - e.x) < 0.55 then
        other.hp = other.hp - 28
        other.hitFlash = 0.2
        if other.hp <= 0 then
          self:killEnemy(other)
        end
      end
    end
  end

  -- In circuit races, KO'd rivals respawn further ahead after a delay so combat stays lively
  if not self.isEndless then
    e.respawnTimer = 6.5
  end
end

function M:firePrimary()
  local p = self.player
  local c = self.craft
  if p.fireCd > 0 or not p.alive then return end
  p.fireCd = c.fireRate
  p.muzzleFlash = 0.08
  local spd = max(p.speed, c.topSpeed * 0.7) + 18500
  local baseZ = p.z + 240

  if c.weaponKind == 'twin' then
    for _, ox in ipairs({ -0.14, 0.14 }) do
      self.shots[#self.shots + 1] = {
        x = p.x + ox, z = baseZ, alt = p.alt, vx = 0, speed = spd,
        dmg = c.damage, kind = 'plasma', life = 0.95, color = c.colors.laser, target = p.lockTarget,
      }
    end
    self.sound('laser')
  elseif c.weaponKind == 'tri' then
    for _, ox in ipairs({ -0.20, 0, 0.20 }) do
      self.shots[#self.shots + 1] = {
        x = p.x + ox, z = baseZ, alt = p.alt, vx = ox * 0.45, speed = spd + 1500,
        dmg = c.damage, kind = 'laser', life = 0.85, color = c.colors.laser, target = p.lockTarget,
      }
    end
    self.sound('laser')
  elseif c.weaponKind == 'rail' then
    self.shots[#self.shots + 1] = {
      x = p.x, z = baseZ, alt = p.alt, vx = 0, speed = spd + 4500,
      dmg = c.damage, kind = 'rail', pierce = true, life = 1.0, color = c.colors.laser, target = p.lockTarget,
    }
    self.sound('rail')
  else -- seeker
    for _, ox in ipairs({ -0.16, 0.16 }) do
      self.shots[#self.shots + 1] = {
        x = p.x + ox, z = baseZ, alt = p.alt, vx = 0, speed = spd,
        dmg = c.damage, kind = 'seeker', homing = 3.2, life = 1.05, color = c.colors.laser, target = p.lockTarget,
      }
    end
    self.sound('laser')
  end
end

function M:fireOverdrive()
  local p = self.player
  if not p.alive or p.overdrive < 100 then return false end
  p.overdrive = 0
  self.shake = max(self.shake, 7)
  self.sound('missile')
  self:showBanner('OVERDRIVE SALVO!', 'HOMING MISSILES LAUNCHED', 1.2)

  -- Collect up to craft.missileCount targets ahead
  local candidates = {}
  for _, e in ipairs(self.enemies) do
    if e.alive then
      local dz = self:wrapDeltaZ(e.z, p.z)
      if dz > 200 and dz < 22000 then
        candidates[#candidates + 1] = { e = e, dz = dz }
      end
    end
  end
  table.sort(candidates, function(a, b) return a.dz < b.dz end)

  local count = self.craft.missileCount
  for i = 1, count do
    local target = (#candidates > 0) and candidates[((i - 1) % #candidates) + 1].e or nil
    local spread = (i - (count + 1) * 0.5) * 0.16
    self.shots[#self.shots + 1] = {
      x = p.x + spread,
      z = p.z + 220,
      alt = p.alt + 18,
      vx = spread * 1.4,
      speed = max(p.speed, self.craft.topSpeed) + 15000,
      dmg = 68,
      kind = 'missile',
      homing = 6.5,
      life = 1.65,
      color = { 1.0, 0.88, 0.25 },
      target = target,
    }
  end

  -- EMP blast clears incoming enemy shots & nearby mines
  self.enemyShots = {}
  local curIdx = floor(p.z / SEG_LEN) + 1
  for offset = 0, 24 do
    local seg = self:getSegment(curIdx + offset)
    for _, pad in ipairs(seg.pads) do
      if pad.kind == 'mine' and pad.alive then
        pad.alive = false
        self:addExplosion((curIdx + offset) * SEG_LEN, pad.x, 0, 0.8, { 0.7, 1.0, 0.3 })
      end
    end
  end
  return true
end

function M:computeAutopilotInput()
  local p = self.player
  local seg, absIdx = self:segmentAtZ(p.z)
  local ahead = self:getSegment(absIdx + 10)
  local desiredX = clamp(-ahead.curve * 0.12, -0.55, 0.55)
  local steer = clamp((desiredX - p.x) * 3.2, -1, 1)
  local fire = (p.lockTarget ~= nil) and (sin(self.time * 6) > -0.2)
  local boost = (p.energy > 55 and abs(seg.curve) < 1.5)
  return {
    steer = steer,
    gas = true,
    brake = false,
    up = false,
    fire = fire,
    boost = boost,
    drift = abs(ahead.curve) > 3.0,
    driftPressed = false,
    missile = p.overdrive >= 100 and p.lockTarget ~= nil,
  }
end

function M:updateLockTarget()
  local p = self.player
  local best, bestScore = nil, 1e9
  for _, e in ipairs(self.enemies) do
    if e.alive then
      local dz = self:wrapDeltaZ(e.z, p.z)
      if dz > 260 and dz < 16500 then
        local dx = abs(e.x - p.x)
        if dx < 0.74 then
          local sc = dz + dx * 6500
          if sc < bestScore then
            best, bestScore = e, sc
          end
        end
      end
    end
  end
  p.lockTarget = best
end

function M:updateUpcomingIndicator(absIdx)
  local sumCurve = 0
  local hasJump = false
  for i = 14, 64 do
    local seg = self:getSegment(absIdx + i)
    sumCurve = sumCurve + seg.curve
    for _, pad in ipairs(seg.pads) do
      if pad.kind == 'jump' then hasJump = true end
    end
  end
  self.upcomingTurn = sumCurve / 51
  self.upcomingJump = hasJump
end

-- Turn and tilt the camera toward the road ahead, so curves and slopes stay on the screen
function M:updateCamera(dt)
  local z = self.player.z
  local absIdx = floor(z / SEG_LEN) + 1
  local heading, offset = 0, 0
  for i = 0, LOOK_SEGS - 1 do
    heading = heading + self:getSegment(absIdx + i).curve * tracks.CURVE_SCALE
    offset = offset + heading
  end
  local dist = LOOK_SEGS * SEG_LEN
  local slope = (self:heightAtZ(z + dist) - self:heightAtZ(z)) / dist
  local ease = min(1, dt * 4)
  self.lookYaw = self.lookYaw + (clamp(offset / dist * 0.55, -0.34, 0.34) - self.lookYaw) * ease
  self.lookPitch = self.lookPitch + (clamp(slope * 85, -24, 24) - self.lookPitch) * ease
end

-- Apply Boost, Recharge, Jump and Mine pads under the player
function M:touchPads(seg, absIdx, dt, speedRatio)
  local p = self.player
  for _, pad in ipairs(seg.pads) do
    if abs(p.x - pad.x) < pad.w + 0.12 then
      if pad.kind == 'boost' then
        if p.padBoost < 0.45 then
          self.sound('pad')
          self.score = self.score + 80
          p.overdrive = min(100, p.overdrive + 5)
          self:addPopup('BOOST!', { 1.0, 0.94, 0.35 })
        end
        p.padBoost = 0.85
        p.speed = max(p.speed, self.craft.topSpeed + PAD_BONUS * 0.8)
      elseif pad.kind == 'recharge' and not p.recharging then
        p.recharging = true
        local before = p.energy
        p.energy = min(p.maxEnergy, p.energy + 54 * dt)
        if before < p.maxEnergy - 1 and floor(self.time * 10) ~= floor((self.time - dt) * 10) then
          self.sound('recharge')
        end
      elseif pad.kind == 'jump' and p.alt <= 4 and p.vz <= 0 then
        p.vz = 920 + speedRatio * 260
        p.padBoost = max(p.padBoost, 0.55)
        self.sound('jump')
        self:addPopup('HYPER JUMP!', { 0.45, 0.96, 1.0 })
      elseif pad.kind == 'mine' and pad.alive then
        pad.alive = false
        self:addExplosion((absIdx - 1) * SEG_LEN, pad.x, 0, 1.1, { 0.72, 1.0, 0.25 })
        self:damagePlayer(22, 'explode')
        p.speed = p.speed * 0.72
      end
    end
  end
end

function M:update(dt, input)
  dt = min(dt, 0.05)
  self.time = self.time + dt

  if self.hitstop > 0 then
    self.hitstop = max(0, self.hitstop - dt)
    return
  end

  self.shake = max(0, self.shake - dt * 24)
  self.warpFlash = max(0, self.warpFlash - dt * 1.8)
  self.lightningFlash = max(0, self.lightningFlash - dt * 3.2)
  if self.bannerTimer > 0 then
    self.bannerTimer = max(0, self.bannerTimer - dt)
  end

  if self.map.id == 6 and self.rng() < dt * 0.16 then
    self.lightningFlash = 0.85
  end

  if self.mode == 'demo' then
    input = self:computeAutopilotInput()
  else
    input = input or {}
  end

  -- Countdown sequence before racing begins
  if self.countdown > 0 then
    local prevStage = ceilStage(self.countdown)
    self.countdown = max(0, self.countdown - dt)
    local curStage = ceilStage(self.countdown)
    if curStage ~= prevStage then
      if curStage > 0 then
        self.sound('count')
      else
        self.sound('go')
        self:showBanner('GO!!', self.map.name, 1.1)
      end
    end
    -- Rocket start window right before GO!
    if self.countdown < 0.38 and not self.rocketUsed and (input.boost or input.fire) then
      self.rocketUsed = true
      self.player.padBoost = 0.9
      self.player.speed = self.craft.topSpeed * 0.55
      self:addPopup('ROCKET START!', { 0.45, 0.98, 1.0 })
      self.sound('boost')
    end
    self:updateWeather(dt, 0.1)
    return
  end

  local p = self.player
  local c = self.craft

  if self.state ~= 'racing' then
    self.finishDelay = max(0, self.finishDelay - dt)
    p.speed = max(0, p.speed - c.accel * 0.9 * dt)
    p.z = p.z + p.speed * dt
    self:updateExplosionsAndFx(dt)
    self:updateCamera(dt)
    self:updateWeather(dt, p.speed / c.topSpeed)
    return
  end

  self.raceTime = self.raceTime + dt
  self.lapTime = self.lapTime + dt
  p.fireCd = max(0, p.fireCd - dt)
  p.invuln = max(0, p.invuln - dt)
  p.hitFlash = max(0, p.hitFlash - dt)
  p.muzzleFlash = max(0, p.muzzleFlash - dt)
  p.bashTimer = max(0, p.bashTimer - dt)
  p.landSquash = max(0, p.landSquash - dt * 4.5)
  p.miniTurbo = max(0, p.miniTurbo - dt)
  p.padBoost = max(0, p.padBoost - dt)
  p.boostTimer = max(0, p.boostTimer - dt)

  if self.comboTimer > 0 then
    self.comboTimer = self.comboTimer - dt
    if self.comboTimer <= 0 then self.combo = 0 end
  end

  -- Passive tiny overdrive trickle
  p.overdrive = min(100, p.overdrive + dt * 2.2)

  local prevZ = p.z
  local prevSeg, prevAbsIdx = self:segmentAtZ(prevZ)
  local prevSlope = (prevSeg.y2 - prevSeg.y1) / SEG_LEN

  -- Boost logic (F-Zero shield-fueled turbo!)
  local wantBoost = input.boost and p.energy > 6
  if wantBoost then
    if not p.boosting then
      self.sound('boost')
      self.shake = max(self.shake, 3.2)
    end
    p.boosting = true
    p.energy = max(1, p.energy - 22 * dt)
    p.boostTimer = 0.15
  else
    p.boosting = false
  end

  -- Compute target top speed
  local speedCap = c.topSpeed * (self.isEndless and (1.0 + min(0.15, (self.sector - 1) * 0.02)) or 1.0)
  if input.up then speedCap = speedCap * 1.04 end
  local turbo = p.boostTimer > 0 and c.boostBonus or 0
  local pad = p.padBoost > 0 and PAD_BONUS or 0
  local mini = p.miniTurbo > 0 and MINI_TURBO_BONUS or 0
  local strongest = max(turbo, pad, mini)
  speedCap = speedCap + strongest + (turbo + pad + mini - strongest) * BOOST_STACK

  -- Acceleration / Braking / Coasting
  local gasOn = self.autoGas or input.gas or input.up
  if input.brake then
    p.speed = max(0, p.speed - c.accel * 1.75 * dt)
  elseif p.boostTimer > 0 or p.padBoost > 0 then
    p.speed = min(speedCap, p.speed + c.accel * 2.35 * dt)
  elseif gasOn then
    if p.speed < speedCap then
      p.speed = min(speedCap, p.speed + c.accel * dt)
    else
      p.speed = max(speedCap, p.speed - c.accel * 0.85 * dt)
    end
  else
    p.speed = max(0, p.speed - c.accel * 0.45 * dt)
  end

  -- Slight slope physics (downhill feels faster, steep uphill pushes engine)
  if p.alt <= 0 then
    p.speed = clamp(p.speed - prevSlope * 320 * dt, 0, speedCap + 1000)
  end

  local speedRatio = clamp(p.speed / c.topSpeed, 0, 1.6)

  -- Steering, Hover Drift & Centrifugal Force
  local steerIn = clamp(input.steer or 0, -1, 1)
  p.steer = p.steer + (steerIn - p.steer) * min(1, dt * 14)

  -- Side-bash trigger on fresh drift tap
  if input.driftPressed and p.bashTimer <= 0 and abs(steerIn) > 0.2 then
    p.bashTimer = 0.22
    p.bashDir = steerIn > 0 and 1 or -1
    p.vx = p.vx + p.bashDir * 2.6
    self.sound('bash')
  end

  local isDrifting = input.drift and speedRatio > 0.45 and abs(steerIn) > 0.15 and p.alt <= 0
  if isDrifting then
    p.drifting = true
    p.driftCharge = min(1.5, p.driftCharge + dt)
    p.driftAngle = p.driftAngle + (steerIn * 1.0 - p.driftAngle) * min(1, dt * 9)
    p.overdrive = min(100, p.overdrive + dt * 5.5)
    if self.rng() < dt * 32 then
      self:addSparks(240 - steerIn * 14, 224, 1, p.driftCharge >= 0.55 and { 0.4, 0.96, 1.0 } or { 1.0, 0.8, 0.3 }, -steerIn)
    end
  else
    if p.drifting and p.driftCharge >= 0.55 then
      p.miniTurbo = 0.65
      p.energy = min(p.maxEnergy, p.energy + 6)
      self.score = self.score + 150
      self:addPopup('DRIFT BOOST!', { 0.48, 0.98, 1.0 })
      self.sound('pad')
    end
    p.drifting = false
    p.driftCharge = 0
    p.driftAngle = p.driftAngle * max(0, 1 - dt * 10)
  end

  local grip = c.grip * self.map.gripMul
  local turnAuthority = (isDrifting and c.driftTurn or 1.0) * (1.6 + 0.55 * grip)
  local airControl = (p.alt > 0) and 0.65 or 1.0
  local targetVx = steerIn * turnAuthority * (0.35 + 0.72 * min(1.15, speedRatio)) * airControl
  local damp = (p.alt > 0) and 3.5 or (isDrifting and 7.2 or (6.0 * grip))
  p.vx = p.vx + (targetVx - p.vx) * min(1, dt * damp)

  -- Centrifugal pull on curves (reduced when carving a hover-drift!)
  local driftRelief = isDrifting and 0.48 or 1.0
  local cent = (speedRatio * speedRatio) * prevSeg.curve * c.centrifugal * 0.46 * driftRelief
  if p.alt <= 0 then
    p.x = p.x + (p.vx - cent) * dt
  else
    p.x = p.x + p.vx * dt
  end

  -- Smooth camera banking & FOV stretch
  local targetRoll = clamp(p.steer * 0.08 + p.driftAngle * 0.07 - prevSeg.curve * 0.008 * speedRatio, -0.18, 0.18)
  self.camRoll = self.camRoll + (targetRoll - self.camRoll) * min(1, dt * 8)
  p.roll = p.roll + ((p.steer * 0.55 + p.driftAngle * 0.45) - p.roll) * min(1, dt * 12)

  local targetZoom = (p.boostTimer > 0 or p.padBoost > 0) and 0.16 or (p.miniTurbo > 0 and 0.08 or 0)
  self.fovZoom = self.fovZoom + (targetZoom - self.fovZoom) * min(1, dt * 7)

  -- Magnetic guardrail bounce at track boundaries
  if p.x < -1.02 or p.x > 1.02 then
    local wallSide = p.x < 0 and -1 or 1
    p.x = wallSide * 1.02
    p.vx = -wallSide * 1.15
    p.speed = p.speed * 0.90
    self:addSparks(240 + wallSide * 26, 218, 5, { 1.0, 0.78, 0.3 }, -wallSide)
    if p.invuln <= 0 and speedRatio > 0.4 then
      self:damagePlayer(7, 'scrape')
      p.invuln = 0.28
    end
  end

  -- Advance forward along track
  local stepZ = p.speed * dt
  p.z = p.z + stepZ
  self.distance = self.distance + stepZ * 0.045 -- scaled meters

  -- Endless distance scoring
  if self.isEndless and self.mode ~= 'demo' then
    self.score = self.score + floor(stepZ * 0.012 * max(1, self.combo))
  end

  -- Parallax horizon shift from curves
  self.bgScroll = self.bgScroll + prevSeg.curve * speedRatio * dt * 26

  -- Handle circuit lap wrap vs endless sector streaming
  if not self.isEndless then
    if p.z >= self.trackLength then
      p.z = p.z - self.trackLength
      if not self.bestLap or self.lapTime < self.bestLap then
        self.bestLap = self.lapTime
      end
      self.lapTime = 0
      self.lap = self.lap + 1
      if self.lap > self.totalLaps then
        self.state = 'finished'
        self.finishDelay = 1.6
        self.sound('win')
        self:showBanner('RACE FINISH!', self:rankLabel(self.rank) .. ' PLACE', 2.8)
      else
        self.sound('lap')
        self:showBanner(self.lap == self.totalLaps and 'FINAL LAP!' or ('LAP ' .. self.lap .. '/' .. self.totalLaps), 'PUSH TO THE LIMIT', 1.5)
      end
    end
  else
    self:ensureEndlessRoad()
  end

  -- Vertical jump / anti-grav suspension physics
  local curSeg, curAbsIdx = self:segmentAtZ(p.z)
  if p.alt > 0 or p.vz > 0 then
    local dive = input.up and 1.45 or 1.0
    p.alt = p.alt + p.vz * dt
    p.vz = p.vz - 2250 * self.map.gravityMul * dive * dt
    if p.alt <= 0 then
      p.alt = 0
      if p.vz < -260 then
        p.landSquash = 1.0
        self.shake = max(self.shake, 3.2)
        self.sound('land')
      end
      p.vz = 0
    end
  end

  -- Process the pads of every segment crossed in this step, so a slow frame cannot skip one
  p.recharging = false
  local crossed = curAbsIdx - prevAbsIdx
  if crossed < 0 then crossed = crossed + #self.segments end
  for idx = curAbsIdx - max(0, crossed - 1), curAbsIdx do
    if p.alt < 32 then self:touchPads(self:getSegment(idx), idx, dt, speedRatio) end
  end

  -- Check Endless Warp Gate crossing (seamless transition through all 10 maps!)
  if self.isEndless and curAbsIdx > prevAbsIdx then
    for idx = prevAbsIdx + 1, curAbsIdx do
      local seg = self:getSegment(idx)
      if seg.isWarp and not seg.warped then
        seg.warped = true
        self.sector = self.sector + 1
        self.sectorStart = self.distance
        self.mapId = seg.nextMapId or ((self.mapId % #tracks.maps) + 1)
        self.map = tracks.get(self.mapId)
        self.warpFlash = 1.0
        p.energy = min(p.maxEnergy, p.energy + 32)
        p.padBoost = max(p.padBoost, 1.1)
        local bonus = 1500 * self.sector
        self.score = self.score + bonus
        self.sound('warp')
        self:showBanner('WARP: ' .. self.map.name, 'SECTOR ' .. self.sector .. '   +' .. bonus, 2.5)
      end
    end
  end

  -- Combat: update lock target, primary fire, overdrive missiles
  self:updateLockTarget()
  if input.fire then self:firePrimary() end
  if input.missile then self:fireOverdrive() end

  -- Update enemies, shots, enemy shots, orbs, fx
  self:updateEnemies(dt)
  self:updateShots(dt)
  self:updateEnemyShots(dt)
  self:updateOrbs(dt)
  self:updateExplosionsAndFx(dt)
  self:updateWeather(dt, speedRatio)
  self:updateUpcomingIndicator(curAbsIdx)
  self:updateCamera(dt)

  -- Endless enemy wave spawner + Sector Ace Boss
  if self.isEndless then
    self.spawnTimer = self.spawnTimer - dt
    local liveCount = 0
    for _, e in ipairs(self.enemies) do
      if e.alive then liveCount = liveCount + 1 end
    end
    if self.spawnTimer <= 0 and liveCount < min(11, 6 + self.sector) then
      self.spawnTimer = max(0.55, 1.45 - self.sector * 0.08)
      self:spawnEndlessEnemy(p.z + SPAWN_AHEAD + self.rng() * 7500)
    end
    -- Spawn a Sector Ace near the middle of every sector
    if self.aceSpawnedSector < self.sector and self.distance > self.sectorStart + 1800 then
      self.aceSpawnedSector = self.sector
      self:spawnEndlessEnemy(p.z + SPAWN_AHEAD, 'ace')
      if self.mode ~= 'demo' then
        self:showBanner('WARNING: SECTOR ACE!', 'DESTROY FOR MEGA BOUNTY', 1.6)
        self.sound('warning')
      end
    end
  else
    -- Compute race rank
    local myDist = (self.lap - 1) * self.trackLength + p.z
    local aheadCount = 0
    for _, e in ipairs(self.enemies) do
      if e.totalDist > myDist then aheadCount = aheadCount + 1 end
    end
    self.rank = aheadCount + 1
  end
end

function M:rankLabel(r)
  if r == 1 then return '1ST' end
  if r == 2 then return '2ND' end
  if r == 3 then return '3RD' end
  return tostring(r) .. 'TH'
end

function M:updateEnemies(dt)
  local p = self.player
  local aggro = self.map.rivalAggro
  local kept = {}

  for _, e in ipairs(self.enemies) do
    if not e.alive then
      if not self.isEndless then
        e.respawnTimer = e.respawnTimer - dt
        if e.respawnTimer <= 0 then
          e.alive = true
          e.hp = e.maxHp
          e.z = (p.z + SPAWN_AHEAD + self.rng() * 5000) % self.trackLength
          e.x = (self.rng() * 1.4) - 0.7
          e.speed = e.baseSpeed * 0.85
          e.boostTimer = 0
          e.overtaken = false
          e.lastDz = self:wrapDeltaZ(e.z, p.z)
        end
        kept[#kept + 1] = e
      end
    else
      e.hitFlash = max(0, e.hitFlash - dt)
      e.boostTimer = max(0, (e.boostTimer or 0) - dt)
      e.aiTimer = e.aiTimer - dt
      local dz = self:wrapDeltaZ(e.z, p.z)
      local eSeg, eAbsIdx = self:segmentAtZ(e.z)
      local aheadSeg = self:getSegment(eAbsIdx + 8)

      -- Bots hit boost pads & dodge mines on the track just like a real racer!
      for _, pad in ipairs(eSeg.pads) do
        if pad.kind == 'boost' and abs(e.x - pad.x) < pad.w + 0.14 then
          e.boostTimer = max(e.boostTimer, 0.75)
        end
      end

      -- Dynamic racing pace + AI turbo bursts on straights
      local targetSpd = e.baseSpeed
      if abs(aheadSeg.curve) < 1.2 and e.boostTimer <= 0 and self.rng() < dt * (0.18 + aggro * 0.2) then
        e.boostTimer = 0.85
      end
      if e.boostTimer > 0 then
        targetSpd = targetSpd * 1.24
      end

      if self.isEndless then
        if e.kind == 'ace' and dz > 2400 and dz < 9500 then
          targetSpd = max(p.speed * 0.95, targetSpd)
        elseif dz > 16000 then
          targetSpd = e.baseSpeed * 0.72
        elseif dz < -400 and dz > -2200 and self.rng() < dt * 0.4 then
          -- Bots behind you can surge to overtake you!
          e.boostTimer = max(e.boostTimer, 0.8)
        end
      else
        if dz < -3200 then targetSpd = targetSpd * 1.15
        elseif dz > 8500 then targetSpd = targetSpd * 0.90 end
      end
      e.speed = e.speed + (targetSpd - e.speed) * min(1, dt * 3.4)

      -- Smart racing-line AI: carve inside apex on curves, hunt boost pads, dodge mines, duel player
      if e.aiTimer <= 0 then
        e.aiTimer = 0.55 + self.rng() * 0.95
        local desired = nil

        -- Look ahead for mines to dodge or boost pads to grab
        for look = 3, 12 do
          local lseg = self:getSegment(eAbsIdx + look)
          for _, pad in ipairs(lseg.pads) do
            if pad.kind == 'mine' and pad.alive and abs(pad.x - e.x) < 0.34 then
              desired = (pad.x > 0) and clamp(pad.x - 0.55, -0.82, 0.82) or clamp(pad.x + 0.55, -0.82, 0.82)
              break
            elseif pad.kind == 'boost' and abs(pad.x - e.x) < 0.55 then
              desired = pad.x
            end
          end
          if desired then break end
        end

        if not desired then
          if e.kind == 'bruiser' and dz > 100 and dz < 4200 then
            desired = clamp(p.x, -0.78, 0.78)
          elseif e.kind == 'ace' and dz > 0 and dz < 8000 then
            desired = clamp(p.x + (self.rng() - 0.5) * 0.50, -0.78, 0.78)
          elseif abs(aheadSeg.curve) > 2.2 then
            -- Take the inside apex of sharp turns!
            desired = clamp(aheadSeg.curve > 0 and 0.52 or -0.52, -0.78, 0.78)
          else
            desired = (self.rng() * 1.52) - 0.76
          end
        end
        e.targetX = desired
      end

      -- Subtle bot-to-bot lane separation so packs fan out cleanly
      for _, other in ipairs(self.enemies) do
        if other ~= e and other.alive then
          local odz = abs(self:wrapDeltaZ(other.z, e.z))
          if odz < 460 and abs(other.x - e.x) < 0.36 then
            local away = (e.x >= other.x) and 0.45 or -0.45
            e.targetX = clamp(e.x + away, -0.82, 0.82)
          end
        end
      end

      local dxMove = clamp((e.targetX - e.x) * 2.8, -2.0, 2.0)
      e.vx = e.vx + (dxMove - e.vx) * min(1, dt * 6)
      e.x = clamp(e.x + e.vx * dt, -0.88, 0.88)
      e.bank = clamp(e.vx * 0.35 + eSeg.curve * 0.04, -0.65, 0.65)

      local step = e.speed * dt
      e.z = e.z + step
      e.totalDist = e.totalDist + step
      if not self.isEndless and e.z >= self.trackLength then
        e.z = e.z - self.trackLength
      end

      -- Detect clean overtake!
      local newDz = self:wrapDeltaZ(e.z, p.z)
      if e.lastDz and e.lastDz > 0 and newDz <= 0 and abs(e.lastDz - newDz) < 4000 and not e.overtaken and self.mode ~= 'demo' then
        e.overtaken = true
        self.score = self.score + 150
        p.overdrive = min(100, p.overdrive + 6)
        self:addPopup('PASS! +150', { 0.48, 0.98, 1.0 })
      elseif newDz > 600 then
        e.overtaken = false
      end
      e.lastDz = newDz

      -- Enemy weapon firing (telegraphed red plasma bolts!)
      local spec = ENEMY_SPECS[e.kind]
      if spec.fireRate > 0 and newDz > 1400 and newDz < 10500 and self.mode ~= 'demo' then
        e.fireCd = e.fireCd - dt * (0.7 + aggro * 0.8)
        if e.fireCd < 0.45 and e.fireCd > 0 then
          e.chargeTelegraph = 1 - (e.fireCd / 0.45)
        else
          e.chargeTelegraph = 0
        end
        if e.fireCd <= 0 then
          e.fireCd = spec.fireRate * (0.85 + self.rng() * 0.4)
          e.chargeTelegraph = 0
          local shots = (e.kind == 'ace') and { -0.18, 0.18 } or { 0 }
          for _, ox in ipairs(shots) do
            self.enemyShots[#self.enemyShots + 1] = {
              x = clamp(e.x + ox, -0.85, 0.85),
              z = e.z - 180,
              speed = max(1500, e.speed - 4000),
              life = 2.6,
              color = e.kind == 'ace' and { 1.0, 0.35, 0.95 } or { 1.0, 0.25, 0.25 },
            }
          end
          self.sound('enemy_fire')
        end
      else
        e.chargeTelegraph = 0
      end

      -- Minelayer drops track mines
      if spec.mineRate > 0 and newDz > 1600 and newDz < 11000 then
        e.mineCd = e.mineCd - dt
        if e.mineCd <= 0 then
          e.mineCd = spec.mineRate
          local seg = self:segmentAtZ(e.z - 220)
          if #seg.pads < 3 then
            seg.pads[#seg.pads + 1] = { x = clamp(e.x, -0.78, 0.78), w = 0.16, kind = 'mine', alive = true }
          end
        end
      end

      -- Player vs Bot collision / F-Zero Side-Bash!
      if abs(newDz) < 260 and abs(e.x - p.x) < (e.width + 0.18) and p.alt < 42 then
        local pushDir = (e.x >= p.x) and 1 or -1
        if p.bashTimer > 0 or p.boostTimer > 0 or p.padBoost > 0 then
          -- Aggressive F-Zero Side Bash / Boost Ram!
          local bashDmg = floor(34 * self.craft.bashForce)
          e.hp = e.hp - bashDmg
          e.hitFlash = 0.22
          e.vx = pushDir * 3.8
          e.x = clamp(e.x + pushDir * 0.25, -0.88, 0.88)
          self.shake = max(self.shake, 5.5)
          self:addSparks(240 + pushDir * 20, 210, 10, { 0.45, 0.96, 1.0 }, pushDir)
          self.sound('bash')
          if e.hp <= 0 then
            self:killEnemy(e)
          else
            self:addPopup('BASH!', { 0.5, 0.98, 1.0 })
          end
        else
          -- Mutual bump
          p.vx = -pushDir * 1.9
          e.vx = pushDir * 1.9
          p.x = clamp(p.x - pushDir * 0.12, -0.96, 0.96)
          p.speed = p.speed * 0.88
          self:addSparks(240 + pushDir * 16, 214, 7, { 1.0, 0.82, 0.3 }, -pushDir)
          self:damagePlayer(e.kind == 'bruiser' and 18 or 12, 'scrape')
        end
      end

      -- Keep bot unless far behind in Endless
      if not self.isEndless or newDz > -2400 then
        kept[#kept + 1] = e
      end
    end
  end
  self.enemies = kept
end

function M:updateShots(dt)
  local kept = {}
  for _, s in ipairs(self.shots) do
    s.life = s.life - dt
    if s.life > 0 then
      -- Homing guidance
      if s.homing and s.target and s.target.alive then
        local dx = s.target.x - s.x
        s.x = s.x + clamp(dx * s.homing, -3.5, 3.5) * dt
      else
        s.x = s.x + (s.vx or 0) * dt
      end

      local prevZ = s.z
      s.z = s.z + s.speed * dt
      if not self.isEndless and s.z >= self.trackLength then
        s.z = s.z - self.trackLength
      end

      local hit = false
      -- Check hit against enemies along swept z segment
      for _, e in ipairs(self.enemies) do
        if e.alive then
          local dz = self:wrapDeltaZ(e.z, s.z)
          local prevDz = self:wrapDeltaZ(e.z, prevZ)
          local crossed = (prevDz >= -140 and dz <= 320) or abs(dz) < 340
          if crossed and abs(e.x - s.x) < (e.width + (s.kind == 'rail' and 0.22 or 0.16)) then
            e.hp = e.hp - s.dmg
            e.hitFlash = 0.14
            self.score = self.score + 20
            self.sound('enemy_hit')
            if e.hp <= 0 then
              self:killEnemy(e)
            end
            if not s.pierce then
              hit = true
              break
            end
          end
        end
      end

      -- Shots can also detonate mines on the road!
      if not hit then
        local seg = self:segmentAtZ(s.z)
        for _, pad in ipairs(seg.pads) do
          if pad.kind == 'mine' and pad.alive and abs(pad.x - s.x) < 0.24 then
            pad.alive = false
            self.score = self.score + 100
            self:addExplosion(seg.z1, pad.x, 0, 0.85, { 0.72, 1.0, 0.28 })
            self.sound('enemy_hit')
            if not s.pierce then hit = true end
            break
          end
        end
      end

      if not hit then kept[#kept + 1] = s end
    end
  end
  self.shots = kept
end

function M:updateEnemyShots(dt)
  local p = self.player
  local kept = {}
  for _, s in ipairs(self.enemyShots) do
    s.life = s.life - dt
    if s.life > 0 then
      s.z = s.z + s.speed * dt
      if not self.isEndless and s.z >= self.trackLength then
        s.z = s.z - self.trackLength
      end
      local dz = self:wrapDeltaZ(s.z, p.z)
      if abs(dz) < 220 and abs(s.x - p.x) < 0.24 and p.alt < 36 then
        self:damagePlayer(15, 'hit')
      elseif dz > -500 then
        kept[#kept + 1] = s
      end
    end
  end
  self.enemyShots = kept
end

function M:updateOrbs(dt)
  local p = self.player
  local kept = {}
  for _, o in ipairs(self.orbs) do
    if o.alive then
      o.t = o.t + dt
      local dz = self:wrapDeltaZ(o.z, p.z)
      -- Gentle magnetic pull when close
      if abs(dz) < 900 and abs(o.x - p.x) < 0.55 then
        o.x = o.x + (p.x - o.x) * min(1, dt * 7)
      end
      if abs(dz) < 320 and abs(o.x - p.x) < 0.34 then
        o.alive = false
        p.energy = min(p.maxEnergy, p.energy + o.value)
        p.overdrive = min(100, p.overdrive + 12)
        self.score = self.score + 200
        self:addPopup('+ENERGY', { 0.45, 1.0, 0.72 })
        self.sound('recharge')
      elseif dz > -600 and o.t < 18 then
        kept[#kept + 1] = o
      end
    end
  end
  self.orbs = kept
end

function M:updateExplosionsAndFx(dt)
  local exps = {}
  for _, ex in ipairs(self.explosions) do
    ex.t = ex.t + dt
    if ex.t < ex.duration then exps[#exps + 1] = ex end
  end
  self.explosions = exps

  local pops = {}
  for _, pop in ipairs(self.popups) do
    pop.life = pop.life - dt
    pop.y = pop.y + pop.vy * dt
    if pop.life > 0 then pops[#pops + 1] = pop end
  end
  self.popups = pops

  local sp = {}
  for _, s in ipairs(self.sparks) do
    s.life = s.life - dt
    s.x = s.x + s.vx * dt
    s.y = s.y + s.vy * dt
    s.vy = s.vy + 260 * dt
    if s.life > 0 then sp[#sp + 1] = s end
  end
  self.sparks = sp
end

function M:updateWeather(dt, speedRatio)
  local kind = self.map.weather
  for _, w in ipairs(self.weather) do
    if kind == 'rain' then
      w.x = (w.x - dt * 110 * w.z) % 480
      w.y = (w.y + dt * (220 + 180 * speedRatio) * w.z) % 272
    elseif kind == 'snow' then
      w.x = (w.x + sin(self.time * 2 + w.z * 5) * dt * 25) % 480
      w.y = (w.y + dt * (55 + 75 * speedRatio) * w.z) % 272
    elseif kind == 'embers' or kind == 'spores' then
      w.x = (w.x + sin(self.time * 3 + w.y * 0.05) * dt * 35) % 480
      w.y = (w.y - dt * (45 + 60 * speedRatio) * w.z) % 272
    elseif kind == 'sand' then
      w.x = (w.x - dt * (180 + 140 * speedRatio) * w.z) % 480
      w.y = (w.y + dt * 25 * w.z) % 272
    else -- stars, sparks, void
      local dx = w.x - 240
      local dy = w.y - 108
      local mul = 1 + dt * (0.4 + speedRatio * 1.4) * w.z
      w.x = 240 + dx * mul
      w.y = 108 + dy * mul
      if w.x < 0 or w.x > 480 or w.y < 0 or w.y > 272 then
        w.x = 240 + (self.rng() - 0.5) * 180
        w.y = 108 + (self.rng() - 0.5) * 80
      end
    end
  end
end

function M:speedKmh()
  return floor(self.player.speed * 0.125)
end

return M
