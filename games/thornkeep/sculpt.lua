-- Sculpt small 3D shapes into pixel sprites. The art script and the game share this module.
-- Model axes: x points forward, y points to the left hand, z points up. One unit is one pixel.
local ffi=require 'ffi'
local S={}
local sin,cos,floor,max,min,abs,sqrt=math.sin,math.cos,math.floor,math.max,math.min,math.abs,math.sqrt
-- The camera looks down at 30 degrees, which gives a 2:1 ground tile.
local CE,SE=cos(math.rad(30)),sin(math.rad(30))
-- The light comes from the upper left of the screen.
local LX,LY,LZ=-.46,.62,.64

local ramps={}
local function rgb(c) return floor(c/65536),floor(c/256)%256,c%256 end
-- Shadows move toward violet and highlights move toward warm yellow.
local function ramp(c)
  local r=ramps[c]
  if r then return r end
  local R,G,B=rgb(c)
  local function mix(f,a,b,d,u)
    return {min(255,R*f*(1-u)+a*u),min(255,G*f*(1-u)+b*u),min(255,B*f*(1-u)+d*u)}
  end
  r={mix(.34,24,14,46,.35),mix(.58,40,26,72,.22),mix(.82,70,50,90,.08),{R,G,B},mix(1.12,255,236,180,.14),mix(1.2,255,246,214,.38)}
  ramps[c]=r
  return r
end

function S.new(w,h,ox,oy)
  return {w=w,h=h,ox=ox,oy=oy,z=ffi.new('float[?]',w*h),px=ffi.new('uint8_t[?]',w*h*4),id=ffi.new('uint8_t[?]',w*h),n=0,k=1}
end
function S.clear(s)
  s.k,s.lie=1,false
  ffi.fill(s.px,s.w*s.h*4) ffi.fill(s.id,s.w*s.h)
  for i=0,s.w*s.h-1 do s.z[i]=-1e9 end
  s.n=0
end
-- Set the facing. Angle 0 faces the bottom of the screen and angles turn clockwise.
function S.face(s,a)
  s.ca,s.sa=cos(a),sin(a)
end
local function project(s,x,y,z)
  local k=s.k
  -- A fallen figure lies on its back.
  if s.lie then x,z=(14-z)*.9,x*.6+3 end
  x,y,z=x*k,y*k,z*k
  -- Forward maps to the screen bottom when the angle is 0.
  local wx=y*s.ca-x*s.sa
  local wy=x*s.ca+y*s.sa
  return wx,wy*SE-z*CE,wy*CE+z*SE
end
local function shade(s,i,nx,ny,nz,c,glow)
  local d=nx*LX+ny*-LY+nz*LZ
  local level
  if glow then level=d>.55 and 6 or 5
  else level=d<-.42 and 1 or d<-.02 and 2 or d<.34 and 3 or d<.74 and 4 or d<.93 and 5 or 6 end
  local t=ramp(c)[level]
  s.px[i*4],s.px[i*4+1],s.px[i*4+2],s.px[i*4+3]=t[1],t[2],t[3],255
end
-- A tapered capsule from a to b. Equal points give a sphere.
function S.limb(s,x1,y1,z1,x2,y2,z2,r1,r2,c,glow)
  r2=r2 or r1
  r1,r2=r1*s.k,r2*s.k
  local ax,ay,ad=project(s,x1,y1,z1)
  local bx,by,bd=project(s,x2,y2,z2)
  s.n=s.n%250+1
  local id=s.n
  local R=max(r1,r2)
  local x0,x9=max(0,floor(min(ax,bx)-R+s.ox)),min(s.w-1,floor(max(ax,bx)+R+s.ox)+1)
  local y0,y9=max(0,floor(min(ay,by)-R+s.oy)),min(s.h-1,floor(max(ay,by)+R+s.oy)+1)
  local dx,dy=bx-ax,by-ay
  local len2=dx*dx+dy*dy
  for py=y0,y9 do
    for px=x0,x9 do
      local qx,qy=px+.5-s.ox-ax,py+.5-s.oy-ay
      local t=len2>.0001 and max(0,min(1,(qx*dx+qy*dy)/len2)) or (bd>ad and 1 or 0)
      local r=r1+(r2-r1)*t
      local ex,ey=qx-dx*t,qy-dy*t
      local d2=ex*ex+ey*ey
      if d2<=r*r then
        local nz=sqrt(r*r-d2)
        local depth=ad+(bd-ad)*t+nz
        local i=py*s.w+px
        if depth>s.z[i] then
          s.z[i]=depth s.id[i]=id
          shade(s,i,ex/r,ey/r,nz/r,c,glow)
        end
      end
    end
  end
