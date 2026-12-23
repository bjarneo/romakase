-- The sprites of the pack plains: four posts for the race, the jars and the hides of the camp, and the icons.
return function(k)
  local floor,min,sin,cos,pi=math.floor,math.min,math.sin,math.cos,math.pi
  local S=require 'sculpt'
  local B=dofile('scripts/thornkeep/alvey-art.lua').brushes
  -- x goes to the right of the picture, y goes away from the viewer, and z goes up.
  local function small(name,w,h,foot,fn)
    local s=S.new(w*2,h*2,w,(h-foot)*2)
    S.clear(s) S.face(s,-pi/2)
    s.k,s.density=2,2
    fn(s)
    B.rim(s,.6)
    k.keep(name,s)
  end
  -- A leaning trunk with a skull of a bison, a long cloth in the wind and rings of rope. The colour of the cloth tells the number.
  local bark,bone,rope=0x7a5636,0xeee2c4,0xd8b878
  for i,c in ipairs{{0xc23a30,0xe86a50},{0xe8e2d2,0xffffff},{0x2f63a8,0x5a94d8},{0xd8a428,0xffd866}} do small(i==1 and 'herdpost' or 'herdpost'..i,40,74,8,function(s)
    for j=0,7 do local a=j*pi/4+i S.egg(s,cos(a)*5,sin(a)*4,.8,2,1.7,1.5,j%2==0 and 0xa8947a or 0x8c7a64) end
    S.limb(s,0,0,0,1.2,0,26,2.5,2.1,bark) S.limb(s,1.2,0,26,.4,0,56,2.1,1.4,0x8a6644)
    for j=0,3 do S.limb(s,1.1-2.2,0,20+j*1.7,1.1+2.2,-.2,20.6+j*1.7,1,1,j%2==0 and rope or c[1]) end
    -- The skull with its two horns.
    S.egg(s,.8,-2.4,44,3,2,3.6,bone) S.egg(s,.9,-3.6,40.4,1.9,1.5,2.6,0xd8caa6)
    for d=-1,1,2 do S.limb(s,.8+d*2.4,-2.2,46,.8+d*7,-2.4,47,1.2,.9,0x4a3a30) S.limb(s,.8+d*7,-2.4,47,.8+d*9,-2.4,51.6,.9,.2,0x2e2420) S.egg(s,.8+d*1.3,-4,44.4,.8,.5,.9,0x2a2020) end
    -- The cloth waves to the right.
    local last
    for j=0,7 do
      local u=j/7
      local x,y,z=1+u*16,-.6+sin(u*7+i)*1.8,55-u*2.4+sin(u*6+i*2)*1.4
      local h=9-u*2.6
      if last then S.quad(s,last[1],{x,y,z},{x,y,z-h},last[2],j%3==2 and c[2] or c[1],nil,true) end
      last={{x,y,z},{x,y,z-h}}
    end
    S.limb(s,-1,0,55.6,2.4,0,55.2,.7,.7,rope) S.ball(s,.4,0,57.4,1.7,0xe8c25a)
  end) end
  -- Three jars of clay in a frame, and a ladle. The second one has a jar that lies on its side.
  local function jar(s,x,y,z,r,c,seal)
    S.egg(s,x,y,z+r*1.15,r,r,r*1.2,c) S.egg(s,x-r*.2,y-r*.25,z+r*1.5,r*.8,r*.8,r*.8,seal and 0xc87a52 or 0xb86a48)
    S.limb(s,x,y,z+r*2,x,y,z+r*2.7,r*.5,r*.42,c) S.egg(s,x,y,z+r*2.8,r*.55,r*.55,r*.22,seal or 0x2a1a22)
    for d=-1,1,2 do S.limb(s,x+d*r*.4,y,z+r*2.5,x+d*r*.95,y,z+r*1.9,r*.13,r*.13,0x8a4030) end
    for j=0,8 do S.ball(s,x+cos(j*.7)*r*.97,y+sin(j*.7)*r*.97,z+r*1.2,r*.1,0xf0dcae) end
  end
  for v=1,2 do small('herdjars_'..v,44,42,11,function(s)
    S.limb(s,-11,2,1,11,2,1,1,1,0x6a4a30) S.limb(s,-11,-3,1,11,-3,1,1,1,0x7a5638)
    jar(s,-6.6,1,1.4,5.2,0x9a4a34,0x7a1f3a) jar(s,5,2,1.4,5.8,0xa85440,v==1 and 0x7a1f3a)
    if v==1 then jar(s,-.4,-4.4,1,4,0xb0603e,0xd8b45a)
    else
      S.egg(s,.6,-5.4,3,5.4,3.6,3.4,0xb0603e) S.limb(s,-4,-5.6,3,-6.4,-6,3,1.9,1.7,0xa85440) S.egg(s,-6.8,-6.1,3,.6,1.5,1.5,0x2a1a22)
      S.egg(s,-10,-6.8,.3,3.6,1.9,.3,0x6a1c38,true)
    end
    S.limb(s,8,-2,6,12.6,-4.4,13,.5,.5,0xc8a068) S.egg(s,7.4,-1.8,5.6,1.7,1.7,1.2,0xe0c08a)
  end) end
  -- A frame of poles with the hide of a bison, a bridle and two spears that lean on it.
  small('herdskins',52,54,10,function(s)
    for d=-1,1,2 do S.limb(s,d*13,2,0,d*10.4,0,37,1.3,1,0x6a4a30) S.limb(s,d*13,-4,0,d*10.2,0,36,1.1,.9,0x7a5638) end
    S.limb(s,-15,0,34.6,15,0,34.6,1.1,1.1,0x8a6644)
    -- The hide: a wide shape with four legs and dark spots.
    for z=0,24 do
      local u=z/24
      local w=7.6+1.6*sin(u*pi)+(u<.16 and 3 or 0)+(u>.84 and 2.6 or 0)
      S.limb(s,-w,-1.2+sin(u*5)*.7,9.6+z,w,-1.2+sin(u*5+1)*.7,9.6+z,.9,.9,(z%7<2) and 0x8a5a38 or 0x9c6a42)
    end
    for _,q in ipairs{{-3,16,2.6},{3.6,22,3},{-4,27,2},{2,30,1.6},{4,13,1.4}} do S.egg(s,q[1],-2.2,q[2],q[3],.6,q[3]*.8,0x4a2e22) end
    for j=-2,2 do S.limb(s,j*4,-1,33,j*4,0,35.6,.35,.35,0xe0cca0) end
    S.limb(s,16,-3,0,12,-.6,46,.8,.7,0x9a7a50) S.limb(s,12,-.6,46,11.4,-.4,51,1.5,.1,0xc8d0dc) S.limb(s,12.4,-.8,41,13.6,-1.6,36,.9,.2,0xc23a30)
    S.limb(s,-17,-2,0,-13.4,-.6,42,.8,.7,0x8a6a44) S.limb(s,-13.4,-.6,42,-13,-.4,47,1.5,.1,0xc8d0dc)
  end)

  -- A round foot, a wide bowl with pale water, and a snake of bronze that goes around the foot and looks over the rim.
  small('stillbowl',46,46,11,function(s)
    local stone,edge,bronze,light=0xd2cfda,0xf0eef6,0xb07a34,0xe8b85a
    S.egg(s,0,0,1.2,11,9.5,1.6,0x9c98a8) S.egg(s,0,0,3,8.6,7.6,1.6,stone)
    S.limb(s,0,0,3,0,0,13,4.4,3.2,stone)
    -- Flat rings that become wider make the bowl.
    for j=0,6 do local u=j/6 S.egg(s,0,0,13.4+u*4.6,3.6+7.2*u^.6,3.2+6.2*u^.6,1.1,j%3==2 and 0xb8b4c4 or stone) end
    for j=0,27 do local a=j/28*2*pi S.egg(s,cos(a)*10.6,sin(a)*9.2,18.8,1.3,1.2,1.1,j%2==0 and edge or stone) end
    S.egg(s,0,0,18.7,9.4,8,.5,0x3f9a94) S.egg(s,-.6,-.6,19,7,5.6,.4,0x7ed0c0,true) S.egg(s,-2.4,1.2,19.3,3.2,2,.3,0xd8fff0,true)
    -- The snake makes two turns, and its head rests on the rim before the viewer.
    local lx,ly,lz
    for j=0,34 do
      local u=j/34
      local a=-pi/2+(1-u)*4.4*pi
      local r=u<.7 and 6.4-1.2*u/.7 or 5.2+(u-.7)*22
      local x,y,z=cos(a)*r,sin(a)*r*.9,2.6+u*16.8
      if lx then S.limb(s,lx,ly,lz,x,y,z,.7+1*min(1,u*3),.7+1*min(1,u*3),j%2==0 and bronze or light) end
      lx,ly,lz=x,y,z
    end
    S.egg(s,lx,ly-1.2,lz+.9,1.9,2.5,1.5,light) for d=-1,1,2 do S.ball(s,lx+d*.9,ly-2.6,lz+1.6,.5,0xc8ffd8,true) end
  end)

  -- The icons. The shapes of the shield and the bow stand in the lists of arms.lua, so the art script draws them.
  k.icon('gorgon_blood',function(s)
    -- A small bottle on a cord. The drop in it is pale and gives light.
    S.egg(s,0,0,-3,4.8,4.8,5,0x86b8a4) S.egg(s,1,-.6,-3.6,3.6,3.6,3.8,0xbff0c8,true) S.egg(s,2.4,-1.4,-1.6,1.1,.9,1.5,0xffffff,true)
    S.limb(s,0,0,1.6,0,0,4.6,1.9,1.7,0x9accb8) S.limb(s,0,0,4.6,0,0,7,2,1.6,0x8a5a3a) S.egg(s,.4,0,4.2,2.4,2.4,.7,0xd8b45a)
    -- A snake of bronze goes around the neck.
    for j=0,12 do local a=j*.72 S.ball(s,cos(a)*(3.6+j*.12),sin(a)*(3.6+j*.12),2.2-j*.62,.72,j%2==0 and 0xc8903c or 0xe8b85a) end
  end)
  k.icon('herd_horn',function(s)
    S.face(s,0)
    local q={{-8,-3},{-5.6,-5.4},{-2,-6},{2,-4.6},{5,-1.4},{6.6,3},{6.8,7}}
    for j=1,6 do local a,b=q[j],q[j+1] S.limb(s,0,a[1],a[2],0,b[1],b[2],.8+j*.46,.8+(j+1)*.46,j%2==0 and 0xe8d4a4 or 0xd8bf8a) end
    S.limb(s,0,5.6,1,0,6.4,3,3.6,3.8,0xb03a2c) S.limb(s,.4,6.7,7,.4,6.9,8.2,4.3,4.6,0xe8c25a) S.egg(s,1.6,6.9,8.6,1.6,3.4,1,0x3a2620)
    S.limb(s,0,-8,-3,0,-9,-1.8,1.2,1.5,0xe8c25a)
    for j=0,8 do local u=j/8 S.ball(s,2.2,-6+u*11.6,-1.4+u*2-sin(u*pi)*-6.6,.55,0x7a4a2a) end
  end)
  k.icon('tiger_fang',function(s)
    S.face(s,0)
    local q={{-2.6,5.4},{-2.8,2},{-1.6,-2},{1,-5.6},{4.2,-8.2}}
    for j=1,4 do local a,b=q[j],q[j+1] S.limb(s,0,a[1],a[2],0,b[1],b[2],3.5-j*.72,3.5-(j+1)*.7+.1,j<3 and 0xf4ead0 or 0xfffaf0) end
    S.limb(s,.6,-2.7,4.4,.6,-2.5,7.4,3.7,3.3,0xb8453a) S.limb(s,2.6,-5.4,5,2.6,.2,5.6,.6,.6,0xe8c25a)
    for j=0,10 do local a=-.3+j*.37 S.ball(s,-1,-2.6-cos(a)*5.4+2.4,8+sin(a)*2.2,.6,0x6a3a2a) end
    -- A small feather hangs beside it.
    S.tri(s,{1,1.6,6},{1,5.6,4},{1,7.4,-2.4},0xd8642c,nil,true) S.tri(s,{1.2,1.6,6},{1.2,4,1.6},{1.2,7.4,-2.4},0x9c2c22,nil,true)
  end)
  k.icon('vow_ring',function(s)
    S.face(s,.35)
    for j=0,47 do local a=j/48*2*pi local r=1.35 S.egg(s,0,cos(a)*6,sin(a)*6-1.4,r+.4,r,r,(j%12<2) and 0xf4f7fb or 0xb8c2d0) end
    -- Two hands of silver hold a red stone.
    for d=-1,1,2 do S.egg(s,0,d*3.2,4.6,2,1.7,1.5,0xdde4ee) S.limb(s,0,d*3,5.2,0,d*1.4,7,.7,.5,0xf4f7fb) end
    S.egg(s,.6,0,6.4,2.4,2.4,2.6,0xc2283c,true) S.egg(s,2.4,-.7,7.4,.6,.7,.7,0xffd0d0,true)
  end)
  k.icon('sun_coin',function(s)
    S.face(s,.5)
    S.egg(s,-.5,0,0,1.6,8.2,8.2,0x9a6a1c) S.egg(s,0,0,0,1.7,7.7,7.7,0xd8a030) S.egg(s,.8,0,0,1.4,6.4,6.4,0xf0c04a)
    S.egg(s,1.7,0,0,.9,2.6,2.6,0xffe88a,true)
    for j=0,11 do local a=j/12*2*pi local r=j%2==0 and 5.9 or 4.7 S.limb(s,2,cos(a)*3.4,sin(a)*3.4,1.8,cos(a)*r,sin(a)*r,.55,.2,0xfff0b0,true) end
    for d=-1,1,2 do S.ball(s,2.6,d*.95,.6,.4,0x7a4a10) end S.limb(s,2.6,-.9,-.9,2.6,.9,-.9,.3,.3,0x7a4a10)
    -- One side of the coin is worn.
    S.egg(s,1.4,-6.4,-4.2,1.2,1.6,1.6,0xc08a24)
  end)
end
