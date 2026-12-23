-- Draw the sheet for the marks on the ground: one pattern for each kind, and the shapes that rise at the blow.
-- Run from the repository root: luajit scripts/make-thornkeep-marks.lua
-- ImageMagick writes the picture. markart.lua lists the places on the sheet.
local ffi=require 'ffi'
local dir='games/thornkeep/'
package.path=dir..'?.lua;'..package.path
local S,Sheet=require 'sculpt',require 'markart'
local floor,ceil,sin,cos,pi,min,max,abs,sqrt,atan2=math.floor,math.ceil,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt,math.atan2
local W,H,CELL=Sheet.W,Sheet.H,Sheet.CELL
local out=ffi.new('uint8_t[?]',W*H*4)
local function byte(v) return v<0 and 0 or v>1 and 255 or floor(v*255+.5) end

-- Noise. Each pattern repeats without a seam after one cell, which covers 4 by 4 tiles.
local function fract(v) return v-floor(v) end
local function one(x,y) return fract(sin(x*127.1+y*311.7)*43758.5453) end
local function smooth(a,b,v) v=(v-a)/(b-a) v=v<0 and 0 or v>1 and 1 or v return v*v*(3-2*v) end
local function noise(x,y,n)
  local i,j=floor(x),floor(y)
  local u,v=x-i,y-j
  u,v=u*u*(3-2*u),v*v*(3-2*v)
  local a,b,c,d=one(i%n,j%n),one((i+1)%n,j%n),one(i%n,(j+1)%n),one((i+1)%n,(j+1)%n)
  a,c=a+(b-a)*u,c+(d-c)*u
  return a+(c-a)*v
end
local function cloud(x,y,n) return noise(x*n,y*n,n)*.5+noise(x*n*2+3.7,y*n*2+3.7,n*2)*.28+noise(x*n*4+9.1,y*n*4+9.1,n*4)*.15+noise(x*n*8+5.3,y*n*8+5.3,n*8)*.07 end
-- Cells around random points: the way to the nearest border, the way to the point, a number for the cell, and the point.
local function cells(x,y,n,loose)
  local i,j=floor(x),floor(y)
  local u,v=x-i,y-j
  local best,nx,ny,ax,ay=9,0,0,0,0
  local function at(a,b) local p,q=(i+a)%n,(j+b)%n return a+.5+(one(p,q)-.5)*loose-u,b+.5+(one(p+41,q+19)-.5)*loose-v end
  for b=-1,1 do for a=-1,1 do
    local p,q=at(a,b)
    local d=p*p+q*q
    if d<best then best,nx,ny,ax,ay=d,p,q,a,b end
  end end
  local edge=9
  for b=ay-2,ay+2 do for a=ax-2,ax+2 do
    local p,q=at(a,b)
    local dx,dy=p-nx,q-ny
    local l=sqrt(dx*dx+dy*dy)
    if l>.01 then edge=min(edge,((nx+p)*dx+(ny+q)*dy)*.5/l) end
  end end
  return edge,sqrt(best),one((i+ax)%n+7,(j+ay)%n+7),-nx,-ny
end
local function line(d,w) return 1-smooth(w*.45,w,d) end
-- A briar goes along x and swings along y. Its thorns point to both sides in turn.
local function briar(x,y,at,swing,turns,shift)
  local a=2*pi*(x*turns+shift)
  local d=y-at-swing*sin(a)-swing*.35*sin(a*2+1.3)
  d=d-floor(d+.5)
  local slope=2*pi*turns*(swing*cos(a)+swing*.7*cos(a*2+1.3))
  d=d/sqrt(1+slope*slope)
  local k=x*16
  local side=floor(k)%2*2-1
  local tooth=max(0,1-abs(fract(k)-.4)*2.6)
  local reach=.0125+.055*tooth*tooth
  local s=side*d>0 and reach or .0125
  return 1-smooth(s-.005,s+.003,abs(d)),side*d>.03 and side*d<reach and 1 or 0
end

-- Patterns. Each function returns the lines, the soft body and the bright points at x,y from 0 to 1.
local patterns={}
-- Broken ground: wide cracks, fine cracks and small stones.
function patterns.slam(x,y)
  local a,b=x+(cloud(x,y,8)-.5)*.055,y+(cloud(x+.37,y+.37,8)-.5)*.055
  local e,_,n=cells(a*4,b*4,4,.95)
  local f,d,m=cells(a*11,b*11,11,.9)
  local l=max(line(e,.085*(.45+cloud(x,y,6))),noise(x*7,y*7,7)>.5 and line(f,.075)*.55 or 0)
  return l,.35+.35*n+.3*cloud(x,y,8),m>.93 and d<.24 and 1 or 0
