-- The refreshes of the display, on a device that keeps one finished picture in reserve.
-- There a picture goes to the display while the one before it still waits for its refresh. A picture that takes a little too long then uses
-- up the reserve, and the display misses nothing. So the end of the work does not tell when a picture shows, and this module works it out.
-- When the game waits in present, a refresh just came. All other refreshes follow from its time and from the period.
local floor,ceil,max=math.floor,math.ceil,math.max
local P={ahead=jit~=nil and jit.os=='Linux' and jit.arch=='arm64'}   -- conf.lua uses the same rule.
local base,out                -- The time of one refresh, and the refresh that takes the last picture.
local period,first,nominal
local EARLY=.0003             -- The display needs the picture this long before the refresh.
P.steps=1                     -- The refreshes from the picture before the last one to the last one.
-- Forget the last picture, for example after a pause.
function P.rest() out=nil P.steps=1 end
-- A picture was ready at the time ready, and present returned at the time back. interval is the reported time between two refreshes.
-- Return the time of the refresh that takes the picture, and true when the game waited for the display.
function P.show(ready,back,interval)
  if nominal~=interval then nominal,period,first,base,out=interval,interval,nil,nil,nil end
  local waited=back-ready>.001
  if waited or not base then
    -- The reported rate has no decimals. A long time between two waits gives the exact period.
    if waited then
      first=first or back
      local n=floor((back-first)/period+.5)
      if n>=240 then
        local p=(back-first)/n
        if math.abs(p/interval-1)<.01 then period=p end
      end
    end
    base=back
  end
  local at=base+max(1,ceil((back-base+EARLY)/period))*period
  local last=out
  out=last and max(last+period,at) or at
  P.steps=last and max(1,floor((out-last)/period+.5)) or 1
  -- Small errors of the clock must not add up.
  if last then out=last+P.steps*period end
  if waited and math.abs(out-at)>period*.5 then out=at end
  return out,waited
end
return P
