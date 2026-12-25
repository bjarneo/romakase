-- Sculpt small 3D shapes into pixel sprites with the CPU. The art script draws the world with this module.
-- The game uses it for figures only when stage.lua cannot use the GPU. Keep the shading of both in step.
-- Model axes: x points forward, y points to the left hand, z points up. One unit is one pixel.
local ffi=require 'ffi'
local S={}
local sin,cos,floor,ceil,max,min,abs,sqrt,atan2=math.sin,math.cos,math.floor,math.ceil,math.max,math.min,math.abs,math.sqrt,math.atan2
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
  r={mix(.19,22,16,32,.44),mix(.42,44,35,54,.26),mix(.69,62,53,74,.12),
     mix(.93,166,131,79,.04),mix(1.13,255,231,169,.09),mix(1.28,255,244,201,.31)}
  r[7]={(r[3][1]+r[4][1])/2,(r[3][2]+r[4][2])/2,(r[3][3]+r[4][3])/2}
  ramps[c]=r
  return r
end

function S.new(w,h,ox,oy)
  return {w=w,h=h,ox=ox,oy=oy,z=ffi.new('float[?]',w*h),px=ffi.new('uint8_t[?]',w*h*4),id=ffi.new('uint16_t[?]',w*h),n=0,k=1}
end
function S.clear(s)
  s.k=1
  ffi.fill(s.px,s.w*s.h*4) ffi.fill(s.id,s.w*s.h*2)
  for i=0,s.w*s.h-1 do s.z[i]=-1e9 end
  s.n=0
end
-- Set the facing. Angle 0 faces the bottom of the screen and angles turn clockwise.
function S.face(s,a)
  s.ca,s.sa=cos(a),sin(a)
end
local function project(s,x,y,z)
  local k=s.k
  x,y,z=x*k,y*k,z*k
  -- Forward maps to the screen bottom when the angle is 0.
  local wx=y*s.ca-x*s.sa
  local wy=x*s.ca+y*s.sa
  return wx,wy*SE-z*CE,wy*CE+z*SE
end
-- A number by chance for a place. A sine gives other places on each graphics chip, so this function has none.
local function rnd(x) x=x*.1031%1 x=x*(x+33.33) return x*(x+x)%1 end
local function blend(t,r,g,b,u) return {t[1]+(r-t[1])*u,t[2]+(g-t[2])*u,t[3]+(b-t[3])*u} end
-- The rare dyes, and the strands of hair and fur. stage.lua has the same rules. low is how far the hem of a cloth is away,
-- fold is the place in its folds, from -1 to 1, and warm tells gold from silver. Return the colour, a factor for it, and whether it glows.
local function finish(s,i,fin,t,shades,level,ny,nz,glow,low,fold,warm)
  local x,y=i%s.w-s.ox-(s.gx or 0),floor(i/s.w)-s.oy-(s.gy or 0)
  local id=s.part or 0
  local r=rnd(x*1.13+y*7.31+id)
  -- The numbers are the ones of R.finish in rig.lua.
  if fin==1 then
    local h=low and 1-low/13 or (ny-.4)*1.3
    if h>0 then t=blend(t,255,96+130*h,24+70*h*h,min(1,h*1.5)) glow=glow or h>.4 end
  elseif fin==3 then
    if r>.984 then t={168,176,240} else t=shades[min(level,3)] return t,.86,glow end
  elseif fin==8 and warm then
    if level<4 then t=blend(t,208,138,34,.34) end
    if fold and fold>0 then t=blend(t,255,224,120,.62*fold*fold) end
    if r>.985 then t={255,246,196} end
  elseif fin==8 then
    t=blend(t,206,216,255,level<4 and .22 or .05)
    if fold and fold>0 then t=blend(t,246,250,255,.5*fold*fold) end
  elseif fin==9 then
    t=blend(t,150,206,255,nz<.5 and .55 or level<4 and .34 or .08)
    if r>.98 then t={255,255,255} end
  elseif fin==10 then
    r=rnd(floor(x/2)*1.13+floor(y/2)*7.31+id)
    if r>.945 then t={255,226,190} else return t,.88+.24*r,glow end
  else return t,.8+.36*rnd(x*2.17+floor(y/4)*5.3+id),glow end
  return t,1,glow
