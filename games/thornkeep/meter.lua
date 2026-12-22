-- The frame meter shows the speed of the game and the load of one frame in a corner of the display.
-- The System tab turns it on. main.lua reports each picture that goes to the display.
local ffi=require 'ffi'
local R,Stage=require 'render',require 'stage'
local g=love.graphics
local floor,min=math.floor,math.min
local M={on=false,late=0}      -- late counts the late frames of the last ROOM frames.
M.LATE=1.25                 -- A frame is late when it takes this many times its normal time.
local ROOM,SPAN,SOON,SHOWN=600,30,5,116   -- The meter writes new numbers after SPAN frames, and the first ones after SOON frames.
local WIDE,HIGH=66,73       -- The size of the panel. SHOWN frames fit into the strip at its bottom.
local gaps=ffi.new('float[?]',ROOM)
local at,last,need=0,nil,SOON      -- need is the number of frames until the next numbers.
local count,total,busy,quads,shapes,cells=0,0,0,0,0,0
local labels,numbers
local cream,green,red={1,.95,.81},{.67,.87,.47},{1,.58,.51}

function M.turn(on)
  M.on=on
  ffi.fill(gaps,ffi.sizeof(gaps))
  at,last,need,M.late,count,total,busy,quads=0,nil,SOON,0,0,0,0,0
  shapes,cells=Stage.stats.shapes,Stage.stats.cells
  if numbers then numbers:clear() end
end
-- The numbers change two times in one second, so that a person can read them and the texts cost little.
local function write(interval)
  local s=Stage.stats
  local frame,work=total/count,busy/count
  local list={('%.1f'):format(frame*1000),('%.1f'):format(work*1000),M.late..'',floor(quads/count+.5)..'',floor((s.shapes-shapes)/count+.5)..'',('%.1f'):format((s.cells-cells)/count)}
  numbers:clear()
  for i,v in ipairs(list) do
    local c=cream
    if i==1 then c=frame>interval*1.05 and red or green elseif i==2 then c=work>interval*.8 and red or green elseif i==3 then c=M.late>0 and red or green end
    numbers:addf({c,v},WIDE*2-8,'right',0,(i-1)*20)
  end
  shapes,cells=s.shapes,s.cells
  need,count,total,busy,quads=SPAN,0,0,0,0
end
-- out is the end of the frame. It comes later than planned only when the work took too long. work is the time before the picture was ready.
-- interval is the normal time of a frame. It is false while a window stops the realm.
function M.frame(out,work,interval)
  if not (M.on and interval) then last=nil return end
  if last then
    if gaps[at]>M.LATE then M.late=M.late-1 end
    gaps[at]=(out-last)/interval
    -- The list rounds the number, so count the number in the list. Each frame then leaves the count as it came.
    if gaps[at]>M.LATE then M.late=M.late+1 end
    at=(at+1)%ROOM
    count,total,busy,quads=count+1,total+out-last,busy+work,quads+R.stats.quads
    if count>=need and numbers then write(interval) end
  end
  last=out
end
-- One text holds all labels and one holds all numbers, so the meter needs few draw calls.
function M.draw(U,font)
  if not numbers then
    labels,numbers=g.newText(font),g.newText(font)
    for i,s in ipairs{'Frame','Work','Late','Quads','Shapes','Pictures'} do labels:add({{.78,.71,.6},s},0,(i-1)*20) end
  end
  local x,y=U.w-WIDE-3,79
  g.setColor(.06,.04,.025,.74) g.rectangle('fill',x,y,WIDE,HIGH)
  g.setColor(1,1,1)
  g.draw(labels,x+4,y+2,0,.5) g.draw(numbers,x,y+2,0,.5)
  -- The strip holds the last frames. A frame on time is a part of the line, and a late frame stands above it.
  local bottom=y+HIGH-2
  U.color('6d8a4c') g.rectangle('fill',x+4,bottom-1,SHOWN/2,1)
  if M.late>0 then
    U.color('ff9582')
    for i=1,SHOWN do
      local k=gaps[(at-i)%ROOM]
      if k>M.LATE then local h=min(8,floor(k*3)) g.rectangle('fill',x+4+(SHOWN-i)/2,bottom-h,1,h) end
    end
  end
end
return M
