-- Surtar, the First Fire: a giant of black stone with fire between the plates. He is the largest figure of the game.
local P={}
local sin,cos,atan,asin,pi,max,min,abs,sqrt,floor=math.sin,math.cos,math.atan,math.asin,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor
local TAU=2*pi

function P.models(M,kit)
  local Rig,Wings,Poses,Fire,ROOT,curve,keys=kit.Rig,require 'wings',require 'poses',require 'more.firstflame.fire',kit.ROOT,kit.curve,kit.keys
  local ease,bump,mix,place,reach,strike,swing=Poses.ease,Poses.bump,Poses.mix,Poses.place,Poses.reach,Poses.strike,Poses.swing
  local limb,ball,egg,tri,quad,dot,bond,streak=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond,Rig.streak
  local joint,spot,aim,stretch,N,Z=Rig.joint,Rig.spot,Rig.aim,Rig.stretch,Rig.N,Rig.Z
  local tongue,lick,dim=Fire.tongue,Fire.lick,Wings.dim
  local Body=require 'more.firstflame.body'
  local foot=Body.foot

  -- The nodes. The left part of a pair comes first. LIVE holds the fire below the plates, on the same joints as the stone.
  local HIPS,WAIST,CHEST,NECK,HEAD,JAW,EYES,MAW,HEART=1,2,3,4,5,6,7,8,9
  local THIGH,SHIN,FOOT,UPPER,LOWER,HAND,FINGER=10,12,14,16,18,20,22
  local LIVE,PLATE,SWORD,EDGE,BURN,CHAIN,BIND=24,34,50,51,52,60,67
  local CROWN,BEARD,MANE,PALM,CLOTH,SPARK,SMOKE,GLOW,TRAIL,WING,TIPS,SEAM,LAST=73,83,93,105,107,109,111,119,120,126,154,155,156
  local SMOKES,MANES,CROWNS,BEARDS,BURNS,LINKS=8,6,5,5,4,6
  local UP,LOW,ARM,FORE=9.4,9,9.2,9              -- The bones of a leg and of an arm.
  local HIGH,WIDE=19,5.4                         -- The height of the hips, and the way from the middle of the body to a foot.
  local LINK,TIP,GRIP=Fire.LINK,Fire.TIP,Fire.GRIP
  -- The heavy steps. x is the place of the foot ahead of the hips, z its height, and p its angle with the toe down.
  -- While a foot stands, it moves back at the speed of the ground. One stride covers 33 units in a walk and 50 in a run.
  local steps={
    [0]={x=keys{9.9,6.6,3.3,0,-3.3,-6.6,-9.7,-8.4,1.4,11},z=keys{0,0,0,0,0,.05,.5,3.4,5.2,2.6},p=keys{-.12,0,0,0,.04,.18,.52,.8,.3,-.16}},
    {x=keys{8.8,3.8,-1.2,-6.2,-11.2,-13,-7,2.6,10.4,12.4},z=keys{0,0,0,.05,.8,4.8,7.6,6.8,4.4,1.8},p=keys{-.1,0,.05,.25,.7,1.15,1.1,.6,.1,-.15}}}

  -- The plates that break. Each row has the node of the body, the level from 1 to 3 at which the plate breaks, and the way in which it flies.
  local plates={
    {CHEST,1,-3,6,2},{CHEST,2,6,-5,4},{CHEST,3,6,5,4},
    {WAIST,1,5,3,-1},{WAIST,2,5,-3,0},{WAIST,3,-5,0,2},
    {UPPER+1,1,0,-7,6},{UPPER,2,0,7,6},{UPPER+1,2,2,-6,1},{UPPER,3,2,6,1},
    {LOWER+1,3,3,-5,1},{LOWER,2,3,5,1},{THIGH+1,1,4,-4,2},{THIGH,3,4,4,2},{SHIN+1,2,4,-3,3},{SHIN,1,4,3,3}}
  -- The joints of the fire below the plates, with their height for the wave that runs up through the body.
  local lives={HIPS,CHEST,THIGH,THIGH+1,SHIN,SHIN+1,UPPER,UPPER+1,LOWER,LOWER+1}

  -- The options of a look. The colours have good values without them.
  --   c, plate, edge            The black stone, the lighter plates, and the metal of the rims.
  --   horn, tip                 The horns and their glowing ends.
  --   fire, fire2, fire3, hot   The fire from the outside to the inside.
  --   wings, ember, wingBone    The skin of the wings near the arm, the skin that glows at the edge, and the bones.
  --   smoke                     The smoke that falls from the shoulders.
  --   k, wingSpan               The size of the body and of the wings.
  local function wingShapes(s,o,m)
    local skin,ember,bone=o.wings,o.ember,o.wingBone
    local thin=Rig.SHEEN
    local F=m.f
    local J,T,E=2-1,2+F-1,2+2*F-1
    for i=0,1 do
      local d,n=1-2*i,m.n+i*m.step
      local function at(j) return {0,0,0,n+j} end
      bond(s,m.at,m.x,d*m.y,m.z,n,0,0,0,2.3,1.6,bone) bond(s,n,0,0,0,n+1,0,0,0,1.6,1.2,bone)
      bond(s,n+1,0,0,0,n+1,1.8,d*.5,4.8,1.1,.12,o.horn)
      for j=1,F do
        local r=1.02-.06*j
        bond(s,n+1,0,0,0,n+J+j,0,0,0,r,r*.8,bone) bond(s,n+J+j,0,0,0,n+T+j,0,0,0,r*.8,.2,o.fire,true)
      end
      local function sheet(c,first,a,b,e) if not first then s.n=s.n-1 end tri(s,a,b,e,c,-.3,thin) end
      for j=1,F do
        local c=j%2==0 and skin or dim(skin,1.3)
        local h=j%2==0 and ember or dim(ember,.82)
        local edge=at(E+j)
        sheet(h,true,edge,at(T+j),at(J+j)) sheet(c,true,edge,at(J+j),at(1))
        if j<F then
          if j~=2+i then sheet(c,false,edge,at(1),at(J+j+1)) end
          sheet(h,true,edge,at(J+j+1),at(T+j+1))
        else
          sheet(c,false,edge,at(1),at(0)) sheet(c,false,edge,at(0),{m.hx,d*m.hy,m.hz,m.hip})
          sheet(c,false,{m.hx,d*m.hy,m.hz,m.hip},at(0),{m.x,d*m.y,m.z,m.at})
        end
      end
      tri(s,{m.x,d*m.y,m.z,m.at},at(0),at(1),dim(skin,.8),-.3,thin)
    end
  end
  -- The node of a plate that comes in a pair. The right one is first here. i is 0 for the left side.
  local function pair(a,i) return PLATE+a+1-i end
  local function build(s,o)
    local m=s.m
    local c,plate,edge,horn,tip=o.c,o.plate,o.edge,o.horn,o.tip
    local fire,fire2,fire3,hot=o.fire,o.fire2,o.fire3,o.hot
    m.size,m.stride,m.tread,m.leg=o.k or 1,{33,50,30,48,1.7},WIDE,1
    m.anger,m.falls,m.held,m.flap,m.rate=true,6,.6,.95,30
    m.mouth={HEAD,5,0,-2.6}
    m.lamps={{EDGE,.5,0,0,34},{CHEST,2,0,3,44},{HEAD,0,0,8,24}}
    s.fine,s.stride=true,m.stride
    -- The fire below the plates and the dark stone of the limbs.
    s.node=LIVE egg(s,-.2,0,0,4.2,5.4,4,fire,true)
    bond(s,LIVE,0,0,1,LIVE+1,0,0,-3.4,4.1,4.7,fire2,true)
    s.node=LIVE+1 egg(s,0,0,0,5.1,8.2,5.8,fire2,true)
    bond(s,LIVE+1,.6,0,3.6,HEAD,-1.4,0,-.8,3.4,2.6,fire,true)
    for i=0,1 do
      local d=1-2*i
      s.node=THIGH+i limb(s,0,0,.7,UP,0,.4,3.6,2.5,c)
      s.node=LIVE+2+i limb(s,0,0,0,UP,0,0,3.2,2.75,fire,true)
      s.node=SHIN+i limb(s,.8,0,-.7,LOW,0,-.4,2.6,2,c)
      s.node=LIVE+4+i limb(s,0,0,0,LOW,0,0,2.6,1.9,fire,true)
      s.node=UPPER+i limb(s,0,d*.4,.5,ARM,d*.4,.4,3,2.1,c)
      s.node=LIVE+6+i limb(s,0,0,0,ARM,0,0,2.7,2.35,fire,true)
      s.node=LOWER+i limb(s,.8,d*.5,-.4,FORE,d*.3,-.3,2.3,2.1,c)
      s.node=LIVE+8+i limb(s,0,0,0,FORE,0,0,2.35,2.05,fire,true)
    end
    -- The heart: a crack of hot fire over the chest.
    s.node=HEART limb(s,5.2,-1.3,3.6,5.9,.4,.2,.2,.62,hot,true) limb(s,5.9,.4,.2,4.8,-.5,-4.4,.62,.24,fire3,true)
    -- Chest and back. The plates of the levels 1 to 3 come first, then those that stay. A crack in a plate glows.
    local function crack(x,y,z,a,b,c,r) limb(s,x,y,z,a,b,c,r or .16,.5,fire2,true) end
    s.node=PLATE egg(s,1.6,5.9,-2.9,3,2.1,2.5,plate) egg(s,-3.4,-3.8,.6,2.2,3.2,4.6,plate)
    s.node=PLATE+1 egg(s,2.8,-4.7,1.7,3,3.6,3,plate) egg(s,-3.4,3.8,.6,2.2,3.2,4.6,plate)
    s.node=PLATE+2 egg(s,2.8,4.7,1.7,3,3.6,3,plate) egg(s,1.6,-5.9,-2.9,3,2.1,2.5,plate)
    s.node=CHEST
    for d=-1,1,2 do limb(s,-1.2,d*1.4,6,-.6,d*7.4,4.6,2.6,2.2,c) limb(s,2.6,d*7,-1.6,5,d*1.4,-1.5,.95,.6,c) end
    -- The belly: rows of small plates.
    s.node=PLATE+3 egg(s,3.1,2.3,3,1.8,1.7,1.3,plate) limb(s,3.3,-3.8,.1,3.9,-.4,-.3,1.15,1.2,plate)
    s.node=PLATE+4 egg(s,3.1,-2.3,3,1.8,1.7,1.3,plate) limb(s,3.3,3.8,.1,3.9,.4,-.3,1.15,1.2,plate)
    s.node=PLATE+5 egg(s,-3,0,2.6,2,2.6,3.6,plate)
    -- The belt with a gem of fire.
    s.node=HIPS egg(s,0,0,1.6,4.9,5.8,1.2,edge) egg(s,-.4,0,-1.4,4.4,5.2,3,c)
    s.node=LIVE egg(s,4.4,0,1.7,1.1,1.5,1.5,hot,true)
    -- In front hangs a wide apron of red scales, and behind hangs a plate. The first corner lies on the node that hides the apron.
    quad(s,{0,2.2,0,CLOTH},{4.6,4.4,1,HIPS},{4.6,-4.4,1,HIPS},{0,-2.2,0,CLOTH},o.ember,1.5) bond(s,HIPS,-2.8,0,.4,CLOTH+1,0,0,0,3,1.2,plate)
    for i=0,1 do local d=1-2*i s.node=pair(12,i) egg(s,3,d*.9,1.4,5,2.7,2.5,plate) s.node=LIVE+2+i crack(3,d*1.6,4,7.6,d*.2,3.4) end
    -- The shoulders: a dome over a second plate, with two horns.
    for i=0,1 do
      local d=1-2*i
      s.node=pair(6,i)
      egg(s,-.4,d*.4,1.8,4.1,3.9,3.1,plate) egg(s,.3,d*1.9,-1.2,3.4,3.1,1.9,c)
      limb(s,-.6,d*1.8,3.4,-2.2,d*5.8,9.6,2,.2,horn) limb(s,-.2,d*3.4,1.4,-.8,d*7.8,4.4,1.6,.2,horn)
      s.node=SEAM+i crack(3.2,-d*1.2,2.6,2,d*2.2,3.8)
      s.node=pair(8,i) egg(s,5.4,d*.6,.3,3,2.2,2.5,plate)
      s.node=pair(10,i) limb(s,1.6,0,-.7,7,0,-.3,3,2.2,plate) limb(s,.6,0,-1.6,-4,0,-4,1.5,.2,horn)
      s.node=LOWER+i egg(s,8,0,0,1,2.6,2.6,edge)
      s.node=HAND+i egg(s,1.2,0,0,2.5,2.2,1.6,c) limb(s,.4,-d*1.4,0,3,-d*2.8,-1.6,1.05,.5,plate)
      s.node=FINGER+i for j=-1,1 do limb(s,0,j*1.4,0,3.6,j*1.6,-.8,1.05,.45,j==0 and c or plate) end
      -- Legs: the knee with a thorn, the greave, and a broad foot with three toes.
      s.node=pair(14,i) limb(s,1.6,0,-1.1,7.2,0,-.5,2.8,2.1,plate)
      s.node=SHIN+i egg(s,-.4,0,-1.5,2.4,2.2,1.8,plate) limb(s,-.8,0,-2.6,-4.2,0,-4.6,1.2,.2,horn)
      s.node=FOOT+i egg(s,.8,0,-.4,3.6,2.5,1.8,c) for j=-1,1 do limb(s,2.6,j*1.5,-1,5.4,j*2.1,-1.6,1.15,.5,plate) end
    end
    -- The head: a calm mask of pale stone with a straight nose and a closed mouth. The outer ends of the eyes are lower, because the
    -- camera looks from above and would make them angry.
    s.node=HEAD
    egg(s,-.8,0,1,4.1,3.8,4.2,c) egg(s,1.5,0,.3,2.9,2.7,3.9,o.face)
    limb(s,3.9,0,2.2,4.7,0,-.5,.6,.85,o.face) limb(s,4,-.9,-2.05,4,.9,-2.05,.42,.42,c)
    for d=-1,1,2 do
      s.node=HEAD
      limb(s,4.1,d*.8,2.3,2.8,d*3,1.5,.8,.7,o.face)
      -- The horns rise like a gate and bend to each other above the crown.
      limb(s,-.8,d*2.8,3,-1.4,d*7,5.2,2.4,2,horn) limb(s,-1.4,d*7,5.2,-1.8,d*9.6,10.6,2,1.65,dim(horn,1.16))
      limb(s,-1.8,d*9.6,10.6,-1,d*8.8,16.2,1.65,1.15,dim(horn,1.32)) limb(s,-1,d*8.8,16.2,.6,d*5,20,1,.1,dim(horn,1.32))
      s.node=TIPS limb(s,-1,d*8.8,16.2,.6,d*5,20,1.18,.2,tip,true)
      s.node=EYES limb(s,4.05,d*1.15,1.15,3.2,d*2.45,.45,.55,.38,hot,true)
    end
    s.node=JAW egg(s,1.8,0,-.8,2.7,2.4,1.3,o.face)
    s.node=MAW egg(s,0,0,0,2,1.6,1,hot,true)
    -- The crown, the beard and the mane of fire.
    for i=0,CROWNS-1 do tongue(s,CROWN+2*i,(i==0 or i>2) and fire or fire2,(i==0 or i>2) and fire2 or fire3) end
    for i=0,BEARDS-1 do tongue(s,BEARD+2*i,i<3 and fire2 or fire,i<3 and fire3 or nil,.9) end
    for i=0,MANES-1 do tongue(s,MANE+2*i,i%2==0 and fire or fire2,i%2==0 and fire2 or nil) end
    tongue(s,PALM,fire2,fire3)
    -- The sword. A spine of black iron runs through the fire.
    Fire.sword(s,SWORD,EDGE,EDGE,o)
    for i=0,BURNS-1 do tongue(s,BURN+2*i,i%2==0 and fire2 or fire) end
    for j=0,3 do streak(s,{0,0,0,TRAIL+j,14-3*j},{0,0,0,TRAIL+j+1,11-3*j},{0,0,0,TRAIL+5,5},j==0 and fire3 or j==1 and fire2 or fire) end
    -- The chain of fire in the left hand, and the one that binds the right arm.
    for i=0,LINKS-1 do Fire.link(s,CHAIN+i,i,o) end
    Fire.hook(s,CHAIN+LINKS,horn)
    for i=0,4 do s.node=BIND+i limb(s,-.4,0,0,LINK*2-.3,0,0,.8,.8,i%2==0 and fire2 or fire,true) end
    -- Smoke, the light on the ground and sparks.
    for i=0,SMOKES-1 do s.node=SMOKE+i Rig.mist(s,0,0,0,1,1,o.smoke) end
    s.node=GLOW Rig.pool(s,0,0,0,1,1,fire2)
    for i=0,1 do s.node=SPARK+i dot(s,0,0,0,i==1 and fire3 or fire2,1,3-i,3-i) end
    wingShapes(s,o,Wings.frame(s,o,{n=WING,fingers=4,at=CHEST,x=-3.6,y=3,z=2.6,hip=HIPS,hx=-3.4,hy=2.4,hz=2,k=1.7}))
  end
  -- Key poses. The hands are places from the shoulder, in axes that turn with the chest but do not lean with it.
  local normal={x=0,y=0,z=0,yaw=0,pitch=.02,roll=0,bend=.1,twist=0,tilt=0,np=.34,ny=0,hp=.12,hy=0,ht=0,jaw=0,eye=1,
    -- The right hand, its elbow to the side, and the blade: its turn to the left and its rise. rc closes the fingers.
    rx=5.4,ry=-3.6,rz=-14.6,re=.5,sa=-.3,se=-.56,rc=1,
    -- The left hand, its elbow and its fingers. grab moves it to the handle of the sword.
    lx=1.6,ly=3.6,lz=-15.6,le=.5,lc=.75,grab=0,
    -- The chain hangs at 0. whirl turns it in a circle, and cast makes it straight, with cl as its length and ce as its rise.
    -- wide turns the straight chain to the left. bind is 1 while chains hold both arms.
    whirl=0,cast=0,ce=0,cl=1,wide=0,bind=0,
    -- The feet: the place ahead, the height, the angle with the toe down, and the width of the stance.
    a0=2.6,a1=-2.2,h0=0,h1=0,t0=0,t1=0,b=0,
    -- The wings, the size of the flames, the heat of the body, the smoke, and the flame in the left hand.
    wo=.06,wr=0,wl=0,wa=0,wc=0,wt=.06,fire=1,heat=1,smoke=1,palm=0,
    -- blade is the size of the sword, and lift is how far it may go into the ground.
    blade=1,sunk=0}
  local pose,to,start=Poses.poser(normal)
  local blow=Body.blow(to)
  local READY=pose{z=-1.2,pitch=.05,bend=.16,np=.4,hp=.06,rx=1.6,ry=-8.6,rz=-6,sa=.35,se=1.05,lx=6.4,ly=5.4,lz=-9,lc=.9,a0=4.6,a1=-4.2,b=1.4,wo=.6,wr=.42,wl=.34,wa=.1,wt=.3,fire=1.25,heat=1.15}
  local AIR=pose{pitch=.3,bend=.1,np=.7,hp=.05,rx=.6,ry=-7,rz=-11.6,sa=-.5,se=-.3,lx=1.6,ly=6.6,lz=-12.6,a0=-4.6,a1=-8.4,h0=3,h1=5.4,t0=1.1,t1=1.25,b=-.8,wo=1,wr=.2,wl=.1,fire=1.3}
  -- The rise, the blow and the way back of each movement with a blow.
  local acts={
    cut={
      pose{x=-1.6,z=.8,pitch=-.06,bend=.04,twist=-.62,roll=.03,np=.3,ny=.5,hp=.05,jaw=.3,rx=-3,ry=-6.6,rz=10,sa=-.3,se=2.3,lx=9.4,ly=2,lz=-4,lc=.4,a0=5,a1=-4.6,b=1.2,wo=.8,wr=.6,wl=.46,wa=.1,fire=1.4},
      pose{x=3.6,z=-3,pitch=.14,bend=.3,twist=.52,np=.46,ny=-.34,hp=.05,jaw=.6,rx=12.4,ry=5.4,rz=-9.6,sa=.45,se=-.4,lx=-4,ly=7,lz=-10,a0=7.4,a1=-6.4,b=1.4,wo=.9,wr=.3,wl=.4,wa=-.3,wt=.2,fire=1.6,heat=1.2},
      pose{x=2.4,z=-2.2,pitch=.1,bend=.24,twist=.52,np=.42,ny=-.28,hp=.05,jaw=.2,rx=6.4,ry=8,rz=-12,sa=1.15,se=-.42,lx=-2,ly=7,lz=-10,a0=6.4,a1=-5.4,b=1.4,wo=.7,wr=.3,wl=.25,wa=-.1,wt=.3,fire=1.3}},
    -- The sword comes down from above the horns in both hands and breaks the ground.
    heavy={
      pose{x=-2.6,z=1.8,pitch=-.16,bend=-.12,np=.05,hp=-.05,jaw=.5,rx=-1.6,ry=7,rz=15,re=1,sa=0,se=2.3,le=1,grab=1,lc=1.2,a0=3.6,a1=-5.4,b=1.2,wo=1,wr=.48,wl=.3,wa=.15,fire=1.9,heat=1.35},
      pose{x=3.2,z=-6,pitch=.3,bend=.5,np=.62,hp=.05,jaw=.9,rx=7.6,ry=7.6,rz=-10.4,re=1,sa=0,se=-.42,le=1,grab=1,lc=1.2,a0=8.6,a1=-8,t1=.35,b=1.8,wo=1,wr=.4,wl=.6,wa=-.5,wt=.1,fire=2.1,heat=1.7,sunk=5},
      pose{x=2.2,z=-5,pitch=.24,bend=.42,np=.5,hp=.05,jaw=.3,rx=7,ry=7.2,rz=-10.6,re=1,sa=0,se=-.46,le=1,grab=1,lc=1.2,a0=7.6,a1=-6.8,t1=.2,b=1.8,wo=.8,wr=.3,wl=.3,wa=-.25,wt=.25,fire=1.4,heat=1.25,sunk=4}},
    -- A wide arc from the right to the left.
    sweep={
      pose{x=-1.4,z=-3.4,yaw=-.42,pitch=.04,bend=.14,twist=-.85,np=.3,ny=.85,hp=.05,jaw=.3,rx=-4,ry=-12,rz=-4,sa=-1.4,se=.14,lx=9.6,ly=-1,lz=-6,lc=.5,a0=5.4,a1=-5.4,b=2.8,wo=.75,wr=.35,wl=.25,wa=-.1,fire=1.4},
      pose{x=2,z=-3.8,yaw=.1,pitch=.12,bend=.24,twist=.3,np=.42,ny=-.2,hp=.05,jaw=.8,rx=15.4,ry=1.6,rz=-8,sa=-.05,se=-.1,lx=-3,ly=9,lz=-8,a0=5.8,a1=-5.4,b=2.8,wo=.85,wr=.2,wl=0,wa=.5,fire=1.8,heat=1.3},
      pose{x=1.4,z=-3.2,yaw=.28,pitch=.08,bend=.2,twist=.66,np=.38,ny=-.55,hp=.05,jaw=.3,rx=5,ry=12,rz=-6.4,sa=.95,se=-.05,lx=-5,ly=8,lz=-9,a0=5.4,a1=-5.4,b=2.8,wo=.6,wr=.2,wl=.1,wa=.2,fire=1.4}},
    -- The sword flies out of his hand.
    throw={
      pose{x=-3,z=-1.4,yaw=-.3,pitch=-.14,bend=-.04,twist=-.85,roll=.04,np=.1,ny=.9,hp=.05,jaw=.3,rx=-7,ry=-7.4,rz=10.6,re=.8,sa=.3,se=.5,lx=13.4,ly=-1,lz=2,lc=.1,a0=6,a1=-6.4,b=1.6,wo=.95,wr=.6,wl=.5,wa=.3,fire=1.6,heat=1.2},
      pose{x=4.4,z=-3.4,yaw=.2,pitch=.26,bend=.34,twist=.75,np=.5,ny=-.7,hp=0,jaw=.8,rx=16,ry=4,rz=-1.4,re=.4,rc=0,sa=-.3,se=-.1,lx=-8,ly=7,lz=-4,lc=.6,a0=8.6,a1=-8.4,t1=.8,b=1.4,wo=.9,wr=.25,wl=.3,wa=-.4,wt=.3,fire=1.8,heat=1.4},
      pose{x=2.6,z=-2.4,yaw=.1,pitch=.16,bend=.22,twist=.4,np=.4,ny=-.4,hp=.05,rx=13,ry=2,rz=-7,re=.5,rc=.2,sa=-.3,se=-.3,lx=-4,ly=7,lz=-9,a0=6.6,a1=-5.6,b=1.4,wo=.7,wr=.3,wl=.25,wa=-.1,wt=.3,fire=1.3}},
    -- The open hand waits for the sword, takes it out of the air, and the weight turns his body.
    call={
      pose{x=1.6,z=-.8,pitch=-.04,bend=-.02,twist=.45,np=.1,ny=-.4,hp=0,jaw=.2,rx=15.4,ry=-3,rz=5.4,re=.4,rc=-.15,sa=.2,se=1.3,lx=-3,ly=7.4,lz=-8,lc=1,a0=5.6,a1=-5,b=1.4,wo=.75,wr=.5,wl=.4,wa=.2,fire=1.5,heat=1.3},
      pose{x=-2.8,z=-1.6,yaw=-.2,pitch=-.12,bend=.04,twist=-.6,np=.2,ny=.6,hp=.05,jaw=.5,rx=2,ry=-9.6,rz=6.6,re=.7,sa=-.6,se=1.7,lx=8,ly=6,lz=-2,lc=.2,a0=4.6,a1=-7,b=1.8,wo=1,wr=.6,wl=.5,wa=0,fire=2.2,heat=1.7},
      pose{x=-1,z=-1.4,pitch=0,bend=.1,twist=-.3,np=.3,ny=.25,hp=.05,rx=2,ry=-9,rz=0,sa=.1,se=1.35,lx=6.4,ly=6,lz=-7,a0=4.6,a1=-5,b=1.5,wo=.75,wr=.45,wl=.35,wa=.1,fire=1.5,heat=1.3}},
    -- The chain turns above his head and flies along a line. Then the whole body pulls it back.
    lash={
      pose{x=-2.2,z=-.6,yaw=.25,pitch=-.05,bend=.02,twist=.7,np=.25,ny=-.65,hp=.05,jaw=.2,rx=7.6,ry=-5.6,rz=-8,sa=-.4,se=.4,lx=-3,ly=6.6,lz=11,lc=1.1,whirl=1,a0=-4,a1=5,b=1.6,wo=.75,wr=.5,wl=.35,wa=.2,fire=1.4},
      pose{x=4.2,z=-2.8,yaw=-.2,pitch=.14,bend=.24,twist=-.55,np=.42,ny=.55,hp=.05,jaw=.6,rx=-5.6,ry=-7.4,rz=-8,sa=-1.5,se=.2,lx=16.4,ly=-1,lz=-1.4,lc=1.1,cast=1,cl=2,ce=-.18,a0=8,a1=-6.6,b=1.4,wo=.95,wr=.25,wl=.3,wa=-.2,wt=.3,fire=1.6,heat=1.3},
      pose{x=-3,z=-3.4,yaw=.2,pitch=-.12,bend=.1,twist=.55,np=.3,ny=-.6,hp=.05,rx=6.4,ry=-6.6,rz=-4,sa=-.6,se=.7,lx=-3,ly=5.6,lz=-6,lc=1.1,cast=1,cl=1,ce=-.1,a0=6.4,a1=-6,b=2.2,wo=.9,wr=.3,wl=.2,wa=.4,fire=1.4}},
    -- Both wings push forward.
    wing={
      pose{x=-2.8,z=-2.8,pitch=-.1,bend=0,np=.3,hp=.05,rx=-5,ry=-9,rz=-7,sa=-2.3,se=.05,lx=-5,ly=9,lz=-7,a0=-3,a1=4.8,b=1.7,wo=1,wr=.6,wl=.42,wa=-.6,fire=1.2},
      pose{x=4,z=-4,pitch=.24,bend=.4,np=.6,hp=0,jaw=.8,rx=1,ry=-13,rz=-3.6,sa=-1.3,se=.2,lx=1,ly=13,lz=-3.6,lc=.2,a0=7.6,a1=-6.6,t1=.3,b=1.7,wo=.95,wr=.08,wl=-.1,wa=1.05,wc=.4,fire=2,heat=1.5},
      pose{x=2.8,z=-3.2,pitch=.18,bend=.34,np=.5,hp=.05,jaw=.3,rx=1,ry=-11,rz=-7,sa=-1.2,se=.1,lx=1,ly=11,lz=-7,lc=.4,a0=6.6,a1=-5.6,b=1.7,wo=.7,wr=.16,wl=0,wa=.8,wc=.2,fire=1.4}},
    -- The right foot breaks the ground.
    stomp={
      pose{x=-1.8,y=1.9,z=1.6,pitch=-.08,roll=.1,bend=-.04,np=.3,hp=.1,rx=-2,ry=-11,rz=4,sa=-1.4,se=.9,lx=-1,ly=11.6,lz=3,lc=.9,a0=.4,a1=9.4,h1=13.6,t1=.3,b=.7,wo=.95,wr=.7,wl=.5,wa=.2,fire=1.5},
      pose{x=2.8,z=-5.4,pitch=.28,bend=.4,np=.6,hp=.1,jaw=.7,rx=3,ry=-10,rz=-12,sa=-1,se=-.12,lx=3,ly=10,lz=-12,lc=.9,a0=-5.4,a1=8.6,b=1.6,wo=1,wr=.15,wl=.35,wa=-.2,wt=.2,fire=2.1,heat=1.7},
      pose{x=1.8,z=-3.8,pitch=.2,bend=.32,np=.5,hp=.1,rx=3,ry=-9,rz=-12,sa=-1,se=-.16,lx=3,ly=9,lz=-12,a0=-4.4,a1=6.6,b=1.6,wo=.75,wr=.25,wl=.25,wa=0,wt=.3,fire=1.4,heat=1.3}},
    -- Fire comes out of the mouth.
    breath={
      pose{x=-2.6,z=.6,pitch=-.16,bend=-.14,np=-.1,hp=-.25,jaw=.2,rx=-3,ry=-10,rz=-6,sa=-1.2,se=.3,lx=-3,ly=10,lz=-6,lc=.3,a0=4.4,a1=-5.6,b=1.6,wo=.85,wr=.6,wl=.45,wa=.2,fire=1.4,heat=2.2},
      pose{x=2.8,z=-2.8,pitch=.18,bend=.3,np=.56,hp=.1,jaw=1.2,rx=-4,ry=-9.6,rz=-9,sa=-1.6,se=.2,lx=-4,ly=9.6,lz=-9,lc=.3,a0=7.6,a1=-6.6,b=1.8,wo=.85,wr=.35,wl=.2,wa=.3,fire=1.9,heat=1.5},
      pose{x=2.2,z=-2.6,pitch=.14,bend=.26,np=.5,hp=.1,jaw=.7,rx=-3,ry=-9,rz=-9,sa=-1.5,se=.1,lx=-3,ly=9,lz=-9,lc=.4,a0=6.6,a1=-5.6,b=1.8,wo=.7,wr=.35,wl=.2,wa=.3,fire=1.3}},
    -- The body falls out of the air behind the sword.
    dive={
      pose{x=-1,pitch=.1,bend=-.14,np=.35,hp=.1,jaw=.6,rx=-1.6,ry=7,rz=15,re=1,sa=0,se=2.3,le=1,grab=1,lc=1.2,a0=1,a1=-7.6,h0=6,h1=4,t0=.4,t1=1.3,wo=.7,wr=1,wl=.9,wa=-.3,fire=2,heat=1.5},
      pose{x=3.2,z=-7,pitch=.34,bend=.52,np=.7,hp=0,jaw=1,rx=7.6,ry=7.6,rz=-9.4,re=1,sa=0,se=-.42,le=1,grab=1,lc=1.2,a0=9,a1=-8.6,t1=.5,b=2.2,wo=1,wr=.55,wl=.75,wa=-.4,wt=.1,fire=2.3,heat=1.9,sunk=6},
      pose{x=2.2,z=-5.4,pitch=.28,bend=.44,np=.56,hp=.05,jaw=.3,rx=7,ry=7.2,rz=-10.2,re=1,sa=0,se=-.46,le=1,grab=1,lc=1.2,a0=7.6,a1=-7.2,t1=.3,b=2,wo=.8,wr=.35,wl=.35,wa=-.25,wt=.25,fire=1.5,heat=1.3,sunk=5}}}
  -- He bows over the fire in his chest, and then he opens like a gate.
  local GATHER=pose{x=-.6,z=-5,pitch=.18,bend=.5,np=.9,hp=.45,rx=8,ry=5,rz=-9,sa=1.2,se=.1,lx=8,ly=-4,lz=-7,lc=1.1,a0=3.8,a1=-3.8,b=1.8,wo=.5,wr=.1,wl=-.2,wa=.9,wc=.6,fire=.5,heat=.8}
  local PROUD=pose{x=.6,z=1.2,pitch=-.12,bend=-.16,np=-.05,hp=-.2,jaw=1.1,rx=-1.6,ry=-14,rz=3,sa=-1.2,se=.95,lx=-1.6,ly=14.6,lz=3,lc=.1,a0=4,a1=-4,b=2.8,wo=1,wr=.56,wl=.4,fire=2.3,heat=1.9}
  -- On one knee, with both hands on the sword, which stands in the ground.
  local KNEEL=pose{x=-1,z=-7.2,pitch=.05,bend=.24,np=.6,hp=.35,rx=11.4,ry=8.4,rz=-1.6,sa=0,se=-1.42,rc=1.1,lx=10,ly=0,lz=-7,lc=1.1,grab=1,a0=8,a1=-11.6,t1=1.25,b=.4,wo=.04,wr=-.12,wl=-.1,fire=.75,heat=.8,sunk=5}
  local SIT=pose{x=-3,z=-7.6,pitch=-.06,bend=.12,np=.5,hp=.34,eye=.35,rx=11.6,ry=-1.4,rz=-9.4,sa=1.35,se=.02,rc=1.1,lx=11.4,ly=2.6,lz=-9,lc=.6,le=.8,a0=8.4,a1=7.4,b=1,wo=.04,wr=-.06,wl=-.05,wt=0,fire=.42,heat=.55,smoke=.6}
  local LEAN=pose({x=2,z=-6.4,pitch=.4,bend=.42,np=.5,hp=.1,eye=1,rx=12,ry=-3,rz=-13.6,sa=.1,se=-.4,lx=8,ly=3,lz=-12.6,lc=.9,fire=.9,heat=.9,smoke=1},SIT)
  local CROUCH=pose{x=-1,z=-6.4,pitch=.28,bend=.42,np=.4,hp=-.05,rx=-5.4,ry=-7,rz=-8,sa=-2.3,se=.2,lx=-5.4,ly=7,lz=-8,a0=4,a1=-4,b=1.8,wo=1,wr=.85,wl=.7,wa=-.1}
  local SPRING=pose{z=3.4,pitch=.06,bend=.04,np=.2,hp=-.1,jaw=.4,rx=2,ry=-8,rz=-13,sa=-.9,se=-.6,lx=2,ly=8,lz=-13,a0=-1.6,a1=-4.4,h0=1.4,h1=2,t0=.9,t1=1.1,wo=1,wr=-.5,wl=-.65,wa=.35,fire=1.6}
  local FLARE=pose{x=-1,pitch=-.28,bend=.04,np=.4,hp=.1,jaw=.3,rx=-2,ry=-12,rz=1,sa=-1.4,se=.6,lx=-2,ly=12,lz=1,a0=5.4,a1=3.4,h0=2,h1=3,t0=-.3,t1=-.3,b=1.2,wo=1,wr=.6,wl=.45,wa=.05,fire=1.6}
  local IMPACT=pose{x=1,z=-8.6,pitch=.36,bend=.5,np=.5,hp=-.1,jaw=.6,rx=-6.6,ry=-12,rz=0,sa=-1.9,se=.35,lx=7,ly=1,lz=-15.4,lc=1,a0=8.4,a1=-9,t1=.6,b=2.2,wo=1,wr=.35,wl=.2,wa=-.12,fire=2.3,heat=1.8}
  local HURT=pose{x=-2.4,z=-1,yaw=.14,pitch=-.12,roll=-.05,bend=.02,twist=.3,tilt=-.08,np=.15,ny=.25,hp=.05,hy=.35,ht=.18,jaw=.4,rx=3,ry=-9,rz=-8,sa=-.8,se=0,lx=8,ly=-3,lz=0,lc=.2,a0=2.2,a1=-6.6,b=1.2,wo=.7,wr=.45,wl=.1,wa=.1,fire=.55,heat=1.7}
  -- Chains pull both arms to the sides. He leans into them.
  local BOUND=pose{x=2.4,z=-4,pitch=.24,bend=.24,np=.5,hp=.15,jaw=.5,rx=-3,ry=-14.6,rz=-1,re=.4,rc=1.2,lx=-3,ly=14.6,lz=-1,le=.4,lc=1.2,bind=1,a0=6.4,a1=-7,t1=.4,b=2.4,wo=.62,wr=.35,wl=.1,wa=.1,wt=.3,fire=1.35,heat=1.4,blade=0}
  local MUSE=pose{z=-.4,bend=.14,np=.5,hp=.32,hy=.3,twist=-.12,lx=10.6,ly=1.4,lz=-5.6,le=.6,lc=.25,palm=1}
  -- The end: he looks at his hands, sinks on his knees and becomes cold stone.
  local HANDS=pose{x=.4,z=-2.4,pitch=.08,bend=.22,np=.62,hp=.42,eye=1,rx=11,ry=2.6,rz=-6.2,re=.7,rc=.3,lx=11,ly=-2.6,lz=-6.2,le=.7,lc=.3,a0=3.8,a1=-3.6,b=1.2,wo=.3,wr=.1,wl=-.2,fire=.7,heat=1,blade=0}
  local KNEES=pose({z=-8.6,pitch=.04,bend=.26,a0=-10.6,a1=-12,t0=1.3,t1=1.3,b=.4,wo=.4,wr=-.2,wl=-.5,wa=.15,fire=.35,heat=.8},HANDS)
  local COLD=pose({z=-9.4,pitch=.1,bend=.42,np=.95,hp=.6,eye=0,rx=8.4,ry=-1,rz=-13.6,rc=.7,lx=8.4,ly=1.6,lz=-14,lc=.7,wo=.62,wr=-.55,wl=-.85,wa=.3,fire=0,heat=0,smoke=.5},KNEES)
  -- One that dies in the air falls with open wings before he kneels.
  local TUMBLE=pose{x=-1,z=3,pitch=.7,bend=.1,np=.2,hp=-.1,jaw=.6,rx=2,ry=-13,rz=4,rc=.1,lx=0,ly=13,lz=5,lc=.1,a0=-7,a1=-12,h0=10,h1=13,t0=1.2,t1=1.5,wo=.7,wr=.9,wl=.8,wa=-.3,wt=-.3,fire=1.6,heat=1.4,blade=0}

  -- Set q to the pose of a figure. w, h and f are the weights of the blow. broken is the number of the broken levels, and empty tells
  -- that the sword is not in the hand.
  local function posture(q,s,p,w,h,f,broken,empty)
    local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
    local gait=p.pace*(1-fall)
    local slow=TAU*p.time*.25
    local anger,air=(p.anger or 0)*(1-fall),p.air or 0
    start(q)
    if anger>0 then
      to(q,READY,anger)
      local x,z=foot(0,normal.a0,READY.a0,anger) q.a0,q.h0=x,z
      x,z=foot(1,normal.a1,READY.a1,anger) q.a1,q.h1=x,z
      if gait>0 then q.wo=q.wo-.26*gait*p.run q.wl=q.wl+.12*gait*sin(2*TAU*p.step) q.wr=q.wr+.05*gait*sin(2*TAU*p.step+.8) end
    elseif gait>0 then q.wo=q.wo+gait*(.03+.16*p.run+.03*sin(2*TAU*p.step)) q.wl=q.wl+.08*gait*sin(2*TAU*p.step-.6) end
    if empty then q.blade,q.rc=0,.6 q.rx,q.ry,q.rz=mix(q.rx,1.6,1-anger),mix(q.ry,-3.6,1-anger),mix(q.rz,-15.6,1-anger) end
    -- Breath. The chest rises slowly, and the fire grows with it.
    q.bend=q.bend-.025*sin(slow*2) q.z=q.z+.28*sin(slow*2) q.rz=q.rz+.3*sin(slow*2-.6) q.lz=q.lz+.35*sin(slow*2-.6)
    q.wl=q.wl+.05*sin(slow*2-1) q.wr=q.wr+.03*sin(slow*2) q.heat=q.heat+.12*sin(slow*2-.4) q.hp=q.hp+.03*sin(slow*2-1.2)
    if gait>0 then
      -- He walks upright and slowly. The body comes down on each foot, and the shoulders turn against the hips.
      local a,run=TAU*p.step,p.run
      q.z=q.z-gait*(1+.6*run+(.9+.5*run)*cos(2*a-.7)) q.y=q.y+gait*1.3*sin(a)*(1-.4*run) q.roll=q.roll-gait*.045*sin(a)
      q.yaw=q.yaw-gait*.1*cos(a) q.twist=q.twist+gait*(.22+.1*run)*cos(a) q.pitch=q.pitch+gait*(.03+.2*run) q.bend=q.bend+gait*.08*run
      q.ny=q.ny-gait*.14*cos(a) q.np=q.np-gait*.04*run
      q.lx=q.lx-gait*4*cos(a-.4) q.lz=q.lz+gait*run*2.6
      -- The sword is low behind him, and its point draws a line on the ground.
      local g=gait*(1-anger)
      if not empty then
        q.sa,q.se=q.sa-g*.9,q.se+.06*g q.rx,q.ry,q.rz=q.rx-g*(5-1.4*cos(a-.4)),q.ry-g*2.6,q.rz-g*.6
        q.rx=q.rx+gait*anger*1.4*cos(a-.4)
      else q.rx=q.rx+gait*4*cos(a-.4) end
      q.fire=q.fire+gait*.25*run
    end
    if air>0 then
      -- The wings beat down open and come up half closed. Their outer parts follow later. The body goes up and down between them.
      to(q,AIR,air)
      if empty then q.blade=0 end
      local beat,flap=TAU*p.step,(1-(p.glide or 0))*(1-fall)
      local up,go=sin(beat),cos(beat)
      q.wo=mix(q.wo,1-.4*max(0,go)*flap,air)
      q.wr=mix(q.wr,.18+.56*up*flap+.05*sin(slow*2)*(1-flap),air)
      q.wl=mix(q.wl,.1+.68*sin(beat-.9)*flap,air)
      q.wa=mix(q.wa,(-.12*up-.3*min(0,go))*flap,air)
      q.z=q.z-2*sin(beat-.5)*air*flap q.pitch=q.pitch+(p.glide or 0)*.45*air q.np=q.np-(p.glide or 0)*.2*air
      q.h0=q.h0+.8*sin(beat-1.4)*air*flap q.roll=q.roll-.36*(p.bank or 0)*air
    end
    local still=1-k
    -- The blow without a movement is a cut from the right shoulder.
    if w+h+f>0 and still>0 then blow(q,acts.cut,w*still,h*still,f*still,1) q.rx=q.rx+30*w*h*still q.rz=q.rz+16*w*h*still if empty then q.blade=0 end end
    if k>0 then
      local set=acts[act]
      if set then
        if w+h+f<=0 and at>=1 then w,h,f=swing(u) end
        -- The rise does not stand still at its top. Before it, the body sinks a little.
        local hold=at<1 and ease(.3,.95,u/at) or 1
        blow(q,set,w*(.86+.14*hold),h,f,k)
        local c=w*h*k
        -- v goes from 0 at the blow to 1 at the end of the movement.
        local v=at<1 and max(0,(u-at)/(1-at)) or f>0 and 1-f or 0
        if act=='heavy' or act=='dive' then
          q.z=q.z-10*w*(1-w)*k q.rx=q.rx+36*c q.rz=q.rz+36*c q.ry=q.ry-6*c
        elseif act=='sweep' then q.rx=q.rx+22*c q.ry=q.ry-22*c
        elseif act=='throw' then
          -- The sword leaves the hand in the middle of the blow. When the rules do not take it away, a new one burns up in the hand.
          q.rx=q.rx+26*c q.rz=q.rz+14*c
          if h>.45 or f>0 then q.blade=empty and 0 or ease(.6,.95,v) elseif not empty then q.blade=1 end
          if f>0 then q.rc=max(q.rc,q.blade) end
        elseif act=='call' then
          -- The sword is in the hand from the blow on, also when the rules changed the state before or after it.
          q.blade=(h>.6 or f>0) and 1 or 0 q.rc=mix(q.rc,q.blade>0 and 1.1 or -.1,k)
          local tremble=sin(u*110)*w*k q.rz,q.rx=q.rz+.3*tremble,q.rx+.2*tremble
        elseif act=='lash' then
          -- The chain is long at the blow and stays tight for a moment. Then the whole body pulls it back.
          if f>0 then to(q,set[2],f*k*(1-ease(.16,.46,v))) end
          if h+f>0 then q.cl=mix(2.2,1,ease(.2,.66,v)) q.cast=q.cast*(1-ease(.6,.92,v)) end
        elseif act=='breath' then q.ny=q.ny+.16*sin(TAU*u*2.5)*(h+f)*k q.jaw=q.jaw+.1*sin(u*150)*(h+f)*k end
      elseif act=='roar' then
        -- The body closes, then it opens at the blow. The wings fill the hall, and the flames rise.
        local g,o=ease(0,.22,u),ease(.22,.36,u)
        if at<1 then g,o=ease(0,.5,u/at),ease(at-.06,at+.05,u) end
        local back=1-ease(.7,.97,u)
        to(q,GATHER,k*g*(1-o)) to(q,PROUD,k*o*back)
        local tremble=sin(u*95)*o*back*k
        q.jaw=q.jaw+.1*tremble q.hp=q.hp+.02*tremble q.wl=q.wl+.04*tremble q.rz=q.rz+.3*tremble q.lz=q.lz-.3*tremble q.hy=q.hy+.25*sin(TAU*u*1.5)*o*back*k
      elseif act=='rise2' then
        -- He goes down on one hand, and light comes out of all cracks. Then the plates break, and he stands up in his own fire.
        local g,o=ease(0,.3,u),ease(.44,.54,u)
        if at<1 then g,o=ease(0,.62,u/at),ease(at-.04,at+.04,u) end
        local back=1-ease(.78,.98,u)
        to(q,GATHER,k*g*(1-o)) to(q,PROUD,k*o*back)
        q.heat=q.heat+1.2*g*(1-o)*k+.5*o*back*k q.fire=q.fire+.7*bump(0,.1,.3,1,o*(1-back)+o*.3)*k
        local tremble=sin(u*130)*k*(g*(1-o)*.7+o*back*.4)
        q.x,q.rz,q.lz,q.wl=q.x+.4*tremble,q.rz+.5*tremble,q.lz-.5*tremble,q.wl+.05*tremble
      elseif act=='kneel' then
        -- A great body goes down and up slowly. The weight of the pose that stays is slow already, and it has u=1.
        if u<1 then k=k*ease(0,.2,u)*(1-ease(.76,1,u)) end
        to(q,KNEEL,k)
      elseif act=='sit' then
        if u<1 then k=k*ease(0,.3,u)*(1-ease(.76,1,u)) end
        to(q,SIT,k)
      elseif act=='stand' then
        -- The eyes light up, the head rises, he leans over his feet, and then the whole weight goes up. The wings open last.
        if u<.7 then k=1 end
        local a,b,c=ease(.12,.34,u),ease(.36,.68,u),bump(.66,.8,.88,1,u)
        to(q,SIT,k*(1-b)) to(q,LEAN,k*a*(1-b)) to(q,PROUD,k*c*.75)
        q.jaw=q.jaw*(1-.75*c) q.eye=mix(q.eye,.35+.65*ease(.02,.12,u),1-b)
        q.fire=q.fire*(.42+.58*ease(.05,.4,u)) q.hp=q.hp-.25*bump(.02,.12,.16,.3,u)
        local x,z=foot(0,SIT.a0,normal.a0,b) if b<1 and b>0 then q.a0,q.h0=x,z*1.3 x,z=foot(1,SIT.a1,normal.a1,b) q.a1,q.h1=x,z*1.3 end
      elseif act=='bound' then
        if u<1 then k=k*ease(0,.2,u)*(1-ease(.8,1,u)) end
        to(q,BOUND,k)
        -- He pulls with one arm and then with the other one, and the whole body follows.
        local g=(u<1 and TAU*u*3 or slow*4)
        local e=sin(g) e=e*(1.4-.4*e*e)*k
        q.twist,q.roll,q.y,q.hy=q.twist+.34*e,q.roll+.06*e,q.y+1.6*e,q.hy-.3*e
        q.rx,q.lx=q.rx+3.4*max(0,e),q.lx+3.4*max(0,-e) q.ry,q.ly=q.ry+2*max(0,e),q.ly-2*max(0,-e)
        q.pitch,q.x,q.jaw,q.heat=q.pitch+.07*abs(e),q.x+1.2*abs(e),q.jaw+.4*abs(e),q.heat+.4*abs(e)
        q.wr=q.wr+.12*sin(g*2)*k
      elseif act=='takeoff' then
        local a,b=bump(0,.3,.38,.52,u),bump(.36,.52,.82,1,u)
        to(q,CROUCH,a*k) to(q,SPRING,b*k)
      elseif act=='land' then
        local a,b=bump(0,.18,.34,.44,u),bump(.34,.46,.62,1,u)
        to(q,FLARE,a*k) to(q,IMPACT,b*k)
      elseif act=='flinch' then to(q,HURT,k*bump(0,.22,.4,1,u))
      elseif act=='look' then
        -- The head turns slowly from one side to the other one, and the eyes become narrow.
        local a=bump(0,.2,.4,.6,u)-bump(.46,.66,.8,1,u)
        q.ny=q.ny+.42*a*k q.hy=q.hy+.4*a*k q.twist=q.twist+.12*a*k q.hp=q.hp-.06*abs(a)*k q.eye=q.eye-.35*bump(.1,.2,.8,.9,u)*k
      elseif act=='muse' then
        -- A small flame burns in his open hand. He looks at it and closes the hand.
        local a=ease(0,.24,u)*(1-ease(.8,1,u))
        to(q,MUSE,a*k) q.palm=k*bump(.2,.36,.66,.74,u) q.lc=q.lc+1*ease(.66,.74,u)*a*k q.fire=q.fire-.15*a*k
      end
      if empty and act~='call' then q.blade=0 end
    end
    -- Each broken level lets more fire out.
    q.fire,q.heat=q.fire*(1+.13*broken),q.heat+.1*broken
    if fall>0 then
      -- The fire goes back into the body. He looks at his hands, sinks on his knees, and the stone becomes cold from the horns to the feet.
      local b=ease(.3,.46,fall)
      if air>0 then to(q,TUMBLE,ease(0,.06,fall)*(1-ease(.16,.3,fall))) end
      to(q,HANDS,ease(air>0 and .16 or 0,air>0 and .3 or .13,fall)) to(q,KNEES,b) to(q,COLD,ease(.58,.86,fall))
      if b>0 and b<1 then q.a0=mix(HANDS.a0,KNEES.a0,ease(0,.65,b)) q.a1=mix(HANDS.a1,KNEES.a1,ease(.35,1,b)) end
      q.z=q.z-.9*bump(.45,.47,.48,.55,fall)
      -- His fingers close and open one more time.
      local v=bump(.17,.22,.24,.3,fall) q.rc,q.lc=q.rc+.8*v,q.lc+.8*v
      local shiver=sin(fall*330)*bump(.5,.54,.6,.72,fall)*.25 q.x,q.ht=q.x+shiver,q.ht+.06*shiver
      q.heat=max(q.heat,1.3*bump(.02,.1,.4,.7,fall))
    end
  end

  -- Set the nodes of the body, of the right arm and of the sword.
  local function upper(q)
    joint(HIPS,ROOT,q.x,q.y,HIGH+q.z,q.yaw,q.pitch,q.roll)
    joint(WAIST,HIPS,.2,0,3.2,q.twist*.5,q.bend*.5,q.tilt*.5)
    joint(CHEST,WAIST,0,0,7,q.twist*.5,q.bend*.5,q.tilt*.5)
  end
  local function arm(i,q,x,y,z,e,cw,sw)
    local sx,sy,sz=place(CHEST,-.2,(1-2*i)*8.8,3.4)
    local hx,hy,hz=sx+cw*x-sw*y,sy+sw*x+cw*y,sz+z
    if i==0 and q.grab>0 then local a,b,c=place(SWORD,-3.6,0,0) hx,hy,hz=mix(hx,a,q.grab),mix(hy,b,q.grab),mix(hz,c,q.grab) end
    -- The elbow of an arm that crosses the body goes below the hand. Without this, it jumps when the hand passes the height of the chest.
    local cross=max(0,min(1,(2*i-1)*y*.2))*max(0,1-abs(z-2)*.1)
    e=(1-2*i)*e
    x,y,z=reach(UPPER+i,LOWER+i,sx,sy,sz,hx,hy,max(2.4,hz),ARM,FORE,-.8*cw-e*sw,-.8*sw+e*cw,-.35-1.8*cross)
    return x,y,z
  end
  local rise=0                                   -- The rise of the blade after the ground stopped it.
  local function armed(q)
    local yaw=q.yaw+q.twist
    local x,y,z=arm(1,q,q.rx,q.ry,q.rz,q.re,cos(yaw),sin(yaw))
    -- The point of the sword stays on the ground, or it goes in as far as the pose allows.
    local least=asin(max(-1,min(1,(.6-q.sunk-z)/TIP)))
    local e=q.se
    if e<least then e=least elseif e>pi-least then e=pi-least end
    rise=e
    Fire.hang(SWORD,x,y,z,yaw+q.sa,e)
    spot(EDGE,SWORD,GRIP,0,0) stretch(EDGE,(TIP-GRIP)*max(.01,q.blade),1,1)
    Z[SWORD]=min(1,q.blade*3)
  end

  local q,old,px,py,pz={},{},{},{},{}
  local tx,ty,tz=0,0,0                           -- The last place of the end of the sword.
  -- These numbers belong to one picture, and move sets them: the weight of the steps, the slow clock, the clock of a movement,
  -- how far the flames stay behind a blow, and their size.
  local gait,slow,u,late,size=0,0,0,0,0
  local function below(p)
    local on,round,run=1,0,p.run
    if (p.turn or 0)~=0 then on,round=cos(p.turn),sin(p.turn) end
    -- A turn on the spot takes short steps.
    if abs(round)>.9 then run=0 end
    for i=0,1 do
      local d,v=1-2*i,p.step+i*.5
      local x,y,z,a=i==0 and q.a0 or q.a1,d*(WIDE+q.b),i==0 and q.h0 or q.h1,i==0 and q.t0 or q.t1
      if gait>0 then
        local e=mix(curve(steps[0].x,v),curve(steps[1].x,v),run)
        x,y=mix(x,e*(on+round*d*.65),gait),y-round*e*.4*gait
        z=z+max(0,mix(curve(steps[0].z,v),curve(steps[1].z,v),run))*gait
        a=mix(a,mix(curve(steps[0].p,v),curve(steps[1].p,v),run),gait)
      end
      -- The toes stay above the ground while the heel goes up.
      if a>0 then z=max(z,4.4*sin(a)-.6*(1-cos(a))) end
      joint(FOOT+i,ROOT,x,y,z+2.1,q.yaw*.3+d*.16,a,0)
      local hx,hy,hz=place(FOOT+i,-1,0,.8)
      local sx,sy,sz=place(HIPS,.2,d*3.7,-.8)
      reach(THIGH+i,SHIN+i,sx,sy,sz,hx,hy,hz,UP,LOW,1,d*.3,-.1)
      x,y,z=place(HIPS,i==0 and 4.8 or -4.8,0,1.6)
      spot(CLOTH+i,ROOT,x+(i==0 and .6+gait*2*abs(sin(TAU*p.step)) or -.8-gait*(2.2+1.6*p.run)),y+.5*sin(slow*2+i),max(1.6,z-9.4+gait*(1+p.run)))
    end
    -- In the death the apron burns up from its lower edge to the belt.
    if p.fall>0 then
      local g=ease(.66,.86,p.fall)
      local x,y,z=place(HIPS,4.6,0,1)
      local a,b,c=place(CLOTH,0,0,0)
      spot(CLOTH,ROOT,mix(a,x,g),mix(b,y,g),mix(c,z,g)) Z[CLOTH]=g<1 and 1 or 0
    end
  end
  local function head()
    joint(NECK,CHEST,.8,0,4,q.ny,q.np-q.pitch-q.bend,0)
    joint(HEAD,NECK,0,0,5.4,q.hy,q.hp-q.np,q.ht)
    joint(JAW,HEAD,1.2,0,-2.7-.9*q.jaw,0,.1+q.jaw*.4,0)
    joint(MAW,HEAD,2.9,0,-2.1-.5*q.jaw,0,.1+q.jaw*.2,0) stretch(MAW,1,1,.2+.95*q.jaw)
    spot(EYES,HEAD,0,0,0) Z[EYES]=max(0,q.eye)*(1+.2*max(0,q.heat-1)) Z[MAW]=q.jaw>.04 and min(1,q.jaw*4) or 0
    spot(HEART,CHEST,0,0,0) Z[HEART]=min(1.9,q.heat)
  end
  -- The stone, the fire below it and the plates that break. cold goes from 0 to 1 in the death, from the horns to the feet.
  local function stone(p,broken)
    local fall=p.fall
    -- The plates of this level break in the movement rise2.
    local breaks,part=0,0
    if p.act=='rise2' then
      local at=p.at or 1
      breaks,part=broken,at<1 and max(0,(p.u-at)/(1-at)) or max(0,(p.u-.48)/.52)
    end
    -- In the death the stone cracks in two jerks. The plates move apart and stay so, and the fire looks out of all gaps one more time.
    local gap=.5*ease(.34,.355,fall)+.5*ease(.46,.475,fall)
    local crack=gap*(1-ease(.56,.7,fall))
    -- The highest parts become cold first.
    for i=1,10 do
      local n=lives[i]
      spot(LIVE+i-1,n,0,0,0)
      local high=i==2 and 1 or i==1 and .6 or i<5 and .45 or i<7 and .15 or i<9 and .85 or .7
      local cold=fall>0 and ease(.5+.3*(1-high),.62+.34*(1-high),fall) or 0
      local heat=.93+.05*broken+.11*(q.heat-1)+.035*sin(slow*4-high*5)
      Z[LIVE+i-1]=max(0,min(1.25,i<3 and 1+(heat-1)*.3+.12*crack or heat+.2*crack))*(1-cold)
    end
    -- The glowing ends of the horns become dark before everything else.
    spot(TIPS,HEAD,0,0,0) Z[TIPS]=1-ease(.44,.56,fall)
    for i,e in ipairs(plates) do
      local n,g,on=PLATE+i-1,e[2],1
      if breaks==g and part<1 then
        -- The plate flies away in a curve and turns.
        local v=part*1.6
        local a,b,c=e[3]*v*4,e[4]*v*4,e[5]*v*4-14*v*v
        joint(n,e[1],a,b,c,v*3*(i%2*2-1),v*4,v*2) on=part<=0 and 1 or 1-ease(.3,.62,part)
      else
        spot(n,e[1],.2*gap*e[3],.2*gap*e[4],.2*gap*e[5])
        if g<=broken then on=fall>0 and ease(.06+.04*(i%5),.2+.04*(i%5),fall) or 0 end
      end
      Z[n]=on*(1-.015*broken*(1-min(1,fall*6))+.06*ease(.4,.8,fall))
    end
    -- The shoulder plates follow the chest more than the arm.
    for i=0,1 do
      local n=pair(6,i)
      if not (breaks==plates[7-i+0][2] and part>0 and part<1) then
        local o,m=(UPPER+i)*12,CHEST*12
        local up=(N[m+2]*N[o]+N[m+6]*N[o+4]+N[m+10]*N[o+8])/max(1e-9,Rig.k*Rig.k)
        local z=Z[n]
        joint(n,CHEST,-.2,(1-2*i)*8.8,3.4+1.2*max(0,up),0,0,(1-2*i)*(.1+.55*max(-.4,up))) Z[n]=z
        spot(SEAM+i,n,0,0,0)
      end
      Z[SEAM+i]=Z[n]>.9 and Z[LIVE+6+i] or 0
    end
  end
  -- The flames of the blade burn up. In a blow they stay behind it.
  local function burn()
    local on=q.blade>.03
    Z[EDGE]=on and min(1,q.blade*2) or 0
    if not on then for i=0,BURNS*2-1 do Z[BURN+i]=0 end return end
    local back=N[EDGE*12+9]>0 and -1 or 1
    local yaw=q.yaw+q.twist+q.sa
    local bx,by,bz=cos(yaw)*cos(rise),sin(yaw)*cos(rise),sin(rise)
    local dx,dy,dz=0,0,0
    for i=0,BURNS-1 do
      local v=.14+.25*i
      local side=i%2==0 and 2 or 1.2
      -- The lower half of a flame follows the blade, and the upper half rises.
      local wx,wy,wz=bx*1.1-.3*gait,by*1.1,.8+bz
      if late>0 then
        local x,y,z=place(EDGE,v,0,0)
        dx,dy,dz=px[i]-x,py[i]-y,pz[i]-z
        local g=late*min(1,sqrt(dx*dx+dy*dy+dz*dz)*.2)
        wx,wy,wz=mix(wx,dx*.3,g),mix(wy,dy*.3,g),mix(wz,dz*.3,g)
      end
      lick(BURN+2*i,EDGE,v,0,back*side*(i%2==0 and 1 or -1),(9.4-.8*i)*min(1.6,.4+.6*q.fire)*min(1,q.blade*1.5)*(1+.5*late),1.35-.1*i,wx,wy,wz,wx*.5-.5*gait,wy*.5,wz+.35,slow*(9+i%3*2)+i*2.1+u*(4+i%2))
    end
  end
  -- The streak follows the arc of the sword around the shoulder.
  local function trail(on)
    if not on or q.blade<.5 then for j=0,3 do Z[TRAIL+j]=0 end return end
    local sx,sy,sz=place(CHEST,-.2,-8.8,3.4)
    local x,y,z=place(SWORD,TIP,0,0)
    local ax,ay,az,bx,by,bz=x-sx,y-sy,z-sz,tx-sx,ty-sy,tz-sz
    local la,lb=sqrt(ax*ax+ay*ay+az*az),sqrt(bx*bx+by*by+bz*bz)
    for j=0,4 do
      local v=j*.25
      local g,h=(1-v)/la,v/lb
      local vx,vy,vz=ax*g+bx*h,ay*g+by*h,az*g+bz*h
      local l=(la*(1-v)+lb*v)/max(.2,sqrt(vx*vx+vy*vy+vz*vz))
      spot(TRAIL+j,ROOT,sx+vx*l,sy+vy*l,max(.5,sz+vz*l))
    end
    spot(TRAIL+5,SWORD,2,0,0)
  end
  -- The places of the flames: a point on the node, the length, the width, the way of the lower half and of the upper half.
  local crown={{-.6,0,4.4,12,2.4,0},{-.5,2,4,9,1.9,.3},{-.5,-2,4,9,1.9,-.3},{-1,3.6,3,6.4,1.4,.55},{-1,-3.6,3,6.4,1.4,-.55}}
  local beard={{3.2,0,-1.6,7.6,1.7,0},{2.8,1.3,-1.3,6.6,1.4,.26},{2.8,-1.3,-1.3,6.6,1.4,-.26},{1,2.5,0,5.6,1.2,.5},{1,-2.5,0,5.6,1.2,-.5}}
  local mane={{HEAD,-3,0,2.4,9.4,2.1,-.7},{HEAD,-3.2,1.4,-.4,7.6,1.8,-1},{HEAD,-3.2,-1.4,-.4,7.6,1.8,-1},{CHEST,-4,.9,4.6,9.6,2.2,-1},{CHEST,-4.8,-.9,1.4,8.4,2,-1.1},{WAIST,-3.8,.3,2.4,7,1.7,-1.1}}
  local function flames(p)
    local cw,sw=cos(q.yaw+q.twist+q.ny+q.hy),sin(q.yaw+q.twist+q.ny+q.hy)
    -- A moving body leaves its flames behind.
    local back=-.7*gait*(1+p.run)-.7*(p.air or 0)*(.4+(p.glide or 0))
    local f=min(1.95,.3+.7*q.fire)
    local fall=p.fall
    -- In the death the crown goes out first, then the beard, and then the mane.
    local a,b,c=1-ease(.46,.6,fall),1-ease(.5,.64,fall),1-ease(.52,.68,fall)
    for i,e in ipairs(crown) do
      local g=size*(i==1 and 1 or .96)
      lick(CROWN+2*i-2,HEAD,e[1],e[2],e[3],e[4]*f*a,e[5]*min(1.25,g)*min(1,a*4),-.12*cw-e[6]*sw+back*.5,-.12*sw+e[6]*cw,1,-.2*cw+back,-.2*sw,1,slow*(11+i%3)+i*2.3+u*(5+i%3))
    end
    for i,e in ipairs(beard) do
      -- The beard falls over the chest, and its ends rise again.
      local out=.5+.3*q.jaw
      lick(BEARD+2*i-2,JAW,e[1],e[2],e[3],e[4]*(.55+.45*q.fire)*b,e[5]*min(1.2,size)*min(1,b*4),out*cw-e[6]*sw+back*.4,out*sw+e[6]*cw,-1,.35*cw-e[6]*sw+back,.35*sw+e[6]*cw,-.55,slow*(7+i%3)+i*1.7+u*(3+i%3))
    end
    for i,e in ipairs(mane) do
      lick(MANE+2*i-2,e[1],e[2],e[3],e[4],e[5]*f*c,e[6]*min(1.25,size)*min(1,c*4),e[7]*.8*cw+back,e[7]*.8*sw,.8,e[7]*.5*cw+back,e[7]*.5*sw,1,slow*(8+i%3)+i*1.9+u*(4+i%3))
    end
    if q.palm>.02 then lick(PALM,HAND,3,0,2.4,6.4*q.palm,1.5*q.palm,0,0,1,0,0,1,slow*10+u*9) else Z[PALM],Z[PALM+1]=0,0 end
    for i=0,1 do
      local v=p.time*.75+u*.32+i*.45
      v=v-floor(v)
      local x,y,z=place(CHEST,-4+i*1.5,0,8)
      spot(SPARK+i,ROOT,x-v*(5+16*gait)+1.6*sin(v*9+i),y+4*sin(v*7+i*2),z+6+24*v)
      Z[SPARK+i]=q.fire>.3 and v<.9 and 1 or 0
    end
  end
  -- Smoke falls from both shoulders, runs down behind the arms and fades above the ground.
  local function smoke(p)
    for i=0,SMOKES-1 do
      local d=i%2*2-1
      local v=p.time*.5+u*.16+i*.29
      v=v-floor(v)
      local x,y,z=place(CHEST,-2.4,d*(8+2.4*v),6)
      z=mix(z,4,v^1.35)
      spot(SMOKE+i,ROOT,x-3-5*v-(12*gait+10*(p.air or 0))*v,y+d*2.4*v+1.2*sin(v*6+i*2),z)
      local w=(3.2+4.4*v)*Rig.k
      Poses.puff(SMOKE+i,w*.8,0,w*1.15,.6*q.smoke*sin(pi*min(1,v*1.15+.08)))
    end
    -- His fire lights the ground.
    spot(GLOW,ROOT,q.x,q.y,.2)
    local r=15*(1+.05*sin(slow*6))
    stretch(GLOW,r,r,1) Z[GLOW]=.5*min(1.4,q.heat*size)*(1-(p.air or 0))
  end
  -- The chain hangs from the left hand. In a lash it turns above the head, flies along a line and comes back.
  -- vx,vy,vz is the way back to the last place of the hand. While he is bound, both chains go to a point of the ground beside him.
  local PEG=40
  local function links(at,vx,vy,vz)
    local x,y,z=place(HAND,1.6,0,0)
    local ring=u*3.2/max(.2,at)
    local long=LINK*q.cl
    local bx,by,bz=-6-x,PEG-y,1.4-z
    local way=sqrt(bx*bx+by*by+bz*bz)
    long=mix(long,(way-3)/LINKS,q.bind)
    for i=0,LINKS do
      local v=slow*4-i*.7
      local dx,dy,dz=-.05*i-.5*gait*(.3+i*.14)+.12*sin(v)*(1+gait)+vx*.05*i,.1*sin(v+1)+vy*.05*i,-1+vz*.05*i
      if q.whirl>0 then local g=ring-i*.24 dx,dy,dz=mix(dx,1.6*cos(g),q.whirl),mix(dy,1.6*sin(g),q.whirl),mix(dz,.25,q.whirl) end
      if q.cast>0 then dx,dy,dz=mix(dx,1,q.cast),mix(dy,.05*sin(v),q.cast),mix(dz,q.ce-(q.cl<1.6 and .1*(i-2.5) or 0),q.cast) end
      if q.bind>0 then dx,dy,dz=mix(dx,bx/way,q.bind),mix(dy,by/way,q.bind),mix(dz,bz/way,q.bind) end
      local l=1/sqrt(dx*dx+dy*dy+dz*dz)
      dx,dy,dz=dx*l,dy*l,dz*l
      -- A link on the ground lies flat.
      local least,len=1,long
      if i==LINKS then least,len=1.4,3 end
      if z+dz*len<least then
        dz=max(-1,min(1,(least-z)/len))
        l=sqrt(max(0,1-dz*dz)/max(1e-4,dx*dx+dy*dy))
        dx,dy=dx*l,dy*l
      end
      aim(CHAIN+i,ROOT,x,y,z,dx,dy,dz)
      x,y,z=x+dx*long,y+dy*long,z+dz*long
      if i<LINKS then stretch(CHAIN+i,long/LINK,1,1) Z[CHAIN+i]=min(1,max(0,q.fire*7-i)) end
    end
    -- The other chain comes only while he is bound.
    if q.bind>.02 then
      x,y,z=place(HAND+1,1.6,0,0)
      bx,by,bz=(-6-x)/5,(-PEG-y)/5,(1.4-z)/5
      way=sqrt(bx*bx+by*by+bz*bz)
      for i=0,4 do
        aim(BIND+i,ROOT,x+bx*i,y+by*i,z+bz*i,bx/way,by/way,bz/way)
        stretch(BIND+i,way/(LINK*2-.6),1,1) Z[BIND+i]=min(1,max(0,q.bind*6-i))
      end
    else for i=0,4 do Z[BIND+i]=0 end end
  end
  local function left(q) local yaw=q.yaw+q.twist return arm(0,q,q.lx,q.ly,q.lz,q.le,cos(yaw),sin(yaw)) end
  -- A picture is 508 pixels high, so the highest parts of the wings come down a little.
  local function near(z) return z>150 and 150+(z-150)*.22 or z<-150 and -150+(z+150)*.22 or z end
  local function closer()
    -- The sword is long, so its point needs the same change as the hand.
    for i=0,1 do
      local n,long=(SWORD+i)*12,i==0 and TIP or 1
      N[n+8]=(near(N[n+11]+N[n+8]*long)-near(N[n+11]))/long
    end
    Fire.closer(LAST,150,.22)
    for i=WING*12+7,(TIPS-1)*12+7,12 do if N[i]<-380 then N[i]=-380+(N[i]+380)*.3 end end
  end
  -- In the death the skin of the wings burns away from the ends to the arm, and black bones stay.
  local function ashes(fall,m)
    for i=0,1 do
      for j=1,m.f do
        local g=ease(.5+.05*j,.62+.05*j,fall-.03*i)
        local n=m.n+i*m.step
        Z[n+1+2*m.f+j]=g<.7 and Z[n+1+2*m.f+j] or 0
        local a,b=(n+1+m.f+j)*12,(n+1+j)*12
        for c=3,11,4 do N[a+c]=mix(N[a+c],N[b+c],g*.96) end
      end
    end
  end
  -- A wing that points up is higher than a picture. The part of v above a counts only g times.
  local function low(v,a,g) return v>a and a+(v-a)*g or v end
  local function move(s,p)
    local m=s.m
    local extra=p.extra or 0
    -- e.extra holds the broken levels from 0 to 3, and 4 more while the sword is away.
    local broken,empty=extra%4,extra%8>=4
    -- The body and its wings are high, so their depth goes to the camera. Move the figure back to the middle of the range.
    N[11]=N[11]-16*Rig.k
    local w,h,f=p.wind,p.hit,p.follow
    gait,slow=p.pace*(1-p.fall),TAU*p.time*.25
    -- A long movement needs more circles of its clock, or the flames look slow.
    u=TAU*(p.u or 0)*(p.act=='stand' and 3 or p.act=='rise2' and 2 or 1)
    if p.fall>0 then u=TAU*p.fall*4 end
    late=h>0 and 1 or max(0,(f-.7)/.3)
    local vx,vy,vz=0,0,0
    local phase=1
    if late>0 then
      local a,b,c
      a,b,c,phase=Poses.before(w,h,f,.38)
      posture(old,s,p,a,b,c,broken,empty)
      upper(old) armed(old)
      for i=0,BURNS-1 do px[i],py[i],pz[i]=place(EDGE,.14+.25*i,0,0) end
      tx,ty,tz=place(SWORD,TIP,0,0)
      vx,vy,vz=left(old)
    end
    posture(q,s,p,w,h,f,broken,empty)
    size=min(1.4,.35+.65*q.fire)*min(1,q.fire*4)
    s.fire=size
    upper(q) armed(q)
    local lx,ly,lz=left(q)
    for i=0,1 do
      joint(HAND+i,LOWER+i,FORE,0,0,0,i==0 and .15-.4*q.cast-.5*q.palm or .1,i==0 and q.palm*1.2 or 0)
      joint(FINGER+i,HAND+i,2.8,0,0,0,1.5*(i==0 and q.lc or q.rc),0)
    end
    head() below(p) stone(p,broken) trail(late>0 and phase<0) burn() flames(p) smoke(p)
    if late>0 then vx,vy,vz=(vx-lx)*late,(vy-ly)*late,(vz-lz)*late end
    links(p.at or 1,vx,vy,vz)
    -- The wings turn less than the chest, so none of them hides the body.
    local turn,tilt=.75*(q.yaw+q.twist)*q.wo,q.wt+.7*(q.pitch+q.bend)
    for i=0,1 do Wings.place(m.wing,i,q.wo-.02*i,low(q.wr,.3,.5),low(q.wl,.2,.55)+.03*i,q.wa+(1-2*i)*turn,q.wc,(p.air or 0)<.5,tilt) end
    if p.fall>0 then ashes(p.fall,m.wing) end
    closer()
  end
  M.surtar={build=build,move=move,acts={'flinch','roar','heavy','sweep','throw','call','lash','wing','stomp','breath','takeoff','land','dive','bound','kneel','rise2','sit','stand','look','muse'},
    idle={{'look',4},{'muse',4.4}},joins={stand='sit'}}
