-- The minotaur: the body of a giant man, and the head, the legs and the tail of a bull. He carries an axe with two blades.
-- Movements: scrape warns of the charge, charge is a run that stays, stuck is the pose with the horns in a pillar,
-- free tears them out of it, and gore throws a foe up with the horns.
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
local TAU=2*pi
local HIP,GUT,CHEST,HEAD,THIGH,FOOT,ARM,FORE,HAND,TOOL=1,2,3,4,6,10,12,14,16,18
local KNEE,HOCK,JAW,MOUTH,EAR,EYE,LID,BROW,RING,NOSE,MANE,TAIL,TUFT,LINK,LOIN,FINGER,STEAM,DUST=20,22,26,27,28,30,31,32,34,35,40,52,57,60,64,80,90,100
local LOCKS,JOINTS,LINKS,PUFFS,CLODS=12,5,3,5,6

return function(M,B)
  local W,ease,Rig=B.W,B.ease,B.kit.Rig
  local limb,ball,egg,quad,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.quad,Rig.dot,Rig.bond
  local joint,aim,spot,stretch,Z=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z
  local bend=B.kit.bend
  -- The locks of the mane: the root and the end on the chest, the size at both, and 1 for the dark ridge along the spine.
  local mane={{-1,0,4.8,-7.4,.5,7,3,1.3,1},{-3.6,0,3.4,-10.4,-.6,3.6,3.1,1.3,1},{-5,0,.6,-11,.5,-1.4,3,1.2,1},{-5.2,0,-2.4,-9.8,-.3,-6.4,2.7,1.1,1},
    {-2.6,3.6,3.6,-8.4,6.2,4.6,2.7,1},{-2.6,-3.6,3.6,-8.6,-6,5,2.7,1},{-5,4.2,.2,-10,6.6,-1.8,2.6,.9},{-5,-4.2,.2,-10.2,-6.4,-1.4,2.6,.9},
    {.2,-4.6,3,-1.6,-9.6,4.2,2.4,.9},{2.4,2.8,.4,4,4.4,-3.6,2.2,.9,1},{2.4,-2.8,.4,4,-4.4,-3.6,2.2,.9,1},{3,0,-.2,5.2,0,-5,2.3,.9,1}}
  local function draw(s,o,m)
    local w,arm=m.w,m.arm
    local fur,fur2,dark=o.fur or 0x6a4034,o.fur2 or 0x86543f,o.dark or 0x3c2529
    local skin,pale,scar=o.skin or 0xb8744c,o.pale or 0xd2925f,0xf0c09a
    local bone,bone2,bronze,shine,rust=0xf0e4c4,0xc8b48c,0xc88838,0xf6cc6c,0x8a5a2a
    local red,red2=0xb03030,0x7c2028
    -- The legs of a bull. The knee points forward, and the hock points back.
    for i=0,1 do
      local d=1-2*i
      bond(s,THIGH+i,-.4,0,.4,KNEE+i,-.4,0,0,4.2,2.7,fur)
      bond(s,THIGH+i,-2.4,d*.6,-.6,HOCK+i,.6,0,2.4,3.3,1.5,fur2)
      bond(s,KNEE+i,0,0,0,HOCK+i,0,0,0,2.5,1.5,fur)
      bond(s,HOCK+i,-.5,0,.3,FOOT+i,-.4,0,1.6,1.65,1.3,dark)
      s.node=FOOT+i
      limb(s,-.4,0,2,.2,0,.6,1.6,2.35,0xb98a64)
      for j=-1,1,2 do egg(s,1.2,j*1.15,-.5,2.5,1.25,1.6,0x241a22) end
    end
    -- The hips, the belly and the bare chest.
    s.node=HIP egg(s,-.4,0,-.2,4.7,6,4.2,fur)
    bond(s,HIP,0,0,2.4,CHEST,-.4,0,-3.4,4.5,6.4,skin)
    s.node=GUT
    for j=0,1 do for d=-1,1,2 do egg(s,4.1-j*.3,d*1.7,2.9-j*2.7,1.5,1.7,1.35,j==0 and pale or skin) end end
    s.node=CHEST
    egg(s,-1,0,-2.2,5.6,8.4,5.2,skin)
    for d=-1,1,2 do egg(s,3,d*3.6,-1.9,2.9,3.7,2.6,pale) end
    for j=0,1 do limb(s,5.3,-6.4+j*1.5,.2-j*.2,6,-3.6+j*1.5,-3.6,.42,.42,scar) end
    s.node=GUT limb(s,5.6,-2.4,4.4,5.4,2.2,.8,.45,.45,scar) s.node=CHEST
    -- The dark fur of the back and the hump.
    egg(s,-3.6,0,.8,5.2,7,5.2,fur) egg(s,-3.4,0,-4.6,3.8,5.6,4,fur)
    for d=-1,1,2 do egg(s,-1.4,d*5.4,1.6,4,3.6,3.4,fur2) end
    for i,q in ipairs(mane) do bond(s,CHEST,q[1],q[2],q[3],MANE+i-1,0,0,0,q[7],q[8],q[9] and dark or fur2) end
    -- Arms.
    for i=0,1 do
      local d=1-2*i
      s.node=ARM+i egg(s,.4,0,.2,4,3.7,3.9,fur)
      bond(s,ARM+i,.8,0,0,FORE+i,0,0,0,3.3,2.5,skin)
      bond(s,FORE+i,-.2,0,0,FORE+i,arm*.45,0,0,2.5,3.1,skin)
      bond(s,FORE+i,arm*.45,0,0,HAND+i,0,0,0,3,2,skin)
      s.node=HAND+i ball(s,0,0,0,2.3,pale)
      for j=0,2 do bond(s,FORE+i,arm+.9,(j-1)*1.35,0,FINGER+i*4+j,0,0,0,1,.8,pale) end
      bond(s,FORE+i,arm-.2,-d*1.5,0,FINGER+i*4+3,0,0,0,1.05,.8,pale)
    end
    -- The plate on the left shoulder, a shackle with a broken chain on the left wrist, and leather on the right one.
    s.node=ARM egg(s,.3,.6,1.1,4.9,4.1,3.9,bronze) egg(s,.3,1.4,2,4.2,3.4,3.5,shine) egg(s,2.6,.8,-.2,3.4,4.2,3.6,rust) ball(s,.3,2.6,4.8,1.1,bone)
    s.node=FORE limb(s,arm*.66,0,0,arm*.84,0,0,2.9,2.7,0x565c70)
    for i=0,LINKS-1 do s.node=LINK+i egg(s,0,0,0,i%2==0 and .7 or 1.15,i%2==0 and 1.15 or .7,1.5,i%2==0 and 0x9aa2b4 or 0x747c92) end
    s.node=FORE+1 limb(s,arm*.42,0,0,arm*.82,0,0,3.35,2.6,0x4a3230) limb(s,arm*.5,0,0,arm*.54,0,0,3.45,3.4,bronze)
    -- The neck and the head of a bull. All measures of the head get the factor h.
    local h=m.head
    local function L(ax,ay,az,bx,by,bz,r1,r2,c,g) limb(s,ax*h,ay*h,az*h,bx*h,by*h,bz*h,r1*h,r2*h,c,g) end
    local function E(x,y,z,rx,ry,rz,c,g) egg(s,x*h,y*h,z*h,rx*h,ry*h,rz*h,c,g) end
    bond(s,CHEST,-.4,0,1.4,HEAD,-1.6,0,-.4,5.2,3.9*h,fur)
    s.node=HEAD
    E(-.4,0,.9,4,3.9,3.9,fur)
    for d=-1,1,2 do E(1,d*2,-1.6,2.9,1.9,2.5,fur2) end
    L(2.4,0,.9,4.6,0,-.5,2.6,2.1,fur2)
    L(5.4,0,-1.4,7,0,-1.8,2.7,2.55,0xe2b896)
    E(8.1,0,-1.1,1.3,2.4,1.5,0x4a2a30)
    for d=-1,1,2 do L(8.9,d*1.2,-1,8.9,d*1.2,-1,.65,.65,0x120a12) end
    s.node=JAW L(1.6,0,-3.6,5.6,0,-4.2,1.9,1.5,0xc99a7c) E(2.6,0,-5.4,1.5,1.3,1.8,dark)
    s.node=MOUTH egg(s,0,0,0,1,1,1,0x4a1018)
    for d=-1,1,2 do limb(s,.35,d*.6,-.7,.4,d*.6,0,.3,.22,bone) end
    for i=0,1 do
      local d=1-2*i
      s.node=EAR+i L(0,0,0,-.6,d*3.8,-.6,1.6,1.8,fur2) L(-.6,d*3.8,-.6,-1,d*6.8,-1.4,1.8,.4,fur2) L(1,d*1.8,-.2,.8,d*4.6,-.9,.9,.6,0xe09a86)
      s.node=EYE E(0,d*2.3,0,1.1,1.15,.95,0xffb82a,true) dot(s,1.2*h,d*2.45*h,.3*h,0x30060a,2,2,3)
      bond(s,BROW+i,0,0,0,HEAD,2.4*h,d*3.7*h,2.9*h,1.4*h,1.1*h,dark)
      -- A wide horn: out, up and forward, with a cap of bronze.
      s.node=HEAD
      L(-.2,d*2.6,3.2,.2,d*6,3.9,2.2,1.95,bone2) L(.2,d*6,3.9,1.4,d*9.4,5.6,1.95,1.6,bone) L(1.4,d*9.4,5.6,3,d*11.2,8.8,1.6,1.15,bone)
      L(2.6,d*10.8,8,3,d*11.2,8.8,1.6,1.45,bronze) L(3,d*11.2,8.8,4.6,d*11,12.6,1.3,.2,shine)
    end
    s.node=LID for d=-1,1,2 do E(0,d*2.3,0,1.25,1.35,1.1,fur) end
    s.node=HEAD
    L(.6,0,4,3.6,.8,3.2,2,1.1,dark) L(.2,1.6,4,2.8,2.6,4,1.7,.8,dark) L(.2,-1.6,4,3,-2,4.4,1.7,.8,dark)
    -- The ring hangs in the nose.
    s.node=RING
    limb(s,0,-.9,0,.2,-1.35,-1.4,.5,.55,0xffd050) limb(s,0,.9,0,.2,1.35,-1.4,.5,.55,0xffd050) limb(s,.2,-1.35,-1.4,.3,0,-2.5,.55,.6,0xffd050) limb(s,.2,1.35,-1.4,.3,0,-2.5,.55,.6,0xffd050)
    -- The belt and the red cloth.
    s.node=HIP egg(s,-.2,0,2.9,5.1,6.4,1.3,0x3e2a2c) egg(s,4.7,0,2.7,1,2.2,2,shine) egg(s,5.2,0,2.7,.9,1.1,1,0x7c2028)
    for side=0,1 do
      local f,a=1-2*side,LOIN+side*6
      for c=0,1 do
        local y=(c-1)*3
        quad(s,{f*4.5,y,2.2,HIP},{f*4.5,y+3,2.2,HIP},{0,0,0,a+c+1},{0,0,0,a+c},c==0 and red or red2)
        quad(s,{0,0,0,a+c},{0,0,0,a+c+1},{0,0,0,a+c+4},{0,0,0,a+c+3},c==0 and red or red2)
        bond(s,a+3+c,0,0,0,a+4+c,0,0,0,.6,.6,shine)
      end
    end
    -- The tail with its tuft.
    for i=0,JOINTS-2 do bond(s,TAIL+i,0,0,0,TAIL+i+1,0,0,0,1.5-i*.18,1.3-i*.18,fur) end
    bond(s,TAIL+JOINTS-1,0,0,0,TUFT,0,0,0,1.9,.5,dark) s.node=TAIL+JOINTS-1 egg(s,0,0,0,1.7,1.7,1.9,dark)
    -- The great axe with two blades.
    s.node=TOOL
    limb(s,-8,0,0,15.4,0,0,1,1,0x5c3e2c) limb(s,-3,0,0,2,0,0,1.3,1.3,0x8a2a2a) ball(s,-8.4,0,0,1.5,bronze)
    limb(s,9.6,0,0,14.4,0,0,1.9,1.9,bronze) limb(s,15.4,0,0,19,0,0,1.2,.2,shine)
    for d=-1,1,2 do
      quad(s,{10.4,0,d*.8},{12.8,0,d*1},{12.8,0,d*7.4},{7.4,0,d*6.8},0xd08c3c,.6) quad(s,{12.8,0,d*1},{14.6,0,d*.8},{17.4,0,d*6.8},{12.8,0,d*7.4},0xb8742e,.6)
      limb(s,6.6,0,d*6,9.8,0,d*7.9,.55,.85,shine) limb(s,9.8,0,d*7.9,15,0,d*7.9,.85,.85,0xfff0b8) limb(s,15,0,d*7.9,18.4,0,d*6,.85,.55,shine)
    end
    for i=0,1 do B.cloud(s,STEAM+i*PUFFS,PUFFS,0xeef3f6) end
    for i=0,CLODS-1 do s.node=DUST+i egg(s,0,0,0,1,1,.8,i%2==0 and 0x9a7a58 or 0x7a5c42) end
  end
  -- The times of the steam in each movement: the start and the end of each blast.
  local blasts={roar={.36,.6,.58,.84},scrape={.04,.26,.42,.62},snort={.2,.5,.46,.8},sniff={.7,.92},free={.5,.75},gore={.6,.85},flinch={.1,.6}}
  -- The puffs of a jet of steam. Each row has the part of the way from the nose, the place beside the jet and above it, and the size.
  -- The last number is the part of the end at which the puff starts to get small.
  local cloud={{.05,0,0,.8,-.1},{.45,.2,.3,1.35,0},{.86,1.5,-.7,1.9,.24},{1,-.5,.7,2.2,.36},{.78,-1.5,.9,1.6,.3}}
  -- The hoof that goes back throws dust. stomp and heavy throw it at the blow.
  local dust={scrape={.3,.5,.62,.82},stomp={.5,.8},heavy={.5,.75}}
  -- The ends of the axe on its own axes.
  local blades={{18.6,5.6},{18.6,-5.6},{14.6,8.4},{14.6,-8.4},{10,8.4},{10,-8.4},{6.6,6.4},{6.6,-6.4}}
  local function phase(list,u)
    if list then for i=1,#list,2 do if u>list[i] and u<list[i+1] then return (u-list[i])/(list[i+1]-list[i]) end end end
    return 0
  end
  local function place(s,p,C,D)
    local m,w=s.m,s.m.w
    local G=B.GROUND
    local arm=m.arm
    local step,gait=TAU*p.step,min(1,p.pace)*(1-p.fall)
    local fast=min(1,p.run)*gait
    local act,u=p.act,p.u or 0
    local h=m.head
    B.shift(HEAD,CHEST,3.4,0,-1.2)
    local heave=C[W.heave]
    if heave~=0 then stretch(CHEST,1+.05*heave,1+.04*heave,1+.05*heave) end
    -- The legs. The human plan gives the place of the hoof. The hock stands behind it and turns with it.
    for i=0,1 do
      local d=1-2*i
      local hx,hy,hz=B.where(THIGH+i)
      local fx,fy,fz=B.where(FOOT+i)
      local a,b,c=B.along(FOOT+i,2)
      local e,_,f=B.along(FOOT+i,0)
      local x,z=fx-2.4*e+6*a,fz-2.4*f+6*c
      local kx,kz,ex,ez=bend(hx,hz,x,z,m.thigh2,m.shin2,1)
      spot(HOCK+i,0,ex,fy+(hy-fy)*.2,ez) spot(KNEE+i,0,kx,(hy+fy)*.5+d*.9,kz)
    end
    -- Jaw, ears, eyes, brows and the ring.
    local jaw=max(0,C[W.jaw])
    joint(JAW,HEAD,0,0,0,0,.34*jaw,0)
    spot(MOUTH,HEAD,5.2*h,0,(-3.7-.5*jaw)*h) stretch(MOUTH,2*h,1.5*h,(.3+1.6*jaw)*h) Z[MOUTH]=jaw>.04 and 1 or 0
    local ear=C[W.ear]
    for i=0,1 do
      local d=1-2*i
      joint(EAR+i,HEAD,-1.2*h,d*3.4*h,1.3*h,-d*(.2+.95*max(0,d*ear)),0,-d*(.12-.1*C[W.lift])+.45*max(0,d*ear)*d)
      local brow=C[W.brow]
      spot(BROW+i,HEAD,4*h,d*.9*h,(2.9-brow)*h)
    end
    spot(EYE,HEAD,3*h,0,1.6*h) spot(LID,HEAD,2.9*h,0,1.6*h)
    local lid=C[W.lid]
    if lid<.6 then Z[LID]=0 else Z[EYE]=0 end
    spot(NOSE,HEAD,8.7*h,0,-1.9*h)
    do
      -- The ring hangs down whatever the head does.
      local swing=max(-1,min(1,(D[W.nod]-C[W.nod]+D[W.lean]-C[W.lean])*5+gait*.25*sin(step*2)))
      joint(RING,NOSE,.4,0,-.2,0,swing*.8,max(-1,min(1,(D[W.gaze]-C[W.gaze])*5))+gait*.2*sin(step))
    end
    -- The mane swings behind the shoulders.
    local vx=max(-4,min(4,(D[W.lean]-C[W.lean])*10+(D[W.fore]-C[W.fore])*.6))-gait*(.8+.8*sin(step*2))-2*fast
    local vy=max(-4,min(4,(D[W.turn]-C[W.turn])*8))-gait*.8*sin(step+.6)
    local vz=max(-3,min(3,(D[W.hip]-C[W.hip])*.7))+gait*.9*sin(step*2+1)
    -- It falls back along a body that bends forward. ax, ay and az are this way on the axes of the chest.
    local _,_,a=B.along(CHEST,0) local _,_,b=B.along(CHEST,1) local up,_,c=B.along(CHEST,2)
    local ax,ay,az=-.9*c-.35*a,-.35*b,.9*a-.35*c
    local flat=max(0,min(.56,(up-.2)*1.1))*(1-p.fall)
    for i=1,LOCKS do
      local q=mane[i]
      local k=.6+.4*sin(i*2.1)
      local x,y,z=q[4]-q[1],q[5]-q[2],q[6]-q[3]
      local l=7.5*flat*(i>9 and .4 or 1)
      local f=i>9 and 1-.4*flat or 1-flat
      spot(MANE+i-1,CHEST,q[1]+x*f+ax*l+vx*k,q[2]+y*(1-.3*flat)+ay*l+vy*k,q[3]+z*f+az*l+vz*k)
    end
    -- The fingers close around the shaft.
    for i=0,1 do
      local d=1-2*i
      local close=max(-.2,min(1,i==0 and .4+C[W.palm]+.6*min(1,C[W.gw]) or 1+C[W.fist]))
      for j=0,2 do spot(FINGER+i*4+j,FORE+i,arm+4.6-2.5*close,(j-1)*(2-.7*close),-2.2*close) end
      spot(FINGER+i*4+3,FORE+i,arm+2.4-.3*close,-d*(3.6-2.1*close),-2.1*close)
    end
    -- The broken chain hangs from the left wrist.
    local x,y,z=B.where(HAND)
    local sx=max(-1.4,min(1.4,(D[W.la]-C[W.la]+D[W.lean]-C[W.lean])*5+gait*.7*sin(step-.6)))
    local sy=max(-1.2,min(1.2,(D[W.lq]-C[W.lq])*.3+gait*.3*sin(step*2)))
    for i=0,LINKS-1 do
      local k=i+1
      spot(LINK+i,0,x+sx*k*(.6+.2*k)-.4,y+sy*k+.6,max(1,z-1.6-1.9*k+.3*(sx*sx+sy*sy)*k))
    end
    -- The red cloth lies on the thighs.
    local hx,hy,hz=B.where(HIP)
    local lx,_,lz=B.where(KNEE) local qx,_,qz=B.where(KNEE+1)
    for side=0,1 do
      local f,a=1-2*side,LOIN+side*6
      for c=0,2 do
        local v=c-1
        local part=.5+v*.5
        local kx,kz=qx+(lx-qx)*part-hx,qz+(lz-qz)*part
        local push=f>0 and max(0,kx-1.8) or min(0,kx+3.4)
        local sway=.35*sin(step*2+c)*gait
        local back=f<0 and -3.4*fast or 0
        spot(a+c,0,hx+f*4.9+push*.55+back*.5,hy+v*3.2,max(2,hz-2.6+max(0,kz-hz+5)*.5*max(0,f)))
        spot(a+3+c,0,hx+f*4.7+push*.95+back+sway,hy+v*3.5+sway,max(1,hz-7.4-abs(v)*-.7+max(0,kz-hz+5)*.8*max(0,f)-back*.6))
      end
    end
    -- The tail. Each link follows the one before it a moment later.
    local side,up=C[W.tail],C[W.lift]
    local late,lately=D[W.tail],D[W.lift]
    local x,y,z=hx-4.4,hy,hz+1.6
    spot(TAIL,0,x,y,z)
    for i=1,JOINTS do
      local k=i/JOINTS
      local t=side+(late-side)*k*1.6
      local l=up+(lately-up)*k*1.6
      -- The angle from the way down: the first link points back, and the last one hangs.
      local a=1.15-.95*k+1.1*l*(1-.2*k)+.8*fast+.12*gait*sin(step*2-i)
      local b=t*(.25+.75*k)+gait*.35*sin(step-i*.8)
      local len=3.1
      x,y,z=x-sin(a)*cos(b)*len,y+sin(b)*len*(.6+.4*sin(a)),max(1.2,z-cos(a)*len)
      spot(i==JOINTS and TUFT or TAIL+i,0,x,y,z)
    end
    -- Steam from the nose. A runner blows it in the rhythm of his steps.
    -- Each nostril blows a jet to its own side: thin at the nose, with a head of puffs at the end. Then its start leaves the
    -- nose, the head goes up, and the puffs drift apart and get small one after the other.
    local q=p.fall==0 and act and phase(blasts[act],u) or 0
    if act=='charge' and gait>.3 then q=(p.step*2)%1 end
    local gx,gy,gz=B.where(NOSE)
    local ax,ay,az=B.along(HEAD,0)
    local bx,by,bz=B.along(HEAD,1)
    local tip=1-(1-min(1,q*1.8))^2
    local root=max(0,q-.4)/.6
    -- The head of a bull that roars is up, so the jets go to the sides of the eyes.
    local side=act=='roar' and 1 or 0
    for i=0,1 do
      local d,n=1-2*i,STEAM+i*PUFFS
      for j=1,PUFFS do
        local c=cloud[j]
        local v=root*.75+(tip-root*.75)*c[1]
        local size=c[4]*(.3+.7*tip)*(1-ease((root-c[5])/.45))
        if q>0 and size>.3 then
          local far,out=1+(8.5-4.5*side)*v,1.3+(4.6+5*side)*v+1.4*v*v
          local wide=tip*(1+.8*root)
          far,out=far-c[2]*wide*.7,out+c[2]*wide*.8
          spot(n+j-1,0,gx+ax*far+bx*d*out,gy+ay*far+by*d*out,max(1.4,gz+(az*.8-.3)*far+bz*d*out+4*root*root+c[3]*wide))
          Z[n+j-1]=p.k*size
        else Z[n+j-1]=0 end
      end
    end
    -- Dust behind the hoof that scrapes, and around the blow.
    q=p.fall==0 and act and phase(dust[act],u) or 0
    local fx,fy=B.where(FOOT,G)
    local wide=act~='scrape'
    if act=='heavy' then fx,fy=B.where(TOOL,G) local a,b=B.along(TOOL,0,G) fx,fy=fx+a*13,fy+b*13 elseif act=='stomp' then fx,fy=B.where(FOOT+1,G) end
    for i=0,CLODS-1 do
      local a=wide and i*TAU/CLODS or pi+(i-2.5)*.3
      local r=(wide and 3 or 1)+(7+i%3*2)*q
      spot(DUST+i,G,fx+cos(a)*r,fy+sin(a)*r,max(.7,(5+i%3*3)*4*q*(1-q)*(wide and .7 or 1)))
      Z[DUST+i]=q>0 and p.k*(1+.45*(i%3))*min(1,q*6)*(1-.7*q) or 0
    end
    -- The blades stay above the ground, also when he drags the axe behind him. A great blow drives them into it.
    B.raise(TOOL,blades,.4-(act=='heavy' and B.landed() and 3.4*p.k or 0))
    -- The axe lies on the ground while both hands push. It gets small on the way, so it does not go through him.
    local stow=C[W.stow]
    if stow>0 then
      if stow>.5 then aim(TOOL,G,-4,-12,1.2,.9,.25,0) joint(TOOL,TOOL,0,0,0,0,0,1.5) end
      local k=abs(2*min(1,stow)-1)
      stretch(TOOL,k,k,k) Z[TOOL]=k
    end
    local fall=p.fall
    if fall>0 then
      -- The axe leaves his hand and falls flat.
      local a=ease((fall-.12)/.3)
      local x,y,z=B.where(TOOL,G)
      local u,v,q=B.along(TOOL,0,G)
      local k=sqrt(u*u+v*v+q*q)
      if k>.3 then aim(TOOL,G,x+(10-x)*a,y+(-7-y)*a,z+(1.4-z)*a+9*a*(1-a),u/k+(.35-u/k)*a,v/k+(-.93-v/k)*a,q/k*(1-a)+.02*a) joint(TOOL,TOOL,0,0,0,0,0,1.5*a) end
    end
  end
  local base={hip=-.9,lean=.18,nod=-.02,r={-1.34,.92,-1.5,.3},tool={3.46,-.42,0},slip=4,l={-1.2,.86,1.45,.35},fl={3,1},fr={-2.6,1.4}}
  local function moves(o)
    local function also(t,more) local q={} for k,v in pairs(t) do q[k]=v end for k,v in pairs(more) do q[k]=v end return q end
    -- The heavy walk: the shoulder goes down over the leg that carries him, and the head swings against it.
    local function tread(hip,side,arm) return {hip=hip,left=1.3*side,roll=-.05*side,cock=.05*side,lean=.28,turn=.13*arm,gaze=-.05*arm,nod=.06,tail=.35*side,l={-1.2+.42*arm,.86,1.4,.35},r={-1.42-.1*arm,.93,-1.5,.3}} end
    local function gallop(hip,arm) return {hip=hip,lean=.5,nod=-.02,turn=.2*arm,lift=.5,tail=.2*arm,l={-.9+.8*arm,.75,1.3,.5},r={-1.9-.2*arm,.92,-1.55,.35},tool={3,-.3,0}} end
    -- The horns point forward, the back is flat, and the axe is behind him.
    local bull={hip=-3.6,fore=1.6,lean=1.02,nod=.62,brow=1,lift=.8,l={-1.5,.8,1.6,.6},r={-2.3,.95,-1.7,.4},tool={2.75,.25,0},slip=0,fl={5,1.2},fr={-5,1.4,.5}}
    local function rush(hip,arm) return also(bull,{hip=hip,lean=1.05,turn=.12*arm,tail=.5*arm,l={-1.5+.35*arm,.8,1.6,.6}}) end
    -- The horns are in the pillar in front of him. The hands push against it.
    local caught={hip=-4,fore=2.4,lean=.92,nod=.5,brow=1,stow=1,fist=-1,palm=-.5,l={-.05,.82,1.15,.8},r={-.05,.82,-1.15,.8},fl={6.4,1.6},fr={-5.4,1.8,.6}}
    return {
      rest={{0,{tail=.5}},{.2,{hip=-1.3,heave=1,tail=-.2,nod=.02}},{.4,{tail=-.7}},{.6,{hip=-1.3,heave=1,tail=.1,nod=.02,gaze=.06}},{.8,{tail=.8,lift=.25}}},
      alert={{hip=-2.4,lean=.34,nod=.06,brow=1,turn=-.3,gaze=.12,tail=.3,lift=.35,r={-.3,.5,-1.3,.8},tool={2,-.62,1.9},slip=0,grip=7,fl={4.4,1.5},fr={-4,1.8}}},
      walk={{0,tread(-1.9,0,-1)},{1/4,tread(-.6,1,0)},{2/4,tread(-1.9,0,1)},{3/4,tread(-.6,-1,0)}},
      run={{0,gallop(-2,-1)},{1/4,gallop(-.8,0)},{2/4,gallop(-2,1)},{3/4,gallop(-.8,0)}},
      -- A cut from the right shoulder, and one back from the left side.
      blow={{
        {hip=-1.4,fore=-1.8,lean=.1,turn=-.7,yaw=-.2,nod=.05,brow=1,r={1.35,.85,-1.3,.8},tool={2.2,-.5,0},slip=0,grip=6,tail=.8,fl={4.6,1.4},fr={-4,1.6}},
        {hip=-4,fore=3,lean=.62,turn=.45,nod=-.1,brow=1,jaw=.6,r={-.5,.98,-.35,.4},tool={-.5,.3,0},slip=1,grip=6,tail=-.6,fl={7.4,1.4},fr={-5,1.6,.5}},
        {hip=-3.4,fore=2.2,lean=.56,turn=.7,nod=-.05,brow=1,r={-.95,.9,.4,.4},tool={-.55,.9,0},slip=1,grip=6,tail=-.8,fl={7,1.4},fr={-5,1.6,.4}}},{
        {hip=-2.4,fore=-.8,lean=.3,turn=1,yaw=.35,brow=1,r={-.5,.85,.7,.3},tool={.25,1.9,1.4},slip=0,tail=-.8,l={-1.3,.8,1.7,.4},fl={3,1.4},fr={-2,1.6}},
        {hip=-3.6,fore=1.6,lean=.4,turn=-.1,nod=-.05,brow=1,jaw=.6,r={-.35,1,-.8,.3},tool={-.1,-.1,1.4},slip=1,tail=.4,l={-1.6,.85,1.8,.5},fl={3,1.4},fr={3,1.6}},
        {hip=-3,fore=1,lean=.32,turn=-.85,yaw=-.3,brow=1,r={-.3,.95,-2,.3},tool={.05,-1.3,1.4},slip=1,tail=.9,l={-1.2,.85,1.7,.5},fl={2,1.4},fr={4,1.6}}}},
      -- Both hands lift the axe above the horns and drive it into the ground.
      heavy={up={{.5,{hip=.4,fore=-1.6,lean=-.18,nod=-.1,brow=1,r={1.75,.95,-.5,.8},tool={2.4,0,0},slip=0,grip=6.4,tail=.6,lift=.4,fl={4,1.4},fr={-3.6,1.6}},0,0},{1,{hip=1.2,fore=-2.4,lean=-.32,nod=-.14,brow=1,jaw=.5,r={2,.98,-.45,.8},tool={2.9,0,0},slip=0,grip=6.4,tail=-.6,lift=.6,fl={4,1.4,-.2,1.2},fr={-3.6,1.6,.4}}}},
        hit={hip=-6,fore=4,lean=1,nod=-.2,brow=1,jaw=1,r={-.7,1,-.3,.2},tool={-.5,0,0},slip=2,grip=7,lift=.7,fl={7,1.8},fr={-5.6,1.8,.7}},
        back={{0,{hip=-6.6,fore=4,lean=1.08,nod=-.2,brow=1,jaw=.8,r={-.78,1,-.3,.2},tool={-.53,0,0},slip=2,grip=7,lift=.4,fl={7,1.8},fr={-5.6,1.8,.7}},0,0},{.14,{hip=-5.8,fore=3.8,lean=.96,nod=-.2,brow=1,jaw=.4,r={-.72,1,-.3,.2},tool={-.44,0,0},slip=2,grip=7,fl={7,1.8},fr={-5.6,1.8,.6}}},{.42,{hip=-6,fore=3.6,lean=.98,nod=-.1,brow=1,heave=1,r={-.76,1,-.3,.2},tool={-.5,0,0},slip=2,grip=7,tail=.6,fl={7,1.8},fr={-5.6,1.8,.6}},0,0},{.76,{hip=-2.6,fore=.8,lean=.46,r={-.8,.8,-1,.3},tool={.6,-.1,0},slip=-1,grip=5,fl={4,1.4},fr={-3.4,1.6,.1}}}}},
      sweep={up={{.6,{hip=-3.4,lean=.36,turn=-1.05,yaw=-.45,nod=.05,brow=1,r={-.6,.85,-1.7,.4},tool={-.05,-1.2,1.5},slip=0,grip=6.4,tail=.9,fl={4.6,1.8},fr={-4,2,.1}},0,0},{1,{hip=-4.2,lean=.4,turn=-1.3,yaw=-.6,nod=.05,brow=1,jaw=.3,r={-.6,.88,-1.8,.4},tool={-.05,-1.45,1.5},slip=0,grip=6.4,tail=1.1,lift=.3,fl={4.6,1.8},fr={-4,2,.1}}}},
        hit={hip=-5,fore=2,lean=.5,turn=.05,nod=-.05,brow=1,jaw=1,r={-.45,1,-.5,.3},tool={-.15,.05,1.5},slip=2,grip=6.4,tail=-.4,fl={5,1.8},fr={-4.4,2,.4}},
        back={{0,{hip=-4.4,fore=1.4,lean=.4,turn=1.2,yaw=.5,brow=1,jaw=.6,r={-.4,.95,.4,.3},tool={-.05,1.2,1.5},slip=2,grip=6.4,tail=-1.1,fl={5,1.8},fr={-4.4,2,.6}},0,0},{.42,{hip=-3.6,fore=1,lean=.38,turn=.8,yaw=.3,brow=.8,heave=1,r={-.6,.85,-.2,.3},tool={.1,.7,1},slip=1,grip=6.4,tail=-.4,fl={4.6,1.6},fr={-4,1.8,.2}}}}},
      stomp={up={{.6,{hip=-.4,left=2.2,lean=.06,side=-.14,roll=-.05,nod=0,brow=1,tail=.8,r={-.6,.8,-1.8,.5},tool={2.3,-.7,0},slip=0,l={-.2,.8,1.8,.6},fl={1,1.2},fr={4.4,1.4,-.3,8.4}},0,0},{1,{hip=.2,left=2.6,lean=-.04,side=-.18,roll=-.06,nod=-.05,brow=1,jaw=.4,tail=1,r={-.5,.85,-1.9,.5},tool={2.2,-.8,0},slip=0,l={0,.82,1.9,.6},fl={1,1.2},fr={4.6,1.4,-.35,10}}}},
        hit={hip=-5,fore=1.6,lean=.66,nod=-.15,brow=1,jaw=1,tail=-.8,r={-1.3,.9,-1.9,.4},tool={2.9,-.75,0},slip=0,l={-1.3,.9,1.9,.5},fl={-1.4,1.6},fr={5.6,1.6}},
        back={{0,{hip=-5.4,fore=1.6,lean=.72,nod=-.15,brow=1,jaw=.7,r={-1.3,.9,-1.9,.4},tool={2.9,-.75,0},slip=0,l={-1.3,.9,1.9,.5},fl={-1.4,1.6},fr={5.6,1.6}},0,0},{.16,{hip=-4,fore=1.4,lean=.58,nod=-.1,brow=1,jaw=.3,r={-1.2,.9,-1.8,.4},tool={2.9,-.75,0},slip=0,l={-1.2,.9,1.8,.5},fl={-1.4,1.6},fr={5.6,1.6}}},{.36,{hip=-4.4,fore=1.4,lean=.6,brow=.8,heave=1,r={-1.2,.9,-1.7,.4},tool={3,-.65,0},slip=1,l={-1.25,.9,1.7,.5},fl={-1.4,1.6},fr={5.6,1.6}}}}},
      -- He blows steam, lowers the horns, and one hoof scrapes the ground two times.
      scrape={{.08,{hip=-1.4,lean=.24,nod=-.2,brow=1,tail=.9,lift=.4,heave=1}},{.2,{hip=-3.4,fore=.6,lean=.86,nod=.5,brow=1,tail=-.9,lift=.6,l={-1.3,.8,1.7,.6},r={-1.6,.93,-1.5,.4},tool={3.05,-.35,0},fl={7,1.2,-.25,3.4},fr={-3.4,1.6}}},{.29,{hip=-3.6,fore=.8,lean=.9,nod=.52,brow=1,tail=-.4,lift=.7,l={-1.3,.8,1.7,.6},r={-1.7,.93,-1.5,.4},tool={3,-.33,0},fl={7.4,1.2,-.1,.2},fr={-3.4,1.6}}},{.44,{hip=-4,fore=1,lean=.95,nod=.56,brow=1,tail=.9,lift=.7,l={-1.4,.8,1.7,.6},r={-1.8,.93,-1.5,.4},tool={2.95,-.3,0},fl={-5,1.2,.55,.4},fr={-3.4,1.6}}},
        {.52,{hip=-3.4,fore=.7,lean=.88,nod=.5,brow=1,tail=.2,lift=.7,l={-1.3,.8,1.7,.6},r={-1.7,.93,-1.5,.4},tool={3,-.33,0},fl={7,1.2,-.25,3.6},fr={-3.4,1.6}}},{.6,{hip=-3.7,fore=.9,lean=.92,nod=.54,brow=1,tail=-.7,lift=.7,l={-1.3,.8,1.7,.6},r={-1.8,.93,-1.5,.4},tool={2.95,-.3,0},fl={7.4,1.2,-.1,.2},fr={-3.4,1.6}}},{.75,{hip=-4.4,fore=1.2,lean=1,nod=.6,brow=1,tail=-.9,lift=.8,l={-1.5,.8,1.7,.6},r={-2,.93,-1.6,.4},tool={2.85,-.25,0},fl={-5.4,1.2,.6,.4},fr={-3.4,1.6}}},{.9,{hip=-3.8,fore=1,lean=.96,nod=.58,brow=1,tail=0,lift=.8,l={-1.5,.8,1.7,.6},r={-2,.93,-1.6,.4},tool={2.85,-.25,0},fl={2,1.2},fr={-3.4,1.6}}}},
      charge={enter={{.5,also(bull,{hip=-2.6,lean=.7,r={-1.8,.93,-1.5,.4},tool={3.1,-.2,0}})},{1,bull}},
        stay={{0,bull},{2/4,also(bull,{hip=-4.2,lean=1.06,tail=.4})}},
        go={{0,rush(-3.4,-1)},{1/4,rush(-1.4,0)},{2/4,rush(-3.4,1)},{3/4,rush(-1.4,0)}}},
      -- The horns go under the foe and up in an arc.
      gore={up={{.55,{hip=-6.4,fore=-1,lean=1,nod=.62,brow=1,turn=.15,tail=-.6,lift=.4,l={-1.5,.8,1.8,.6},r={-1.9,.93,-1.6,.4},tool={2.7,-.3,0},fl={4,1.6},fr={-4.4,1.8,.2}},0,0},{1,{hip=-7.6,fore=-1.4,lean=1.12,nod=.7,brow=1,turn=.2,tail=.6,lift=.6,l={-1.6,.8,1.8,.6},r={-2,.93,-1.6,.4},tool={2.6,-.3,0},fl={4,1.6},fr={-4.4,1.8,.2}}}},
        hit={hip=.6,fore=4.4,lean=.1,nod=-.5,brow=1,jaw=.8,tail=-.4,lift=1,l={-.7,.9,1.9,.6},r={-1.2,.95,-1.8,.5},tool={3.5,-.7,0},fl={6.6,1.6},fr={-5,1.8,.8}},
        back={{0,{hip=1.4,fore=4,lean=-.2,nod=-.8,cock=.15,brow=1,jaw=1,tail=.6,lift=1.2,l={-.3,.92,1.9,.6},r={-1,.95,-1.8,.5},tool={3.6,-.8,0},fl={6.6,1.6},fr={-5,1.8,.8}},0,0},{.4,{hip=-1,fore=1.6,lean=.16,nod=-.25,brow=1,jaw=.3,heave=1,tail=-.6,lift=.6,l={-.9,.88,1.7,.5},r={-1.1,.94,-1.6,.4},tool={3.5,-.6,0},fl={5,1.4},fr={-3.6,1.6,.3}}}}},
      -- The horns are in the pillar. He pushes with the arms and the legs in turn, and the tail whips.
      stuck={enter={{.6,also(caught,{stow=.7,hip=-3.4,lean=.8})},{1,caught}},
        stay={{0,caught},{.1,also(caught,{hip=-3,fore=-1.4,lean=.78,nod=.4,tail=1,lift=.5,l={-.02,.96,1.15,.8},r={-.02,.96,-1.15,.8},fl={6.4,1.6,-.1},fr={-6,1.8,.4}})},{.2,also(caught,{hip=-3.2,fore=-1.2,lean=.8,nod=.36,cock=.1,tail=-.6})},{.3,also(caught,{tail=-1,heave=1})},{.42,also(caught,{hip=-3,fore=-1.6,lean=.76,nod=.4,cock=-.1,tail=1,lift=.6,l={-.02,.97,1.15,.8},r={-.02,.97,-1.15,.8},fl={5,1.6,.3},fr={-6,1.8}})},{.52,also(caught,{hip=-3.2,fore=-1.2,lean=.8,cock=-.12,tail=0})},{.62,also(caught,{tail=-1,heave=1})},{.74,also(caught,{hip=-2.8,fore=-1.8,lean=.74,nod=.38,cock=.14,tail=.8,lift=.7,l={-.02,.98,1.15,.8},r={-.02,.98,-1.15,.8},fl={6.4,1.6,-.15},fr={-6.4,1.8,.5}})},{.86,also(caught,{heave=1.4,tail=-.7})}}},
      -- He tears the horns out, stumbles back and shakes his head. Then he picks up the axe.
      free={{0,caught,0,0},{.12,also(caught,{hip=-5.4,fore=1,lean=1,nod=.6,tail=1,lift=.8,l={-.05,.7,1.15,.8},r={-.05,.7,-1.15,.8}}),0,0},{.24,{hip=-.6,fore=-3,lean=-.24,nod=-.55,brow=1,jaw=1,stow=1,fist=-1,palm=-.6,tail=-1,lift=1.2,l={.5,.85,1.9,.7},r={.5,.85,-1.9,.7},fl={6,1.6,-.4,2},fr={-6,1.8}},1.8,0},{.34,{hip=-3.6,fore=-1.4,lean=.3,nod=.1,brow=1,stow=1,fist=-.8,palm=-.4,tail=.6,l={-.8,.85,1.8,.6},r={-.8,.85,-1.8,.6},fl={2,1.6},fr={-6,1.8}}},{.62,{hip=-3,lean=.5,nod=.3,lid=1,stow=1,fist=-.6,palm=-.2,tail=-.6,l={-1,.8,1.6,.5},r={-1,.8,-1.6,.5}}},{.76,{hip=-6.4,fore=.4,lean=.9,nod=-.1,stow=.9,fist=-.4,turn=.2,r={-1.4,.98,-1.6,.2},l={-1.2,.8,1.5,.3},fl={4.6,1.6},fr={-3,1.8}}},{.86,{hip=-4,lean=.6,stow=.1,r={-1.2,.95,-1.5,.3}}},
        more=function(C,u,g) local k=g*ease((u-.34)/.06)*ease((.68-u)/.06) C[W.gaze]=C[W.gaze]+.5*k*sin(u*58) C[W.cock]=C[W.cock]+.3*k*sin(u*58+1.2) C[W.turn]=C[W.turn]-.1*k*sin(u*58) end},
      roar={{.2,{hip=-4,lean=.7,nod=.4,brow=1,heave=1.4,tail=-.6,r={-1,.8,-1.4,.4},tool={2.9,-.4,0},l={-1.2,.7,1.3,.5},fl={3.6,1.6},fr={-3.2,1.8}},0,0},{.36,{hip=.6,fore=.6,lean=-.22,nod=-.72,brow=.6,jaw=1,palm=-.7,tail=.9,lift=.9,heave=1,r={.45,.95,-2.3,.7},tool={1.95,-.7,2.2},slip=0,l={.3,.92,1.9,.6},fl={3.6,1.9},fr={-3.2,2}},1.8,0},{.8,{hip=.2,fore=1,lean=-.18,nod=-.64,brow=.7,jaw=1,palm=-.7,tail=-.9,lift=.9,heave=1,r={.4,.97,-2.35,.7},tool={1.85,-.76,2.2},slip=0,l={.25,.94,1.95,.6},fl={3.6,1.9},fr={-3.2,2}},0,0},
        more=function(C,u,g) local k=g*ease((u-.34)/.05)*ease((.88-u)/.1) C[W.cock]=C[W.cock]+.07*k*sin(u*90) C[W.jaw]=C[W.jaw]-.15*k*(1+sin(u*90)) end},
      flinch={{.16,{hip=-2.4,fore=-2.4,lean=-.02,turn=.35,side=.08,nod=-.45,cock=.2,lid=1,jaw=.7,tail=1,lift=.8,palm=-.6,r={-1,.85,-1.8,.4},tool={3.1,-.7,0},l={.2,.75,1.6,.7},fl={1,1.4,-.2,1},fr={-5,1.6}},0,0},{.55,{hip=-3,fore=-.6,lean=.5,nod=.25,brow=1,tail=-.6}}},
      -- One ear turns to a sound. He keeps still, then the other ear turns.
      listen={{.12,{nod=-.16,gaze=.3,cock=-.2,ear=1,tail=.2},0,0},{.26,{nod=-.16,gaze=.32,cock=-.22,ear=.2,tail=.2}},{.34,{nod=-.16,gaze=.34,cock=-.22,ear=1.1,tail=.2},0,0},{.44,{nod=-.16,gaze=.34,cock=-.2,ear=1.1,tail=.2},0,0},{.58,{nod=-.16,gaze=-.34,cock=.2,ear=-1,tail=-.1},0,0},{.7,{nod=-.16,gaze=-.36,cock=.22,ear=-.2,tail=-.1}},{.78,{nod=-.16,gaze=-.36,cock=.22,ear=-1.1,tail=-.1},0,0},{.88,{nod=-.16,gaze=-.34,cock=.2,ear=-1.1,tail=-.1},0,0}},
      -- The nose goes up and takes the air with small jerks, to the left and to the right.
      sniff={{.16,{hip=-1.2,lean=.2,nod=-.42,gaze=.4,ear=.4},0,0},{.4,{hip=-1.2,lean=.2,nod=-.42,gaze=.35,ear=.4},0,0},{.5,{hip=-1.2,lean=.2,nod=-.42,gaze=-.35,ear=-.4},0,0},{.7,{hip=-1.2,lean=.2,nod=-.4,gaze=-.4,ear=-.4},0,0},{.82,{hip=-2,lean=.4,nod=.2,brow=.6,tail=.8}},
        more=function(C,u,g) local k=g*ease((u-.1)/.05)*ease((.74-u)/.05) C[W.nod]=C[W.nod]-.09*k*abs(sin(u*42)) C[W.heave]=C[W.heave]+.6*k*abs(sin(u*42)) end},
      -- He lifts the axe, weighs it in his hand, and turns the blades to the light.
      heft={{.2,{hip=-1.3,lean=.1,turn=-.15,nod=-.02,gaze=-.45,r={-.4,.72,-1.75,.6},tool={1.75,-.5,0},slip=-1,tail=.5},0,0},{.4,{hip=-1.3,lean=.1,turn=-.15,nod=-.04,gaze=-.45,r={-.36,.72,-1.75,.6},tool={1.7,-.5,1.6},slip=-1,tail=-.4},0,0},{.5,{hip=-1,lean=.08,turn=-.15,nod=-.1,gaze=-.45,r={-.1,.74,-1.75,.6},tool={1.66,-.5,1.6},slip=-1}},{.6,{hip=-1.6,lean=.14,turn=-.15,nod=.04,gaze=-.45,r={-.5,.72,-1.75,.6},tool={1.76,-.5,2.4},slip=-1,tail=.6},0,0},{.8,{hip=-1.3,lean=.1,turn=-.12,nod=-.02,gaze=-.4,r={-.4,.72,-1.75,.6},tool={1.72,-.5,3.14159},slip=-1},0,0},{1,{tool={3.46,-.42,3.14159}},0,0}},
      snort={{.16,{nod=-.14,heave=1.4,tail=.7,lift=.3},0,0},{.3,{hip=-2.2,lean=.46,nod=.24,brow=1,tail=-.8,lift=.5}},{.42,{hip=-1.8,lean=.36,nod=0,heave=1,brow=.6,tail=.4}},{.56,{hip=-2.2,lean=.46,nod=.24,cock=.1,brow=1,tail=-.6,lift=.4}},{.75,{nod=.05,tail=.3}}},
      -- He stands for a moment, goes down on his knees, and falls on his side.
      fall={{0,{}},{.08,{hip=-1,fore=-2,lean=-.14,nod=-.6,jaw=1,brow=-1,palm=-.6,fist=-1,tail=.8,lift=.8,r={-.4,.9,-1.9,.6},l={.3,.85,1.7,.7},fl={2,1.4},fr={-4.6,1.8}}},{.2,{hip=-2.4,fore=.6,left=-1,lean=.3,nod=.2,cock=-.15,turn=.15,jaw=.5,brow=-1,palm=-.4,fist=-.8,tail=-.5,r={-1.1,.9,-1.7,.4},l={-.7,.6,.5,.5},fl={4,1.4},fr={-3,1.8}}},{.36,{hip=-7.2,fore=1.6,lean=.34,nod=.3,cock=.1,jaw=.4,brow=-1,palm=-.4,fist=-.8,tail=.4,r={-1.25,.95,-1.6,.3},l={-.9,.6,.5,.4},fl={-6,1.4,1.3},fr={-7,1.8,1.3}},2.2,0},{.42,{hip=-6.4,fore=1.4,lean=.24,nod=.2,cock=.1,jaw=.5,brow=-1,palm=-.4,fist=-.8,r={-1.2,.95,-1.6,.3},l={-.9,.6,.5,.4},fl={-6,1.4,1.3},fr={-7,1.8,1.3}}},{.56,{hip=-7,fore=1.2,lean=.2,nod=-.3,cock=-.1,jaw=.8,brow=-.6,lid=.2,palm=-.4,fist=-.8,tail=.3,r={-1.2,.95,-1.6,.3},l={-1.1,.8,1.2,.3},fl={-6,1.4,1.3},fr={-7,1.8,1.3}},0,0},{.74,{hip=-6.4,fore=1.6,lean=.36,nod=.2,cock=-.5,roll=1.42,py=2,pz=6.6,jaw=.4,lid=1,palm=-.2,fist=-.6,tail=-.6,r={-.25,.95,-.8,.2},l={-.7,.9,.5,.3},fl={-3,1.4,.9},fr={-4,1.8,1}},2.2,0},{.8,{hip=-6.4,fore=1.6,lean=.36,nod=.14,cock=-.7,roll=1.34,py=2,pz=7.2,jaw=.5,lid=1,palm=-.2,fist=-.6,tail=.2,r={-.2,.95,-.8,.2},l={-.8,.9,.4,.3},fl={-3,1.4,.9},fr={-4,1.8,1}}},{.88,{hip=-6.4,fore=1.6,lean=.36,nod=.2,cock=-.62,roll=1.44,py=2,pz=6.4,jaw=.3,lid=1,palm=-.2,fist=-.6,r={-.25,.95,-.75,.2},l={-.9,.92,.2,.2},fl={-3,1.4,.9},fr={-4,1.8,1}},0,0},{1,{hip=-6.4,fore=1.6,lean=.36,nod=.22,cock=-.62,roll=1.45,py=2,pz=6.3,jaw=.25,lid=1,palm=-.1,fist=-.6,r={-.25,.95,-.75,.2},l={-.95,.92,.2,.2},fl={-3,1.4,.9},fr={-4,1.8,1}},0,0}},
    }
  end
  M.minotaur=B.plan{acts={'flinch','roar','heavy','sweep','stomp','scrape','charge','gore','stuck','free','listen','sniff','heft','snort'},
    idle={{'listen',2.8},{'sniff',2.6},{'heft',3},{'snort',1.6}},held=.35,joins={free='stuck'},
    base=base,moves=moves,draw=draw,place=place,falls=2.3,anger=true,fine=true,gait={42,66,2.1},face=.24,
    measure=function(m,o) m.head,m.thigh2,m.shin2=1.14,6.2,6.6 return {step=1.12,armed=true,long=16,hip=16.8,sh=28,shin=7.2,arm=7,w=1.4} end}
end