end
-- dim makes a pixel of a cloth darker, fold turns its light, and low is how far its hem is away.
local function shade(s,i,nx,ny,nz,c,glow,dim,fold,low)
  local d=nx*LX+ny*-LY+nz*LZ
  if s.shut then d=d-s.shut end
  -- Cloth spreads the light, so its dark side is not as dark as the one of a solid part.
  if fold then d=d*.84+.2+.42*s.turn*fold end
  local fin=s.fin or 0
  local level
  if glow then level=d>.55 and 6 or 5
  else level=d<-.32 and 1 or d<.06 and 2 or d<.36 and 3 or d<.73 and 4 or d<.92 and 5 or 6 end
  -- Polished metal and thin cloth keep their colour in the shadow.
  if level<4 and s.part and s.sheen then level=7 end
  local shades=ramp(c)
  local t=shades[level]
  -- A narrow reflection breaks up the broad bands on steel and silver.
  if not glow and (fin==8 or not fold and t[3]>t[1] and shades[4][2]>113) then
    local h=nz*.92-nx*.29-ny*.31+(fold and .1*fold or 0)
    if h>.967 then t=shades[6] elseif h>.89 then t=shades[5]
    elseif level==4 and ny>-.2 then t=shades[3] end
  end
  local f=1
  if fin>0 then t,f,glow=finish(s,i,fin,t,shades,level,ny,nz,glow,low,fold,c/65536%256>c%256) end
  f=f*(dim or 1)
  if s.density and not glow then
    if s.part then
      -- A fine grain sits on the part of a figure and moves with it.
      local x,y=i%s.w-s.ox-s.gx,floor(i/s.w)-s.oy-s.gy
      local h=sin(x*12.9898+y*78.233+s.part)*43758.5453
      f=f*(.9+.16*(h-floor(h)))
    else f=f*(.84+(i*71+i%13*37)%97*.003) end
  end
  s.px[i*4],s.px[i*4+1],s.px[i*4+2],s.px[i*4+3]=min(255,t[1]*f),min(255,t[2]*f),min(255,t[3]*f),255
end
-- Test if the side of a ship hides a place of the figure. x and y are its place on the screen and z is its depth. rig.lua gives the side with R.wall.
local function behind(s,x,y,z)
  local c=cos(s.angle)
  local d,h=s.side-c*(z*CE+y*SE)+sin(s.angle)*x,z*SE-y*CE
  -- The deck is lower than the rail.
  if d>0 then return h+d*SE/CE/c<s.top end
  return h<s.top*.62
end
-- A figure in the water shows only what is above the ground of its root. The height of a pixel follows from its row and its depth.
local function dry(s,px,py,depth)
  if not s.wet then return true end
  local y=py+.5-s.oy
  return depth*SE>y*CE and not ((s.top or 0)>3 and behind(s,px+.5-s.ox,y,depth))
end
local function capsule(s,id,ax,ay,ad,bx,by,bd,r1,r2,c,glow)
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
        if depth>s.z[i] and dry(s,px,py,depth) then
          s.z[i]=depth s.id[i]=id
          shade(s,i,ex/r,ey/r,nz/r,c,glow)
        end
      end
    end
  end
end
-- A tapered capsule from a to b. Equal points give a sphere.
function S.limb(s,x1,y1,z1,x2,y2,z2,r1,r2,c,glow)
  r2=r2 or r1
  local ax,ay,ad=project(s,x1,y1,z1)
  local bx,by,bd=project(s,x2,y2,z2)
  s.n=s.n%250+1
  capsule(s,s.n,ax,ay,ad,bx,by,bd,r1*s.k,r2*s.k,c,glow)
