-- The first nine poses also serve the figures in the atlas.
local M={contact=.62,flash=.13,wind=.42,recovery=.18}
local poses,walk={},{}
local function add(swing,bob,lift,atk,wind,hit,follow)
  poses[#poses+1]={swing=swing,bob=bob,lift=lift,atk=atk,wind=wind or 0,hit=hit or 0,follow=follow or 0}
  return #poses
end
local function stride(i)
  local a=math.pi*i/6
  local lift=math.sin(a)
  if math.abs(lift)<1e-6 then lift=0 end
  walk[i]=add(math.cos(a),1.2*lift*lift,lift,0)
end
add(0,0,0,0) -- Stand.
for i=0,9,3 do stride(i) end
add(0,0,0,1,1,0,0) -- Wind up.
add(0,0,0,2,0,1,0) -- Strike.
add(0,0,0,3,0,0,1) -- Follow through.
add(0,0,0,0) -- Fallen.
for i=0,11 do if not walk[i] then stride(i) end end

-- Each phase blends two poses. The cut accelerates into contact and slows past it.
local function ease(t) return t*t*(3-2*t) end
local function phase(count,from,to,curve)
  local frames={[0]=from}
  for i=1,count-1 do
    local t=curve(i/count)
    local a,b=poses[from],poses[to]
    frames[i]=add(0,0,0,a.atk,(1-t)*a.wind+t*b.wind,(1-t)*a.hit+t*b.hit,(1-t)*a.follow+t*b.follow)
  end
  frames[count]=to
  return frames
end
local raise=phase(12,1,6,ease)
local cut=phase(9,6,7,function(t) return t*t*(1.6-.6*t) end)
local sweep=phase(4,7,8,function(t) return 1-(1-t)^2 end)
local recover=phase(7,8,1,ease)
M.poses=poses
-- The atlas holds one extra pose halfway through the downswing of a humanoid.
M.cast={1,2,3,4,5,6,7,8,9,cut[6]}
function M.walk(distance) return walk[math.floor(distance*3+.5)%12] end
function M.strike(remaining,duration)
  -- Use time relative to the damage event. A skipped frame must still show contact.
  local t=remaining/duration
  local frames,u
  if t>.20 then frames,u=raise,(M.contact-t)/(M.contact-.20)
  elseif t>0 then return cut[math.min(#cut-1,math.floor((1-t/.20)*#cut))]
  elseif t>=-.055 then return 7
  elseif t>-.17 then frames,u=sweep,(-t-.055)/.115
  else frames,u=recover,(-t-.17)/(1-M.contact-.17) end
  return frames[math.min(#frames,math.max(1,math.floor(u*#frames)+1))]
end
return M