end
-- Fire: bright veins between tongues of flame.
function patterns.fire(x,y)
  local a,b=x+(cloud(x,y,4)-.5)*.22,y+(cloud(x+.5,y+.5,4)-.5)*.22
  local v=cloud(a,b,5)
  return smooth(.8,.97,1-abs(v*2-1)),smooth(.25,.75,cloud(a+.13,b+.13,6)),one(floor(x*48),floor(y*48))>.985 and 1 or 0
end
-- Ice: flat faces with sharp edges and fine needles that grow from the edges.
function patterns.frost(x,y)
  local e,_,n,u,v=cells(x*5,y*5,5,1)
  local a=n*2*pi
  local needle=abs(fract((u*cos(a)+v*sin(a))*7)-.5)
  return max(line(e,.055),line(needle,.16)*.6*smooth(.34,.02,e)),.15+.8*fract(n*7.3),one(floor(x*40)+3,floor(y*40)+3)>.988 and 1 or 0
end
function patterns.thorns(x,y)
  local a,u=briar(x,y,.12,.07,1,0)
  local b,v=briar(x,y,.62,.09,1,.4)
  local c,w=briar(y,x,.3,.08,1,.2)
  local d,k=briar(y,x,.8,.06,2,.7)
  return max(a,b,c,d),smooth(.35,.7,cloud(x,y,9)),max(u,v,w,k)
end
-- Poison: bubbles of different size.
function patterns.venom(x,y)
  local _,d,n,u,v=cells(x*7,y*7,7,.8)
  local r=.1+.26*n
  return line(abs(d-r),.06),.35*cloud(x,y,6)+(d<r and .35+.4*smooth(0,r,d) or 0),1-smooth(.03,.06,sqrt((u+.32*r)^2+(v+.32*r)^2))
end
-- Smoke that turns around itself.
function patterns.shadow(x,y)
  local a,b=x+(cloud(x,y,3)-.5)*.42,y+(cloud(x+.61,y+.61,3)-.5)*.42
  local v=cloud(a,b,4)
  return smooth(.72,.98,1-abs(fract(v*4)-.5)*2)*smooth(.2,.5,cloud(x+.2,y+.2,4)),smooth(.2,.8,v),one(floor(x*36)+8,floor(y*36)+8)>.99 and 1 or 0
end
-- Lightning: thin arcs with corners.
function patterns.storm(x,y)
  local a,b=x+(noise(x*24,y*24,24)-.5)*.05,y+(noise(x*24+7,y*24+7,24)-.5)*.05
  local v=noise(a*5,b*5,5)*.75+noise(a*10+2,b*10+2,10)*.25
  local w=noise(a*6+5,b*6+5,6)*.75+noise(a*12+9,b*12+9,12)*.25
  return max(line(abs(v-.5),.03),line(abs(w-.52),.022)*.8),.3+.7*smooth(.12,0,abs(v-.5)),one(floor(x*44)+5,floor(y*44)+5)>.984 and 1 or 0
end
-- Light: rows of feathers that lie over each other.
function patterns.holy(x,y)
  local best,vein,glow=0,0,0
  local v=y*8
  for k=1,0,-1 do
    local row=floor(v)-k
    local u=x*8+(row%2)*.5
    local a,b=fract(u)-.5,v-row
    local d=sqrt(a*a+(b*.62)*(b*.62)*.9)
    if d<.62 and b*.62<.62 then
      local e=line(abs(d-.56),.075)
      local ray=line(abs(a)*1.2,.05)*(b<1.2 and .8 or 0)
      if d<.6 then best,vein,glow=e,ray,1-d/.62 end
    end
  end
  return max(best,vein*.7),.25+.7*glow,one(floor(x*32)+2,floor(y*32)+2)>.99 and 1 or 0
end
-- Water: a net of light.
function patterns.water(x,y)
  local a,b=x+(noise(x*5,y*5,5)-.5)*.12,y+(noise(x*5+3,y*5+3,5)-.5)*.12
  local e=cells(a*5,b*5,5,.9)
  return (1-smooth(0,.24,e))^2.5,.25+.6*cloud(x,y,5),one(floor(x*40)+11,floor(y*40)+11)>.985 and 1 or 0