end
function S.ball(s,x,y,z,r,c,glow) S.limb(s,x,y,z,x,y,z,r,r,c,glow) end
-- An axis-aligned ellipsoid in model space.
function S.egg(s,x,y,z,rx,ry,rz,c,glow)
  local cx,cy,cd=project(s,x,y,z)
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
local function nextId(s) s.n=s.n%250+1 return s.n end
local function facet(s,id,ax,ay,az,bx,by,bz,cx,cy,cz,c,bias,glow)
  local ux,uy,uz=bx-ax,by-ay,bz-az
  local vx,vy,vz=cx-ax,cy-ay,cz-az
  local nx,ny,nz=uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx
  local l=sqrt(nx*nx+ny*ny+nz*nz)
  if l<.0001 then return end
  if nz<0 then nx,ny,nz=-nx,-ny,-nz end
  nx,ny,nz=nx/l,ny/l,nz/l
  local det=ux*vy-uy*vx
  if abs(det)<.01 then return end
  id=id or nextId(s)
  for py=max(0,floor(min(ay,by,cy)+s.oy)),min(s.h-1,floor(max(ay,by,cy)+s.oy)+1) do
    for px=max(0,floor(min(ax,bx,cx)+s.ox)),min(s.w-1,floor(max(ax,bx,cx)+s.ox)+1) do
      local qx,qy=px+.5-s.ox-ax,py+.5-s.oy-ay
      local p=(qx*vy-qy*vx)/det
      local q=(ux*qy-uy*qx)/det
      if p>=-.04 and q>=-.04 and p+q<=1.04 then
        local depth=az+p*uz+q*vz+bias
        local i=py*s.w+px
        if depth>s.z[i] and dry(s,px,py,depth) then
          s.z[i]=depth s.id[i]=id
          shade(s,i,nx,ny,nz,c,glow)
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
  facet(s,nil,ax,ay,az,bx,by,bz,cx,cy,cz,c,(bias or 0)*(s.density or 1),glow)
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
local function speck(s,px,py,d,near,c,w,h)
  local R,G,B=rgb(c)
  for j=0,h-1 do for i=0,w-1 do
    local a,b=px+i,py+j
    if a>=0 and b>=0 and a<s.w and b<s.h then
      local k=b*s.w+a
      if near>s.z[k] then
        s.px[k*4],s.px[k*4+1],s.px[k*4+2],s.px[k*4+3]=R,G,B,255
        s.z[k]=max(s.z[k],d)
      end
    end
  end end
end
-- A single pixel that sits just in front of a model point, for eyes and gems.
function S.dot(s,x,y,z,c,bias,w,h)
  local px,py,d=project(s,x,y,z)
  speck(s,floor(px+s.ox),floor(py+s.oy),d,d+(bias or 1.5)*(s.density or 1),c,w or 1,h or 1)
end
-- An egg in view space. The six numbers describe its turned axes, as in rig.lua.
local function oval(s,id,cx,cy,cd,xx,xy,xz,yy,yz,zz,hx,hy,c,glow)
  local d=1/(xx*(yy*zz-yz*yz)-xy*(xy*zz-yz*xz)+xz*(xy*yz-yy*xz))
  local A,B,C,D,E,F=(yy*zz-yz*yz)*d,(xz*yz-xy*zz)*d,(xy*yz-xz*yy)*d,(xx*zz-xz*xz)*d,(xy*xz-xx*yz)*d,(xx*yy-xy*xy)*d
  for py=max(0,floor(cy-hy+s.oy)),min(s.h-1,floor(cy+hy+s.oy)+1) do
    for px=max(0,floor(cx-hx+s.ox)),min(s.w-1,floor(cx+hx+s.ox)+1) do
      local x,y=px+.5-s.ox-cx,py+.5-s.oy-cy
      local b,k=C*x+E*y,A*x*x+2*B*x*y+D*y*y-1
      local q=b*b-F*k
      if q>=0 then
        local z=(sqrt(q)-b)/F
        local i=py*s.w+px
        if cd+z>s.z[i] and dry(s,px,py,cd+z) then
          s.z[i]=cd+z s.id[i]=id
          local nx,ny,nz=A*x+B*y+C*z,B*x+D*y+E*z,C*x+E*y+F*z
          local l=1/sqrt(nx*nx+ny*ny+nz*nz)
          shade(s,i,nx*l,ny*l,nz*l,c,glow)
        end
      end
    end
  end
