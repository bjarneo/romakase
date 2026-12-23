-- Brushes for the sprites of the isle Alvey: masses of leaves, bark, and roofs of large leaves.
-- alvey-art.lua uses them. All places are in pixels of the sprite, and most sprites have two pixels for one pixel of the view.
return function(S)
  local ffi=require 'ffi'
  local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
  local B={}
  -- The same light as in sculpt.lua: it comes from the upper left.
  local LX,LY,LZ=-.46,-.62,.64
  local CE,SE=cos(math.rad(30)),sin(math.rad(30))
  local GOLD=2.399963
  local function hash(a,b,c)
    local n=sin(a*127.1+b*311.7+(c or 0)*74.7)*43758.5453
    return n-floor(n)
  end
  B.hash=hash
  -- Soft noise from 0 to 1.
  local function noise(x,y,seed)
    local a,b=floor(x),floor(y)
    local u,v=x-a,y-b
    u,v=u*u*(3-2*u),v*v*(3-2*v)
    local p,q=hash(a,b,seed),hash(a,b+1,seed)
    p,q=p+(hash(a+1,b,seed)-p)*u,q+(hash(a+1,b+1,seed)-q)*u
    return p+(q-p)*v
  end
  B.noise=noise
  -- A ramp of colours from dark to light. It takes a number from 0 to 1 and returns red, green and blue.
  function B.ramp(...)
    local list={...}
    local n=#list-1
    local r,g,b={},{},{}
    for i,c in ipairs(list) do r[i],g[i],b[i]=S.rgb(c) end
    return function(v)
      v=(v<0 and 0 or v>.9999 and .9999 or v)*n
      local i=floor(v)
      local u=v-i
      i=i+1
      return r[i]+(r[i+1]-r[i])*u,g[i]+(g[i+1]-g[i])*u,b[i]+(b[i+1]-b[i])*u
    end
  end
  local function clamp(v) return v<0 and 0 or v>255 and 255 or floor(v+.5) end
  local function dot(s,x,y,r,g,b)
    x,y=floor(x),floor(y)
    if x<0 or y<0 or x>=s.w or y>=s.h then return end
    local i=(y*s.w+x)*4
    s.px[i],s.px[i+1],s.px[i+2],s.px[i+3]=clamp(r),clamp(g),clamp(b),255
  end
  B.dot=dot
  local function filled(s,x,y)
    x,y=floor(x),floor(y)
    return x>=0 and y>=0 and x<s.w and y<s.h and s.px[(y*s.w+x)*4+3]>0
  end
  B.filled=filled

  -- One leaf at x,y. It is 3 to 5 pixels long, bright at its upper left, and it throws a short shadow on the leaves below it.
  local shapes={
    {{0,0,0},{0,1,-.04},{1,1,-.08},{0,-1,.14},{-1,-1,.18},{-1,0,.08},{1,2,-.24},{0,2,-.2},{1,0,-.02}},
    {{0,0,0},{1,0,-.04},{0,-1,.12},{1,-1,.06},{0,1,-.06},{-1,1,-.02},{-1,2,-.18},{0,2,-.26},{1,1,-.2}},
    {{0,0,.02},{1,-1,.16},{2,-1,.12},{1,0,-.02},{-1,1,-.06},{0,1,-.12},{1,1,-.26},{-1,2,-.26},{0,-1,.18}},
    {{0,0,0},{0,-1,.12},{0,-2,.2},{1,-1,.02},{1,0,-.1},{0,1,-.08},{1,1,-.24},{0,2,-.26}},
    {{0,0,0},{-1,0,.06},{-1,-1,.16},{0,-1,.12},{0,1,-.1},{-1,1,-.08},{1,0,-.1},{0,2,-.26},{-1,2,-.2}},
    {{0,0,.03},{1,0,-.02},{-1,0,.1},{0,-1,.2},{1,-1,.16},{0,1,-.06},{1,1,-.12},{2,1,-.28},{1,2,-.28},{0,2,-.24}}}
  local function leaf(s,ramp,x,y,v,k)
    for _,p in ipairs(shapes[k]) do dot(s,x+p[1],y+p[2],ramp(v+p[3])) end
  end
  B.leaf=leaf

  -- Paint a mass of leaves. A clump is a ball of puffs, and a puff is a ball of leaves, so the light shows at three sizes.
  --   clumps   {x,y,rx,ry,tone=,ramp=}   from the back to the front
  --   o.ramp o.puff o.many               the colours, the radius of a puff, and the number of puffs
  --   o.ramps                            a function that returns the colours of one puff
  --   o.whole  {x,y,rx,ry}               the ball of the whole crown, which gives the large light
  function B.leaves(s,clumps,o)
    local seed=o.seed or 1
    local puff=o.puff or 10
    local whole=o.whole
    for n,c in ipairs(clumps) do
      local x0,y0,rx,ry=c[1],c[2],c[3],c[4]
      local ramp=c.ramp or o.ramp
      local count=max(6,floor(rx*ry/(puff*puff)*(o.many or 2.4)))
      local list={}
      for i=1,count do
        local a,u=i*GOLD+n*1.7+seed,sqrt((i-.5)/count)
        list[i]={cos(a)*u,sin(a)*u,i}
      end
      table.sort(list,function(a,b) local p,q=a[2]+hash(a[3],n,seed)*.3,b[2]+hash(b[3],n,seed)*.3 if p==q then return a[3]<b[3] end return p>q end)
      for _,p in ipairs(list) do
        local u,v,i=p[1],p[2],p[3]
        local w=sqrt(max(0,1-u*u-v*v))
        local lam=u*LX+v*LY+w*LZ
        local cx,cy=x0+u*rx,y0+v*ry
        local big=lam
        if whole then
          local a,b=(cx-whole[1])/whole[3],(cy-whole[2])/whole[4]
          big=a*LX+b*LY+sqrt(max(0,1-a*a-b*b))*LZ
        end
        local ramp=o.ramps and o.ramps(i,n+seed) or ramp
        local pr=puff*(.72+.55*hash(i,n,seed+2))*(1-.28*(1-w))
        local base=.06+.33*lam+.2*big+(c.tone or 0)+(hash(i,n,seed+3)-.5)*.2
        -- The dark below the leaves closes the holes.
        local h=pr*.82
        for y=-floor(h),floor(h) do for x=-floor(pr),floor(pr) do
          if (x/pr)^2+(y/h)^2<.62+hash(cx+x,cy+y,3)*.2 then dot(s,cx+x,cy+y,ramp(base-.26+hash(x,y,i)*.08)) end
        end end
        local m=floor(pr*pr*(o.dense or .3))
        local leaves={}
        for j=1,m do
          local a,q=j*GOLD+i,sqrt((j-.5)/m)*1.04
          leaves[j]={cos(a)*q,sin(a)*q,j}
        end
        table.sort(leaves,function(a,b) if a[2]==b[2] then return a[3]<b[3] end return a[2]>b[2] end)
        for _,q in ipairs(leaves) do
          local a,b,j=q[1],q[2],q[3]
          local l=a*LX+b*LY+sqrt(max(0,1-a*a-b*b))*LZ
          leaf(s,ramp,cx+a*pr,cy+b*h,base+.34*l+(hash(j,i,seed+5)-.5)*.24,1+floor(hash(j,i,seed+7)*6))
        end
      end
    end
  end

  -- Move a line of a few points to a smooth line of many. Each point is a list of numbers.
  function B.smooth(points,steps)
    local out={}
    local n=#points
    local function at(i) return points[max(1,min(n,i))] end
    for i=1,n-1 do
      local a,b,c,d=at(i-1),at(i),at(i+1),at(i+2)
      for k=0,steps-1 do
        local t=k/steps
        local q={}
        for j=1,#b do
          q[j]=.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t*t*t)
        end
        out[#out+1]=q
      end
    end
    out[#out+1]=points[n]
    return out
  end

  -- The next parts stand at x,y,z. A house has more than one room, and each one is drawn around its own middle.
  function B.at(s,x,y,z) s.tx,s.ty,s.tz=x or 0,y or 0,z or 0 end
  -- Model axes to the screen, as in sculpt.lua. Return x, y and the depth in pixels of the sprite.
  local function project(s,x,y,z)
    local k=s.k
    x,y,z=(x+(s.tx or 0))*k,(y+(s.ty or 0))*k,(z+(s.tz or 0))*k
    local wx,wy=y*s.ca-x*s.sa,x*s.ca+y*s.sa
    return wx,wy*SE-z*CE,wy*CE+z*SE
  end
  B.project=project
  -- Draw a branch or a root with bark along a line of points {x,y,z,r} in model space.
  --   o.ramp    the colours of the bark        o.rib     the number of ridges around it
  --   o.moss    a ramp for the upper side      o.tone    more or less light
  function B.bark(s,points,o)
    local ramp,seed=o.ramp,o.seed or 1
    local rib,tone=o.rib or 5,o.tone or 0
    local way=0
    s.n=s.n%250+1
    local id=s.n
    for i=1,#points-1 do
      local a,b=points[i],points[i+1]
      local ax,ay,ad=project(s,a[1],a[2],a[3])
      local bx,by,bd=project(s,b[1],b[2],b[3])
      local r1,r2=a[4]*s.k,b[4]*s.k
      local dx,dy=bx-ax,by-ay
      local len=sqrt(dx*dx+dy*dy)
      local R=max(r1,r2)
      for py=max(0,floor(min(ay,by)-R+s.oy)),min(s.h-1,floor(max(ay,by)+R+s.oy)+1) do
        for px=max(0,floor(min(ax,bx)-R+s.ox)),min(s.w-1,floor(max(ax,bx)+R+s.ox)+1) do
          local qx,qy=px+.5-s.ox-ax,py+.5-s.oy-ay
          local t=len>.01 and max(0,min(1,(qx*dx+qy*dy)/(len*len))) or 0
          local r=r1+(r2-r1)*t
          local ex,ey=qx-dx*t,qy-dy*t
          local d2=ex*ex+ey*ey
          if d2<=r*r then
            local nz=sqrt(r*r-d2)
            local depth=ad+(bd-ad)*t+nz
            local k=py*s.w+px
            if depth>s.z[k] then
              s.z[k]=depth s.id[k]=id
              local nx,ny=ex/r,ey/r
              nz=nz/r
              local lam=nx*LX+ny*LY+nz*LZ
              -- side runs around the branch from -1 to 1, and v runs along it.
              local side=len>.01 and (ex*-dy+ey*dx)/len/r or nx
              local v=(way+t*len)
              local turn=math.asin(max(-1,min(1,side)))
              local wave=turn*rib+noise(v*.02,turn*1.3,seed)*3.4+noise(v*.07,turn*2.6,seed+1)*1.1
              local ridge=abs((wave%1)-.5)*2
              local crack=ridge<.2 and -.22 or ridge<.34 and -.09 or ridge>.82 and .08 or 0
              if noise(v*.22,turn*2.2+7,seed+2)>.8 then crack=crack-.1 end
              local level=.3+.43*lam+crack+(noise(px*.5,py*.24,seed+3)-.5)*.14+(hash(px,py,seed)-.5)*.09+tone
              if o.moss and lam>.3 and noise(px*.09,py*.12,seed+9)+lam*.3-(a[3]+(b[3]-a[3])*t)*(o.dry or .012)+(hash(px,py,seed+6)-.5)*.16>.8 then dot(s,px,py,o.moss(.02+.62*lam+(hash(px,py,seed+4)-.5)*.4))
              else dot(s,px,py,ramp(level)) end
            end
          end
        end
      end
      way=way+len
    end
  end

  -- The light on a surface with the normal nx,ny,nz in model space.
  local function lit(s,nx,ny,nz)
    local wx,wy=ny*s.ca-nx*s.sa,nx*s.ca+ny*s.sa
    return wx*LX+(wy*SE-nz*CE)*LY+(wy*CE+nz*SE)*LZ,wy*CE+nz*SE
  end
  B.lit=lit
  -- Write one point of a surface into the picture when it lies in front of the others.
  local function point(s,x,y,z,bias,r,g,b)
    local px,py,d=project(s,x,y,z)
    px,py=floor(px+s.ox),floor(py+s.oy)
    if px<0 or py<0 or px>=s.w or py>=s.h then return end
    local k=py*s.w+px
    d=d+(bias or 0)
    if d>=s.z[k] then
      s.z[k]=d
      s.px[k*4],s.px[k*4+1],s.px[k*4+2],s.px[k*4+3]=clamp(r),clamp(g),clamp(b),255
    end
  end
  B.point=point
  -- A round wall. fn(a,z,l) returns red, green and blue for the angle a, the height z and the light l.
  function B.wall(s,r0,r1,z0,z1,fn)
    local step=.42/s.k
    local n=floor(2*pi*max(r0,r1)/step)
    for i=0,n-1 do
      local a=i/n*2*pi
      local c,q=cos(a),sin(a)
      local l,near=lit(s,c,q,.08)
      if near>-.1 then for z=z0,z1,step do
        local r=r0+(r1-r0)*(z-z0)/(z1-z0)
        point(s,c*r,q*r,z,0,fn(a,z,l))
      end end
    end
  end
  -- A flat picture on a round wall: a door, a window or a sign. a is its angle, r its distance from the middle and z its height.
  -- fn(u,v) returns red, green and blue, or nil outside of its shape. u goes to the right and v up.
  function B.panel(s,a,r,z,w,h,bias,fn)
    local c,q=cos(a),sin(a)
    local step=.4/s.k
    -- u runs to the right on the screen.
    local way=(c*s.ca+q*s.sa)>=0 and 1 or -1
    for v=-h,h,step do for u=-w,w,step do
      local red,green,blue=fn(u,v)
      if red then point(s,c*r-q*u*way,q*r+c*u*way,z+v,bias,red,green,blue) end
    end end
  end
  -- One large leaf with its foot at x,y. It points along the angle turn, and its tip hangs over the leaves below it.
  function B.blade(s,x,y,turn,long,wide,ramp,v,seed)
    local c,q=cos(turn),sin(turn)
    local R=floor(long+2)
    for j=-R,R do for i=-R,R do
      local t,w=(i*c+j*q)/long,(j*c-i*q)
      if t>=0 and t<=1 then
        local half=wide*sin(pi*min(1,t*.86+.14)^.8)*(t>.8 and (1-t)*3.4+.32 or 1)
        local d=w/max(.6,half)
        if d>-1 and d<1 then
          local up=(-q*(d))*.12+(c<0 and d or -d)*.05       -- The two halves of the leaf bend away from its rib.
          local l=v-.2*(1-t)^2+.16*t+up*1.6
          if abs(w)<.55 then l=l+.1 elseif abs(d)>.78 then l=l-.13 end
          if t>.9 then l=l+.08 end
          dot(s,x+i,y+j,ramp(l+(hash(i,j,seed)-.5)*.09))
        end
      end
    end end
  end
  -- A roof of large leaves in the shape of a dome.
  --   o.r o.z o.high      the radius and the height of the eaves, and the height of the dome above them
  --   o.long o.wide       the size of a leaf in pixels of the sprite
  --   o.ramp o.ramps      the colours, or a function(row,n) that returns them
  --   o.shape(f)          the outline: it returns the part of the radius and of the height at f from 0 to 1
  function B.dome(s,o)
    local rows=o.rows or 9
    local long,wide=o.long or 15,o.wide or 5
    local shape=o.shape or function(f) return cos(f*pi/2),sin(f*pi/2) end
    local seed=o.seed or 1
    -- The dark layer below the leaves closes the gaps between them.
    local ground=o.ramp or o.ramps(0,1,0)
    for i=0,floor(2*pi*o.r*s.k/.8) do
      local a=i*.8/(o.r*s.k)
      local c,q=cos(a),sin(a)
      for f=.02,1,.008 do
        local x,y=shape(f)
        point(s,c*(o.r-2)*x,q*(o.r-2)*x,o.z+o.high*y-1.5,0,ground(.12+.1*hash(i,floor(f*90),4)))
      end
    end
    for row=0,rows do
      local f=(row+(row>0 and row<rows and (hash(row,seed,8)-.5)*.3 or 0))/rows
      local a0,b0=shape(f)
      local a1,b1=shape(max(0,f-.04))
      local a2,b2=shape(min(1,f+.04))
      local r=o.r*a0
      local n=max(1,floor(2*pi*r*s.k/(wide*1.5)+.5))
      -- The slope gives the normal of this row.
      local dr,dz=(a2-a1)*o.r,(b2-b1)*o.high
      local ln=sqrt(dr*dr+dz*dz)
      local out,up=dz/ln,-dr/ln
      local list={}
      for j=0,n-1 do
        local a=(j+row%2*.5)/n*2*pi+(hash(j,row,seed)-.5)*.35/max(1,n/6)
        list[#list+1]=a
      end
      -- The far side comes first.
      table.sort(list,function(p,q) return cos(p-(o.view or 0))<cos(q-(o.view or 0)) end)
      for j,a in ipairs(list) do
        local c,q=cos(a),sin(a)
        local l,near=lit(s,c*out,q*out,up)
        if near>-.12 then
          local z=o.z+o.high*b0
          local x0,y0=project(s,c*r,q*r,z)
          local r2=r-dr*.6
          local x1,y1=project(s,c*r2,q*r2,z-dz*.6)
          local turn=math.atan2(y1-y0,x1-x0)
          if row==0 then turn=math.atan2(y1-y0+3,x1-x0) end
          local size=(.82+.36*hash(j,row,seed+2))*(row==rows and .8 or 1)
          local ramp=o.ramps and o.ramps(row,j,a) or o.ramp
          B.blade(s,x0+s.ox,y0+s.oy,turn+(hash(j,row,seed+1)-.5)*.5,long*size,wide*size,ramp,.2+.52*l+(hash(j,row,seed+3)-.5)*.2+(o.tone or 0),seed+j)
        end
      end
    end
  end

  -- A dark line around the picture. inner marks the borders between its parts. Only a dark tone of the own colour.
  function B.rim(s,k)
    local add={}
    for y=0,s.h-1 do for x=0,s.w-1 do
      if s.px[(y*s.w+x)*4+3]>0 then
        local low=not filled(s,x,y+1) or not filled(s,x+1,y)
        if low then add[#add+1]=(y*s.w+x)*4 end
      end
    end end
    for _,i in ipairs(add) do for b=0,2 do s.px[i+b]=floor(s.px[i+b]*(k or .55)) end end
  end
  return B
end