end
-- Blood: drops that run together.
function patterns.blood(x,y)
  local a,b=x+(noise(x*9,y*9,9)-.5)*.07,y+(noise(x*9+4,y*9+4,9)-.5)*.07
  local _,d,n,u,v=cells(a*4,b*4,4,1)
  local _,e,m=cells(x*12,y*12,12,.9)
  local r,g=.16+.3*n,.1+(m>.72 and .22 or 0)
  local small=m>.62
  return max(line(abs(d-r),.05),small and line(abs(e-g),.09)*.8 or 0),.2+((d<r or small and e<g) and .75 or 0),1-smooth(.03,.055,sqrt((u+.4*r)^2+(v+.4*r)^2))
end
-- Silk: small webs that share their threads.
function patterns.silk(x,y)
  local e,d,n,u,v=cells(x*3,y*3,3,.8)
  local ray=abs(fract(atan2(v,u)/(2*pi)*8+n*3)-.5)
  local far=d*(1+.16*(1-4*(.5-ray)*(.5-ray)))
  local ring=abs(fract(far*7)-.5)/7
  return max(line(e,.03),line((.5-ray)*d*.78,.022),line(ring,.017)*.75),.25+.4*cloud(x,y,6),one(floor(x*42)+13,floor(y*42)+13)>.99 and 1 or 0
end
-- Wind: streaks that run forward. Each one gets thin at its end, and every second one ends in a curl.
function patterns.wind(x,y)
  local l,b=0,0
  for k=0,8 do
    local s,n=one(k+3,5),one(k+7,11)
    local u=fract(x-s)
    local long=.42+.3*n
    local c=(k+.5)/9+.018*sin(2*pi*(x+n))
    local d=y-c d=abs(d-floor(d+.5))
    if u<long then
      local w=.02*sin(pi*min(1,u/long*(k%2==0 and .62 or .97)+.03))
      l=max(l,line(d,w))
      b=max(b,(1-smooth(0,.05,d))*u/long)
    end
    if k%2==0 then
      local p,q=u-long,y-c-.036 q=q-floor(q+.5)
      if p>.5 then p=p-1 end
      local a=atan2(q,p)
      if p>-.006 or q>0 then l=max(l,line(abs(sqrt(p*p+q*q)-.036+.006*max(0,a)),.013)) end
    end
  end
  return l,.18+.5*b+.2*cloud(x,y,5),one(floor(x*40)+17,floor(y*40)+17)>.988 and 1 or 0
end
-- Red holds the lines, green the body and blue the points. Alpha holds the order in which a trace fades.
for k,name in ipairs(Sheet.kinds) do
  local fn=assert(patterns[name],name)
  local cx,cy=(k-1)%4*CELL,floor((k-1)/4)*CELL
  for y=0,CELL-1 do for x=0,CELL-1 do
    local l,s,b=0,0,0
    for j=0,1 do for i=0,1 do
      local p,q,r=fn((x+.25+i*.5)/CELL,(y+.25+j*.5)/CELL)
      l,s,b=l+p/4,s+q/4,b+r/4
    end end
    local p=out+((cy+y)*W+cx+x)*4
    local u,v=(x+.5)/CELL,(y+.5)/CELL
    p[0],p[1],p[2],p[3]=byte(l),byte(s),byte(b),max(8,byte(smooth(.25,.75,cloud(u,v,7)*.8+one(x,y)*.2)))
  end end
end

-- Shapes ---------------------------------------------------------------------------
-- Each shape stands on its foot. One unit is one pixel of the game, and the sheet holds two pixels for it.
local ink=0x1a1026
local function shape(name,v,fn,o)
  o=o or {}
  local r=Sheet.shapes[name]
  local w,h=r.w,r.h
  local s=S.new(w,h,w/2,h-r.foot) S.clear(s) S.face(s,math.rad(315))
  s.k,s.density=2,2
  fn(s)
  if o.outline~=false then S.outline(s,o.ink or ink) end
  for y=0,h-1 do ffi.copy(out+((r.y+y)*W+r.x+(v-1)*w)*4,s.px+y*w*4,w*4) end
end
local function hash(a,b,c) return fract(sin(a*127.1+b*311.7+(c or 0)*74.7)*43758.5453) end
local limb,ball,tri,quad=S.limb,S.ball,S.tri,S.quad
-- A colour between two others.
local function blend(a,b,u)
  local c=0
  for k=16,0,-8 do local p,q=floor(a/2^k)%256,floor(b/2^k)%256 c=c*256+floor(p+(q-p)*u+.5) end
  return c
