-- The view leans toward a lord or a tall foe, so that the bar at the top does not cover its head.
-- main.lua adds x and y to the place of the camera. Both are pixels of the picture, and their way is never longer than MOST.
-- The row of a creature can set view, a longer way for a very tall body. In the air, half of its height adds to that way.
local L={x=0,y=0}
local MOST,TALL=24,50           -- The longest way, and the height of a foe that needs it.
local PACE=3.2                  -- The view needs about a second for the way, and it starts and stops softly.
local CALM=.5                   -- A new foe must stay for this time in seconds before the view turns to it.
local FALL=1.8                  -- The view stays at a lord that falls for this time in seconds.
local vx,vy,foe,wait=0,0,nil,0
local lord,fall=nil,0
local min,max,sqrt,exp=math.min,math.max,math.sqrt,math.exp
function L.reset() L.x,L.y,vx,vy,foe,wait,lord=0,0,0,0,nil,0,nil end
-- Return the foe that the view can lean to: the lord whose bar shows, or a tall target.
function L.pick(boss,target)
  local f=boss or target
  local look=f and f.look
  if not f or f.dead or f.gone or type(look)~='table' or not look.tall or f~=boss and look.tall<TALL then return end
  return f
end
-- Return the way that brings the whole foe into the free part of the picture. It is 0 when nothing covers the foe.
function L.need(h,f,w,high,boss)
  local x=w/2+((f.x-f.y)-(h.x-h.y))*16
  -- The camera looks at a point 14 pixels above the feet of the hero.
  local y=high/2+14+((f.x+f.y)-(h.x+h.y))*8-(f.z or 0)+(h.z or 0)-(f.lift or 0)
  local wide,head=min(48,f.look.wide or 0),y-f.look.tall
  local a=min(0,x-wide-10)+max(0,x+wide+10-w)
  -- The bar of a lord ends at 54 pixels. The name of another foe stands above its head.
  local b=min(0,head-(boss and 60 or 30))
  local long=sqrt(a*a+b*b)
  local most=f.def and f.def.view
  most=most and most+(f.lift or 0)*.5 or MOST
  if long>most then a,b=a*most/long,b*most/long end
  return a,b
end
-- Move the view on. h is the hero or the place that the camera follows.
function L.update(dt,h,boss,target,w,high)
  local f=L.pick(boss,target)
  if f==foe or foe and foe.dead then wait=0 else wait=wait+dt if wait>=CALM or not foe then foe,wait=f,0 end end
  if foe and (foe.dead or foe.gone) then
    fall=foe==lord and foe.dead and fall+dt or FALL
    if fall>=FALL then foe=nil end
  elseif foe then lord,fall=foe==boss and foe or nil,0 end
  local a,b=0,0
  if foe then a,b=L.need(h,foe,w,high,foe==boss or foe==lord) end
  if a==0 and b==0 and L.x==0 and L.y==0 then return end
  -- A spring that never swings past its goal. The result is the same for each length of a frame.
  local k=exp(-PACE*dt)
  local p,q=L.x-a,L.y-b
  local s,t=(vx+PACE*p)*dt,(vy+PACE*q)*dt
  L.x,L.y=a+(p+s)*k,b+(q+t)*k
  vx,vy=(vx-PACE*s)*k,(vy-PACE*t)*k
  if a==0 and b==0 and L.x*L.x+L.y*L.y<.01 then L.x,L.y,vx,vy=0,0,0,0 end
end
return L
