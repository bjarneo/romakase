-- The bodies of the daemons. This file only calls the files that hold them, because the code is long.
--   fiends.lua    the Balewing, Grimbrand and the Rime Fiend
--   gloomkin.lua  the Gloam Daemon, the Gloam Seer and the Gloamling
--   hound.lua     the Cinder Hound
local P={}
local files={'fiends','gloomkin','hound'}
function P.models(M,kit) for _,n in ipairs(files) do local f=require(n) if f.models then f.models(M,kit) end end end
function P.motion(T) for _,n in ipairs(files) do local f=require(n) if f.motion then f.motion(T) end end end
-- The fire or the eyes of a body light the night, and the light goes with the blade. A look with the field m.lamps gives the places,
-- and its function move writes the power of the fire to the field fire. Lamps with a field act burn in that movement only.
-- A lamp is {node,x,y,z,radius,colour}. Without a colour, it has the light of a fire, which is not steady.
-- With the field sized, the light also grows and goes out with the size of its node.
function P.game(G)
  local Rig,World=require 'rig',require 'world'
  local N,Z,cos,sin=Rig.N,Rig.Z,math.cos,math.sin
  local TILE,HIGH=32,cos(math.rad(30))           -- A tile is 32 pixels wide in the picture, and the camera shows this part of a height.
  local PAUSE=3                                  -- The lamps of a figure get new places after 3 frames. Its picture does not change more often.
  local lights={}
  local count=0
  local flame={255,206,140}
  -- Return the next lamp of the list.
  local function take(r,g,b,size,fire)
    count=count+1
    local q=lights[count] or {}
    lights[count]=q
    q[1],q[2],q[3],q[4],q.fire=r,g,b,size,fire
    return q
  end
  -- A closed building hides the creatures in it, and their light too.
  local function seen(scene,draw,m)
    if not draw.visible(m) then return false end
    local b=World.build[World.at(m.x,m.y)]
    return b==0 or b==scene.inside
  end
  -- Find the lamps of a figure in its own space: x points forward, y to the left and z up. Four numbers hold one lamp.
  local tick=0
  local function find(f,s)
    local l=f.lit
    -- The figures take turns, so not all of them do this work in the same frame.
    if l then f.litAt=tick+PAUSE else l={} f.lit,f.litAt=l,tick+1+count%PAUSE end
    f.litLook=s
    for i=0,11 do N[i]=i%5==0 and 1 or 0 end
    Rig.k=0
    s:move(f.pose)
    local k=(s.m.size or 1)*(s.grown or 1)
    for i,q in ipairs(s.m.lamps) do
      local o,j=q[1]*12,i*4
      l[j-3]=(N[o]*q[2]+N[o+1]*q[3]+N[o+2]*q[4]+N[o+3])*k
      l[j-2]=(N[o+4]*q[2]+N[o+5]*q[3]+N[o+6]*q[4]+N[o+7])*k
      l[j-1]=(N[o+8]*q[2]+N[o+9]*q[3]+N[o+10]*q[4]+N[o+11])*k*HIGH-10
      l[j]=s.fire<.1 and 0 or q[5]*k*s.fire*(q.sized and math.min(1,Z[q[1]]) or 1)
    end
  end
  -- lift is the height of the body above the ground in the picture.
  local function shine(m,f,lift,draw)
    local s=f.look
    local lamps=s.m.lamps
    if lamps.act and lamps.act~=f.pose.act then f.litAt=0 return end
    if tick>=(f.litAt or 0) or f.litLook~=s then find(f,s) end
    local l,c,d=f.lit,cos(f.angle)/TILE,sin(f.angle)/TILE
    for i,q in ipairs(lamps) do
      local j=i*4
      local x,y,h=l[j-3],l[j-2],q[6] or flame
      if l[j]>0 then draw.lamp(m.x+x*(c-d)+y*(c+d),m.y+x*(c+d)+y*(d-c),(m.z or 0)+lift+l[j-1],take(h[1],h[2],h[3],l[j],h==flame)) end
    end
  end
  -- A body has no row of its creature, so its figure keeps the light of the row.
  G.on('kill',function(m) if m.figure then m.figure.glow=m.def.light end end)
  G.on('scene',function(scene,draw)
    count,tick=0,tick+1
    if (scene.lampPower or 0)<=0 or scene.hold then return end
    for _,m in ipairs(G.mobs) do
      local f=m.figure
      if f and f.pose and m.look==f.look and f.look.m.lamps and seen(scene,draw,m) then shine(m,f,m.lift or 0,draw) end
    end
    -- The light goes out slowly while a body falls. A body that dies in the air takes its light to the ground.
    for _,b in ipairs(G.bodies) do
      local f=b.figure
      if f and f.pose and b.look==f.look and f.fall<1 and (f.glow or f.look.m.lamps) and seen(scene,draw,b) then
        local g,lift=f.glow,(b.drop or 0)*(1-f.fall)
        if g then draw.lamp(b.x,b.y,(b.z or 0)+lift+10,take(g[1],g[2],g[3],g[4]*(1-f.fall*f.fall),g.fire)) end
        if f.look.m.lamps then shine(b,f,lift,draw) end
      end
    end
  end,0.1)
end
function P.cast(add,C) for _,n in ipairs(files) do require(n).cast(add,C) end end
return P