end
-- A sharp stone or crystal with flat faces. It leans toward dx,dy.
local function shard(s,x,y,r,high,dx,dy,c,turn,glow)
  local ring,top={},{x+dx,y+dy,high}
  local n=5
  for i=1,n do local a=turn+i*2*pi/n ring[i]={x+cos(a)*r,y+sin(a)*r,-2} end
  local mid={}
  for i=1,n do local a=turn+i*2*pi/n+.2 mid[i]={x+dx*.62+cos(a)*r*.72,y+dy*.62+sin(a)*r*.72,high*.62} end
  for i=1,n do local j=i%n+1 quad(s,ring[i],ring[j],mid[j],mid[i],c,0,glow) tri(s,mid[i],mid[j],top,c,0,glow) end
end
for v=1,3 do
  -- Broken ground that a heavy blow throws up.
  shape('stone',v,function(s)
    for i=1,4+v do
      local a=i*2.4+v
      local d=i==1 and 0 or 3.4+hash(i,v)*2.6
      local high=i==1 and 15+v*2.5 or 6+hash(i,v,2)*7
      shard(s,cos(a)*d,sin(a)*d,i==1 and 3.6 or 2.2+hash(i,v,3),high,cos(a)*d*.55+(i==1 and v-2 or 0),sin(a)*d*.55,i%3==0 and 0x9a8468 or 0x7c6b5c,a)
    end
    for i=1,6 do local a=i*1.1+v*.7 local d=7+hash(i,v,5)*3 shard(s,cos(a)*d,sin(a)*d,1.1,1.6+hash(i,v,6)*1.6,.4,.2,0x8a7864,a) end
  end,{ink=0x2a1d1c})
  shape('ice',v,function(s)
    for i=1,5 do
      local a=i*1.257+v*.9
      local d=2.6+hash(i,v)*1.6
      local high=9+hash(i,v,2)*11
      shard(s,cos(a)*d,sin(a)*d,1.7,high,cos(a)*high*.42,sin(a)*high*.42,i%2==0 and 0xbdeaff or 0x6cc0f4,a,i%2==0)
    end
    shard(s,0,0,2.9,22+v*2.4,(v-2)*2.2,1,0x9ddcff,v)
    ball(s,-1,1,9,1,0xffffff,true)
  end,{ink=0x16305c})
  -- Briars break the earth and curl over like claws. Large thorns point to both sides in turn.
  -- Their canes are red, because green canes do not stand out on grass.
  shape('thorn',v,function(s)
    for i=0,4 do
      local a=v*2.1+i*2*pi/5+hash(i,v)*.7
      local size=i==v and 1.12 or .5+hash(i,v,2)*.42
      local bx,by=cos(a)*3.6,sin(a)*3.6
      local b=a+(hash(i,v,4)-.5)*1.1
      local ca,sa=cos(b),sin(b)
      local bow=i%2*2-1
      local px,py,pz,id=bx,by,-2
      local n=18
      for k=1,n do
        local u=k/n
        local out,side=11*size*u^1.35,bow*3.2*size*sin(u*pi*1.15)
        local x,y,z=bx+ca*out-sa*side,by+sa*out+ca*side,29*size*sin(u*pi*.74)-2
        local last,thick=1.3*(1-u+1/n)^.8+.32,1.3*(1-u)^.8+.32
        -- A vine is one part, so no line crosses it.
        if id then s.n=id-1 end
        limb(s,px,py,pz,x,y,z,last*size^.4,thick*size^.4,u>.5 and blend(0x8c3a40,0xcc8450,u*2-1) or blend(0x44202a,0x8c3a40,u*2))
        id=s.n
        if k>2 and k<n-1 and k%2==0 then
          local w,l=k%4-1,(4.4-2*u)*size^.6
          limb(s,x,y,z,x+(ca*.2-sa*w)*l,y+(sa*.2+ca*w)*l,z+l*.6,.9*size^.5,.1,0xfff2cc)
          -- A leaf on the other side of each second thorn.
          if k%4==0 then
            local g=l*1.15
            local ax,ay,tx,ty=x+sa*w*g*.55,y-ca*w*g*.55,x+(sa*w+ca*.3)*g*1.25,y+(sa*.3-ca*w)*g*1.25
            quad(s,{x,y,z},{ax+ca*g*.42,ay+sa*g*.42,z+g*.55},{tx,ty,z+g*.15},{ax-ca*g*.42,ay-sa*g*.42,z-g*.1},k%8==0 and 0xa6dc4c or 0x74b43a)
          end
        end
        px,py,pz=x,y,z
      end
      limb(s,px,py,pz,px+ca*2.6*size,py+sa*2.6*size,pz-3*size,.6,.1,0xfff2cc)
      for k=0,3 do local c=b+k*pi/2+hash(i,k,v) shard(s,bx+cos(c)*2,by+sin(c)*2,1.3,1.6+hash(i,k,8)*1.6,cos(c)*.8,sin(c)*.8,k%2==0 and 0x5a4632 or 0x6e573e,c) end
    end
  end,{ink=0x10190c})
