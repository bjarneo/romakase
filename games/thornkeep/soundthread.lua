-- The sound thread. It writes the sounds and plays the music, so no frame waits for them. audio.lua starts it.
-- ask holds the names of the sounds that the game wants, and got returns them. tune holds the orders for the music, which come first.
-- Each order also puts the word tune into ask, because the thread sleeps there. one and two return the parts of the two players.
if jit then jit.on() end
require 'love.sound'
local ffi=require 'ffi'
local synth=require 'synth'
local ask,got,tune,one,two=...
local lines={one,two}
local band                 -- The band comes with the first order.
local players,places={},{}   -- places holds the section at which each piece stopped.
local over={}              -- True for a player whose piece is at its end.
local orders={
  -- Play a piece. With back, it goes on at the section where it stopped the last time.
  play=function(d,name,round,back)
    players[d]=players[d] or band.player()
    players[d]:play(name,tonumber(round),back=='1' and places[name] or 0)
    over[d],places[name]=false,nil
  end,
  -- Each order gets one answer: the next part of the sound, or the word end.
  more=function(d)
    if over[d] then lines[d]:push('end') return end
    local data=love.sound.newSoundData(band.BLOCK,band.RATE,16,2)
    over[d]=players[d]:render(ffi.cast('int16_t*',data:getFFIPointer()))
    lines[d]:push(data)
    data:release()
  end,
  keep=function(d,name) places[name]=not over[d] and not players[d].over and players[d]:place() or nil end,
  rage=function(d,on) players[d]:rage(on=='1') end,
  part=function(d,on) players[d]:part(on=='1') end,
  warm=function(_,name) band.warm(name) end
}
while true do
  local job=ask:demand()
  local order=tune:pop()
  while order do
    band=band or require 'band'
    local what,d,a,b,c=order:match('^(%a+) ?(%d?) ?(%S*) ?(%S*) ?(%S*)$')
    orders[what](tonumber(d),a,b,c)
    order=tune:pop()
  end
  if job=='stop' then return end
  if job~='tune' then
    got:push(job)
    local loop=job:match('^loop (%a+)$')
    local data=loop and synth.loop(loop) or synth.effect(job)
    got:push(data)
    data:release()
  end
end
