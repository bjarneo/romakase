-- The pictures of the flight: the tower and the perches of the roost, the nests, the eggs, the dead tree with copper wire and the icons.
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
return function(k)
  local S,hash,mul,mix,keep,icon,ink=k.S,k.hash,k.mul,k.mix,k.keep,k.icon,k.ink
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local wood,wood2,dark,rope,iron,gold,straw=0x7a5236,0xa07448,0x4a3024,0xcaa468,0x5a5a6a,0xf0b93a,0xd8b25a
  local function canvas(w,h,foot,fn,o)
    o=o or {}
    local s=S.new(w*2,h*2,w,(h-foot)*2) S.clear(s) S.face(s,o.face or k.ISO)
    s.k,s.density=2,2
    fn(s)
    for y=0,s.h-1 do for x=0,s.w-1 do local i=(y*s.w+x)*4 if s.px[i+3]>0 then
      local f=.82+hash(x,y,o.grain or 61)*.3
      for b=0,2 do s.px[i+b]=min(255,floor(s.px[i+b]*f)) end
    end end end
    if o.outline~=false then S.outline(s,ink) end
    return s
  end
  local function small(name,w,h,foot,fn,o) keep(name,canvas(w,h,foot,fn,o)) end
  -- A large picture on fx by fy tiles, cut into upright strips, one for each tile at the front of its foot.
  local function prop(name,fx,fy,w,h,foot,fn)
    local s=canvas(w,h,foot,fn)
    for n=1,fx+fy-1 do
      local a=n<=fx and (-fx/2+n-1-fy/2)*16 or (-fx/2+n-fy/2)*16
      local b=n<fx and (-fx/2+n-fy/2)*16 or (-fx/2+n+1-fy/2)*16
      local x0,x1=n==1 and 0 or s.ox+floor(a*2),n==fx+fy-1 and s.w or s.ox+floor(b*2)
      local q=S.new(x1-x0,s.h,s.ox-x0,s.oy) q.density=2
      for y=0,s.h-1 do for x=x0,x1-1 do for c=0,3 do q.px[(y*q.w+x-x0)*4+c]=s.px[(y*s.w+x)*4+c] end end end
      keep(name..'_'..n,q)
    end
  end

  -- The tower of the roost: four masts, a wide round floor of planks with straw, and a roof of thatch with a golden vane.
  prop('wings_tower',2,2,112,150,30,function(s)
    local F=50
    for d=-1,1,2 do for e=-1,1,2 do
      limb(s,d*15,e*15,0,d*11,e*11,F,2.4,2,wood) limb(s,d*11,e*11,F,d*10,e*10,F+34,1.5,1.3,wood2)
      ball(s,d*15,e*15,1,3.4,0x86808c) ball(s,d*17.4,e*13.6,.6,2.2,0x716c78)
    end end
    for i=0,1 do local z=7+i*20 local r=14.4-i*1.6 for d=-1,1,2 do
      limb(s,r,d*r,z,-r+1.6,d*(r-1.4),z+18,1.1,1.1,wood2) limb(s,d*r,r,z,d*(r-1.4),-r+1.6,z+18,1.1,1.1,wood2)
    end limb(s,r,-r,z+18,r,r,z+18,1.2,1.2,dark) limb(s,-r,-r,z+18,r,-r,z+18,1.2,1.2,dark) end
    -- The ladder leans on the side of the viewer.
    limb(s,18.5,-3.4,0,13.4,-3.4,F+1,1,1,wood) limb(s,18.5,3.4,0,13.4,3.4,F+1,1,1,wood)
    for i=1,10 do local u=i/11 limb(s,18.5-5.1*u,-3.4,u*F,18.5-5.1*u,3.4,u*F,.75,.75,rope) end
    -- The floor. Its planks run around, and beams carry them.
    for i=0,11 do local a=i*pi/6 limb(s,0,0,F-1.6,cos(a)*21,sin(a)*21,F-1.6,1.3,1.1,dark) end
    egg(s,0,0,F,22.5,22.5,1.7,wood2)
    for i=0,23 do local a=i*pi/12 limb(s,cos(a)*8,sin(a)*8,F+1.1,cos(a)*22,sin(a)*22,F+1.1,.55,1.3,i%2==0 and wood or 0x8a6040) end
    for i=0,23 do local a,b=i*pi/12,(i+1)*pi/12 limb(s,cos(a)*22.4,sin(a)*22.4,F-.6,cos(b)*22.4,sin(b)*22.4,F-.6,1.2,1.2,dark) end
    for i=0,40 do local a,r=i*2.4,3+hash(i,1,71)*14 limb(s,cos(a)*r,sin(a)*r,F+2,cos(a+.5)*(r+3.6),sin(a+.5)*(r+3.6),F+2.4+hash(i,2,71)*1.6,.55,.35,i%3==0 and 0xf0d488 or i%3==1 and straw or 0xb88c3c) end
    -- A thick perch looks out to both sides. Old rope saves the wood from the claws.
    limb(s,16,-30,F+5,16,30,F+5,2.5,2.5,wood) for i=-6,6 do if abs(i)>2 then limb(s,16,i*4.2,F+5,16,i*4.2+2.4,F+5,3,3,i%2==0 and rope or 0xb08a50) end end
    for d=-1,1,2 do limb(s,14,d*14,F,16,d*14,F+5,1.5,1.5,dark) ball(s,16,d*30.6,F+5,2.6,gold) end
    -- The roof.
    for ring=0,5 do
      local r,z=20-ring*3.4,F+33+ring*4.4
      for i=0,19 do local a=(i+ring%2*.5)*pi/10 limb(s,cos(a)*(r-3),sin(a)*(r-3),z+4.8,cos(a)*(r+1.6),sin(a)*(r+1.6),z-1.2-hash(i,ring,72)*1.4,2.4,1.3,mul((i+ring)%3==0 and 0xe0be6c or straw,.8+hash(i,ring,73)*.3)) end
    end
    ball(s,0,0,F+60,2.6,0xb88c3c) limb(s,0,0,F+58,0,0,F+72,.8,.6,iron)
    -- The vane is a gryphon with open wings.
    do local z=F+76
      -- On the picture, the line from -x,-y to x,y runs from the left to the right.
      local function v(x,z0,u,z1,r,q,c) limb(s,x*.7,x*.7,z+z0,u*.7,u*.7,z+z1,r,q,c) end
      v(-8,0,7,1,2.1,1.9,gold) v(7,1,10,5,1.5,1.6,gold) v(10,5,13.6,4,1.1,.3,0xffe08a)
      for i=0,3 do v(1-i*.6,1,-4-i*3,14-i*3.2,1.1,.4,i%2==0 and gold or 0xffd97a) end
      v(-8,0,-14,4,.8,1.2,gold) v(-5,0,-6,-4.4,.9,.6,gold) v(5,0,6.4,-4.4,.9,.6,gold)
    end
    -- The banner of the roost: a golden wing on blue cloth.
    local bx,by=-1,-23.6
    limb(s,-9,by,F-1.5,8,by,F-1.5,.9,.9,gold)
    for i=0,3 do quad(s,{bx-7+i*3.6,by-.4-sin(i*1.4)*.8,F-2},{bx-3.4+i*3.6,by-.4-sin((i+1)*1.4)*.8,F-2},{bx-3.4+i*3.6,by-1.2-sin((i+1)*1.4),F-27+abs(i-1)*2.4},{bx-7+i*3.6,by-1.2-sin(i*1.4),F-27+abs(i-2)*2.4},i%2==0 and 0x2f5f94 or 0x29527f) end
    for i=0,3 do limb(s,bx+3.6-i*.6,by-2.6,F-8-i*3,bx-4.6+i*1.4,by-2.6,F-7-i*4,1.05,.4,gold) end
  end)
  -- A perch on the ground, with feathers below it.
  small('wings_perch',64,52,16,function(s)
    for d=-1,1,2 do limb(s,0,d*13,0,0,d*12,18,2,1.7,wood) limb(s,-5,d*13,0,0,d*12.4,11,1.2,1.1,dark) limb(s,5,d*13,0,0,d*12.4,11,1.2,1.1,dark) end
    limb(s,0,-17,19,0,17,19,2.4,2.4,wood2) for i=-3,3 do limb(s,0,i*4,19,0,i*4+2.3,19,2.9,2.9,i%2==0 and rope or 0xb08a50) end
    for i=0,2 do limb(s,2.6,-6+i*5,17.6,2.9,-5+i*5,20.6,.5,.4,dark) end
    for i=0,4 do local a=i*2.4 limb(s,cos(a)*(6+i),sin(a)*(6+i),.8,cos(a)*(6+i)+3,sin(a)*(6+i)+1.6,1,.9,.3,i%2==0 and 0xd8a860 or 0xf0e4cc) end
  end)

  -- A nest: a wide ring of branches, thinner twigs inside and a soft middle. r is its radius and z its height.
  local function nest(s,r,z,c1,c2,c3,down,seed)
    local n=floor(r*4.4)
    egg(s,0,0,.8,r*.94,r*.94,1.6,mul(c3,.7))
    for i=0,n-1 do
      local a=i*2.4
      local u=hash(i,1,seed)
      local h=(i/n)*z
      local w=r*(1.02-.1*h/z)-u*2
      local l=.22+hash(i,2,seed)*.2+4/r
      local x0,y0,x1,y1=cos(a-l)*w,sin(a-l)*w,cos(a+l)*(w+hash(i,3,seed)*2.4),sin(a+l)*(w+hash(i,3,seed)*2.4)
      limb(s,x0,y0,h+.8,x1,y1,h+1.4+hash(i,4,seed)*2.4,1.15+u*.5,.6,i%3==0 and c1 or i%3==1 and c2 or c3)
    end
    -- Loose ends stand out of the ring.
    for i=0,floor(r*.9) do local a=i*2.7+1 local w=r*.98 limb(s,cos(a)*w,sin(a)*w,z*.6,cos(a+.25)*(w+4+hash(i,5,seed)*3.4),sin(a+.25)*(w+4+hash(i,5,seed)*3.4),z*.6+hash(i,6,seed)*5,.8,.3,i%2==0 and c1 or c2) end
    egg(s,0,0,z*.36,r*.74,r*.74,1.6,mix(c3,down,.55))
    for i=0,floor(r*2.6) do local a,q=i*2.4,sqrt((i+.5)/(r*2.6))*r*.7 limb(s,cos(a)*q,sin(a)*q,z*.36+1.4,cos(a+.6)*(q+3),sin(a+.6)*(q+3),z*.36+1.6+hash(i,7,seed)*1.4,.65,.3,i%3==0 and down or mix(c2,down,.4)) end
  end
  -- 1 is the nest of the brown gryphons, 2 the one of the white gryphons, and 3 a smaller nest on a high rock.
  small('wings_nest_1',100,64,28,function(s) nest(s,25,7,0x8a6440,0x6e4c30,0x553824,0xe4c892,81) for i=0,5 do local a=i*1.9 limb(s,cos(a)*20,sin(a)*20,7,cos(a)*24,sin(a)*24+2,10,.9,.3,i%2==0 and 0xd8a860 or 0x8e5a2c) end end,{grain=62})
  small('wings_nest_2',100,64,28,function(s) nest(s,25,7,0x9a94a0,0x7a7282,0x5e5668,0xf4f2f6,82) for i=0,6 do local a=i*1.7 limb(s,cos(a)*19,sin(a)*19,7,cos(a)*24,sin(a)*24+2,10,1,.3,i%2==0 and 0xffffff or 0xcdd6e2) end end,{grain=63})
  small('wings_nest_3',68,46,20,function(s) nest(s,15.5,5.4,0x9a7650,0x775336,0x5a3c28,0xe8d8b4,83) end,{grain=64})
  -- The eggs. 1 is brown, 2 is white, and 3 is the small one of a hawk.
  for i,q in ipairs{{0xd8a868,0x8a5a34,1},{0xeef0f6,0x9aa8c4,1},{0xd4ccb4,0x6a5038,.62}} do small('wings_egg_'..i,22,24,8,function(s)
    local r=q[3]
    egg(s,0,0,5.4*r,4.4*r,4.4*r,5.8*r,q[1]) egg(s,.3,-.3,3.6*r,4.3*r,4.3*r,3.8*r,q[1])
    for j=0,9 do local a,z=j*2.4,(2+hash(j,1,i)*8)*r local w=4.4*r*sqrt(max(.1,1-((z-5.2*r)/(5.8*r))^2)) dot(s,cos(a)*w,sin(a)*w,z,q[2],1,1+j%2,1+j%2) end
  end,{grain=65}) end

  -- The dead tree of the storm. Copper wire runs around it and ends in glass that the lightning made.
  small('wings_tree',120,140,24,function(s)
    local bark,bark2,burnt,cop,cop2=0x6a5e62,0x857a7c,0x2a2228,0xd8743a,0xf2a05c
    local function branch(x,y,z,a,l,up,r,depth,seed)
      local px,py,pz=x,y,z
      for i=1,5 do
        local u=i/5
        local b=a+sin(i*1.7+seed)*.34
        local nx,ny,nz=px+cos(b)*l/5,py+sin(b)*l/5,pz+up/5*(1.25-.4*u)
        limb(s,px,py,pz,nx,ny,nz,r*(1.05-(i-1)*.17),r*(1.05-i*.17),(i+seed)%3==0 and burnt or i%2==0 and bark or bark2)
        px,py,pz=nx,ny,nz
        if depth>0 and i>1 and i<5 then branch(px,py,pz,b+(i%2==0 and 1 or -1)*(.7+hash(i,seed,1)*.5),l*.46,up*.42,r*.46,depth-1,seed+i*3) end
      end
      return px,py,pz
    end
    for i=0,5 do local a=i*1.05+.3 limb(s,cos(a)*3,sin(a)*3,7,cos(a+.2)*(11+i%2*3),sin(a+.2)*(11+i%2*3),0,2.6,.9,i%2==0 and bark or bark2) end
    local tips={}
    local px,py,pz=0,0,0
    for i=1,9 do local nx,ny,nz=sin(i*.9)*2.2,cos(i*.7)*2-2,i*8.4 limb(s,px,py,pz,nx,ny,nz,5.2-i*.36,4.84-i*.36,i%4==0 and burnt or i%2==0 and bark or bark2) px,py,pz=nx,ny,nz end
    -- The split of the last lightning.
    for i=0,7 do dot(s,5,-1.6+sin(i)*.7,16+i*6,0x18121a,3,2,7) end
    for i,q in ipairs{{-.8,26,26,2.7,38},{2.3,24,30,2.6,46},{.9,22,20,2.3,54},{-2.2,20,24,2.2,60},{-.1,14,24,2,70},{2.9,12,20,1.8,74}} do
      local x,y,z=branch(sin(q[5]/8.4*.9)*2.2,cos(q[5]/8.4*.7)*2-2,q[5],q[1],q[2],q[3],q[4],1,i)
      tips[#tips+1]={x,y,z}
    end
    -- The wire: a coil around the trunk, and lines from tip to tip.
    local ax,ay,az
    for i=0,62 do local a=i*.62 local z=8+i*.98 local r=5.6-i*.043 local x,y=cos(a)*r+sin(z/8.4*.9)*2.2,sin(a)*r+cos(z/8.4*.7)*2-2 if ax then limb(s,ax,ay,az,x,y,z,.72,.72,i%5==0 and cop2 or cop) end ax,ay,az=x,y,z end
    for i,t in ipairs(tips) do
      local q=tips[i%#tips+1]
      local lx,ly,lz=t[1],t[2],t[3]
      for j=1,6 do local u=j/6 local x,y,z=t[1]+(q[1]-t[1])*u,t[2]+(q[2]-t[2])*u,t[3]+(q[3]-t[3])*u-sin(u*pi)*6 limb(s,lx,ly,lz,x,y,z,.45,.45,cop) lx,ly,lz=x,y,z end
      limb(s,t[1],t[2],t[3],t[1],t[2],t[3]+6,.6,.4,cop2) ball(s,t[1],t[2],t[3]+7.4,2.1,i%2==0 and 0x9adcf4 or 0xc4f0ff,true)
    end
    for i=0,4 do local a=i*2.2 limb(s,cos(a)*12,sin(a)*12,.6,cos(a+.4)*17,sin(a+.4)*17,1,.8,.3,cop) end
  end,{grain=66})

  -- Icons --------------------------------------------------------------------------------------------
  local function shell(s,c,c2,k2) egg(s,0,0,-1,5.4*k2,5.4*k2,7*k2,c) egg(s,.2,-.2,-3*k2,5.3*k2,5.3*k2,4.8*k2,c) for j=0,11 do local a,z=j*2.4,-6*k2+hash(j,1,4)*11*k2 local w=5.4*k2*sqrt(max(.1,1-((z+1)/(7*k2))^2)) dot(s,cos(a)*w,sin(a)*w,z,c2,1,2,2) end end
  icon('gryphon_egg',function(s) shell(s,0xeef0f6,0x9aa8c4,1.06) limb(s,-3,-5,-8,4,-5,-8,1.2,.7,0xd8b25a) limb(s,5,-4,-8,-1,-6,-7.4,1,.6,0xf0d488) end)
  icon('hawk_egg',function(s) shell(s,0xd4ccb4,0x6a5038,.8) for i=0,6 do local a=i*.9 limb(s,cos(a)*6,sin(a)*6,-7,cos(a+.8)*6.6,sin(a+.8)*6.6,-6,1.1,.7,i%2==0 and 0x9a7650 or 0x775336) end end)
  icon('golden_acorn',function(s) egg(s,0,0,-1.6,4.8,4.8,6,0xf4bc34) ball(s,1.6,-3.2,.4,1.6,0xffe9a0) limb(s,0,0,-7,0,0,-8.6,1,.4,0xb8801e) egg(s,0,0,3.6,5.7,5.7,2.9,0x8a5a2c) for i=0,13 do local a=i*2.4 dot(s,cos(a)*5,sin(a)*5,3+hash(i,1,5)*2.4,i%2==0 and 0xb07c42 or 0x5a381c,1,2,2) end limb(s,0,0,6,1,0,9,1,.8,0x6a4420) end)
  icon('long_quill',function(s) S.face(s,math.rad(270)) limb(s,-6,0,-8,5,0,6,.7,.5,0xf4ead0) for i=0,9 do local u=i/9 local x,z=-3.6+u*8.4,-5+u*10.8 limb(s,x,0,z,x-3.6-sin(u*3)*1.4,0,z+2.4,1.1,.4,i%3==0 and 0x8e5a2c or 0xd8a860) limb(s,x,0,z,x+3.2+sin(u*3)*1.2,0,z-.8,1.1,.4,i%3==0 and 0x743f1e or 0xc08a48) end limb(s,-6,0,-8,-7,0,-9.6,.7,.2,0x3a2a2a) end)
  icon('squall_scale',function(s) S.face(s,math.rad(270)) for i=0,5 do local w=6.4*sin((i+1.2)/7*pi) limb(s,-w,0,5-i*2.4,w,0,5-i*2.4,1.7,1.7,mix(0x2f6a8c,0x9ae0f4,i/5)) end tri(s,{-4,-1,-6},{4,-1,-6},{0,-1,-9.6},0x9ae0f4,1) for _,q in ipairs{{-1,6,1.4,2},{1.4,2,-1.4,-1},{-1.4,-1,1,-6}} do limb(s,q[1],-2.4,q[2],q[3],-2.4,q[4],.8,.7,0xffffff,true) end end)
  icon('north_eye',function(s) S.face(s,math.rad(270)) for i=0,15 do local a,b=i*pi/8,(i+1)*pi/8 limb(s,cos(a)*5.4,0,-1+sin(a)*5.4,cos(b)*5.4,0,-1+sin(b)*5.4,1.1,1.1,0xc4ccda) end ball(s,0,0,-1,4.2,0x7ad0f0,true) limb(s,0,-3.6,2,0,-3.6,-4,1.1,1.1,0x10243a) ball(s,-1.4,-4,.8,1,0xffffff,true) limb(s,0,0,4.6,0,0,8,1.2,1.2,0xc4ccda) for i=0,5 do local a=i*pi/3 limb(s,cos(a)*6,0,-1+sin(a)*6,cos(a)*8,0,-1+sin(a)*8,1,.3,0xe8f4ff) end end)
  icon('ring_wind',function(s) S.face(s,math.rad(270)) for i=0,15 do local a,b=i*pi/8,(i+1)*pi/8 limb(s,cos(a)*5,0,-2+sin(a)*4.6,cos(b)*5,0,-2+sin(b)*4.6,1.4,1.4,i%4<2 and 0xf0c860 or 0xd8a040) end for i=0,3 do limb(s,.4,-1,3.4,-5.4+i*1.5,-1,7.6-i*1.7,1.1,.4,i%2==0 and 0xffffff or 0xcfe4f4) limb(s,-.4,-1,3.4,5.4-i*1.5,-1,7.6-i*1.7,1.1,.4,i%2==0 and 0xffffff or 0xcfe4f4) end ball(s,0,-1.4,3.2,1.9,0x5ac8f0,true) end)
  if not k.have('i_dye_moon_silver') then icon('dye_moon_silver',function(s) egg(s,0,0,-4,5.4,5.4,4.6,0x8a5a44) limb(s,0,0,-1,0,0,1.6,4.6,4.2,0x9a6a50) egg(s,0,0,2.6,5,5,1.2,0x7a4c38) egg(s,0,0,3,4.1,4.1,1,0xe4ecf8,true) ball(s,-1.2,-1,3.6,1,0xffffff,true) limb(s,3.4,-3.4,2.4,4,-4,-3,1.1,.8,0xd4deee,true) for i=0,7 do local a=i*pi/4 limb(s,cos(a)*4.9,sin(a)*4.9,.6,cos(a+pi/4)*4.9,sin(a+pi/4)*4.9,.6,.6,.6,rope) end end) end
end