end
-- An arrow from the sky that sticks in the ground.
for v=1,2 do
  shape('dart',v,function(s)
    local dx,dy=v==1 and -.28 or .1,v==1 and .12 or -.3
    limb(s,0,0,-1,dx*20,dy*20,20,.75,.75,0xc89a64)
    for k=0,2 do
      local a=k*2*pi/3+.5
      for j=0,3 do local z=14.5+j*1.6 limb(s,dx*z,dy*z,z,dx*z+cos(a)*2.1,dy*z+sin(a)*2.1,z+1.5,.55,.3,j==1 and 0xb03a34 or 0xeeeae0) end
    end
    for k=1,5 do local a=k*1.3+v ball(s,cos(a)*2.4,sin(a)*2.4,.2,.8,0x8a7864) end
  end,{ink=0x1c1420})
end
-- The next shapes move, so each one has the pictures of a short film in a flat pixel buffer.
-- Each pixel gets its colour from the largest value of the strokes that cross it.
local function film(name,fn)
  local r=Sheet.shapes[name]
  for f=0,r.v-1 do
    local field={}
    local function dab(x,y,wide,value)
      for py=max(0,floor(y-wide)),min(r.h-1,floor(y+wide)) do for px=max(0,floor(x-wide)),min(r.w-1,floor(x+wide)) do
        local d=sqrt((px+.5-x)^2+(py+.5-y)^2)/wide
        if d<1 then local k=py*r.w+px local c=(1-d)*value if c>(field[k] or 0) then field[k]=c end end
      end end
    end
    local tone=fn(f,r.v,dab,r)
    for y=0,r.h-1 do for x=0,r.w-1 do
      local k=y*r.w+x
      local c=field[k] or 0
      local cr,cg,cb,ca=tone(c,x,y)
      if not cr then
        -- A dark edge keeps the shape clear on snow.
        for d=0,3 do
          local a,b=x+({1,-1,0,0})[d+1],y+({0,0,1,-1})[d+1]
          if a>=0 and b>=0 and a<r.w and b<r.h and tone(field[b*r.w+a] or 0,a,b) then cr,cg,cb,ca=tone(-1,x,y) break end
        end
      end
      if cr then local p=out+((r.y+y)*W+r.x+f*r.w+x)*4 p[0],p[1],p[2],p[3]=cr,cg,cb,ca or 255 end
    end end
  end
end
-- Smoke climbs and turns, and its film repeats without a jump.
film('shade',function(f,n,dab,r)
  local foot=r.h-r.foot
  for i=0,2 do
    local phase,side,high=i*2.1,(i-1)*7,foot*(i==1 and .96 or .68)
    for k=0,110 do
      local u=k/110
      local x=r.w/2+side*(1-u*.4)+sin(2*pi*(u*1.25-f/n)+phase)*(3+11*u*(1.1-u*.5))
      dab(x,foot-u*high,(8.4-i%2*1.6)*(1-u)^.75*(.55+.45*min(1,u*5))+.8,1-u*.55)
    end
  end
  return function(c,x,y)
    local up=min(1,(foot-y)/foot)
    local a=floor(236*(1-max(0,up)^2.2*.75))
    if c<0 then return 24,8,52,floor(a*.55) end
    if c>.52 then return 52,18,104,a elseif c>.34 then return 92,40,176,a elseif c>.17 then return 150,88,244,a elseif c>.07 then return 214,170,255,a end
  end
end)
-- A burning ball with a loose edge. Each picture has other flames. Red holds the heat, and the edge is soft.
do
  local r=Sheet.shapes.ball
  for f=0,r.v-1 do for y=0,r.h-1 do for x=0,r.w-1 do
    local u,v=(x+.5-r.w/2)/(r.w/2),(y+.5-r.h/2)/(r.h/2)
    local d=sqrt(u*u+v*v)
    local a,b=x/r.w*.42+f*.23,y/r.h*.42+f*.41
    local n=cloud(a+(cloud(b,a,6)-.5)*.16,b+(cloud(a+.4,b+.2,6)-.5)*.16,9)
    local h=max(0,min(1,(1.02-d)*1.25-(1-n)*1.5+.62))*smooth(1,.72,d)
    local p=out+((r.y+y)*W+r.x+f*r.w+x)*4
    p[0],p[1],p[2],p[3]=byte(.35+.55*min(1,h*1.05)^1.25),0,0,byte(smooth(.02,.42,h))
  end end end
