-- The pictures of the pack sails: the ground of the sea, the masts of the wreck, the fire basket, fish, smoke, dark water and the icons.
local sin,cos,pi,abs,floor=math.sin,math.cos,math.pi,math.abs,math.floor
return function(k)
  local S,thing,keep,hash,mix,icon,put=k.S,k.thing,k.keep,k.hash,k.mix,k.icon,k.put
  local limb,ball,egg,box,quad,dot=S.limb,S.ball,S.egg,S.box,S.quad,S.dot
  local function fine(name,w,h,fn,o) o=o or {} o.density=2 return thing(name,w,h,fn,o) end
  -- Corals: a red fan, a violet tree of short arms, and a round stone with pale rings.
  fine('sea_coral_1',34,34,function(s)
    for i=0,4 do ball(s,cos(i*1.3)*3.4,sin(i*1.3)*3.4,.8,2.2,0x6f6a5c) end
    local function arm(x,y,z,a,l,r,n)
      local u,w=y+sin(a)*l,z+cos(a)*l
      limb(s,x,y,z,x+.4,u,w,r,r*.72,mix(0xd8503c,0xf08a5a,hash(floor(u*7),n,2201)))
      if n>0 then arm(x+.3,u,w,a-.5+.2*hash(n,floor(u*5),2202),l*.76,r*.72,n-1) arm(x+.3,u,w,a+.46,l*.7,r*.72,n-1) else ball(s,x+.6,u,w,r*1.1,0xffc49a) end
    end
    arm(0,0,1,-.1,6.4,1.7,4)
  end)
  fine('sea_coral_2',32,30,function(s)
    for i=0,8 do
      local a=i*2.4
      local r=1.4+i*.55
      local h=5+hash(i,2,2203)*11
      limb(s,cos(a)*r,sin(a)*r,0,cos(a)*(r+1.6),sin(a)*(r+1.6),h,1.9,1.5,i%2==0 and 0x8a5ab0 or 0x7448a0) ball(s,cos(a)*(r+1.6),sin(a)*(r+1.6),h+.6,2,0xc49ae0) dot(s,cos(a)*(r+2.4),sin(a)*(r+2.4),h+1.4,0x3a2050,2,1,1)
    end
  end)
  fine('sea_coral_3',32,24,function(s)
    egg(s,0,0,3.4,8,8,6.4,0x4f8a78)
    for i=1,26 do local a=i*2.4 local u=(i/26)^.5 ball(s,cos(a)*7.6*u,sin(a)*7.6*u,3.4+6.2*(1-u*u)^.5,1.25,i%3==0 and 0xb8e8c0 or 0x74b89a) end
    ball(s,6,-6,1,2.4,0x5f6a62) ball(s,-6,6.4,1,2,0x6f6a5c)
  end)
  -- Kelp: long leaves that lean with the water.
  for v=1,2 do
    fine('sea_weed_'..v,24,v==1 and 44 or 30,function(s)
      for i=0,v==1 and 5 or 7 do
        local a=i*1.9+v
        local x,y=cos(a)*2.6,sin(a)*3.2
        local high=(v==1 and 20 or 11)+hash(i,v,2204)*(v==1 and 16 or 9)
        local px,py,pz=x,y,0
        for j=1,7 do
          local z=high*j/7
          local nx,ny=x+sin(z*.21+i)*1.4,y+sin(z*.17+i*1.7)*2.2+z*.06
          limb(s,px,py,pz,nx,ny,z,1.5-j*.13,1.4-j*.15,mix(0x2f6a48,0x8ab85a,j/7*(.6+.4*hash(i,3,2205))))
          if j%2==0 and v==1 then egg(s,nx+.6,ny+1.4,z,.5,1.7,.9,0x74a850) end
          px,py,pz=nx,ny,z
        end
      end
    end)
  end
  -- An open shell with a pearl that shines.
  fine('sea_shell',34,28,function(s)
    egg(s,0,0,2,8,8.6,2.6,0xb89a9a) egg(s,.6,0,2.8,6.8,7.4,2,0xf2dcd8)
    for i=-4,4 do local a=i*.34 limb(s,-6.4,0,4,-6.4-cos(a)*2.4,sin(a)*10.6,5+cos(a)*13,2.2,1.5,i%2==0 and 0xd8a8a4 or 0xb8807e) end
    for i=-3,3 do local a=i*.36 limb(s,-4.6,0,4.6,-5.6-cos(a)*1.6,sin(a)*8,5+cos(a)*10,1.6,1,0xffe6e0) end
    ball(s,1,0,6.6,3.6,0xd8fcff,true) ball(s,2.2,-1,8,1.3,0xffffff,true)
  end)
  -- The tops of three masts above the water. Torn cloth hangs from a yard, and a gull made its nest in the crow's nest.
  thing('sea_mast',120,112,function(s)
    local wood,old=0x5a4634,0x6e5a42
    local function mast(x,y,h,lean,yard)
      local tx,ty=x+lean*h*.2,y+lean*h*.3
      limb(s,x,y,-4,tx,ty,h,2.6,1.7,wood)
      for i=1,5 do local u=i/6 ball(s,x+(tx-x)*u,y+(ty-y)*u,h*u,2.9-u,i==1 and 0x3f6a48 or old) end
      if yard then
        local u=yard
        local a,b,c=x+(tx-x)*u,y+(ty-y)*u,h*u
        limb(s,a+4,b-16,c-3,a-3,b+15,c+4,1.5,1.3,old)
        for i=-4,3 do
          local l=8+hash(i+9,3,2206)*18
          if i%3~=2 then quad(s,{a+.8,b+i*3.6,c-.6+i*.8},{a+.8,b+i*3.6+3.4,c+i*.8},{a+1.6,b+i*3.6+3-hash(i+9,4,2207),c-l*.8},{a+1.6,b+i*3.6+.6,c-l},mix(0x7a8a86,0xa8b8ac,hash(i+9,5,2208))) end
        end
      end
    end
    mast(-26,16,46,-.5,.72) mast(0,0,78,.42,.6) mast(24,-20,34,.7)
    -- The basket of the lookout.
    for i=0,11 do local a=i*pi/6 limb(s,5+cos(a)*4.6,8+sin(a)*4.6,62,5+cos(a)*5.4,8+sin(a)*5.4,68,1.1,1.1,i%2==0 and old or 0x4a3a2c) end
    for i=0,7 do limb(s,1+i*.2,8,60-i,7+i*.7,5+i*3,40-i*3.4,.5,.5,0x8a7a58) end
    -- Foam and weed at the water line.
    for _,q in ipairs{{-26,16},{0,0},{24,-20}} do for i=0,8 do local a=i*.7 ball(s,q[1]+cos(a)*4,q[2]+sin(a)*4,.2,1.3,i%3==0 and 0x5a8a52 or 0xd8ecf0) end end
  end,{foot=26})
  -- A large anchor that lies on its arm.
  fine('sea_anchor',44,46,function(s)
    local c,d=0x5c5648,0x8a5a3a
    limb(s,0,-8,3,0,6,30,2.4,1.9,c) for i=-5,5 do local a=i*.24 local y,z=-8-sin(a)*11+0,3+(1-cos(a))*11 ball(s,0,y,z,2.4-abs(i)*.1,i%2==0 and c or d) end
    limb(s,0,-19,12,0,-22,16,2.6,.4,c) limb(s,0,4.6,13.6,0,8,16,2.6,.4,c)
    limb(s,-9,4.4,26,9,4.4,26,1.8,1.8,0x6f5a3c) for i=0,9 do local a=i*pi/5 ball(s,cos(a)*0,7+cos(a)*3,33+sin(a)*3,1,c) end
    for i=0,6 do egg(s,1+i*.8,10+i*1.2,29-i*4.2,1.2,1.7,1.7,i%2==0 and 0x6a6458 or 0x4c4840) end
    for i=0,6 do ball(s,2,-6+i*2,7+i*3.8,1.2,i%2==0 and 0x4f8a58 or 0xc89a8a) end
  end)
  for v=1,2 do
    fine('sea_cannon_'..v,40,26,function(s)
      local c=v==1 and 0x4f6a5c or 0x5a5a58
      limb(s,-9,0,5,8,0,6.4,3.4,2.6,c) limb(s,8,0,6.4,9.6,0,6.6,3.2,3.2,c) limb(s,9.6,0,6.6,10.2,0,6.6,1.6,1.6,0x14181a)
      for i=0,2 do limb(s,-7+i*6,0,5.2+i*.5,-6+i*6,0,5.3+i*.5,3.9-i*.3,3.9-i*.3,mix(c,0x9ab8a0,.3)) end
      if v==1 then box(s,-3,0,1.6,13,8,3,0x5f4a36) for d=-1,1,2 do ball(s,-8,d*4.6,1.6,1.9,0x4a3828) ball(s,2,d*4.6,1.6,1.9,0x4a3828) end end
      for i=1,6 do ball(s,-8+i*2.4,-2.6,6+sin(i)*1.4,1.1,i%2==0 and 0xc8b8a0 or 0x5a8a5a) end
    end)
  end
  -- The figurehead of the queen's ship, broken off and half in the sand: a woman with a crown and a hand before her mouth.
  fine('sea_queen',54,66,function(s)
    local c,g=0x8fa89a,0xc8a24a
    for i=0,9 do local a=i*.63 ball(s,cos(a)*8,sin(a)*9,.6,2.6,0xc8b080) end
    limb(s,0,2,0,0,-1,16,6.2,5,c) limb(s,0,-1,16,0,-2,28,5,5.4,mix(c,0x6a8a80,.4)) for d=-1,1,2 do limb(s,1,d*5.4,27,4.4,d*6.6,19,1.8,1.5,c) end
    limb(s,4.4,6.6,19,5.6,1,31,1.5,1.2,c) limb(s,0,-2,30,.4,-2,34,2,2,c) egg(s,1,-2,38.4,4.1,3.6,5,0xa8bcb0)
    for d=-1,1,2 do dot(s,5,-2+d*1.6,39,0x2a3a38,2,2,1) limb(s,-1.6,d*3,42,-3.6,d*5.4,24,2,1,0x5f7a70) end
    for i=-2,2 do limb(s,.6,-2+i*1.7,42.6,.8,-2+i*2.2,47+(i==0 and 2 or 0),.9,.5,g) end limb(s,1.4,-5,42.6,1.4,1,42.6,1,1,g)
    for i=1,9 do ball(s,4.6,-5+hash(i,1,2209)*9,4+i*3,1.2,i%3==0 and 0xd88a7a or 0x4f8a5a) end
  end)
  -- The fire basket on a deck: an iron cage on three feet with coals in it.
  fine('sea_basket',30,34,function(s)
    for i=0,2 do local a=i*2.1+.4 limb(s,cos(a)*5.6,sin(a)*5.6,0,cos(a)*1.8,sin(a)*1.8,8.6,1,1,0x3a3a44) end
    egg(s,0,0,11.4,4.6,4.6,2.6,0x2a2024) for i=0,8 do local a=i*.72 local r=i%3 ball(s,cos(a)*r*1.5,sin(a)*r*1.5,13+(2-r)*.8,1.6,i%2==0 and 0xffa04a or 0xe8542a,true) end
    for i=0,8 do local a=i*pi/4.5 limb(s,cos(a)*3.4,sin(a)*3.4,8,cos(a)*5.8,sin(a)*5.8,16.4,.75,.75,0x4c4c58) end
    for i=0,17 do local a=i*pi/9 ball(s,cos(a)*5.8,sin(a)*5.8,16.4,.95,0x7a7a88) end
  end)
  fine('sea_smoke',26,24,function(s) for i=0,8 do local a=i*2.4 local r=i*.62 ball(s,cos(a)*r,sin(a)*r*1.2,8+cos(i*1.7)*3.2,4-i*.18,i%3==0 and 0xe8ece0 or i%3==1 and 0xcdd6c8 or 0xb8c4b4) end end)
  -- A fish on its way up and on its way down.
  for v=1,2 do
    fine('sea_fish_'..v,20,16,function(s)
      local d=v==1 and 1 or -1
      egg(s,0,0,6,1.4,4.2,1.9,0x9ab8c8) limb(s,.4,-2,5.6,.4,3,6+d*1.4,1.7,1.2,0xd8ecf4) limb(s,0,-3.4,6-d*1.2,0,-6.6,8-d*3,.9,1.6,0x6a8a9c) limb(s,0,-3.4,6-d*1.2,0,-6.8,5-d*3,.9,1.4,0x6a8a9c)
      dot(s,1.6,3,6.6+d,0x14202c,2,1,1)
    end)
  end
  -- Icons.
  icon('breath_charm',function(s) for i=-3,3 do limb(s,0,0,-5,0,i*2.2,6-abs(i)*1.2,1.4,1.5,i%2==0 and 0xf2c8c0 or 0xd89a98) end ball(s,1.4,0,-4.8,2.2,0xe8b060) ball(s,2.2,0,1,1.9,0xbff6ff,true) limb(s,0,-6,6,0,-4,9,.5,.5,0xc89a4a) limb(s,0,6,6,0,4,9,.5,.5,0xc89a4a) end)
  icon('still_eye',function(s) egg(s,0,0,0,3,7,7,0x16224a) egg(s,1.6,0,0,2.4,5,5,0xffd06a,true) egg(s,3.4,0,0,1.4,1.2,4,0x0a0e20) for i=0,7 do local a=i*pi/4 ball(s,0,cos(a)*7.4,sin(a)*7.4,1.2,0x5a70a8) end end)
  local function ladle(s,open)
    limb(s,0,7,8,0,-1.6,-1.6,1,1.2,0xb98a5a) ball(s,0,7.4,8.4,1.5,0xe0b880)
    for i=0,13 do local a=i*pi/7 ball(s,cos(a)*3.4,-3.6+sin(a)*3.6,-2.6,1.05,0xd0a070) end
    if open then for i=0,9 do local a=i*pi/5 limb(s,cos(a)*3.2,-3.6+sin(a)*3.4,-3,cos(a)*2.8,-3.6+sin(a)*3,-6.4,.9,.7,0x9a6e44) end egg(s,.6,-3.6,-6.2,2,2.2,.5,0x20283a) ball(s,1,-3.4,-10,1.1,0x8ad8f0,true)
    else egg(s,0,-3.6,-5,3.6,3.8,3,0x9a6e44) egg(s,.6,-3.6,-2.9,2.7,2.9,.6,0x8ad8f0,true) end
  end
  icon('ladle',function(s) ladle(s) end) icon('ladle_open',function(s) ladle(s,true) end)
  local function flag(c,fn) return function(s) S.face(s,math.rad(270)) limb(s,-7,0,-9,-7,0,9,.9,.8,0x7a5236) ball(s,-7,0,9.4,1.4,0xe0b050) quad(s,{-6,0,8},{8,0,7},{7,0,-3.6},{-6,0,-2.6},c,0,2) fn(s) end end
  icon('black_flag',flag(0x1c1822,function(s) ball(s,1,-1,3,3.1,0xf0e8d8) box(s,1,-1.4,-.4,3.4,1.6,2,0xf0e8d8) for d=-1,1,2 do dot(s,1+d*1.3,-4,3,0x1c1822,3,2,2) limb(s,1-d*5,-.6,-2.4,1+d*4.4,-.6,1,.7,.7,0xd8ccb8) end end))
  icon('widow_flag',flag(0x1c1218,function(s) for d=-1,1,2 do ball(s,1+d*1.9,-1,4,2.5,0xc8283a) limb(s,1+d*2.6,-1,3,1,-1,-1.8,1.9,.4,0xc8283a) end limb(s,1,-2.6,.6,1.4,-2.6,4.6,1.2,.2,0xffb04a,true) end))
  icon('tooth_flag',flag(0x3a3228,function(s) for i=-2,2 do limb(s,1+i*2.6,-1,6.4,1+i*2.6,-1,3,1.2,.2,0xe8dcb8) limb(s,2+i*2.5,-1,-1.6,2+i*2.5,-1,1.6,1.2,.2,0xe8dcb8) end end))
  icon('lantern_flag',flag(0x8aa8b0,function(s) limb(s,-1.4,-1,5.8,3.4,-1,5.8,.8,.8,0x2a4450) limb(s,-1.8,-1,-1,3.8,-1,-1,.9,.9,0x2a4450) limb(s,-1.6,-1,5.8,-2,-1,-1,.6,.6,0x2a4450) limb(s,3.6,-1,5.8,4,-1,-1,.6,.6,0x2a4450) egg(s,1,-1.6,2.2,1.4,1,2.2,0xd8fff0,true) end))
  icon('wet_leaves',function(s) for i=0,8 do local a=i*2.3 local x,y=cos(a)*3.2,sin(a)*3.6 limb(s,x,y,-3+i*.5,x*2.1,y*2,1+i*.5,2.2,.4,i%3==0 and 0x6a9a48 or i%3==1 and 0x3f7a4a or 0x8a8a40) end limb(s,0,-4.4,-2,0,4.4,-1,1.1,1.1,0xc8a878) for i=0,3 do ball(s,3,-4+i*2.6,-2-i%2*3,1,0x9ae0f8,true) end end)
end
