-- Procedural F-Zero retro synthesizer: 10 track themes, dynamic engine hum, and combat SFX.
local tracks = require('tracks')

local M = {}

local SR = 22050
local sounds = {}
local engineVoice = nil
local noteVoices = {}
local muted = false
local musicStep = 0
local musicTimer = 0
local ready = false

local sin, min, max, floor, exp = math.sin, math.min, math.max, math.floor, math.exp

local function makeSource(dur, fn)
  local n = max(64, floor(SR * dur))
  local data = love.sound.newSoundData(n, SR, 16, 1)
  for i = 0, n - 1 do
    local t = i / SR
    local u = i / n
    local v = fn(t, u, i)
    if v > 1 then v = 1 elseif v < -1 then v = -1 end
    data:setSample(i, v)
  end
  return love.audio.newSource(data, 'static')
end

function M.load()
  if not (love and love.audio and love.sound) then return end
  ready = true

  -- Continuous anti-gravity turbine loop
  local engN = floor(SR * 0.25)
  local engData = love.sound.newSoundData(engN, SR, 16, 1)
  local baseFreq = 88
  for i = 0, engN - 1 do
    local ph = (i / engN) * math.pi * 2 * 22 -- exact seamless loop cycles
    local v = 0.55 * sin(ph) + 0.28 * sin(ph * 2) + 0.14 * sin(ph * 3) + 0.08 * sin(ph * 5)
    engData:setSample(i, v * 0.18)
  end
  engineVoice = love.audio.newSource(engData, 'static')
  engineVoice:setLooping(true)
  engineVoice:setVolume(0)
  engineVoice:play()

  -- Combat & Racing SFX bank
  sounds.laser = makeSource(0.09, function(t, u)
    local f = 1040 * (1 - u * 0.65)
    return (sin(t * f * 6.283) + 0.35 * sin(t * f * 12.56)) * 0.26 * (1 - u)
  end)

  sounds.rail = makeSource(0.18, function(t, u)
    local f = 680 * (1 - u * 0.72)
    local n = (math.random() - 0.5) * 0.45
    return (sin(t * f * 6.283) * 0.7 + n) * 0.34 * (1 - u)
  end)

  sounds.missile = makeSource(0.26, function(t, u)
    local f = 320 + u * 640
    local n = (math.random() - 0.5) * 0.6
    return (sin(t * f * 6.283) * 0.4 + n) * 0.32 * (1 - u * 0.8)
  end)

  sounds.enemy_fire = makeSource(0.11, function(t, u)
    local f = 540 * (1 - u * 0.45)
    return (sin(t * f * 6.283) > 0 and 0.22 or -0.22) * (1 - u)
  end)

  sounds.enemy_hit = makeSource(0.07, function(t, u)
    local n = (math.random() - 0.5)
    return (n * 0.65 + sin(t * 280 * 6.283) * 0.35) * 0.32 * (1 - u)
  end)

  sounds.explode = makeSource(0.38, function(t, u)
    local n = (math.random() - 0.5)
    local boom = sin(t * (120 * (1 - u * 0.7)) * 6.283)
    return (n * 0.62 + boom * 0.55) * 0.46 * ((1 - u) ^ 1.5)
  end)

  sounds.boost = makeSource(0.28, function(t, u)
    local f = 220 + u * 860
    local n = (math.random() - 0.5) * 0.35
    return (sin(t * f * 6.283) * 0.55 + n) * 0.30 * (1 - u * 0.5)
  end)

  sounds.pad = makeSource(0.16, function(t, u)
    local f = 440 + u * 920
    return sin(t * f * 6.283) * 0.28 * (1 - u)
  end)

  sounds.jump = makeSource(0.22, function(t, u)
    local f = 260 + u * 520
    return (sin(t * f * 6.283) + 0.3 * sin(t * f * 12.56)) * 0.25 * (1 - u)
  end)

  sounds.land = makeSource(0.12, function(t, u)
    local f = 140 * (1 - u * 0.6)
    return (sin(t * f * 6.283) * 0.7 + (math.random() - 0.5) * 0.3) * 0.30 * (1 - u)
  end)

  sounds.recharge = makeSource(0.10, function(t, u)
    local f = 660 + u * 330
    return sin(t * f * 6.283) * 0.20 * (1 - u)
  end)

  sounds.scrape = makeSource(0.14, function(t, u)
    return ((math.random() - 0.5) * 0.7 + sin(t * 190 * 6.283) * 0.3) * 0.28 * (1 - u)
  end)

  sounds.bash = makeSource(0.15, function(t, u)
    local f = 210 * (1 - u * 0.5)
    return (sin(t * f * 6.283) * 0.65 + (math.random() - 0.5) * 0.5) * 0.35 * (1 - u)
  end)

  sounds.hit = makeSource(0.22, function(t, u)
    local f = 180 * (1 - u * 0.7)
    return (sin(t * f * 6.283) * 0.6 + (math.random() - 0.5) * 0.6) * 0.38 * (1 - u)
  end)

  sounds.warp = makeSource(0.45, function(t, u)
    local f = 220 * (2 ^ (u * 2.2))
    return (sin(t * f * 6.283) + 0.4 * sin(t * f * 9.42)) * 0.28 * (1 - u * 0.6)
  end)

  sounds.count = makeSource(0.14, function(t, u)
    return sin(t * 523.25 * 6.283) * 0.26 * (1 - u)
  end)

  sounds.go = makeSource(0.28, function(t, u)
    return (sin(t * 1046.5 * 6.283) + 0.4 * sin(t * 1568 * 6.283)) * 0.26 * (1 - u)
  end)

  sounds.lap = makeSource(0.24, function(t, u)
    local f = (u < 0.5) and 659.25 or 987.77
    return sin(t * f * 6.283) * 0.25 * (1 - u * 0.4)
  end)

  sounds.win = makeSource(0.55, function(t, u)
    local notes = { 523.25, 659.25, 783.99, 1046.5 }
    local f = notes[min(4, 1 + floor(u * 4))]
    return (sin(t * f * 6.283) + 0.3 * sin(t * f * 12.56)) * 0.26 * (1 - u * 0.5)
  end)

  sounds.warning = makeSource(0.26, function(t, u)
    local f = (floor(u * 6) % 2 == 0) and 620 or 440
    return (sin(t * f * 6.283) > 0 and 0.20 or -0.20) * (1 - u * 0.3)
  end)

  sounds.select = makeSource(0.06, function(t, u)
    return sin(t * (480 + u * 180) * 6.283) * 0.20 * (1 - u)
  end)

  sounds.confirm = makeSource(0.14, function(t, u)
    local f = (u < 0.45) and 587.33 or 880
    return sin(t * f * 6.283) * 0.24 * (1 - u * 0.5)
  end)

  -- Synth kick / snare for driving F-Zero rhythm
  sounds.kick = makeSource(0.09, function(t, u)
    local f = 145 * exp(-u * 6)
    return sin(t * f * 6.283) * 0.32 * (1 - u)
  end)

  sounds.snare = makeSource(0.07, function(t, u)
    return (math.random() - 0.5) * 0.18 * ((1 - u) ^ 2)
  end)
