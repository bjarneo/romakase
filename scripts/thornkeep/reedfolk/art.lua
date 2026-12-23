-- The pictures of the village of the Ashkai. The model axes follow the tile grid, and one tile is 22.6 units:
-- x goes to the lower right of the screen, y to the upper right, and z up.
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local CE,SE=cos(math.rad(30)),sin(math.rad(30))
return function(k)
  local S,keep,put,hash,mix,mul,icon=k.S,k.keep,k.put,k.hash,k.mix,k.mul,k.icon
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local ISO=math.rad(315)
  local wood,wood2,dark=0x7d5735,0xa07548,0x4c3524
  local rope,reed,reed2,reed3=0xcdb078,0xb89a50,0x94803c,0xd8bc6c
  local white,ochre,blue,shell=0xf4ecd8,0xd08a2c,0x2f7ab8,0xf0dcc0
  local clay,clay2=0xa8623c,0xc47c4c
  local function fine(name,w,h,fn,o) o=o or {} o.density=2 return k.thing(name,w,h,fn,o) end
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
  local function worn(s,seed) skin(s,function(_,_,_,c,px,py) return mul(c,.84+.28*hash(px,py,seed or 41)) end) end
  -- A string of shells between two points. It hangs through by sag.
  local function shells(s,x0,y0,z0,x1,y1,z1,sag,n)
    for i=0,n do local u=i/n local z=z0+(z1-z0)*u-sag*4*u*(1-u) ball(s,x0+(x1-x0)*u,y0+(y1-y0)*u,z,i%2==0 and 1.05 or .7,i%3==0 and blue or shell) end
  end
  local function lash(s,x,y,z,r) for i=0,1 do egg(s,x,y,z+i*1.5,r,r,.9,i==0 and rope or 0xa88a54) end end

  -- Carved posts ------------------------------------------------------------------------------
  -- Each one is a trunk with three animals of the mire above each other, in white, ochre and blue.
  for v=1,3 do fine('carvedpost_'..v,46,112,function(s)
    for i=0,6 do local a=i*2.4 egg(s,cos(a)*5.4,sin(a)*5.4,.8,2.6,2.2,1.5,i%2==0 and 0x6f7a52 or 0x5a5048) end
    limb(s,0,0,0,0,0,58,4.4,3.8,wood)
    for i=0,4 do lash(s,0,0,({3,19,37,53,55})[i+1],4.7) end
    -- Front of the post: both sides that the player sees.
    local function face(z,r,c,eye,mouth)
      egg(s,0,0,z,r,r,r*.95,c)
      for _,d in ipairs{{1,0},{0,-1}} do
        local x,y=d[1],d[2]
        for e=-1,1,2 do local ex,ey=x*r*.82+(y~=0 and e*r*.45 or 0),y*r*.82+(x~=0 and e*r*.45 or 0) ball(s,ex,ey,z+1.4,1.7,white) ball(s,ex+x*1.1,ey+y*1.1,z+1.4,.8,0x1a1026) end
        if mouth then mouth(x,y,z,r) end
      end
    end
    local function beak(x,y,z,r) limb(s,x*r*.8,y*r*.8,z-1,x*(r+7),y*(r+7),z-3.4,1.5,.4,ochre) end
    local function jaw(x,y,z,r) for i=-2,2 do local a,b=x*r*.98+(y~=0 and i*1.4 or 0),y*r*.98+(x~=0 and i*1.4 or 0) limb(s,a,b,z-1.4,a+x*.5,b+y*.5,z-3.2,.6,.2,white) end end
    local function lips(x,y,z,r) limb(s,x*r*.95-y*2.2,y*r*.95-x*2.2,z-2.4,x*r*.95+y*2.2,y*r*.95+x*2.2,z-2.4,.8,.8,0x7a2c24) end
    local l=({{{12,6,blue,jaw},{29,6,ochre,lips},{46,5.4,white,beak}},{{12,6,ochre,lips},{29,6,white,beak},{46,5.6,0x4f8a6a,jaw}},{{12,6,white,lips},{29,6,0x4f8a6a,jaw},{46,5.6,blue,beak}}})[v]
    for _,q in ipairs(l) do face(q[1],q[2],q[3],nil,q[4]) end
    -- Rings of paint between the faces.
    for _,z in ipairs{20.4,37.6} do for i=0,9 do local a=i*pi/5 dot(s,cos(a)*4.6,sin(a)*4.6,z+2,i%2==0 and white or blue,2,2,2) end end
    -- The top: wings, antlers of root wood, or a moon.
    if v==1 then for d=-1,1,2 do for i=0,3 do limb(s,d*2,-d*2,50-i*2,d*(9-i),-d*(9-i),58-i*4.4,1.5,.7,i%2==0 and white or blue) end end
    elseif v==2 then for d=-1,1,2 do limb(s,d*1.6,-d*1.6,51,d*6,-d*6,60,1.4,1,0xdcc496) limb(s,d*6,-d*6,60,d*6,-d*6,69,1,.4,0xdcc496) limb(s,d*6,-d*6,60,d*11,-d*11,64,.9,.3,0xdcc496) limb(s,d*3.4,-d*3.4,56,d*1.6,-d*1.6,64,.8,.3,0xdcc496) end
    else for i=0,10 do local a=-.5+i/10*(pi+1) limb(s,cos(a)*5.6,-cos(a)*5.6,60-sin(a)*5.6,cos(a+.3)*5.6,-cos(a+.3)*5.6,60-sin(a+.3)*5.6,1.5,1.5,white) end ball(s,0,0,61,2,ochre) end
    shells(s,4.4,-1,40,1,-4.4,40,3,7)
    worn(s)
  end,{foot=8}) end

  -- Drums ------------------------------------------------------------------------------------
  for v=1,2 do fine('reeddrum_'..v,46,44,function(s)
    local function drum(x,y,r,h,c)
      for i=0,6 do egg(s,x,y,1.4+i*h/7,r*(.86+.18*sin(i/6*pi)),r*(.86+.18*sin(i/6*pi)),h/9,c) end
      egg(s,x,y,h+.6,r,r,1.1,0xe8d8b4) egg(s,x,y,h+1.3,r*.86,r*.86,.6,0xf4ead0)
      for i=0,9 do local a=i*pi/5 local b=a+pi/5 limb(s,x+cos(a)*r,y+sin(a)*r,h,x+cos(b)*r*1.02,y+sin(b)*r*1.02,h*.3,.35,.35,rope) limb(s,x+cos(b)*r,y+sin(b)*r,h,x+cos(a)*r*1.02,y+sin(a)*r*1.02,h*.3,.35,.35,rope) end
      for i=0,11 do local a=i*pi/6 dot(s,x+cos(a)*r*.98,y+sin(a)*r*.98,h*.62,i%3==0 and ochre or i%3==1 and white or blue,2,2,2) end
    end
    if v==1 then drum(-3,3,8.6,13,0x7a4a2c) drum(8,-5,5.4,9,0x5f7a4a)
    else drum(0,0,9.4,11,0x5a3a26) limb(s,-3,-4,13.6,6,-8,13.4,.7,.7,wood2) ball(s,6,-8,13.4,1.6,shell) limb(s,2,3,13.6,8,1,13.4,.7,.7,wood2) ball(s,8,1,13.4,1.6,shell) end
    worn(s)
  end,{foot=11}) end

  -- A rack where fish dry in the wind. ------------------------------------------------------------
  for v=1,2 do fine('fishrack_'..v,56,58,function(s)
    for d=-1,1,2 do limb(s,-5,d*12,0,0,d*12,31,1.2,1,wood) limb(s,5,d*12,0,0,d*12,31,1.2,1,wood) lash(s,0,d*12,28,1.9) end
    for r=0,1 do
      local z,x=r==0 and 29 or 18,r==0 and 0 or 2.6
      limb(s,x,-14,z,x,14,z,.9,.9,wood2)
      if r==1 then limb(s,-x,-14,z,-x,14,z,.8,.8,wood2) end
      for i=-3,3 do
        local y=i*3.5+(r==1 and 1.2 or 0)
        if hash(i+4,r,v+901)>.14 and abs(y)<12 then
          local c=({0xc8a070,0xb88858,0xd8b888})[(i+r*2+v)%3+1]
          limb(s,x+.6,y,z,x+.6,y,z-2,.35,.35,rope) limb(s,x+.7,y,z-2,x+1,y,z-7.4,.9,1.5,c) limb(s,x+1,y,z-7.4,x+.9,y,z-10,1.2,.4,c)
          tri(s,{x+1,y-1.4,z-11.6},{x+1,y+1.4,z-11.6},{x+1,y,z-9.4},mul(c,.8),.4) dot(s,x+1.6,y-.4,z-3.4,0x2a1a1a,1,1,1.6)
        end
      end
    end
    if v==2 then egg(s,8,-3,1.6,4,4,1.8,0xa87848) for i=0,5 do local a=i*2.4 egg(s,8+cos(a)*1.8,-3+sin(a)*1.8,3,1.7,.9,.8,0xc8b098) end end
    worn(s)
  end,{foot=12}) end

  -- The pot of the feast, on three stones above a fire. The three pictures show how full it is. -------------
  for n=0,2 do fine(({[0]='feastpot','feastpot_half','feastpot_full'})[n],56,60,function(s)
    for i=0,8 do local a=i*pi/4.5 egg(s,cos(a)*9.6,sin(a)*9.6,1.4,2.6,2.4,2,i%2==0 and 0x7a7478 or 0x5e5a62) end
    for i=0,4 do local a=i*1.257+.3 limb(s,cos(a)*8,sin(a)*8,1.4,cos(a)*1,sin(a)*1,3.4,1.2,.9,i%2==0 and 0x4a2c20 or 0x6a4028) end
    for i=0,8 do local a=i*2.4 local r=sqrt(i)*2 limb(s,cos(a)*r,sin(a)*r,2,cos(a)*r*.6,sin(a)*r*.6,6+i%3*2,1.5,.3,i%2==0 and 0xffb03a or 0xff7a28,true) end
    local z=10
    for i=0,8 do local u=i/8 local r=8.6+sin(u*2.7)*3.2 egg(s,0,0,z+u*12,r,r,1.6,i==2 and white or i==4 and ochre or i==5 and blue or clay) end
    egg(s,0,0,z+13.4,10.6,10.6,1.5,clay2) egg(s,0,0,z+14.2,9.2,9.2,1,n==0 and 0x2c1a18 or n==1 and 0x8a4a24 or 0xd8843a)
    if n>0 then for i=0,n==1 and 4 or 10 do local a=i*2.4 local r=sqrt(i)*2.5 egg(s,cos(a)*r,sin(a)*r,z+14.8+(n==2 and .5 or 0),1.5,1.2,.9,({0xe8c070,0xb8d070,0xd85a3a,0xf0e0c0})[i%4+1]) end end
    for d=-1,1,2 do for i=0,4 do local a=i/4*pi limb(s,d*11,cos(a)*2,z+9+sin(a)*2.4,d*12.4,cos(a+.5)*2,z+9+sin(a+.5)*2.4,.8,.8,clay2) end end
    limb(s,3,3,z+14,9,9,z+27,.8,.8,wood2) if n==2 then for i=0,3 do ball(s,-3+i*1.7,2-i,z+18+i*2.4,1.3-i*.16,0xe8e0e0) end end
    worn(s)
  end,{foot=13}) end

  -- Masks on a rack. Dorro shows here what he carves. ------------------------------------------------------
  fine('maskrack',60,64,function(s)
    for d=-1,1,2 do limb(s,0,d*13,0,0,d*13,34,1.4,1.2,wood) limb(s,-5,d*13,0,0,d*13,14,1,.9,dark) end
    limb(s,0,-15,33,0,15,33,1.1,1.1,wood2) limb(s,0,-14,17,0,14,17,1,1,wood2)
    local function mask(y,z,c,fn) egg(s,1.8,y,z,1.8,3.6,4.8,c) for d=-1,1,2 do dot(s,3.8,y+d*1.4,z+1.2,0x1a1026,2,2,2) end fn(y,z) end
    mask(-8,27,white,function(y,z) limb(s,3.4,y,z,9,y,z-3,1.1,.3,ochre) for i=-1,1 do limb(s,1,y+i*1.4,z+4,-.6,y+i*3.2,z+9,.7,.3,blue) end end)
    mask(0,26.6,0xdcc496,function(y,z) for d=-1,1,2 do limb(s,1,y+d*1.6,z+4,1,y+d*4,z+9,.8,.6,0xdcc496) limb(s,1,y+d*4,z+9,1,y+d*3,z+13,.6,.25,0xdcc496) end limb(s,3.4,y-1.4,z-2,3.4,y+1.4,z-2,.5,.5,0x7a2c24) end)
    mask(8,27,0x5fa07a,function(y,z) egg(s,3,y,z-1.6,1.6,3.8,1.4,0x4a8a68) for d=-1,1,2 do ball(s,2.4,y+d*2.4,z+3.8,1.5,ochre) end for i=-1,1 do limb(s,4.4,y+i*1.6,z-2,4.4,y+i*1.6,z-4,.5,.2,white) end end)
    mask(-4,12,ochre,function(y,z) for i=0,2 do limb(s,3.4,y-2+i*2,z-1,3.4,y-1.6+i*1.6,z-3.6,.4,.4,white) end end)
    mask(5,12,blue,function(y,z) for i=0,6 do local a=i/6*pi dot(s,2.6,y+cos(a)*3,z+sin(a)*4,white,2,2,2) end end)
    shells(s,1,-13,31,1,13,31,3.4,15)
    worn(s)
  end,{foot=13})

  -- Bowls with white, ochre and blue paint on a mat, and a bundle of reed brushes. -----------------------------
  fine('paintbowls',44,30,function(s)
    for i=-4,4 do box(s,i*2.2,0,.5,2,18,.8,i%2==0 and reed or reed2) end
    for i,c in ipairs{white,ochre,blue} do local a=i*2.1 local x,y=cos(a)*4.6,sin(a)*4.8 egg(s,x,y,2,3.6,3.6,1.8,clay) egg(s,x,y,3.4,3.1,3.1,.8,mul(clay2,1.1)) egg(s,x,y,3.9,2.5,2.5,.6,c,i==3) end
    for i=0,2 do limb(s,5,6-i*1.4,1.6,10,2-i*1.4,2.4,.4,.4,wood2) ball(s,10,2-i*1.4,2.4,.8,({white,ochre,blue})[i+1]) end
    worn(s)
  end,{foot=11})

  -- A boat on trestles that is not ready. One side still shows its ribs. --------------------------------------
  fine('reedskiff',96,60,function(s)
    for d=-1,1,2 do limb(s,d*9,-7,0,d*9,0,8,1.2,1,wood) limb(s,d*9,7,0,d*9,0,8,1.2,1,wood) limb(s,d*9,-6,6,d*9,6,6,1,1,dark) end
    local n=30
    for i=0,n do
      local u=i/n*2-1
      local w=6.6*sqrt(max(0,1-u*u*.94))
      local up=u*u*8
      for j=0,8 do
        local a=pi+j/8*pi
        local open=u>.15 and j>4 and j<8
        if not open or i%4==0 then ball(s,u*27,cos(a)*w,14+up+sin(a)*4.6,1.5,j==0 and white or j==1 and blue or (i+j)%3==0 and reed2 or reed) end
      end
    end
    for e=-1,1,2 do limb(s,e*27,0,20,e*32,0,30,1.6,.7,reed3) lash(s,e*28.6,0,23,1.7) end
    for i=-1,1 do limb(s,i*10,-5.4,15.4,i*10,5.4,15.4,.9,.9,wood2) end
    limb(s,16,12,0,21,8,2,.8,.8,wood2) box(s,23,7,3,5,2,3,0x7a7a84,.5)
    worn(s)
  end,{foot=16})

  -- A post of the race with a long cloth. -----------------------------------------------------------------
  for v=1,2 do fine('racepost_'..v,46,80,function(s)
    limb(s,0,0,-3,0,0,52,1.3,1,wood) lash(s,0,0,12,1.8) lash(s,0,0,44,1.7)
    local c=v==1 and ochre or blue
    for i=0,9 do local u=i/9 local w=(1-u*.6)*5 for j=0,3 do local z=48-j/3*w*1.6-u*3 ball(s,1+u*13,-1-u*13,z+sin(u*7)*1.2,1.5,(i+j)%4==0 and white or c) end end
    egg(s,0,0,53,2.2,2.2,2.4,shell) for i=-1,1 do limb(s,0,0,54,i*3,i*-3,61-abs(i)*1.6,.7,.25,white) end
    worn(s)
  end,{foot=5}) end

  -- A bed of woven reed with a cover. -----------------------------------------------------------------------
  fine('reedmat',56,40,function(s)
    for i=-5,5 do box(s,0,i*1.8,1,23,1.6,1.8,i%2==0 and reed or reed2) end
    egg(s,-8,0,3.6,3,6,2,0xe8dcc0) for i=0,6 do box(s,-3+i*2.2,0,2.6,2.1,17.4,1.4,({ochre,white,blue,white})[i%4+1]) end
    for d=-1,1,2 do for i=-4,4 do limb(s,d*11.6,i*2,1,d*13.4,i*2.1,.4,.4,.2,reed3) end end
    worn(s)
  end,{foot=13})

  -- The hoard of a crocodile's bank: eggs in a heap of reeds. The marsh heron stands far from it. -------------------
  fine('crocnest',48,34,function(s)
    for i=0,40 do local a=i*2.4 local r=sqrt(i/40)*10 limb(s,cos(a)*r,sin(a)*r,1+(1-r/10)*3,cos(a+.9)*(r+2),sin(a+.9)*(r+2),.6+(1-r/10)*3,.6,.4,({reed2,0x6f7a42,0x5a4a34})[i%3+1]) end
    for i=0,4 do local a=i*1.257 egg(s,cos(a)*3,sin(a)*3,5,1.9,1.9,2.4,0xf0e6d0) end
    worn(s)
  end,{foot=11})

  -- A pole with a net and floats that hangs to dry. ----------------------------------------------------------------
  fine('netpole',52,66,function(s)
    for d=-1,1,2 do limb(s,0,d*12,0,0,d*12,38,1.3,1,wood) lash(s,0,d*12,34,1.7) end
    limb(s,0,-14,37,0,14,37,.9,.9,wood2)
    for i=-6,6 do local z=37 for j=0,7 do local sag=(1-(i/6.5)^2)*1 local z2=z-3.4-sag*.4 limb(s,.6+j*.25,i*1.9,z,.6+(j+1)*.25,(i+(j%2==0 and .5 or -.5)*.9)*1.9,z2,.28,.28,j%2==0 and 0x9ab0a8 or 0x7a9490) z=z2 end if i%3==0 then ball(s,2.8,i*1.9,z,1.5,i%2==0 and ochre or shell) end end
    worn(s)
  end,{foot=12})

  -- The story wall ---------------------------------------------------------------------------------------------------
  -- It is 6 tiles long. The pictures tell of the first arch. u runs from 0 to 134 along the wall, and v from 0 to 46 up.
  do
    local B=require('more.southland').big
    local b=B.storywall
    local s=S.new(b.w*2,b.h*2,b.left*2,b.up*2) S.clear(s) S.face(s,ISO)
    s.k,s.density=2,2
    local L=134
    local y0=-13
    for i=0,6 do local x=i*22.2+.6 limb(s,x,y0,0,x,y0,58,2.4,2,wood) limb(s,x,y0+1,2,x,y0+9,0,1.4,1.2,dark) lash(s,x,y0,50,2.7) lash(s,x,y0,6,2.8) end
    -- The wall of clay on a frame of reeds.
    box(s,L/2,y0,28,L-2,2.4,46,0x6a3f2a)
    limb(s,0,y0-.6,52,L,y0-.6,52,1.5,1.5,wood2) limb(s,0,y0-.6,4.4,L,y0-.6,4.4,1.5,1.5,wood2)
    -- A narrow roof of reed keeps the rain off.
    for i=0,66 do local x=i*2.04 limb(s,x,y0+4,59,x,y0-7,54.6-hash(i,1,911)*1.6,1.3,1,({reed,reed2,reed3})[i%3+1]) limb(s,x,y0+4,59,x,y0+8,55,1.2,1,reed2) end
    limb(s,-1,y0+4,60.4,L+1,y0+4,60.4,1.3,1.3,rope)
    for i=0,5 do shells(s,2+i*22.2,y0-2.4,51,22+i*22.2,y0-2.4,51,2.2,11) end
    worn(s,43)
    -- The pictures. Each test gives a colour or nil.
    local function line(u,v,a,b2,c,d,r) local x,y=c-a,d-b2 local t=max(0,min(1,((u-a)*x+(v-b2)*y)/(x*x+y*y))) return (u-a-x*t)^2+(v-b2-y*t)^2<r*r end
    local function disc(u,v,a,b2,r) return (u-a)^2+(v-b2)^2<r*r end
    local function ringed(u,v,a,b2,r,w) local d=sqrt((u-a)^2+(v-b2)^2) return abs(d-r)<w end
    -- A person in one stroke, with arms up or a spear.
    local function man(u,v,x,y,k2,kind)
      u,v=(u-x)/k2,(v-y)/k2
      if disc(u,v,0,10.6,1.7) then return true end
      if line(u,v,0,9,0,4.6,1.1) or line(u,v,0,4.6,-2.2,0,.8) or line(u,v,0,4.6,2.2,0,.8) then return true end
      if kind=='dance' then return line(u,v,0,8,-3,11,.7) or line(u,v,0,8,3,11,.7) end
      if kind=='spear' then return line(u,v,0,8,3,6.6,.7) or line(u,v,3,1,3.4,14,.45) or line(u,v,0,8,-2,5.4,.7) end
      if kind=='sit' then return line(u,v,0,7.6,3,5,.7) end
      return line(u,v,0,8,2.6,5.6,.7) or line(u,v,0,8,-2.6,5.6,.7)
    end
    local function paint(u,v)
      -- A border of waves below and of teeth above.
      if v<4.6 then return abs(v-2.4-sin(u*.7)*1.1)<.8 and white or v<1 and ochre or nil end
      if v>42.4 then return (u%5)/5*3.4<v-42.4 and ochre or nil end
      for i=1,5 do local x=i*22.3 if abs(u-x)<.6 then return floor(v/2.4)%2==0 and white or blue end end
      local p=floor(u/22.3)
      local a=u-p*22.3
      if p==0 then
        -- One: only water, and one boat with two people under the stars.
        if v<12 and abs((v-6)%3-1.4-sin(a*.8+floor(v/3)*2)*.6)<.5 then return blue end
        if v>12 and v<16.4 and abs(a-11)<8.4-(16.4-v)*.9 and not (v>14.6 and abs(a-11)<6) then return white end
        if man(a,v,8,15.4,1,'spear') or man(a,v,14,15.4,.9,'sit') then return white end
        for i=1,9 do if disc(a,v,2+hash(i,1,912)*18,31+hash(i,2,912)*9,.8) then return shell end end
      elseif p==1 then
        -- Two: a lizard comes out of the mire and carries an island on its back.
        if v<9 and abs((v-5)%3-1.2-sin(a*.8+floor(v/3)*2)*.6)<.5 then return blue end
        local top=13+5.4*sqrt(max(0,1-((a-11.5)/8)^2))
        if v>10 and v<top and abs(a-11.5)<8 then return (floor(a/2)+floor(v/2))%3==0 and ochre or 0x4f9a72 end
        if line(a,v,18,13,21,17,1.6) or line(a,v,4,12,.8,8.6,1.1) or line(a,v,7,11,5.6,7.4,1) or line(a,v,16,11,17,7.4,1) then return 0x4f9a72 end
        for i=-1,1 do local x=11.5+i*3.6 if line(a,v,x,18,x,24-abs(i)*2,.6) or disc(a,v,x,25-abs(i)*2,1.9) then return i==0 and ochre or 0x7ab05a end end
        if disc(a,v,18,36,3.4) and not disc(a,v,19.6,37,3) then return white end
      elseif p==2 or p==3 then
        -- Three, two fields wide: the first arch opens. Light goes out from it, and people walk in from both sides.
        local w=u-44.6
        local d=sqrt((w-22.3)^2+(max(0,v-20))^2)
        if v>5 and abs(d-9)<1.9 and v<33 then return floor((v<20 and v or 20+math.atan2(v-20,w-22.3)*9)/3)%2==0 and white or 0xc8bca4 end
        if d<7.4 and v>5 and v<33 then local r=sqrt((w-22.3)^2+(v-18)^2) return floor(r*.8)%2==0 and 0x7fd0f4 or blue end
        if v>24 then local g=math.atan2(v-18,w-22.3) if d>12.4 and d<20 and floor(g*7)%2==0 and v<41 then return ochre end end
        for i=0,2 do if man(w,v,3+i*3.8,6,.9-i*.04,i==1 and 'spear') or man(w,v,41.6-i*3.8,6,.9-i*.04,i==0 and 'spear') then return white end end
      elseif p==4 then
        -- Four: the arch is dark, and one drum keeps its beat.
        if ringed(a,v,11,14,5.4,1) or disc(a,v,11,14,2) then return ochre end
        if v>8 and v<20 and abs(a-11)<5 then return (floor(a)+floor(v))%2==0 and 0x8a4a2c or 0x7a3c24 end
        for i=1,3 do if v>18 and ringed(a,v,11,17,6+i*4.4,.6) then return i%2==0 and blue or white end end
        if man(a,v,3.4,6,1,'dance') or man(a,v,18.6,6,1,'dance') then return white end
      else
        -- Five: people dance around a fire, and the arch waits behind them.
        if disc(a,v,11,30,7.6) and not disc(a,v,11,30,5.8) and v>27 then return 0x8a7c68 end
        for i=-1,1 do if line(a,v,11+i*2.2,6,11+i*.8,15-abs(i)*3,1.2-abs(i)*.3) then return i==0 and 0xffc04a or 0xf07a2c end end
        if man(a,v,4,6,1,'dance') or man(a,v,18.4,6,1,'dance') or man(a,v,7.4,19,.7,'dance') or man(a,v,14.8,19,.7,'dance') then return white end
      end
    end
    skin(s,function(x,y,z,c,px,py)
      if y<y0-.9 and y>y0-1.7 and z>5 and z<51 then
        local q=paint(x,z-5)
        if q and hash(floor(px/2),floor(py/2),913)>.05 then return mul(q,.86+.2*hash(px,py,914)) end
        return mul(0x7a4830,.86+.24*hash(floor(px/3),py,915))
      end
    end)
    S.outline(s,0x1a1026)
    for c=1,b.w/16 do
      local q=S.new(32,b.h*2,b.left*2-(c-1)*32,b.up*2) q.density=2
      local any
      for y=0,b.h*2-1 do for x=0,31 do
        local i,j=(y*s.w+(c-1)*32+x)*4,(y*32+x)*4
        if s.px[i+3]>0 then any=true for a=0,3 do q.px[j+a]=s.px[i+a] end end
      end end
      if any then keep('storywall_'..c,q) end
    end
  end

  -- Signs of the houses ------------------------------------------------------------------------------------------------
  if not k.have 'sign_boat' then k.sign('boat',function(s)
    for i=0,12 do local u=i/6-1 egg(s,u*5.4,1.8,22.6+u*u*2.6,1,1.2,1.7,0xc08a4c) end
    limb(s,-5.6,1.8,25.8,5.6,1.8,25.8,.5,.5,0xf0dcb0) limb(s,0,1.8,24,0,1.8,32,.6,.5,0x6b4a30) for i=0,4 do limb(s,.6,1.8,31-i*1.2,.8+i*.95,1.8,31-i*1.2,.7,.7,0xf6f0e0) end
  end) end
  k.sign('mask',function(s) egg(s,0,1.6,25.4,3.4,1.2,4.4,white) for d=-1,1,2 do ball(s,d*1.3,2.6,26.6,.8,0x1a1026) limb(s,d*1.6,2,29.4,d*3.8,2,32.6,.7,.3,ochre) end limb(s,0,2.6,25,0,3.4,22,.8,.3,ochre) end)

  -- Small pictures in the scene ----------------------------------------------------------------------------------------
  local function small(name,w,h,oy,fn)
    local s=S.new(w*2,h*2,w,oy*2) S.clear(s) S.face(s,ISO) s.k,s.density=2,2
    fn(s) S.outline(s,0x1a1026) keep(name,s)
  end
  local function spear(s,x0,y0,z0,x1,y1,z1)
    local dx,dy,dz=x1-x0,y1-y0,z1-z0
    local function at(u) return x0+dx*u,y0+dy*u,z0+dz*u end
    local a,b,c=at(.82) local d,e,f=at(.9)
    limb(s,x0,y0,z0,a,b,c,.75,.75,0x9a7040) limb(s,a,b,c,d,e,f,1,1.7,white) limb(s,d,e,f,x1,y1,z1,1.7,.2,white)
    local g,h,i=at(.76) ball(s,g,h,i,1.3,blue) local p,q,r=at(.7) ball(s,p,q,r,1.1,ochre) for j=0,2 do local o,t,v=at(.68-j*.03) limb(s,o,t,v,o+1.6-j*1.6,t+1.4,v-3,.45,.2,white) end
  end
  -- The spear of the warning stands in the ground, and later the weapon of the hero lies beside it.
  small('reed_warn',30,48,42,function(s)
    for i=0,6 do local a=i*.9 egg(s,cos(a)*2.8,sin(a)*2.2,.4,1.5,1.2,.9,0x5a4634) end
    limb(s,0,0,0,3,1.6,26,.85,.8,0x9a7040) limb(s,0,0,-1,0,0,3,1.7,1.2,white)
    ball(s,.7,.4,6,1.4,blue) ball(s,.9,.5,8.4,1.2,ochre)
    for i=0,3 do limb(s,2.6,1.4,22.6-i,5+i*.7,-.6-i,20-i*2.2,1,.4,i%2==0 and white or blue) end
    for i=-1,1 do limb(s,3,1.6,26,3+i*1.8,1.6-i*1.6,31-abs(i),.7,.25,i==0 and ochre or white) end
  end)
  small('reed_laid',30,18,10,function(s)
    for i=-3,3 do box(s,0,i*1.9,.5,17,1.7,.8,i%2==0 and reed or reed2) end
    limb(s,-7,0,2,5,0,2,1,.9,0xb9c4d6) limb(s,5,0,2,8.6,0,2,.9,.2,0xe8f0ff) limb(s,-7,-2.6,2,-7,2.6,2,.7,.7,0xc8963c) limb(s,-7,0,2,-10,0,2,.8,.9,0x5a3626)
  end)
  -- A spear in flight, in 16 directions on the ground. Number 0 flies along x of the screen, and the others turn to the left.
  for i=0,7 do
    local a=i*pi/8
    -- The picture has no head and tail difference in the size, so 8 pictures and a mirror are enough for 16 directions.
    small('reed_spear_'..i,46,46,23,function(s) local x,y=cos(a-pi/4),sin(a-pi/4) spear(s,-x*13,-y*13,0,x*13,y*13,0) end)
    small('reed_spear_'..(i+8),46,46,23,function(s) local x,y=cos(a+pi-pi/4),sin(a+pi-pi/4) spear(s,-x*13,-y*13,0,x*13,y*13,0) end)
  end
  small('reed_stuck',26,34,30,function(s) spear(s,-6,-3,25,0,0,-2) for i=0,5 do local a=i*1.05 egg(s,cos(a)*2.4,sin(a)*2,.3,1.3,1.1,.8,0x5a4634) end end)
  small('reed_loop',30,20,10,function(s) for i=0,23 do local a=i/24*2*pi limb(s,cos(a)*8,sin(a)*8,0,cos(a+.28)*8,sin(a+.28)*8,0,.9,.9,i%3==0 and 0xa88a54 or 0xe0c890) end for i=0,2 do local a=i*2.1 ball(s,cos(a)*8,sin(a)*8,0,2.1,0x8a8490) end end)
  small('reed_dart',12,8,4,function(s) S.face(s,0) limb(s,0,-4,0,0,3,0,.5,.3,0xf0e0b8) ball(s,0,-4,0,1.5,0x9a7af0) end)
  small('reed_note',14,18,16,function(s) S.face(s,0) egg(s,0,-1.6,2.2,.8,2.2,1.6,0xbfeaff,true) limb(s,0,.4,2.6,0,.4,11,.6,.6,0xe8f8ff,true) limb(s,0,.4,11,0,3.6,8,.9,.4,0xbfeaff,true) end)
  small('reed_bubble',10,8,5,function(s) S.face(s,0) for i=0,9 do local a=i*pi/5 ball(s,0,cos(a)*2.6,sin(a)*2.6,.6,0xc8e8e0) end dot(s,1,-1,1,0xffffff,2,2,2) end)
  small('reed_footprint',16,10,5,function(s) for i=-1,1 do limb(s,0,0,.2,4-abs(i)*.8,i*2.4,.2,1,.4,0x2a2a1c) end egg(s,-1.4,0,.2,1.8,1.6,.3,0x2a2a1c) end)
  -- The sign above the head of a person with something to say, and the sign of the crown of the feast.
  small('reed_sign',18,18,9,function(s) S.face(s,0) egg(s,0,0,0,1,6,6,ochre,true) egg(s,.8,0,0,1,4.6,4.6,0x3a2418) for i=-1,1 do limb(s,1.6,i*2.2,-2.6+abs(i),1.6,i*2.2,2.8-abs(i),.8,.5,white,true) end end)

  -- Icons ----------------------------------------------------------------------------------------------------------------
  k.arm('weapon','reed_spear') k.arm('weapon','blowpipe') k.arm('weapon','heron_staff') k.arm('shield','lizard_shield')
  local Clothes=require 'clothes'
  for _,q in ipairs{{'heron_mask','heronmask'},{'antler_mask','rootmask'},{'lizard_mask','lizardmask'},{'reed_crown','reedcrown'}} do
    for _,size in ipairs{32,48} do keep('i_'..q[1]..(size>32 and '_big' or ''),(Clothes.picture('head',{helm=q[2],skin=0x8a5a3a},size))) end
  end
  icon('hunting_spear',function(s) S.face(s,math.rad(270)) for i=-1,1 do limb(s,-6+i,0,-6-i,3.6+i,0,3.6-i,.6,.6,0x9a7040) limb(s,3.6+i,0,3.6-i,6.6+i,0,6.6-i,1.4,.2,white) ball(s,2.8+i,0,2.8-i,.9,i==0 and ochre or blue) end limb(s,-1.6,-.6,.8,.8,-.6,-1.6,.8,.8,rope) end)
  icon('throw_rope',function(s) S.face(s,math.rad(280)) for r=0,2 do for i=0,17 do local a=i/18*2*pi local q=4.8-r*.9 limb(s,r*.7,cos(a)*q,sin(a)*q,r*.7,cos(a+.36)*q,sin(a+.36)*q,.8,.8,(i+r)%3==0 and 0xa88a54 or 0xe0c890) end end for d=-1,1,2 do limb(s,2,d*2,-4,2,d*5,-6.4,.7,.7,rope) ball(s,2,d*5.4,-6.6,1.9,0x8a8490) end end)
  icon('sleep_dart',function(s) S.face(s,math.rad(270)) for i=-1,1 do limb(s,-5,0,-4+i*3.2,5,0,-1+i*3.2,.5,.25,0xf0e0b8) ball(s,-5,0,-4+i*3.2,1.5,0x9a7af0) ball(s,5,0,-1+i*3.2,.7,0xc8a8ff,true) end end)
  icon('reed_drum',function(s) S.face(s,math.rad(300)) for i=0,5 do egg(s,0,0,-4.4+i*1.6,5.2+sin(i*.6)*.6,5.2+sin(i*.6)*.6,1.2,0x7a4a2c) end egg(s,0,0,5,5.8,5.8,1,0xe8d8b4) egg(s,0,0,5.6,4.8,4.8,.6,0xf6ecd4) for i=0,11 do local a=i*pi/6 dot(s,cos(a)*5.6,sin(a)*5.6,.4,i%3==0 and ochre or i%3==1 and white or blue,2,3,2) limb(s,cos(a)*5.6,sin(a)*5.6,4.4,cos(a+.5)*5.4,sin(a+.5)*5.4,-2.6,.3,.3,rope) end end)
  for name,c in pairs{paint_white=white,paint_ochre=ochre,paint_blue=blue} do icon(name,function(s) egg(s,0,0,-3,5.4,5.4,3.6,clay) egg(s,0,0,-.4,5.6,5.6,1.2,clay2) egg(s,0,0,.4,4.6,4.6,.9,c,c==blue) limb(s,1,1,1,5,5,6.4,.7,.7,wood2) limb(s,1,1,1,0,0,.6,1.3,.8,c) for i=0,6 do local a=i*.9 dot(s,cos(a)*5.4,sin(a)*5.4,-2.6,c,2,2,2) end end) end
  icon('croc_hide',function(s) S.face(s,0) egg(s,0,0,0,1.3,4.8,6.4,0x5f7a4a) for d=-1,1,2 do limb(s,0,d*3,4,0,d*6.8,5.6,1.5,.8,0x5f7a4a) limb(s,0,d*3,-4,0,d*6.8,-5.6,1.5,.8,0x5f7a4a) end for i=-2,2 do for j=-1,1 do ball(s,1.4,j*2.2,i*2.2,.8,0x3f5a34) end end end)
  icon('croc_tooth',function(s) S.face(s,0) for i=0,4 do local u=i/4 limb(s,0,-3+u*4+u*u*2,5-u*9,0,-3+(u+.25)*4+(u+.25)^2*2,5-(u+.25)*9,2.6-u*2.2,2-u*1.9,0xf6eed8) end egg(s,.4,-3,5.4,2.6,3,1.6,0xc8a070) end)
  icon('frog_leg',function(s) S.face(s,math.rad(270)) limb(s,-4,0,4,2,0,1,2.8,1.8,0x7ab05a) limb(s,2,0,1,-2,0,-4,1.7,1,0x6a9a4c) limb(s,-2,0,-4,4,0,-5.4,.9,.8,0x6a9a4c) for i=-1,1 do limb(s,4,0,-5.4,7,0,-5.4+i*1.6,.7,.4,0x9aca6a) end ball(s,-4.6,0,4.4,1.7,0xf0dcc0) end)
  icon('heron_plume',function(s) S.face(s,0) for i=0,9 do local u=i/9 limb(s,0,-4+u*8,-6+u*12,0,-6+u*7,-4+u*12,1,.3,i%3==0 and 0x34405c or white) limb(s,0,-4+u*8,-6+u*12,0,-1+u*8,-5+u*12,1,.3,white) end limb(s,.6,-5,-7.4,.6,4.4,6.4,.5,.3,0xb8a890) end)
  icon('firefly_jar',function(s) egg(s,0,0,-1,4.8,4.8,5.4,0x2f4a44) egg(s,0,0,4.6,3,3,1.2,0xa87448) egg(s,0,0,6,3.4,3.4,.9,rope) for i=0,8 do local a=i*2.4 ball(s,cos(a)*4.4,sin(a)*4.4,-4+i*.9,.9,0xfff08a,true) end dot(s,3.4,-3,1.6,0xffffff,2,4,2) end)
  icon('reed_whistle',function(s) S.face(s,math.rad(270)) limb(s,-6,0,-3,6,0,3,1.7,1.5,reed) for i=0,2 do dot(s,-1+i*2.4,-1.6,-.4+i*1.2,0x2a1a1a,2,2,2) end egg(s,-4,0,-2,1,2,2,blue) limb(s,-6,0,-3,-6.4,0,-7,.5,.4,rope) ball(s,-6.4,0,-7,1.2,shell) end)
  icon('reed_stew',function(s) egg(s,0,0,-2,6,6,4.2,clay) egg(s,0,0,.4,6.2,6.2,.9,white) egg(s,0,0,1.2,5,5,1,0xd8843a) for i=0,5 do local a=i*2.4 egg(s,cos(a)*2.8,sin(a)*2.8,2,1.3,1.1,.8,({0xe8c070,0xb8d070,0xf0e0c0})[i%3+1]) end end)
end
