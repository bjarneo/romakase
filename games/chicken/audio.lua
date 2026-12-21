local audio = {}
local music, victory
local samples = {}
local volume = {
  bok=.43, flap=.44, dash=.47, slam=.4, boing=.49,
  wood=.52, glass=.39, boom=.65, combo=.27, rage=.35,
}

function audio.load()
  for name, gain in pairs(volume) do
    local source = love.audio.newSource('audio/' .. name .. '.wav', 'static')
    source:setVolume(gain)
    samples[name] = source
  end
  victory = love.audio.newSource('audio/victory.ogg', 'static')
  victory:setVolume(.56)
  music = love.audio.newSource('audio/orchard.ogg', 'stream')
  music:setLooping(true)
  music:setVolume(.32)
  music:play()
end

function audio.play(name, pitch)
  local source = samples[name]
  -- A single blast can break a whole stack in one step.
  if source:isPlaying() and source:tell() < .065 then return end
  source:stop()
  source:setPitch(pitch or love.math.random(94, 106)/100)
  source:play()
end

function audio.start()
  victory:stop()
  music:setPitch(1)
  if not music:isPlaying() then music:play() end
  audio.play('bok', 1.1)
end

function audio.finish()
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
