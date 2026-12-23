-- The pictures of the Gold Road and of Redgate Isle. The model axes follow the tile grid, and one tile is 22.6 units:
-- x goes to the lower right of the screen, y to the upper right, and z up.
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local U=22.627
local CE,SE=cos(math.rad(30)),sin(math.rad(30))
return function(k)
  local S,thing,keep,put,hash,mix,mul,icon=k.S,k.thing,k.keep,k.put,k.hash,k.mix,k.mul,k.icon
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local B=require('more.hoard').big
  local wood,wood2,dark,rope,iron=0x7d5735,0xa07548,0x4c3524,0xcdb078,0x5a5f70
  local GOLD,LIT,DIM=0xe8b23c,0xffe08a,0xa8742a
  local stoneA,stoneB,stoneC=0x6f6872,0x8a828a,0x544c58
  local red,red2,red3=0xc23a28,0x9a2a20,0xd85a3c
  local ISO=math.rad(315)
  local function fine(name,w,h,fn,o) o=o or {} o.density=2 return thing(name,w,h,fn,o) end
  -- Paint a finished picture by the place of each pixel in the model. fn(x,y,z,color) returns a new color or nil.
  local function skin(s,fn)
    local q=s.k
    for y=0,s.h-1 do for x=0,s.w-1 do
      local i=y*s.w+x
      if s.px[i*4+3]>0 then
        local sx,sy,d=(x+.5-s.ox)/q,(y+.5-s.oy)/q,s.z[i]/q
        local wy,z=sy*SE+d*CE,d*SE-sy*CE
        local c=fn(.70711*(wy+sx),.70711*(sx-wy),z,s.px[i*4]*65536+s.px[i*4+1]*256+s.px[i*4+2],x,y)
        if c then s.px[i*4],s.px[i*4+1],s.px[i*4+2]=S.rgb(c) end
      end
    end end
  end
  -- Draw a large picture and cut it into columns of one half tile.
  local function big(name,fn,frame,o)
    o=o or {}
    local b=assert(B[name],name)
    local left=b.left or b.w/2
    local s=S.new(b.w*2,b.h*2,left*2,b.up*2) S.clear(s) S.face(s,ISO)
    s.k,s.density=2,2
    fn(s,frame)
    if o.grain~=false then skin(s,function(x,y,z,c,px,py) return mul(c,.8+.32*hash(px,py,17)) end) end
    if o.outline~=false then S.outline(s,0x1a1026) end
    for c=1,b.w/16 do
      local q=S.new(32,b.h*2,left*2-(c-1)*32,b.up*2) q.density=2
      local any
      for y=0,b.h*2-1 do for x=0,31 do
        local i,j=(y*s.w+(c-1)*32+x)*4,(y*32+x)*4
        if s.px[i+3]>0 then any=true for a=0,3 do q.px[j+a]=s.px[i+a] end end
      end end
      if any then keep(name..'_'..c..(b.frames and '_'..frame or ''),q) end
    end
  end
  -- Coins on a heap. n coins lie on the egg cx,cy with the radii rx,ry and the height h.
  local function coins(s,cx,cy,rx,ry,h,n,seed,size)
    for i=1,n do
      local a,r=i*2.39996+seed,sqrt((i-.5)/n)
      local x,y=cx+cos(a)*r*rx,cy+sin(a)*r*ry
      local z=h*sqrt(max(0,1-r*r))
      local q=hash(i,seed,1701)
      egg(s,x,y,z+.3,size or 1.35,size or 1.35,.55,q>.86 and LIT or q>.35 and GOLD or q>.12 and 0xc88f2e or DIM)
    end
  end
  local function cup(s,x,y,z,c) egg(s,x,y,z+.4,1.7,1.7,.5,c) limb(s,x,y,z+.5,x,y,z+2.4,.5,.5,c) limb(s,x,y,z+2.6,x,y,z+5,1.3,2.1,c) egg(s,x,y,z+5.4,1.7,1.7,.4,0x5a3a18) end

  -- Small things --------------------------------------------------------------------
  for v=1,4 do fine('gold_'..v,32,20,function(s)
    local n=({9,16,12,20})[v]
    for i=1,n do
      local a,r=i*2.39996+v,sqrt((i-.5)/n)*8.6
      local x,y=cos(a)*r+(hash(i,v,1702)-.5)*3,sin(a)*r+(hash(i,v,1703)-.5)*3
      local q=hash(i,v,1704)
      egg(s,x,y,.3,1.45,1.45,.5,q>.8 and LIT or q>.3 and GOLD or DIM)
      if q>.7 and v>1 then egg(s,x+.5,y+.4,1.1,1.45,1.45,.5,GOLD) end
    end
    if v==2 then ball(s,3,-3,1.2,1.3,0xd8304a) elseif v==3 then ball(s,-4,2,1.2,1.2,0x46b0e0) elseif v==4 then limb(s,-5,-2,.8,1,-5,.8,.5,.5,LIT) for i=0,5 do local a=i*1.05 ball(s,5+cos(a)*2,3+sin(a)*2,.7,.55,LIT) end end
  end,{outline=false}) end
  for v=1,3 do fine('goldheap_'..v,46,44,function(s)
    local h=({9,13,8})[v]
    for i=0,6 do local u=i/6 egg(s,0,0,u*h*.55,10.4*(1-u*.62),9.8*(1-u*.62),h*.34,i%2==0 and 0xb8832c or 0xc89234) end
    coins(s,0,0,10.6,10,h,v==2 and 88 or 70,v*7)
    if v==1 then cup(s,2,-3,h*.86,GOLD) ball(s,-4,-5,h*.66,1.5,0xd8304a) limb(s,-7,2,2,-2,5,h+4,.9,.5,0xb8c2d2)
    elseif v==2 then limb(s,1,1,h-3,3,2,h+10,.8,.6,0xc4ccda) box(s,2.6,1.8,h+5.4,6,1.4,1.2,GOLD,.5) ball(s,-3,-6,h*.55,1.4,0x3aa86a) for i=0,9 do local a=i*.63 ball(s,-5+cos(a)*3.2,-1+sin(a)*3.2,h*.72+sin(a)*1.2,.6,LIT) end
    else egg(s,2,-3,h*.8,3.4,3.4,2.6,0x8a94a8) for d=-1,1,2 do limb(s,2+d*2.6,-3-d*2.2,h*.9,2+d*4.6,-3-d*3.6,h*.9+4.4,.9,.2,0xe8dcc0) end ball(s,-5,3,h*.5,1.4,0x46b0e0) end
  end) end
  for v=1,2 do fine('coffer_'..v,44,42,function(s)
    box(s,0,0,4.4,17,11.4,8.8,0x5c4030)
    for d=-1,1 do box(s,d*7.2,0,4.4,1.7,12,9,0x8a90a0) end
    box(s,0,-5.9,5,3,1,3.6,GOLD)
    if v==1 then
      egg(s,0,0,8.8,7.6,4.8,2.4,0xb8832c) coins(s,0,0,7.4,4.6,11,34,3)
      quad(s,{-8.5,5.6,9},{8.5,5.6,9},{8.5,8.4,18},{-8.5,8.4,18},0x6b4a36) for d=-1,1 do quad(s,{d*7.2-.9,5.4,9},{d*7.2+.9,5.4,9},{d*7.2+.9,8.2,18.4},{d*7.2-.9,8.2,18.4},0x9aa0b0,.4) end
      cup(s,4,-1,9.6,0xd8dce8)
    else
      for i=0,4 do local a=i/4*pi box(s,0,cos(a)*4.6,9+sin(a)*3,17,3.2,1.6,0x6b4a36) end
      for d=-1,1 do for i=0,6 do local a=i/6*pi ball(s,d*7.2,cos(a)*5.8,9.2+sin(a)*3.7,.95,0x9aa0b0) end end
      limb(s,-3,-6.6,1,1,-9,.6,.8,.8,0x9aa0b0) ball(s,5,-8,.8,1,GOLD) ball(s,7,-7,.8,1,LIT)
    end
  end) end
  -- A barrel as high as a man.
  fine('tub',46,62,function(s)
    for i=0,15 do
      local a=i*pi/8
      local x,y=cos(a),sin(a)
      local c=i%2==0 and 0x8d6239 or 0x9c7044
      limb(s,x*8.6,y*8.6,1,x*10.6,y*10.6,14,2.3,2.4,c) limb(s,x*10.6,y*10.6,14,x*8.8,y*8.8,28,2.4,2.2,c)
    end
    for _,z in ipairs{4,12,17,25} do local r=(z==12 or z==17) and 13 or 11.4 for i=0,31 do local a=i*pi/16 limb(s,cos(a)*r,sin(a)*r,z,cos(a+pi/16)*r,sin(a+pi/16)*r,z,.75,.75,rope) end end
    egg(s,0,0,28.4,9.6,9.6,1,0x4a3222) egg(s,0,0,29,8.2,8.2,.6,0x6b4a2f)
    for i=-2,2 do limb(s,i*3.4,-sqrt(64-(i*3.4)^2),29.6,i*3.4,sqrt(64-(i*3.4)^2),29.6,1.4,1.4,i%2==0 and 0xa87a4a or 0x956a3e) end
  end)
  -- Nets on a frame of poles.
  for v=1,2 do fine('netrack_'..v,52,48,function(s)
    for d=-1,1,2 do limb(s,d*11,-3,0,d*11,1,22,1,.9,wood) limb(s,d*11,5,0,d*11,1,20,.9,.8,dark) end
    limb(s,-13,1,21.6,13,1,21.6,1,1,wood2)
    if v==1 then
      for i=-6,6 do local z0=21 local z1=7+abs(i)*.4+hash(i+9,1,1705)*3 limb(s,i*1.8,.2,z0,i*1.75+.4,-1,z1,.28,.28,0xa8b49a) end
      for j=0,5 do for i=-6,5 do limb(s,i*1.8,-.2-j*.2,19-j*2.2-sin((i+6)/12*pi)*1.6,(i+1)*1.8,-.2-j*.2,19-j*2.2-sin((i+7)/12*pi)*1.6,.26,.26,0x94a08a) end end
      for i=-2,2 do ball(s,i*4.4,-1.6,8,1.2,i%2==0 and red3 or 0xe8dcc0) end
    else
      -- Fish hang in the wind.
      for i=-3,3 do local x=i*3.3 limb(s,x,1,21,x,.4,18,.25,.25,rope) limb(s,x,.4,17.6,x,.2,9.6,1.5,.7,i%2==0 and 0xb0a48c or 0x9c8c74) limb(s,x,.2,9.8,x,.2,7.4,.4,1.5,0x7d6d58) ball(s,x-.4,-1,16.6,.45,0x2a2028) end
    end
  end) end
  -- Pines with a red trunk and flat clouds of needles.
  for v=1,3 do fine('redpine_'..v,110,104,function(s)
    local bark,bark2=0xa8543a,0x84402e
    local lean=({5,-6,2})[v]
    local pts={{0,0,0},{lean*.5,-lean*.3,16},{lean*1.5,-lean*.8,31},{lean*1.1,-lean*.3,47},{lean*1.9,-lean*.9,60}}
    if v==3 then pts[5]={lean*2.4,2,66} end
    for i=2,#pts do local p,q=pts[i-1],pts[i] limb(s,p[1],p[2],p[3],q[1],q[2],q[3],3.6-i*.5,3.2-i*.5,i%2==0 and bark or 0xb8624a) for j=1,4 do local u=j/5 local a=j*2.4+i ball(s,p[1]+(q[1]-p[1])*u+cos(a)*2.2,p[2]+(q[2]-p[2])*u+sin(a)*2.2,p[3]+(q[3]-p[3])*u,1.1,bark2) end end
    for i=0,3 do local a=i*1.6+.5 limb(s,0,0,3,cos(a)*7,sin(a)*7,.4,1.8,.6,bark2) end
    local list=({{{3,-26,8,30,13},{3,20,-12,33,12},{4,-10,-20,47,12},{4,20,10,49,13},{5,0,0,62,15}},{{2,20,10,24,12},{3,-28,-4,36,14},{4,12,-18,46,12},{4,-20,16,50,12},{5,-2,0,63,14}},{{3,24,2,33,13},{4,-18,-10,45,14},{4,10,18,52,12},{5,-6,10,64,10},{5,8,-6,69,14}}})[v]
    for n,q in ipairs(list) do
      local p=pts[q[1]]
      local x,y=p[1]+q[2]*.8,p[2]+q[3]*.8
      limb(s,p[1],p[2],p[3]-2,x*.7+p[1]*.3,y*.7+p[2]*.3,q[4]-3,1.3,.6,bark)
      for i=1,46 do
        local a,r=i*2.39996+n,sqrt((i-.5)/46)*q[5]
        local h=(1-(r/q[5])^2)*4.6
        local lx,ly=x+cos(a)*r,y+sin(a)*r
        local t=hash(i,n+v*7,1706)
        egg(s,lx,ly,q[4]+h-1.2,3,3,1.25,t>.78 and 0x7fa052 or t>.42 and 0x55803f or t>.15 and 0x3f6a38 or 0x2c4f30)
      end
    end
  end,{outline=false}) end
  for v=1,2 do fine('fireflower_'..v,30,34,function(s)
    local n=v==1 and 1 or 3
    for q=1,n do
      local a0=q*2.1+v
      local x,y,h=n>1 and cos(a0)*4 or 0,n>1 and sin(a0)*4 or 0,13+q*2.4
      limb(s,x,y,0,x,y,h,.7,.6,0x5a8a44)
      for i=0,6 do
        local a=i*pi*2/7+q
        limb(s,x,y,h,x+cos(a)*3.4,y+sin(a)*3.4,h+2.6,.9,.8,red) limb(s,x+cos(a)*3.4,y+sin(a)*3.4,h+2.6,x+cos(a)*4.6,y+sin(a)*4.6,h+.4,.8,.3,red3)
        local b=a+.45 limb(s,x,y,h+.6,x+cos(b)*4,y+sin(b)*4,h+5.4,.3,.22,0xff8a5a) ball(s,x+cos(b)*4,y+sin(b)*4,h+5.6,.5,0xffd488)
      end
    end
  end,{outline=false}) end
  -- Old plates of the centipede, empty like the shell of a crab.
  -- An empty skin: thin arches of shell, pale and hollow, with dry legs.
  for v=1,3 do fine('shedskin_'..v,44,34,function(s)
    local n=({2,4,3})[v]
    for q=1,n do
      local k=q-(n+1)/2
      local x,y=k*6.4,k*k*(v==2 and .5 or -.9)+(v==3 and k*2.2 or 0)
      local r=6.6-abs(k)*.7
      local tone=q%2==0 and 0xa8704e or 0x955c40
      for i=0,7 do
        local a,b=i/8*pi,(i+1)/8*pi
        local ay,az,by,bz=cos(a)*r,sin(a)*r*.92,cos(b)*r,sin(b)*r*.92
        -- The edge at the front lies a little higher and is pale, because the skin is thin there.
        tri(s,{x-3.4,y+ay*.9,az*.9},{x+3.6,y+ay*1.06,az*1.08},{x+3.6,y+by*1.06,bz*1.08},tone) tri(s,{x-3.4,y+ay*.9,az*.9},{x+3.6,y+by*1.06,bz*1.08},{x-3.4,y+by*.9,bz*.9},tone)
        limb(s,x+3.6,y+ay*1.06,az*1.08+.2,x+3.6,y+by*1.06,bz*1.08+.2,.5,.5,0xdca878)
      end
      -- The dark hollow below the arch shows at the front of the last one.
      if q==n then for i=1,6 do local a=i/7*pi limb(s,x+2.6,y+cos(a)*r*.86,.3,x+2.6,y+cos(a)*r*.86,sin(a)*r*.8,1.2,1.1,0x35201c) end end
      for d=-1,1,2 do limb(s,x,y+d*r,.8,x+1.6,y+d*(r+3.4),3,.6,.5,0xb8835c) limb(s,x+1.6,y+d*(r+3.4),3,x+2.6,y+d*(r+5.6),.3,.45,.2,0xe0b890) end
    end
  end) end
  -- A pillar that the water made. The picture leans by the angle a, so that it can fall.
  local function pillar(s,a,broken)
    local ca,sa=cos(a),sin(a)
    for i=0,17 do
      local z=i*4.6
      local r=9.4-3.6*sin(i/17*pi)+hash(i,1,1707)*1.4
      local x,h=sa*z,ca*z
      for j=0,8 do local b=j*pi*2/9+i*.4 local p,q=cos(b)*r*.52,sin(b)*r*.52 egg(s,x+p*ca,q,h+3-p*sa,r*.58,r*.58,3.6,mix(0x5d5666,0x90889a,hash(i,j,1708))) end
    end
    if not broken then for i=0,12 do local b=i*2.4 egg(s,cos(b)*10,sin(b)*10,1.6,3.4,3.2,2.8,i%2==0 and 0x6b6474 or 0x7c7486) end end
  end
  fine('oldpillar',60,112,function(s)
    pillar(s,0)
    -- Rust red scratches show that something winds around it.
    skin(s,function(x,y,z,c) if z>14 and z<70 and (z+math.atan2(y,x)*3.4)%16<1.8 then return mix(c,0xb8482c,.6) end end)
  end,{foot=14})
  for f=1,3 do local s=S.new(2*150,2*118,2*40,2*84) S.clear(s) S.face(s,ISO) s.k,s.density=2,2 pillar(s,({.4,.95,1.42})[f],true) skin(s,function(x,y,z,c,px,py) return mul(c,.8+.32*hash(px,py,17)) end) S.outline(s,0x1a1026) keep('oldpillar_fall_'..f,s) end

  -- The carts of the Rail Hall. The back and the front are two pictures, so a hero can stand between them.
  for _,q in ipairs{{'x',1,0},{'y',0,1}} do
    local ax,ay=q[2],q[3]
    -- along runs with the rails and side runs across them.
    local function at(along,side) return along*ax+side*ay,along*ay+side*ax end
    local function plank(s,a0,b0,a1,b1,z0,z1,c) local x0,y0=at(a0,b0) local x1,y1=at(a1,b1) quad(s,{x0,y0,z0},{x1,y1,z0},{x1,y1,z1},{x0,y0,z1},c) end
    for part=1,2 do fine('railcart_'..q[1]..'_'..part,54,54,function(s)
      local L,H=11,6.6
      -- The two sides that the viewer sees are at the front: the end with the larger x and the side with the smaller y.
      local function wall(a0,b0,a1,b1)
        for i=0,3 do local z=5.4+i*2.6 plank(s,a0*(1+i*.03),b0*(1+i*.05),a1*(1+i*.03),b1*(1+i*.05),z,z+2.4,i%2==0 and 0x6b4a34 or 0x7d5a3e) end
        local x0,y0=at(a0*1.1,b0*1.16) local x1,y1=at(a1*1.1,b1*1.16)
        limb(s,x0,y0,16.2,x1,y1,16.2,1,1,0x8a90a2) limb(s,x0*.95,y0*.95,5.4,x1*.95,y1*.95,5.4,.8,.8,0x6a7082)
        for u=0,1 do limb(s,x0+(x1-x0)*u,y0+(y1-y0)*u,16,(x0+(x1-x0)*u)*.93,(y0+(y1-y0)*u)*.93,5,.8,.8,0x767c8e) end
      end
      local function wheel(a,b) local x,y=at(a,b) for i=0,11 do local t=i*pi/6 local u,v=at(a+cos(t)*3,b) local u2,v2=at(a+cos(t+pi/6)*3,b) limb(s,u,v,3+sin(t)*3,u2,v2,3+sin(t+pi/6)*3,.8,.8,0x9aa0b2) end ball(s,x,y,3,1.1,0x5a6072) end
      if part==1 then
        box(s,0,0,5,ax>0 and L*2 or H*2,ax>0 and H*2 or L*2,1.6,0x3a2a24)
        if ax>0 then wall(-L,H,L,H) wall(-L,-H,-L,H) for d=-1,1,2 do wheel(d*6.4,H) end else wall(-L,-H,L,-H) wall(L,-H,L,H) for d=-1,1,2 do wheel(d*6.4,-H) end end
      else
        if ax>0 then wall(-L,-H,L,-H) wall(L,-H,L,H) for d=-1,1,2 do wheel(d*6.4,-H-.6) end
        else wall(-L,H,L,H) wall(-L,-H,-L,H) for d=-1,1,2 do wheel(d*6.4,H+.6) end end
      end
    end,{foot=17}) end
  end
  fine('cartload',40,32,function(s) for i=0,18 do local a,r=i*2.4,sqrt(i/18)*7 egg(s,cos(a)*r,sin(a)*r*.8,3+(1-r/8)*5,3,3,2.6,i%4==0 and GOLD or i%3==0 and 0x6a6472 or 0x57505e) end end,{foot=12})
  -- A coin that shows a cart that waits.
  fine('hoard_weight',24,26,function(s) for z=0,7 do egg(s,0,0,z,5.2-z*.12,5.2-z*.12,.8,z%7==0 and 0xf0cc78 or 0xb8842e) end limb(s,-2,0,8,-2,0,10.6,.7,.7,GOLD) limb(s,2,0,8,2,0,10.6,.7,.7,GOLD) limb(s,-2,0,10.8,2,0,10.8,.8,.8,LIT) end)
  fine('hoard_paperlamp',26,38,function(s)
    box(s,0,0,1.4,11,8,1.6,0x9a7a54) box(s,0,0,8.6,8,6.4,12.4,0xffd890,0,true)
    for d=-1,1,2 do for e=-1,1,2 do limb(s,d*4.2,e*3.4,2,d*4.2,e*3.4,15.4,.6,.6,0x6b3a28) end end
    box(s,0,0,15.6,9.6,7.6,1.2,0x8a3a28)
  end)
  -- The shader reads the alpha of a pixel from 1 to 12 as a soft cover from 0 to 1. Noise between two steps hides the edges of the steps.
  local function soft(s,x,y,c,v,seed) local n=floor(min(1,v)*12+hash(x,y,seed)) if n>0 then put(s,x,y,c,min(12,n)) end end
  -- Lamps of paper that people from the village left on the way up, and what stays of them deeper in the mountain.
  local function paperbox(s,x,y,z,w,h,c,o)
    o=o or {}
    box(s,x,y,z+.8,w+1.8,w+1.8,1.4,0x6b4a36)
    box(s,x,y,z+1.6+h/2,w,w,h,c,0,o.lit)
    for d=-1,1,2 do for e=-1,1,2 do limb(s,x+d*w/2,y+e*w/2,z+1,x+d*w/2+(o.lean or 0),y+e*w/2,z+h+2.4,.5,.45,0x4e2f24) end end
    if o.lit then box(s,x,y,z+h+2.6,w+2,w+2,1,0x8a3a28) ball(s,x,y,z+h+3.6,.8,0x4e2f24) end
  end
  for v=1,2 do fine('vowlamp_'..v,40,36,function(s)
    egg(s,0,0,.4,8.6,7.4,1.8,0x5c5866) egg(s,-3,1,.8,4.4,4,1.6,0x6e6a78)
    if v==1 then paperbox(s,0,0,2,6,8,0xffd48a,{lit=true}) else paperbox(s,-2.6,1.4,2,5,7,0xffd48a,{lit=true}) paperbox(s,4,-2.4,1.4,4,4.6,0xffc070,{lit=true}) end
  end,{foot=14}) end
  for v=1,2 do fine('tornlamp_'..v,40,32,function(s)
    egg(s,0,0,.3,8,6.8,1.5,0x524e5c)
    if v==1 then paperbox(s,0,0,1.6,6,3.4,0xb0a288,{lean=1.4}) limb(s,-5,-4,1.6,3,-6.4,1.4,.5,.4,0x4e2f24) quad(s,{3,-6,1.6},{8,-5,1.6},{7,-1.6,1.8},{3.6,-3,2.2},0x9c8e76)
    else for d=-1,1,2 do limb(s,-4,d*2.6,1.6,4.4,d*2,3+d,.5,.5,0x4e2f24) end quad(s,{-4,-2.6,2},{3.4,-2,2.4},{4,1.6,3.4},{-3.4,2.4,2.4},0xa89a80) limb(s,4.4,-2,2,5,2.4,4.2,.5,.4,0x4e2f24) end
  end,{foot=13}) end
  -- The track of the wyrm: a wet way with scratches along it. Each picture is one tile long, and the pictures fit together.
  for v=1,3 do
    local s=S.new(96,48,48,24) s.density=2
    for y=0,47 do for x=0,95 do
      local sx,sy=x-47.5,y-23.5
      local a,q=(sx/32+sy/16)/2,(sy/16-sx/32)/2
      if a>=-.5 and a<.5 then
        q=q-.09*sin(a*2*pi)
        local wet=.5+.5*sin(q*37+sin(a*2*pi)*1.2+v)
        local grain=hash(floor((a+.5)*9),floor(q*30),1710+v)
        local d=abs(q)/.56+(hash(floor((a+.5)*14),floor(q*20),1716+v)-.5)*.26
        if d<.86 then
          local c=mix(0x245a34,0x3f9a48,wet) if grain>.84 then c=mix(c,0xa8ffa4,.75) elseif grain<.12 then c=0x1c3a28 end
          put(s,x,y,c,255)
        elseif d<1.12 then soft(s,x,y,0x3c8a40,.62*(1.12-d)/.26,1719+v) end
        -- The claws of the short legs scratch the stone beside the way.
        local e=abs(abs(q)-.68) if e<.045 and abs(a-(q>0 and .1 or -.24))<.16 then put(s,x,y,0x15121c,255) end
      end
    end end
    keep('hoard_slime_'..v,s)
  end
  -- The light at the tip of one leg of the Omukade, on the ground.
  do
    local s=S.new(56,32,28,16) s.density=2
    for y=0,31 do for x=0,55 do
      local d=sqrt(((x-27.5)/27)^2+((y-15.5)/15)^2)
      if d<1 then soft(s,x,y,d<.3 and 0xfff4c0 or 0xffc45c,d<.24 and 1 or (1-d)^1.7*.85,1741) end
    end end
    keep('hoard_footlight',s)
  end
  -- The sun falls through a broken roof, so the light on the ground has an edge with corners. A shaft of light stands above it.
  do
    local s=S.new(192,96,96,48) s.density=2
    for y=0,95 do for x=0,191 do
      local p,q=(x-95.5)/92,(y-47.5)/46
      local a=math.atan2(q,p)
      local rim=.8+.09*sin(a*3+1)+.07*sin(a*5+2.2)+.04*sin(a*11)
      local d=sqrt(p*p+q*q)/rim
      if d<1.2 then soft(s,x,y,mix(0xffdf98,0xfff2cc,max(0,1-d)),d<.82 and .66 or .66*max(0,(1.2-d)/.38)^1.5,1731) end
    end end
    keep('hoard_sunspot',s)
    local t=S.new(192,300,96,292) t.density=2
    for y=0,299 do for x=0,191 do
      local v=(292-y)/292
      -- The shaft leans to the left, and its edge has streaks.
      local mid=95.5-v*34
      local wide=76-v*30
      local u=(x-mid)/wide
      if abs(u)<1 and v>=0 then
        local streak=.5+.5*sin(u*9+3)*sin(u*4.3+1.4)
        local a=(1-u*u)^1.4*(v<.1 and .4+v*6 or 1)*(1-v)^.9*(.45+.55*streak)
        soft(t,x,y,0xffeec0,a*.95,1737)
      end
    end end
    keep('hoard_sunshaft',t)
  end
  -- A crack that grows on the forehead of the Omukade: one, two and three.
  for f=1,3 do
    local s=S.new(44,44,22,22) s.density=2
    for i=1,f*2+1 do
      local a=i*2.4+f
      local x,y=21.5,21.5
      for j=1,5+f*3 do
        local w=j<3+f and 1 or 0
        for q=0,w do put(s,floor(x)+q,floor(y),0xfff2b0) put(s,floor(x)+q,floor(y)+1,0xff9a3a) end
        x,y=x+cos(a)*1.5,y+sin(a)*1.1 a=a+(hash(i,j,1740+f)-.5)*1.5
      end
    end
    keep('hoard_crack_'..f,s)
  end

  -- Large pictures ------------------------------------------------------------------
  -- A king of the dwarfs, as high as 4 men, with both hands on his hammer.
  local function king(s,fallen)
    local c,d=1.5*U,-1.5*U
    for i=0,30 do local a=i*2.4 local r=20+hash(i,1,1801)*8 egg(s,c+cos(a)*r,d+sin(a)*r,1,5+hash(i,2,1801)*4,4+hash(i,3,1801)*4,2.4+hash(i,4,1801)*3,i%3==0 and stoneB or i%3==1 and stoneA or 0x6b6250) end
    box(s,c,d,6,44,44,10,stoneA) box(s,c,d,12.4,40,40,3,stoneB) box(s,c,d,11,41.4,41.4,1.6,DIM)
    local y=d
    if fallen then
      -- Only the boots stand. The rest lies beside them.
      for e=-1,1,2 do limb(s,c-2,y+e*8,14,c-2,y+e*8,27+e*3,7,6,stoneB) egg(s,c+4,y+e*8,16.4,10,6.6,5,stoneA) end
      egg(s,c-3,y+8,31,6,5.4,2.4,stoneC) egg(s,c-3,y-8,25,6,5.4,2.4,stoneC)
      return
    end
    for e=-1,1,2 do limb(s,c-1,y+e*8,14,c-1,y+e*8,34,7.4,7,stoneB) egg(s,c+5,y+e*8,17,10.6,7,5.4,stoneA) box(s,c+1,y+e*8,24,16,15,2,DIM) end
    limb(s,c-1,y,38,c-2,y,62,17,19,stoneB) egg(s,c+3,y,46,17,18,14,stoneA)
    box(s,c+1,y,40,36,35,5,stoneC) box(s,c+19.6,y,40,2,9,7,GOLD)
    for e=-1,1,2 do
      egg(s,c-2,y+e*20,70,10,9.6,9,stoneA)
      limb(s,c,y+e*22,66,c+15,y+e*14,50,6.4,5.6,stoneB) limb(s,c+15,y+e*14,50,c+25,y+e*3,57,5.4,4.6,stoneB) ball(s,c+26,y+e*2.6,57+e*3,5,stoneA)
      for i=0,2 do box(s,c-2,y+e*20,75-i*3,18-i,17-i,1.2,i==1 and DIM or stoneC) end
    end
    -- The hammer stands on the ground before him.
    limb(s,c+27,y,12,c+27,y,70,2.3,2.1,0x8a6a4a) for z=20,62,14 do egg(s,c+27,y,z,3,3,1.4,DIM) end
    box(s,c+27,y,20,17,26,15,0x77707e) box(s,c+27,y,20,18,8,16,DIM) box(s,c+27,y,20,18.6,4,16.6,GOLD)
    -- The head with a long beard in plaits, and a helmet with two wings.
    egg(s,c,y,86,12.4,12.4,12,stoneB)
    for i=-3,3 do local z1=46+abs(i)*7 for j=0,8 do local u=j/8 ball(s,c+11+4*sin(u*3),y+i*3.6*(1-u*.42),82+(z1-82)*u,3.3-u*1.4,(j%2==0) and 0x8f8790 or 0x7a727e) end end
    for e=-1,1,2 do for j=0,5 do local u=j/5 ball(s,c+13-u*3,y+e*(1.6+u*8),83-u*u*7,2.4-u*1.1,0x9a929a) end end
    egg(s,c+13,y,85.6,3.4,2.8,3,0x9a9098)
    for e=-1,1,2 do box(s,c+11.6,y+e*4.6,89.6,3,4,2.4,0x241c28) ball(s,c+12.6,y+e*4.6,89.4,1.1,0xffc860,true) limb(s,c+11.4,y+e*1.6,92,c+10.4,y+e*8.4,93.4,1.7,1.2,0x9a929a) end
    egg(s,c-1,y,93,13.6,13.6,10,stoneC) box(s,c-1,y,93.6,27,27,3.2,DIM) limb(s,c+12,y,94,c+2,y,105,1.7,1.2,GOLD)
    for e=-1,1,2 do for i=0,4 do limb(s,c-2,y+e*13,95+i*1.6,c-5-i*1.4,y+e*(19+i*1.6),101+i*5.4,2,.7,i%2==0 and stoneB or stoneA) end end
    -- Moss and cracks.
    skin(s,function(x,q,z,col) local n=hash(floor(x/2.4),floor(q/2.4)+floor(z/2.4)*31,1802) if n>.93 then return mul(col,.66) end if z<64 and hash(floor(x/5),floor(q/5)+floor(z/6)*17,1803)>.83 then return mix(col,0x5f7a44,.5) end end)
  end
  big('dwarfking',function(s) king(s) end)
  big('dwarffallen',function(s)
    king(s,true)
    -- The head lies on its side with the beard in the grass. A bird could sit on the helmet.
    local x,y=3.7*U,-1.2*U
    egg(s,x,y,13,13,13,12.4,stoneB) egg(s,x-5,y+6,16,14,13,11,stoneC)
    for i=0,15 do local a=i/15*pi*2 ball(s,x-1+cos(a)*3,y+3+cos(a)*13.4,14+sin(a)*13.4,1.9,i%2==0 and DIM or GOLD) end
    for i=-3,3 do for j=0,7 do local u=j/7 ball(s,x+11+u*13,y-3+i*3.4,8+sin(u*3)*5-u*5,3-u*1.2,j%2==0 and 0x8f8790 or 0x7a727e) end end
    egg(s,x+12,y-2,14,3,3,3.2,0x9a9098) for e=-1,1,2 do box(s,x+10.4,y-1+e*5,18,3,3.6,2.4,0x241c28) end
    for i=0,4 do limb(s,x-6,y-9,18+i,x-10-i,y-17-i*2,25+i*4,2,.7,stoneB) end
    for i=1,14 do local a=i*2.4 egg(s,2.6*U+cos(a)*(14+i*1.5),-1.8*U+sin(a)*12,2,4+hash(i,1,1811)*3,3.6,2.8,i%2==0 and stoneA or stoneC) end
    limb(s,1.3*U,-2.9*U,4,3.6*U,-2.6*U,5,2.2,2,0x8a6a4a)
    skin(s,function(p,q,z,col) if hash(floor(p/4),floor(q/4)+floor(z/5)*17,1812)>.78 then return mix(col,0x5f7a44,.55) end end)
  end)
  -- A gate of plain red wood: two posts, two beams and a rope of straw. It has no sign and no writing.
  local function redgate(s,ax,ay)
    local function at(u) return .5*U+ax*u,-.5*U-ay*u end
    local far=3*U
    for _,u in ipairs{0,far} do
      local x,y=at(u)
      for i=0,5 do local a=i*pi/3 egg(s,x+cos(a)*3.6,y+sin(a)*3.6,1.4,3,3,2.4,i%2==0 and 0x8a8690 or 0x6c6874) end
      limb(s,x,y,2,x,y,62,3.4,2.9,red) limb(s,x,y,2,x,y,8,3.8,3.6,0x2e2226)
      egg(s,x,y,62,3.6,3.6,1,red2)
    end
    local x0,y0=at(-6) local x1,y1=at(far+6)
    limb(s,x0,y0,50,x1,y1,50,2.3,2.3,red) limb(s,x0+ax*-1,y0,50,x0,y0,50,2.4,2.4,red2)
    -- The upper beam bends up at both ends.
    for i=0,11 do
      local u0,u1=-13+(far+26)*i/12,-13+(far+26)*(i+1)/12
      local function z(u) return 63.4+((u-far/2)/(far/2+13))^2*5.4 end
      local p,q=at(u0) local v,w=at(u1)
      limb(s,p,q,z(u0),v,w,z(u1),3,3,red) limb(s,p,q,z(u0)+3.4,v,w,z(u1)+3.4,2.4,2.4,0x3a2a2e)
    end
    local mx,my=at(far/2) limb(s,mx,my,50,mx,my,62,1.7,1.7,red2)
    -- Plain wood: pegs hold the beams, and a hook of iron hangs in the middle.
    for _,u in ipairs{0,far} do local x,y=at(u) ball(s,x+2.6,y-2.6,50,.9,0x2e2226) ball(s,x+2.4,y-2.4,56,.8,0x2e2226) end
    limb(s,mx,my,48,mx,my,44.6,.5,.5,0x3a3440) limb(s,mx,my,44.6,mx+1.4,my-1.4,43.6,.5,.4,0x3a3440)
  end
  big('redgate_x',function(s) redgate(s,0,1) end) big('redgate_y',function(s) redgate(s,1,0) end)
  -- The shrine: a small house on posts, as high as a man, with a roof of straw and a lamp behind its door.
  big('shrine',function(s)
    local c,d=U,-U
    box(s,c,d,2,38,38,4,0x7c7884) box(s,c,d,4.6,34,34,2,0x96929c)
    for a=-1,1,2 do for b=-1,1,2 do limb(s,c+a*12,d+b*12,5,c+a*12,d+b*12,36,1.8,1.6,wood) end end
    box(s,c,d,11,30,30,2,wood2) box(s,c-1,d+1,23,23,23,22,0xb0875a)
    for i=-2,2 do limb(s,c+11.4,d+i*4.8,12.4,c+11.4,d+i*4.8,34,.7,.7,dark) limb(s,c+i*4.8,d-11.4,12.4,c+i*4.8,d-11.4,34,.7,.7,dark) end
    -- The door stands open to the lower left, and the lamp burns inside.
    box(s,c,d-10.8,21,11,2,17,0x2a1c1e) box(s,c,d-11.4,18,5.4,2,8,0xffd890,0,true) limb(s,c-3,d-12.4,13.6,c-3,d-12.4,22,.5,.5,dark) limb(s,c+3,d-12.4,13.6,c+3,d-12.4,22,.5,.5,dark)
    for j=0,10 do local u=j/10 local w,z=24*(1-u)+1.4,35+u*19+sin(u*pi)*-2 for i=-7,7 do local v=i/7 limb(s,c-w,d+v*(18+(1-u)*2),z,c+w,d+v*(18+(1-u)*2),z,1.6,1.6,hash(i+9,j,1821)>.5 and 0xb89a5e or 0x9a7c48) end end
    limb(s,c,d-21,54.6,c,d+21,54.6,2.4,2.4,0x7a5c34) for i=-1,1 do limb(s,c-4,d+i*13,52,c+4,d+i*13,58.6,1.4,1.2,wood) limb(s,c+4,d+i*13,52,c-4,d+i*13,58.6,1.4,1.2,wood) end
    for i=0,3 do limb(s,c-7+i*4.6,d-20,2,c-7+i*4.6,d-20,2,2.2,2.2,i%2==0 and 0xe8e0d4 or 0xd0a890) end
  end)
  -- The bell of the village hangs in a frame of two posts.
  big('bellpost',function(s)
    local c,d=.5*U,-.5*U
    for e=-1,1,2 do limb(s,c,d+e*10,0,c,d+e*8,46,2,1.7,wood) limb(s,c+6,d+e*10,0,c,d+e*9,20,1.2,1,dark) limb(s,c-6,d+e*10,0,c,d+e*9,20,1.2,1,dark) end
    limb(s,c,d-13,46,c,d+13,46,2.1,2.1,wood2)
    for j=0,8 do local u=j/8 for e=-1,1,2 do limb(s,c+e*(12*(1-u)+1),d-14,47+u*8,c+e*(12*(1-u)+1),d+14,47+u*8,1.5,1.5,j%2==0 and 0xb89a5e or 0x9a7c48) end end
    limb(s,c,d,44,c,d,41,1,1,rope)
    for i=0,9 do local u=i/9 egg(s,c,d,40-u*14,3.4+u*u*3.4+u*1.4,3.4+u*u*3.4+u*1.4,1.4,i==8 and 0xe0b860 or 0x5f8a72) end
    limb(s,c,d,30,c,d,24,.7,1.3,dark) limb(s,c,d,24,c+1,d-2,12,.35,.35,rope)
  end)
  -- A boat on trestles with its keel up, and oars beside it.
  big('dryboat',function(s)
    local y=-.5*U
    for _,x in ipairs{.7*U,3.2*U} do for e=-1,1,2 do limb(s,x-4,y+e*9,0,x,y+e*7,10,1.2,1.1,dark) limb(s,x+4,y+e*9,0,x,y+e*7,10,1.2,1.1,dark) end limb(s,x,y-10,10,x,y+10,10,1.3,1.3,wood) end
    -- Seven long planks on each side run from stem to stem, and each one lies over the next one below.
    local N=22
    local function hull(u,j)
      local v=min(1,max(0,u))
      local w=(1-(2*v-1)^4)^.8*11
      local a=j/7*1.5
      return .05*U+v*3.9*U,y+sin(a)*w,9.5+cos(a)*(3+w*.86)+(2*v-1)^4*2.2
    end
    for e=-1,1,2 do for j=0,6 do
      local tone=j==6 and red or ({0x8f6a48,0x7f5c3c,0x997450,0x86623f,0x93704a,0x7a583a})[j+1]
      for i=0,N-1 do
        local u,v=i/N,(i+1)/N
        local ax,ay,az=hull(u,e*j) local bx,by,bz=hull(v,e*j) local cx,cy,cz=hull(v,e*(j+1.06)) local dx,dy,dz=hull(u,e*(j+1.06))
        tri(s,{ax,ay,az},{bx,by,bz},{cx,cy,cz},tone) tri(s,{ax,ay,az},{cx,cy,cz},{dx,dy,dz},tone)
        -- The lower edge of each plank throws a thin shadow.
        limb(s,dx,dy+e*.25,dz,cx,cy+e*.25,cz,.3,.3,0x3a261c)
        if (i+j)%5==2 and j<6 then ball(s,(ax+cx)/2,(ay+cy)/2+e*.3,(az+cz)/2+.3,.45,0x4a3a34) end
      end
    end end
    -- The keel, and the two stems.
    for i=0,N-1 do local ax,ay,az=hull(i/N,0) local bx,by,bz=hull((i+1)/N,0) limb(s,ax,ay,az+.9,bx,by,bz+.9,1.1,1.1,dark) end
    for _,u in ipairs{0,1} do local x,_,z=hull(u,0) limb(s,x,y,z+1,x+(u*2-1)*2.4,y,z-9,1.3,1,dark) end
    limb(s,.2*U,y-13,1.4,3.2*U,y-14,1.4,.8,.8,wood2) egg(s,3.5*U,y-14,1.4,7,2.4,.8,wood2)
  end)
  -- The gate of the Quiet Valley. A long rope with eight knots holds it.
  big('valegate',function(s)
    local x=.5*U
    for j=0,8 do local y=-(.2+j*.45)*U limb(s,x,y,0,x,y,34+hash(j,1,1831)*5,3.6,3.1,j%2==0 and 0x7d5a3c or 0x8c6844) tri(s,{x,y-3,36},{x,y+3,36},{x,y,43},0x6b4a30) end
    for _,z in ipairs{10,27} do limb(s,x+3.6,0,z,x+3.6,-4*U,z,1.7,1.7,dark) end
    for _,y in ipairs{0,-4*U} do limb(s,x,y,0,x,y,50,4.6,4,red) limb(s,x,y,0,x,y,8,5,4.8,0x2e2226) egg(s,x,y,51,5,5,1.6,red2) end
    for i=0,23 do local u=i/24 local v=(i+1)/24 local function z(p) return 23-sin(p*pi)*7 end limb(s,x+6,-u*4*U,z(u),x+6,-v*4*U,z(v),1.6,1.6,i%2==0 and 0xe0c888 or 0xc4a864) end
    for i=1,8 do local u=(i-.5)/8 local z=23-sin(u*pi)*7 ball(s,x+6.8,-u*4*U,z,3.1,0xf0dcA0) limb(s,x+7,-u*4*U,z-2,x+7,-u*4*U-1,z-8,.7,1.2,0xe0c888) end
  end)
  -- The great scale of the dwarfs. Without its weight, one bowl hangs low.
  for f=1,2 do big('greatscale',function(s,frame)
    local y=-.5*U
    local c=1.5*U
    box(s,c,y,2.4,30,17,5,stoneA) box(s,c,y,6,24,13,3,DIM) limb(s,c,y,7,c,y,58,3,2.4,0x8a6a3a) for z=14,54,10 do egg(s,c,y,z,3.6,3.6,1.3,GOLD) end
    ball(s,c,y,60,4,GOLD) limb(s,c,y,62,c,y,70,1.6,.5,LIT)
    local t=frame==1 and 9 or 0
    limb(s,c-1.2*U,y,57+t*.7,c+1.2*U,y,57-t*.7,1.9,1.9,GOLD)
    for e=-1,1,2 do
      local x,z=c+e*1.2*U,57-e*t*.7
      local low=z-34
      for i=0,2 do local a=i*2.094+.5 limb(s,x,y,z,x+cos(a)*8.6,y+sin(a)*8.6,low+1,.35,.35,0x9aa0b0) end
      for i=0,3 do egg(s,x,y,low-i*.9,9.6-i*1.6,9.6-i*1.6,.9,i==0 and GOLD or DIM) end
      if e>0 then coins(s,x,y,7,7,4+low,34,3,1.2) for i=0,4 do egg(s,x,y,low+i*.8,7.4-i*1.2,7.4-i*1.2,.9,0xb8832c) end
      elseif frame==2 then for z2=0,8 do egg(s,x,y,low+1+z2,5.2,5.2,.8,z2%8==0 and 0xf0cc78 or 0xb8842e) end end
    end
  end,f) end
  -- The heap of the hoard, as high as 2 men, with a chair of a king that nobody uses.
  big('goldpile',function(s)
    local c,d=1.9*U,-1.9*U
    for i=0,9 do local u=i/9 egg(s,c-u*8,d+u*8,u*24,42*(1-u*.8),42*(1-u*.8),8,i%2==0 and 0xa8762a or 0xb8842e) end
    -- The coins follow the slope of the heap.
    for i=1,560 do
      local a,r=i*2.39996,sqrt((i-.5)/560)
      local u=1-r
      local h=34*u^.85+1
      local x,y=c-u*8+cos(a)*r*43,d+u*8+sin(a)*r*43
      local q=hash(i,3,1841)
      egg(s,x,y,h,1.9,1.9,.75,q>.84 and LIT or q>.34 and GOLD or q>.1 and 0xc88f2e or DIM)
    end
    -- Shields, swords, cups and stones.
    for i,q in ipairs{{26,-14,9},{-4,-34,11},{16,12,17}} do for z=0,2 do egg(s,c+q[1],d+q[2],q[3]+z,8.4-z*2,8.4-z*2,1.4,({0x8a2f38,GOLD,0x35607a})[(i+z)%3+1]) end ball(s,c+q[1],d+q[2],q[3]+3,2,LIT) end
    for i,q in ipairs{{-10,-20,22,-14,-24},{8,-4,30,10,-2},{30,-28,6,36,-34}} do limb(s,c+q[1],d+q[2],q[3]-6,c+q[4],d+q[5],q[3]+17,1.2,.9,0xc4ccda) box(s,c+q[4],d+q[5],q[3]+11,8,2,1.8,GOLD,.6) end
    cup(s,c+12,d-26,12,GOLD) cup(s,c+31,d-2,8,0xd8dce8) cup(s,c-22,d-30,6,GOLD)
    for i=1,26 do local a,r=i*2.4+1,sqrt(i/26)*36 local u=1-r/43 ball(s,c-u*8+cos(a)*r,d+u*8+sin(a)*r,34*u^.85+2.6,1.5,({0xd8304a,0x46b0e0,0x3aa86a,0xc070e0})[i%4+1],i%5==0) end
    -- The chair.
    local x,y,z=c-9,d+8,-12
    box(s,x,y,38+z,17,17,5,0x4a424e) box(s,x-7,y,52+z,3.4,17,26,0x5e5460) box(s,x-5.6,y,52+z,1.2,12,20,0x8a2f38) for e=-1,1,2 do box(s,x+1,y+e*8,44+z,14,3,3,GOLD) limb(s,x-7,y+e*7.4,64+z,x-7,y+e*7.4,71+z,1.8,.6,GOLD) end box(s,x+.6,y,41+z,13,12,2,0x8a2f38)
    for i=0,40 do local a=i*2.4 local r=9+hash(i,5,1842)*4 egg(s,x+cos(a)*r,y+sin(a)*r,24.6+hash(i,6,1842)*1.6,1.9,1.9,.75,i%4==0 and LIT or GOLD) end
  end)
  big('railstop',function(s)
    local c,d=.5*U,-.5*U
    for e=-1,1,2 do limb(s,c+5,d+e*6,0,c-1,d+e*6,15,1.9,1.7,wood) limb(s,c-3,d+e*6,0,c-2,d+e*6,15,1.7,1.7,dark) end
    box(s,c-3,d,13,5,19,6,0x8a6240) for e=-1,1 do box(s,c-3,d+e*7,13,5.6,1.8,6.8,0x8a90a2) end egg(s,c-6,d,13,2.4,5,4,0xb89a5e)
  end)
  for f=1,2 do big('lever',function(s,frame)
    local c,d=.5*U,-.5*U
    box(s,c,d,3,13,10,6,0x6a7082) box(s,c,d,6.4,10,3,2,0x2a2430)
    local t=frame==1 and -6 or 6
    limb(s,c,d,6,c+t,d,24,1.2,1,0xa8b0c2) ball(s,c+t*1.05,d,25.4,2.7,frame==1 and red3 or GOLD)
    for e=-1,1,2 do ball(s,c+e*5,d-5,4,.9,LIT) end
  end,f) end
  -- A stone with three hollows. It is empty inside.
  big('knockstone',function(s)
    local c,d=.5*U,-.5*U
    for i=0,40 do local a,u=i*2.4,i/40 egg(s,c+cos(a)*(12-u*8),d+sin(a)*(10-u*6),4+u*27,7-u*2.4,6.4-u*2,6,mix(0x5f6466,0x8d9290,hash(i,1,1851))) end
    for i=0,2 do egg(s,c+1.4-i*.5,d-15.6+i*2.7,10+i*8.4,3.1,1.6,3.1,0x211f28) egg(s,c+1.4-i*.5,d-16.4+i*2.7,9.2+i*8.4,2,1.2,1.7,0x3c3842) end
    for i=1,20 do local a=i*2.4 ball(s,c+cos(a)*11,d+sin(a)*9,2+hash(i,1,1852)*5,2.2,i%2==0 and 0x56783c or 0x6d8c48) end
    skin(s,function(x,y,z,col) if z>22 and hash(floor(x/3),floor(y/3)+floor(z/3)*9,1853)>.6 then return mix(col,0x6d8c48,.55) end end)
  end)
  -- The trench that thieves dug across the way of the wyrm. It is a hole in the floor, so its far walls show.
  do
    local b=B.pit
    local s=S.new(b.w*2,b.h*2,b.left*2,b.up*2) s.density=2
    local DEEP=22                              -- The depth of the trench in fine pixels.
    for y=0,s.h-1 do for x=0,s.w-1 do
      local sx,sy=x+.5-s.ox,y+.5-s.oy
      local function tile(p,q) return (p/32+q/16)/2,(q/16-p/32)/2 end
      local u,v=tile(sx,sy)
      local rag=(hash(floor(v*7),1,1861)-.5)*.16
      local function inside(p,q) return p>.16+rag and p<1.84+rag and q>.12 and q<4.88 end
      if inside(u,v) then
        local n=hash(x,y,1862)
        -- The bottom lies deeper, so its picture moves down.
        local a,c=tile(sx,sy-DEEP)
        local col
        if inside(a,c) then
          col=mix(0x2a211f,0x43352d,hash(floor(a*9),floor(c*9),1863)*.6+n*.4)
          if (a*3+hash(floor(c*5),2,1864))%1<.08 then col=0x5a4634 end
        else
          -- How far the wall reaches below the edge.
          local h=0 for q=1,DEEP do local p,r=tile(sx,sy-q) if not inside(p,r) then h=q break end end
          local left=select(1,tile(sx,sy-h))<=.2+rag
          col=mul(left and 0x7a6048 or 0x5c4838,(1.08-h/DEEP*.75)*(.82+n*.3))
          if floor(h/5)~=floor((h-1)/5) then col=mul(col,.72) end
        end
        put(s,x,y,col)
      elseif u>.0+rag and u<2+rag and v>0 and v<5 then
        put(s,x,y,mul(hash(x,y,1865)>.5 and 0x6b5442 or 0x574334,(u<.2 or v<.2) and 1.1 or .8))
      end
    end end
    keep('pit_1',s)
  end

  -- A closed tile below a large picture. The pack southland has it too.
  if require('more.hoard').blocker then local s=S.new(2,2,1,1) s.density=2 put(s,0,0,0x000000,1) keep('blocker',s,true) end

  -- Icons ----------------------------------------------------------------------------
  local function hoop(s,r,z,w,c1,c2,n) for i=0,n-1 do local a,b=i/n*2*pi,(i+1)/n*2*pi limb(s,0,cos(a)*r,sin(a)*r+z,0,cos(b)*r,sin(b)*r+z,w,w,i%2==0 and c1 or c2) end end
  icon('hoard_band',function(s) S.face(s,math.rad(28)) hoop(s,5.4,-.6,1.7,GOLD,0xc88f2e,18) for i=0,5 do local a=i*1.047+.3 dot(s,1.6,cos(a)*5.4,sin(a)*5.4-.6,0x5a3a18,3,2,2) end end)
  icon('last_ring',function(s) S.face(s,math.rad(28)) for i=0,25 do local u=i/25 local a=u*2*pi*1.12-1.2 local w=1.9-u*1.2 limb(s,u*1.6,cos(a)*5.2,sin(a)*5.2-1,u*1.7,cos(a+.24)*5.2,sin(a+.24)*5.2-1,w,w,i%3==0 and 0xfff0a8 or GOLD) end ball(s,1.6,1.9,-6.2,2.3,GOLD) ball(s,3.4,1.2,-6.6,.8,0x7aff6a,true) ball(s,3.2,2.9,-5.4,.6,0x7aff6a,true) egg(s,1,0,4.6,2.2,2.6,2.2,0x3ac85a,true) end)
  icon('red_plate',function(s) S.face(s,math.rad(20)) for j=-3,3 do for i=0,6 do local a=i/6*pi egg(s,j*.3,cos(a)*7,sin(a)*4.4+j*1.3-1,1.4,1.5,1.4,j==0 and 0xf08a4a or (i+j)%2==0 and 0xc8401c or 0xa83218) end end end)
  icon('wyrm_blood',function(s) ball(s,0,0,-2,4.8,0x2f8a4a) ball(s,1.6,-1,-1.2,2.4,0x7aff8a,true) limb(s,0,0,1.6,0,0,5,1.6,1.6,0xc8d8c4) limb(s,0,0,5,0,0,6.8,1.8,1.6,0xa87448) egg(s,0,0,3,2,2,.6,GOLD) end)
  icon('gate_charm',function(s) S.face(s,0) for d=-1,1,2 do limb(s,0,d*4.4,-6.6,0,d*4,4.4,1.1,1,red) end limb(s,0,-6,2.2,0,6,2.2,.9,.9,red) for i=-4,3 do limb(s,.4,i*1.8,5.2+i*i*.1,.4,(i+1)*1.8,5.2+(i+1)*(i+1)*.1,1.2,1.2,red3) end ball(s,.6,0,-1.6,2,0xffd890,true) end)
  icon('moon_pearl',function(s) ball(s,0,0,-.4,5.2,0xe8ecff) ball(s,1.8,-1.2,1.4,1.7,0xffffff,true) egg(s,-1,0,-5,6.4,6.6,1.8,0xb09ac0) end)
  icon('oil_rag',function(s) S.face(s,math.rad(24)) for i=0,4 do limb(s,.6,-5+i*2.3,-3.4+(i%2)*1.6,.2,-3.4+i*2.1,3.8-(i%2)*1.4,1.9,1.6,i%2==0 and 0xc8a878 or 0xa8845a) end egg(s,1.8,1.2,-.6,1.2,2.8,2.4,0x5a3c2c) ball(s,2.6,.6,.4,.9,0xf0b850,true) limb(s,0,5,3,0,7,6,.9,.5,0xc8a878) end)
  icon('dried_fish',function(s) S.face(s,0) limb(s,0,-5,0,0,4,0,2.8,1.4,0xb89a74) limb(s,0,4,0,0,7.4,2.4,1,.5,0x8a6e50) limb(s,0,4,0,0,7.4,-2.4,1,.5,0x8a6e50) ball(s,2,-5.4,.6,.8,0x2a2028) for i=0,3 do limb(s,2.2,-2+i*1.7,1.8,2.2,-1.4+i*1.7,-1.8,.4,.4,0x8a6e50) end end)
end
