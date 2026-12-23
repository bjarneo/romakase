-- The things of The First Fire, the icons and the large pictures.
-- P.big in games/thornkeep/more/firstfire.lua holds the sizes and the tiles of the large pictures.
local floor,sin,cos,pi,min,max,abs,sqrt,atan2=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt,math.atan2
local U=22.627              -- One tile.
local CE,SE=cos(math.rad(30)),sin(math.rad(30))
return function(k,B)
  local S,keep,put,thing,icon,hash,mix,mul,ink=k.S,k.keep,k.put,k.thing,k.icon,k.hash,k.mix,k.mul,k.ink
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local iron,iron2,iron3,rust=0x4c4a56,0x6e6b78,0x2e2c36,0x8a4a2c
  local glass,glass2,glass3,shine=0x2a2438,0x443c5c,0x16121f,0xb4a8dc
  local bone,bone2,bone3=0xe6dac0,0xc9b896,0x9a8768
  local ash,ash2,ash3=0x8a8288,0xa8a0a4,0x5e565e
  local rock,rock2,rock3=0x3a333e,0x554b58,0x251f29
  local fire,fire2,hot,white=0xe8481a,0xff8a24,0xffc64e,0xfff0a8
  local ISO=math.rad(315)
  local function fine(name,w,h,fn,o) o=o or {} thing(name,w,h,fn,{density=2,foot=o.foot,grain=o.grain or 41,outline=o.outline,ink=o.ink}) end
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
  -- Draw a large picture. A flat one is one piece, and another one has a piece for each column of 16 pixels.
  local function big(name,fn,o)
    o=o or {}
    local b=assert(B[name],name)
    local left,dens=b.left or b.w/2,o.density or 2
    local s=S.new(b.w*dens,b.h*dens,left*dens,b.up*dens) S.clear(s) S.face(s,ISO)
    s.k,s.density=dens,dens
    fn(s)
    if o.grain~=false then skin(s,function(x,y,z,c,px,py) return mul(c,.86+.24*hash(px,py,19)) end) end
    if o.outline~=false then S.outline(s,ink) end
    if b.flat then keep(name,s) return end
    for c=1,b.w/16 do
      local q=S.new(16*dens,b.h*dens,left*dens-(c-1)*16*dens,b.up*dens) q.density=dens
      local any
      for y=0,b.h*dens-1 do for x=0,16*dens-1 do
        local i,j=(y*s.w+(c-1)*16*dens+x)*4,(y*16*dens+x)*4
        if s.px[i+3]>0 then any=true for a=0,3 do q.px[j+a]=s.px[i+a] end end
      end end
      if any then keep(name..'_'..c,q) end
    end
  end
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
  -- A ring of a chain around the point x,y,z. The angle a turns it, and up=true lets it stand.
  local function link(s,x,y,z,r,w,a,c,up)
    local px,py,pz
    for i=0,10 do
      local t=i*pi/5
      local u,v=cos(t)*r*1.35,sin(t)*r
      local qx,qy,qz
      if up then qx,qy,qz=x+cos(a)*u,y+sin(a)*u,z+v else qx,qy,qz=x+cos(a)*u-sin(a)*v,y+sin(a)*u+cos(a)*v,z end
      if px then limb(s,px,py,pz,qx,qy,qz,w,w,c) end
      px,py,pz=qx,qy,qz
    end
  end
  -- Coals in a bowl.
  local function coals(s,x,y,z,r,lit) for i=0,floor(r*1.5) do local a,q=i*2.4,sqrt(i/(r*1.5))*r*.82 ball(s,x+cos(a)*q,y+sin(a)*q,z,1.7,lit and (i%3==0 and 0x6a2418 or i%3==1 and fire2 or hot) or (i%2==0 and 0x2a262e or 0x4a444e),lit and i%3>0) end end

  for _,name in ipairs{'ff_gate','ff_block','ff_wallblock','ff_ballista','ff_way'} do local s=S.new(2,2,1,1) s.density=1 keep(name,s) end
  do local s=S.new(34,18,17,9) s.density=1 for i=0,15 do keep('f_ff_float_'..i,s) end end

  -- Small things -----------------------------------------------------------------------------------------
  -- The stone of the embers: a black slab with three hollows. The scene puts a light into each full one.
  fine('ff_stone',48,64,function(s)
    egg(s,0,0,.8,12,11,2.4,ash3)
    for i=0,13 do local u=i/13 box(s,0,0,2+u*38,19-u*4,8-u*1.5,4,mul(glass2,.82+hash(i,1,61)*.34),0) end
    box(s,0,0,42.6,17,8,2.6,iron2,0) for e=-1,1,2 do limb(s,e*8,0,41,e*11,0,48,1.7,.4,bone3) end
    for i=0,2 do local z=32-i*10.4 egg(s,0,-4.4+i*.12,z,3.6,1,3.6,0x120d14) for q=0,9 do local a=q*pi/5 ball(s,cos(a)*4.3,-4.4+i*.12,z+sin(a)*4.3,.75,rust) end end
  end,{foot=12})
  -- Fine ash in a heap. A hand went through it.
  fine('ff_heap',56,36,function(s)
    for i=0,16 do local a=i*2.4 local r=sqrt(i/16)*11 egg(s,cos(a)*r,sin(a)*r*.8,0,7-r*.2,6-r*.2,5.6-r*.34+hash(i,1,62)*1.4,i%3==0 and ash2 or i%3==1 and ash or 0x9a9296) end
    for i=0,3 do limb(s,-4+i*2.2,-7.6,2.2-i*.2,1+i*2.2,-3.4,5,.7,.6,ash3) end
    for i=0,3 do local a=i*2.1 dot(s,cos(a)*8,sin(a)*6,4,fire2,4,1,1) end
  end,{foot=13})
  -- A ring of iron in the road with a dark throat.
  fine('ff_vent',44,26,function(s)
    egg(s,0,0,-.2,11,11,.9,iron3) egg(s,0,0,.5,8.4,8.4,.7,0x120a0e)
    for i=0,11 do local a=i*pi/6 ball(s,cos(a)*9.8,sin(a)*9.8,1,1.3,i%3==0 and rust or iron2) end
    for i=-2,2 do limb(s,i*3.4,-sqrt(64-i*i*11),1.1,i*3.4,sqrt(64-i*i*11),1.1,.7,.7,iron) end
    egg(s,0,0,.9,3,3,.4,0xc84818,true)
  end)
  -- The stand of a wheel. Its chain goes into the ground. The scene draws the wheel in 4 steps of a turn, so that it can move.
  fine('ff_wheel',56,64,function(s)
    egg(s,0,0,.6,12,10,1.6,rock3) box(s,-5,2,10,5,5,20,iron3,.2) box(s,5,2,10,5,5,20,iron3,.2) box(s,0,3,3,17,8,5,iron,.3)
    for i=0,3 do link(s,6+i*.3,7,18-i*4.6,2.2,.9,i%2*pi/2,iron2,true) end
  end,{foot=13})
  for v=0,3 do fine('ff_rim_'..v,56,64,function(s)
    for i=0,15 do local a,b=i*pi/8,(i+1)*pi/8 limb(s,cos(a)*13,-3,25+sin(a)*13,cos(b)*13,-3,25+sin(b)*13,1.9,1.9,i%4==0 and rust or iron2) end
    for i=0,3 do local a=i*pi/4+.3+v*pi/16 limb(s,cos(a)*13,-3,25+sin(a)*13,-cos(a)*13,-3,25-sin(a)*13,1.1,1.1,iron2) for e=-1,1,2 do limb(s,e*cos(a)*14,-3,25+e*sin(a)*14,e*cos(a)*18,-3.6,25+e*sin(a)*18,1.5,1.1,bone3) end end
    egg(s,0,-4.4,25,3.6,2.2,3.6,0xb0703a) ball(s,0,-6,25,1.5,hot,true)
  end,{foot=13}) end
  -- The lamp of the deep: three black blades hold a bowl of fire.
  local function lamp(name,lit,size) fine(name,46,58,function(s)
    egg(s,0,0,.8,10*size,10*size,1.8,rock3)
    for i=0,2 do local a=i*2.094+.6 bend(s,{{cos(a)*9*size,sin(a)*9*size,1,2.6},{cos(a)*3,sin(a)*3,11,2.1},{cos(a)*5,sin(a)*5,19,1.9},{cos(a)*10*size,sin(a)*10*size,31,.5}},i==1 and glass2 or iron,6) limb(s,cos(a)*9.4*size,sin(a)*9.4*size,29,cos(a)*10*size,sin(a)*10*size,32,.6,.2,shine) end
    for i=0,6 do egg(s,0,0,15+i*.9,4+i*size,4+i*size,1,i==6 and iron2 or iron3) end
    egg(s,0,0,21.6,8.6*size,8.6*size,.8,lit and 0x3a1610 or 0x140f16) coals(s,0,0,22,8.4*size,lit)
  end,{foot=11}) end
  lamp('ff_lamp',true,1) lamp('ff_bowl',false,1.12)
  -- The place to rest: a pot over three stones, two rolls of blankets and a sack.
  for _,lit in ipairs{false,true} do fine(lit and 'ff_camp' or 'ff_camp_cold',68,44,function(s)
    egg(s,2,2,.4,17,14,1.2,lit and 0x4a342e or 0x3a343a)
    for i=0,6 do local a=i*.9 egg(s,8+cos(a)*5.6,-4+sin(a)*5.6,1.4,2.2,2,1.7,i%2==0 and rock2 or rock) end
    for i=0,3 do local a=i*pi/4 limb(s,8-cos(a)*4.6,-4-sin(a)*4.6,1.6,8+cos(a)*4.6,-4+sin(a)*4.6,2.6,1.3,1.2,lit and 0x4a2418 or 0x5a4436) end
    if lit then for i=0,6 do ball(s,8+cos(i*2.4)*2.8,-4+sin(i*2.4)*2.8,2.8,1.5,i%2==0 and fire2 or hot,true) end end
    for i=0,1 do local x,y=-9+i*2,5-i*13 limb(s,x-5,y,3.2,x+6,y,3.2,3.2,3,i==0 and 0x7a3a34 or 0x3f5a6a) limb(s,x-2,y,3.2,x-1,y,3.2,3.5,3.5,0xc8a868) limb(s,x+3,y,3.2,x+4,y,3.2,3.4,3.4,0xc8a868) egg(s,x+7,y,3.2,1,2.4,2.4,0xd8c8a0) end
    egg(s,-14,-1,4,4.4,4,4.6,0x8a6a48) limb(s,-14,-1,8,-13.6,-1,11,1.8,1,0x6a4c34) egg(s,14,7,3,2.6,2.6,3,iron2) limb(s,12,7,6.4,16,7,6.4,.6,.6,iron3)
  end,{foot=15}) end
  -- A basket with torches.
  fine('ff_basket',40,46,function(s)
    for i=0,6 do local r=6.4+i*.42 egg(s,0,0,1+i*2,r,r,1.4,i%2==0 and 0x9a7448 or 0x7a5834) end
    for i=0,9 do local a=i*.63 limb(s,cos(a)*7,sin(a)*7,1,cos(a)*9.2,sin(a)*9.2,14,.6,.6,0x5a4028) end
    egg(s,0,0,14,7.8,7.8,.7,0x2a1c14)
    for i=0,5 do local a=i*1.05+.3 local x,y=cos(a)*4,sin(a)*4 limb(s,x*.4,y*.4,8,x*1.7,y*1.7,24+i%3*2,1.1,1.1,0x8a6440) egg(s,x*1.8,y*1.8,26+i%3*2,2.2,2.2,3,i%2==0 and 0x3a2c2a or 0x54403a) limb(s,x*1.75,y*1.75,23.6+i%3*2,x*1.78,y*1.78,24.6+i%3*2,2.3,2.3,0xc8b078) end
  end,{foot=9})
  -- The post of a bell is a bone. The scene draws the bell in 5 places of its swing.
  fine('ff_bell',44,66,function(s)
    egg(s,0,0,.8,8,8,2,ash3) bend(s,{{-3,3,0,3},{-6,5,18,2.6},{-4,3,36,2.2},{3,-2,46,1.6},{7,-5,42,.8}},function(u,j) return j%3==0 and bone3 or j%2==0 and bone or bone2 end,6)
  end,{foot=9})
  for v=0,4 do fine('ff_toll_'..v,44,66,function(s)
    local w=(v-2)*.3
    local function hang(z) return 5.4+sin(w)*z,-4,42-cos(w)*z end
    local x,y,z=hang(4) limb(s,5.4,-4,42,x,y,z,.7,.7,iron2)
    for i=0,8 do local u=i/8 x,y,z=hang(5+u*11) egg(s,x,y,z,2+u*u*3.6+u,2+u*u*3.6+u,1,i%4==1 and rust or mix(0x8a8694,iron3,u)) end x,y,z=hang(17.4) ball(s,x-w*3,y,z,1.6,iron2)
  end,{foot=9}) end
  -- The perch of the steed: a bar of iron with a broken chain, and straw below it.
  fine('ff_perch',64,48,function(s)
    for i=0,14 do local a=i*2.4 local r=sqrt(i/14)*15 egg(s,cos(a)*r,sin(a)*r*.8,.4,5,4,1,i%2==0 and 0xb09a5e or 0x8a7644) end
    for i=0,9 do local a=i*2.4 limb(s,cos(a)*13,sin(a)*10,1.4,cos(a)*13+4,sin(a)*10+3,1.6,.4,.3,0xd8c47e) end
    limb(s,-9,0,0,-9,0,16,2.2,2,iron) limb(s,9,0,0,9,0,16,2.2,2,iron) limb(s,-12,0,17,12,0,17,2.4,2.4,iron2) for e=-1,1,2 do ball(s,e*12.4,0,17,2.9,rust) end
    for i=0,3 do link(s,3+i*.6,-2.6-i*1.2,14-i*4,1.9,.8,i%2*pi/2,iron2,true) end link(s,7,-9,1.4,2,.8,.4,iron2) link(s,11,-11,1.4,2,.8,1.2,iron2)
  end,{foot=15})
  -- A pillar of The Hearth: black glass around a core that can burn.
  fine('ff_column',56,150,function(s)
    box(s,0,0,3,24,24,6,rock,.4) box(s,0,0,8,20,20,5,rock2,.4)
    for i=0,30 do local z=11+i*3.6 local r=7.6-1.5*sin(i/30*pi) egg(s,0,0,z,r,r,2.6,i%6==0 and iron2 or mul(glass2,.82+hash(i,1,63)*.4)) end
    for q=0,3 do local a=q*pi/2+pi/4 for i=0,11 do local z=16+i*8.4 local w=7.8-1.5*sin(i/12*pi) limb(s,cos(a)*w,sin(a)*w,z,cos(a+.24)*w,sin(a+.24)*w,z+6,1.5,.5,i%2==0 and shine or glass3) end end
    egg(s,0,0,122,10,10,3,iron) box(s,0,0,127,23,23,7,rock2,.4) box(s,0,0,132,26,26,4,rock,.4)
    for i=0,3 do local a=i*pi/2 limb(s,cos(a)*12,sin(a)*12,130,cos(a)*18,sin(a)*18,139,2.4,.4,bone3) end
  end,{foot=16})
  -- A winch with a thick chain on its drum.
  fine('ff_winch',64,52,function(s)
    box(s,0,0,1.6,30,20,3.2,rock3,.3) for e=-1,1,2 do box(s,e*11,0,11,4,12,18,iron,.2) limb(s,e*11,-5,2,e*11,0,20,1.6,1.4,iron2) end
    limb(s,-11,0,14,11,0,14,6,6,iron3) for i=-3,3 do for q=0,7 do local a,b=q*pi/4,(q+1)*pi/4 limb(s,i*2.7,cos(a)*6.8,14+sin(a)*6.8,i*2.7,cos(b)*6.8,14+sin(b)*6.8,1.35,1.35,(i+q)%2==0 and iron2 or rust) end end
    limb(s,13.6,0,14,17,0,14,1.4,1.4,iron2) limb(s,17,0,14,17,-6,21,1.4,1.2,iron2) limb(s,17,-6,21,22,-6,21,1.6,1.6,0x9a6a40) ball(s,0,-7.4,20.6,1.5,hot,true)
  end,{foot=16})
  -- The two ends of the last way: a broken wall with the light of the morning behind it, and a door of old stone in a green hill.
  fine('ff_dawn_in',64,80,function(s)
    for e=-1,1,2 do for i=0,8 do egg(s,e*(13+hash(i,e+2,64)*3),0,3+i*6,6.4-i*.2,6,4.4,i%2==0 and rock2 or rock) end end
    for i=0,8 do local a=i/8*pi egg(s,cos(a)*13,0,48+sin(a)*10,5.6,5.6,4.6,i%2==0 and rock2 or 0x6a5c66) end
    for i=0,6 do egg(s,0,3.4,8+i*7,11,1.6,5,i<2 and 0xffd890 or i<4 and 0xffe8b8 or 0xfff6dc,true) end
    for i=-2,2 do limb(s,i*4,0,2,i*5.4,-9,.6,1.8,1.2,0xffe0a0,true) end
  end,{foot=16})
  fine('ff_dawn',84,82,function(s)
    for i=0,30 do local a=i*2.4 local r=sqrt(i/30)*21 local z=26*(1-(r/24)^2) egg(s,cos(a)*r,4+sin(a)*r*.6,z*.7,8,7,7,i%4==0 and 0x6f9a44 or i%4==1 and 0x567f38 or 0x628c3e) end
    for e=-1,1,2 do for i=0,5 do box(s,e*10,-9,3+i*5.4,7,7,5.2,i%2==0 and 0xa89c8c or 0x8c8072,.3) end end
    for i=0,6 do local a=i/6*pi egg(s,cos(a)*10,-9.6,33+sin(a)*8,4.6,4.4,4,i==3 and 0xc8b8a0 or 0x9a8e7e) end
    egg(s,0,-8,18,8,2,18,0x2a1c1a) egg(s,0,-9.4,10,5,1.4,9,0xc86a2a,true) egg(s,0,-10,7,3,1,5,0xffc060,true)
    ball(s,0,-13.6,41,2.2,0xffc64e,true) for i=0,6 do local a=i*pi/6 limb(s,cos(a)*3.2,-13.6,41+sin(a)*3.2,cos(a)*6,-13.6,41+sin(a)*6,.8,.3,0xf0b040) end
    for i=0,4 do egg(s,-16+i*8,-13,1.4,3,2,2.4,i%2==0 and 0x7aa84a or 0x4f7434) end
  end,{foot=20})
  -- The fire that never goes out: a wide bowl on a foot with four small wings.
  fine('ff_eternal',56,60,function(s)
    box(s,0,0,1.6,22,22,3.2,0x8a8078,.4) box(s,0,0,4.6,17,17,3,0xa89c90,.4)
    for i=0,7 do egg(s,0,0,6+i*1.5,4.4-i*.22,4.4-i*.22,1.4,i%3==0 and 0xe0b050 or 0xb07a3a) end
    for i=0,3 do local a=i*pi/2+pi/4 bend(s,{{cos(a)*4,sin(a)*4,13,1.6},{cos(a)*10,sin(a)*10,17,1.4},{cos(a)*15,sin(a)*15,27,.4}},0xe0b050,5) end
    for i=0,6 do egg(s,0,0,18+i*.9,5+i*1.2,5+i*1.2,1,i==6 and 0xf0c868 or 0xa06c34) end egg(s,0,0,24.6,11,11,.8,0x4a1c10) coals(s,0,0,25,10.4,true)
  end,{foot=14})
  -- A long table for the feast.
  fine('ff_table',72,52,function(s)
    for e=-1,1,2 do for q=-1,1,2 do limb(s,e*13,q*5,0,e*12,q*4.4,12,1.5,1.4,0x5a3c28) end end
    box(s,0,0,13.6,33,15,2.4,0x9a6a40,.3) box(s,0,0,15,34,8,.7,0xd8cbb0,0)
    egg(s,-10,0,17,4.6,3.6,2.6,0xa85a2a) limb(s,-13,0,17.4,-15,0,18.6,.8,.5,bone) for i=0,4 do ball(s,8+cos(i*2.4)*2.4,1+sin(i*2.4)*2.2,17+i%2*1.4,1.8,i%2==0 and 0xc83a34 or 0xd8a838) end
    for i=0,3 do local x,y=-3+i*4.4,(i%2*2-1)*4.6 limb(s,x,y,15,x,y,18.6,1.4,1.5,0xb88a50) egg(s,x,y,18.8,1.3,1.3,.5,0xf4ecd8) end egg(s,0,1,16.6,2.8,2.4,1.6,0xe0b468)
    limb(s,3,0,15,3,0,21,.7,.7,0xf0e8d0) ball(s,3,0,22.4,1,hot,true)
  end,{foot=16})

  -- The ballista from 5 sides. The scene mirrors three of them. It shoots to the direction of its number: 0 is down on the screen.
  for v=0,4 do thing('ff_bow_'..v,60,52,function(s)
    S.face(s,math.rad(90)+v*pi/4)
    egg(s,0,0,.6,11,11,1.4,rock3) limb(s,0,0,0,0,0,12,3.4,2.6,iron) for i=0,2 do local a=i*2.094 limb(s,0,0,7,cos(a)*10,sin(a)*10,0,1.7,1.5,0x5a4030) end
    limb(s,-13,0,14,15,0,17,2.4,2,0x6a4a34) limb(s,-13,0,16,14,0,18.6,1.1,1,0x8a6444)
    for e=-1,1,2 do bend(s,{{10,0,17,2},{10,e*8,18,1.8},{5,e*15,18.6,1.1},{1,e*18,19,.5}},function(u,j) return j%3==0 and bone3 or bone2 end,5) limb(s,1,e*18,19,-9,0,17.4,.4,.4,0xd8d0c0) end
    limb(s,-9,0,18.6,19,0,20.6,1.1,1,iron2) limb(s,19,0,20.6,25,0,21,2.4,.2,0xd8d4e0) for e=-1,1,2 do limb(s,20,0,20.7,16,e*3,20.4,.9,.2,0xb8b4c0) end
    limb(s,-10,-4,14,-10,4,14,1.2,1.2,iron2) ball(s,-13,0,15,2.2,rust)
  end,{density=2,foot=12,grain=42}) end
  -- One ring of a thick chain, seen from its side.
  fine('ff_ring',14,20,function(s) link(s,0,0,5,4.4,1.5,math.rad(45),iron2,true) limb(s,-3,-1.4,3,-3,-1.4,7.4,.7,.7,0xa8a4b4) end,{foot=5})
  -- Two links of a chain that hangs from the roof. The picture repeats after 22 pixels.
  fine('ff_links',26,52,function(s)
    for k=0,1 do for i=0,9 do
      local a,b=i*pi/5,(i+1)*pi/5
      local function p(t) local c,z=cos(t)*3.7,7+k*11+sin(t)*7.4 if k==0 then return c,0,z end return 0,c,z end
      local x,y,z=p(a) local u,v,w=p(b)
      limb(s,x,y,z,u,v,w,1.5,1.5,i<3 and 0x6e6a78 or iron2)
    end end
  end,{foot=8})
  -- The bolt of a ballista in the air.
  fine('ff_shaft',44,20,function(s) S.face(s,math.rad(90)) limb(s,-14,0,0,10,0,0,1.2,1.1,iron2) limb(s,10,0,0,18,0,0,2.8,.2,0xe8e4f0) for e=-1,1,2 do limb(s,-13,0,0,-17,e*3.4,0,1.2,.3,0xb04030) end end)

  -- Icons -------------------------------------------------------------------------------------------------
  for i=1,3 do if not k.have('i_ember_'..i) then icon('ember_'..i,function(s) egg(s,0,0,-1,4.4,4.2,4.6,0xc8381a,true) egg(s,.6,-.6,.2,3.2,3,3.4,0xff8a2a,true) egg(s,1.2,-1.2,1.2,1.8,1.7,1.9,0xffe08a,true) end,{grain=142}) end end
  icon('surtar_ember',function(s)
    for i=0,8 do local a=i*2.4 local r=sqrt(i/8)*4.6 egg(s,cos(a)*r,sin(a)*r,sin(i*1.7)*3.4,3,2.8,3.2,i%3==0 and rock3 or i%3==1 and rock or rock2) end
    for i=0,6 do local a=i*2.4+.8 local r=4.2 ball(s,cos(a)*r,sin(a)*r-.6,cos(i*2.1)*4,1.9,i%2==0 and fire2 or hot,true) end
    ball(s,1.4,-3.4,1,2.6,white,true) for i=0,2 do limb(s,(i-1)*2.6,0,5.6,(i-1)*3.6,0,9.4+i%2*1.8,1.5,.1,i==1 and hot or fire2,true) end
  end,{grain=143})

  -- The stair: a mouth of black stone with teeth of iron ------------------------------------------------------
  big('ff_mouth',function(s)
    local c,d=1.5*U,-1.5*U
    for i=0,22 do local a=i*2.4 local r=26+hash(i,1,71)*12 egg(s,c+cos(a)*r,d+sin(a)*r*.9,0,8,7,4+hash(i,2,71)*4,i%3==0 and rock2 or rock) end
    -- The ring of the mouth, and the stair that goes down in it.
    for i=0,23 do local a=i*pi/12 local z=sin(a)>-.2 and 6 or 3 box(s,c+cos(a)*24,d+sin(a)*24,z,9,9,z*2+hash(i,3,71)*3,i%4==0 and iron or i%2==0 and rock2 or rock,a) end
    egg(s,c,d,1.6,20,20,1,0x120a0e) for i=0,4 do egg(s,c+3+i*2.2,d+3-i*.4,1.8+i*.12,16-i*3.2,14-i*2.8,.8,({0x3a1410,0x7a2414,0xc8481a,0xf08a2a,0xffd070})[i+1],i>1) end
    for i=0,3 do box(s,c-9+i*5,d-12+i*1.2,3.4-i*.4,5,16,2.4,i%2==0 and rock2 or 0x6a5c66,0) end
    -- Five horns of iron stand behind the mouth.
    for i=0,4 do local a=.35+i*.62 local L=34+(i%2==0 and 6 or 22)-(i==2 and 4 or 0) bend(s,{{c+cos(a)*25,d+sin(a)*25,8,5},{c+cos(a)*31,d+sin(a)*31,L*.6,4},{c+cos(a)*25,d+sin(a)*25,L+9,.6}},function(u,j) return u>.8 and fire2 or j%4==0 and rust or iron end,7) end
    for i=0,2 do local a=.65+i*.62 for q=0,3 do link(s,c+cos(a+q*.14-.2)*27,d+sin(a+q*.14-.2)*27,26-abs(q-1.5)*3,2.4,.9,a+pi/2+q%2*.5,iron2,q%2==0) end end
  end)

  -- The city gate: two towers of black glass and an arch over five tiles ----------------------------------------------
  big('ff_city',function(s)
    local d=-.5*U
    local function tower(x,h,seed)
      box(s,x,d,8,3.1*U,1.7*U,16,rock3,0)
      for i=0,13 do local u=i/13 box(s,x,d,12+u*(h-14),2.7*U-u*14,1.4*U-u*7,h/13+2,mul(i%4==0 and glass2 or glass,.84+hash(i,seed,72)*.34),0) end
      -- Blades of glass run up the front.
      for i=0,6 do local px=x-24+i*8 local L=h*(.5+hash(i,seed,73)*.42) limb(s,px,d-17,4,px+(x-px)*.35,d-10,L,3.4,.5,i%2==0 and glass2 or 0x5a5078) limb(s,px+1.4,d-19,6,px+1+(x-px)*.35,d-12,L*.94,.7,.2,shine) end
      for i=0,2 do local z=34+i*22 if z<h-12 then egg(s,x+(i%2*2-1)*5,d-17+i*2.4,z,2.4,1.6,5,0xff8a24,true) egg(s,x+(i%2*2-1)*5,d-18+i*2.4,z-1,1.2,1.2,3,white,true) end end
      for i=0,4 do local a=i*1.257+seed limb(s,x+cos(a)*13,d+sin(a)*8,h-2,x+cos(a)*17,d+sin(a)*11,h+18+hash(i,seed,74)*10,3.4,.3,i%2==0 and glass2 or iron) end
      egg(s,x,d,h+1,13,9,3,0x4a1c14) egg(s,x,d,h+2.4,9,6,2,fire2,true)
    end
    tower(1.5*U,104,3) tower(9.5*U,112,8)
    -- The arch, with a row of horns.
    for i=0,16 do local a=i/16*pi local x,z=5.5*U-cos(a)*2.9*U,40+sin(a)*25 box(s,x,d,z,11,24,12,i%3==0 and iron or i%3==1 and glass2 or glass,0) if i%2==0 and i>1 and i<15 then limb(s,x,d-6,z+5,x-cos(a)*9,d-8,z+17+sin(a)*7,2.6,.3,i%4==0 and bone3 or rust) end end
    for i=0,12 do local x=(2.7+i*.47)*U limb(s,x,d+3,56,x,d+3,76+2*sin(i*2),5,5,i%3==0 and glass2 or glass) limb(s,x,d-1,72,x+1,d-1,88+hash(i,5,75)*12,2.4,.3,i%2==0 and 0x5a5078 or glass2) end
    -- A great eye of fire over the way.
    egg(s,5.5*U,d-13,68,12,3,7.4,iron3) egg(s,5.5*U,d-14.4,68,9.4,2.4,5.4,fire,true) egg(s,5.5*U,d-15.8,68,5,2,4.4,hot,true) egg(s,5.5*U,d-17.2,68,1.3,1.4,4.2,0x2a0a08)
    for e=-1,1,2 do for i=0,4 do link(s,5.5*U+e*(17+i*7),d-13,66-i*i*.5-i*2,3,1.1,0,iron2,i%2==0) end end
  end)
  -- The port of iron in the gate.
  big('ff_port',function(s)
    local d=-.5*U
    for i=0,9 do local x=5+i*11.6 local top=30+24*sin(min(1,max(0,(x+3)/(5.2*U)))*pi) limb(s,x,d,0,x,d,top,2.1,2.1,i%2==0 and iron or iron2) limb(s,x,d,2,x,d,-2,2.2,.3,0xa8a4b0) limb(s,x-.8,d-2,3,x-.8,d-2,top-2,.5,.5,0x9a96a4) end
    for q=0,4 do local z=7+q*11 local a=q<3 and 2 or q==3 and 13 or 27 limb(s,a,d-1.6,z,5*U-a,d-1.6,z,1.8,1.8,q%2==0 and rust or iron) for i=0,9 do local x=5+i*11.6 if x>a and x<5*U-a then ball(s,x,d-3,z,1.6,0x8a8694) end end end
    egg(s,2.5*U,d-4,26,9,2.4,9,iron) egg(s,2.5*U,d-6,26,5.4,1.6,5.4,0x7a2414) egg(s,2.5*U,d-7,26,2.6,1.4,3.4,hot,true)
  end)

  -- The three doors of The Dark Gallery: silk, ice and scales ------------------------------------------------------------
  local function door(name,frame,fn) big(name,function(s)
    local c,d=.5*U,-.5*U
    egg(s,c,d,.6,22,14,1.6,rock3)
    for e=-1,1,2 do for i=0,8 do box(s,c+e*17,d,4+i*6.4,9,11,7,mul(frame,.8+hash(i,e+2,81)*.4),0) end end
    for i=0,10 do local a=i/10*pi box(s,c+cos(a)*17,d,58+sin(a)*13,9,11,8,mul(frame,.8+hash(i,7,81)*.4),0) end
    egg(s,c,d+3,34,14,3,34,0x0c0810)
    fn(s,c,d)
    -- The hollow for the ember.
    egg(s,c,d-8,30,4.6,2,4.6,iron3) egg(s,c,d-9.4,30,3,1.4,3,0x160c12) for i=0,7 do local a=i*pi/4 ball(s,c+cos(a)*4.8,d-9,30+sin(a)*4.8,.8,rust) end
  end) end
  door('ff_door_1',0x5e5568,function(s,c,d)
    for i=0,10 do local x=c-13+i*2.6 local h=62-abs(i-5)*2.4 limb(s,x,d-3,1,x+sin(i)*2,d-3,h,1.7,1.7,i%2==0 and 0xcfc8d4 or 0xaaa2b4) end
    for i=0,6 do local a=i*pi/6 limb(s,c,d-6,30,c-cos(a)*14,d-5,30+sin(a)*32-4,.6,.6,0xf4f0f8) end for q=1,4 do for i=0,5 do local a,b=i*pi/6,(i+1)*pi/6 local r=q*7 limb(s,c-cos(a)*r*.5,d-6.4,28+sin(a)*r,c-cos(b)*r*.5,d-6.4,28+sin(b)*r,.5,.5,0xf4f0f8) end end
    egg(s,c+7,d-7,48,2.6,2,3.2,0x4a2438) for i=0,3 do for e=-1,1,2 do limb(s,c+7,d-7,48,c+7+e*(5+i%2),d-7,51-i*2.4,.5,.3,0x4a2438) end end
  end)
  door('ff_door_2',0x5c6c84,function(s,c,d)
    for i=0,6 do local x=c-12+i*4 local h=62-abs(i-3)*3 limb(s,x,d-3,1,x,d-3,h,3.4,2.8,i%3==0 and 0x7cc4ec or i%3==1 and 0xa8dcf6 or 0x5aa4d4,i==2) end
    for i=0,5 do limb(s,c-11+i*4.6,d-6,4+hash(i,1,82)*14,c-9+i*4.2,d-6,30+hash(i,2,82)*22,.7,.2,0xf0fbff,true) end
    for i=0,4 do limb(s,c-12+i*6,d-6,64-abs(i-2)*3,c-12+i*6,d-6,52-hash(i,3,82)*9,1.6,.2,0xdff4ff,true) end for i=0,6 do egg(s,c-18+i*6,d-6,1,5,4,2.6,0xeef8ff) end
  end)
  door('ff_door_3',0x4e5a5e,function(s,c,d)
    for q=0,8 do for i=0,4 do local x=c-12+i*6+(q%2)*3-1.5 local z=5+q*6.6 if abs(x-c)<14 and z<62-abs(x-c) then egg(s,x,d-3.4-q*.1,z,3.9,1.8,4.6,(i+q)%3==0 and 0x3f6a6c or (i+q)%3==1 and 0x4f8480 or 0x35565e) end end end
    bend(s,{{c-12,d-6,8,2.4},{c+9,d-7,16,2.6},{c-9,d-7,42,2.4},{c+6,d-7,54,2},{c+1,d-8,60,1.6}},function(u,j) return j%4==0 and 0x9fe8dc or 0x24424e end,8) dot(s,c+2,d-10,60,0xffc24a,5,2,2)
  end)

  -- What floats ------------------------------------------------------------------------------------------------------------
  -- A platform of iron on four chains. The chains go up into the dark.
  big('ff_platform',function(s)
    local a,b=3*U,-3*U
    local c,d=a/2,b/2
    box(s,c,d,-6,a-2,a-2,9,iron3,0) box(s,c,d,-2,a,a,4,iron,0)
    for j=0,2 do for i=0,2 do box(s,(i+.5)*U,-(j+.5)*U,.4,U-1.6,U-1.6,1.4,(i+j)%2==0 and iron2 or 0x5e5b68,0) for q=0,3 do ball(s,(i+.5)*U+(q%2*2-1)*8,-(j+.5)*U+(q<2 and -1 or 1)*8,1.4,1,0xa09ca8) end end end
    for q=0,3 do local x,y=q%2==0 and 4 or a-4,q<2 and -4 or b+4 limb(s,x,y,0,x,y,6,3,2.6,rust) link(s,x,y,8,2.8,1.1,q%2*1.5,iron2,true) end
    for i=0,5 do limb(s,6+i*11,b+1.5,-3,6+i*11,b+1.5,-11-i%2*3,1.4,.4,rust) end
  end)
  -- A stone that swims on the lava. It is dark on top, and it glows below.
  big('ff_slab',function(s)
    local c=1.5*U
    for i=0,40 do local a=i*2.4 local r=sqrt(i/40)*1.34*U egg(s,c+cos(a)*r,-c+sin(a)*r,-6,12,12,5,i%2==0 and 0xa83418 or 0xe0601c,i%2==1) end
    for y=0,5 do for x=0,5 do local px,py=(x+.5)*U/2,-(y+.5)*U/2 if not ((x==0 or x==5) and (y==0 or y==5)) then box(s,px+hash(x,y,91)*2-1,py+hash(x,y,92)*2-1,-2.6+hash(x,y,93)*1.2,U/2+1.5,U/2+1.5,6.6,hash(x,y,94)>.6 and rock2 or hash(x,y,94)>.3 and 0x4a404c or rock,hash(x,y,95)*.3-.15) end end end
    for i=0,5 do local x=8+hash(i,1,96)*50 local y=-8-hash(i,2,96)*50 limb(s,x,y,1.2,x+hash(i,3,96)*14-7,y+hash(i,4,96)*14-7,1.2,.7,.4,fire2,true) end
  end)
  -- The ferry: the ribs and the skull of a beast that nobody remembers.
  big('ff_ferry',function(s)
    local a=3*U
    for i=0,8 do local y=-(i+.5)*a/9 limb(s,3,y,-.6,a-3,y,-.6,3.7,3.7,i%3==0 and bone3 or i%2==0 and bone2 or 0xb8a684) end
    for e=0,1 do local x=e*a limb(s,x+(e==0 and 2 or -2),-1,1,x+(e==0 and 2 or -2),-a+1,1,3.2,3.2,bone) for i=0,4 do local y=-8-i*13 bend(s,{{x,y,0,2.6},{x+(e==0 and -7 or 7),y,7,2.2},{x+(e==0 and -4 or 4),y,17+i%2*4,.5}},i%2==0 and bone or bone2,5) end end
    -- The skull looks ahead, to the lower left.
    egg(s,a/2,-a-4,9,13,12,9,bone) egg(s,a/2,-a-16,6,8.4,11,6,bone2) for e=-1,1,2 do egg(s,a/2+e*6.4,-a-11,11,3,3.4,3,0x1c1418) dot(s,a/2+e*6.6,-a-14,11,fire2,3,3,3) bend(s,{{a/2+e*9,-a,14,3},{a/2+e*18,-a+4,20,2.2},{a/2+e*22,-a-3,31,.4}},bone3,5) end
    for i=0,5 do limb(s,a/2-6+i*2.4,-a-23+abs(i-2.5),3,a/2-6+i*2.4,-a-24+abs(i-2.5),-2,1,.3,0xf6eeda) end
    limb(s,a-7,-7,0,a-7,-7,32,1.5,1.2,bone3) egg(s,a-7,-7,35,3.6,3.6,4,iron3) ball(s,a-7,-7,35,2.7,hot,true)
  end)
  -- A pillar that comes out of the deep of The Hall of Wings.
  big('ff_pillar',function(s)
    local c,d=.5*U,-.5*U
    for i=0,40 do local z=-46+i*4.2 local r=11.5+2*sin(i*.33)-z*.012 egg(s,c,d,z,r,r,3.4,i%8==0 and iron2 or z<-10 and rock3 or mul(i%2==0 and rock or rock2,.86+hash(i,1,97)*.3)) end
    for q=0,5 do local a=q*pi/3+.3 for i=0,8 do local z=-30+i*15 limb(s,c+cos(a)*12,d+sin(a)*12,z,c+cos(a+.2)*12,d+sin(a+.2)*12,z+11,1.8,.5,i%2==0 and 0x6e6478 or shine) end end
    for i=0,7 do local a=i*pi/4 limb(s,c+cos(a)*12,d+sin(a)*12,118,c+cos(a)*19,d+sin(a)*19,128,4,1.2,i%2==0 and bone3 or iron) end
  end)
  -- The mouth of the great fire at the end of the hall.
  big('ff_hearthfire',function(s)
    local c,d=1.5*U,-1.5*U
    for e=-1,1,2 do for i=0,10 do egg(s,c+e*(36+3*sin(i)),d+4,i*8,12-i*.4,11,6,i%3==0 and iron or i%2==0 and rock2 or rock) end bend(s,{{c+e*36,d,80,7},{c+e*46,d-4,100,5},{c+e*38,d-8,122,.8}},function(u,j) return u>.8 and fire2 or j%4==0 and rust or bone3 end,7) end
    for i=0,14 do local a=i/14*pi egg(s,c+cos(a)*36,d+4,80+sin(a)*22,11,11,8,i%3==0 and iron or i%2==0 and rock2 or rock) end
    egg(s,c,d+12,44,30,4,48,0x2a0c0a) for i=0,24 do local a=i*2.4 local r=sqrt(i/24) local x=c+cos(a)*r*24 local L=30+hash(i,1,98)*46*(1-r*.6) limb(s,x,d+4-i*.2,2,x+hash(i,2,98)*8-4,d+4,L,7-r*3,.4,i%4==0 and hot or i%2==0 and fire2 or fire,true) end
    for i=0,9 do local a=i*2.4 local r=sqrt(i/9)*13 limb(s,c+cos(a)*r,d-3,2,c+cos(a)*r*.7,d-3,24+hash(i,3,98)*18,3.4,.3,i%2==0 and white or hot,true) end
    for i=0,13 do local a=i*2.4 local r=sqrt(i/13)*34 egg(s,c+cos(a)*r,d-9+sin(a)*r*.2,1,7,6,4,i%3==0 and 0xd8481a or rock3,i%3==0) end
  end)
end
