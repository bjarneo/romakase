-- The pictures of the old tales of the lantern isles. The model axes follow the tile grid, and one tile is 22.6 units:
-- x goes to the lower right of the screen, y to the upper right, and z up. A side that faces the player has a high x or a low y.
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local TAU=2*pi
return function(k)
  local S,thing,keep,put,hash,mix,mul,icon=k.S,k.thing,k.keep,k.put,k.hash,k.mix,k.mul,k.icon
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local wood,wood2,dark=0x7d5735,0xa07548,0x4c3524
  local red,red2,paper,gold=0xb8362c,0xd8543c,0xf0e2c0,0xe0aa3c
  local bark,bark2,bark3=0x5a4636,0x74604a,0x3c2e26
  local leafs={0x2e5a38,0x3d6f42,0x4f8449,0x679a52}
  local iron,iron2=0x4a4a58,0x747488
  local function fine(name,w,h,fn,o) o=o or {} o.density=2 return thing(name,w,h,fn,o) end
  local function worn(s,seed,low) for y=0,s.h-1 do for x=0,s.w-1 do local i=y*s.w+x if s.px[i*4+3]>0 then local c=mul(s.px[i*4]*65536+s.px[i*4+1]*256+s.px[i*4+2],(low or .86)+(1.04-(low or .86))*2*hash(x,y,seed or 19)*.5+.04) s.px[i*4],s.px[i*4+1],s.px[i*4+2]=S.rgb(c) end end end end
  -- The shader reads the alpha of a pixel from 1 to 12 as a soft cover from 0 to 1.
  local function soft(s,x,y,c,v,seed) local n=floor(min(1,v)*12+hash(x,y,seed)) if n>0 then put(s,x,y,c,min(12,n)) end end

  -- The coffins -----------------------------------------------------------------------------
  -- A long box that lies along the x axis. The end at the head is wider, and it turns up.
  local lac,lac2,lac3=0x5c2a2a,0x7a3a34,0x3a1c20
  local function chest(s,open)
    for i=0,1 do box(s,-7+i*14,0,1.6,3,12,3.2,wood) end
    local function part(x0,x1,w0,w1,z0,h0,h1,c,t)
      -- The wall on the side of the player, the end at the player, and the top.
      quad(s,{x0,-w0,z0},{x1,-w1,z0},{x1,-w1*1.06,z0+h1},{x0,-w0*1.06,z0+h0},c)
      quad(s,{x0,w0,z0},{x1,w1,z0},{x1,w1*1.06,z0+h1},{x0,w0*1.06,z0+h0},mul(c,.7))
      quad(s,{x1,-w1,z0},{x1,w1,z0},{x1,w1*1.06,z0+h1},{x1,-w1*1.06,z0+h1},t or mul(c,1.15))
      quad(s,{x0,-w0,z0},{x0,w0,z0},{x0,w0*1.06,z0+h0},{x0,-w0*1.06,z0+h0},mul(c,.8))
    end
    part(-13,14,5,6.6,3,10,12,lac)
    for u=0,1 do limb(s,-13,-5.3,5+u*6.6,14,-6.9,5+u*8.4,.7,.8,u==0 and lac3 or gold) end
    -- A round sign of brass on the end.
    egg(s,14.6,0,9.6,.8,3.2,3.2,gold) egg(s,15,0,9.6,.7,1.9,1.9,lac2)
    if open then
      quad(s,{-12.4,-4.4,12},{13.4,-5.8,13.8},{13.4,5.8,13.8},{-12.4,4.4,12},0x120c16)
      quad(s,{-12,3,12.6},{13,4.2,14.4},{13.4,6.4,14.6},{-12.4,5,12.8},0x2c1a24)
      for e=-1,1,2 do limb(s,-13,e*5.2,13,14,e*6.8,15,1,1.1,lac2) end
      limb(s,14,-6.8,15,14,6.8,15,1.1,1.1,lac2) limb(s,-13,-5.2,13,-13,5.2,13,1,1,lac2)
      -- A pale cushion for the head.
      egg(s,9,1,13.4,3,3.4,1.2,0xb8a884)
      -- The lid leans on the far side.
      quad(s,{-12,8,1},{15,10,1},{13,7.4,20},{-12,6.2,17.4},lac2) quad(s,{-12,6.2,17.4},{13,7.4,20},{13.4,9,20.6},{-12,7.6,18},mul(lac2,1.35))
      for i=0,3 do limb(s,-8+i*6.4,7.6,4,-8+i*6.4,6.4,17.4,.6,.6,gold) end
    else
      -- The lid has a round back.
      for i=0,8 do local a=i/8*pi local y0,z=-cos(a)*5.6,sin(a)*4.4 limb(s,-14.4,y0,12.4+z,15.6,y0*1.26,14.4+z*1.15,1.5,1.9,i>5 and lac3 or i<3 and lac2 or 0x8a463c) end
      for i=0,2 do for j=0,7 do local a,b=j/8*pi,(j+1)/8*pi local x=-10+i*10.4 local k=1.02+i*.09 limb(s,x,-cos(a)*6.4*k,13.4+i*.5+sin(a)*5.4*k,x,-cos(b)*6.4*k,13.4+i*.5+sin(b)*5.4*k,.75,.75,gold) end end
    end
    for i=0,9 do local a=i*2.4 egg(s,cos(a)*13-1,sin(a)*9-1,.7,1.8,1.5,1.1,i%3==0 and 0x7a8a50 or 0x8a8272) end
    worn(s,31)
  end
  fine('coffin',56,42,function(s) chest(s,false) end,{foot=15})
  fine('coffin_open',56,48,function(s) chest(s,true) end,{foot=15})

  -- The very old tree --------------------------------------------------------------------------
  -- A trunk as wide as a hut, with a knot like a sleeping face, a rope with paper around it, and dark leaves.
  local function camphor(s,wound)
    for i=0,9 do local a=i*TAU/10+.2 local r=15+hash(i,1,2701)*5 limb(s,cos(a)*7,sin(a)*7,7,cos(a)*r,sin(a)*r,0,4.4,1.3,i%2==0 and bark or bark2) end
    limb(s,0,0,0,0,0,18,11,8.8,bark) limb(s,0,0,18,1,1,42,8.8,7.4,bark)
    for i=0,15 do local a=i*TAU/16 local c=i%3==0 and bark3 or bark2 limb(s,cos(a)*10.6,sin(a)*10.6,1,cos(a+.24)*8,sin(a+.24)*8,40,1,.8,c) end
    -- The knot: two lines like closed eyes and a crack like a mouth.
    for d=-1,1,2 do limb(s,7.2+d*1.4,-7.2+d*1.4,25.6,7.4+d*3.3,-7.4+d*3.3,24.4,.85,.6,0x241a1c) limb(s,7.3+d*1.2,-7.3+d*1.2,27.4,7.2+d*3.6,-7.2+d*3.6,27.6,1.1,.7,bark2) end
    egg(s,7.6,-7.6,21.6,1.4,1.4,2.3,bark2) limb(s,6.2,-8.6,18,8.6,-6.2,18,.8,.8,0x241a1c)
    -- Arms.
    local arms={{16,10,62},{-14,6,64},{4,-16,58},{-6,14,68},{14,-6,66},{-12,-10,60}}
    for i,p in ipairs(arms) do limb(s,0,0,38,p[1]*.55,p[2]*.55,50,5.4,3.6,bark) limb(s,p[1]*.55,p[2]*.55,50,p[1],p[2],p[3],3.6,1.8,bark2) end
    limb(s,0,0,40,0,0,74,6,2.4,bark)
    -- Clouds of leaves. The light comes from above.
    for i=0,16 do
      local a,l=i*2.39996,sqrt(i/16)
      local x,y=cos(a)*l*25,sin(a)*l*25
      local z=70+(1-l)*20+hash(i,2,2702)*7
      egg(s,x,y,z,9.4,9.4,6.4,leafs[1])
      for j=0,20 do local b,m=j*2.4,sqrt(j/20) local q=hash(i,j,2703) egg(s,x+cos(b)*m*9.4,y+sin(b)*m*9.4,z+1.6+(1-m*m)*5.4,2.5+q,2.5+q,1.5,leafs[min(4,2+floor(q*1.7+(1-l)*.8+(1-m)*.7))]) end
    end
    -- The marks of the hatchet, and the red drops.
    if wound then
      quad(s,{9.6,-9.2,14.6},{11.4,-6,15.4},{10,-5.8,11.8},{8.4,-9.6,11},0xe0bc84) limb(s,8.8,-9.6,13,11,-5.8,13.4,.8,.8,0x6a1c20)
      for i,p in ipairs{{10,-8.6,11.4,7},{10.6,-7.4,12,10.6},{11,-6.4,12.6,6},{8,-7.4,25,6},{10.2,-5,24.6,8}} do limb(s,p[1],p[2],p[3],p[1]+.7,p[2]-.7,max(1,p[3]-p[4]),.75,1.1,0xc81e2c) ball(s,p[1]+.8,p[2]-.8,max(1,p[3]-p[4]),1.3,0xe8384a) end
      egg(s,13.6,-11.6,.5,3.4,3,.5,0xa81826)
    end
    worn(s,37)
  end
  fine('oldcamphor',84,120,function(s) camphor(s) end,{foot=20})
  fine('oldcamphor_red',84,120,function(s) camphor(s,true) end,{foot=20})

  -- A sign of planks below a small roof ------------------------------------------------------------
  fine('eastsign',34,46,function(s)
    for d=-1,1,2 do limb(s,d*6,d*6,0,d*6,d*6,30,1.5,1.3,wood) end
    for i=0,4 do local z=11+i*3.2 limb(s,-5.6,-5.6-.4,z,5.6,5.6-.4,z,1.8,1.8,i%2==0 and paper or 0xe2d0a6) end
    for r=0,3 do for i=0,7 do if hash(r,i,2710)>.22 then local u=-4.6+i*1.3 dot(s,u+1.4,u-1.6,22.6-r*3,0x4a3444,1.6+hash(i,r,2711)*1.8,1.6,2) end end end
    for d=0,1 do quad(s,{-9+d*3.4,-9-d*3.4+0,28.4},{9+d*3.4,9-d*3.4,28.4},{7.4,7.4,34},{-7.4,-7.4,34},d==0 and 0x3c4a5c or 0x55687c) end
    quad(s,{-5.6,-12.4,28.4},{12.4,5.6,28.4},{7.4,7.4,34.4},{-7.4,-7.4,34.4},0x5a7086) limb(s,-8,-8,34.6,8,8,34.6,1.3,1.3,0x7e96a8)
    limb(s,7,4.4,28,7.4,4,23,.5,.4,dark) egg(s,7.6,3.8,20.6,1.8,1.8,2.4,red2)
    worn(s,41)
  end,{foot=9})

  -- The market --------------------------------------------------------------------------------------
  local cloths={{0xb8362c,0xf0e2c0},{0x2f5f8a,0xf0e2c0},{0x3f7a4c,0xf2d684}}
  local function roof(s,v,z,wide)
    local a,b=cloths[v][1],cloths[v][2]
    for i=0,5 do
      local y0,y1=-wide+i*wide/3,-wide+(i+1)*wide/3
      quad(s,{-7,y0,z+9},{-7,y1,z+9},{11,y1,z},{11,y0,z},i%2==0 and a or b)
      quad(s,{11,y0,z},{11,y1,z},{11.4,y1,z-3.6},{11.4,(y0+y1)/2,z-4.6},i%2==0 and mul(a,.85) or mul(b,.85))
      quad(s,{11,y0,z},{11.4,(y0+y1)/2,z-4.6},{11.4,y0,z-3.6},{11,y0,z},i%2==0 and mul(a,.85) or mul(b,.85))
    end
    tri(s,{-7,-wide,z+9},{11,-wide,z},{-7,-wide,z},mul(a,.7))
  end
  local function counter(s)
    box(s,3,0,5.4,9,25,10.8,wood) for i=0,4 do limb(s,7.6,-11.6+i*5.8,1,7.6,-11.6+i*5.8,10,.6,.6,dark) end
    box(s,3,0,11.4,11.6,27,1.6,wood2)
    for _,q in ipairs{{-6,-12},{-6,12},{9,-12.4},{9,12.4}} do limb(s,q[1],q[2],0,q[1],q[2],q[1]<0 and 40 or 32,1.2,1.1,wood) end
  end
  for v=1,3 do
    fine('stall_open_'..v,64,74,function(s)
      counter(s)
      if v==1 then
        -- A pot over a small fire, bowls, and fish on sticks.
        egg(s,3.4,-5,15.6,4.6,4.6,3.8,iron) egg(s,3.4,-5,18.2,4.2,4.2,1,0xd89a4a) limb(s,3,-5,18.6,1,-7,24,.7,.6,wood2)
        for i=0,2 do egg(s,5+i%2*2,3+i*3.4,13.6,1.8,1.8,1.4,0x3a5a8a) egg(s,5+i%2*2,3+i*3.4,14.5,1.4,1.4,.5,0xf0e2c0) end
        for i=0,3 do limb(s,8,1+i*2.6,12.6,8.6,1+i*2.6,18,.4,.4,wood2) egg(s,8.5,1+i*2.6,17,1,1,2,0xc87a42) end
      elseif v==2 then
        -- Masks and folded lanterns.
        for i=0,2 do local y=-8+i*7 local c=({0xf6f0e4,0xc83a2e,0x6aa84e})[i+1] egg(s,7.4,y,16.6,1.2,2.8,3.4,c) for d=-1,1,2 do dot(s,8.7,y+d*1.1,17.2,0x241a28,1.6,1.6) limb(s,7.2,y+d*1.4,19,7.2,y+d*2.2,21.4,.8,.3,i==0 and 0xd8402c or c) end end
        egg(s,1,-8,14.6,2.4,2.4,3,0xffb050) egg(s,1,8,14.4,2.6,2.6,2.6,0xf08a4a)
      else
        for i=0,12 do limb(s,1+i%3*2.6,-9+i*.9,13+i%2,4+i%3*2.4,-8.6+i*.9,13.4+i%2,1.1,1,i%2==0 and 0x4f8a3e or 0x6ca84e) end
        for i=0,11 do local a,r=i*2.4,sqrt(i/11)*3.2 ball(s,5+cos(a)*r,8+sin(a)*r,13.6+(1-r/3.4)*1.6,1,i%3==0 and 0xe05a4c or 0xb82e32) end egg(s,5,8,12.8,4.2,4.2,1.2,0xc8a468)
      end
      roof(s,v,33,14)
      for d=-1,1,2 do limb(s,11.6,d*9,30,11.6,d*9,27.6,.4,.4,dark) egg(s,11.6,d*9,24.6,2.3,2.3,2.8,0xff9a48) egg(s,12.4,d*9-.4,24.8,1.5,1.5,1.9,0xffdf8a) end
      worn(s,43+v)
    end,{foot=17})
    fine('stall_shut_'..v,64,56,function(s)
      counter(s)
      -- A cloth lies over the goods, and the roof is a roll on its poles.
      egg(s,3,0,14,5.4,12.6,3.4,mul(cloths[v][1],.75)) for i=0,3 do limb(s,8.4,-10+i*6,13,8.8,-10+i*6,7.4,1.6,1.2,mul(cloths[v][1],.62)) end
      limb(s,-6,-13,39,-6,13,39,2,2,mul(cloths[v][1],.85)) for i=0,3 do limb(s,-6,-10+i*6.4,39,-6,-9.4+i*6.4,39,2.4,2.4,mul(paper,.8)) end
      worn(s,43+v)
    end,{foot=17})
  end
  for f=0,1 do
    fine(f==0 and 'paperlantern' or 'paperlantern_lit',40,74,function(s)
      egg(s,0,0,1,3.4,3.4,1.6,0x8a8272) limb(s,0,0,0,0,0,58,1.6,1.1,wood) limb(s,-2,-2,56,8,8,57.4,1.1,.9,wood) limb(s,0,0,49,5,5,56,.8,.7,wood2)
      limb(s,7.4,7.4,57,7.4,7.4,53,.4,.4,dark)
      local a,b=f==0 and 0xa8543c or 0xff8a3a,f==0 and 0xc87a56 or 0xffd878
      egg(s,7.4,7.4,44.6,5.6,5.6,7.4,a) for i=-2,2 do local r=5.8*sqrt(1-(i/3.1)^2) egg(s,7.4,7.4,44.6+i*2.7,r,r,.5,f==0 and 0x7c3c2e or 0xe0602a) end
      if f==1 then egg(s,9.8,5,44,3,3,4.6,b) end
      limb(s,7.4,7.4,52.4,7.4,7.4,50.8,2.6,3,dark) limb(s,7.4,7.4,38,7.4,7.4,36.6,3,2.6,dark) limb(s,7.4,7.4,36,7.4,7.4,30.6,.7,1.3,f==0 and 0x8a3430 or 0xd8402c)
      worn(s,51)
    end,{foot=6})
  end
  fine('marketdrum',46,46,function(s)
    for i=0,3 do local a=i*pi/2 limb(s,cos(a)*10,sin(a)*10,0,cos(a)*7.4,sin(a)*7.4,9,1.6,1.5,dark) end
    local prof={{7,8.6},{11,10.4},{16,11.2},{21,10.4},{25,8.8}}
    for i=1,4 do limb(s,0,0,prof[i][1],0,0,prof[i+1][1],prof[i][2],prof[i+1][2],red) end
    for i=0,23 do local a=i*TAU/24 limb(s,cos(a)*9.2,sin(a)*9.2,24.6,cos(a+(i%2*2-1)*.13)*11,sin(a+(i%2*2-1)*.13)*11,15.6,.55,.55,gold) end
    for i=0,15 do local a=i*TAU/16 ball(s,cos(a)*9.3,sin(a)*9.3,30.4,1,gold) end
    egg(s,0,0,31.4,9.4,9.4,1.8,0xe8d4a8) egg(s,0,0,32.4,8.6,8.6,1.4,0xf8ecca)
    for i=0,2 do local a=i*TAU/3+.5 egg(s,cos(a)*3.2,sin(a)*3.2,33.4,2.2,2.2,.7,0xb8362c) end
    limb(s,-1,-7,34.6,7,-9,35.6,.7,.7,wood2) ball(s,-1,-7,34.8,1.3,paper)
    worn(s,53)
  end,{foot=12})
  -- The broken umbrella: torn paper, a bent leg and a closed eye.
  fine('oldumbrella',50,30,function(s)
    local cx,cy,cz=-9,3,3.4
    for i=0,7 do
      local a=-1.1+i*.32 local x,y=cx+17*cos(a*.9)*.9,cy-1+sin(a)*13
      local b=-1.1+(i+1)*.32 local u,v=cx+17*cos(b*.9)*.9,cy-1+sin(b)*13
      local zz=5.4+3*cos(a*1.4)
      if i~=2 and i~=5 then tri(s,{cx,cy,cz+3},{x,y,zz-3},{u,v,zz-3.2},i%2==0 and 0x8a4a38 or 0xa8644a) end
      limb(s,cx,cy,cz+3,x,y,zz-3,.6,.5,wood2)
    end
    egg(s,cx+8,cy-3.4,7.4,2.6,2.6,1.4,0xe8dcc0) limb(s,cx+6.4,cy-5,8,cx+10,cy-2,8,.7,.7,0x2a1c24)
    limb(s,cx,cy,cz+2,cx-6,cy+3,2,1.1,.9,wood) limb(s,12,5,1.4,17,8,1.2,1.2,1.1,wood2) limb(s,18,9,1.4,19,6,1,1.8,1.2,wood)
    for i=0,6 do local a=i*2.4 egg(s,cos(a)*13,sin(a)*8,.5,1.7,1.3,.8,i%2==0 and 0x6a8a48 or 0x8a8272) end
    worn(s,57)
  end,{foot=14})
  -- Drum Rock: a rack with iron clubs, and the loot of the last harbour.
  fine('clubrack',58,64,function(s)
    for d=-1,1,2 do limb(s,0,d*15,0,0,d*15,28,2,1.7,dark) limb(s,-4,d*15,0,4,d*15,0,1.6,1.6,wood) end limb(s,0,-15,25,0,15,25,1.6,1.6,wood) limb(s,1,-15,9,1,15,9,1.5,1.5,wood)
    for i=-1,1 do local y=i*8.6 limb(s,5,y,2,1.6,y,27,1.2,1.3,wood2) egg(s,5,y,1.8,1.7,1.7,1.7,gold) limb(s,2.2,y,23,1.8,y,26,1.8,1.8,red) limb(s,1.6,y,27,0,y,42,2,3.1,iron) for j=0,3 do for a=0,4 do local q=a*TAU/5+j*.6 ball(s,1.4-j*.35+cos(q)*(2.4+j*.3),y+sin(q)*(2.4+j*.3),28.5+j*4,.9,0xa4a4b8) end end egg(s,0,y,43,3,3,1.5,iron2) end
    worn(s,59)
  end,{foot=14})
  fine('loot_pile',50,36,function(s)
    box(s,-6,5,5,13,10,10,wood) box(s,-6,5,10.4,14,11,1.2,wood2) for i=-1,1 do limb(s,.8,5+i*4,1,.8,5+i*4,10,.7,.7,dark) end
    egg(s,6,-6,3.4,6,5.4,4,0xb89a64) limb(s,6,-6,6.6,6.6,-6.4,9,2.4,1.4,0xa88850) limb(s,5,-6.6,7.6,8,-5.4,7.6,.7,.7,red)
    limb(s,-8,-9,4.6,2,-12,4.6,4.6,4.6,0x8a5a34) for u=0,1 do egg(s,-6.4+u*6,-9.6-u*1.7,4.6,.9,5,5,iron2) end
    for i=0,17 do local a,r=i*2.4,sqrt(i/17)*6 egg(s,11+cos(a)*r*.7,3+sin(a)*r,.9+(1-r/6)*2.2,1.2,1.2,.6,i%3==0 and 0xffe08a or gold) end
    egg(s,-7,6,13.4,3,3,2.4,0x3a5a8a) limb(s,-3,4,11.4,2,1,17,.8,.7,wood2)
    worn(s,61)
  end,{foot=16})

  -- Small pictures of the scene -------------------------------------------------------------------------
  for v=1,3 do fine('east_bean_'..v,12,10,function(s) for i=0,v do local a=i*2.1+v egg(s,cos(a)*1.7,sin(a)*1.7,.9,1.3,.95,.9,({0xc83034,0xe04a44,0xa8242c})[(i+v)%3+1]) end end,{foot=3}) end
  for v=1,2 do
    local r=v==1 and 9 or 11
    local s=S.new(r*4+4,r*2+4,r*2+2,r+2) s.density=2
    for y=0,s.h-1 do for x=0,s.w-1 do local d=((x-r*2-1.5)/(r*2))^2+((y-r-1.5)/r)^2 if d<1 then soft(s,x,y,0x1a1026,(1-d)*(v==1 and 1.2 or 2.2),2720+v) end end end
    keep('east_shade_'..v,s)
  end
  do
    local s=S.new(72,64,36,32) s.density=2
    for y=0,63 do for x=0,71 do local d=sqrt(((x-35.5)/35)^2+((y-31.5)/31)^2) if d<1 then soft(s,x,y,d<.35 and 0xffd890 or 0xff9a4a,(1-d)^2*.75,2725) end end end
    keep('east_glow',s)
  end

  -- Items ------------------------------------------------------------------------------------------------
  icon('cucumber',function(s) S.face(s,0) local p={{-8,4,2.4},{-4,.6,3.1},{0,-1.4,3.3},{4.6,-1.4,3.1},{8.4,1,2.2}} for i=1,4 do local a,b=p[i],p[i+1] limb(s,0,a[1],a[2],0,b[1],b[2],a[3],b[3],i%2==0 and 0x4f8f3c or 0x5a9c44) end for i=0,8 do local u=-7+i*1.8 dot(s,3.4,u,1.6*cos(u*.28)-2+i%2*2.6+(u*u*.05),0xb8dc7a,1.6,1.6) end limb(s,0,8.6,1.2,0,11,3.4,1,.7,0x7a9a4a) egg(s,.6,-9,5,1.6,1.6,1.6,0xe8d45a) end)
  icon('jade_cicada',function(s) S.face(s,math.rad(8)) egg(s,0,0,3.4,2.4,4.6,3.6,0x7acca0) for d=-1,1,2 do ball(s,1.6,d*3.8,5.4,1.3,0x2c5a48) limb(s,.6,d*1,1,.2,d*5.2,-8.6,3,1,d<0 and 0x8adcb0 or 0x5eb48a) limb(s,2.6,d*1.4,0,1.6,d*4.6,-7.6,.4,.3,0xd8fce4) end egg(s,.8,0,-2.4,1.9,2.4,5,0x4e9c78) limb(s,0,-2,7.6,0,2,9,.6,.6,gold) end)
  icon('rooster_whistle',function(s) S.face(s,0) egg(s,0,0,-1.4,3.4,6,4.6,0xc8623c) limb(s,0,4,1,0,6.4,6.4,3.2,2.5,0xd8764a) for i=0,2 do ball(s,0,5+i*1.7,9.4-i*.8,1.3,0xd82e2c) end limb(s,0,8,5.6,0,10.6,4.6,1.1,.4,0xf2c24a) ball(s,2.2,7.2,7,.8,0x201828) for i=0,2 do limb(s,0,-4,0,0,-9+i*.6,2+i*3,1.8,.9,({0x2f5f8a,0x3f7a4c,0xe0aa3c})[i+1]) end limb(s,0,-1,-5,0,-1,-8,1.6,2.4,0xa84e30) for i=0,2 do dot(s,3.6,-2+i*2.6,-1.2,0xf6e6c0,2.2,2.2) end end)
  icon('bark_charm',function(s) S.face(s,math.rad(10)) egg(s,0,0,-1.4,1.8,5.2,6.6,bark2) for i=0,4 do limb(s,1.6,-4+i*2,3,1.7,-3.4+i*1.8,-6.4,.5,.4,bark3) end for d=-1,1,2 do limb(s,2,d*1,.4,2,d*3,0,.6,.5,0x201418) end limb(s,2,-1.4,-3.4,2,1.4,-3.4,.5,.5,0x201418) limb(s,0,-2.6,4.6,0,0,9.6,.6,.6,red2) limb(s,0,2.6,4.6,0,0,9.6,.6,.6,red2) egg(s,1.4,4,4,1,2.6,1.4,0x5f9a4a) egg(s,1.4,-3.8,4.6,1,2.2,1.2,0x7ab85a) end)
  icon('east_purse',function(s) S.face(s,math.rad(16)) egg(s,0,0,-3,5,6.6,5.6,0x7a3c5a) egg(s,1.4,-1,-1.6,4,4.6,4,0x94506e) limb(s,0,0,1.8,0,0,4,3.4,2.2,0x5a2a44) limb(s,0,0,4,0,0,6.6,2,3.6,0x7a3c5a) limb(s,2.2,-2.6,4,2.2,2.6,4,.8,.8,gold) for i=0,4 do limb(s,5.2,-2.4+i*1.2,-3+i%2,5.2,-1.6+i*1.2,-2.6-i%2,.4,.4,0xf0e2c0) end egg(s,3,6.6,-7.4,1.8,1.8,.7,0xffd860) egg(s,2,-6.6,-7.6,1.8,1.8,.7,gold) end)
  icon('old_paper',function(s) S.face(s,0) quad(s,{0,-7,-7},{0,6,-8},{0,7,6},{0,-6,7},0xb8543c) quad(s,{.6,-6,-5.6},{.6,5,-6.4},{.6,5.8,4.6},{.6,-5.2,5.4},0xd0705a) for i=0,2 do limb(s,1,-6+i*5.2,-6.4,1,-5.2+i*5.2,6,.45,.45,0xf0dcb8) end tri(s,{1.2,7,6},{1.2,2.6,6.4},{1.2,6.4,1.4},0xf0dcb8) limb(s,.4,-6.6,7,.4,5,6.4,.9,.9,0x8a3c30) end)
  icon('skewer',function(s) S.face(s,0) limb(s,0,-8,-9,0,8,9,.6,.6,wood2) egg(s,0,0,0,2,3.4,3.4,0xc87a42) limb(s,0,-3,-3.4,0,3,3.4,3,3.2,0xd08a4a) tri(s,{0,3,3.6},{0,9,4},{0,4.4,9},0xb8683a) ball(s,3,-3.4,-2.6,.8,0x201828) for i=0,2 do limb(s,3.2,-1.6+i*2.2,-3+i*2.2,3.2,-3.4+i*2.2,-.8+i*2.2,.45,.45,0x7a3c24) end end)
  icon('rice_ball',function(s) S.face(s,0) for _,q in ipairs{{0,4,3.6},{-3.8,-2.6,3.8},{3.8,-2.6,3.8},{0,-1.4,4.4}} do egg(s,0,q[1],q[2],3,q[3],q[3],0xf8f2e4) end quad(s,{3.2,-3,-6.4},{3.2,3,-6.4},{3.2,2.6,-1},{3.2,-2.6,-1},0x2c3a34) for i=0,7 do dot(s,3.4,-5+i*1.4,-1+i%3*2,0xffffff,1.6,1.6) end ball(s,2.6,0,2.6,1.2,0xd8404a) end)
  icon('lantern_cake',function(s) S.face(s,math.rad(28)) egg(s,0,0,-2,7,7,3.8,0xc88a3c) egg(s,0,0,1,6.4,6.4,2.4,0xe8b050) for i=0,7 do local a=i*TAU/8 limb(s,cos(a)*2,sin(a)*2,3.2,cos(a)*6,sin(a)*6,1.6,.8,.7,0xffdf8a) end egg(s,0,0,3.4,2,2,.8,0xfff0b8) end)
  icon('paper_lantern',function(s) S.face(s,0) egg(s,0,0,-1,5.4,5.8,6.4,0xff8a3a) for i=-2,2 do local r=6*sqrt(1-(i/3.1)^2) egg(s,0,0,-1+i*2.4,r*.9,r,.55,0xd8542a) end egg(s,2.6,0,-1,3.4,2.8,4,0xffdc84) limb(s,0,0,5,0,0,6.6,2.8,2.4,dark) limb(s,0,0,-7,0,0,-8.4,2.4,2.4,dark) limb(s,0,-3,7,0,0,10.6,.5,.5,dark) limb(s,0,3,7,0,0,10.6,.5,.5,dark) limb(s,0,0,-8.6,0,0,-11,.7,1.1,red2) end)
  -- A mask shows itself without a head.
  icon('fox_mask',function(s) S.face(s,0) egg(s,0,0,-1.4,2.6,5.8,6.2,0xf6f0e4) for d=-1,1,2 do tri(s,{0,d*1.4,3.6},{0,d*5.8,2.6},{0,d*5.6,10.4},0xf6f0e4) tri(s,{.6,d*2.6,4},{.6,d*5,3.6},{.6,d*5.2,8.4},0xd8402c) limb(s,2.8,d*1.6,.2,2,d*4.2,1.8,.75,.4,0x241a28) limb(s,2.8,d*2.2,-3,2,d*5,-1.6,.5,.3,0xd8402c) end limb(s,2.4,0,-2.6,4.6,0,-4,2,1,0xfffaf0) ball(s,5.2,0,-3.6,.9,0x241a28) egg(s,2.6,0,3,.5,.8,1.4,0xd8402c) end)
  icon('oni_mask',function(s) S.face(s,0) egg(s,0,0,-1.4,2.6,6,6.4,0xc83a2e) for d=-1,1,2 do limb(s,.6,d*2.8,3.6,.6,d*4.6,10,1.9,.3,0xf0d060) limb(s,2.8,d*1.2,1.4,2.4,d*4.6,3.2,1.1,.7,0x2a1c24) ball(s,2.8,d*2.4,-.2,1.3,0xffe06a) dot(s,4,d*2.4,-.2,0x201018,1.6,1.6) limb(s,3,d*2.4,-5.6,3.4,d*2.6,-2.6,.85,.3,0xfff4dc) end egg(s,2.4,0,-4.6,.8,3.4,1,0x2a1420) egg(s,3,0,-1.6,1.2,1.6,1.3,0xe05a44) end)
  icon('frog_mask',function(s) S.face(s,0) egg(s,0,0,-1.4,2.6,6,5.8,0x6aa84e) egg(s,.4,0,4.4,3.4,4.8,1,0xe8f4f0) egg(s,.6,0,5,2.6,3.6,.7,0x7ac8dc) for i=0,6 do local y=-6+i*2 limb(s,0,y*.7,5,0,y*1.1,2.4,1,.4,0x2c3a2a) end for d=-1,1,2 do ball(s,2.4,d*2.6,.6,1.8,0xfff8e0) dot(s,4.4,d*2.6,.6,0x201828,2.4,2.8) end limb(s,2.6,0,-1.6,4.4,0,-4,2.8,1.4,0xe8b84a) limb(s,4.4,-1.6,-3.6,4.4,1.6,-3.6,.4,.4,0x7a5a24) end)
end
