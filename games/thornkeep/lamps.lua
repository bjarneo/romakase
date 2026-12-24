-- The lamps of the light map as one mesh. Each lamp is one soft quad that adds its colour.
local ffi=require 'ffi'
local L={count=0}
local MOST,TURNS,STEP=512,3,32
local g,image,data,dots,tints
local meshes,turn={},0
function L.load(picture)
  g,image=love.graphics,picture
  data=love.data.newByteData(MOST*80)
  dots,tints=ffi.cast('float*',data:getFFIPointer()),ffi.cast('uint8_t*',data:getFFIPointer())
  local map=ffi.new('uint16_t[?]',MOST*6)
  for q=0,MOST-1 do local b,i=q*4,q*6 map[i],map[i+1],map[i+2],map[i+3],map[i+4],map[i+5]=b,b+1,b+2,b,b+2,b+3 end
  local bytes=love.data.newByteData(ffi.sizeof(map))
  ffi.copy(bytes:getFFIPointer(),map,ffi.sizeof(map))
  for i=1,TURNS do meshes[i]=g.newMesh(MOST*4,'triangles','static') meshes[i]:setVertexMap(bytes,'uint16') meshes[i]:setTexture(image) end
end
local function byte(v) return v>=1 and 255 or v<=0 and 0 or v*255+.5 end
-- Add a lamp at x,y with the radius r and a colour from 0 to 1. The camera looks down, so the light is lower than wide.
function L.add(x,y,r,red,green,blue)
  local n=L.count
  if n>=MOST then return end
  L.count=n+1
  local i,j,h=n*20,n*80,r*.72
  red,green,blue=byte(red),byte(green),byte(blue)
  dots[i],dots[i+1],dots[i+2],dots[i+3]=x-r,y-h,0,0
  dots[i+5],dots[i+6],dots[i+7],dots[i+8]=x+r,y-h,1,0
  dots[i+10],dots[i+11],dots[i+12],dots[i+13]=x+r,y+h,1,1
  dots[i+15],dots[i+16],dots[i+17],dots[i+18]=x-r,y+h,0,1
  for k=j+16,j+76,20 do tints[k],tints[k+1],tints[k+2],tints[k+3]=red,green,blue,255 end
end
-- Draw all lamps into the target.
function L.draw()
  local n=L.count
  if n==0 then return end
  -- The number of quads changes in steps, because the driver reads the list of corners again for each new length.
  local full=math.min(MOST,math.ceil(n/STEP)*STEP)
  ffi.fill(dots+n*20,(full-n)*80)
  turn=turn%TURNS+1
  local mesh=meshes[turn]
  mesh:setVertices(data,1,full*4)
  mesh:setDrawRange(1,full*6)
  g.draw(mesh)
end
return L