end
function S.ball(s,x,y,z,r,c,glow) S.limb(s,x,y,z,x,y,z,r,r,c,glow) end
-- An axis-aligned ellipsoid in model space.
function S.egg(s,x,y,z,rx,ry,rz,c,glow)
  local cx,cy,cd=project(s,x,y,z)
  if s.lie then rx,rz=rz,rx end
  rx,ry,rz=rx*s.k,ry*s.k,rz*s.k
  s.n=s.n%250+1
  local id=s.n
  local R=max(rx,ry,rz)
  local ca,sa=s.ca,s.sa
  for py=max(0,floor(cy-R+s.oy)),min(s.h-1,floor(cy+R+s.oy)+1) do
    for px=max(0,floor(cx-R+s.ox)),min(s.w-1,floor(cx+R+s.ox)+1) do
      local qx,qy=px+.5-s.ox-cx,py+.5-s.oy-cy
      -- Solve the ray through the ellipsoid. The ray is o+t*v in world axes.
      local oy,oz=qy*SE,-qy*CE
      local vy,vz=CE,SE
      -- Turn the world axes into model axes.
      local mox,moy=-qx*sa+oy*ca,qx*ca+oy*sa
      local mvx,mvy=vy*ca,vy*sa
      local a=(mvx/rx)^2+(mvy/ry)^2+(vz/rz)^2
      local b=mox*mvx/(rx*rx)+moy*mvy/(ry*ry)+oz*vz/(rz*rz)
      local k=(mox/rx)^2+(moy/ry)^2+(oz/rz)^2-1
      local disc=b*b-a*k
      if disc>=0 then
        local t=(-b+sqrt(disc))/a
        local i=py*s.w+px
        if cd+t>s.z[i] then
          s.z[i]=cd+t s.id[i]=id
          local hx,hy,hz=(mox+t*mvx)/(rx*rx),(moy+t*mvy)/(ry*ry),(oz+t*vz)/(rz*rz)
          local l=sqrt(hx*hx+hy*hy+hz*hz)
          hx,hy,hz=hx/l,hy/l,hz/l
          local wx,wy=-hx*sa+hy*ca,hx*ca+hy*sa
          shade(s,i,wx,wy*SE-hz*CE,wy*CE+hz*SE,c,glow)
        end
      end
    end
  end
end
-- A flat triangle. Both sides are visible. Bias moves it toward the camera.
function S.tri(s,a,b,d,c,bias,glow)
  local ax,ay,az=project(s,a[1],a[2],a[3])
  local bx,by,bz=project(s,b[1],b[2],b[3])
  local cx,cy,cz=project(s,d[1],d[2],d[3])
  local ux,uy,uz=bx-ax,by-ay,bz-az
  local vx,vy,vz=cx-ax,cy-ay,cz-az
  local nx,ny,nz=uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx
  local l=sqrt(nx*nx+ny*ny+nz*nz)
  if l<.0001 then return end
  if nz<0 then nx,ny,nz=-nx,-ny,-nz end
  nx,ny,nz=nx/l,ny/l,nz/l
  local det=ux*vy-uy*vx
  if abs(det)<.01 then return end
  s.n=s.n%250+1
  local id=s.n
  for py=max(0,floor(min(ay,by,cy)+s.oy)),min(s.h-1,floor(max(ay,by,cy)+s.oy)+1) do
    for px=max(0,floor(min(ax,bx,cx)+s.ox)),min(s.w-1,floor(max(ax,bx,cx)+s.ox)+1) do
      local qx,qy=px+.5-s.ox-ax,py+.5-s.oy-ay
      local p=(qx*vy-qy*vx)/det
      local q=(ux*qy-uy*qx)/det
      if p>=-.04 and q>=-.04 and p+q<=1.04 then
        local depth=az+p*uz+q*vz+(bias or 0)
        local i=py*s.w+px
        if depth>s.z[i] then
          s.z[i]=depth s.id[i]=id
          shade(s,i,nx,ny,nz,c,glow)
        end
      end
    end
  end