end
-- The faint streak behind a blade. Its alpha stays below 13, and every solid shape covers it.
local function streak(s,p,c)
  local ux,uy,vx,vy=p.az-p.ax,p.aw-p.ay,p.bx-p.ax,p.by-p.ay
  local det=ux*vy-uy*vx
  local r,g,b=rgb(c)
  for py=max(0,floor(min(p.ay,p.aw,p.by)+s.oy)),min(s.h-1,floor(max(p.ay,p.aw,p.by)+s.oy)+1) do
    for px=max(0,floor(min(p.ax,p.az,p.bx)+s.ox)),min(s.w-1,floor(max(p.ax,p.az,p.bx)+s.ox)+1) do
      local x,y=px+.5-s.ox-p.ax,py+.5-s.oy-p.ay
      local m,n=(x*vy-y*vx)/det,(ux*y-uy*x)/det
      local i=(py*s.w+px)*4
      if m>=0 and n>=0 and m+n<=1 and s.px[i+3]==0 then
        s.px[i],s.px[i+1],s.px[i+2],s.px[i+3]=r,g,b,min(12,p.bz+m*(p.bw-p.bz)+n*(p.cy-p.bz)+.5)
      end
    end
  end
end
-- Foam and waves around a body in the water, or a soft spot. Each pixel gets a level from 0 to 12, and every solid shape covers it.
-- u and v are the place in units of the body. The foam sits on the edge of the body, and two broken rings run away from it.
-- The foam is thin inside the edge, so the wave of a blow is hollow.
local function wave(s,p,c,soft)
  local r,g,b=rgb(c)
  local tide,size,wide,power=p.cx*1.5707963,p.cy,p.cz,p.cw
  local n=floor(size*.14+5.5)
  for py=max(0,floor(p.ay-p.aw+s.oy)),min(s.h-1,floor(p.ay+p.aw+s.oy)+1) do
    for px=max(0,floor(p.ax-p.az+s.ox)),min(s.w-1,floor(p.ax+p.az+s.ox)+1) do
      local i=(py*s.w+px)*4
      local x,y=px+.5-s.ox-p.ax,py+.5-s.oy-p.ay
      local u,v=p.bx*x+p.by*y,p.bz*x+p.bw*y
      local l=sqrt(u*u+v*v)
      local level,old=0,s.px[i+3]
      -- Spots of mist join: the denser one shows.
      if old>(soft and wide>0 and 12 or 0) then level=0
      elseif soft then level=power*12*(1-l*l)+((px+py)%2)*.5
      else
        local a,d=atan2(v,u),(l-1)*size
        -- One pixel on the screen is up to two pixels on the ground.
        local flat=l*size/sqrt(x*x+y*y+.01)
        local e=sin(a*n+tide)*.5+sin(a*(2*n+1)-tide*2)*.4+sin(a*2-tide)*.3
        local w=(power*(3.6+2.8*e)-max(0,1-power)*2.4)*(.5+.5*flat)
        if w<0 or d<-w-4 then level=0
        elseif d<w then level=d<w-1.6*flat and 12 or 8
        elseif d<w+3*flat*power then level=4 end
        for j=0,1 do
          local f=(p.cx*.5+j*.5)%1
          local q=d-4-(wide-6)*f-1.6*sin(a*4+j*2)
          if abs(q)<(.5+.5*(1-f))*flat and sin(a*3+j*2.6+1)+.7*sin(a*(n-1)-j*1.7+tide)>1.5*f-.7 then level=max(level,(1-f)*10*min(1,power)) end
        end
      end
      level=min(12,level)
      -- The foam fades out at the side of a ship. A rail in front of the body hides the water behind it too.
      if (s.top or 0)>0 then
        local k,d=cos(s.angle),s.side+sin(s.angle)*(x+p.ax)
        level=level*max(0,min(1,s.top>3 and ((d/k-2*(y+p.ay))*SE/CE-s.top)*.16 or (d-2*k*(y+p.ay))*.3))
      end
      if level>=1 and level>old then s.px[i],s.px[i+1],s.px[i+2],s.px[i+3]=r,g,b,level end
    end
  end
