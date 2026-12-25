-- The skins: smooth meshes from Blender that bend with the nodes of a figure. scripts/thornkeep/skins/make.py writes skins.bin.
-- Each corner of a mesh follows one or two bones. rig.lua places the bones, stage.lua draws the mesh with the GPU, and sculpt.lua draws
-- it with the processor.
local ffi=require 'ffi'
ffi.cdef[[
typedef struct { float x,y,z; uint8_t nx,ny,nz,part,r,g,b,open,b1,b2,w,none; } tk_corner;
typedef struct { float back[12],mid[3],half[3]; } tk_bone;
typedef struct { char name[24]; uint32_t corners,faces,bones; } tk_skin;
]]
local K={}
local function read()
  if love and love.filesystem then return assert(love.filesystem.read('skins.bin')) end
  local f=assert(io.open('games/thornkeep/skins.bin','rb'))
  local s=f:read('*a') f:close()
  return s
end
local list
-- The skins by number and by name. All threads read the same file, so the numbers are equal in each of them.
function K.all()
  if list then return list end
  list={}
  local s=read()
  assert(s:sub(1,4)=='NSK1','skins.bin is not a file of skins')
  local at,p=8,ffi.cast('const uint8_t*',s)
  list.source=s                            -- The pointers below lead into this string.
  for i=1,ffi.cast('const uint32_t*',p+4)[0] do
    local h=ffi.cast('const tk_skin*',p+at)
    local q={id=i,name=ffi.string(h.name),corners=h.corners,faces=h.faces,bones=h.bones}
    at=at+ffi.sizeof('tk_skin')
    q.bone=ffi.cast('const tk_bone*',p+at) at=at+ffi.sizeof('tk_bone')*q.bones
    q.corner=ffi.cast('const tk_corner*',p+at) at=at+ffi.sizeof('tk_corner')*q.corners
    q.index=ffi.cast('const uint16_t*',p+at) at=at+6*q.faces
    at=at+(-at)%4
    list[i],list[q.name]=q,q
  end
  return list
end
-- Bend a mesh. Its bones are the shapes of the list from the place i on. Return the skin and six numbers for each corner: its place in the
-- view and its normal. The next call writes over them. The shader in shapes.lua has the same rule.
local spots
function K.bend(list,i)
  spots=spots or ffi.new('float[?]',65536*6)
  local q=K.all()[list[i].r]
  for k=0,q.corners-1 do
    local c,v=q.corner[k],spots+k*6
    local a,b,w=list[i+c.b1],list[i+c.b2],c.w/255
    local x,y,z,nx,ny,nz=c.x,c.y,c.z,c.nx/127.5-1,c.ny/127.5-1,c.nz/127.5-1
    local u=1-w
    v[0]=u*(a.ax*x+a.ay*y+a.az*z+a.aw)+w*(b.ax*x+b.ay*y+b.az*z+b.aw)
    v[1]=u*(a.bx*x+a.by*y+a.bz*z+a.bw)+w*(b.bx*x+b.by*y+b.bz*z+b.bw)
    v[2]=u*(a.cx*x+a.cy*y+a.cz*z+a.cw)+w*(b.cx*x+b.cy*y+b.cz*z+b.cw)
    x=u*(a.ax*nx+a.ay*ny+a.az*nz)+w*(b.ax*nx+b.ay*ny+b.az*nz)
    y=u*(a.bx*nx+a.by*ny+a.bz*nz)+w*(b.bx*nx+b.by*ny+b.bz*nz)
    z=u*(a.cx*nx+a.cy*ny+a.cz*nz)+w*(b.cx*nx+b.cy*ny+b.cz*nz)
    local l=1/math.max(1e-6,math.sqrt(x*x+y*y+z*z))
    v[3],v[4],v[5]=x*l,y*l,z*l
  end
  return q,spots
end
-- The greatest depth of a bent mesh, and its greatest height above the ground, in pixels. The part below the water has no depth.
function K.reach(list,i)
  local q,v=K.bend(list,i)
  local deep,high,wet=0,-1e9,list[i].a%8>=4
  for k=0,q.corners*6-1,6 do
    local h=v[k+2]*.5-v[k+1]*.8660254
    if h>0 or not wet then deep=math.max(deep,math.abs(v[k+2])) end
    high=math.max(high,h)
  end
  return deep,high
end
return K