end
function S.quad(s,a,b,c,d,col,bias,glow)
  local n=s.n
  S.tri(s,a,b,c,col,bias,glow) s.n=n S.tri(s,a,c,d,col,bias,glow)
end
-- A box with its centre at x,y,z. Yaw turns the box around the vertical axis.
function S.box(s,x,y,z,lx,ly,lz,c,yaw,glow)
  local k,q=cos(yaw or 0),sin(yaw or 0)
  local function v(i,j,m)
    local a,b=i*lx/2,j*ly/2
    return {x+a*k-b*q,y+a*q+b*k,z+m*lz/2}
  end
  S.quad(s,v(-1,-1,1),v(1,-1,1),v(1,1,1),v(-1,1,1),c,0,glow)
  for _,f in ipairs({{-1,-1,1,-1},{1,-1,1,1},{1,1,-1,1},{-1,1,-1,-1}}) do
    S.quad(s,v(f[1],f[2],-1),v(f[3],f[4],-1),v(f[3],f[4],1),v(f[1],f[2],1),c,0,glow)
  end
end
-- A single pixel that sits just in front of a model point, for eyes and gems.
function S.dot(s,x,y,z,c,bias,w,h)
  local px,py,d=project(s,x,y,z)
  px,py=floor(px+s.ox),floor(py+s.oy)
  local R,G,B=rgb(c)
  for j=0,(h or 1)-1 do for i=0,(w or 1)-1 do
    local a,b=px+i,py+j
    if a>=0 and b>=0 and a<s.w and b<s.h then
      local k=b*s.w+a
      if d+(bias or 1.5)>s.z[k] then
        s.px[k*4],s.px[k*4+1],s.px[k*4+2],s.px[k*4+3]=R,G,B,255
        s.z[k]=max(s.z[k],d)
      end
    end
  end end
end
-- Add an outline around the figure and darker lines where parts overlap.
function S.outline(s,c,inner)
  local w,h=s.w,s.h
  local R,G,B=rgb(c or 0x1a1026)
  local src=ffi.new('uint8_t[?]',w*h)
  for i=0,w*h-1 do src[i]=s.px[i*4+3]>0 and 1 or 0 end
  for y=0,h-1 do for x=0,w-1 do
    local i=y*w+x
    if src[i]==1 then
      if inner~=false then
        -- A large depth step marks an edge between two parts.
        local step=0
        if x+1<w and src[i+1]==1 and s.id[i+1]~=s.id[i] then step=max(step,s.z[i+1]-s.z[i]) end
        if y+1<h and src[i+w]==1 and s.id[i+w]~=s.id[i] then step=max(step,s.z[i+w]-s.z[i]) end
        if x>0 and src[i-1]==1 and s.id[i-1]~=s.id[i] then step=max(step,s.z[i-1]-s.z[i]) end
        if step>2.2 then
          s.px[i*4],s.px[i*4+1],s.px[i*4+2]=s.px[i*4]*.5+R*.2,s.px[i*4+1]*.5+G*.2,s.px[i*4+2]*.5+B*.3
        end
      end
    elseif x>0 and src[i-1]==1 or x+1<w and src[i+1]==1 or y>0 and src[i-w]==1 or y+1<h and src[i+w]==1 then
      s.px[i*4],s.px[i*4+1],s.px[i*4+2],s.px[i*4+3]=R,G,B,255
    end
  end end
end
S.project=project
S.rgb=rgb
S.ramp=ramp
return S
