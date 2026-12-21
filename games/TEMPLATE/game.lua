-- title:  Starter Template
-- author: Romakase
-- desc:   Minimal TIC-80 starter game
-- script: lua

local state = "title"
local x, y = 120, 68
local score = 0
local best = pmem(0)
local t = 0

local function mk_sfx(id, wave, vols, pitches, speed, oct, note)
 local base = 0x100E4 + id * 66
 for i = 0, 65 do poke(base + i, 0) end
 for i = 1, math.min(#vols, 30) do
  local v = math.max(0, math.min(15, vols[i]))
  local p = pitches and pitches[i] or 0
  if p < 0 then p = p + 16 end
  poke(base + (i - 1) * 2, ((wave & 15) << 4) | (15 - v))
  poke(base + (i - 1) * 2 + 1, ((p & 15) << 4))
 end
 poke(base + 60, (oct & 7) | (((speed + 8) & 7) << 4))
 poke(base + 61, note & 15)
end

mk_sfx(0, 1, {12, 10, 8, 5, 2}, {0, 2, 4, 6, 7}, 0, 4, 0)

function TIC()
 t = t + 1
 cls(0)
 if state == "title" then
  print("ROMAKASE STARTER", 72, 48, 12, false, 1)
  if (t // 20) % 2 == 0 then
   print("PRESS A TO PLAY", 75, 76, 4)
  end
  if best > 0 then
   print("BEST " .. best, 96, 98, 13)
  end
  if btnp(4) or btnp(5) then
   state = "play"
   score = 0
   x, y = 120, 68
   sfx(0, "C-4", 12, 0)
  end
  return
 end

 if btn(0) then y = math.max(16, y - 2) end
 if btn(1) then y = math.min(126, y + 2) end
 if btn(2) then x = math.max(8, x - 2) end
 if btn(3) then x = math.min(232, x + 2) end
 if btnp(4) then
  score = score + 10
  if score > best then
   best = score
   pmem(0, best)
  end
  sfx(0, "E-5", 10, 0)
 end

 circ(x, y, 6, 11)
 circb(x, y, 6, 12)
 print("SCORE " .. score, 6, 4, 12)
 print("BEST " .. best, 176, 4, 4)
end
