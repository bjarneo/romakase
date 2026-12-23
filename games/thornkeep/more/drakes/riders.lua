-- The drakes below a rider: the breath from the air, the ice of the Frost Drake and the speed of the Squall Drake in a storm.
-- The row of the mount in X.mounts has fly.kind and fly.power for the breath, and ice for the number of tiles on the water.
local V={}
local floor,max,min,abs,sqrt,sin,cos,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.pi
local WAIT,WARM=8,.75      -- The seconds between two breaths, and the time from the button to the fire on the ground.
local FAR,HALF=6.6,.5      -- The length and the half angle of the cone.
V.WAIT,V.WARM=WAIT,WARM
local GOLD='ffda48'
local G,kit,World,X,D,A,F
-- The power of the breath of the drake below the hero.
function V.power(h)
  local row=X.mounts[h.mount]
  local c=X.creatures[row.mob]
  return (c.lo+c.hi)/2*row.fly.power*(.8+h.skills.taming*.006)
end
-- Button A in the air. The cone lies on the ground ahead of the shadow, at the place that the pair reaches when the fire comes down.
-- While the drake draws a new breath, the button gives the dive of the claws.
function V.breath(h,W)
  if (h.fireT or 0)>G.time then return false end
  if h.stam<12 then return false end
  local row=X.mounts[h.mount]
  h.stam=h.stam-12
  h.fireT=G.time+WAIT
  local lead=WARM*.8
  local x,y=kit.clamp(h.x+(h.vx or 0)*lead+h.fx*.8,2,D.W-3),kit.clamp(h.y+(h.vy or 0)*lead+h.fy*.8,2,D.LAND-3)
  local q=G.mark('cone',x,y,{r=FAR,half=HALF,dx=h.fx,dy=h.fy,time=WARM,dmg=V.power(h),source=h,kind=row.fly.kind,hit={push=.4}})
  q.stream,q.heavy=h,true
  q.fn=function()
    if row.fly.kind=='frost' then for i=1,3 do local l=FAR*i*.28 F.chill(q.x+q.dx*l,q.y+q.dy*l,.7+i*.4) end end
  end
  G.act(h,'breath',WARM+.55,WARM-.1,{move=true})
  G.sound('breath',h)
  if h.mountPet then G.neigh(h.mountPet,'blow',.9) end
  F.hint('breath','The breath needs 8 seconds. Until then, '..G.key('a')..' strikes with the claws.')
  return true
end

-- Ice below the feet -----------------------------------------------------------------------------------------------
-- The water below a Frost Drake freezes. The ice carries it for some tiles, and it melts when the hero is off the water again.
local floes,at={},{}       -- The tiles of ice, in the order of their age, and the place of each tile in the list.
V.floes=floes
local HOLD=4
local water={}
local function wetTile(i) return World.block[i]>=2 and World.floor[i]==0 and World.thing[i]==0 and water[World.terrain[i]] end
local function thaw(k)
  local q=floes[k]
  table.remove(floes,k)
  at[q.i]=nil
  World.refresh(q.x,q.y)
end
local function freeze(x,y)
  local i=World.at(x,y)
  if at[i] or not wetTile(i) then return at[i]~=nil end
  local q={x=floor(x),y=floor(y),i=i,z=World.z(x,y),t=0,v=(floor(x)*7+floor(y)*3)%3+1}
  floes[#floes+1]=q at[i]=q
  World.block[i]=0
  return true
end
local function onWater(h) return at[World.at(h.x,h.y)]~=nil end
V.onWater=onWater
local function ice(h,row,wx,wy)
  if not row.ice then return end
  if not onWater(h) then h.iceLeft=row.ice end
  if wx==0 and wy==0 or (h.iceLeft or 0)<=0 then return end
  local last=World.at(h.x,h.y)
  for l=.5,1.3,.4 do
    local x,y=h.x+wx*l,h.y+wy*l
    local i=World.at(x,y)
    if i~=last and not at[i] and wetTile(i) then
      -- The ice is two tiles wide, so the body has room on it.
      local sx,sy=abs(wy)>abs(wx) and 1 or 0,abs(wy)>abs(wx) and 0 or 1
      freeze(x,y)
      for k=-1,1,2 do if World.clear(x+sx*k*.3,y+sy*k*.3,.02,true) then freeze(x+sx*k,y+sy*k) end end
      h.iceLeft=h.iceLeft-1
      G.sound('drakes_ice',h,.6)
      G.burst(x,y,World.z(x,y)+3,4,220,244,255,1)
      if h.iceLeft==0 then G.say('The ice ends here. Take off, or turn back.',GOLD) end
      last=i
      if h.iceLeft<=0 then return end
    end
  end
end
local function melt(dt)
  local h=G.hero
  local wet=onWater(h) and not h.wings
  for k=#floes,1,-1 do
    local q=floes[k]
    -- The way back stays while somebody stands on the ice.
    q.t=wet and 0 or q.t+dt
    if q.t>HOLD then thaw(k) end
  end
end

function V.game(g,k,air,f)
  G,kit,A,F=g,k,air,f
  World,X,D=require 'world',require 'data',require 'defs'
  water[D.t.water],water[D.t.murk]=true,true
  -- Ice of the breath of a friend. No foe slides, but it is slow for a moment, and the hero can slide too.
  function F.chill(x,y,r) return F.layIce({x=x,y=y,def={lo=0,hi=0}},x,y,r,5) end
  local step=G.rideStep
  function G.rideStep(h,row,wx,wy,speed,dt)
    if row.ice then ice(h,row,wx,wy) end
    return step(h,row,wx,wy,speed,dt)
  end
  local squall=X.mounts[X.creatures.squall_drake.ride].fly
  local calm=squall.speed
  G.on('update',function(dt)
    if #floes>0 then melt(dt) end
    local h=G.hero
    if h.mount and X.mounts[h.mount].fly==squall then
      local g=A.gale()
      squall.speed=calm*(1+(squall.storm-1)*g)
      if g>.5 and h.wings then F.hint('gale','The Squall Drake lies on the storm and flies faster.') end
    end
    -- The next breath is ready.
    if h.wings and h.fireT and h.fireT<=G.time then
      h.fireT=nil
      if h.mount and X.mounts[h.mount].fly and X.mounts[h.mount].fly.kind then G.sound('drakes_snort',h,.6) G.burst(h.x+h.fx,h.y+h.fy,h.z+(h.air or 0)+10,4,255,190,110,.5) end
    end
  end)
  local function clean() for i=#floes,1,-1 do thaw(i) end end
  G.on('reset',function() for i=#floes,1,-1 do floes[i]=nil end for i in pairs(at) do at[i]=nil end if G.hero then G.hero.fireT,G.hero.iceLeft=nil,nil end end)
  V.clean=clean
  -- A save can have the hero on the ice. The ice is gone after the load, so the hero stands on the shore.
  G.on('load',function(h)
    h.fireT=nil
    if h.boat or h.ship or World.clear(h.x,h.y,.2) or not wetTile(World.at(h.x,h.y)) then return end
    local x,y=World.shore(h.x,h.y)
    if x then h.x,h.y=x,y h.z=World.z(x,y) end
  end)
end
return V
