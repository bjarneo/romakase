-- The plants, the stones and the town things of the Long Land. The model axes follow the tile grid, and one tile is 22.6 units:
-- x goes to the lower right of the screen, y to the upper right, and z up.
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
return function(k)
  local S,thing,keep,put,hash,mix,mul,icon,D=k.S,k.thing,k.keep,k.put,k.hash,k.mix,k.mul,k.icon,k.D
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local wood,wood2,dark,rope=0x7d5735,0xa07548,0x4c3524,0xcdb078
  local function fine(name,w,h,fn,o) o=o or {} o.density=2 return thing(name,w,h,fn,o) end
  -- Leaves in clumps. Each clump is a row {x,y,z,rx,ry} with its centre in the model and its two radii on the screen in fine pixels.
  -- The leaves in the shade come first, and the leaves in the light lie over them. ramp goes from dark to bright.
  local function foliage(s,seed,clumps,ramp,o)
    o=o or {}
    local list={}
    for i,q in ipairs(clumps) do list[i]={(q[1]+q[2])*1.4142+s.ox,(q[1]-q[2])*.7071-q[3]*1.7321+s.oy,q[4],q[5],i,(q[1]-q[2])*.7071-q[3]*.4} end
    table.sort(list,function(a,b) return a[6]<b[6] end)
    for _,q in ipairs(list) do
      local cx,cy,rx,ry,id=q[1],q[2],q[3],q[4],q[5]
      local leaves={}
      local n=floor(rx*ry*(o.full or 1.25))
      for i=1,n do
        local a,r=hash(i,id,seed)*2*pi,sqrt(hash(i,id,seed+1))
        r=r*(.86+.2*hash(floor(a*3),id,seed+2))
        local nx,ny=cos(a)*r,sin(a)*r
        local d=-.5*nx-.72*ny+.52*sqrt(max(0,1-r*r))+(hash(i,id,seed+3)-.5)*.62
        leaves[i]={d,cx+nx*rx,cy+ny*ry,hash(i,id,seed+4)}
      end
      table.sort(leaves,function(a,b) return a[1]<b[1] end)
      for i,l in ipairs(leaves) do
        local t=max(1,min(#ramp,floor((l[1]+.34)/1.36*#ramp)+1))
        local c=mul(ramp[t],.88+l[4]*.26)
        local x,y=floor(l[2]),floor(l[3])
        put(s,x,y,c) put(s,x+1,y,mul(c,.93))
        if l[4]>.4 then put(s,x+(l[4]>.7 and 1 or 0),y+1,mul(c,.74)) end
        if l[4]>.82 then put(s,x-1,y,mul(c,1.08)) end
      end
    end
    -- A dark rim below the leaves lifts the crown from the ground.
    local rim={}
    for y=1,s.h-2 do for x=1,s.w-2 do
      local i=(y*s.w+x)*4+3
      if s.px[i]==0 and (s.px[i-s.w*4]>0 or s.px[i-4]>0) then rim[#rim+1]={x,y} end
    end end
    for _,q in ipairs(rim) do put(s,q[1],q[2],mul(ramp[1],.62)) end
  end
  -- Plants --------------------------------------------------------------------------
  for v=1,3 do fine('bonegrass_'..v,30,28,function(s)
    for i=1,24 do
      local a,q=i*2.4+v,sqrt(i/24)
      local x,y,z=cos(a)*q*6,sin(a)*q*6,5+hash(i,v,511)*(v==2 and 13 or 9)
      local lean=1.5+hash(i,v,512)*3.5
      limb(s,x,y,0,x+cos(a)*lean*.3,y+sin(a)*lean*.3,z*.62,.62,.46,i%3==0 and 0x9c8850 or 0xc3ae70)
      limb(s,x+cos(a)*lean*.3,y+sin(a)*lean*.3,z*.62,x+cos(a)*lean,y+sin(a)*lean,z,.46,.2,i%4==0 and 0xfaf0cc or 0xe8d9a2)
      if v~=1 and i%5==0 then limb(s,x+cos(a)*lean,y+sin(a)*lean,z,x+cos(a)*(lean+.9),y+sin(a)*(lean+.9),z+2.6,.8,.25,0xf2e2b4) end
    end
  end,{outline=false}) end
  for v=1,2 do fine('acacia_'..v,124,96,function(s)
    local bark=0x7a5f48
    local top=v==1 and 49 or 41
    limb(s,0,0,0,2,1,16,3.4,2.5,bark) limb(s,-4,1,0,0,0,5,1.6,1.4,bark) limb(s,3,-3,0,0,0,5,1.6,1.4,bark)
    local clumps={}
    for i,q in ipairs{{-20,8,0},{16,-14,-1},{18,12,3},{-10,-18,1},{2,22,4},{-26,-6,-2},{27,-1,0},{2,0,6},{-10,10,4}} do
      if v==1 or i~=5 and i~=6 and i~=9 then
        local k=v==1 and 1 or .82
        local x,y,z=q[1]*k,q[2]*k,top+q[3]
        limb(s,2,1,15,x*.4+2,y*.4+1,27+i%3*2,2,1.3,bark) limb(s,x*.4+2,y*.4+1,27+i%3*2,x,y,z-2,1.3,.6,bark)
        for j=0,2 do limb(s,x*.7+1,y*.7,z-9,x+cos(j*2.1+i)*8,y+sin(j*2.1+i)*8,z-1,.75,.4,0x8b6e54) end
        clumps[#clumps+1]={x,y,z+1,27+i%3*4,7.6}
      end
    end
    foliage(s,503+v,clumps,{0x3a4424,0x55612c,0x717d35,0x8d9842,0xacb354,0xcfcf74},{full=1.35})
  end,{outline=false}) end
  for v=1,3 do fine('bamboo_'..v,80,106,function(s)
    local n=({7,5,8})[v]
    for i=1,n do
      local a,q=i*2.4+v*1.3,sqrt(i/n)*9
      local x,y=cos(a)*q,sin(a)*q
      local high=46+hash(i,v,521)*38
      local lx,ly=cos(a+hash(i,v,522)*2)*(3+hash(i,v,523)*6),sin(a+hash(i,v,522)*2)*(3+hash(i,v,523)*6)
      local tone=({0x5f8638,0x7a9a46,0x4c7034,0x98a052})[1+floor(hash(i,v,524)*4)]
      local parts=11
      local px,py,pz=x,y,0
      for j=1,parts do
        local u=j/parts
        local bx,by,bz=x+lx*u*u,y+ly*u*u,high*u
        limb(s,px,py,pz+.4,bx,by,bz-.4,1.35-u*.55,1.35-u*.6,tone)
        ball(s,bx,by,bz,1.55-u*.6,mul(tone,1.25))
        -- Leaves grow from the joints of the upper half.
        if u>.42 then for l=0,2+floor(u*3) do
          local c=l*2.2+j*1.7+i
          local long=6+hash(j,l,i)*6
          local green=({0x4b7634,0x67923f,0x385f2c,0x8caa50})[1+floor(hash(i*7+j,l,525)*4)]
          limb(s,bx,by,bz,bx+cos(c)*long*.55,by+sin(c)*long*.55,bz+2.4,.5,.85,green)
          limb(s,bx+cos(c)*long*.55,by+sin(c)*long*.55,bz+2.4,bx+cos(c)*long,by+sin(c)*long,bz-2.5,.85,.2,green)
        end end
        px,py,pz=bx,by,bz
      end
    end
    for i=1,9 do local a=i*2.4 limb(s,cos(a)*7,sin(a)*7,0,cos(a)*11,sin(a)*11,2+i%3*2,.6,.25,i%2==0 and 0xb6b45e or 0x587a34) end
  end,{outline=false}) end
  for v=1,2 do fine('maple_'..v,112,112,function(s)
    local bark=0x5b4338
    limb(s,0,0,0,-1,1,20,3.6,2.7,bark) limb(s,-5,2,0,0,0,6,1.7,1.5,bark) limb(s,4,-3,0,0,0,6,1.8,1.5,bark)
    local clumps={}
    for i,q in ipairs{{-15,9,42},{15,-9,44},{3,17,50},{-6,-16,47},{0,1,62},{20,9,37},{-20,-6,36},{6,-20,36},{-8,22,40}} do
      if v==1 or i~=7 and i~=9 then
        limb(s,-1,1,18,q[1]*.6,q[2]*.6,q[3]-7,2.2,1,bark) limb(s,q[1]*.6,q[2]*.6,q[3]-7,q[1]*1.2,q[2]*1.2,q[3]-3,.9,.4,bark)
        clumps[#clumps+1]={q[1],q[2],q[3],25-i%3*2,17-i%2*2}
      end
    end
    foliage(s,513+v,clumps,v==1 and {0x4a1a20,0x7a2222,0xa8302a,0xcf4a2c,0xe9743a,0xf8a854} or {0x5c3218,0x8d4c1c,0xbb6c24,0xdf9434,0xf2bc50,0xfbe08a})
  end,{outline=false}) end
  for v=1,2 do fine('mangrove_'..v,118,112,function(s)
    local bark=v==2 and 0x5d5044 or 0x6b5847
    -- The roots stand in the water like legs.
    for i=0,8 do
      local a=i*.698+v
      local r=8+hash(i,v,531)*11
      local mx,my=cos(a+.2)*r*.66,sin(a+.2)*r*.66
      local z=6+hash(i,v,533)*6
      limb(s,cos(a)*r,sin(a)*r,-1,mx,my,z,.9,1.3,bark) limb(s,mx,my,z,cos(a)*1.5,sin(a)*1.5,15+i%3*3,1.3,1.9,bark)
    end
    limb(s,0,0,14,3,-2,28,3.7,2.9,bark) limb(s,3,-2,28,-2,2,40,2.9,2.2,bark)
    local clumps={}
    for i,q in ipairs{{-18,4,46},{14,-12,48},{12,14,44},{-6,-18,44},{0,2,59},{-2,2,49},{-4,20,50},{22,2,40}} do
      if i<=5+v then
        limb(s,-1,1,36,q[1]*.7,q[2]*.7,q[3]-4,2,1,bark)
        clumps[#clumps+1]={q[1],q[2],q[3],28-i%3*3,13-i%2}
      end
    end
    foliage(s,523+v,clumps,{0x18281f,0x263c28,0x385432,0x4e6e3c,0x6c8a48,0x96ac5e})
    -- Moss hangs down from the branches.
    for i,q in ipairs(clumps) do for j=0,6 do
      local a=j*.9+i
      local x,y=floor((q[1]+q[2])*1.4142+s.ox+cos(a)*q[4]*.8),floor((q[1]-q[2])*.7071-q[3]*1.7321+s.oy+abs(sin(a))*q[5]*.8)
      for d=0,7+floor(hash(i,j,532)*22) do put(s,x+floor(sin(d*.3+j)*1.2),y+d,mix(0x8c9a62,0x56683e,hash(d,j,i))) if d<6 then put(s,x+1,y+d,0x5b6c42) end end
    end end
  end,{outline=false}) end
  -- Bubbles on warm water. The game draws the steam above them.
  fine('steam',30,18,function(s) for i=0,8 do local a=i*2.4 limb(s,cos(a)*(2+i),sin(a)*(2+i),.2,cos(a)*(3+i),sin(a)*(3+i),.2,.5,.4,i%3==0 and 0xf2fbff or 0xa8d4e4) end end,{outline=false})
  for v=1,4 do fine('lilypad_'..v,40,28,function(s)
    for i=1,({4,3,5,3})[v] do
      local a,q=i*2.4+v,sqrt((i-.6)/4)*9.4
      local x,y,r=cos(a)*q,sin(a)*q,5.6-hash(i,v,541)*2
      egg(s,x,y,.3,r,r,.34,i%2==0 and 0x4e8a4c or 0x3e7644)
      for j=0,7 do local b=j*.785 limb(s,x,y,.62,x+cos(b)*r*.86,y+sin(b)*r*.86,.62,.17,.12,0x79ad5c) end
      tri(s,{x,y,.9},{x+cos(a)*r*1.1,y+sin(a)*r*1.1,.9},{x+cos(a+.4)*r*1.1,y+sin(a+.4)*r*1.1,.9},0x18262a,1)
    end
    if v>=3 then
      for ring=0,2 do for j=0,7 do local a=j*.785+ring*.4 local r=3.4-ring*.9 limb(s,1,1,1,1+cos(a)*r,1+sin(a)*r,2.6+ring*1.3,.85,.36,ring==0 and 0xf0a8c8 or ring==1 and 0xfad0e0 or 0xffeef4) end end
      ball(s,1,1,4,.9,0xffd968)
    end
  end,{outline=false,foot=14}) end
  for v=1,2 do fine('lanternbloom_'..v,34,44,function(s)
    for i=1,9 do local a=i*2.4 limb(s,cos(a)*1.5,sin(a)*1.5,0,cos(a)*7,sin(a)*7,3+i%3*2,.8,1.3,0x3f6a3c) limb(s,cos(a)*7,sin(a)*7,3+i%3*2,cos(a)*10,sin(a)*10,1.4,1.3,.2,0x578848) end
    for i=1,2+v do
      local a=i*2.2+v
      local x,y,z=cos(a)*5,sin(a)*5,22+i*3.4
      limb(s,cos(a),sin(a),0,cos(a)*2,sin(a)*2,z*.7,.8,.62,0x5c8a44) limb(s,cos(a)*2,sin(a)*2,z*.7,x,y,z,.62,.45,0x6d9c4c) limb(s,x,y,z,x*1.5,y*1.5,z-2.4,.45,.35,0x6d9c4c)
      egg(s,x*1.5,y*1.5,z-6,2.5,2.5,3.3,0xff9c3c,true) egg(s,x*1.5,y*1.5,z-3.4,1.9,1.9,1,0x4b7a3a)
      for j=0,3 do local b=j*1.57 limb(s,x*1.5+cos(b)*2.2,y*1.5+sin(b)*2.2,z-4,x*1.5+cos(b)*1.2,y*1.5+sin(b)*1.2,z-9.2,.35,.2,0xc9582a) end
    end
  end,{outline=false}) end
  for v=1,2 do fine('cotton_'..v,30,30,function(s)
    for i=1,9 do local a=i*2.4+v local q=sqrt(i/9)*6 local x,y,z=cos(a)*q,sin(a)*q,9+hash(i,v,551)*6
      limb(s,cos(a)*1.4,sin(a)*1.4,0,x,y,z,.7,.5,0x6a5236)
      for j=0,1 do local b=a+j*2.6 limb(s,x*.6,y*.6,z*.6,x*.6+cos(b)*3.4,y*.6+sin(b)*3.4,z*.6+.6,.5,1,j==0 and 0x6b8a44 or 0x86a452) end
      for j=0,3 do ball(s,x+cos(j*1.6)*.95,y+sin(j*1.6)*.95,z+1,1.25,0xfbf7ee) end ball(s,x,y,z+1.9,1.1,0xffffff) end
  end,{outline=false}) end
  for v=1,2 do fine('turnip_'..v,28,22,function(s)
    for i=0,1 do
      local x,y=i==0 and -5 or 5,i==0 and 3 or -3
      egg(s,x,y,1.8,2.9,2.9,2.5,0xf0e6e0) egg(s,x,y,3,2.5,2.5,1.7,0xa85aa0)
      for j=0,6 do local a=j*.9+v+i limb(s,x,y,4,x+cos(a)*2.4,y+sin(a)*2.4,9,.55,.9,j%2==0 and 0x5c8c3c or 0x79a84c) limb(s,x+cos(a)*2.4,y+sin(a)*2.4,9,x+cos(a)*5,y+sin(a)*5,8.4+j%3,.9,.3,0x8fbb58) end
    end
  end,{outline=false}) end
  -- Stones -----------------------------------------------------------------------------
  for v=1,3 do fine('redboulder_'..v,48,46,function(s)
    local z=({1,.72,1.2})[v]
    for i=0,13 do
      local a,r=i*2.4+v*1.7,z*sqrt(i)*2.9
      local x,y=cos(a)*r,sin(a)*r
      local w=z*(7.2-i*.36)
      local h=w*(.55+hash(i,v,561)*.62)
      for l=0,3 do egg(s,x,y,h*(.18+l*.36),w*(1-l*.1),w*.88*(1-l*.1),h*.24,({0x8c402c,0xb8623e,0xd98f5e,0xa2502f})[(l+i)%4+1]) end
    end
  end) end
  -- Lights -------------------------------------------------------------------------------
  -- A post in the water with a lantern that hangs above the walk.
  for v=1,2 do fine('mirelamp_'..v,44,78,function(s)
    local d=v==1 and 6.6 or -6.6
    limb(s,0,0,-2,0,0,50,1.9,1.5,0x6c5138) limb(s,-1.6,1,-1,-2.4,1,17,.9,.7,0x55402c)
    for i=0,2 do limb(s,0,-2,14+i*1.6,0,2,14+i*1.6,1.1,1.1,rope) end
    limb(s,0,0,46,d,d,49,1.2,.9,0x6c5138) limb(s,0,0,38,d*.6,d*.6,47,.8,.7,0x55402c) limb(s,d,d,49,d,d,44,.35,.35,rope)
    egg(s,d,d,38.4,3.4,3.4,4.3,0xffb95a,true) for j=0,4 do local a=j*1.257 limb(s,d+cos(a)*1.4,d+sin(a)*1.4,43.4,d+cos(a)*3.5,d+sin(a)*3.5,38.4,.35,.35,0x8a5a2c) limb(s,d+cos(a)*3.5,d+sin(a)*3.5,38.4,d+cos(a)*1.4,d+sin(a)*1.4,33.6,.35,.35,0x8a5a2c) end
    egg(s,d,d,43.6,2.2,2.2,.9,0x5a3d26) egg(s,d,d,33.6,1.7,1.7,.8,0x5a3d26)
  end) end
  -- A lamp of stone. The one that nobody lit has a dark window.
  for _,cold in ipairs{false,true} do fine(cold and 'coldlamp' or 'stonelamp',34,50,function(s)
    local st,moss=cold and 0x8c948e or 0x9ba39c,0x7e9468
    box(s,0,0,1.6,11,11,3.2,st) box(s,0,0,4,8.6,8.6,2,mul(st,.9)) limb(s,0,0,5,0,0,17,2.7,2.3,st) box(s,0,0,18.4,10,10,2.4,st)
    box(s,0,0,23,7.4,7.4,7,cold and 0x262c34 or 0xffc873,0,not cold)
    for d=-1,1,2 do for e=-1,1,2 do box(s,d*3.4,e*3.4,23,1.7,1.7,7.4,st) end end
    quad(s,{-9,-9,27},{9,-9,27},{0,0,34},{0,0,34},st) quad(s,{9,-9,27},{9,9,27},{0,0,34},{0,0,34},moss) quad(s,{-9,-9,27},{-9,9,27},{0,0,34},{0,0,34},moss) quad(s,{-9,9,27},{9,9,27},{0,0,34},{0,0,34},st)
    box(s,0,0,26.8,17,17,1.4,mul(st,.84)) ball(s,0,0,35,1.9,st) ball(s,-4,-4,30,1.4,moss) ball(s,3,5,29.4,1.6,moss)
    if cold then for i=0,6 do local a=i*2.4 ball(s,cos(a)*4.6,sin(a)*4.6,17+i%4*5,1.3,moss) end end
  end) end
  fine('firebowl',48,48,function(s)
    local st=0xd2c6a8
    box(s,0,0,1.8,15,15,3.6,mul(st,.86)) box(s,0,0,4.6,11.6,11.6,2.4,st) limb(s,0,0,5,0,0,15,3.9,3.1,st)
    for i=0,5 do local a=i*1.047 limb(s,cos(a)*3.4,sin(a)*3.4,6,cos(a)*6.8,sin(a)*6.8,16,1,.9,mul(st,.8)) end
    for i=0,7 do egg(s,0,0,16+i*.72,6+i*.72,6+i*.72,.9,i==7 and 0xe8dcc0 or st) end
    egg(s,0,0,21.6,9.6,9.6,.9,0x2a1814)
    for i=0,12 do local a=i*2.4 local r=sqrt(i)*2.1 ball(s,cos(a)*r,sin(a)*r,21.8,1.5,i%3==0 and 0x5a2a1c or i%3==1 and 0xe85a24 or 0xffa83c,i%3>0) end
  end)
  -- The palisade ----------------------------------------------------------------------------
  local function stake(s,x,y,i,seed)
    local tone=({0x7a5638,0x8f6844,0x6a4a30,0x9c7650})[1+floor(hash(i,seed,571)*4)]
    local h=31+hash(i,seed,572)*5
    limb(s,x,y,0,x,y,h,2.05,1.85,tone) limb(s,x,y,h,x,y,h+5.4,1.8,.2,mul(tone,1.35))
  end
  local function fence(s,ax,ay,bx,by,n,seed)
    for i=0,n-1 do local u=(i+.5)/n stake(s,ax+(bx-ax)*u,ay+(by-ay)*u,i,seed) end
    local l=sqrt((bx-ax)^2+(by-ay)^2)
    local nx,ny=(by-ay)/l*-1.9,(bx-ax)/l*1.9
    if ny>0 then nx,ny=-nx,-ny end
    for _,z in ipairs{10,24} do limb(s,ax+nx*1.2,ay+ny*1.2,z,bx+nx*1.2,by+ny*1.2,z,1.1,1.1,0x6b4a30) for i=1,2 do local u=i/3 ball(s,ax+(bx-ax)*u+nx*1.3,ay+(by-ay)*u+ny*1.3,z,1.35,rope) end end
  end
  fine('stake_x',44,64,function(s) fence(s,-11.4,0,11.4,0,6,1) end)
  fine('stake_y',44,64,function(s) fence(s,0,11.4,0,-11.4,6,2) end)
  fine('stake_c',44,70,function(s)
    fence(s,-11.4,0,11.4,0,6,3) fence(s,0,11.4,0,-11.4,6,4)
    limb(s,0,0,0,0,0,42,3.3,3,0x6b4a30) limb(s,0,0,42,0,0,48,3,.4,0x9a7450) for i=0,3 do egg(s,0,0,34+i*1.7,3.7,3.7,.9,i%2==0 and rope or 0xa88c58) end
  end)
  -- Ruins ----------------------------------------------------------------------------------------
  local pale={0xe2d8bd,0xd2c7a9,0xc2b697,0xb3a786}
  for v=1,4 do fine('brokenwall_'..v,46,58,function(s)
    -- Blocks lie in layers. Each corner of the tile ends at another height.
    local high=({{5,3,1,4},{2,5,4,1},{6,6,3,4},{1,2,4,2},{4,1,2,5}})[v]
    for j=0,3 do for i=0,3 do
      local a,b=i/3,j/3
      local h=(high[1]*(1-a)+high[2]*a)*(1-b)+(high[3]*(1-a)+high[4]*a)*b+(hash(i,j,v)-.5)*1.7
      for l=0,floor(max(0,h)) do
        local x,y=-8.5+i*5.66+(l%2)*.5,-8.5+j*5.66
        box(s,x,y,2.6+l*5.2,5.5,5.5,5,mul(pale[1+floor(hash(i+l*3,j,v+572)*4)],.9+hash(l,i,j)*.16),(hash(i,j,l+9)-.5)*.1)
        if hash(i,l,j+v)>.86 then ball(s,x+2,y-2.8,2.6+l*5.2,1.5,0x6f8a48) end
      end
    end end
    for i=1,5 do local a=i*2.4+v box(s,cos(a)*13,sin(a)*13,1.4,4.4,3.6,2.8,pale[i%4+1],a) end
    for i=1,16 do local a=i*2.4+v*2 local r=9+hash(i,v,573)*5 limb(s,cos(a)*r,sin(a)*r,0,cos(a)*(r+1.4),sin(a)*(r+1.4),3+i%3*1.6,.6,.2,i%2==0 and 0x7f9c4a or 0x5c7a3a) end
    for i=1,2+v%3 do local x=-9+i*4.5 local z=6+high[1]*4 for j=0,5 do ball(s,x+sin(j)*1.2,-11.6,max(1,z-j*2.6),1.15,j%2==0 and 0x567a38 or 0x7f9f4c) end end
  end) end
  for v=1,3 do fine('palecolumn_'..v,48,84,function(s)
    local function drum(z,r,c) for i=0,3 do egg(s,0,0,z+i*1.7,r,r,1.5,c) end for i=0,9 do local a=i*.628 limb(s,cos(a)*r*.98,sin(a)*r*.98,z-.6,cos(a)*r*.98,sin(a)*r*.98,z+6,.5,.5,mul(c,.78)) end end
    box(s,0,0,1.8,16.5,16.5,3.6,pale[3]) egg(s,0,0,4.8,7.2,7.2,1.7,pale[1])
    local n=({7,3,7,5})[v]
    for l=0,n-1 do drum(6+l*6.6,5.4-l*.08,pale[1+(l*3+v)%3]) end
    local z=6+n*6.6
    if v==1 or v==3 then egg(s,0,0,z+.6,7,7,2,pale[1]) box(s,0,0,z+3.6,16,16,3.6,pale[2]) for d=-1,1,2 do ball(s,d*6.4,-7.6,z+1.4,2.2,pale[1]) ball(s,7.6,d*6.4,z+1.4,2.2,pale[1]) end
    else tri(s,{-5,-3,z-2},{4,4,z-1},{-2,3,z+5},pale[2]) limb(s,11,-9,2.6,17,-3,2.6,3.4,3.2,pale[2]) end
    if v~=1 then for i=0,13 do local a=i*.55 ball(s,cos(a)*5.9,sin(a)*5.9,5+i*2.6,1.25,i%2==0 and 0x567a38 or 0x86a552) end end
    for i=1,10 do local a=i*2.4 limb(s,cos(a)*9,sin(a)*9,0,cos(a)*11,sin(a)*11,3+i%3*1.5,.6,.2,0x7f9c4a) end
  end) end
  -- Signs and tools of the towns ---------------------------------------------------------------------
  local signs={
    tailor=function(s) limb(s,-3.4,1.8,21,3,1.8,28.6,.8,.5,0xe4e9f4) limb(s,3.4,1.8,21,-3,1.8,28.6,.8,.5,0xe4e9f4) ball(s,-3.8,1.8,20.8,1.5,0xe0584a) ball(s,3.8,1.8,20.8,1.5,0xe0584a) end,
    herbs=function(s) limb(s,0,1.8,20,0,1.8,27,.8,.6,0x8fd05a) for i=-1,1 do limb(s,0,1.8,22+abs(i),i*4,1.8,26.4+(i==0 and 3 or 0),1,1.6,i==0 and 0xb6ec7a or 0x7fc24c) end end,
    cook=function(s) egg(s,0,1.8,23,4.4,1.2,3.4,0xc8ccd8) limb(s,-4.6,1.8,25,4.6,1.8,25,.9,.9,0xeef0f6) for i=-1,1 do limb(s,i*2.2,1.8,27,i*2.2+.8,1.8,30,.6,.3,0xffffff) end end}
  for _,name in ipairs{'tailor','herbs','cook'} do
    if not k.have('sign_'..name) then k.sign(name,signs[name]) end
  end
  thing('loom',40,48,function(s)
    for d=-1,1,2 do limb(s,-2,d*9,0,-2,d*9,30,1.3,1.2,wood) limb(s,-2,d*9,2,6,d*9,1,1.1,1,wood) end
    limb(s,-2,-10,29,-2,10,29,1.5,1.5,wood2) limb(s,-1,-9,9,-1,9,9,1.4,1.4,wood2)
    for i=-7,7 do limb(s,-1.4,i*1.12,28,-1,i*1.12,10,.42,.42,i%2==0 and 0xe8dcc0 or 0xc8b890) end
    box(s,-.6,0,15,1,16,10,0xa83a44) for i=-1,1 do box(s,.2,0,15+i*3.4,.6,15,1.1,i==0 and 0xf0c860 or 0x2f5a80) end limb(s,1,-9,21,1,8,21,.8,.8,wood2)
  end)
  for v=1,2 do fine('bale_'..v,40,36,function(s)
    -- Cotton in sacks, and one bale that lies open.
    for q=0,2 do
      local x,y,z=({-5,6,0})[q+1],({4,-3,1})[q+1],({5,5,14.5})[q+1]
      if q<2 or v==1 then
        for i=1,46 do local a=i*2.4 local b=1-2*(i-.5)/46 local c=sqrt(1-b*b) ball(s,x+cos(a)*c*6.4,y+sin(a)*c*5.6,z+b*4.3,1.9,i%3==0 and 0xf6f0e2 or 0xe6dcc6) end
        for d=-1,1,2 do for i=0,7 do local a=i*.785 local b=a+.785 limb(s,x+d*2.6,y+cos(a)*6.7,z+sin(a)*5.4,x+d*2.6,y+cos(b)*6.7,z+sin(b)*5.4,.5,.5,0x8a5a34) end end
      end
    end
  end) end
  fine('creel_1',40,34,function(s)
    -- Two traps of reed for eels and a wet net.
    for q=0,1 do local y=-5+q*9 for i=0,8 do local u=i/8 local r=4.3-abs(u-.35)*3.4 for j=0,7 do local a=j*.785 ball(s,-8+u*16,y+cos(a)*r,4.4+sin(a)*r,.72,(i+j)%2==0 and 0xb8944e or 0x7d6032) end end for j=0,5 do local a=j*1.047 limb(s,-8,y+cos(a)*2.6,4.4+sin(a)*2.6,8,y+cos(a)*2,4.4+sin(a)*2,.4,.4,0xcfae68) end end
    for i=1,22 do local a=i*2.4 local r=sqrt(i)*1.1 ball(s,9+cos(a)*r,7+sin(a)*r,1.4,.9,i%3==0 and 0x9ab0a8 or 0x5f7a78) end
  end)
  fine('creel_2',40,42,function(s)
    for i=0,9 do local u=i/9 egg(s,-4,3,1+u*13,5.6+sin(u*pi)*1.7,5.6+sin(u*pi)*1.7,.95,i%2==0 and 0xb08c4c or 0x8a6a38) end egg(s,-4,3,14.6,5,5,.7,0x2a3a40)
    for i=0,5 do local a=i*1.3 limb(s,-4+cos(a)*3,3+sin(a)*3,14.6,-4+cos(a)*3.6,3+sin(a)*3.6,18+i%2*2,1.1,.5,i%2==0 and 0x8fb0c0 or 0xb8ccd4) end
    limb(s,8,-6,0,8,-6,26,.9,.8,wood2) limb(s,8,-6,25,8,3,23,.7,.6,wood2) for i=0,2 do limb(s,8,-4+i*3,23.8,8,-4+i*3,14,1.6-i*.2,.7,0x9ab8c4) limb(s,8,-4+i*3,14,8,-5.4+i*3,11.4,.8,1.1,0x7a9aa8) end
  end)
  for v=1,3 do fine('stele_'..v,36,70,function(s)
    local st=({0x8d9694,0x7f8a88,0x9aa19a})[v]
    local h=({38,30,46})[v]
    box(s,0,0,1.6,13,17,3.2,mul(st,.84))
    for l=0,floor(h/5) do local w=13.4-l*.42 box(s,0,0,5.5+l*5,5.6,w,5.2,mul(st,.92+hash(l,v,581)*.16),(v-2)*.05) end
    local z=8+floor(h/5)*5 egg(s,0,0,z,2.9,5.4,3.4,st)
    -- Names in an old script.
    for l=0,floor(h/5)-2 do for i=-2,2 do if hash(l,i+3,v+582)>.28 then limb(s,3.1,i*2+hash(l,i,583),z-9-l*5,3.1,i*2-.7,z-6.6-l*5,.42,.3,0x4a5452) end end end
    for i=1,9 do local a=i*2.4 ball(s,2.8+hash(i,v,584),cos(a)*6,2+hash(i,v,585)*h*.6,1.2,i%2==0 and 0x6f8f4c or 0x54743c) end
  end) end
  -- A scarecrow with the head of a turnip and the hat of a drover.
  fine('scarecrow',52,68,function(s)
    limb(s,0,0,0,0,0,30,1.3,1.1,0x6b4a30) limb(s,0,-13,25,0,13,26,1,1,0x7d5735)
    -- The coat: strips of cloth that end at different heights.
    for i=-3,3 do local z=12+hash(i+4,1,591)*4 limb(s,.6,i*1.5,26,.9,i*2,z,1.5,1.5,i%2==0 and 0x7a4a3c or 0x6a3f34) end
    egg(s,0,0,25.4,2.7,5.2,2.2,0x7a4a3c) limb(s,1.6,-3,20,1.8,3,18.4,.7,.7,0xcdb078)
    for d=-1,1,2 do
      limb(s,0,d*4,26,0,d*10.4,25.4,2,1.7,0x7a4a3c) limb(s,0,d*8,25.6,.2,d*9.4,22,1.5,1.2,0x6a3f34)
      for i=0,4 do limb(s,0,d*11,25.4,sin(i*2)*1.8,d*(13.6+i%2),23.4+i*1.1,.5,.25,i%2==0 and 0xe2c06a or 0xc89c48) end
    end
    for i=0,5 do local q=i*1.05 limb(s,1,cos(q)*1.4,28,1.6+cos(q),sin(q)*3.4,25.6,.5,.3,0xe2c06a) end
    -- The head: white below and violet above, with a cut face.
    egg(s,.4,0,32.4,4.6,4.6,4.5,0xf6ecdf) egg(s,0,0,35.4,4.4,4.4,3,0xb866ac) limb(s,1,0,28.6,1.6,0,26.6,1,.2,0xe8dccb)
    for d=-1,1,2 do limb(s,4.6,d*1.9,33.4,4.4,d*1.1,32.8,.8,.6,0x2a1420) end limb(s,4.4,-2.2,30.6,4.8,0,29.9,.55,.55,0x2a1420) limb(s,4.8,0,29.9,4.4,2.2,30.6,.55,.55,0x2a1420)
    egg(s,-1.2,0,38.4,7.2,7.2,.9,0x6b4a32) egg(s,-1.4,0,40.6,3.6,3.6,3,0x7d5a3c) limb(s,-4.4,-1,39.4,2,1,39.2,.6,.6,0x3f2a1c) limb(s,-1,3.2,40,1,5.4,45,.5,.15,0x3a3a48)
  end)
  -- A hatch of old planks with iron bands in a frame of pale stone. It lies flat.
  fine('hatch',44,30,function(s)
    local st=0xc6bba0
    box(s,0,0,.8,17,17,1.6,st)
    for i=0,7 do local q=(i-3.5)*2.1 box(s,(i%4-1.5)*4.2,i<4 and 8 or -8,1,3.9,2.4,2.2,mul(st,.88+hash(i,2,592)*.2)) box(s,i<4 and 8 or -8,(i%4-1.5)*4.2,1,2.4,3.9,2.2,mul(st,.88+hash(i,3,592)*.2)) end
    for i=-2,2 do box(s,0,i*2.6,1.9,13,2.3,1.5,({0x6a4a30,0x7d5735,0x5f4229})[(i+2)%3+1]) end
    for d=-1,1,2 do box(s,d*3.8,0,2.7,1.5,13,.6,0x4a4f5c) for i=-1,1 do dot(s,d*3.8,i*4.6,3.3,0x9aa2b0,2,2,2) end end
    for i=0,9 do local q=i/9*2*pi limb(s,cos(q)*1.9,sin(q)*1.9,3.2,cos(q+.7)*1.9,sin(q+.7)*1.9,3.2,.42,.42,0x8a92a2) end
    for i=1,6 do local q=i*2.4 ball(s,cos(q)*9.4,sin(q)*9.4,.6,1.1,i%2==0 and 0x6f8f4c or 0x54743c) end
  end,{foot=13})
  -- A stone that sings: tall crystals on a foot of dark rock.
  fine('songstone',46,74,function(s)
    for i=0,11 do local q=i*2.4 ball(s,cos(q)*(3+i%3*2),sin(q)*(3+i%3*2),1+i%2,3-i%3*.6,i%2==0 and 0x5a5566 or 0x6d687c) end
    local ramp={0x5a62b8,0x7d8ae0,0xa8bcf8,0xdcecff}
    local function shard(x,y,h,w,lean,turn)
      local tx,ty=x+cos(turn)*lean,y+sin(turn)*lean
      for i=0,5 do
        local q,r=i/6*2*pi+turn,(i+1)/6*2*pi+turn
        local face=cos(q+.52-.8)*.5+.5
        local c=ramp[1+floor(face*3.4)]
        quad(s,{x+cos(q)*w,y+sin(q)*w,2},{x+cos(r)*w,y+sin(r)*w,2},{tx+cos(r)*w*.8,ty+sin(r)*w*.8,h*.78},{tx+cos(q)*w*.8,ty+sin(q)*w*.8,h*.78},c,0,true)
        tri(s,{tx+cos(q)*w*.8,ty+sin(q)*w*.8,h*.78},{tx+cos(r)*w*.8,ty+sin(r)*w*.8,h*.78},{tx+cos(turn)*lean*.3,ty+sin(turn)*lean*.3,h},mix(c,0xffffff,.25),0,true)
      end
    end
    shard(-1,1,44,3.6,2,.4) shard(3.4,-2.4,28,2.6,3.4,-.6) shard(-3.6,-3,24,2.3,3.6,3.6) shard(1.4,4.6,20,2,3.4,1.5) shard(5.6,2.4,13,1.6,2.6,.3)
  end)
  thing('herbrack',44,46,function(s)
    for d=-1,1,2 do limb(s,-4,d*10,0,0,d*10,27,1.1,1,wood) limb(s,4,d*10,0,0,d*10,27,1.1,1,wood) end
    for i=0,1 do limb(s,i*2-1,-11,26-i*8,i*2-1,11,26-i*8,.9,.9,wood2) end
    for i=-3,3 do for r=0,1 do local c=({0x6f9a44,0xc8a44a,0xa84a5a,0x7a8ac0,0x4f7a3a,0xd8c07a})[(i+3+r*3)%6+1] local z=25-r*8 limb(s,r*2-1,i*3,z,r*2-1,i*3,z-3,.5,.5,0xcdb078) limb(s,r*2-1,i*3,z-2.6,r*2-1,i*3+.3,z-7,1,1.6,c) end end
  end)
  -- The light of a firefly.
  local fly=S.new(4,4,2,2) fly.density=2
  for _,q in ipairs{{1,1,0xfffbd0},{2,1,0xfff0a0},{1,2,0xffe884},{2,2,0xe8d060}} do put(fly,q[1],q[2],q[3]) end
  keep('southland_fly',fly,true)
  -- A closed tile below a large picture.
  local s=S.new(2,2,1,1) s.density=2 put(s,0,0,0x000000,1) keep('blocker',s,true)
  -- Old weapons that stand in the ground.
  for v=1,4 do fine('oldblade_'..v,30,44,function(s)
    local rust,grey,grip=0x8a5a3c,0x9aa0a8,0x4c3524
    if v==1 then limb(s,1,0,0,-1.6,.8,19,1.5,1.3,grey) limb(s,.2,0,7,-.6,.4,13,1.6,1.5,rust) limb(s,-4.6,.4,19,1.6,1.2,20.4,1,1,rust) limb(s,-1.7,.8,20,-2.6,1.2,26,.9,.8,grip) ball(s,-2.7,1.3,27,1.2,rust)
    elseif v==2 then limb(s,0,0,0,4,-2,33,.95,.8,grip) limb(s,3.8,-1.9,32,4.8,-2.4,40,1.7,.2,grey) limb(s,3.6,-1.8,31,3.8,-1.9,33,1.5,1.5,rust) quad(s,{3.4,-1.7,29},{3,-1.5,21},{8,-3,18},{7,-3,27},0x7a3a3a)
    elseif v==3 then limb(s,0,0,0,-3,2,24,1.1,1,grip) egg(s,-3.4,2.2,24,1.6,5.4,4.2,grey) egg(s,-3.4,6.2,24,1.2,1.6,5.6,rust) limb(s,5,-4,0,6.4,-5,11,1.2,1,grey) limb(s,6.4,-5,11,7,-5.6,15,.9,.8,grip)
    else egg(s,-1,2,3,3,7.4,7.4,rust) egg(s,.6,2,3.4,2.4,5.6,5.6,0x6d7480) ball(s,2.6,2,4,1.7,grey) limb(s,5,-5,0,2,-3.6,17,1.1,.9,grey) limb(s,2,-3.6,17,1.4,-3.2,21,.9,.8,grip) limb(s,.4,-6,16.4,3.4,-1,17.6,.8,.8,rust) end
    for i=1,6 do local a=i*2.4 limb(s,cos(a)*4,sin(a)*4,0,cos(a)*5,sin(a)*5,3+i%3,.5,.2,0x6d8450) end
  end) end
  -- Icons of the harvest.
  if not k.have('i_cotton') then icon('cotton',function(s) limb(s,0,-1,-6,0,0,0,.8,.7,0x6a5236) for i=0,4 do local a=i*1.257 limb(s,0,0,-1.6,0,cos(a)*4,-1+sin(a)*3.4,1,.4,0x7d6438) end for i=0,6 do local a=i*2.4 ball(s,1,cos(a)*2.4,2+sin(a)*2.4,2.6,0xfbf7ee) end ball(s,2,0,2.4,2.4,0xffffff) end) end
  if not k.have('i_turnip') then icon('turnip',function(s) egg(s,0,0,-1.4,4.6,4.6,4.4,0xf0e6e0) egg(s,0,0,.8,4.2,4.2,3,0xa85aa0) limb(s,0,0,-5,0,.6,-8,1,.2,0xe8dcd4) for i=-2,2 do limb(s,0,0,3,0,i*2.2,8,.6,1.2,i%2==0 and 0x79a84c or 0x5c8c3c) end end) end
  -- Icons of the food and the hats.
  icon('milk',function(s) egg(s,0,0,-2.4,4.6,4.6,4.8,0xc98d58) limb(s,0,0,1.4,0,0,5,2.6,2.9,0xb9794a) egg(s,.9,0,5.4,2.4,2.6,.9,0xfffaf0) for i=0,5 do local a=-1.4+i*.55 ball(s,0,4.1+cos(a)*2.4,1.2+sin(a)*3,.85,0x9a6238) end for i=-2,2 do ball(s,4.2,i*1.4,-1.6+i%2*.8,.6,0xf0d8b0) end end)
  icon('eel',function(s) for i=0,26 do local u=i/26 egg(s,sin(u*9)*1.2,-6.4+u*12.8,sin(u*8.4)*3.4-1,1.4,1.5-u*.7,1.7-u*1,u<.12 and 0x4d6a4c or i%4==0 and 0x3c5640 or 0x5f8054) end for i=2,22,2 do local u=i/26 ball(s,1.6,-6.4+u*12.8,sin(u*8.4)*3.4-2,.7,0xd8d49a) end ball(s,1.6,-6.7,-.4,.55,0xffe070) end)
  icon('smoked_eel',function(s) limb(s,0,-7.4,-4.4,0,7.4,4.6,.6,.6,0xc8a868) for i=0,24 do local u=i/24 local a=u*15 egg(s,cos(a)*1.9,-5+u*10,-2.9+u*6+sin(a)*1.9,1.4,1.4,1.4,i%3==0 and 0x6a3a1e or 0xb0692f) end for i=1,5 do ball(s,2.6,-5+i*1.8,-2.6+i*1.1,.6,0xe8a85a) end end)
  icon('turnip_stew',function(s) egg(s,0,0,-1.8,6.6,6.6,4.4,0x8a5a36) egg(s,0,0,1.4,6.8,6.8,1.5,0x6d4427) egg(s,.8,0,2.2,5.8,5.9,1.1,0xdca04e) for i=0,7 do local a=i*2.4 ball(s,1.4+cos(a)*2.6,sin(a)*3.4,3,1.1,i%3==0 and 0xb06aa4 or i%3==1 and 0xf6ece0 or 0x78a04a) end limb(s,-1,3,3,-2.4,7,8,.6,.8,0xc89a62) end)
  icon('hill_tea',function(s) egg(s,0,0,-1.8,4.4,4.4,4.4,0x6f9a94) limb(s,0,0,0,0,0,2.4,4.5,4.9,0x7fb0a8) egg(s,.9,0,2.8,4.2,4.3,.9,0xa8b84a) egg(s,0,0,-5,2.6,2.6,.8,0x4f7a76) for i=0,5 do ball(s,0,-1.6+sin(i*1.5)*1.1,4.4+i*.75,.75-i*.06,0xeef4f0) ball(s,0,1.8+sin(i*1.5+2)*1.1,4.2+i*.7,.6-i*.05,0xdce8e4) end end)
  -- The things with a name: a star of tin, two rings and a small lamp.
  icon('marshal_star',function(s) for i=0,4 do local a=i*1.2566+1.5708 local b,c=a-.6283,a+.6283 tri(s,{.6,0,0},{0,cos(a)*8.4,sin(a)*8.4},{0,cos(b)*3.7,sin(b)*3.7},0xe2e8f0) tri(s,{.6,0,0},{0,cos(c)*3.7,sin(c)*3.7},{0,cos(a)*8.4,sin(a)*8.4},0xaab4c4) ball(s,.4,cos(a)*8.4,sin(a)*8.4,1.1,0xd8dee8) end egg(s,.8,0,0,1.2,2.6,2.6,0xb8442e) egg(s,1.4,0,0,1,1.3,1.3,0xf0c860) end)
  icon('last_watch',function(s) for i=0,19 do local a=i/20*2*pi limb(s,0,cos(a)*5,sin(a)*5-1.6,0,cos(a+.32)*5,sin(a+.32)*5-1.6,1.1,1.1,i%5==0 and 0xf0d890 or 0xb08a4a) end egg(s,.6,0,4.6,2,2.6,2.2,0x5f9a86) egg(s,1.4,0,4.9,1.4,1.6,1.3,0xb8fff0,true) end)
  icon('choirstone',function(s) for i=0,19 do local a=i/20*2*pi limb(s,0,cos(a)*5,sin(a)*5-2,0,cos(a+.32)*5,sin(a+.32)*5-2,1.1,1.1,i%4==0 and 0xf0f4ff or 0x9aa4bc) end for i=-2,2 do local h=6-abs(i)*1.5 limb(s,.8,i*1.5,3,.8,i*1.9,3+h,1.05,.2,i%2==0 and 0xc8dcff or 0x7d8ae0,true) end end)
  icon('nameday_lamp',function(s) box(s,0,0,-6,7,7,1.8,0x4f8a72) box(s,0,0,-1.4,5,5,7,0xffd486,0,true) for d=-1,1,2 do for e=-1,1,2 do limb(s,d*2.6,e*2.6,-5,d*2.6,e*2.6,2.4,.7,.7,0x6fae92) end end quad(s,{-5,-5,2.4},{5,-5,2.4},{0,0,6.4},{0,0,6.4},0x7fc4a4) quad(s,{5,-5,2.4},{5,5,2.4},{0,0,6.4},{0,0,6.4},0x5f9a80) quad(s,{-5,5,2.4},{5,5,2.4},{0,0,6.4},{0,0,6.4},0x8fd4b4) ball(s,0,0,6.8,1.1,0xf0c860) limb(s,0,0,7,0,0,9.4,.4,.4,0xf0c860) end)
  icon('drover_hat',function(s) egg(s,0,0,-2.4,7.4,7.8,1.3,0x7a5334) egg(s,0,0,-1.9,6.6,7,1,0x8f6540) egg(s,0,0,1.2,3.9,4.2,3.6,0x8a5f3b) limb(s,-2,0,4.6,2.4,0,4.4,1.1,1.1,0x5e3f28) for i=0,14 do local a=i/14*2*pi egg(s,cos(a)*4,sin(a)*4.3,-.9,.8,.8,.8,0xb8442e) end end)
  icon('reed_hat',function(s) for i=0,9 do local u=i/9 egg(s,0,0,-3+u*8.6,7.8*(1-u)^.86+.5,7.8*(1-u)^.86+.5,.95,i%2==0 and 0xe2c884 or 0xc4a45e) end for i=0,7 do local a=i/8*2*pi limb(s,cos(a)*7.4,sin(a)*7.4,-2.6,0,0,6,.3,.3,0xa48446) end end)
end
