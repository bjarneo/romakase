-- A figure is a list of small shapes on the nodes of a skeleton.
-- models.lua records the shapes of a look once. For each pose it places the nodes, and trace() writes the shapes in view space.
-- stage.lua draws the result with the GPU. sculpt.lua draws the same result with the CPU.
-- Model axes: x points forward, y points to the left hand, z points up. One unit is one pixel.
local ffi=require 'ffi'
local R={}
local sin,cos,floor,ceil,min,max,abs,sqrt=math.sin,math.cos,math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt
-- The camera looks down at 30 degrees, which gives a 2:1 ground tile.
local CE,SE=cos(math.rad(30)),sin(math.rad(30))
local FLAT=SE/CE
ffi.cdef[[
typedef struct { float x1,y1,z1,r1,x2,y2,z2,r2; int32_t n1,n2; float id; uint8_t r,g,b,a; } tk_limb;
typedef struct { float x,y,z,rx,ry,rz; int32_t n; float id; uint8_t r,g,b,a; } tk_egg;
typedef struct { float x1,y1,z1,x2,y2,z2,x3,y3,z3,bias; int32_t n1,n2,n3; float id; uint8_t r,g,b,a; } tk_face;
typedef struct { float x,y,z,bias,w,h; int32_t n; uint8_t r,g,b,a; } tk_dot;
typedef struct { float x,y,z,rx,ry,wide; int32_t n; uint8_t r,g,b,a; } tk_wave;
typedef struct { float x1,y1,z1,x2,y2,z2,x3,y3,z3,x4,y4,z4,bias,code,trim; int32_t n1,n2,n3,n4; uint8_t r,g,b,a; } tk_cloth;
// The meaning of the numbers depends on the kind. The alpha byte holds 32 times the kind, plus 16 for a glow, plus the finish.
// It holds 4 more for a figure in the water. Such a figure shows only what is above the ground of its root.
typedef struct { float ax,ay,az,aw,bx,by,bz,bw,cx,cy,cz,cw,ox,oy; uint8_t r,g,b,a; } tk_shape;
]]
R.LIMB,R.EGG,R.FACE,R.DOT,R.STREAK,R.WAVE,R.CLOTH,R.SKIN=0,1,2,3,4,5,6,7
-- A colour can carry a finish above its 24 bits: the look of a rare dye, or the strands of hair, fur and straw.
-- A finish uses the bits 1, 2 and 8 of the alpha byte. Gold and silver share one, and the colour tells them apart.
R.finish={ember=1,night=3,gold=8,silver=8,frost=9,spring=10,strand=11}
-- The weave of a panel of cloth is a sum of one pattern, one lower edge and any of the other numbers.
-- left and right put the second colour on the side seams, and lined puts it on the inner side. top is for the first panel
-- below a waist, whose folds begin flat. Each panel has fold1, fold2 or fold3 folds. bright lets the second colour glow.
R.weave={plain=0,stripes=1,bands=2,checks=3,fur=4,leaf=5,quilt=6,straw=7,motif=8,runes=9,halves=10,
  open=0,hem=16,wide=32,torn=48,fringe=64,tips=80,furred=96,cut=112,
  left=128,right=256,fold1=512,fold2=1024,fold3=1536,lined=2048,top=4096,bright=8192}
-- The trace adds the size of the figure to this sum, in steps of 16384, so that a pattern grows with a large figure.

-- Nodes. Three rows turn the axes of a node into view axes: to the right, down and toward the camera.
local NODES=192
local N=ffi.new('float[?]',NODES*12)
local Z=ffi.new('float[?]',NODES)          -- The size of the shapes on a node. Zero hides them.
local whole=ffi.new('float[?]',NODES)
for i=0,NODES-1 do whole[i]=1 end
R.N,R.Z=N,Z
local x0,y0,x1,y1=0,0,0,0                  -- The bounds of the traced shapes.

-- A picture for the interface can have a lower camera. The world has 30 degrees, so set this value again after the picture.
function R.camera(degrees) CE,SE=cos(math.rad(degrees)),sin(math.rad(degrees)) FLAT=SE/CE end
-- An eye or a gem has its own number of pixels. For a picture of another size, multiply these points of a traced list by the factor k.
function R.grow(out,n,k)
  for i=0,n-1 do
    local q=out[i]
    if q.a>=96 and q.a<128 then
      q.az,q.aw,q.bx=max(1,floor(q.az*k+.7)),max(1,floor(q.aw*k+.7)),q.bx+max(0,k-1)*3.75
      x1,y1=max(x1,q.ax+q.az),max(y1,q.ay+q.aw)
    end
  end
end
-- Set the facing and the size. Angle 0 faces the bottom of the screen and angles turn clockwise.
function R.view(angle,k)
  local ca,sa=cos(angle)*k,sin(angle)*k
  N[0],N[1],N[2],N[3]=-sa,ca,0,0
  N[4],N[5],N[6],N[7]=ca*SE,sa*SE,-CE*k,0
  N[8],N[9],N[10],N[11]=ca*CE,sa*CE,SE*k,0
  R.k=k
  R.side,R.top,R.turn=0,0,0
  ffi.copy(Z,whole,NODES*4)
  x0,y0,x1,y1=1e9,1e9,-1e9,-1e9