end
-- A panel of cloth with its folds, its pattern and its hem. stage.lua has the same rules, and rig.lua names the numbers of a weave.
local function drape(s,p,c,glow)
  local z,w=floor(p.bz*32),floor(p.bw*32)
  local x1,y1,z1,x2,y2,z2=p.ax,p.ay,z/8-256,p.az,p.aw,(p.bz*32-z)*512-256
  local x3,y3,z3,x4,y4,z4=p.bx,p.by,w/8-256,p.cz,p.cw,(p.bw*32-w)*512-256
  local ux,uy,uz,vx,vy,vz=x3-x1,y3-y1,z3-z1,x4-x2,y4-y2,z4-z2
  local nx,ny,nz=uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx
  local l=1/max(.001,sqrt(nx*nx+ny*ny+nz*nz))
  local side=nz<0 and -1 or 1
  nx,ny,nz=nx*l*side,ny*l*side,nz*l*side
  local sx,sy,sz=x2-x1+x3-x4,y2-y1+y3-y4,z2-z1+z3-z4
  local wide=sqrt(sx*sx+sy*sy+sz*sz)
  l=side/max(.001,wide)
  sx,sy,sz=sx*l,sy*l,sz*l
  s.turn=sx*LX-sy*LY+sz*LZ
  local id=floor(p.cx)
  local q=(p.cx-id)*131072
  -- The width and the length are in pixels of a figure with the normal size.
  local size=.5/(1+floor(q/16384))
  q=q%16384
  wide=wide*size
  local dx,dy,dz=x4-x1+x3-x2,y4-y1+y3-y2,z4-z1+z3-z2
  local long=size*sqrt(dx*dx+dy*dy+dz*dz)
  s.part=id
  local round=q%2048<512 and .2 or .38
  local bright=q>=8192 if bright then q=q-8192 end
  local top=q>=4096 if top then q=q-4096 end
  local lined=q>=2048 if lined then q=q-2048 end
  local f=floor(q/512) q=q-f*512
  local right=q>=256 if right then q=q-256 end
  local left=q>=128 if left then q=q-128 end
  local edge=floor(q/16)
  local kind=q-edge*16
  local seam=min(2.4,wide*.17)
  local r1,g1,b1=rgb(c)
  local r2,g2,b2=rgb(p.cy*131072)
  local function draw(ax,ay,az,bx,by,bz,ex,ey,ez,lower)
    local ux,uy,vx,vy=bx-ax,by-ay,ex-ax,ey-ay
    local det=ux*vy-uy*vx
    if abs(det)<.01 then return end
    for py=max(0,floor(min(ay,by,ey)+s.oy)),min(s.h-1,floor(max(ay,by,ey)+s.oy)+1) do
      for px=max(0,floor(min(ax,bx,ex)+s.ox)),min(s.w-1,floor(max(ax,bx,ex)+s.ox)+1) do
        local qx,qy=px+.5-s.ox-ax,py+.5-s.oy-ay
        local a,b=(qx*vy-qy*vx)/det,(ux*qy-uy*qx)/det
        if a>=-.03 and b>=-.03 and a+b<=1.03 then
          local depth=az+a*(bz-az)+b*(ez-az)
          local i=py*s.w+px
          if depth>s.z[i] and dry(s,px,py,depth) then
            -- The place across and down the panel.
            local u,v=lower and a or a+b,lower and a+b or b
            u,v=max(0,min(1,u)),max(0,min(1,v))
            local low,y=(1-v)*long,v*long
            local fold,cut,m,dim,lit=sin(6.2831853*u*f)*(top and .3+.7*v or 1),0,0,1,false
            if edge>0 then
              if edge<3 or edge==7 then cut=f>0 and .7-.7*cos(6.2831853*u*f) or 0
              elseif edge==3 then local x=u*5+id*.37 cut=(1+7*rnd(floor(x)+id))*abs(x%1-.5)*2
              elseif edge==4 then cut=low<5 and u*4%1>.55 and 9 or 0
              elseif edge==5 then cut=28*(u-.5)*(u-.5)
              else cut=2.4*rnd(floor(u*8)+id) end
              -- A panel that shows its edge keeps its whole hem, because single points would remain.
              cut=cut*min(1,nz*2.6)
            end
            if low>=cut then
              if kind>0 then
                if kind==1 then m=(u*2+.25)%1<.5 and 1 or 0
                elseif kind==2 then m=y/8%1<.5 and 1 or 0
                elseif kind==3 then
                  m=(u*2%1<.5 and .5 or 0)+(y/8%1<.5 and .5 or 0)
                  if (u*2+.75)%1<.14 or (y/8+.75)%1<.14 then dim=1.3 end
                elseif kind==4 then dim=.76+.44*rnd(floor(u*8)*3.1+floor(y/3)*7.7+id)
                elseif kind==5 then
                  y=y/7
                  local x=u*max(1,floor(wide/6+.5))+.5*(floor(y)%2)
                  local r=y%1+abs(x%1-.5)*1.1
                  dim=r>1 and .55 or (r>.8 and 1.12 or .92)+.2*rnd(floor(x)+floor(y)*5.7+id)
                  m=r<=1 and r>.8 and .3 or 0
                elseif kind==6 then dim=((u*2+y/11)%1<.17 or (u*2-y/11)%1<.17) and .7 or 1
                elseif kind==7 then dim=(floor(u*wide/2)+floor(y/2))%2<.5 and .84 or 1.05
                elseif kind==8 then m=abs(u*2%1-.5)*wide*.5+abs(y/9%1-.5)*9<1.9 and 1 or 0
                elseif kind==9 then
                  -- One sign in the middle of each panel, three points wide and four high.
                  local x,q=floor((u-.5)*wide/1.6+1.5),floor((low-5)/1.6)
                  m=q>=0 and q<4 and x>=0 and x<3 and rnd(x*1.7+q*3.3+id)>(x==1 and .2 or .55) and 1 or 0
                else m=u<.5 and 1 or 0 end
                lit=bright and m>.9 and side>0
              end
              if edge==1 then if low<cut+2.4 then m=1 end
              elseif edge==2 then if low<cut+3.2 or low>cut+4.4 and low<cut+5.6 then m=1 end
              elseif edge==4 then if low<6 then m=1 end
              elseif edge==6 then if low<6.5 then m,dim=1,.8+.4*rnd(floor(u*8)*3.1+floor(low/3)*7.7+id) end end
              if left and u*wide<seam or right and (1-u)*wide<seam then m=1 end
              if side<0 then dim=dim*.72 if lined then m=1 end end
              local k=(u*2-1)*round
              local x,y,z=nx+sx*k,ny+sy*k,nz+sz*k
              local l=1/sqrt(x*x+y*y+z*z)
              s.z[i],s.id[i]=depth,id+256
              shade(s,i,x*l,y*l,z*l,floor(r1+(r2-r1)*m)*65536+floor(g1+(g2-g1)*m)*256+floor(b1+(b2-b1)*m),glow or lit,dim,fold,edge>0 and low or 99)
            end
          end
        end
      end
    end
  end
  draw(x1,y1,z1,x2,y2,z2,x3,y3,z3,false)
  draw(x1,y1,z1,x3,y3,z3,x4,y4,z4,true)