end

function M.setMuted(m)
  muted = m and true or false
  if muted and engineVoice then
    engineVoice:setVolume(0)
  end
end

function M.isMuted()
  return muted
end

function M.play(name)
  if not ready or muted then return end
  local s = sounds[name]
  if not s then return end
  local clone = s:clone()
  clone:play()
end

local function playNote(midi, dur, vol, wave)
  if not ready or muted then return end
  local key = wave .. '_' .. midi
  local src = noteVoices[key]
  if not src then
    local freq = 440 * (2 ^ ((midi - 69) / 12))
    src = makeSource(dur, function(t, u)
      local ph = t * freq * 6.283185
      local v
      if wave == 'bass' then
        -- Punchy saw/square hybrid bass
        local saw = 2 * ((t * freq) % 1) - 1
        v = saw * 0.55 + sin(ph) * 0.45
      else
        -- Bright F-Zero FM synth lead
        v = sin(ph + 0.55 * sin(ph * 2)) * 0.72 + sin(ph * 3) * 0.22
      end
      local env = min(1, t * 140) * ((1 - u) ^ 1.35)
      return v * env * 0.34
    end)
    noteVoices[key] = src
  end
  src:stop()
  src:setVolume(vol)
  src:play()
end

function M.update(dt, mapId, racing, speedRatio, boosting)
  if not ready then return end

  -- Dynamic turbine engine pitch
  if engineVoice then
    if muted or not racing then
      engineVoice:setVolume(0)
    else
      local sr = max(0, min(1.6, speedRatio or 0))
      engineVoice:setPitch(0.75 + sr * 1.15 + (boosting and 0.35 or 0))
      engineVoice:setVolume(0.14 + sr * 0.22 + (boosting and 0.12 or 0))
    end
  end

  if muted then return end

  -- Driving 10-track synth soundtrack sequencer
  local map = tracks.get(mapId or 1)
  local m = map.music
  musicTimer = musicTimer - dt
  if musicTimer > 0 then return end
  musicTimer = m.tempo * (racing and 1.0 or 1.25)

  local step = (musicStep % 16) + 1
  local bass = m.bass[step]
  local lead = m.lead[step]

  if bass and bass >= 0 then
    playNote(m.key + bass, m.tempo * 1.15, racing and 0.44 or 0.28, 'bass')
  end
  if lead and lead >= 0 then
    playNote(m.key + 12 + lead, m.tempo * 1.35, racing and 0.30 or 0.18, 'lead')
  end
  if racing then
    if step % 4 == 1 then M.play('kick') end
    if step % 4 == 3 then M.play('snare') end
  end
  musicStep = musicStep + 1
end

return M