end
-- A crown of liquid flies up, breaks into drops and falls back. It holds grey tones, and the game gives it the colours of the kind.
-- Small balls draw it from the back to the front. Light falls on them from the upper left side.
do
  local r=Sheet.shapes.splash
  local foot,cx=r.h-r.foot,r.w/2
  for f=0,r.v-1 do
    local tone,balls,seq={},{},0
    -- size is the radius in pixels of the sheet, and back makes the far side of the crown darker.
    local function ball(x,y,z,size,back) seq=seq+1 balls[seq]={x=cx+x*2,y=foot+y-z*2,size=size,back=back or 0,order=y*1000+z+seq*1e-4} end
    local t=(f+.6)/r.v*.47
    -- The wall of the crown stands on a ring that grows. It leans to the outside, and its upper edge has points.
    local wide,high=4.4+t*17,15*sin(min(1,t/.23)*pi)
    if high>.8 then
      for i=0,95 do
        local a=i/96*2*pi
        local k=floor(a*11/(2*pi)+.5)%11
        local point=(.5+.5*cos(a*11))^2.2*(.55+.45*hash(k,7))
        local top=high*(.3+.7*point)
        for z=0,top,.5 do
          local lean=wide*(1+.75*(z/15)^1.5)
          ball(cos(a)*lean,sin(a)*lean*.92,z,1.75-.95*z/max(1,top),(sin(a)<0 and .1 or 0)-(z>top-1 and .2 or 0))
        end
      end
    end
    -- Drops leave the points and pull a tail behind them.
    for i=1,20 do
      local a=i*2.399963+hash(i,9)*.5
      local far1,up=4.5+hash(i,1)*6.5,72+hash(i,2)*60
      local size=(.62+hash(i,3)*.62)*(1-t*.55)
      for j=8,0,-1 do
        local q=t-.03-j*.0095*(1.2-t)
        if q>0 then
          local far=5+far1*q*2
          local z=up*q-262*q*q
          if z>-.6 then ball(cos(a)*far,sin(a)*far,z,(size*(1-j/10)+.2)*2,j<2 and -.12 or 0) end
        end
      end
    end
    -- The liquid that runs over the ground.
    local thin=1.7-t*4.6
    if thin>.35 then for i=0,95 do local a=i/96*2*pi local w=5.6+9*sin(min(1,t*2.3)*pi/2) ball(cos(a)*w,sin(a)*w,0,thin*(.75+.6*hash(floor(i/6),f+2)),-.1) end end
    table.sort(balls,function(p,q) return p.order<q.order end)
    for _,b in ipairs(balls) do
      for y=max(0,floor(b.y-b.size)),min(r.h-1,ceil(b.y+b.size)) do for x=max(0,floor(b.x-b.size)),min(r.w-1,ceil(b.x+b.size)) do
        local u,v=(x+.5-b.x)/b.size,(y+.5-b.y)/b.size
        local d=u*u+v*v
        if d<=1 then
          local light=-.5*u-.62*v+.6*sqrt(1-d)
          tone[y*r.w+x]=max(.14,min(.97,.24+.34*max(0,light)+(light>.88 and .36 or 0)-b.back))
        end
      end end
    end
    for y=0,r.h-1 do for x=0,r.w-1 do
      local c=tone[y*r.w+x]
      -- A dark edge keeps the shape clear on snow.
      local edge=not c and (x>0 and tone[y*r.w+x-1] or x<r.w-1 and tone[y*r.w+x+1] or tone[(y-1)*r.w+x] or tone[(y+1)*r.w+x])
      if c or edge then
        local p=out+((r.y+y)*W+r.x+f*r.w+x)*4
        local g=c and floor(c*255) or 8
        p[0],p[1],p[2],p[3]=g,g,g,c and 236 or 150
      end
    end end
  end