end
-- A mesh that bends with its bones. The bones are the shapes from the place i on. The shader in shapes.lua has the same rules.
local function skin(s,list,i)
  local q,spots=require 'skins'.bend(list,i)
  local id=list[i].b
  s.sheen,s.fin,s.gx,s.gy=false,0,0,0
  for f=0,q.faces-1 do
    local i1,i2,i3=q.index[f*3],q.index[f*3+1],q.index[f*3+2]
    local a,b,c=spots+i1*6,spots+i2*6,spots+i3*6
    local ux,uy,vx,vy=b[0]-a[0],b[1]-a[1],c[0]-a[0],c[1]-a[1]
    local det=ux*vy-uy*vx
    if abs(det)>1e-6 then
      local A,B,C=q.corner[i1],q.corner[i2],q.corner[i3]
      for py=max(0,ceil(min(a[1],b[1],c[1])+s.oy-.5)),min(s.h-1,floor(max(a[1],b[1],c[1])+s.oy-.5)) do
        for px=max(0,ceil(min(a[0],b[0],c[0])+s.ox-.5)),min(s.w-1,floor(max(a[0],b[0],c[0])+s.ox-.5)) do
          local x,y=px+.5-s.ox-a[0],py+.5-s.oy-a[1]
          local u,v=(x*vy-y*vx)/det,(ux*y-uy*x)/det
          if u>=0 and v>=0 and u+v<=1 then
            local t=1-u-v
            local depth=a[2]*t+b[2]*u+c[2]*v
            local i=py*s.w+px
            if depth>s.z[i] and dry(s,px,py,depth) then
              local nx,ny,nz=a[3]*t+b[3]*u+c[3]*v,a[4]*t+b[4]*u+c[4]*v,a[5]*t+b[5]*u+c[5]*v
              local l=1/max(1e-6,sqrt(nx*nx+ny*ny+nz*nz))
              s.z[i],s.id[i]=depth,id+A.part
              s.part,s.shut=id+A.part,(1-(A.open*t+B.open*u+C.open*v)/255)*.9
              shade(s,i,nx*l,ny*l,nz*l,floor(A.r*t+B.r*u+C.r*v+.5)*65536+floor(A.g*t+B.g*u+C.g*v+.5)*256+floor(A.b*t+B.b*u+C.b*v+.5))
            end
          end
        end
      end
    end
  end
  s.shut=nil
