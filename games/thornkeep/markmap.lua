-- The map of the marks on the ground. It is a small picture of the view that holds only the marks, so marks that overlap mix there.
-- The scene then has one simple quad for each tile with a mark, and needs no other shader for it.
-- The light map lies below it in the same picture, because each more picture in a frame costs 0.5 ms of a small processor.
-- The shader of a mark is long. On a small graphics chip, the map has the pixels of the ground and not of the display. That is a quarter
-- of the work: 5 ms and not 18 ms for a display full of marks on a Mali-G31.
local ffi=require 'ffi'
local Marks,Art=require 'marks',require 'markart'
local floor,ceil,min,max=math.floor,math.ceil,math.min,math.max
local M={u=64,v=0,su=0,sv=0}               -- The place and the size of one pixel of the view in the texture coordinates of the scene.
local MOST,STEP,TURNS=3000,64,3
local EDGE=8                               -- The room at each side of the view, in pixels.
M.REACH=EDGE-2                             -- A map can serve one more frame while the view moved less than this.
local grid,after,owner,marks,GRID=Marks.grid,Marks.after,Marks.owner,Marks.list,Marks.GRID
local data,dots,tints
local meshes,turn={},0
local g,shader,canvas,k
local n,dx,dy=0,0,0
local used=false
local held,kept,atx,aty=false,false,0,0     -- held is true in a frame that uses the last map. kept tells that this map has marks.
-- A handheld has an ARM processor and Linux. conf.lua uses the same rule for OpenGL ES.
local small=jit.os=='Linux' and jit.arch=='arm64'
function M.load(new)
  g=love.graphics
  data=love.data.newByteData(20*MOST*4)
  dots,tints=ffi.cast('float*',data:getFFIPointer()),ffi.cast('uint8_t*',data:getFFIPointer())
  shader=g.newShader((new and '#pragma language glsl3\n' or '')..Art.ground(#Marks.kinds,new))
  Art.send(shader,Marks.kinds,true)
  local map=ffi.new('uint16_t[?]',MOST*6)
  for q=0,MOST-1 do local b,i=q*4,q*6 map[i],map[i+1],map[i+2],map[i+3],map[i+4],map[i+5]=b,b+1,b+2,b,b+2,b+3 end
  local bytes=love.data.newByteData(ffi.sizeof(map))
  ffi.copy(bytes:getFFIPointer(),map,ffi.sizeof(map))
  for i=1,TURNS do meshes[i]=g.newMesh(MOST*4,'triangles','static') meshes[i]:setVertexMap(bytes,'uint16') end
end
-- Make the map for a view of w by h pixels. density is the number of pixels of the display for one of them. The light map needs wide by high
-- pixels. Return the picture, its size, and the place of the light map.
function M.resize(w,h,density,wide,high)
  k=small and 1 or density
  if canvas then canvas:release() end
  local across,down=(w+EDGE*2)*k,(h+EDGE*2)*k
  -- The light map has a free pixel around it.
  local W,H=max(across,wide+2),down+high+2
  canvas=g.newCanvas(W,H)
  -- The light needs a soft filter. The shader of the scene reads the marks at the middle of a pixel.
  canvas:setFilter('linear','linear')
  M.su,M.sv=k/W,k/H
  used=false
  return canvas,W,H,1,down+1
end
-- Start a frame. ox,oy is the place of the ground in the view. The pixels of the map lie on the pixels of the ground, so a mark does not
-- flicker while the view moves.
-- With hold, this frame uses the last map, which moves with the ground.
function M.start(ox,oy,hold)
  n,held=0,hold
  if hold then dx,dy=dx+atx-ox,dy+aty-oy else dx,dy=EDGE-(ox-floor(ox)),EDGE-(oy-floor(oy)) end
  atx,aty=ox,oy
  M.u,M.v=64+dx*M.su,dy*M.sv
end
-- Add the marks of the tile x,y. sx,sy is its place in the view, and h0 to h3 are the heights of its corners. Return true when it has one.
function M.tile(x,y,sx,sy,h0,h1,h2,h3)
  local at=grid[y%GRID*GRID+x%GRID]
  if at==0 then return false end
  if held then return kept end
  sx,sy=sx+dx,sy+dy
  while at>0 and n<MOST do
    local p=marks[owner[at]]
    local ax,ay,ex,ey,a,b=p.dx,p.dy,p.ex,p.ey,x-p.x,y-p.y
    local u,w=p.u+a*ax+b*ay,p.v+b*ex-a*ey
    local r,gg,bb,aa=p.r,p.g,p.b,p.a
    local i,j=n*20,n*80
    n=n+1
    -- The corners carry their place in the mark, and the pixel shader finds the exact edge.
    dots[i],dots[i+1],dots[i+2],dots[i+3]=sx,sy-h0,u,w
    dots[i+5],dots[i+6],dots[i+7],dots[i+8]=sx+16,sy+8-h1,u+ax,w-ey
    dots[i+10],dots[i+11],dots[i+12],dots[i+13]=sx,sy+16-h2,u+ax+ay,w-ey+ex
    dots[i+15],dots[i+16],dots[i+17],dots[i+18]=sx-16,sy+8-h3,u+ay,w+ex
    tints[j+16],tints[j+17],tints[j+18],tints[j+19]=r,gg,bb,aa
    tints[j+36],tints[j+37],tints[j+38],tints[j+39]=r,gg,bb,aa
    tints[j+56],tints[j+57],tints[j+58],tints[j+59]=r,gg,bb,aa
    tints[j+76],tints[j+77],tints[j+78],tints[j+79]=r,gg,bb,aa
    at=after[at]
  end
  return true
end
-- Draw the map. beat is the clock of the patterns. With first set, the shader runs once without a mark, so that its first use does not
-- stop a fight. light draws the light map, or it is nil. The target and the shader of the scene come back afterwards.
local function paint(beat)
  used=true
  -- The number of quads changes in steps, because the driver reads the list of corners again for each new length.
  local full=min(MOST,ceil(max(1,n)/STEP)*STEP)
  ffi.fill(dots+n*20,(full-n)*80)
  turn=turn%TURNS+1
  local mesh=meshes[turn]
  mesh:setVertices(data,1,full*4)
  mesh:setDrawRange(1,full*6)
  shader:send('beat',beat%1000)
  g.push() g.scale(k)
  g.setBlendMode('alpha','premultiplied') g.setColor(1,1,1)
  g.setShader(shader)
  g.draw(mesh)
  g.setShader()
  g.pop()
end
function M.draw(beat,first,light)
  if held then return end
  local some=n>0 or first and not used
  kept=n>0
  if not some and not light then return end
  local target=g.getCanvas()
  g.push() g.origin()
  g.setCanvas(canvas)
  -- Without marks, only the part with the light changes.
  if some then g.clear(0,0,0,0) paint(beat) end
  if light then light() end
  g.setBlendMode('alpha','premultiplied') g.setColor(1,1,1)
  g.pop()
  if target then g.setCanvas(target) else g.setCanvas() end
end
return M