end
-- A rock turns once around itself in 8 pictures. Its centre is its foot.
do
  local rows={}
  local gold=(1+sqrt(5))/2
  for i,p in ipairs{{0,1,gold},{0,-1,gold},{0,1,-gold},{0,-1,-gold},{1,gold,0},{-1,gold,0},{1,-gold,0},{-1,-gold,0},{gold,0,1},{-gold,0,1},{gold,0,-1},{-gold,0,-1}} do
    local k=(3.7+hash(i,3)*1.7)
    rows[i]={p[1]*k*.92,p[2]*k*1.08,p[3]*k*.86}
  end
  local faces={}
  for i=1,12 do for j=i+1,12 do for k=j+1,12 do
    local function far(a,b) return (rows[a][1]-rows[b][1])^2+(rows[a][2]-rows[b][2])^2+(rows[a][3]-rows[b][3])^2 end
    if far(i,j)<110 and far(j,k)<110 and far(i,k)<110 then faces[#faces+1]={i,j,k} end
  end end end
  for v=1,8 do
    shape('rock',v,function(s)
      local a=(v-1)/8*2*pi
      local ca,sa=cos(a),sin(a)
      local q={}
      for i,p in ipairs(rows) do q[i]={p[1]*ca-p[3]*sa,p[2],p[1]*sa+p[3]*ca} end
      for i,f in ipairs(faces) do tri(s,q[f[1]],q[f[2]],q[f[3]],i%3==0 and 0x9c8a76 or i%3==1 and 0x857360 or 0x74655a) end
    end,{ink=0x2a1d1c})
  end
end
shape('arrow',1,function(s)
  limb(s,0,0,6,0,0,27,.62,.62,0xb0834c)
  limb(s,0,0,0,0,0,5,.15,1.5,0xb9c2cc)
  for i=0,3 do local a=i*pi/2+.4 quad(s,{0,0,21},{0,0,28},{cos(a)*2.6,sin(a)*2.6,30},{cos(a)*2.6,sin(a)*2.6,23.5},i%2==0 and 0xf2ede0 or 0xb23a34) end
end)
-- What holds the feet: briars, silk, water and ice. The body stands behind it, so only the front half is there.
-- turn goes from the left side to the right side of this half.
local function front(s,x,y) return x*s.ca+y*s.sa end
local function turn(u) return -pi/4+pi*(u-.5)*1.12 end
shape('bind',1,function(s)
  for i=0,1 do
    local px,py,pz
    for k=0,30 do
      local a=k/30*2*pi*1.1+i*2.4
      local r=9.6-i*1.6+sin(a*3+i)*1.1
      local x,y,z=cos(a)*r,sin(a)*r,1.6+i*4.6+sin(a*2+i*2)*1.8
      if px and front(s,x,y)>-1.5 then
        limb(s,px,py,pz,x,y,z,1.15-i*.15,1.15-i*.15,k%4==0 and 0xa8483f or 0x7a323c)
        if k%3==0 then limb(s,x,y,z,x*1.36,y*1.36,z+3,.78,.1,0xfff2cc) end
        if k%4==1 then
          local a1,b1=x*1.3-y*.16,y*1.3+x*.16
          quad(s,{x,y,z},{x*1.2+y*.2,y*1.2-x*.2,z+1.4},{a1+x*.12,b1+y*.12,z+2.6},{x*1.1-y*.26,y*1.1+x*.26,z+.4},k%8==1 and 0xa6dc4c or 0x74b43a)
        end
      end
      px,py,pz=x,y,z
    end
  end
  for i=0,3 do local a=turn(.1+i*.27) limb(s,cos(a)*9,sin(a)*9,1,cos(a+.5)*5.4,sin(a+.5)*5.4,11+i%2*4,1.05,.4,0x8c3a40) end
end)
shape('bind',2,function(s)
  for i=0,8 do
    local a=turn(i/8)
    local x,y=cos(a)*12.5,sin(a)*12.5
    limb(s,x,y,0,cos(a)*4.6,sin(a)*4.6,10+i%3*4,.42,.62,0xf4f4ff,true)
    ball(s,x,y,.2,.9,0xdadaf0)
  end
  for j=0,3 do
    local px,py,pz
    for k=0,9 do
      local a=turn(k/9)
      local r=11-j*1.9
      local x,y,z=cos(a)*r,sin(a)*r,1.4+j*3-k%2*.8
      if px then limb(s,px,py,pz,x,y,z,.44,.44,0xe6e6f6,true) end
      px,py,pz=x,y,z
    end
  end
end,{ink=0x6a6a8a})
shape('bind',3,function(s)
  for i=0,5 do
    local a=turn(i/5)
    local px,py,pz,pr
    for k=0,9 do
      local u=k/9
      local r=11-6.4*sin(u*pi*.55)
      local b=a+sin(u*3+i)*.22
      local x,y,z=cos(b)*r,sin(b)*r,u*(12+i%2*5)-1
      local w=2.1*(1-u)^.7+.35
      if px then limb(s,px,py,pz,x,y,z,pr,w,k>6 and 0xd6fbff or k%3==0 and 0x59c6d2 or 0x2f9fb4,k>6) end
      px,py,pz,pr=x,y,z,w
    end
  end
end,{ink=0x0e3a4a})
shape('bind',4,function(s)
  for i=0,8 do
    local a=turn(i/8)
    local r,high=9+hash(i,2)*1.6,6+hash(i,5)*8
    shard(s,cos(a)*r,sin(a)*r,1.7,high,cos(a)*high*.16,sin(a)*high*.16,i%2==0 and 0xbdeaff or 0x6cc0f4,a,i%2==0)
  end
end,{ink=0x16305c})
-- Lightning from the sky to the ground, with a pale edge.
for v=1,3 do
  local r=Sheet.shapes.flash
  local w,h=r.w,r.h
  local px={}
  local function stroke(x0,y0,x1,y1,wide)
    local n=max(1,floor(max(abs(x1-x0),abs(y1-y0))*2))
    for i=0,n do
      local x,y=x0+(x1-x0)*i/n,y0+(y1-y0)*i/n
      for dy=-3,3 do for dx=-4,4 do
        local d=sqrt(dx*dx+dy*dy)
        local k=floor(y+dy)*w+floor(x+dx)
        if x+dx>=0 and x+dx<w and y+dy>=0 and y+dy<h then
          local a=d<=wide and 1 or max(0,.62-(d-wide)*.2)
          if a>(px[k] or 0) then px[k]=a end
        end
      end end
    end
  end
  local function arc(x,y,high,wide,seed,branch)
    local steps=branch and 4 or 11
    local bx=x
    for i=1,steps do
      local u=i/steps
      local nx=branch and x+(hash(i,seed)-.3)*13*branch or bx+(hash(i,seed)-.5)*26*(1-u)*(i<steps and 1 or 0)
      local ny=y+high/steps
      stroke(x,y,nx,ny,branch and .5 or wide)
      if not branch and i<steps and hash(i,seed,4)>.52 then arc(nx,ny,high*.24,.5,seed*7+i,hash(i,seed,6)>.5 and 1 or -1) end
      x,y=nx,ny
    end
  end
  arc(w/2,1,h-r.foot-1,1.4,v*13+2)
  for k,a in pairs(px) do
    local p=out+((r.y+floor(k/w))*W+r.x+(v-1)*w+k%w)*4
    local hot=a>=1 and 1 or a
    p[0],p[1],p[2],p[3]=byte(.55+.45*hot*hot),byte(.68+.32*hot*hot),255,a>=1 and 255 or floor(a*150)
  end
end
-- A beam of light. It is widest at the ground and fades toward the sky.
do
  local r=Sheet.shapes.beam
  for y=0,r.h-1 do for x=0,r.w-1 do
    local u,v=(x+.5)/r.w*2-1,(r.h-r.foot-y)/(r.h-r.foot)
    local a=0
    if v>=0 then a=max(0,1-abs(u)*1.15)^1.6*(1-v)^.8*min(1,v*30+.4) else a=max(0,1-(u*u+(v*(r.h-r.foot)/r.foot)^2))^1.2 end
    a=a*(.86+.14*noise(x*.35,0,64))
    local p=out+((r.y+y)*W+r.x+x)*4
    p[0],p[1],p[2],p[3]=255,255,255,floor(a*230)
  end end
end

ffi.cdef[[
  void *popen(const char *command, const char *mode);
  int pclose(void *stream);
  size_t fwrite(const void *data, size_t size, size_t count, void *stream);
]]
-- Fewer steps of colour make a smaller file, and the eye sees no change.
for i=0,W*H*4-1 do out[i]=min(255,floor(out[i]/8+.5)*8+(out[i]>250 and 7 or 0)) end
for i=0,W*H-1 do local p=out+i*4 if p[3]==0 then p[0],p[1],p[2]=0,0,0 end end
local path=dir..'marks.png'
local pipe=ffi.C.popen(('magick -size %dx%d -depth 8 rgba:- -define png:compression-level=9 -define png:exclude-chunks=date,time -strip PNG32:%s'):format(W,H,path),'w')
assert(pipe~=nil,'Could not start ImageMagick')
local count=ffi.C.fwrite(out,4,W*H,pipe)
assert(ffi.C.pclose(pipe)==0 and count==W*H,'Could not write '..path)
print(('marks.png: %d patterns and %d shapes, %d by %d'):format(#Sheet.kinds,Sheet.count,W,H))
