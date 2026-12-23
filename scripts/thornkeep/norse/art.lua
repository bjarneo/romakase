-- The pictures of the pack norse: the rune stone, the bell of the passes, the pillar of ice and the icon of the troll bell.
local sin,cos,pi,abs=math.sin,math.cos,math.pi,math.abs
return function(k)
  local S,thing,keep,hash,mix,icon=k.S,k.thing,k.keep,k.hash,k.mix,k.icon
  local limb,ball,egg,box=S.limb,S.ball,S.egg,S.box
  local function fine(name,w,h,fn,o) o=o or {} o.density=2 return thing(name,w,h,fn,o) end
  local wood,wood2,dark,rope=0x7d5735,0xa07548,0x4c3524,0xcdb078
  local BRONZE,SHINE,DEEP=0xc08a3c,0xf0c878,0x7a5424

  -- A tall flat stone with a snake of runes. The band faces the player on both sides that he sees.
  fine('runestone',40,58,function(s)
    for i=0,9 do local u=i/9 local w=9-u*u*3.4 box(s,sin(i*1.7)*.35,-sin(i*1.7)*.35,2.2+i*3.9,w*.62,w*2,4.5,mix(0x67707a,0x9aa2a6,hash(i,3,2101))) end
    egg(s,0,0,40,2.6,5.6,3,0x8d969c)
    -- The band runs up on the left, over the top and down on the right. Red paint lies in the runes.
    local n=40
    for i=0,n do
      local a=pi*i/n
      local y,z=-cos(a)*6.1,8+sin(a)*26
      egg(s,3.5,y,z,.8,1.35,1.35,0xa83a2a)
      if i%4==2 then egg(s,4.3,y,z,.5,.5,1,0xf0b08a) end
    end
    limb(s,4.2,0,10,4.2,0,25,.62,.62,0xe07a50) limb(s,4.2,0,20,4.2,2.6,25,.62,.62,0xe07a50) limb(s,4.2,0,20,4.2,-2.6,25,.62,.62,0xe07a50) limb(s,4.2,-2.4,12,4.2,2.4,16,.55,.55,0xe07a50)
    for i=1,16 do local a=i*2.4 ball(s,cos(a)*(5+hash(i,1,2102)*3),sin(a)*(8+hash(i,2,2102)*4),1.2+hash(i,3,2102)*2,1.9,i%3==0 and 0x7a9a50 or 0x587838) end
    for i=1,5 do ball(s,2.6,-6+i*2.5,37+sin(i)*3,1.5,0x6d8c48) end
  end)
  -- A small bell below a roof of one plank. The rope hangs low, so a short person can ring it too.
  fine('trollbell',44,72,function(s)
    for i=0,6 do local a=i*.9 ball(s,cos(a)*5,sin(a)*5,1.5,2.6,i%2==0 and 0x86888e or 0x6c6e76) end
    limb(s,0,0,0,0,0,50,2.2,1.8,wood) limb(s,0,0,50,0,0,53,1.9,1.2,wood2)
    limb(s,0,-1,45,0,-13,47,1.6,1.4,wood2) limb(s,0,-1,35,0,-8,44.5,1.1,1,dark)
    limb(s,-4,2,49.6,-4,-16,52.4,1.7,1.7,0x5a4632) limb(s,3,2,49.6,3,-16,52.4,1.7,1.7,0x6e5640) limb(s,-.6,2,51.6,-.6,-16,54.4,2,1.8,0x7d6448)
    limb(s,0,-11,46,0,-11,43,.6,.6,0x3a3440)
    for i=0,8 do local u=i/8 local r=2+u*u*3+u*1.2 egg(s,0,-11,42.4-u*9.6,r,r,1.2,i==7 and DEEP or i==1 and SHINE or BRONZE) end
    egg(s,2.6,-12.6,38.4,.7,1,2.4,SHINE)
    limb(s,0,-11,33,0,-11,29.8,.6,1.3,DEEP)
    limb(s,0,-11,29.6,.8,-10.4,15,.5,.5,rope) egg(s,.8,-10.4,14,1.1,1.1,1.9,0xe0c890)
  end)
  -- Old stone with ice around it. The ice hangs down on one side, and snow lies on its top.
  fine('icepillar',44,72,function(s)
    box(s,0,0,2,15,15,4,0x7d8794)
    for i=0,11 do local w=5.2+(i%4==0 and .7 or 0) egg(s,0,0,5+i*3.9,w,w,2.6,i%4==0 and 0xa9b6c4 or mix(0x8492a4,0x9aa8b8,hash(i,1,2111))) end
    box(s,0,0,51,13.4,13.4,3.6,0xa9b6c4)
    for i=0,9 do local a=i*2.4 local z=8+hash(i,2,2112)*34 limb(s,cos(a)*4.6,sin(a)*4.6,z+7,cos(a)*5,sin(a)*5,z-4,2,.5,i%3==0 and 0xe8f6ff or 0xaedcf4) end
    for i=0,8 do local a=i*.7 local l=5+hash(i,4,2113)*8 limb(s,cos(a)*6.6,sin(a)*6.6,49.4,cos(a)*6.7,sin(a)*6.7,49.4-l,1.3,.2,i%2==0 and 0xd4f0ff or 0x96cdea) end
    for i=0,7 do local a=i*.8 ball(s,cos(a)*4.4,sin(a)*4.4,53.4,2.5,0xf2f8ff) end egg(s,0,0,54.4,5,5,2.2,0xffffff)
    for i=0,9 do local a=i*.63 ball(s,cos(a)*8,sin(a)*8,1,2.2,i%2==0 and 0xf2f8ff or 0xd6e6f4) end
  end)
  -- The same pillar while it falls: 5 directions from the lower side of the screen to its upper side, and 3 pictures for each one.
  -- The scene mirrors them for the left side. The last picture lies, and it stays on the back of the giant.
  for d=0,4 do
    local a=d*pi/4
    local ux,uy=.70711*(cos(a)+sin(a)),.70711*(sin(a)-cos(a))
    for f=1,3 do
      local tilt=({.42,1,1.5})[f]
      local c,e=sin(tilt),cos(tilt)
      local function at(l) return ux*c*l,uy*c*l,(f==3 and 5 or 3)+e*l end
      local s=S.new(156,196,30,132) S.clear(s) S.face(s,math.rad(315)) s.k,s.density=2,2
      local function part(l0,l1,r0,r1,q) local x,y,z=at(l0) local u,v,w=at(l1) limb(s,x,y,z,u,v,w,r0,r1,q) end
      -- The foot breaks into a rough end, and a crack goes around the middle.
      part(5,44,5.4,5,0x8d9bab) part(3,6,4.8,5.9,0xa9b6c4) part(41,46,5.4,6.2,0xa9b6c4)
      -- Dark lines along the shaft show that it is straight, and a crack goes around its middle.
      local nx,ny,nz=uy,-ux,0
      local vx,vy,vz=-ux*e,-uy*e,c
      for i=0,9 do
        local b=i*pi/5
        local ox,oy,oz=(nx*cos(b)+vx*sin(b))*5.1,(ny*cos(b)+vy*sin(b))*5.1,(nz*cos(b)+vz*sin(b))*5.1
        local x,y,z=at(7) local u,v,w=at(40)
        limb(s,x+ox,y+oy,z+oz,u+ox*.94,v+oy*.94,w+oz*.94,.55,.55,0x64748a)
      end
      -- The broad stone at the top is a square plate, so its corners show.
      do
        for i=-1,1,2 do for j=-1,1,.25 do for k=0,2 do
          local x0,y0,z0=at(46.6+k*1.7)
          limb(s,x0+(nx*i+vx)*6.6,y0+(ny*i+vy)*6.6,z0+vz*6.6,x0+(nx*i-vx)*6.6,y0+(ny*i-vy)*6.6,z0-vz*6.6,1.4,1.4,0xa9b6c4)
          limb(s,x0+(nx+vx*j)*6.6,y0+(ny+vy*j)*6.6,z0+vz*j*6.6,x0+(-nx+vx*j)*6.6,y0+(-ny+vy*j)*6.6,z0+vz*j*6.6,1.4,1.4,0xb8c4d0)
        end end end
      end
      for i=0,8 do
        local l=5+i*4.8 local b=i*2.4 local x,y,z=at(l)
        limb(s,x-uy*cos(b)*4.6,y+ux*cos(b)*4.6,z+abs(sin(b))*4.8,x-uy*cos(b)*5.4,y+ux*cos(b)*5.4,z+abs(sin(b))*4.8-5,1.7,.3,i%3==0 and 0xe8f6ff or 0xaedcf4)
      end
      for y=0,s.h-1 do for x=0,s.w-1 do local i=(y*s.w+x)*4 if s.px[i+3]>0 then local r=.8+.36*hash(x,y,17) for b=0,2 do s.px[i+b]=math.min(255,s.px[i+b]*r) end end end end
      S.outline(s,0x1a1026)
      keep('icefall_'..d..'_'..f,s)
    end
  end
  icon('troll_bell',function(s)
    S.face(s,math.rad(20))
    limb(s,0,-1.6,6.2,0,1.6,6.2,.8,.8,dark) limb(s,0,-1.6,6.2,0,-1.2,4,.7,.7,dark) limb(s,0,1.6,6.2,0,1.2,4,.7,.7,dark)
    for i=0,8 do local u=i/8 local r=1.7+u*u*3+u*1.4 egg(s,0,0,4-u*9,r,r,1.1,i==7 and DEEP or i==1 and SHINE or BRONZE) end
    egg(s,2.4,-1.8,-.4,.7,.8,2.2,SHINE) ball(s,0,0,-6.4,1.3,DEEP)
  end)
end
