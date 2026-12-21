-- Play short plucked notes over a slower bass line.
local notes={}
local roots={0,-5,-3,-7,0,-5,-8,-7}
local phrases={
  {12,0,19,0,15,14,12,0,7,0,15,0,19,0,17,15},
  {12,19,12,0,15,19,22,0,24,19,15,14,12,0,7,10},
  {24,19,15,19,12,0,12,14,15,12,10,7,10,14,15,19}
}
local step,elapsed=0,0
local function play(n,volume)
  local s=notes[n]
  if not s then
    local data=love.sound.newSoundData(8820,22050,16,1)
    local freq=146.83*2^(n/12)
    for i=0,8819 do
      local phase=i*freq*math.pi*2/22050
      local env=math.min(i/70,1)*(1-i/8820)^3
      data:setSample(i,env*(.72*math.sin(phase)+.21*math.sin(phase*2)+.07*math.sin(phase*3)))
    end
    s=love.audio.newSource(data)
    notes[n]=s
  end
  s:stop() s:setVolume(volume) s:play()
end
return function(dt,battle,region)
  if not love.audio then return end
  elapsed=elapsed-dt
  if elapsed>0 then return end
  elapsed=battle and .146 or .225
  local root=roots[math.floor(step/8)%8+1]+(region-1)%3*2
  local phrase=phrases[battle and (region%2+2) or 1]
  local note=phrase[step%16+1]
  if step%4==0 then play(root-12,.14) end
  if step%4==2 then play(root-5,.095) end
  if note~=0 then play(root+note,.075) end
  step=step+1
end