end

function P.motion(T) T.clocks.surtar=1.1 end

-- The times of the movements. The first number is the length in seconds, and the one after @ is the moment of the blow.
--   heavy 2@1      The sword breaks the ground along a line from 2 to 5.4 tiles ahead of him.
--   sweep 2@1      The sword goes from his right side to his left side, and its point is 5.3 tiles from him.
--   throw 2@1      The sword leaves the hand at the blow. Set e.extra to 4 more in that moment, or a new sword burns up in the hand.
--   call 2@1       The sword is back in the hand from the blow on. Take the 4 away in that moment.
--   lash 2@1       The chain of the left hand flies along a line of 8 tiles, and then it pulls until 1.5.
--   wing 2@1       Both wings push the air forward.
--   stomp 2@1      The right foot breaks the ground.
--   breath 2@1     The mouth is open until 1.7. The rules draw the fire that comes out of it.
--   dive 2@.8      The body falls from the air behind the sword, which reaches 5.8 tiles. The height e.air must reach 0 at the blow.
--   roar 2@.6      The wings open at .6 and stay open until 1.4.
--   rise2 3@1.4    The plates of the level e.extra break at the blow. Write the new e.extra together with the movement.
--   stand 4        He gets up from the throne. Hold sit before it.
--   takeoff 1.2, land 1.2, flinch .5
-- The holds are bound, kneel and sit. In bound, chains go to two points 40 units to each side of him.
-- e.extra is 0 to 3 for the levels of broken plates, and 4 more while the sword is away. A death takes 6 seconds.
function P.cast(add)
  add('surtar','surtar',{c=0x2c262e,plate=0x3f3740,edge=0x9a5a2c,horn=0x3a3036,tip=0xff8a2a,fire=0xec4a18,fire2=0xff8c24,fire3=0xffcf58,hot=0xfff0a8,
    wings=0x2e1e24,ember=0x9c2a14,wingBone=0x2c2228,smoke=0x4c4148,face=0x5c525a,k=2.5},300,230)
end
return P