end
-- A ship in front of a body in the water hides what is behind its side and what is inside its hull. The side is way units to the front
-- of the root, and its rail is high units above the water. turn is the angle between the front and the way straight through the side.
-- A ship beside the body or behind it has a rail of 2 pixels here. It hides only the foam, because no foam lies on a hull.
-- Each picture starts without a ship.
function R.wall(way,high,turn)
  turn=turn or 0
  local c=cos(turn)
  R.side,R.turn=way*c*R.k,turn
  R.top=N[4]*c-N[5]*sin(turn)>.12*R.k and max(4,high*R.k) or 2
end
function R.bounds() return x0,y0,x1,y1 end
-- Move the root to a seat on another figure, and change the size. The rider keeps half of a small pitch and a third of a steep one.
-- The node back gets the place of the seat and its full turn.
function R.seat(n,x,y,z,k,hip,back)
  local m=N+n*12
  local a,b,c=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11]
  if back then
    local q=N+back*12
    for j=0,2 do
      local u,v,w=m[j],m[j+4],m[j+8]
      local s=k/max(1e-6,sqrt(u*u+v*v+w*w))
      q[j],q[j+4],q[j+8]=u*s,v*s,w*s
    end
    q[3],q[7],q[11]=a,b,c
  end
  local t=.15+.35*(N[2]*m[2]+N[6]*m[6]+N[10]*m[10])/(R.k*R.k)
  for j=0,2 do
    local u,v,w=N[j]+(m[j]-N[j])*t,N[j+4]+(m[j+4]-N[j+4])*t,N[j+8]+(m[j+8]-N[j+8])*t
    -- An axis between two others is shorter, so give it its length back.
    local s=k/max(1e-6,sqrt(u*u+v*v+w*w))
    N[j],N[j+4],N[j+8]=u*s,v*s,w*s
  end
  N[3],N[7],N[11]=a-N[2]*hip,b-N[6]*hip,c-N[10]*hip
  R.k=k
  ffi.copy(Z,whole,NODES*4)
end
-- Place a node on its parent. Yaw turns to the left, pitch leans forward and roll lifts the left side.
function R.joint(n,parent,x,y,z,yaw,pitch,roll)
  local cw,sw,cp,sp,cr,sr=cos(yaw),sin(yaw),cos(pitch),sin(pitch),cos(roll),sin(roll)
  local r1,r2,r3=cw*cp,cw*sp*sr-sw*cr,cw*sp*cr+sw*sr
  local r4,r5,r6=sw*cp,sw*sp*sr+cw*cr,sw*sp*cr-cw*sr
  local r7,r8,r9=-sp,cp*sr,cp*cr
  local m,q=N+n*12,N+parent*12
  local a,b,c,d=q[0],q[1],q[2],q[3]
  m[0],m[1],m[2],m[3]=a*r1+b*r4+c*r7,a*r2+b*r5+c*r8,a*r3+b*r6+c*r9,a*x+b*y+c*z+d
  a,b,c,d=q[4],q[5],q[6],q[7]
  m[4],m[5],m[6],m[7]=a*r1+b*r4+c*r7,a*r2+b*r5+c*r8,a*r3+b*r6+c*r9,a*x+b*y+c*z+d
  a,b,c,d=q[8],q[9],q[10],q[11]
  m[8],m[9],m[10],m[11]=a*r1+b*r4+c*r7,a*r2+b*r5+c*r8,a*r3+b*r6+c*r9,a*x+b*y+c*z+d
end
-- Place a node with the axes of its parent.
local function spot(n,parent,x,y,z)
  local m,q=N+n*12,N+parent*12
  local a,b,c=q[0],q[1],q[2]
  m[3]=a*x+b*y+c*z+q[3] m[0],m[1],m[2]=a,b,c
  a,b,c=q[4],q[5],q[6]
  m[7]=a*x+b*y+c*z+q[7] m[4],m[5],m[6]=a,b,c
  a,b,c=q[8],q[9],q[10]
  m[11]=a*x+b*y+c*z+q[11] m[8],m[9],m[10]=a,b,c
end
R.spot=spot
-- Place a node that points its x axis along a direction. Its y axis stays close to the y axis of the parent.
function R.aim(n,parent,x,y,z,dx,dy,dz)
  local l=1/max(1e-6,sqrt(dx*dx+dy*dy+dz*dz))
  dx,dy,dz=dx*l,dy*l,dz*l
  l=1/max(1e-4,sqrt(1-min(1,dy*dy)))
  local ux,uy,uz=-dy*dx*l,(1-dy*dy)*l,-dy*dz*l
  local wx,wy,wz=dy*uz-dz*uy,dz*ux-dx*uz,dx*uy-dy*ux
  local m,q=N+n*12,N+parent*12
  local a,b,c,d=q[0],q[1],q[2],q[3]
  m[0],m[1],m[2],m[3]=a*dx+b*dy+c*dz,a*ux+b*uy+c*uz,a*wx+b*wy+c*wz,a*x+b*y+c*z+d
  a,b,c,d=q[4],q[5],q[6],q[7]
  m[4],m[5],m[6],m[7]=a*dx+b*dy+c*dz,a*ux+b*uy+c*uz,a*wx+b*wy+c*wz,a*x+b*y+c*z+d
  a,b,c,d=q[8],q[9],q[10],q[11]
  m[8],m[9],m[10],m[11]=a*dx+b*dy+c*dz,a*ux+b*uy+c*uz,a*wx+b*wy+c*wz,a*x+b*y+c*z+d
