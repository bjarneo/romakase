-- The pictures of the long hunt: icons, the trace of each rare creature, what grows at the place of a victory, the board and the cairn,
-- and the trophies. The heads and the statues come from the figures of the game, so they always look like the foe.
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local ffi=require 'ffi'
return function(k)
  local S,M,keep,thing,icon,hash,mix,mul=k.S,k.M,k.keep,k.thing,k.icon,k.hash,k.mix,k.mul
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local Rig,Motion,Cast,X=require 'rig',require 'motion',require 'cast',require 'data'
  local ink=k.ink or 0x1c1420
  local wood,wood2,wood3=0x8a5c38,0xb07c4c,0x5a3a26
  local gold=0xe8b848

  -- Icons ------------------------------------------------------------------------------------------------------------
  -- The art script draws the icons of all weapons and shields by itself.
  local function rd(a) return math.rad(a) end
-- The pelt of Hoarback with tufts of ice, and the hood of Old Soot with two embers in the dark.
  icon('hoarback_cloak',function(s)
    S.face(s,0)
    for i=0,6 do S.egg(s,0,0,4.8-i*1.9,1.6,2.8+i*.72,1.7,i%2==0 and 0xdce8f4 or 0xc4d6e8) end
    for i=-3,3 do S.limb(s,.8,i*1.7,-6.4,.8,i*1.95,-9+abs(i)*.3,1.1,.2,i%2==0 and 0xf4f8fc or 0xa8c0d8) end
    for i=-2,2 do S.ball(s,1.1,i*1.7,5.4-abs(i)*.5,1.6,i%2==0 and 0xffffff or 0xe4eef8) end
    for k=0,2 do S.limb(s,2,-2.4+k*2.6,1.6-k*1.8,2.2,-2.6+k*2.9,-1.8-k*1.6,.5,.12,0x9fdcff,true) end
    S.ball(s,2.6,0,4.4,1,0x6aa8d8,true)
  end)
  icon('soot_hood',function(s)
    S.face(s,0)
    S.egg(s,-1,0,.6,4,5.6,6,0x3a3034) S.limb(s,-1.4,0,5,-3.4,1.6,9.4,2.6,.3,0x4a3e42)
    for d=-1,1,2 do S.limb(s,0,d*3.6,-2,.2,d*5.6,-7.4,2.4,1.5,0x2e262a) end
    S.egg(s,2.4,0,-.4,1.6,3.3,3.9,0x120e12) S.egg(s,1.4,0,3.4,1.6,4,1.3,0x54464a)
    for d=-1,1,2 do S.ball(s,4,d*1.3,.2,.62,0xff8a2e,true) end S.ball(s,3,0,-5,.9,0xff6a2a,true)
  end)
  icon('murk_pearl',function(s) S.face(s,0) ball(s,0,0,-.6,5.6,0x5f8a4a) ball(s,1.4,-1,.4,4.4,0x9ac45a,true) ball(s,2.6,.8,-1.2,1.7,0x2c4a28) ball(s,3.6,-2,2,1.2,0xf4ffd0,true) for i=0,5 do local a=i*1.05 ball(s,-1,cos(a)*6,sin(a)*6-.6,1.1,0xd8e0a0) end end,{grain=861})
  icon('whisker_ring',function(s) S.face(s,rd(30)) for i=0,13 do local a=i*.4488 ball(s,0,cos(a)*4.2,sin(a)*4.2-1.4,1,i%2==0 and 0xc8ccd6 or 0x9a9eac) end ball(s,.6,0,3,1.5,0xa8f05a,true)
    for d=-1,1 do limb(s,0,d*.6,3,0,d*4.6,7.6-abs(d)*1.2,.42,.1,0xf6f6fa) end end)
  icon('magpie_ring',function(s) S.face(s,rd(30)) for i=0,13 do local a=i*.4488 ball(s,0,cos(a)*4.4,sin(a)*4.4-1,1.15,gold) end ball(s,.8,0,3.8,1.9,0xe04a5a,true) limb(s,0,1,3.4,0,5.4,6.6,.9,.2,0x2e3240) limb(s,0,-1,3.4,0,-4.8,6.8,.9,.2,0xf0f0f4) end)
  icon('lampwing_lamp',function(s) S.face(s,0) ball(s,0,0,-1,4.3,0xffd870,true) ball(s,2,0,-1,2.6,0xfff6d0,true) for d=-1,1,2 do limb(s,1,d*4,-4,1,d*4.4,3,.7,.7,0x6a5646) limb(s,0,d*3,3.4,0,d*7.4,6.4,1.1,.2,0xc8a468) limb(s,0,d*3,3,0,d*7.6,3.4,.9,.2,0xa8845a) end
    limb(s,0,-3,3.6,0,3,3.6,1.1,1.1,0x6a5646) limb(s,0,-3,-5.4,0,3,-5.4,1.1,1.1,0x6a5646) end)
  icon('heart_of_scree',function(s) S.face(s,rd(20)) egg(s,0,0,-.6,4.6,5.2,5.6,0x8a7a6c) egg(s,1,-1.4,1,3.6,3.4,3.6,0xa8968a) for i=0,4 do limb(s,4.2,-3+i*1.4,3-i*1.9,4.4,-2+i*1.3,1.8-i*1.7,.6,.6,0xffa040,true) end limb(s,0,1,4.4,0,2,7.4,.5,.3,0x6a4a30) egg(s,0,3,7.8,1,1.8,1,0x8ab84a) end,{grain=862})
  icon('tide_crown',function(s) S.face(s,0) egg(s,0,0,-1.8,3.6,3.8,4.6,0x3f8a90,true) limb(s,0,0,1.4,0,0,6.6,2.4,.2,0x5fc0b8,true) ball(s,2.6,-1.2,-1,1.4,0xe8fffa,true) for d=-1,1 do limb(s,-1,d*3.4,-6,-1,d*4.6,-1,.8,.3,gold) end limb(s,-.5,-3.6,-6.2,-.5,3.6,-6.2,.9,.9,gold) end)
  icon('thunder_hide',function(s) S.face(s,0) egg(s,0,0,0,1.4,5.4,6.2,0x3f5a96) for d=-1,1,2 do limb(s,0,d*3,4,0,d*6.8,6,1.7,1,0x3f5a96) limb(s,0,d*3,-4,0,d*6.8,-6,1.7,1,0x36508a) end
    limb(s,1.6,2,5,1.6,-1,1.4,.6,.6,0xffe27a,true) limb(s,1.6,-1,1.4,1.6,1.6,.6,.6,.6,0xffe27a,true) limb(s,1.6,1.6,.6,1.6,-1.6,-4.4,.6,.2,0xfff6c0,true) end,{grain=863})
  icon('thunder_drum',function(s) S.face(s,rd(15)) limb(s,0,0,-4.4,0,0,2,5,5.6,0x8a4a30) for i=0,7 do local a=i*.785 limb(s,cos(a)*5.3,sin(a)*5.3,-4,cos(a+.39)*5.8,sin(a+.39)*5.8,2,.4,.4,0xf0dca8) end egg(s,0,0,2.8,6,6,1.3,0x4f6cac) egg(s,0,0,3.4,5,5,1,0x6f8cd0)
    limb(s,1,2,4.4,1,-.6,4.4,.6,.6,0xffe27a,true) limb(s,1,-.6,4.4,1,1,4.4,.5,.5,0xffe27a,true) limb(s,2,-6,1,2,1,7.4,.6,.6,wood2) ball(s,2,1,7.4,1.4,0xf0e4cc) end)
  icon('dragon_shell',function(s) S.face(s,0) for i=-3,3 do local a=i*.36 limb(s,0,sin(a)*5.4,-4.6+cos(a)*2,0,sin(a)*4.4,3+((i+7)%3)*1.7,1.5,.5,i%2==0 and 0xc6bca8 or 0x9a8f7c) end egg(s,-.6,0,-1.4,2.4,4.6,4,0x4a4238) for i=0,2 do limb(s,2.2,-3+i*2.4,-2,2.4,-2+i*2,1.4,.45,.3,0xffc860,true) end end,{grain=864})
  local shells={fire={0xfab878,0x5e1e12,0xffe27a},frost={0xdcf0fc,0x2c5688,0x5ce8ff},storm={0xd6c8fa,0x2c2056,0xfff06a},bog={0xb8c464,0x363f18,0xf2ff8a}}
  for _,kind in ipairs{'fire','frost','storm','bog'} do
    local c=shells[kind]
    icon('warm_egg_'..kind,function(s) S.face(s,0) egg(s,0,0,-1,4.6,5,6.6,c[1]) egg(s,1.4,-1.2,1,3.4,3,4,mix(c[1],0xffffff,.4))
      limb(s,4.6,-2.6,3,4.8,-.4,.6,.7,.7,c[3],true) limb(s,4.8,-.4,.6,4.8,-2,-2,.7,.7,c[3],true) limb(s,4.8,-.4,.6,4.4,3,-.6,.6,.4,c[3],true) limb(s,4.4,3,-.6,4,2.4,-4,.5,.3,c[3],true) for i=0,3 do ball(s,3.6,-3+i*2,-4.6+i%2*9,.8,c[2]) end end,{grain=865})
  end

  -- The trace of each rare creature ----------------------------------------------------------------------------------------
  local function fine(name,w,h,fn,o) o=o or {} thing('lh_'..name,w,h,fn,{density=2,foot=o.foot or 9,grain=o.grain or 41,outline=o.outline}) end
  local function flat(s,x,y,rx,ry,c,glow) egg(s,x,y,.2,rx,ry,.5,c,glow) end
  local function rose(s,x,y,z,c) ball(s,x,y,z,1.9,c) ball(s,x+.5,y-.4,z+1,1.2,mix(c,0xffffff,.35)) end
  fine('trace_old_bramble',36,30,function(s)
    for i=0,6 do local a=i*.9 local r=3+hash(i,1,871)*6 local x,y=cos(a)*r,sin(a)*r limb(s,x*.3,y*.3,0,x,y,6+hash(i,2,871)*6,.8,.5,0x4a6a34) for j=0,2 do local u=.4+j*.25 ball(s,x*u,y*u,3+j*3,1.6,j%2==0 and 0x5f8a3e or 0x7aa84a) end rose(s,x,y,7+hash(i,2,871)*6,i%3==0 and 0xf07a8a or 0xc8344a) end
    for i=0,3 do flat(s,9,-7+i*4.4,1.3,.9,0x4a3626) end
  end)
  fine('trace_slagtooth',36,30,function(s)
    egg(s,0,0,4,7.4,8,6.4,0x8a6a58) egg(s,-2,2,8,5,5,3.6,0xa4826c) egg(s,-3,3,2,7,7,4,0x74584a)
    -- The bite: a dark round gap with a melted edge and the marks of teeth.
    egg(s,5.2,-2.6,8,3.4,3.8,3.4,0x3a2624) for i=0,5 do local a=i*.62-.4 ball(s,6.4+cos(a),-2.6-cos(a)*3.9,8+sin(a)*3.7,.9,0xff9a3a,true) end
    limb(s,7.4,-4,5,8.6,-5,1,.9,.5,0xffb04a,true) flat(s,9.4,-6,2.4,1.8,0xe8702a,true) for i=0,3 do box(s,-6+i*4,-8+i%2*2,1,2.4,2,2,0xd8824a,i) end
  end)
  fine('trace_mother_murk',38,22,function(s)
    for i=0,22 do local a,r=i*2.4,sqrt(i)*2.2 local x,y=cos(a)*r,sin(a)*r local q=1.7+hash(i,1,872)*1.1 ball(s,x,y,q*.8,q,i%3==0 and 0xf0f4dc or 0xd8e4c0) ball(s,x+q*.6,y-q*.4,q*1.1,q*.42,0x1c2416) end
    for d=-1,1,2 do limb(s,d*9,d*4,0,d*10,d*5,9,.6,.4,0x6a8a4a) ball(s,d*10,d*5,9.6,1.2,0x8a5a34) end
  end,{foot=11})
  fine('trace_hoarback',44,30,function(s)
    egg(s,0,0,.6,10,11,1.4,0xeef6fe) egg(s,0,0,1.4,7,8,1,0xc4d8ec)
    for i=0,8 do local a=i*.7-2.6 local x,y=cos(a)*9.6,sin(a)*10.6 limb(s,x,y,0,x*1.08,y*1.08,5+hash(i,1,873)*8,1.9,.3,i%2==0 and 0xbfe4ff or 0xe4f6ff) end
    for i=0,6 do local a=i*1.1 limb(s,cos(a)*4,sin(a)*5,1.6,cos(a)*6,sin(a)*7,2.6,.7,.2,0xffffff) end
  end,{foot=12})
  fine('trace_old_soot',38,16,function(s)
    for i=0,3 do local x,y=-9+i*6,i%2==0 and -3 or 3 flat(s,x,y,2.3,2,0x1c161a) for j=-1,1 do flat(s,x+2.8,y+j*1.7,1,.8,0x1c161a) end if i>1 then ball(s,x,y,.8,.8,0xff7a2a,true) end end
    for i=0,5 do flat(s,-10+i*4,hash(i,1,874)*12-6,1.6,1.2,0x3a3036) end
  end,{foot=8})
  fine('trace_pale_knight',38,16,function(s)
    for i=0,3 do local x,y=-9+i*6,i%2==0 and -2.6 or 2.6 for j=0,6 do local a=j*.7-2.1 ball(s,x+cos(a)*2.1,y+sin(a)*2.1,.5,.8,0xe8e4ff,true) end end
    for i=0,4 do limb(s,-9+i*4,6-i%2*13,0,-8+i*4,6.6-i%2*13,2.4,.5,.2,0x9a94a8) end
  end,{foot=8})
  fine('trace_greywhisker',30,48,function(s)
    limb(s,0,0,0,.6,0,30,4.2,3.4,0x6a5040) limb(s,-.6,1.4,2,0,1.2,29,3.4,2.8,0x7a5e4a) egg(s,.6,0,31,3.8,3.8,1.4,0xc8a47a) for i=0,4 do local a=i*1.25 limb(s,cos(a)*3,sin(a)*3,1,cos(a)*7.4,sin(a)*7.4,0,1.7,.6,0x5a4234) end
    -- Five cuts, one beside the other. The light wood shows.
    for i=0,4 do limb(s,3.6+abs(i-2)*-.24,-2.9+i*1.45,25,4.3+abs(i-2)*-.24,-3.7+i*1.45,13,.46,.2,0xf0d0a0) end
    limb(s,4.6,1,19,7,4,16,.24,.1,0xffffff)
  end,{foot=10})
  -- Sand that melted into a pool of glass. Three rays of colour lie in it, and shards stand at the edge.
  fine('trace_glasstail',64,34,function(s)
    for i=0,22 do local a=i*2.4 local r=math.sqrt(i)*2.1 flat(s,cos(a)*r,sin(a)*r,3,2.8,i%3==0 and 0x7fc4c4 or 0x9adcd8) end
    for k=-1,1 do local a=.5+k*.55 for j=1,7 do local r=j*1.5 egg(s,-2+cos(a)*r,sin(a)*r,.7,1.1,.7,.3,k==0 and 0xfff2b0 or k<0 and 0xf0a8d0 or 0xa8c8ff,true) end end
    for i=0,6 do local a=2.1+i*.62 local x,y,h=cos(a)*(8+hash(i,1,875)*2.4),sin(a)*(8+hash(i,2,875)*2.4),4+hash(i,3,875)*7 limb(s,x,y,0,x+cos(a)*1.6,y+sin(a)*1.6,h,1.5,.12,i%2==0 and 0xc8fbff or 0xeaffff,true) limb(s,x+1.4,y+.6,0,x+2,y+1.6,h*.5,1,.1,0x8fe0e4,true) end
  end,{foot=14})
  fine('trace_old_skrik',38,24,function(s)
    for i=0,19 do local a=i*.66 local r=7+i%3 limb(s,cos(a)*r,sin(a)*r,1+i%4*.9,cos(a+.8)*r,sin(a+.8)*r,1.6+(i+1)%4*.9,.75,.55,i%3==0 and 0x8a6a44 or i%3==1 and 0x6a4e34 or 0xa8845a) end
    egg(s,0,0,1,6,6,1,0x4a3626) egg(s,0,1,3,2,2,2.8,0xd8a868) limb(s,2,-4,2,7,-7,5,.5,.4,0xe8ecf4) egg(s,7.6,-7.4,5.4,1.6,1,1,0xf4f8ff) for i=0,2 do ball(s,-3+i*2,4-i*3.6,2.4,1,i==1 and 0xe04a5a or gold,i==1) end
    limb(s,3,3,2,5,5,2.4,.5,.5,gold) box(s,-4,-4,2.4,2.4,2,.8,0xc8ccd8,.4)
  end,{foot=12})
  -- Two burnt lines on the ground. Coals still glow in them.
  fine('trace_aska_red',96,50,function(s)
    for d=-1,1,2 do for i=-22,22 do
      local r=i*1.05 local w=1.5*(1.15-abs(i)/26)+hash(i,d,876)*.5
      local x,y=r+hash(i,d+4,876)*.9,d*r*.72+hash(i,d+8,876)*.9
      egg(s,x,y,0,1.5*w,1.3*w,.22,i%2==0 and 0x1c1518 or 0x2a1e20)
      if hash(i,d,879)>.72 then egg(s,x+.3,y,.24,.55,.5,.2,hash(i,d,880)>.5 and 0xff7a2a or 0xffb04a,true) end
    end end
    for i=0,5 do local a=i*1.1 egg(s,cos(a)*4,sin(a)*4,0,1.1,.8,.16,0x4a4040) end
  end,{foot=24})
  fine('trace_lampwing',24,34,function(s)
    -- A dead tree stump with a hook. A small lamp hangs there, and it is dark.
    limb(s,0,0,0,0,0,18,1.7,1.2,0x6a5646) limb(s,0,0,18,1,-5,21,1.1,.7,0x6a5646) limb(s,1,-5,21,1,-5,18,.25,.25,0x3a3036) box(s,1,-5,15.4,3,3,4.4,0x3a3a46,.6) dot(s,2.8,-5.4,15.6,0x6a6a80,3,3,3) for i=0,3 do local a=i*1.6 limb(s,0,0,1,cos(a)*4.6,sin(a)*4.6,0,1,.4,0x55453a) end
  end)
  for v=1,2 do fine('moth_'..v,12,12,function(s) for d=-1,1,2 do egg(s,0,d*(v==1 and 2 or 1.2),6+(v==1 and 0 or 1.6),1.5,v==1 and 1.9 or 1,v==1 and .7 or 1.9,0xf8f8ff,true) end limb(s,-1.2,0,6,1.4,0,6,.6,.5,0xc8c0d0) end,{foot=3,grain=false}) end
  fine('trace_pearlback',44,18,function(s)
    for i=0,6 do egg(s,-10+i*3.4,0,.1,2,3.2,.4,0xc8a468) for d=-1,1,2 do egg(s,-10+i*3.4,d*4.4,.8,2.2,1.2,1.1,0xf0d8a0) end end
    for i=0,4 do local x,y=-9+i*4.6,(i%2*2-1)*(6.4+hash(i,1,877)*2) egg(s,x,y,1,1.9,1.7,.9,i%2==0 and 0xe8b8d0 or 0xf6ead8) for j=-1,1 do limb(s,x-1,y,1.6,x+1.2,y+j*1.2,1.5,.35,.2,0xc890b4) end end
    ball(s,7,-3,1.2,1.4,0xfffaf4,true)
  end,{foot=9})
  fine('trace_thornhorn',46,26,function(s)
    for d=-1,1 do for i=0,4 do local x,y=-9+i*4.4,d*(2.4+i*1.5) limb(s,x,y,0,x+1.6,y+d*.6,6.4+hash(i,d,878)*4.6,1.1,.12,i%2==0 and 0x6a4a34 or 0x84603f) limb(s,x+.6,y,2.4,x-1.4,y+1.6,4.6,.5,.1,0x84603f) end end
    for i=0,3 do limb(s,-4+i*4,i%2*4-2,3,-3+i*4,i%2*4-.6,3.6,.3,.1,0xc89a6a) end egg(s,8,-1,1,1.8,1.2,.6,0x9a9a4a)
  end,{foot=11})
  -- What grows at the place of a victory.
  local function small(name,fn,o) fine('after_'..name,20,20,fn,{foot=6,grain=(o or {}).grain}) end
  small('roses',function(s) for i=0,3 do local a=i*1.7 local x,y,h=cos(a)*2.6,sin(a)*2.6,4+hash(i,1,881)*5 limb(s,x*.4,y*.4,0,x,y,h,.6,.4,0x4a6a34) ball(s,x*.7,y*.7,h*.5,1.3,0x6a9a44) rose(s,x,y,h+.6,i%2==0 and 0xf08a9a or 0xd84a60) end end)
  small('ore',function(s) box(s,0,0,1.4,5,4.4,3,0x74605a,.4) for i=0,4 do ball(s,cos(i*2.4)*2.4,sin(i*2.4)*2.2,2+i%3,1.2,i%2==0 and 0xe08a4a or 0xe4ecff) end end)
  small('caps',function(s) for i=0,2 do local x,y,h=(i-1)*2.4,(i%2)*2-1,3+i%2*2.4 limb(s,x,y,0,x,y,h,.9,.7,0xe8e0c0) egg(s,x,y,h+.6,2.3,2.3,1.3,0x9ab04c) dot(s,x+1,y,h+1.4,0xf4ffd0,3,2,2) end end)
  small('frost',function(s) for i=0,5 do local a=i*1.05 limb(s,0,0,0,cos(a)*4,sin(a)*4,5+hash(i,1,882)*3,.8,.15,i%2==0 and 0x9ae4ff or 0xdff6ff,i%2==0) end end)
  small('ember',function(s) for i=0,3 do local a=i*1.6 local x,y,h=cos(a)*2.4,sin(a)*2.4,4+i limb(s,x*.4,y*.4,0,x,y,h,.6,.5,0x4a3a34) egg(s,x,y,h+1,1.6,1.6,1.4,0xff8a3a,true) end end)
  small('pale',function(s) for i=0,2 do local x,y,h=(i-1)*2.4,1-i%2*2,6+i%2*2 limb(s,x,y,0,x,y,h,.5,.4,0x6a8a6a) for j=0,4 do local a=j*1.257 egg(s,x+cos(a)*1.4,y+sin(a)*1.4,h+.6,1,1,.6,0xf4f0ff,true) end ball(s,x,y,h+1,.8,0xffe27a) end end)
  small('fern',function(s) for i=0,6 do local a=i*.9 limb(s,0,0,0,cos(a)*3,sin(a)*3,5,.6,.5,0x5a8a44) limb(s,cos(a)*3,sin(a)*3,5,cos(a)*5.4,sin(a)*5.4,3.6,.6,.1,0x8ab85a) end end)
  small('glass',function(s) for i=0,4 do local x,y=(i-2)*1.6,i%2*2.4-1.2 limb(s,x,y,0,x+(i-2)*.5,y,5+hash(i,1,883)*5,1.1,.12,i%2==0 and 0xa8f0ee or 0xf0c8e4,true) end end)
  small('gold',function(s) limb(s,-3,-2,.8,2,1,1.4,.5,.4,0xe8ecf4) egg(s,2.8,1.6,1.6,1.5,1.2,.7,0xf4f8ff) for i=0,3 do egg(s,cos(i*1.9)*3,sin(i*1.9)*3,.8,1.4,1.4,.5,gold) end end)
  small('scales',function(s) for i=0,3 do local a=i*1.7 local x,y,h=cos(a)*2.6,sin(a)*2.6,5+hash(i,1,884)*4 limb(s,x*.4,y*.4,0,x,y,h,.45,.35,0x5a7a3a) for j=0,2 do local b=j*2.09 egg(s,x+cos(b)*1.1,y+sin(b)*1.1,h+.6,1.3,1.3,.9,0xe8402a) end ball(s,x,y,h+1,.7,0x241a1c) end end)
  small('moths',function(s) limb(s,0,0,0,0,0,9,.8,.6,0x6a5646) ball(s,0,0,10.6,2.2,0xffe9a0,true) for d=-1,1,2 do egg(s,1,d*3.4,12,.6,1.5,1,0xf8f8ff,true) end end)
  small('pearls',function(s) for i=0,2 do local x,y=(i-1)*3.4,i%2*2-1 egg(s,x,y,1,2,1.8,.9,0xe8c4d8) end ball(s,0,.8,2.4,1.4,0xfffaf4,true) ball(s,-3.4,-1,2,.8,0xfffaf4,true) end)
  small('leaves',function(s) for i=0,8 do local a=i*2.4 local r=sqrt(i)*1.7 local x,y=cos(a)*r,sin(a)*r limb(s,x,y,0,x,y,2.4,.35,.3,0x5a8a3a) for j=0,2 do local b=j*2.09 egg(s,x+cos(b),y+sin(b),2.8,1,1,.5,i%3==0 and 0x9ad05a or 0x6fae44) end end ball(s,2,-2,4,1,0xf4e0f0) ball(s,-2.4,1,4.2,1,0xf0c8e0) end)
  -- The cairn and the board.
  fine('cairn',28,32,function(s) for i,q in ipairs{{0,0,2.4,6,5.4,2.6},{.6,.4,6.2,4.8,4.4,2.2},{-.4,-.2,9.6,3.8,3.6,1.9},{.4,.2,12.6,2.7,2.6,1.6},{0,0,15.2,1.7,1.7,1.3}} do egg(s,q[1],q[2],q[3],q[4],q[5],q[6],i%2==0 and 0xa8a4b0 or 0x8a8694) end limb(s,5.2,-2.6,1,6.4,-3.2,6,.5,.4,0x5a8a3a) ball(s,6.6,-3.4,6.8,1.3,0xf0c8e0) end)
  fine('post',34,40,function(s)
    for d=-1,1,2 do limb(s,0,d*6,0,0,d*6,20,1.2,1,wood3) end
    for i=0,2 do box(s,.6,0,10+i*4,1.8,17-i%2*1.4,3.6,i%2==0 and wood2 or wood,0) end
    for i=0,2 do limb(s,1.8,-5.4+i%2,10.6+i*3.8,1.8,2+i*1.4-i%2*3,10.6+i*3.8,.45,.45,0x3a2418) end ball(s,1.8,6,18.6,1,0xc8ccd8)
    box(s,0,0,21.4,3.4,19,1.2,wood3,0)
  end)

  -- Trophies --------------------------------------------------------------------------------------------------------------
  -- Keep only the shapes of a look on the nodes of a set.
  local function only(look,set)
    local function pack(list,n,test) local c=0 for i=0,n-1 do if test(list[i]) then if c<i then ffi.copy(list+c,list+i,ffi.sizeof(list[0])) end c=c+1 end end return c end
    look.waveCount,look.trailCount=0,0
    look.limbCount=pack(look.limbs,look.limbCount,function(q) return set[q.n1] and set[q.n2] end)
    look.eggCount=pack(look.eggs,look.eggCount,function(q) return set[q.n] end)
    look.faceCount=pack(look.faces,look.faceCount,function(q) return set[q.n1] and set[q.n2] and set[q.n3] end)
    look.clothCount=pack(look.cloths,look.clothCount,function(q) return set[q.n1] and set[q.n2] and set[q.n3] and set[q.n4] end)
    look.dotCount=pack(look.dots,look.dotCount,function(q) return set[q.n] end)
  end
  local FACE=pi/4               -- A piece on the back wall looks to the lower left of the picture.
  local out=ffi.new('tk_shape[?]',8192)
  -- Trace a figure of the cast at rest, w by h pixels at most. set holds the nodes, or nil for the whole body.
  local function trace(name,set,w,h,angle,hold,extra)
    if name=='pale_knight' then name='pale_knight_down' end
    local c=assert(Cast[name] or X.creatures[name] and Cast[X.creatures[name].look],name)
    local factor=1
    for pass=1,2 do
      local o={} for a,b in pairs(c.o) do o[a]=b end
      o.k=(c.o.k or 1)*factor
      local look=M.look(c.model,o)
      if set then only(look,set) end
      local e={def={time=1.2},x=0,y=0,z=0,cool=0,extra=extra,hold=hold,fx=cos(angle)*.707+sin(angle)*-.707,fy=.707}
      local a for i=0,hold and 90 or 0 do a=Motion.update(e,look,i/60,64) end
      local n=M.trace(look,angle,a.pose,out,0)
      local x0,y0,x1,y1=1e9,1e9,-1e9,-1e9
      -- The bounds come from the painted picture, because a filter changes them.
      local s=S.new(900,700,450,500) S.clear(s) S.face(s,0) S.paint(s,out,0,n)
      for y=0,s.h-1 do for x=0,s.w-1 do if s.px[(y*s.w+x)*4+3]>120 then x0,y0,x1,y1=min(x0,x),min(y0,y),max(x1,x),max(y1,y) end end end
      assert(x1>x0,name..' has no shapes for a trophy')
      if pass==2 then return s,x0,y0,x1,y1 end
      factor=min(w/(x1-x0+1),h/(y1-y0+1))*.98
      if M.forget then M.forget(look) end
    end
  end
  local function blit(d,s,x0,y0,x1,y1,ox,oy,paint)
    for y=y0,y1 do for x=x0,x1 do
      local i=(y*s.w+x)*4
      if s.px[i+3]>120 then
        local u,v=ox+x-x0,oy+y-y0
        if u>=0 and v>=0 and u<d.w and v<d.h then
          local j=(v*d.w+u)*4
          local r,g,b=s.px[i],s.px[i+1],s.px[i+2]
          if paint then r,g,b=paint(r,g,b) end
          d.px[j],d.px[j+1],d.px[j+2],d.px[j+3]=r,g,b,255
        end
      end
    end end
  end
  local function set(...) local t={} for _,q in ipairs{...} do if type(q)=='table' then for i=q[1],q[2] do t[i]=true end else t[q]=true end end return t end
  local beast,wyrm=set(4,5,6,7,26,27),set(4,5,6,34,33,32)
  local heads={old_bramble=beast,slagtooth=set(4,5,6),mother_murk=set(2,3,4,{6,10}),hoarback=beast,old_soot=set(4,5,6,7,26,27),pale_knight=set(4,80,81,82),greywhisker=beast,glasstail=set({26,30}),old_skrik=set(2,3),aska_red=wyrm,lampwing=set(2,3,4,5),
    pearlback=set(70,71,76,77,78),thornhorn=beast,thunder_ox=set({4,9},{30,41}),great_wolf=beast,white_elder=wyrm,eldorm=wyrm,hydra=set({96,101})}
  local function sorted(t) local l={} for n in pairs(t) do l[#l+1]=n end table.sort(l) return l end
  for _,name in ipairs(sorted(heads)) do
    local nodes=heads[name]
    local W,H=68,76
    local d=S.new(W,H,W/2,H/2+4) S.clear(d) S.face(d,FACE) d.k,d.density=2,2
    -- A board in the form of a shield, with a dark edge and a small plate of brass.
    for i=0,8 do local u=i/8 local w=(u<.5 and 6.6 or 6.6*sqrt(max(0,1-((u-.5)*2)^2)))+.6 limb(d,-1,-w,8-u*18,-1,w,8-u*18,1.3,1.3,wood3) end
    for i=0,8 do local u=i/8 local w=(u<.5 and 5.4 or 5.4*sqrt(max(0,1-((u-.5)*2)^2)))+.4 limb(d,.6,-w,7-u*16,.6,w,7-u*16,1.05,1.05,i%3==0 and wood or wood2) end
    limb(d,2,-1.8,-8.6,2,1.8,-8.6,.8,.8,gold)
    S.outline(d,ink)
    local s,x0,y0,x1,y1=trace(name,nodes,62,56,FACE)
    S.outline(s,ink)
    x0,y0,x1,y1=x0-1,y0-1,x1+1,y1+1
    blit(d,s,x0,y0,x1,y1,floor(W/2-(x1-x0)/2-3),floor(H/2-4-(y1-y0)/2))
    keep('lh_head_'..name,d)
  end
  -- Statues: the whole figure in bronze or in stone on a block.
  local bronze={{36,24,26},{92,58,38},{150,98,54},{204,146,82},{246,206,136}}
  local stone={{44,40,54},{92,88,106},{140,136,152},{190,186,196},{236,232,230}}
  local jade={{18,44,46},{36,88,80},{70,136,112},{126,186,146},{206,236,196}}
  local function cast(ramp) return function(r,g,b)
    local v=(r*.36+g*.46+b*.18)/255
    v=min(.999,max(0,v^.82))*4
    local i=floor(v) local u=v-i local a,q=ramp[i+1],ramp[min(5,i+2)]
    return a[1]+(q[1]-a[1])*u,a[2]+(q[2]-a[2])*u,a[3]+(q[3]-a[3])*u
  end end
  local cut={old_scree={stone},hrym={stone},drowned_queen={jade},orm={bronze,turn=.12},nidhogg={bronze,turn=.12},fafnir={bronze,turn=.12},medusa={stone},eight_serpent={jade,'eight_heads'},surtar={bronze,low=5},cyclops={stone},dragon={bronze,turn=.2},whelp={bronze,'hatchling_fire','sit'}}
  for _,name in ipairs(sorted(cut)) do
    local o=cut[name]
    local W,H=60,88
    local d=S.new(W,H,W/2,H-16) S.clear(d) S.face(d,FACE) d.k,d.density=2,2
    box(d,0,0,1.6,12.5,12.5,3.2,o[1]==stone and 0x6a4a34 or 0x8a8694,0) box(d,0,0,3.8,10.6,10.6,1.6,o[1]==stone and 0x8a6444 or 0xa8a4b0,0) limb(d,6.6,-2,1.8,6.6,2,1.8,.7,.7,gold)
    S.outline(d,ink)
    local s,x0,y0,x1,y1=trace(o[2] or name,nil,56,66,o.turn or FACE,o[3])
    S.outline(s,ink)
    x0,y0,x1,y1=x0-1,y0-1,x1+1,y1+1
    blit(d,s,x0,y0,x1,y1,floor(W/2-(x1-x0)/2),H-16-8-(y1-y0)+4+(o.low or 0),cast(o[1]))
    keep('lh_statue_'..name,d)
  end
  -- Banners: cloth on a rod, with a sign in the middle. x is the distance to the wall.
  local signs={
    hunt={0x8a2c2c,gold,function(s,l) for d=-1,1,2 do l(d*1,-3,d*4.4,3) l(d*2.4,.2,d*5,-.6) l(d*3.4,2,d*2,5) end ball(s,1,0,-3.4,1.7,gold) end},
    linden={0x3f6a44,0xe8e0a0,function(s,l) l(0,-5,0,1) for i=0,6 do local a=i*.9 ball(s,1,cos(a)*2.8,2.6+sin(a)*2.4,1.5,i%2==0 and 0xc8d87a or 0xe8e0a0) end end},
    pirates={0x24242e,0xe8e4dc,function(s,l) l(-4,-4,4,4) l(4,-4,-4,4) ball(s,1.6,0,0,1.6,0xc8344a) end},
    wyrms={0x3a4a6a,0xbfe4ff,function(s,l) for i=0,8 do local u=i/8 local v=(i+1)/8 l(sin(u*7)*3.4,5-u*10,sin(v*7)*3.4,5-v*10,1.2) end ball(s,1.6,0,5,1.5,0xe8f6ff) end},
    sky={0x5a8ac0,0xffffff,function(s,l) for d=-1,1,2 do l(0,-1,d*5,3,1.1) l(0,-1,d*4.4,.6,.9) l(0,-1,d*3.4,-1.6,.8) end ball(s,1.4,0,-1.4,1.5,0xffe27a) end},
    dragons={0xb8502a,0xffe0a0,function(s,l) l(0,-5,0,2,1.4) l(0,2,-3,4.4,1.1) l(0,2,3,4.4,1.1) for d=-1,1,2 do l(d*.6,0,d*5,2.4,.8) l(d*5,2.4,d*4,-2,.7) end l(0,-5,2.4,-6.4,.6) end},
    steppe={0xc89a3a,0x5a2c1a,function(s,l) ball(s,1,0,2,2.8,0xf4e0a0) l(-5,-3,5,-3,.8) for i=-2,2 do l(i*2.2,-3,i*2.2,-5.4+abs(i)*.4,.5) end end},
    lanterns={0x6a2a5a,0xffb84a,function(s,l) for i=-1,1 do limb(s,1,i*3.4,1.6-abs(i)*2.6,1,i*3.4,-1.4-abs(i)*2.6,1.5,1.5,0xffc85a,true) end l(-4.6,4.6,4.6,4.6,.6) l(0,4.6,0,3,.4) end},
    sails={0x2a4a5a,0xe8f0f0,function(s,l) l(0,-3,0,6,.6) for i=0,4 do l(.6,5-i*1.6,1.6+i*1,5-i*1.6,.9) end l(-4.4,-3.4,4.4,-3.4,1.2) l(-4,-5.6,4,-5.6,.5) end}}
  for _,name in ipairs(sorted(signs)) do
    local q=signs[name]
    local W,H=60,92
    local d=S.new(W,H,W/2,H/2) S.clear(d) S.face(d,FACE) d.k,d.density=2,2
    local c,c2=q[1],mul(q[1],.72)
    limb(d,1,-9.4,13,1,9.4,13,.85,.85,wood3) for s=-1,1,2 do ball(d,1,s*9.8,13,1.4,gold) end
    for i=-7,7 do local tail=abs(i)<4 and -13+abs(i)*1.1 or -9.6 limb(d,.2+(i%3)*.16,i*1.05,12.4,.4+(i%3)*.3,i*1.05,tail,.72,.72,(i%3==0) and mul(c,.88) or c) end
    for s=-1,1,2 do limb(d,.9,s*7.6,12,1.1,s*7.6,-9,.5,.5,q[2]) end limb(d,.9,-7.4,9.8,.9,7.4,9.8,.45,.45,q[2]) limb(d,.7,-7,-8,.7,7,-8,.4,.4,c2)
    q[3](d,function(a,b,e,f,r) limb(d,1.6,a*1.15,b*1.15,1.6,e*1.15,f*1.15,r or .9,(r or .9)*.75,q[2]) end)
    S.outline(d,ink)
    keep('lh_banner_'..name,d)
  end
end
