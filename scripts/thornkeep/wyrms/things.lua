-- The things of The Wyrm Stair, the tracks of the wyrms, the icons and the large pictures.
-- P.big in games/thornkeep/more/wyrms.lua holds the sizes and the tiles of the large pictures.
local floor,sin,cos,pi,min,max,abs,sqrt,atan2=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt,math.atan2
local U=22.627              -- One tile.
local CE,SE=cos(math.rad(30)),sin(math.rad(30))
return function(k,B)
  local S,keep,put,thing,icon,hash,mix,mul,ink=k.S,k.keep,k.put,k.thing,k.icon,k.hash,k.mix,k.mul,k.ink
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local bone,bone2,bone3,old=0xe6dac0,0xc9b896,0xa3906f,0x7d6c54
  local ice,ice2,ice3,frost=0x7cc4ec,0xb4e4fb,0x4a8cc4,0xeefaff
  local rock,rock2,rock3=0x54627a,0x6e7f98,0x3a465b
  local wood,wood2,wood3=0x6b4a32,0x8a6444,0x432c20
  local ISO=math.rad(315)
  -- A picture with two pixels for each pixel of the screen.
  local function fine(name,w,h,fn,o) o=o or {} thing(name,w,h,fn,{density=2,foot=o.foot,grain=o.grain or 31,outline=o.outline,ink=o.ink}) end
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
  local function big(name,fn,frame,o)
    o=o or {}
    local b=assert(B[name],name)
    local left=b.left or b.w/2
    local s=S.new(b.w*2,b.h*2,left*2,b.up*2) S.clear(s) S.face(s,ISO)
    s.k,s.density=2,2
    fn(s,frame)
    if o.grain~=false then skin(s,function(x,y,z,c,px,py) return mul(c,.84+.26*hash(px,py,17)) end) end
    if o.outline~=false then S.outline(s,ink) end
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
  -- A bent row of limbs through the points of a list {x,y,z,r}.
  local function bend(s,p,c,n,glow)
    n=n or 6
    local ax,ay,az,ar
    for i=1,#p-1 do
      local a,b,d,e=p[max(1,i-1)],p[i],p[i+1],p[min(#p,i+2)]
      for j=0,n do
        local t=j/n
        local function m(q) return .5*(2*b[q]+(d[q]-a[q])*t+(2*a[q]-5*b[q]+4*d[q]-e[q])*t*t+(3*b[q]-a[q]-3*d[q]+e[q])*t*t*t) end
        local x,y,z,r=m(1),m(2),m(3),max(.3,b[4]+(d[4]-b[4])*t)
        if ax then limb(s,ax,ay,az,x,y,z,ar,r,type(c)=='function' and c((i-1+t)/(#p-1),j) or c,glow) end
        ax,ay,az,ar=x,y,z,r
      end
    end
  end

  -- The gate and the closed tiles below the large pictures have no picture of their own.
  for _,name in ipairs{'wyrm_gate','wyrm_block'} do local s=S.new(2,2,1,1) s.density=1 keep(name,s) end

  -- Small things -----------------------------------------------------------------------------
  -- A bowl on three horns of a wyrm. The warm one holds coals.
  for _,lit in ipairs{false,true} do
    fine(lit and 'wyrm_bowl_lit' or 'wyrm_bowl',44,46,function(s)
      box(s,0,0,1.5,17,17,3,rock3,.4) box(s,0,0,4,13,13,2.4,rock,.4)
      for i=0,2 do local a=i*2.094+.5 bend(s,{{cos(a)*5.4,sin(a)*5.4,4,2.2},{cos(a)*3,sin(a)*3,11,1.9},{cos(a)*7.4,sin(a)*7.4,17,1.4},{cos(a)*12.4,sin(a)*12.4,24,.4}},i==1 and bone or bone2,4) end
      for i=0,7 do egg(s,0,0,13+i*.8,5.4+i*.8,5.4+i*.8,.95,i==7 and 0x93a5bb or i%3==0 and rock3 or rock) end
      egg(s,0,0,19.3,9.6,9.6,.8,lit and 0x3a1c14 or 0x141a28)
      if lit then for i=0,13 do local a,r=i*2.4,sqrt(i)*2.2 ball(s,cos(a)*r,sin(a)*r,19.7,1.7,i%3==0 and 0x6a2a18 or i%3==1 and 0xf0642a or 0xffb648,i%3>0) end
      else for i=0,4 do local a=i*1.3 limb(s,cos(a)*3-3,sin(a)*4,19.8,cos(a)*3+3,sin(a)*4+1,20,.7,.6,0x2c2a34) end egg(s,2,2,19.8,4,3,.7,0x6d7a90) end
    end)
  end
  -- The same bowl without fuel, in front of the door of ice.
  fine('wyrm_bowl_dry',44,46,function(s)
    box(s,0,0,1.5,17,17,3,rock3,.4) box(s,0,0,4,13,13,2.4,rock,.4)
    for i=0,2 do local a=i*2.094+.5 bend(s,{{cos(a)*5.4,sin(a)*5.4,4,2.2},{cos(a)*3,sin(a)*3,11,1.9},{cos(a)*7.4,sin(a)*7.4,17,1.4},{cos(a)*12.4,sin(a)*12.4,24,.4}},i==1 and bone or bone2,4) end
    for i=0,7 do egg(s,0,0,13+i*.8,5.4+i*.8,5.4+i*.8,.95,i==7 and 0x93a5bb or i%3==0 and rock3 or rock) end
    egg(s,0,0,19.3,9.6,9.6,.8,0x10141f) egg(s,2.6,1,19.7,5.4,4.4,.7,frost) egg(s,-3,-3,19.7,3,2.4,.6,ice2)
  end)
  -- A sledge that lost a runner. Logs and a blanket lie on it, and its owner is not far away.
  fine('wyrm_sledge',72,56,function(s)
    egg(s,-2,0,.6,17,11,1.6,0xcfdfe8)
    for e=-1,1,2 do
      local z=e<0 and 3 or 1
      bend(s,{{-17,e*7,z,1.2},{-6,e*7,z,1.3},{9,e*7,z,1.3},{16,e*7,z+3,1.2},{19,e*7,z+9,1}},wood2,5)
      for i=0,2 do limb(s,-11+i*9,e*7,z,-11+i*9,e*6,z+6,.9,.8,wood3) end
    end
    for i=0,4 do box(s,-12+i*6,0,8.4+(i%2)*.4,4.6,15,1.5,i%2==0 and wood2 or wood,.2) end
    -- Two logs and a third one that broke.
    for i=0,2 do local y=-4.6+i*4.4 local z=i==1 and 15 or 11.6 local l=i==2 and 5 or 11 limb(s,-l,y,z,l,y,z,2.4,2.4,i==1 and 0x7a5a40 or wood) ball(s,l+.2,y,z,2,0xd8b080) limb(s,l,y,z,l+.9,y,z,1.2,1.1,0xb88a5c) end
    egg(s,-9,0,15.4,5,7,2.4,0x7a2e36) egg(s,-9,-3,16.4,4,3,1.8,0x8e3a40) for i=0,2 do limb(s,-13+i*3,-7,11,-13+i*3,7,16.6,.6,.6,0xd8b45a) end
    egg(s,2,1,18,5,3,1,frost)
  end,{foot=14})
  -- The old skin of a wyrm. It is empty and thin, so the light goes through it.
  fine('wyrm_slough',84,56,function(s)
    local p={{-19,8,2},{-12,-1,4.6},{-3,-6,5.6},{6,-1,5.4},{12,7,5},{20,6,3.6}}
    local n=26
    for i=0,n do
      local u=i/n*(#p-1)
      local k=min(#p-1,floor(u)+1)
      local t=u-k+1
      local a,b,c,d=p[max(1,k-1)],p[k],p[k+1],p[min(#p,k+2)]
      local function m(q) return .5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(3*b[q]-a[q]-3*c[q]+d[q])*t*t*t) end
      local x,y,r=m(1),m(2),m(3)
      -- The skin fell in on itself, so each ring is lower than it is wide.
      egg(s,x,y,r*.62,r*.8,r,r*.68,i%4==0 and 0x8fae9c or i%2==0 and 0xc4d8c0 or 0xaac6b0)
      if i%3==1 then limb(s,x,y,r*1.2,x-.8,y+.4,r*1.2+3.4,.7,.2,0xe8f0d8) end
    end
    -- The open end where the head came out.
    egg(s,21,6,3,1.6,4,3.2,0x4c5f58) egg(s,21.8,6,3,1,2.8,2.2,0x26332f) limb(s,21,3,5,25,1,8,.9,.2,0xc4d8c0) limb(s,21,9,5,24,12,7,.9,.2,0xaac6b0)
    for i=0,6 do local a=i*2.4 egg(s,cos(a)*15,sin(a)*9,.5,1.5,1.2,.5,i%2==0 and 0x74c4bc or 0xc4d8c0) end
  end,{foot=16})
  -- The captain of the ship sits in the broken hull. His book lies on his knees.
  fine('wyrm_captain',48,56,function(s)
    box(s,-3,0,3.4,9,12,6.8,wood3,.3) for i=0,2 do box(s,-3,-4+i*4,7,9.4,3.4,.8,wood2,.2) end
    limb(s,-3,-2.6,8.6,7,-3,8,1.5,1.3,0x3c3548) limb(s,7,-3,8,8,-3.4,1,1.2,1.1,bone2) limb(s,-3,2.6,8.6,7,3.4,8,1.5,1.3,0x3c3548) limb(s,7,3.4,8,8.4,4,1,1.2,1.1,bone2)
    egg(s,9.4,-3.4,1,2.2,1.3,1.1,0x3a2c26) egg(s,9.8,4,1,2.2,1.3,1.1,0x3a2c26)
    egg(s,-3.4,0,14,3.4,5,6,0x2c4a68) for i=0,2 do limb(s,-.4,-2.6,11.6+i*2.4,-.4,2.6,11.6+i*2.4,.6,.6,i==1 and 0xf0b93a or bone) end
    limb(s,-3,-5,17,2,-5.4,12.4,1.4,1.1,0x2c4a68) limb(s,2,-5.4,12.4,6,-2,10.6,.9,.8,bone) limb(s,-3,5,17,2,5.4,12.4,1.4,1.1,0x2c4a68) limb(s,2,5.4,12.4,6,2,10.6,.9,.8,bone)
    ball(s,-1.4,0,23,3.6,bone) egg(s,1,0,20.6,2.2,2.2,1.6,bone2) dot(s,1.8,-1.3,23.2,0x14101c,4,2,3) dot(s,1.8,1.3,23.2,0x14101c,4,2,3)
    egg(s,-2,0,25.6,4.4,5.6,1.3,0x22303e) egg(s,-2,0,27,3,3.6,1.6,0x22303e) limb(s,1,-3,26.4,1.6,3,26.4,.7,.7,0xf0b93a)
    box(s,6,0,10.4,5,7,1.1,0x6a2a26,.2) box(s,6,-1.7,11.2,4.4,3.1,.7,0xf4ead0,0) box(s,6,1.7,11.2,4.4,3.1,.7,0xe6d8b4,0) for i=0,2 do limb(s,4.8+i*1.2,-2.8,11.8,4.8+i*1.2,-.6,11.8,.3,.3,0x6a5a48) end
  end,{foot=12})
  -- Ribs that bow over the way of the hero. The left one stands on the left side of the screen.
  for e=-1,1,2 do
    fine(e<0 and 'wyrm_rib_l' or 'wyrm_rib_r',56,86,function(s)
      egg(s,0,0,1,8,7,3.4,0xcfdfe8) egg(s,-2,2,2,5,5,3,0xeef6fb)
      local d=-e
      bend(s,{{-d*2.4,-d*2.4,0,4},{-d*5.4,-d*5.4,18,4.3},{-d*3,-d*3,42,3.4},{d*5.4,d*5.4,62,2.1},{d*11,d*11,69,.7}},function(u,j) return u>.85 and bone3 or j%6==0 and bone3 or j%2==0 and bone or bone2 end,7)
      for i=0,3 do limb(s,-d*(5-i*.5)+1.6,-d*(5-i*.5)-1.6,8+i*9,-d*(5.4-i*.6)+1.8,-d*(5.4-i*.6)-1.8,12+i*9,.55,.3,old) end
      for i=0,2 do local z=40+i*10 limb(s,d*(i*4-3),d*(i*4-3),z,d*(i*4-3),d*(i*4-3),z-6-i*2,1,.2,i==1 and frost or ice2,true) end
    end,{foot=12})
  end
  -- Standing stones. Each one shows a wyrm in a knot of its own.
  for v=1,3 do fine('wyrm_stone_'..v,46,70,function(s)
    local h=v==1 and 46 or v==2 and 38 or 50
    egg(s,0,0,.8,11,10,2.4,0x9fb4c8)
    for i=0,16 do local u=i/16 local w=9.4-u*u*4.4+hash(i,v,71)*.8 box(s,u*(v-2)*2.4,0,u*h,w*2,7.4-u*1.6,h/16+1.4,mul(rock2,.84+hash(i,v,72)*.26),0) end
    -- The wyrm is a line of bright metal that crosses itself.
    local n=54
    local ax,ay,az
    for i=0,n do
      local u=i/n
      local z=6+u*(h-12)
      local x=(v==1 and sin(u*pi*4)*5.2 or v==2 and cos(u*pi*5)*5 or sin(u*pi*3)*5.6)*(1-u*.4)
      local y=-3.9+u*.8-.35*sin(u*pi*(v==1 and 8 or 10))
      if ax then limb(s,ax,ay,az,x,y,z,1.05,1.05,i%5==0 and 0x74c4bc or 0xb6f4ea) end
      ax,ay,az=x,y,z
    end
    ball(s,ax,ay-.2,az,2,0xb6f4ea) dot(s,ax+.4,ay-2,az+.3,0xffb84a,3,2,2)
    for i=0,4 do egg(s,-6+i*3+(v-2)*2.2,.5,h-.4+hash(i,v,73)*1.6,2.6,3,1.5,frost) end
  end,{foot=11}) end
  -- A shard of old ice that glows from inside.
  for v=1,2 do fine('wyrm_shard_'..v,44,60,function(s)
    egg(s,0,0,.8,9,8,2,rock)
    for i=0,6 do
      local a=i*2.4+v*1.1
      local r=i==0 and 0 or 2.6+i*.9
      local L=i==0 and 40 or 10+(i*9+v*6)%19
      local x,y=cos(a)*r,sin(a)*r
      local c=i%3==0 and 0x9fe6ff or i%3==1 and 0x58b4ea or 0x3f8fd0
      limb(s,x,y,0,x*1.7,y*1.7,L,4.2-i*.28,.3,c,true)
      limb(s,x+1.1,y-1.1,2,x*1.62+.7,y*1.62-.7,L*.76,1.2,.3,0xf4feff,true)
      limb(s,x-1.4,y+.4,0,x*1.6-1,y*1.6+.3,L*.5,1.5,.4,0x2f6cb0)
    end
  end,{foot=11}) end

  -- The tracks -------------------------------------------------------------------------------------
  -- A furrow with a raised edge on both sides. turn is the direction on the screen in steps of 45 degrees, and the scene mirrors half of them.
  -- Nothing has an outline here, because a track is a part of the ground.
  local soils={snow={0x8fb0cc,0xb4cfe2,0xf6fcff},sand={0xa87a48,0xc89a5e,0xf4d49a},ash={0x2a2636,0x5c5474,0xb0a4dc}}
  for _,name in ipairs{'ash','sand','snow'} do local c=soils[name] for turn=0,3 do
    local s=S.new(40,26,20,13) s.density=1
    local a=turn*pi/4
    for y=0,25 do for x=0,39 do
      -- Tiles on the ground, turned into the direction of the way.
      local sx,sy=(x+.5-20)/16,(y+.5-13)/8
      local gx,gy=(sx+sy)/2,(sy-sx)/2
      local u,v=gx*cos(a)+gy*sin(a),gy*cos(a)-gx*sin(a)
      local r=hash(x,y,turn+81)
      local e=abs(v)+.05*sin(u*13)+(r-.5)*.08
      local l=abs(u)
      if l<.62+(r-.5)*.24 then
        if e<.27 then
          -- The scales press small ribs into the ground.
          local rib=(u*6.4)%1<.3
          put(s,x,y,mul(rib and c[2] or c[1],.94+.12*r))
        elseif e<.4 and r>.1 then put(s,x,y,mul(v>0 and c[1] or c[3],v>0 and .92 or 1)) end
      end
    end end
    keep('wyrm_track_'..name..'_'..turn,s,true)
  end end
  -- A small heap where a wyrm lies, and the breathing hole beside it.
  -- Cracks in the ice. The second picture comes shortly before the ice breaks.
  for v=1,2 do
    local s=S.new(34,18,17,9) s.density=1
    local n=v==1 and 5 or 9
    for i=1,n do
      local a=i*2.4+v
      local x,y=17,9
      for j=1,v==1 and 9 or 15 do
        a=a+(hash(i,j,91+v)-.5)*1.3
        x,y=x+cos(a),y+sin(a)*.5
        if abs(x-17)/16+abs(y-9)/8<.96 then
          put(s,floor(x),floor(y),v==1 and 0x3f7894 or 0x16344c)
          if v==2 and j%2==0 then put(s,floor(x),floor(y)-1,0xf6feff) end
        end
      end
    end
    keep('wyrm_crack_'..v,s,true)
  end
  -- The sign above the soft link in the ring: an arrow that points down.
  do
    local s=S.new(17,14,8,13) s.density=1
    for y=0,12 do
      local w=y<6 and 2 or 6-floor((y-6))
      for x=-w,w do
        local rim=abs(x)==w or y==0 or y==6 and abs(x)>2 or y==12
        put(s,8+x,y,rim and 0x5a0e14 or y<3 and 0xffd8c0 or x<0 and 0xff7a5c or 0xe83a38)
      end
    end
    keep('wyrm_here',s,true)
  end
  -- What falls from the roof: three blocks of ice and stone.
  for v=1,3 do thing('wyrm_fall_'..v,30,40,function(s)
    for i=0,5 do local a=i*2.4+v egg(s,cos(a)*3,sin(a)*3,15+i%3*3,5.4-i*.4,5-i*.3,6,i%2==0 and rock2 or rock) end
    for i=0,4 do local a=i*1.9+v limb(s,cos(a)*3,sin(a)*3,12,cos(a)*4,sin(a)*4,2+i%2*3,2.6,.4,i%2==0 and ice2 or ice,true) end
    egg(s,1,-1,21,4.6,4.4,2.4,frost)
  end,{density=2,foot=8}) end

  -- Icons ---------------------------------------------------------------------------------------------
  -- The third ember is a coal with a small wyrm around it.
  icon('ember_3',function(s)
    egg(s,0,0,-1,4.4,4.2,4.6,0xc8381a,true) egg(s,.6,-.6,.2,3.2,3,3.4,0xff8a2a,true) egg(s,1.2,-1.2,1.2,1.8,1.7,1.9,0xffe08a,true)
    local ax,ay,az
    for i=0,40 do local u=i/40 local a=u*pi*3.3+.6 local r=5.6-u*.8 local x,y,z=cos(a)*r,sin(a)*r,-5.4+u*10.6 if ax then limb(s,ax,ay,az,x,y,z,1.35-u*.2,1.35-u*.2,i%4==0 and 0x9fe8dc or 0x2f5a78) end ax,ay,az=x,y,z end
    ball(s,ax,ay,az+.3,1.9,0x3f7898) dot(s,ax+1,ay-1,az+.7,0xffd84a,4,2,2)
  end,{grain=132})
  icon('wyrm_scale',function(s)
    S.face(s,math.rad(300))
    for i=0,2 do
      local a,b,z=(i-1)*4.2,i*1.1-1,i==1 and 1.6 or -1.4
      for j=0,8 do local u=j/8 local w=(sin((u*.86+.12)*pi))^.7*4.2 limb(s,b,a-w,z+5-u*11,b,a+w,z+5-u*11,.9,.9,j<2 and 0xe4f8ff or mix(0xa8d4f4,0x2f5a98,u)) end
      limb(s,b+1,a,z+4.6,b+1,a,z-5.2,.5,.2,0xf4feff)
    end
  end,{grain=133})
  if not k.have('i_skysilver_ore') then icon('skysilver_ore',function(s) box(s,0,0,-2,8,7,6,0x7d8494,.5) for i=1,6 do ball(s,cos(i*2.4)*4,sin(i*2.4)*4,i%3*2-2,1.6,0xc6fff0,true) end end) end
  -- A bell without a clapper, on a cord.
  icon('still_bell',function(s)
    S.face(s,math.rad(300))
    for i=0,9 do local u=i/9 egg(s,0,0,5-u*10,2+u*u*3.4+u*1.2,2+u*u*3.4+u*1.2,.9,i%4==1 and 0x74c4bc or mix(0xcfe0ee,0x5f7892,u)) end
    egg(s,0,0,-5.4,6,6,.8,0x9fe8dc) egg(s,1,-1,-5.8,3.6,3.6,.6,0x141c2c)
    bend(s,{{0,0,5.4,.7},{-1,-2.6,8,.6},{0,0,9.8,.6},{1,2.6,8,.6},{0,0,5.4,.7}},0xc24a3a,4)
  end,{grain=134})

  -- The gate: the skull of an old wyrm ---------------------------------------------------------------------
  -- It looks to the lower left. The gate is the tile 2,2 of its foot, and the hero walks between the fangs of the lower jaw.
  big('wyrm_skull',function(s)
    local cx=2.5*U
    local function y(j) return -j*U end
    -- The ground of snow and the ice behind the skull.
    for i=0,30 do local a=i*2.4 local r=20+hash(i,1,101)*42 local px,py=cx+cos(a)*r*1.05,y(1)+sin(a)*r*.62 if py>y(1.9) then egg(s,px,py,0,10+hash(i,2,101)*7,8+hash(i,3,101)*6,4+hash(i,4,101)*7,i%4==0 and 0xcfe2ee or frost) end end
    for i=0,15 do
      local a=(i/15-.5)*2.5+pi/2
      local r=38+hash(i,5,101)*13
      local L=26+hash(i,6,101)*42
      local px,py=cx+cos(a)*r*1.05,y(.9)+sin(a)*r*.55
      limb(s,px,py,0,px+cos(a)*L*.34,py+sin(a)*L*.3,L,7.4,.5,i%3==0 and ice or i%3==1 and ice3 or 0x9ed8f6,i%4==0)
      limb(s,px+2,py-3,4,px+cos(a)*L*.31+1,py+sin(a)*L*.28-2,L*.8,1.8,.4,frost,true)
    end
    -- The throat. A blue light comes from the deep.
    egg(s,cx,y(1.75),21,24,10,23,0x070b16)
    egg(s,cx,y(1.9),15,17,7,15,0x123a5c,true) egg(s,cx,y(1.98),10,11,5.4,9.4,0x2f86b8,true) egg(s,cx,y(2.05),6.4,6.4,4,5.4,0x8fe4ff,true)
    -- The skull itself: the brain case, the cheeks and the long upper jaw.
    egg(s,cx,y(.7),56,33,26,23,bone2) egg(s,cx,y(.9),62,27,24,20,bone)
    for e=-1,1,2 do
      egg(s,cx+e*27,y(1.0),42,12,20,17,bone2) egg(s,cx+e*30,y(1.3),30,8,15,14,bone3)
      bend(s,{{cx+e*25,y(1.1),58,11},{cx+e*21,y(2.1),50,10},{cx+e*15,y(3),42,8.4},{cx+e*7,y(3.6),37,6.4}},function(u,j) return j%3==0 and bone2 or bone end,6)
      -- The brow over the hollow eye.
      egg(s,cx+e*21,y(1.75),58,9.4,9,8.4,0x141220) egg(s,cx+e*21,y(1.9),57,4.6,4,4.2,0x2a6f9c,true) egg(s,cx+e*21,y(1.98),57,2.2,2,2.2,0xaeeeff,true)
      bend(s,{{cx+e*31,y(1.1),64,5},{cx+e*26,y(1.8),71,5.4},{cx+e*14,y(2.2),66,3.6}},bone,5)
      -- Two horns. The left one broke long ago.
      if e>0 then bend(s,{{cx+e*22,y(.5),70,9},{cx+e*38,y(.1),86,7.4},{cx+e*52,y(-.4),96,5},{cx+e*60,y(-.6),112,1}},function(u,j) return j%2==0 and bone3 or 0x8d7a5e end,6)
      else bend(s,{{cx+e*22,y(.5),70,9},{cx+e*36,y(.2),83,7.6},{cx+e*43,y(-.1),88,6.4}},function(u,j) return j%2==0 and bone3 or 0x8d7a5e end,5) egg(s,cx+e*45,y(-.1),89,4.6,4.4,5,bone) end
    end
    bend(s,{{cx,y(.4),78,9},{cx,y(1.4),76,10},{cx,y(2.4),62,9.4},{cx,y(3.3),49,8.4},{cx,y(3.9),41,6.4}},function(u,j) return j%3==0 and bone2 or bone end,6)
    egg(s,cx,y(3.75),39,13.4,9,6.4,bone) for e=-1,1,2 do egg(s,cx+e*5.4,y(4.05),43,2.6,2.4,2.4,0x1c1826) end
    -- Teeth of the upper jaw.
    for e=-1,1,2 do for i=0,6 do local u=i/6 local px,py=cx+e*(23-u*13.6),y(1.55+u*2.2) local L=i==5 and 21 or 11+hash(i,e+3,102)*5 limb(s,px,py,42-u*8,px-e*1.4,py-1.4,42-u*8-L,2.7,.3,i%2==0 and 0xf6eeda or bone) end end
    -- The lower jaw lies in the snow, and its fangs stand at both sides of the way.
    for e=-1,1,2 do
      bend(s,{{cx+e*36,y(.9),14,8},{cx+e*37,y(2.1),6,7.4},{cx+e*32,y(3.2),4,6.6},{cx+e*24,y(4.05),3,5}},function(u,j) return j%3==0 and bone3 or bone2 end,7)
      for i=0,5 do local u=i/5 local px,py=cx+e*(36-u*11),y(1.9+u*2.1) local L=i==4 and 26 or 13+hash(i,e+7,103)*6 limb(s,px,py,8,px-e*2.6,py+1,8+L,2.9,.35,i%2==0 and 0xf6eeda or bone) end
      for i=0,6 do egg(s,cx+e*(41-i*1.2),y(1.2+i*.46),1,9,8,3.4+hash(i,e+9,104)*2.6,frost) end
    end
    -- Snow on the top, and icicles below the brow.
    skin(s,function(px,py,z,c)
      local n=hash(floor(px/2),floor(py/2),105)
      if z>74+n*9 and c%256>90 and abs(px-cx)<34 and py>y(2.1) then return mix(c,frost,.86) end
      if z>46 and py>y(4) and n>.72 then return mul(c,.88) end
    end)
    for i=0,8 do local px=cx-24+i*6 local z=43-abs(i-4)*.6 limb(s,px,y(1.62),z,px,y(1.66),z-7-hash(i,1,106)*10,1.7,.2,i%2==0 and ice2 or frost,true) end
  end)

  -- The door of ice ---------------------------------------------------------------------------------------------
  -- It fills three tiles along x. A warrior stands inside, with his axe in both hands.
  big('wyrm_door',function(s)
    local c,d=1.5*U,-.55*U
    -- The warrior is dark blue, because the ice takes his colours.
    local m,m2,m3=0x1f4a70,0x2f6690,0x143450
    for i=0,9 do
      local x=2+i*7.2
      local h=44+sin(i*1.3)*4+hash(i,1,111)*5
      local near=abs(x-c)<11
      box(s,x,d+4,h/2,8.4,near and 4 or 9,h,i%3==0 and 0x5fa8d8 or i%3==1 and 0x7cc4ec or 0x4c94c8,(i%2-.5)*.24)
    end
    limb(s,c-3.4,d-1,2,c-3,d-1,17,3,3.4,m) limb(s,c+3.8,d-1,2,c+3,d-1,17,3,3.4,m3) limb(s,c,d-1,17,c,d-1,30,5.4,6.4,m2) ball(s,c,d-1.4,37,4.4,m)
    for e=-1,1,2 do limb(s,c+e*6,d-1.4,29,c+e*7,d-3,20,2.5,2.2,m3) limb(s,c+e*7,d-3,20,c+1,d-4.6,22,2,1.8,m2) limb(s,c+e*3.6,d-1.4,40,c+e*6.4,d-1.4,45,1.1,.3,0x7fb4d4) end
    limb(s,c+1,d-5,4,c+1,d-5,35,1,1,m3) for i=0,5 do limb(s,c+1,d-5,29+i,c+8-i*.6,d-5,30+i*1.4,.9,.4,0x9fd4ee) end
    dot(s,c-1.4,d-6,37.6,0x9ff0ff,5,2,2) dot(s,c+2,d-6,37.6,0x9ff0ff,5,2,2)
    -- A thin sheet of ice lies over him, with bright edges.
    for i=0,10 do local x=1+i*6.7 local L=30+hash(i,2,111)*18 limb(s,x,d-5.4,0,x+hash(i,3,111)*5-2.4,d-4.6,L,abs(x-c)<10 and .9 or 3.6,.3,i%2==0 and 0xb4e8ff or 0x8fd2f6,true) end
    for i=0,13 do local x=i*5.2 egg(s,x,d-6,0,5,4,2.4+hash(i,4,111)*2,frost) end
    for i=0,9 do local x=2+i*7.2 local h=44+sin(i*1.3)*4+hash(i,1,111)*5 egg(s,x,d+3,h+.6,4.8,5,2.2,frost) end
  end)

  -- The bell of the isle: a frame of ribs ------------------------------------------------------------------------
  big('wyrm_bell',function(s)
    local d=-.5*U
    for i=0,9 do local a=i*2.4 egg(s,U+cos(a)*17,d+sin(a)*8,0,7,6,3+hash(i,1,121)*2,i%3==0 and 0xcfe2ee or frost) end
    for e=-1,1,2 do
      bend(s,{{U+e*18,d+3,0,4.4},{U+e*21,d+2,22,4.2},{U+e*15,d,46,3.2},{U+e*3,d,60,2.6}},function(u,j) return j%3==0 and bone3 or j%2==0 and bone or bone2 end,7)
      bend(s,{{U+e*17,d-6,0,3},{U+e*19,d-3,14,2.8},{U+e*18,d,30,1.6}},bone2,5)
    end
    limb(s,U-14,d,58,U+14,d,58,3,3,wood2) for i=-2,2 do limb(s,U+i*6,d,55,U+i*6,d,61,3.4,3.4,i%2==0 and wood3 or wood) end
    for i=0,5 do limb(s,U-13+i*5,d-3,56,U-13+i*5,d-3,51-hash(i,1,122)*6,1,.2,ice2,true) end
  end)
  for v=1,3 do thing('wyrm_bellbody_'..v,32,34,function(s)
    local lean=(v-2)*.42
    for i=0,11 do local u=i/11 local z=-u*17 local x=-z*sin(lean) egg(s,x*.7,x*.7,18+z*cos(lean),2.8+u*u*4.2+u*1.6,2.8+u*u*4.2+u*1.6,1.1,i%5==1 and 0x7fd4c4 or mix(0xd8b45e,0x7a5a2c,u)) end
    local x=17*sin(lean) ball(s,x*.8,x*.8,-.6+17*(1-cos(lean)),1.8,0x3a3040) limb(s,0,0,18,0,0,23,1.1,1,0x4a3a30)
  end,{density=2,foot=10,grain=123}) end

  -- The ship in The Bone Field --------------------------------------------------------------------------------------
  -- Its keel lies along x. The hull broke at the sixth tile, and the hero can walk through the gap.
  big('wyrm_ship',function(s)
    local d=-1.5*U
    local long=9*U
    -- Return the half width and the height of the upper edge at the place u from 0 to 1.
    local function hull(u) local v=u*2-1 return 27*(1-v*v)^.62+1.4,23+30*v^4+7*v*v end
    local gap0,gap1=5.0/9,6.1/9
    for side=1,-1,-2 do for p=0,8 do
      local t=p/8
      for i=0,62 do
        local u,w=i/63,(i+1)/63
        local torn=.02*hash(p,side+3,131)
        if not (w>gap0-torn and u<gap1+torn) and not (side<0 and p>5 and hash(floor(i/5),p,132)>.8) then
          local a,h=hull(u) local b,g=hull(w)
          local c1,c2=sin(t*pi/2),t^1.6
          limb(s,u*long,d+side*a*c1,h*c2,w*long,d+side*b*c1,g*c2,2.7,2.7,mul(p%3==0 and wood or p%3==1 and wood2 or 0x74523a,.86+.24*hash(floor(i/9),p+side*3,133)))
        end
      end
    end end
    -- Frames inside, and the keel.
    limb(s,0,d,1.4,gap0*long,d,1.4,2.8,2.8,wood3) limb(s,gap1*long,d,1.4,long,d,1.4,2.8,2.8,wood3)
    for i=1,15 do local u=i/16 if not (u>gap0-.03 and u<gap1+.03) then local a,h=hull(u) for side=-1,1,2 do bend(s,{{u*long,d,2,1.9},{u*long,d+side*a*.72,h*.32,1.7},{u*long,d+side*a*.98,h+5,1.4}},wood3,5) end end end
    -- Round shields on the near side.
    for i=1,13 do local u=i/14 if not (u>gap0-.05 and u<gap1+.05) and i~=4 and i~=11 then
      local a,h=hull(u)
      local px,pz=u*long,h-2.4
      for r=5.6,1,-1.1 do egg(s,px,d-a-1.4-(5.6-r)*.16,pz,r,1.1,r,r>5 and 0x3a3440 or r<1.6 and 0xaeb8c8 or (i%3==0 and 0x9a3a34 or i%3==1 and 0x3f6a8c or 0xb89a5a)) end
    end end
    -- Both ends rise. The one on the left has the head of a wyrm.
    bend(s,{{6,d,30,4.6},{-7,d,48,4.4},{-9,d,66,4},{1,d,79,3.6},{12,d,78,3.2}},function(u,j) return j%2==0 and wood or wood2 end,7)
    egg(s,14,d,78,8,4.4,4.8,wood2) limb(s,16,d,77,25,d,74,3.4,2,wood2) limb(s,16,d,73,23,d,69,2,1.1,wood) for e=-1,1,2 do limb(s,10,d+e*3,82,2,d+e*6,90,1.7,.4,0xd8b45e) dot(s,17,d+e*4.4,80,0xffc24a,5,2,2) end
    for i=0,3 do limb(s,18+i*2,d-2.2,74.6,18+i*2,d-2.2,72,.6,.2,bone) end
    bend(s,{{long-6,d,30,4.6},{long+6,d,46,4},{long+5,d,60,3},{long-5,d,66,2},{long-9,d,59,1.4}},function(u,j) return j%2==0 and wood or wood2 end,7)
    -- The mast fell over the side. The sail hangs down in strips.
    limb(s,3.5*U,d,3,3.5*U+4,d+2,42,3.6,3.2,wood2) limb(s,3.5*U+4,d+2,42,3.5*U+30,d-44,6,3.1,2,wood) limb(s,3.5*U-12,d-10,30,3.5*U+36,d-10,25,2,1.8,wood3)
    for i=0,11 do local x=3.5*U-11+i*4 for q=0,1 do local L=11+hash(i,q,134)*12 limb(s,x+q*2,d-11,29-i*.42,x+q*2+hash(i,q,135)*3-1.5,d-12-q,29-i*.42-L,2,1.2,(i%4<2) and 0xb9a98e or 0x8a3c3a) end end
    -- Boards that lie in the gap, and silt that the years blew against the hull.
    for i=0,6 do local x=gap0*long+3+i*3.6 limb(s,x,d-8+hash(i,1,136)*20,1,x+8-hash(i,2,136)*16,d+14-hash(i,3,136)*30,1.4,1.5,1.3,i%2==0 and wood or wood3) end
    for i=0,40 do local u=hash(i,1,137) if u<gap0-.05 or u>gap1+.05 then local a=hull(u) egg(s,u*long,d-a*.82-2-hash(i,2,137)*7,0,8,5,2.4+hash(i,3,137)*3,i%3==0 and 0x5c5360 or 0x6c616a) end end
  end)

  -- The bones of giants -------------------------------------------------------------------------------------------
  local function giantrib(s,x,side,h,reach)
    local d=side>0 and -.5*U or -.5*U
    bend(s,{{x,d,0,6.4},{x+1,d+side*5,h*.36,6},{x+2,d+side*2,h*.72,5},{x+1,d-side*reach*.5,h*.96,3.8},{x-1,d-side*reach,h,1.6}},function(u,j) return u<.1 and old or j%4==0 and bone3 or j%2==0 and bone or bone2 end,7)
    egg(s,x,d,0,10,8,4,0x6c616a)
  end
  big('giant_ribs_far',function(s)
    for i=0,4 do giantrib(s,(.7+i*1.4)*U,1,70+sin(i*.8)*14,30) end
    -- The spine lies along the far side.
    for i=0,13 do local x=.2*U+i*.5*U egg(s,x,.12*U-.5*U,7+sin(i*.5)*1.4,5.6,6.4,6,i%2==0 and bone2 or bone) limb(s,x,-.4*U,11,x-2,-.2*U,19,2.4,1,bone3) end
  end)
  big('giant_ribs_near',function(s) for i=0,4 do if i~=2 then giantrib(s,(.7+i*1.4)*U,-1,64+sin(i*.8)*12,26) else limb(s,(.7+i*1.4)*U,-.5*U,0,(.7+i*1.4)*U+2,-.4*U,22,6.2,4.6,bone2) egg(s,(.7+i*1.4)*U+2,-.4*U,22,4.8,4.6,3,bone3) end end end)
  -- The head of a giant in a broken helmet. An eye was as large as a shield.
  big('giant_skull',function(s)
    local c,d=1.5*U,-1.5*U
    for i=0,16 do local a=i*2.4 egg(s,c+cos(a)*30,d+sin(a)*26,0,10,9,3.4+hash(i,1,141)*3,i%3==0 and 0x5c5360 or 0x6c616a) end
    egg(s,c+3,d+5,31,29,28,27,bone2) egg(s,c+1,d+2,36,27,26,24,bone)
    egg(s,c-2,d-13,17,19,13,13,bone2) egg(s,c-2,d-18,9,16,9,8,bone)
    for e=-1,1,2 do egg(s,c-1+e*10.4,d-21.4,29,7,5,7.4,0x15121c) egg(s,c+e*21,d-10,20,7,10,8,bone3) limb(s,c-1+e*3,d-23,38,c-1+e*17,d-19,37,3.4,2.4,bone) end
    tri(s,{c-5,d-25.4,17},{c+2,d-25.4,17},{c-1.4,d-25,25},0x15121c)
    for i=-4,4 do limb(s,c-2+i*3.4,d-26+abs(i)*.7,12,c-2+i*3.4,d-26+abs(i)*.7,5,1.7,1.3,i==2 and 0x15121c or i%2==0 and 0xf4ead2 or bone) end
    -- The helmet: a band, a ridge and one horn of iron.
    for i=0,30 do local a=i/30*pi*2 if not (a>4.1 and a<4.7) then local r=28.6 egg(s,c+1+cos(a)*r,d+2+sin(a)*r*.97,43,3.2,3.2,4.4,i%5==0 and 0xb08a4a or 0x5a6274) end end
    skin(s,function(x,y,z,q) if z>46 and (x-c-1)^2+(y-d-2)^2<27^2 then local a=atan2(y-d-2,x-c-1) local v=floor(a*5) if hash(v,floor(z/6),142)>.16 then return mul(floor(a*3)%3==0 and 0x77809a or 0x566078,.8+.4*(z-46)/18) end end end)
    bend(s,{{c+27,d+4,46,6},{c+40,d+7,54,5},{c+47,d+8,68,3.4},{c+45,d+7,82,.8}},function(u,j) return j%2==0 and 0x9a8a70 or 0x7a6a54 end,6)
    egg(s,c-26,d+2,46,5,5,5.4,0x4a5060)
    for i=0,6 do limb(s,c-16+i*4,d-24,1,c-15+i*4+hash(i,1,143)*4,d-32,1,1.4,1.2,bone3) end
  end)
  -- A bone hand reaches out of the silt.
  big('giant_hand',function(s)
    local c,d=U,-U
    for i=0,9 do local a=i*2.4 egg(s,c+cos(a)*15,d+sin(a)*13,0,9,8,3+hash(i,1,151)*3,0x6c616a) end
    limb(s,c+3,d+3,0,c,d,16,8,6,bone2)
    for i=0,4 do
      local a=(i-2)*.36
      local x,y=c+sin(a)*10-2,d+cos(a)*3-2
      local L=i==0 and 14 or i==2 and 25 or 21
      bend(s,{{x,y,18,3.4},{x+sin(a)*8,y-1,18+L*.5,3},{x+sin(a)*9-1,y-6,18+L*.9,2.4},{x+sin(a)*6-2,y-13,18+L,1.4}},function(u,j) return j%4==0 and bone3 or bone end,5)
    end
  end)
end