end
-- Draw the shapes that rig.lua traced.
function S.paint(s,list,from,to)
  for i=from,to-1 do
    local p=list[i]
    local kind,glow,c=floor(p.a/32),p.a%32>=16,p.r*65536+p.g*256+p.b
    -- The numbers of the alpha byte: 4 is for a figure in the water, 2 alone is for polished metal, and the rest is a finish.
    local fin=p.a%4+(p.a%16>=8 and 8 or 0)
    s.wet=p.a%8>=4
    s.part,s.gx,s.gy=p.cx,kind<2 and floor(p.ax) or 0,kind<2 and floor(p.ay) or 0
    s.sheen,s.fin=fin==2,fin~=2 and fin or 0
    if kind==0 then capsule(s,p.cx,p.ax,p.ay,p.az,p.bx,p.by,p.bz,p.aw,p.bw,c,glow)
    elseif kind==1 then oval(s,p.cx,p.ax,p.ay,p.az,p.aw,p.bx,p.by,p.bz,p.bw,p.cy,p.cz,p.cw,c,glow)
    elseif kind==2 then facet(s,p.cx,p.ax,p.ay,p.bz,p.az,p.aw,p.bw,p.bx,p.by,p.cy,c,0,glow)
    elseif kind==3 then
      if not s.wet or (s.top or 0)<3 or not behind(s,p.ax+p.az/2,p.ay+p.aw/2,p.bx) then speck(s,p.ax+s.ox,p.ay+s.oy,p.bx-3,p.bx,c,p.az,p.aw) end
    elseif kind==4 then streak(s,p,c)
    elseif kind==5 then wave(s,p,c,glow)
    elseif kind==7 then if p.g==0 then skin(s,list,i) end
    else drape(s,p,c,glow) end
  end
  s.part,s.wet,s.fin=nil,nil,nil
end
-- How far the pixel j lies behind the pixel i of another part. A panel of cloth has a number above 255, and the way between two
-- panels counts less, because they meet at a steep edge without a line.
local function drop(s,i,j)
  local a,b=s.id[i],s.id[j]
  if a==b then return 0 end
  return s.z[j]-s.z[i]-(a>255 and b>255 and 2 or 0)
end
-- Add an outline around the figure and darker lines where parts overlap.
function S.outline(s,c,inner)
  local w,h=s.w,s.h
  local R,G,B=rgb(c or 0x1a1026)
  local src=s.mask or ffi.new('uint8_t[?]',w*h)
  s.mask=src
  for i=0,w*h-1 do src[i]=s.px[i*4+3]>12 and 1 or 0 end
  for y=0,h-1 do for x=0,w-1 do
    local i=y*w+x
    if src[i]==1 then
      if inner~=false then
        -- A large depth step marks an edge between two parts.
        local step=0
        if x+1<w and src[i+1]==1 then step=max(step,drop(s,i,i+1)) end
        if y+1<h and src[i+w]==1 then step=max(step,drop(s,i,i+w)) end
        if x>0 and src[i-1]==1 then step=max(step,drop(s,i,i-1)) end
        if step>2.2 then
          s.px[i*4],s.px[i*4+1],s.px[i*4+2]=s.px[i*4]*.5+R*.2,s.px[i*4+1]*.5+G*.2,s.px[i*4+2]*.5+B*.3
        end
      end
    else
      -- Pick up the material colour along the lit edge of the silhouette.
      local lit=x+1<w and src[i+1]==1 and i+1 or y+1<h and src[i+w]==1 and i+w
      local j=lit or x>0 and src[i-1]==1 and i-1 or y>0 and src[i-w]==1 and i-w
      if j then
        local k=lit and .43 or .12
        s.px[i*4],s.px[i*4+1],s.px[i*4+2],s.px[i*4+3]=R*.55+s.px[j*4]*k,G*.55+s.px[j*4+1]*k,B*.6+s.px[j*4+2]*k,255
      end
    end
  end end
end
S.project=project
S.rgb=rgb
S.ramp=ramp
return S
