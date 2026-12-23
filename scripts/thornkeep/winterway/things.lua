-- The things of The Winterway, its waterfall and its icons.
-- x points down to the right on the screen, y up to the right and z to the top. One tile is 22.6 units.
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local U=22.627
return function(k)
  local S,keep,put,thing,icon,hash,mix,mul=k.S,k.keep,k.put,k.thing,k.icon,k.hash,k.mix,k.mul
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local copper,copper2,copper3,green,green2=0xb8703a,0xe0a05c,0x7c4526,0x3f8a74,0x6cc0a2
  local ice,ice2,ice3,frost=0x7cc4ec,0xb4e4fb,0x4a8cc4,0xeefaff
  local rock,rock2,rock3=0x5a5262,0x776d7c,0x3d3744
  local silk,silk2,silk3=0xe9e4f3,0xbab2ca,0x8b829c
  local gold,gold2,bone=0xe8b84a,0xa87a30,0xe6dac0
  local red,red2=0xa8283e,0x6e1a2c
  local clay,clay2,clay3=0xa8764a,0xc89460,0x6e4a2e
  local scale,scale2=0x2f7a58,0x52a870
  local function fine(name,w,h,fn,o) o=o or {} thing(name,w,h,fn,{density=2,foot=o.foot,grain=o.grain or 31,outline=o.outline,ink=o.ink}) end
  local function thread(s,x1,y1,z1,x2,y2,z2,sag,r,c,n)
    n=n or 5
    local x,y,z=x1,y1,z1
    for i=1,n do
      local u=i/n
      local a,b,d=x1+(x2-x1)*u,y1+(y2-y1)*u,z1+(z2-z1)*u-sin(u*pi)*sag
      limb(s,x,y,z,a,b,d,r,r,c) x,y,z=a,b,d
    end
  end
  -- A bent row of limbs through the points of a list {x,y,z,r}.
  local function bend(s,p,c,n)
    n=n or 6
    local ax,ay,az,ar
    for i=1,#p-1 do
      local a,b,d,e=p[max(1,i-1)],p[i],p[i+1],p[min(#p,i+2)]
      for j=0,n do
        local t=j/n
        local function m(q) return .5*(2*b[q]+(d[q]-a[q])*t+(2*a[q]-5*b[q]+4*d[q]-e[q])*t*t+(3*b[q]-a[q]-3*d[q]+e[q])*t*t*t) end
        local x,y,z,r=m(1),m(2),m(3),max(.3,b[4]+(d[4]-b[4])*t)
        if ax then limb(s,ax,ay,az,x,y,z,ar,r,type(c)=='function' and c((i-1+t)/(#p-1),(i-1)*(n+1)+j) or c) end
        ax,ay,az,ar=x,y,z,r
      end
    end
  end
  -- The two signs in one round of metal: a spindle for the spider people and a snake for the snake people. The round looks along -y.
  local function crest(s,x,y,z,r,rim,field,a,b)
    for i=0,17 do local u,v=i*pi/9,(i+1)*pi/9 limb(s,x+cos(u)*r,y,z+sin(u)*r,x+cos(v)*r,y,z+sin(v)*r,r*.13,r*.13,rim) end
    egg(s,x,y+r*.1,z,r*.95,r*.12,r*.95,field)
    limb(s,x-r*.42,y-r*.2,z-r*.66,x-r*.42,y-r*.2,z+r*.66,r*.05,r*.05,a) limb(s,x-r*.42,y-r*.24,z+r*.12,x-r*.42,y-r*.24,z-r*.42,r*.2,r*.06,a)
    local px,pz
    for i=0,14 do local u=i/14 local q,w=x+r*.36+sin(u*pi*3)*r*.24,z-r*.62+u*r*1.24 if px then limb(s,px,y-r*.22,pz,q,y-r*.22,w,r*.1,r*.1,b) end px,pz=q,w end
    ball(s,px,y-r*.24,pz,r*.17,b)
  end

  -- The doors on the land -------------------------------------------------------------
  -- Both look to the lower left, where the path comes from. A leaf stands open at each side.
  for _,name in ipairs{'winter_door_c','winter_door_i'} do fine(name,150,132,function(s)
    local cold=name=='winter_door_i'
    local a,b,c=cold and 0x4b5a74 or 0x5c4a48,cold and 0x6d7f9c or 0x7a6460,cold and 0x35415a or 0x40332f
    -- The rock around the door.
    for i=0,46 do
      local u=i/46*pi
      local far=hash(i,1,201)
      -- The rock is low at both ends and joins the ground there.
      local r=20+far*8
      local x,y=cos(u)*r*1.12,4+sin(u)*r*.6
      local h=9+sin(u)^.7*30+hash(i,2,201)*8
      egg(s,x,y,h*.36,8.2,7.4,h*.62,i%3==0 and a or i%3==1 and b or c)
      if hash(i,3,201)>.4 then egg(s,x*1.04,y-3,h*(.3+hash(i,4,201)*.5),5.4,4.6,4.4,i%2==0 and b or a) end
      if i%5==0 then egg(s,x*1.22,y+hash(i,5,201)*4,2,5.4,4.4,4.4,c) end
    end
    egg(s,0,9,28,21,13,24,a) egg(s,0,8,46,14,9,9,b)
    -- The dark way in, with two steps and a light far inside.
    box(s,0,-2,14,21,14,29,0x0c0911) box(s,0,-8.8,14.4,20,1.4,27,0x0c0911)
    egg(s,0,-9.8,12,7,1,9,cold and 0x16283c or 0x2c1610) egg(s,0,-10.2,10,3.6,.8,5,cold and 0x2f6a94 or 0x7a3a1a,true) egg(s,0,-10.6,9,1.6,.6,2.4,cold and 0x9fe4ff or 0xffb868,true)
    box(s,0,-12.4,1,22,5,2,rock2) box(s,0,-15.4,.6,25,5,1.4,rock)
    local post,post2,cap=cold and ice3 or copper3,cold and ice or copper,cold and ice2 or copper2
    for d=-1,1,2 do
      box(s,d*13.4,-9.4,2.6,8,8,5.2,rock2) box(s,d*13.4,-9.4,16.6,5.6,5.6,24,post2) for i=0,3 do box(s,d*13.4,-9.4,8+i*6.6,6.6,6.6,1.5,i%2==0 and post or cap) end
      box(s,d*13.4,-9.4,30,8,8,3.4,cap) ball(s,d*13.4,-9.4,34,3.2,cold and frost or green2)
      -- The open leaf with its studs.
      local t=d<0 and .86 or -1.32
      local x,y=d<0 and -20.4 or 19,d<0 and -14.6 or -16.4
      box(s,x,y,13.6,13.4,1.6,25,cold and 0x5fa8d4 or 0x94562c,t)
      for i=0,2 do for j=0,2 do local q=(j-1)*4.2 ball(s,x+cos(t)*q+(d>0 and -.8 or .4),y+sin(t)*q-1.4,5.4+i*8,.9,cold and frost or i==1 and green2 or copper2) end end
    end
    box(s,0,-9.4,31.6,29,6.6,4.6,post2) box(s,0,-9.4,34.6,31,7.4,1.5,cap)
    crest(s,0,-13.4,40.4,7.6,cap,cold and 0x27466a or 0x4a2c20,cold and frost or silk,cold and ice2 or green2)
    if cold then
      for i=0,10 do local x=-13+i*2.6 limb(s,x,-13,29.6,x,-13,29.6-3-hash(i,1,202)*8,.95,.15,i%2==0 and ice2 or frost,true) end
      for i=0,24 do local u=hash(i,1,203)*2-1 local v=hash(i,2,203) egg(s,u*26,4+v*8,46-abs(u)*24+v*4,5,4.4,2,frost) end
      for i=0,16 do local u=i*2.4 egg(s,cos(u)*26,-9+sin(u)*8,.6,5.4,4.4,1.8,i%2==0 and frost or 0xcfe2ee) end
    else
      -- Green water ran from the metal for a hundred years.
      for i=0,12 do local x=-13+i*2.2 limb(s,x,-13,29.4,x,-13,29.4-2-hash(i,1,204)*9,.6,.2,i%2==0 and green or green2) end
      for i=0,12 do local u=i*2.4 egg(s,cos(u)*25,-10+sin(u)*8,.6,3.4,2.8,1.6,i%3==0 and green or i%3==1 and rock2 or rock) end
      for i=0,9 do local u=hash(i,1,205)*2-1 egg(s,u*20,2,50-abs(u)*20,4.4,3.6,2,i%2==0 and 0x5c7438 or 0x7a9044) end
    end
  end,{foot=34}) end

  -- The gates inside the road ----------------------------------------------------------------
  -- A post stands at each side. Each tile between them has its own piece of the beam, so a body can walk below it.
  for _,q in ipairs{{'c',copper3,copper,copper2,green,green2},{'i',ice3,ice,ice2,0x5a7fb0,frost}} do
    local n,a,b,c,d,e=q[1],q[2],q[3],q[4],q[5],q[6]
    fine('winter_post_'..n,46,112,function(s)
      box(s,0,0,3,20,20,6,rock3) box(s,0,0,7,17.6,17.6,3,rock2)
      if n=='c' then
        for i=0,8 do box(s,0,0,11.4+i*6,13.4-i*.24,13.4-i*.24,6.2,i%3==1 and mul(d,1.05) or b) box(s,0,0,14.2+i*6,14.2-i*.24,14.2-i*.24,1,i%2==0 and c or a) end
        for i=0,5 do for f=0,1 do local z=16+i*8 if f==0 then ball(s,-3.6+i%2*7.2,-7.2,z,1.1,e) else ball(s,7.2,-3.6+i%2*7.2,z,1.1,c) end end end
        for i=0,7 do local x=-6+i*1.7 limb(s,x,-7.2,62,x,-7.4,62-6-hash(i,1,211)*20,.7,.2,i%2==0 and e or d) limb(s,7.2,x,62,7.4,x,62-6-hash(i,2,211)*20,.7,.2,i%2==0 and d or e) end
      else
        for i=0,8 do local w=13.6-abs(i-4)*.5 box(s,0,0,11.4+i*6,w,w,6.4,i%2==0 and b or a,(i%2-.5)*.14) end
        for i=0,8 do local x=-5+hash(i,1,212)*10 local z=10+hash(i,2,212)*34 limb(s,x,-7,z,x+1.4,-7,z+12+hash(i,3,212)*12,.8,.2,c,true) limb(s,7,x,z,7,x+1,z+10+hash(i,4,212)*12,.6,.2,e) end
      end
      box(s,0,0,66,18,18,4,c) box(s,0,0,69.6,20,20,3,b) box(s,0,0,73,14,14,4,a)
      -- A bowl of light on the top.
      egg(s,0,0,76.6,7.4,7.4,2.6,c) if n=='c' then for i=0,9 do local u=i*2.4 ball(s,cos(u)*sqrt(i)*1.7,sin(u)*sqrt(i)*1.7,78.6+i%3,1.9,i%3==0 and 0xff8a34 or 0xffd070,true) end
      else for i=0,6 do local u=i*2.4 limb(s,cos(u)*sqrt(i)*1.6,sin(u)*sqrt(i)*1.6,77,cos(u)*sqrt(i)*2.6,sin(u)*sqrt(i)*2.6,84-i,1.7,.2,i%2==0 and 0x9fe6ff or frost,true) end end
    end,{foot=18})
    for v=1,2 do fine('winter_'..(v==1 and 'beam_' or 'crest_')..n,46,124,function(s)
      box(s,0,0,62,8.4,U+.8,8,b) box(s,0,0,66.6,10.4,U+.8,2,c) box(s,0,0,57.4,9.4,U+.8,1.6,a)
      for i=0,3 do box(s,4.6,-U/2+U/8+i*U/4,62,.9,2.6,5.4,i%2==0 and d or a) end
      if n=='i' then for i=0,6 do local y=-10+i*3.2 limb(s,3,y,57,3,y,57-3-hash(i,v,213)*13,1.2,.2,i%2==0 and c or e,true) end for i=0,6 do egg(s,0,-10+i*3.3,68,4.6,3,1.4,e) end
      else for i=0,6 do local y=-10+i*3.2 limb(s,4.8,y,58,4.8,y,58-1-hash(i,v,214)*7,.6,.2,i%2==0 and d or e) end end
      if v==2 then
        -- The round with both signs hangs in the middle of the beam. It looks along the way.
        local r=11
        for i=0,19 do local u,w=i*pi/10,(i+1)*pi/10 limb(s,5.4,cos(u)*r,76+sin(u)*r,5.4,cos(w)*r,76+sin(w)*r,1.5,1.5,c) end
        egg(s,4,0,76,1,r,r,n=='c' and 0x4a2c20 or 0x27466a)
        limb(s,6,-4.6,69,6,-4.6,83,.6,.6,silk) limb(s,6.4,-4.6,78,6.4,-4.6,72,2.3,.7,silk)
        local py,pz for i=0,14 do local u=i/14 local y,z=4+sin(u*pi*3)*2.8,69+u*14 if py then limb(s,6.2,py,pz,6.2,y,z,1.1,1.1,n=='c' and green2 or ice2) end py,pz=y,z end ball(s,6.6,py,pz,1.9,n=='c' and green2 or ice2)
      end
    end,{foot=14,outline=true}) end
  end

  -- The war ------------------------------------------------------------------------------------
  -- The banner of the people that holds a place. The cloth faces the viewer.
  for _,q in ipairs{{'silk',red,red2,0xd23a52,silk},{'coil',0x23684a,0x164a34,0x3a9264,gold},{'peace',0xe8e2d0,0xb4aa94,0xf8f4e6,gold}} do fine('winter_flag_'..q[1],58,96,function(s)
    local c,dark,light,sign=q[2],q[3],q[4],q[5]
    for i=0,5 do local u=i*pi/3 egg(s,cos(u)*4.6,sin(u)*4.6,1.6,4,4,2.6,i%2==0 and rock2 or rock) end
    limb(s,0,0,0,0,0,70,1.5,1.1,0x5a3f30) limb(s,-10,-10,64,10,10,64,1.1,1.1,0x6b4a34) for d=-1,1,2 do ball(s,d*10.4,d*10.4,64,1.8,gold) end
    limb(s,0,0,70,0,0,77,1.9,.3,gold)
    local function p(u,z) local w=sin(u*3.4+z*.09)*1.1 return {u*9+w+1.6,u*9-w-1.6,z} end
    for i=0,7 do for j=0,9 do
      local a,b=-1+i/4,-1+(i+1)/4
      local z,y=63-j*3.6,63-(j+1)*3.6
      if j==9 then y=y-(i%2==0 and 5 or 1) end
      local shade=.86+.2*sin(a*3.4+z*.09)
      quad(s,p(a,z),p(b,z),p(b,y),p(a,y),mul((i==0 or i==7 or j==0) and light or j>7 and dark or c,shade))
    end end
    local function at(u,z,o) return u*.707+(o or 2.6),u*.707-(o or 2.6),z end
    local function draw(u,z,v,w,r,r2) local a,b,d=at(u,z) local e,f,g=at(v,w) limb(s,a,b,d,e,f,g,r,r2 or r,sign) end
    if q[1]=='silk' then
      draw(0,58,0,34,.8) draw(0,51,0,44,3.4,3.2) draw(0,44,0,36,3.2,.8) for i=0,3 do for d=-1,1,2 do draw(d*2,50-i*2.6,d*8,54-i*5,.7,.6) draw(d*8,54-i*5,d*9.4,48-i*5.4,.6,.3) end end
    elseif q[1]=='coil' then
      local pu,pz for i=0,26 do local u=i/26 local a,z=sin(u*pi*3.4)*(6.4-u*2),33+u*22 if pu then draw(pu,pz,a,z,1.7-u*.3) end pu,pz=a,z end local a,b,d=at(pu,pz) ball(s,a,b,d,2.6,sign) draw(pu,pz+1,pu+2.4,pz+4.4,.5,.2)
    else
      local a,b,d=at(0,46) egg(s,a,b,d,5,5,7.4,sign) egg(s,a+1,b-1,d+1,3.4,3.4,5,0xfff0b0) for d=-1,1,2 do draw(d*6.4,38,d*8.6,50,.8,.5) draw(d*8.6,50,d*5,57,.5,.3) end
    end
  end,{foot=10}) end
  -- The low wall at both sides of the bridge.
  fine('winter_rail_1',42,34,function(s) box(s,0,0,4.6,U+.6,6.4,9.2,0x767888) box(s,0,0,10,U+.6,8,2,0xa6a7b4) for i=0,2 do box(s,-7.4+i*7.4,-3.5,4.6,4,.8,5,0x555766) end end,{foot=13})
  fine('winter_rail_2',42,34,function(s) box(s,-6,0,4.6,10.6,6.4,9.2,0x767888) box(s,-6,0,10,10.6,8,2,0xa6a7b4) for i=0,5 do egg(s,2+hash(i,1,221)*8,-3+hash(i,2,221)*6,1.4+hash(i,3,221)*2,2.6,2.4,2,i%2==0 and 0x767888 or 0x8d8f9e) end end,{foot=13})
  fine('winter_rail_3',42,52,function(s) box(s,0,0,4.6,U+.6,6.4,9.2,0x767888) box(s,0,0,8,10,10,16,0x868898) box(s,0,0,17,12,12,2.4,0xb0b1bd) ball(s,0,0,21.4,3.4,copper2) limb(s,0,0,23,0,0,27,1,.2,green2) end,{foot=13})
  -- A rod of copper. The Storm Spirit cannot leave metal alone.
  fine('winter_rod',36,112,function(s)
    for i=0,6 do local u=i*.9 egg(s,cos(u)*4.4,sin(u)*4.4,1.4,3.4,3.4,2.4,i%2==0 and rock2 or rock) end
    limb(s,0,0,2,0,0,78,1.7,1,copper) for i=0,8 do limb(s,0,0,8+i*7,0,0,10+i*7,2.4-i*.13,2.4-i*.13,i%2==0 and green or copper2) end
    ball(s,0,0,81,3.4,copper2) limb(s,0,0,83,0,0,93,1,.15,0xf4d49a) for i=0,3 do local u=i*pi/2+.4 limb(s,0,0,74,cos(u)*6,sin(u)*6,80,.7,.3,copper2) end
  end,{foot=10})
  -- A pillar of rock. It stops the gaze of a Deep Eye.
  for v=1,2 do fine('winter_column_'..v,48,108,function(s)
    limb(s,0,0,0,.6,.4,40,7.4,4.6,rock3) limb(s,.6,.4,40,-.4,.6,80,4.6,7,rock)
    for i=0,16 do
      local z=3+i*4.7
      local u,r=i*2.4+v,8.2-sin(i/16*pi)*3
      egg(s,cos(u)*r*.42,sin(u)*r*.42,z,r*(.74+hash(i,v,231)*.2),r*.78,5.4+hash(i,v,232)*4,i%4==0 and rock3 or i%4==1 and 0x665d70 or i%4==2 and rock or rock2)
    end
    for i=0,8 do local u=i*2.4 egg(s,cos(u)*8,sin(u)*8,1.6,3.6,3.2,2.6,i%2==0 and rock or rock2) end
    for i=0,4 do local u=i*1.3+v local z=20+i*11 limb(s,cos(u)*7,sin(u)*7,z,cos(u)*8.6,sin(u)*8.6,z+7,1.6,.3,0x7a5cff,true) end
  end,{foot=14}) end

  -- The camp of the spider people ------------------------------------------------------------------
  -- A tent of silk hangs between bent poles.
  for v=1,2 do fine('silk_tent_'..v,96,92,function(s)
    local x0=v==1 and 0 or 1
    for i=0,16 do local u=i/16 local r=17*(1-u^2.4)*(.94+.06*sin(u*9))+1 egg(s,0,0,2+u*36,r,r,3.2,i%5==4 and 0xc4bbd4 or 0xe2dbee) end
    for i=0,13 do local a=i*pi/7 limb(s,cos(a)*17.6,sin(a)*17.6,3,cos(a)*5,sin(a)*5,34,1.5,.9,i%2==0 and 0xf2eefa or 0xcdc4dc) end
    for i=0,6 do local a=i*2*pi/7+.5 bend(s,{{cos(a)*21,sin(a)*21,0,1.2},{cos(a)*17.4,sin(a)*17.4,18,1.1},{cos(a)*8,sin(a)*8,37,.9},{cos(a)*2,sin(a)*2,47,.5}},i%2==0 and 0x4a3444 or 0x5c4152,5) end
    -- The door on the side of the viewer, with a red cloth.
    local dx,dy=v==1 and .92 or .3,v==1 and -.3 or -.95
    egg(s,dx*13,dy*13,9,7.4,7.4,11.4,0x140d18) egg(s,dx*16,dy*16,8,5,5,8.6,0x140d18) egg(s,dx*19,dy*19,5.4,2.2,2.2,3,0xff8a5a,true)
    for i=0,4 do local a=(i-2)*2.2 limb(s,dx*18-dy*a,dy*18+dx*a,19-abs(i-2)*1.2,dx*19-dy*a*1.3,dy*19+dx*a*1.3,12-i%2*3,1.2,.6,i%2==0 and red or red2) end
    for i=0,8 do local a=i*2.4 local r=12+i%3*3 thread(s,cos(a)*r*.7,sin(a)*r*.7,26-i%3*5,cos(a)*24,sin(a)*24,0,2,.4,silk,3) end
    thread(s,0,0,44,14,14,30,5,.4,silk,4) limb(s,0,0,44,0,0,50,1.4,.3,gold)
  end,{foot=24}) end
  -- What a hunt brought home hangs on a frame.
  fine('silk_rack',66,66,function(s)
    for d=-1,1,2 do limb(s,d*12,3,0,d*12,0,33,1.4,1.1,0x5a3f30) limb(s,d*12,-4,0,d*12,0,33,1.3,1,0x4a3228) end
    limb(s,-14.4,0,32,14.4,0,32,1.2,1.2,0x6b4a34)
    for i=0,3 do local x=-9+i*6 local l=6+hash(i,1,241)*6 thread(s,x,0,32,x,0,32-l,0,.35,silk2,1) limb(s,x,0,32-l,x,0,28-l,1,2.5,silk2) limb(s,x,0,28-l,x,0,21-l,2.5,1.1,i%2==0 and silk or 0xcfc7dc) limb(s,x-2.2,-1,26-l,x+2.2,-1,25-l,.4,.4,silk3) end
    thread(s,-14,0,32,-20,-8,0,2,.35,silk2) thread(s,14,0,32,20,8,0,2,.35,silk)
  end,{foot=14})
  -- The seat of the Silk Matron: eight legs of dark wood hold a red cushion.
  fine('silk_throne',104,112,function(s)
    egg(s,0,0,1.6,20,18,3,0x3a2f42) egg(s,0,0,4,16,14.6,2.4,0x52435c)
    for i=0,7 do
      local a=(i-3.5)*.42+pi*.75
      local r=i%7==0 and 12 or 14
      bend(s,{{cos(a)*r,sin(a)*r,4,2},{cos(a)*(r+7),sin(a)*(r+7),24+i%2*3,1.8},{cos(a)*(r+1),sin(a)*(r+1),50+4*sin(i*.45)*2,1.4},{cos(a)*(r-6),sin(a)*(r-6),62+sin(i/7*pi)*14,.3}},function(_,j) return j%5==0 and gold or i%2==0 and 0x33202f or 0x44293c end,5)
    end
    egg(s,-1,1,10,11,10.4,5.4,red2) egg(s,0,0,13.4,10.4,9.8,3.6,red) egg(s,1.4,-1.4,15.6,7,6.6,1.6,0xc93a52)
    -- A web closes the back.
    local n=9
    local function at(i,r) local a=i*2*pi/n return -7.4+cos(a)*r*.707,7.4+cos(a)*r*.707,38+sin(a)*r end
    for i=0,n-1 do local x,y,z=at(i,19) local a,b,c=at(i,1) limb(s,x,y,z,a,b,c,.5,.5,silk) for r=1,4 do local a,b,c=at(i,r*4.6) local d,e,f=at(i+1,r*4.6) limb(s,a,b,c,d,e,f,.38,.38,r%2==0 and silk or silk2) end end
    egg(s,-6.4,6.4,38,2.6,2.6,3.4,gold)
    for d=-1,1,2 do ball(s,d*10+3,d*10-3,18,2.6,gold) end
  end,{foot=22})

  -- The camp of the snake people ---------------------------------------------------------------------
  -- A round house of clay keeps the heat of the ground.
  for v=1,2 do fine('coil_house_'..v,96,82,function(s)
    for i=0,15 do local u=i/15 local r=18.4*sqrt(1-(u*.92)^2)+1 egg(s,0,0,2+u*27,r,r,2.8,i%5==4 and gold2 or i%2==0 and clay or 0xb48256) end
    -- A long snake of green tiles goes around the wall.
    local px,py,pz for i=0,44 do local a=i/44*pi*2.6+v*2 local z=9+3*sin(i*.55)+i*.16 local r=18.4*sqrt(max(0,1-((z-2)/27*.92)^2))+1.4 local x,y=cos(a)*r,sin(a)*r if px then limb(s,px,py,pz,x,y,z,1.7,1.7,i%4==0 and gold or i%2==0 and scale or scale2) end px,py,pz=x,y,z end
    local dx,dy=v==1 and .4 or .95,v==1 and -.92 or -.3
    egg(s,dx*13.4,dy*13.4,8,7,7,8.6,clay3) egg(s,dx*15.4,dy*15.4,7.4,5.4,5.4,7,0x1c100c) egg(s,dx*17.4,dy*17.4,4.6,2.4,2.4,2.6,0xff9a44,true)
    egg(s,0,0,30,4.6,4.6,2.4,clay3) egg(s,0,0,31.4,3,3,1.2,0x2a1610)
    for i=0,7 do local a=i*2.4 egg(s,cos(a)*20,sin(a)*20,1,3,2.6,1.6,i%2==0 and clay2 or clay3) end
  end,{foot=22}) end
  -- Baskets. A guard of the snake people sleeps in the large one.
  for v=1,2 do fine('coil_basket_'..v,46,50,function(s)
    local r=v==1 and 9.4 or 7
    local h=v==1 and 17 or 12
    for i=0,h do local u=i/h local w=r*(.78+.3*sin(u*pi*.86)) egg(s,0,0,1+i,w,w,1.1,i%3==0 and 0x9a6c38 or i%3==1 and 0xc8944e or 0xb27f42) end
    if v==1 then egg(s,1.6,-1.6,h+2.6,r*.94,r*.94,1.6,0xd8a860) egg(s,1.6,-1.6,h+4.4,2.4,2.4,1.4,gold) for i=0,5 do local a=i*pi/3 limb(s,cos(a)*r*.98,sin(a)*r*.98,h*.5,cos(a+.5)*r,sin(a+.5)*r,h*.66,.7,.7,scale) end
    else egg(s,0,0,h+1,r*.8,r*.8,1,0x2a1a10) for i=0,6 do local a=i*2.4 egg(s,cos(a)*3.4,sin(a)*3.4,h+1.8,2,2,1.6,i%3==0 and 0xd8483a or i%3==1 and 0xe8b84a or 0xb03a4a) end end
  end,{foot=12}) end
  -- A standing stone with a snake of gold.
  fine('coil_stone',46,86,function(s)
    egg(s,0,0,1,12,11,3,clay3) for i=0,18 do local u=i/18 local w=8.6-u*u*4 box(s,0,0,2+u*48,w*1.7,w*1.2,3.2,mul(0x7c6a5c,.84+hash(i,1,251)*.3),0) end
    local px,py,pz for i=0,52 do local u=i/52 local a=u*pi*6.4+.6 local r=9.4-u*u*3.6 local x,y,z=cos(a)*r,sin(a)*r*.82,6+u*44 if px then limb(s,px,py,pz,x,y,z,1.9-u*.4,1.9-u*.4,i%5==0 and scale2 or i%2==0 and gold or 0xd09a38) end px,py,pz=x,y,z end
    egg(s,px+1,py-1,pz+3.4,4,4,2.6,gold) dot(s,px+3.6,py-2,pz+4,0xff4a3a,5,2,2) dot(s,px+2,py-3.6,pz+4,0xff4a3a,5,2,2)
  end,{foot=12})
  -- A bowl of fire on the back of three snakes. The moving flame of a brazier stands in it.
  fine('coil_fire',46,44,function(s)
    egg(s,0,0,1,9.4,9,2,clay3)
    for i=0,2 do local a=i*2.094+.4 bend(s,{{cos(a)*8.4,sin(a)*8.4,1.4,1.6},{cos(a)*4,sin(a)*4,6,1.7},{cos(a+.9)*7,sin(a+.9)*7,11,1.4},{cos(a+.4)*9.4,sin(a+.4)*9.4,17.4,1.5}},function(_,j) return j%3==0 and gold or scale end,5) end
    for i=0,4 do egg(s,0,0,11+i*1.1,5+i*.9,5+i*.9,1,i==4 and gold or gold2) end
    egg(s,0,0,16,7.4,7.4,.8,0x3a1c14) for i=0,11 do local a,r=i*2.4,sqrt(i)*1.9 ball(s,cos(a)*r,sin(a)*r,16.4,1.5,i%3==0 and 0x6a2a18 or 0xf0702a,i%3>0) end
  end,{foot=12})
  -- Stones that hold the heat of the deep ground.
  for v=1,2 do fine('coil_warm_'..v,42,28,function(s)
    for i=0,6 do local a=i*2.4+v local r=sqrt(i)*3.6 local h=2+hash(i,v,261)*2.4 egg(s,cos(a)*r,sin(a)*r,h*.6,3.6,3.2,h,i%2==0 and 0x4a3834 or 0x5c4640) egg(s,cos(a)*r+.7,sin(a)*r-.7,h*1.34,2.3,2,1.3,i%3==0 and 0xffb04a or 0xe8622a,true) end
  end,{foot=11}) end
  -- The seat of the Coil Mother: a snake of stone lies in rings, and its hood is the back of the seat.
  fine('coil_throne',112,118,function(s)
    egg(s,0,0,1.4,22,20,2.6,clay3)
    for q=0,2 do local r,z=19-q*4.4,4.6+q*5.6 for i=0,27 do local a,b=i*pi/14,(i+1)*pi/14 limb(s,cos(a)*r,sin(a)*r,z,cos(b)*r,sin(b)*r,z,4.6-q*.4,4.6-q*.4,(i+q)%7==0 and gold or (i+q)%2==0 and scale or 0x3f9264) end end
    egg(s,1,-1,17.4,9,9,2.4,0x2c5a8a) egg(s,1.6,-1.6,19,7.4,7.4,1.4,0x4a86c0)
    bend(s,{{-12,12,16,5.4},{-13,13,34,5.4},{-10,10,56,4.8},{-4,4,68,4},{2,-2,70,3}},function(_,j) return j%4==0 and gold or j%2==0 and scale or 0x3f9264 end,6)
    -- The hood, with an eye of gold on each side.
    for i=0,12 do local u=i/12 local w=15*sin(u*pi*.94+.1)^.8 local z=34+u*32 local t=9.6-abs(u-.5)*3 limb(s,-t-w*.707,t-w*.707,z,-t+w*.707,t+w*.707,z,1.9,1.9,i%3==0 and scale2 or 0x2f7a58) end
    for d=-1,1,2 do egg(s,-6.4+d*7,6.4+d*7,52,2.6,2.6,4.6,gold) egg(s,-5.4+d*7,5.4+d*7,52,1.4,1.4,2.8,0x1c1220) end
    egg(s,2,-2,70,5.4,5.4,4,0x3f9264) for d=-1,1,2 do dot(s,6+d*2.6,-6+d*2.6,71.4,0xffd24a,5,3,3) limb(s,5+d*2,-5+d*2,67.6,5.4+d*2.2,-5.4+d*2.2,63,.9,.15,bone) end
  end,{foot=24})

  -- The nest of the Deep Eye ----------------------------------------------------------------------------
  for _,name in ipairs{'winter_nest','winter_nest_empty'} do fine(name,72,58,function(s)
    for i=0,30 do local a=i*2.4 local r=9+hash(i,1,271)*8 local b=a+1.2+hash(i,2,271) limb(s,cos(a)*r,sin(a)*r,1.6+hash(i,3,271)*4,cos(b)*r*1.1,sin(b)*r*1.1,2+hash(i,4,271)*5,1,.5,i%3==0 and 0x6b4a34 or i%3==1 and 0x8d8896 or 0x4a3a40) end
    egg(s,0,0,1.6,11,10,1.6,0x2c2430)
    for i=0,5 do local a=i*1.05+.3 limb(s,cos(a)*15,sin(a)*15,0,cos(a)*18,sin(a)*18,8+hash(i,5,271)*8,2.2,.3,i%2==0 and 0x7a5cff or 0x5a3ad0,true) end
    if name=='winter_nest' then
      egg(s,0,0,13,7.4,7.4,10.4,0xe8dcb8) egg(s,1.6,-1.6,15,5.4,5.4,7.4,0xfbf4dc,true)
      -- Half of the shell shows threads, and the other half shows scales.
      for i=0,6 do local a=-.6+i*.24 thread(s,cos(a)*7.2-1,sin(a)*7.2-2,6+i,cos(a+.9)*5-1,sin(a+.9)*5-2,21-i,-1.4,.36,0x9c8c74,3) end
      for i=0,8 do local a=-2.2+i%3*.34 local z=8+floor(i/3)*4.4 egg(s,cos(a)*7.4,sin(a)*7.4,z,1.5,1.5,1.7,i%2==0 and 0xd8b45a or 0x7cb48c) end
    else for i=0,5 do local a=i*1.1 egg(s,cos(a)*5,sin(a)*5,3,1.6,1.4,.7,0xe8dcb8) end end
  end,{foot=20}) end

  -- The waterfall. One picture shows the width of a tile on the wall that looks to the lower left. Six pictures make the water fall.
  -- The upper part comes from a split in the wall, and the lower part goes into the dark.
  do
    local H,P=182,72
    local dark,mid,light,white=0x2c5a80,0x5898c2,0xa8daf0,0xf2fbff
    for f=0,5 do
      local s=S.new(34,H+20,0,H) s.density=2
      for x=0,32 do
        local u=x/32
        -- The threads repeat after 32 pixels, so no seam runs between two tiles.
        local c0=x%32
        local thread,rope=floor(c0/2),floor(c0/8)
        local n,m=hash(thread,0,281),hash(rope,1,282)
        local body=.78+.3*hash(thread,2,284)+.16*sin((c0+4)*pi/8)
        for y=0,H-1 do
          -- Long threads of water fall with one speed, so the picture repeats after six steps.
          local v=y-floor(f*P/6)
          local q=((v+floor(n*P))%P)/P
          local w=((v+floor(m*P))%P)/P
          local c=q<.07 and white or q<.24 and light or q<.52 and mid or dark
          if w<.3 and c==dark then c=mid elseif w<.12 then c=light end
          local deep=y/H
          c=mul(c,body*(deep>.3 and max(.12,1-(deep-.3)*1.25) or 1))
          -- The water is white where it leaves the rock.
          if y<9+n*8 then c=mix(c,white,.55*(1-y/18)) end
          local a=q>.8 and w>.5 and 176 or 246
          if y<n*4 then a=0 end
          if deep>.62 then a=floor(a*max(0,1-(deep-.62)/.32)) end
          -- The wall runs down to the right on the screen.
          if a>12 then put(s,x,floor(y+u*16),c,a) end
        end
      end
      keep('winter_fall_'..f,s,true)
    end
    -- The scene draws the pictures above. The thing on the map needs a picture of its own, and it is one drop.
    local s=S.new(3,3,1,1) put(s,1,1,0xb8e2f4,255) for _,name in ipairs{'winter_fall','winter_fall_l','winter_fall_r'} do keep(name,s,true) end
  end

  -- Icons ---------------------------------------------------------------------------------------------
  -- The second ember is a coal that a leg and a snake hold.
  icon('ember_2',function(s)
    egg(s,0,0,-1,4.4,4.2,4.6,0xc8381a,true) egg(s,.6,-.6,.2,3.2,3,3.4,0xff8a2a,true) egg(s,1.2,-1.2,1.2,1.8,1.7,1.9,0xffe08a,true)
    local ax,ay,az for i=0,26 do local u=i/26 local a=u*pi*2.2-.4 local r=5.4 local x,y,z=cos(a)*r,sin(a)*r,-5.4+u*9 if ax then limb(s,ax,ay,az,x,y,z,1.3,1.3,i%4==0 and gold or 0x2f8258) end ax,ay,az=x,y,z end ball(s,ax,ay,az,1.7,0x3f9a68)
    for d=0,2 do local a=2.2+d*.8 limb(s,cos(a)*4.4,sin(a)*4.4,-5.4,cos(a)*7.4,sin(a)*7.4,1.4+d*.8,.9,.8,0x5a3148) limb(s,cos(a)*7.4,sin(a)*7.4,1.4+d*.8,cos(a)*3.4,sin(a)*3.4,6.6,.8,.2,0x8a3a50) end
  end,{grain=132})
  icon('first_egg',function(s)
    egg(s,0,0,-.4,4.8,4.8,6.6,0xe0d2a8) egg(s,1,-1,.8,3.4,3.4,4.8,0xfbf4dc)
    for i=0,4 do local a=-.4+i*.3 thread(s,cos(a)*4.7,sin(a)*4.7,-3+i,cos(a+.8)*3.4,sin(a+.8)*3.4,4.6-i*.8,-.8,.3,0x8a7860,3) end
    for i=0,7 do local a=-2+i%3*.4 local z=-4+floor(i/3)*3 egg(s,cos(a)*4.7,sin(a)*4.7,z,1,1,1.2,i%2==0 and 0xd8a83a or 0x5aa27a) end
  end,{grain=133})
  icon('coil_fang',function(s) S.face(s,0) for d=-1,1,2 do bend(s,{{0,d*2.6,6,1.9},{.6,d*3.6,1,1.5},{0,d*2.8,-6.4,.2}},function(u) return u<.18 and 0xc86a5a or u>.8 and 0xb8e05a or bone end,6) end end,{grain=134})
  icon('deep_lens',function(s)
    S.face(s,0) for i=0,13 do local a=i*pi/7 ball(s,0,cos(a)*6,sin(a)*6,1.1,i%2==0 and 0x4a526b or 0x687290) end
    egg(s,0,0,0,1.8,5.6,5.6,0x5a2aa0) egg(s,1,0,0,1.6,4,4,0xb070ff,true) egg(s,2,0,0,1,1.7,1.9,0x180c2a) dot(s,3,-1.8,2,0xffffff,3,2,2)
  end,{grain=135})
  icon('spirit_core',function(s)
    for i=0,7 do local a=i*2.4 local z=-5+i*1.4 local c=({0xe2a24a,0x8fdcff,0xff7a3a,0x9aa8ff})[i%4+1] limb(s,0,0,z*.4,cos(a)*4.8,sin(a)*4.8,z,2.2,.3,c,true) end
    ball(s,.6,-.6,.4,2.8,0xffffff,true)
  end,{grain=136})
end
