local audio = {}
local music, victory, orchard, battle, cue
local samples = {}
local volume = {
  bok=.43, flap=.44, dash=.47, slam=.4, boing=.49,
  wood=.52, glass=.39, boom=.65, combo=.27, rage=.35,
  tap=.7, hurt=.42,
}

function audio.load()
  for name, gain in pairs(volume) do
    local source = love.audio.newSource('audio/' .. name .. '.wav', 'static')
    source:setVolume(gain)
    samples[name] = source
  end
  victory = love.audio.newSource('audio/victory.ogg', 'static')
  victory:setVolume(.56)
  orchard = love.audio.newSource('audio/orchard.ogg', 'stream')
  battle = love.audio.newSource('audio/lock.ogg', 'stream')
  orchard:setLooping(true)
  battle:setLooping(true)
  for _, name in ipairs({'knock','call','reply','home','solo'}) do
    local extension = name == 'solo' and '.ogg' or '.wav'
    samples[name] = love.audio.newSource('audio/'..name..extension, 'static')
    samples[name]:setVolume(.66)
  end
  audio.start(false, true)
end

function audio.play(name, pitch)
  local source = samples[name]
  -- A single blast can break a whole stack in one step.
  if source:isPlaying() and source:tell() < .065 then return end
  source:stop()
  source:setPitch(pitch or love.math.random(94, 106)/100)
  source:play()
end

function audio.scene(sound)
  if cue then cue:stop() end
  music:setVolume(sound and 0 or .15)
  cue = samples[sound]
  if cue then cue:play() end
end

function audio.start(boss, quiet)
  if cue then cue:stop() end
  victory:stop()
  local nextTrack = boss and battle or orchard
  if music and music ~= nextTrack then music:stop() end
  music = nextTrack
  music:setPitch(1)
  music:setVolume(.32)
  if not music:isPlaying() then music:play() end
  if not quiet then audio.play('bok', 1.1) end
end

function audio.finish()
  if cue then cue:stop() end
  music:stop()
  samples.rage:stop()
  victory:play()
end

function audio.update(dt, raging)
  -- Ease the band up two semitones during rage, then return to G major.
  local target = raging and 2^(2/12) or 1
  local pitch = music:getPitch()
  music:setPitch(pitch + (target-pitch)*math.min(1,dt*7))
  local gain = samples.boom:isPlaying() and .22 or .37
  music:setVolume(music:getVolume() + (gain-music:getVolume())*math.min(1,dt*12))
end

return audio