end
-- Stretch the axes of a node.
function R.stretch(n,sx,sy,sz)
  local m=N+n*12
  m[0],m[1],m[2]=m[0]*sx,m[1]*sy,m[2]*sz
  m[4],m[5],m[6]=m[4]*sx,m[5]*sy,m[6]*sz
  m[8],m[9],m[10]=m[8]*sx,m[9]*sy,m[10]*sz
end

-- Recorder --------------------------------------------------------------------
-- These functions match sculpt.lua, but the numbers are relative to the node s.node.
local function rgb(c) return floor(c/65536)%256,floor(c/256)%256,c%256 end
-- Two shapes that touch need different numbers, because the ink between them follows the numbers.
local function nextId(s) s.n=s.n%120+1 return s.n end
-- glow=true draws a shape in its two brightest shades. glow=R.SHEEN is for polished metal and thin cloth, which get only a little darker in the shadow.
local SHEEN=2
R.SHEEN=SHEEN
local function put(list,id,c,kind,glow,...)
  local r,g,b=rgb(c)
  -- A finish of the colour goes before the sheen.
  local fin=floor(c/16777216)%16
  list[#list+1]={id=id,r=r,g=g,b=b,a=kind*32+(glow and glow~=SHEEN and 16 or 0)+(fin>0 and fin or glow==SHEEN and SHEEN or 0),...}
end
-- A tapered capsule between two nodes.
function R.bond(s,n1,ax,ay,az,n2,bx,by,bz,r1,r2,c,glow)
  put(s.limbs,nextId(s),c,0,glow,ax,ay,az,r1,bx,by,bz,r2 or r1,n1,n2)
end
function R.limb(s,ax,ay,az,bx,by,bz,r1,r2,c,glow) R.bond(s,s.node,ax,ay,az,s.node,bx,by,bz,r1,r2,c,glow) end
function R.ball(s,x,y,z,r,c,glow) R.limb(s,x,y,z,x,y,z,r,r,c,glow) end
function R.egg(s,x,y,z,rx,ry,rz,c,glow) put(s.eggs,nextId(s),c,1,glow,x,y,z,rx,ry,rz,s.node) end
local function face(s,id,a,b,d,c,bias,glow)
  put(s.faces,id,c,2,glow,a[1],a[2],a[3],b[1],b[2],b[3],d[1],d[2],d[3],bias or 0,a[4] or s.node,b[4] or s.node,d[4] or s.node)
end
-- Each corner is a point {x,y,z}. A fourth number selects a different node for that corner.
function R.tri(s,a,b,d,c,bias,glow) face(s,nextId(s),a,b,d,c,bias,glow) end
function R.quad(s,a,b,d,e,c,bias,glow) local id=nextId(s) face(s,id,a,b,d,c,bias,glow) face(s,id,a,d,e,c,bias,glow) end
-- A box with its centre at x,y,z. Yaw turns the box around the vertical axis.
function R.box(s,x,y,z,lx,ly,lz,c,yaw,glow)
  local k,q=cos(yaw or 0),sin(yaw or 0)
  local function v(i,j,m)
    local a,b=i*lx/2,j*ly/2
    return {x+a*k-b*q,y+a*q+b*k,z+m*lz/2}
  end
  R.quad(s,v(-1,-1,1),v(1,-1,1),v(1,1,1),v(-1,1,1),c,0,glow)
  R.quad(s,v(-1,-1,-1),v(1,-1,-1),v(1,1,-1),v(-1,1,-1),c,0,glow)
  for _,f in ipairs({{-1,-1,1,-1},{1,-1,1,1},{1,1,-1,1},{-1,1,-1,-1}}) do
    R.quad(s,v(f[1],f[2],-1),v(f[3],f[4],-1),v(f[3],f[4],1),v(f[1],f[2],1),c,0,glow)
  end
end
-- A panel of cloth. The corners follow the clock from the upper left one, as seen from outside. Each is a point like the one of a face.
-- One panel is one shape, and it has folds, a pattern and a hem in the second colour trim. weave is a sum of numbers from R.weave.
function R.cloth(s,a,b,d,e,c,weave,trim,bias)
  local q=s.node
  -- A plan that collects its shapes in a table of its own can have no list for cloth.
  s.cloths=s.cloths or {}
  put(s.cloths,0,c,R.CLOTH,false,a[1],a[2],a[3],b[1],b[2],b[3],d[1],d[2],d[3],e[1],e[2],e[3],bias or 0,nextId(s)*131072+(weave or 0),(trim or c)%16777216,a[4] or q,b[4] or q,d[4] or q,e[4] or q)
end
-- Pixels that sit just in front of a point, for eyes and gems.
function R.dot(s,x,y,z,c,bias,w,h) put(s.dots,0,c,3,false,x,y,z,bias or 1.5,ceil(w or 1),ceil(h or 1),s.node) end
-- One piece of the faint streak behind a blade. The fourth number of a corner is its node and the fifth its level from 0 to 12.
function R.streak(s,a,b,d,c)
  put(s.trails,0,c,4,false,a[1],a[2],a[3],b[1],b[2],b[3],d[1],d[2],d[3],0,a[4],b[4],d[4],a[5],b[5],d[5])
end
-- Foam and waves on the water around a body. rx and ry are the size of the body at the water line, and wide is the way of the waves.
-- The size of the node gives the power of the foam. The waves follow s.tide, a slow clock from 0 to 4 that move() sets.
function R.wave(s,x,y,z,rx,ry,wide,c) put(s.waves,0,c,5,false,x,y,z,rx,ry,wide,s.node) end
-- A soft spot on the ground, such as deep water. Its colour is strong in the middle and fades to the rim.
function R.pool(s,x,y,z,rx,ry,c) put(s.waves,0,c,5,true,x,y,z,rx,ry,0,s.node) end
-- A soft spot of mist or smoke. Where these spots overlap, the denser one shows, so they join into one cloud. The way 1 marks them.
function R.mist(s,x,y,z,rx,ry,c) put(s.waves,0,c,5,true,x,y,z,rx,ry,1,s.node) end
-- A mesh from skins.bin that bends with the nodes. Its bones stand in the order of the file. Each bone is a table:
--   at    the node that gives the place             turn  another node that gives the axes, or nil for the same node
--   aim   the node to which the x axis points, for a node that has no turn of its own. away is the node from which it points
--   side  the front of the node and not its top gives the last axis, for a bone that stands upright
--   tube  the size of the node changes only the thickness of the skin and not its length
-- One bone takes one shape of the list. The shape holds the way from the mesh to the view.
function R.skin(s,name,bones)
  local q=assert(require 'skins'.all()[name],'There is no skin with the name '..name)
  assert(#bones==q.bones,'The skin '..name..' has '..q.bones..' bones')
  for _,b in ipairs(bones) do for _,k in ipairs{'at','turn','aim','away'} do assert(not b[k] or b[k]<NODES,'A bone uses a node above the limit') end end
  s.skins=s.skins or {}
  -- Two skins that touch need different numbers for the ink. A skin can use 4 numbers for its own parts.
  s.skins[#s.skins+1]={skin=q,bones=bones,id=1+#s.skins*4%116}
end
-- Record a look. The model keeps its measures in s.m. With s.m.wet, the figure stands in the water.
function R.record(model,o)
  local s={o=o,n=0,node=0,m={},limbs={},eggs={},faces={},dots={},trails={},waves={},cloths={},tide=0,move=model.move}
  model.build(s,o)
  local wet=s.m.wet and 4 or 0
  local function pack(list,kind,names)
    local out=ffi.new(kind..'[?]',max(1,#list))
    for i,q in ipairs(list) do
      local p=out[i-1]
      for k,name in ipairs(names) do p[name]=q[k] end
      p.r,p.g,p.b,p.a=q.r,q.g,q.b,q.a+((q.a<128 or q.a>=192) and wet or 0)
      if kind~='tk_dot' and kind~='tk_wave' and kind~='tk_cloth' then p.id=q.id end
    end
    return out,#list
  end
  local corners={'x1','y1','z1','x2','y2','z2','x3','y3','z3','bias','n1','n2','n3'}
  -- A node above the limit writes over other memory.
  for _,q in ipairs{{s.limbs,9,10},{s.eggs,7,7},{s.faces,11,13},{s.dots,7,7},{s.trails,11,13},{s.waves,7,7},{s.cloths,16,19}} do
    for _,p in ipairs(q[1]) do for k=q[2],q[3] do assert(p[k]>=0 and p[k]<NODES,'A shape uses a node above the limit') end end
  end
  s.trailLevel=ffi.new('float[?]',max(1,#s.trails*3))
  for i,q in ipairs(s.trails) do for k=0,2 do s.trailLevel[(i-1)*3+k]=q[14+k] q[14+k]=nil end end
  s.limbs,s.limbCount=pack(s.limbs,'tk_limb',{'x1','y1','z1','r1','x2','y2','z2','r2','n1','n2'})
  s.eggs,s.eggCount=pack(s.eggs,'tk_egg',{'x','y','z','rx','ry','rz','n'})
  s.faces,s.faceCount=pack(s.faces,'tk_face',corners)
  s.dots,s.dotCount=pack(s.dots,'tk_dot',{'x','y','z','bias','w','h','n'})
  s.trails,s.trailCount=pack(s.trails,'tk_face',corners)
  s.waves,s.waveCount=pack(s.waves,'tk_wave',{'x','y','z','rx','ry','wide','n'})
  s.cloths,s.clothCount=pack(s.cloths,'tk_cloth',{'x1','y1','z1','x2','y2','z2','x3','y3','z3','x4','y4','z4','bias','code','trim','n1','n2','n3','n4'})
  s.count=s.limbCount+s.eggCount+s.faceCount+s.dotCount+s.trailCount+s.waveCount+s.clothCount
  for _,q in ipairs(s.skins or {}) do s.count=s.count+q.skin.bones end
  return s
end

-- Trace ------------------------------------------------------------------------
-- Write every shape of a figure for the present nodes. Return the next free place.
-- A shape of a wet figure that is below the water takes no place and no room in the picture.
local function limbs(list,count,out,n,k,wet)
  local l,t,r,b=x0,y0,x1,y1
  for i=0,count-1 do
    local p=list[i]
    local u,v=N+p.n1*12,N+p.n2*12
    local r1,r2=p.r1*Z[p.n1]*k,p.r2*Z[p.n2]*k
    if r1>0 then
      local x,y,z=p.x1,p.y1,p.z1
      local ax,ay,az=u[0]*x+u[1]*y+u[2]*z+u[3],u[4]*x+u[5]*y+u[6]*z+u[7],u[8]*x+u[9]*y+u[10]*z+u[11]
      x,y,z=p.x2,p.y2,p.z2
      local bx,by,bz=v[0]*x+v[1]*y+v[2]*z+v[3],v[4]*x+v[5]*y+v[6]*z+v[7],v[8]*x+v[9]*y+v[10]*z+v[11]
      if not wet or max(az*SE-ay*CE+r1,bz*SE-by*CE+r2)>0 then
        local c,d=ay+r1,by+r2
        if wet then c,d=min(c,(az+r1)*FLAT),min(d,(bz+r2)*FLAT) end
        l,r=min(l,ax-r1,bx-r2),max(r,ax+r1,bx+r2)
        t,b=min(t,ay-r1,by-r2),max(b,c,d)
        local q=out[n]
        n=n+1
        q.ax,q.ay,q.az,q.aw,q.bx,q.by,q.bz,q.bw,q.cx=ax,ay,az,r1,bx,by,bz,r2,p.id
        q.r,q.g,q.b,q.a=p.r,p.g,p.b,p.a
      end
    end
  end
  x0,y0,x1,y1=l,t,r,b
  return n
end
-- The surface of an egg is the set of points where v' inverse(E) v is 1. E sums the squares of the turned axes.
local function eggs(list,count,out,n,wet)
  local l,t,r,b=x0,y0,x1,y1
  for i=0,count-1 do
    local p=list[i]
    local m=N+p.n*12
    local s=Z[p.n]
    if s>0 then
      local a1,a2,a3,b1,b2,b3,c1,c2,c3=m[0],m[1],m[2],m[4],m[5],m[6],m[8],m[9],m[10]
      local x,y,z=p.x,p.y,p.z
      local ex,ey,ez=a1*x+a2*y+a3*z+m[3],b1*x+b2*y+b3*z+m[7],c1*x+c2*y+c3*z+m[11]
      x,y,z=p.rx*s,p.ry*s,p.rz*s
      a1,a2,a3,b1,b2,b3,c1,c2,c3=a1*x,a2*y,a3*z,b1*x,b2*y,b3*z,c1*x,c2*y,c3*z
      local xx,yy,zz=a1*a1+a2*a2+a3*a3,b1*b1+b2*b2+b3*b3,c1*c1+c2*c2+c3*c3
      local yz=b1*c1+b2*c2+b3*c3
      local hx,hy=sqrt(xx),sqrt(yy)
      if not wet or ez*SE-ey*CE+sqrt(zz*SE*SE+yy*CE*CE-2*yz*SE*CE)>0 then
        local d=ey+hy
        if wet then d=min(d,(ez+sqrt(zz))*FLAT) end
        l,r,t,b=min(l,ex-hx),max(r,ex+hx),min(t,ey-hy),max(b,d)
        local q=out[n]
        n=n+1
        q.ax,q.ay,q.az,q.aw=ex,ey,ez,xx
        q.bx,q.by,q.bz,q.bw=a1*b1+a2*b2+a3*b3,a1*c1+a2*c2+a3*c3,yy,yz
        q.cx,q.cy,q.cz,q.cw=p.id,zz,hx,hy
        q.r,q.g,q.b,q.a=p.r,p.g,p.b,p.a
      end
    end
  end
  x0,y0,x1,y1=l,t,r,b
  return n
end
-- Each face takes the same way through this loop. A branch around this many values can make the compiler give up on the loop.
-- This happened in one of four starts of the game, and each figure then needed three times as long until the end.
local function faces(list,count,out,n,k,wet)
  local l,t,r,b=x0,y0,x1,y1
  -- One path of the code serves wet and dry figures, because the compiler gives up on a second path here.
  local low=wet and 0 or -1e9
  for i=0,count-1 do
    local p=list[i]
    if Z[p.n1]>0 then
      local u,v,w=N+p.n1*12,N+p.n2*12,N+p.n3*12
      local x,y,z=p.x1,p.y1,p.z1
      local ax,ay,az=u[0]*x+u[1]*y+u[2]*z+u[3],u[4]*x+u[5]*y+u[6]*z+u[7],u[8]*x+u[9]*y+u[10]*z+u[11]
      x,y,z=p.x2,p.y2,p.z2
      local bx,by,bz=v[0]*x+v[1]*y+v[2]*z+v[3],v[4]*x+v[5]*y+v[6]*z+v[7],v[8]*x+v[9]*y+v[10]*z+v[11]
      x,y,z=p.x3,p.y3,p.z3
      local cx,cy,cz=w[0]*x+w[1]*y+w[2]*z+w[3],w[4]*x+w[5]*y+w[6]*z+w[7],w[8]*x+w[9]*y+w[10]*z+w[11]
      local ux,uy,uz,vx,vy,vz=bx-ax,by-ay,bz-az,cx-ax,cy-ay,cz-az
      local nx,ny,nz=uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx
      -- A face that shows only its edge covers no pixels. on is 0 for it, so the next shape takes its place in the list.
      -- It is 0 for a face below the water too.
      local on=min(1,floor(abs(nz)*50))*max(0,min(1,ceil(max(az*SE-ay*CE,bz*SE-by*CE,cz*SE-cy*CE)-low)))
      local off=(1-on)*1e9
      l,r=min(l,ax+off,bx+off,cx+off),max(r,ax-off,bx-off,cx-off)
      t,b=min(t,ay+off,by+off,cy+off),max(b,ay-off,by-off,cy-off)
      -- Turn the normal to the viewer. A choice between two values here stops the compiler. The small number keeps a face of no size finite.
      local s=nz/(abs(nz)*sqrt(nx*nx+ny*ny+nz*nz)+1e-12)
      local bias=p.bias*k
      local q=out[n]
      n=n+on
      q.ax,q.ay,q.az,q.aw,q.bx,q.by=ax,ay,bx,by,cx,cy
      q.bz,q.bw,q.cx,q.cy,q.cz,q.cw=az+bias,bz+bias,p.id,cz+bias,nx*s,ny*s
      q.r,q.g,q.b,q.a=p.r,p.g,p.b,p.a
    end
  end
  x0,y0,x1,y1=l,t,r,b
  return n
end
-- The faces of a streak hold a level for each corner in place of the depth. They need no normal.
local function streaks(list,count,out,n,levels)
  local l,t,r,b=x0,y0,x1,y1
  for i=0,count-1 do
    local p=list[i]
    if Z[p.n1]>0 then
      local u,v,w=N+p.n1*12,N+p.n2*12,N+p.n3*12
      local x,y,z=p.x1,p.y1,p.z1
      local ax,ay=u[0]*x+u[1]*y+u[2]*z+u[3],u[4]*x+u[5]*y+u[6]*z+u[7]
      x,y,z=p.x2,p.y2,p.z2
      local bx,by=v[0]*x+v[1]*y+v[2]*z+v[3],v[4]*x+v[5]*y+v[6]*z+v[7]
      x,y,z=p.x3,p.y3,p.z3
      local cx,cy=w[0]*x+w[1]*y+w[2]*z+w[3],w[4]*x+w[5]*y+w[6]*z+w[7]
      local on=min(1,floor(abs((bx-ax)*(cy-ay)-(by-ay)*(cx-ax))*50))
      local off=(1-on)*1e9
      l,r=min(l,ax+off,bx+off,cx+off),max(r,ax-off,bx-off,cx-off)
      t,b=min(t,ay+off,by+off,cy+off),max(b,ay-off,by-off,cy-off)
      local q=out[n]
      n=n+on
      q.ax,q.ay,q.az,q.aw,q.bx,q.by=ax,ay,bx,by,cx,cy
      q.bz,q.bw,q.cy=levels[i*3],levels[i*3+1],levels[i*3+2] q.cx,q.cz,q.cw=0,0,0
      q.r,q.g,q.b,q.a=p.r,p.g,p.b,p.a
    end
  end
  x0,y0,x1,y1=l,t,r,b
  return n
end
-- A panel keeps its four corners. Two numbers hold their depths in steps of an eighth of a pixel.
-- One number for the depths of two corners, in eighths of a pixel: the first one times 1/32 and the second one times 1/131072.
-- All numbers of a panel stay small, because the tests take a large number for a fault. A power of two loses no digit.
local function deep(a,b) return floor((max(-255,min(255,a))+256)*8+.5)/32+floor((max(-255,min(255,b))+256)*8+.5)/131072 end
local THREAD=1.15           -- The least width of a panel in pixels. With less, single pixels float beside the figure.
local function cloths(list,count,out,n,k,wet)
  local l,t,r,b=x0,y0,x1,y1
  local low=wet and 0 or -1e9
  local size=16384*max(0,min(7,floor(k*.5+.5)-1))
  for i=0,count-1 do
    local p=list[i]
    local u,v,w,m=N+p.n1*12,N+p.n2*12,N+p.n3*12,N+p.n4*12
    if Z[p.n1]>0 then
      local x,y,z=p.x1,p.y1,p.z1
      local ax,ay,az=u[0]*x+u[1]*y+u[2]*z+u[3],u[4]*x+u[5]*y+u[6]*z+u[7],u[8]*x+u[9]*y+u[10]*z+u[11]
      x,y,z=p.x2,p.y2,p.z2
      local bx,by,bz=v[0]*x+v[1]*y+v[2]*z+v[3],v[4]*x+v[5]*y+v[6]*z+v[7],v[8]*x+v[9]*y+v[10]*z+v[11]
      x,y,z=p.x3,p.y3,p.z3
      local cx,cy,cz=w[0]*x+w[1]*y+w[2]*z+w[3],w[4]*x+w[5]*y+w[6]*z+w[7],w[8]*x+w[9]*y+w[10]*z+w[11]
      x,y,z=p.x4,p.y4,p.z4
      local dx,dy,dz=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11]
      -- A panel that shows its edge gets the width of a thread. h leads across the panel and v leads down. This part has no
      -- branches, because the compiler makes garbage of the pointers at each branch.
      local area=(cx-ax)*(dy-by)-(cy-ay)*(dx-bx)
      local hx,hy,vx,vy=bx-ax+cx-dx,by-ay+cy-dy,dx-ax+cx-bx,dy-ay+cy-by
      local hh,vv=hx*hx+hy*hy,vx*vx+vy*vy
      local far=sqrt(max(hh,vv,1e-9))
      -- area is two times the area, and far is two times the length of the longer side. A tiny panel stays as it is.
      local o=max(0,THREAD-abs(area)/far)*.5/far*min(1,max(0,far-1))*max(-1,min(1,area*1e9+1))
      -- Move the left side and the right side apart when the panel is long, or its upper and its lower edge when it is wide.
      local tall=max(0,min(1,(vv-hh)*1e9+1))
      local ox,oy,qx,qy=vy*o*tall,-vx*o*tall,-hy*o*(1-tall),hx*o*(1-tall)
      ax,ay,bx,by=ax-ox-qx,ay-oy-qy,bx+ox-qx,by+oy-qy
      cx,cy,dx,dy=cx+ox+qx,cy+oy+qy,dx-ox+qx,dy-oy+qy
      -- on is 0 for a panel of no size and for a panel below the water, so the next shape takes its place in the list.
      local on=min(1,floor(far*10))*max(0,min(1,ceil(max(az*SE-ay*CE,bz*SE-by*CE,cz*SE-cy*CE,dz*SE-dy*CE)-low)))
      local off=(1-on)*1e9
      l,r=min(l,ax+off,bx+off,cx+off,dx+off),max(r,ax-off,bx-off,cx-off,dx-off)
      t,b=min(t,ay+off,by+off,cy+off,dy+off),max(b,ay-off,by-off,cy-off,dy-off)
      local bias=p.bias*k
      local q=out[n]
      n=n+on
      q.ax,q.ay,q.az,q.aw,q.bx,q.by,q.cz,q.cw=ax,ay,bx,by,cx,cy,dx,dy
      q.cx,q.cy,q.bz,q.bw=(p.code+size)/131072,p.trim/131072,deep(az+bias,bz+bias),deep(cz+bias,dz+bias)
      q.r,q.g,q.b,q.a=p.r,p.g,p.b,p.a
    end
  end
  x0,y0,x1,y1=l,t,r,b
  return n
end
local function dots(list,count,out,n,wet)
  local l,t,r,b=x0,y0,x1,y1
  for i=0,count-1 do
    local p=list[i]
    local m=N+p.n*12
    if Z[p.n]>0 then
      local x,y,z=p.x,p.y,p.z
      local ax,ay,az=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11]
      if not wet or az*SE-ay*CE>0 then
        local q=out[n]
        n=n+1
        q.ax,q.ay=floor(ax),floor(ay)
        q.az,q.aw,q.bx=p.w,p.h,az+p.bias*2
        q.r,q.g,q.b,q.a=p.r,p.g,p.b,p.a
        l,r,t,b=min(l,q.ax),max(r,q.ax+p.w),min(t,q.ay),max(b,q.ay+p.h)
      end
    end
  end
  x0,y0,x1,y1=l,t,r,b
  return n
end
-- A wave lies on the plane of the x and y axes of its node. The shape holds the way from the screen back to this plane.
local function waves(list,count,out,n,k,tide)
  local l,t,r,b=x0,y0,x1,y1
  for i=0,count-1 do
    local p=list[i]
    local m=N+p.n*12
    local s=Z[p.n]
    local rx,ry=p.rx,p.ry
    local ax,ay,bx,by=m[0]*rx,m[4]*rx,m[1]*ry,m[5]*ry
    local d=ax*by-ay*bx
    if s>0 and abs(d)>.5 then
      d=1/d
      local x,y,z=p.x,p.y,p.z
      local cx,cy=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7]
      -- The mean size of the body in pixels turns a distance into a part of the body.
      local size=(sqrt(ax*ax+ay*ay+m[8]*m[8]*rx*rx)+sqrt(bx*bx+by*by+m[9]*m[9]*ry*ry))*.5
      local wide=p.wide*k
      local far=1+wide/size
      local hx,hy=sqrt(ax*ax+bx*bx)*far,sqrt(ay*ay+by*by)*far
      l,r,t,b=min(l,cx-hx),max(r,cx+hx),min(t,cy-hy),max(b,cy+hy)
      local q=out[n]
      n=n+1
      q.ax,q.ay,q.az,q.aw=cx,cy,hx,hy
      q.bx,q.by,q.bz,q.bw=by*d,-bx*d,-ay*d,ax*d
      q.cx,q.cy,q.cz,q.cw=tide,size,wide,s
      q.r,q.g,q.b,q.a=p.r,p.g,p.b,p.a
    end
  end
  x0,y0,x1,y1=l,t,r,b
  return n
end
-- The matrix of a bone in the view: three rows, each with the place at its end.
local B=ffi.new('float[12]')
local function bone(b)
  local m,t=N+b.at*12,N+(b.turn or b.at)*12
  local a1,b1,c1,a2,b2,c2,a3,b3,c3=t[0],t[4],t[8],t[1],t[5],t[9],t[2],t[6],t[10]
  if b.aim or b.away then
    -- The x axis leads to the next node, and the z axis stays close to the one of the node.
    local q=N+(b.aim or b.away)*12
    local x,y,z=q[3]-m[3],q[7]-m[7],q[11]-m[11]
    if b.away then x,y,z=-x,-y,-z end
    if b.side then a3,b3,c3=a1,b1,c1 end
    local k=sqrt(a3*a3+b3*b3+c3*c3)
    local l=k/max(1e-6,sqrt(x*x+y*y+z*z))
    if l<k*1e5 then
      a1,b1,c1=x*l,y*l,z*l
      l=(a3*a1+b3*b1+c3*c1)/(k*k)
      a3,b3,c3=a3-a1*l,b3-b1*l,c3-c1*l
      l=k/max(1e-6,sqrt(a3*a3+b3*b3+c3*c3))
      a3,b3,c3=a3*l,b3*l,c3*l
      -- The axes of the view are left-handed, because y points down there.
      a2,b2,c2=-(b3*c1-c3*b1)/k,-(c3*a1-a3*c1)/k,-(a3*b1-b3*a1)/k
    end
  end
  local wide=Z[b.at]
  local long=b.tube and wide>0 and 1 or wide
  B[0],B[1],B[2],B[3]=a1*long,a2*wide,a3*wide,m[3]
  B[4],B[5],B[6],B[7]=b1*long,b2*wide,b3*wide,m[7]
  B[8],B[9],B[10],B[11]=c1*long,c2*wide,c3*wide,m[11]
  return wide
end
R.bone,R.B=bone,B
local function skins(list,out,n,wet)
  local l,t,r,b=x0,y0,x1,y1
  for _,s in ipairs(list) do
    local skin,from,shows=s.skin,n,false
    for i,q in ipairs(s.bones) do
      local p=skin.bone[i-1]
      if bone(q)>0 then
        shows=true
        -- The box around the corners of this bone.
        local x,y,z,u,v,w=p.mid[0],p.mid[1],p.mid[2],p.half[0],p.half[1],p.half[2]
        local cx,cy,cz=B[0]*x+B[1]*y+B[2]*z+B[3],B[4]*x+B[5]*y+B[6]*z+B[7],B[8]*x+B[9]*y+B[10]*z+B[11]
        local hx,hy,hz=abs(B[0])*u+abs(B[1])*v+abs(B[2])*w,abs(B[4])*u+abs(B[5])*v+abs(B[6])*w,abs(B[8])*u+abs(B[9])*v+abs(B[10])*w
        if not wet or (cz+hz)*SE-(cy-hy)*CE>0 then
          local d=cy+hy
          if wet then d=min(d,(cz+hz)*FLAT) end
          l,r,t,b=min(l,cx-hx),max(r,cx+hx),min(t,cy-hy),max(b,d)
        end
      end
      local a,o=p.back,out[n]
      n=n+1
      o.ax,o.ay,o.az,o.aw=B[0]*a[0]+B[1]*a[4]+B[2]*a[8],B[0]*a[1]+B[1]*a[5]+B[2]*a[9],B[0]*a[2]+B[1]*a[6]+B[2]*a[10],B[0]*a[3]+B[1]*a[7]+B[2]*a[11]+B[3]
      o.bx,o.by,o.bz,o.bw=B[4]*a[0]+B[5]*a[4]+B[6]*a[8],B[4]*a[1]+B[5]*a[5]+B[6]*a[9],B[4]*a[2]+B[5]*a[6]+B[6]*a[10],B[4]*a[3]+B[5]*a[7]+B[6]*a[11]+B[7]
      o.cx,o.cy,o.cz,o.cw=B[8]*a[0]+B[9]*a[4]+B[10]*a[8],B[8]*a[1]+B[9]*a[5]+B[10]*a[9],B[8]*a[2]+B[9]*a[6]+B[10]*a[10],B[8]*a[3]+B[9]*a[7]+B[10]*a[11]+B[11]
      o.r,o.g,o.b,o.a=skin.id,i-1,s.id,wet and 228 or 224
    end
    if not shows then n=from end
  end
  x0,y0,x1,y1=l,t,r,b
  return n
end
if jit then jit.off(skins) end
function R.trace(f,out,n)
  local k,wet=R.k,f.m.wet
  if f.skins then n=skins(f.skins,out,n,wet) end
  if f.waveCount>0 then n=waves(f.waves,f.waveCount,out,n,k,f.tide) end
  if f.trailCount>0 then n=streaks(f.trails,f.trailCount,out,n,f.trailLevel) end
  n=limbs(f.limbs,f.limbCount,out,n,k,wet)
  n=eggs(f.eggs,f.eggCount,out,n,wet)
  if f.faceCount>0 then n=faces(f.faces,f.faceCount,out,n,k,wet) end
  if f.clothCount>0 then n=cloths(f.cloths,f.clothCount,out,n,k,wet) end
  return dots(f.dots,f.dotCount,out,n,wet)
end
return R
