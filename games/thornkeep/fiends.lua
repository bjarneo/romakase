-- The bodies of the great daemons. more/daemons.lua loads this file.
-- The plan fiend is a heavy body on two legs with hoofs: the Balewing, Grimbrand and the Rime Fiend.
local P={}
local sin,cos,atan,pi,max,min,abs,sqrt,floor=math.sin,math.cos,math.atan,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor
local TAU=2*pi

function P.models(M,kit)
  local Rig,Wings,Poses,ROOT,curve,keys=kit.Rig,require 'wings',require 'poses',kit.ROOT,kit.curve,kit.keys
  local ease,bump,mix,place,reach,strike,swing=Poses.ease,Poses.bump,Poses.mix,Poses.place,Poses.reach,Poses.strike,Poses.swing
  local flame=Poses.flame
  local limb,ball,egg,tri,quad,dot,bond,streak=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond,Rig.streak
  local joint,spot,aim,stretch,N,Z=Rig.joint,Rig.spot,Rig.aim,Rig.stretch,Rig.N,Rig.Z
  local dim=Wings.dim
  local bone=0xe8dcb8

  -- The great daemon ----------------------------------------------------------------
  do
  -- The left part of a pair comes first.
  local HIPS,WAIST,CHEST,NECK,HEAD,JAW,EYES,MAW,HEART=1,2,3,4,5,6,7,8,9
  local THIGH,SHIN,HOOF,UPPER,LOWER,HAND,SWORD,EDGE=10,12,16,18,20,22,24,25
  local TAIL,CHAIN,MANE,BURN,CLOTH,EMBER,SPARK,WING,TRAIL,LAST=26,33,41,59,69,71,72,80,110,115
  -- The heavy steps. x is the place of the hoof ahead of the hips, z its height, and p its angle with the toe down.
  -- While a hoof stands, it moves back at the speed of the ground. One stride covers 30 units in a walk and 46 in a run.
  local steps={
    [0]={x=keys{9,6,3,0,-3,-6,-8.9,-7.4,1.6,10.4},z=keys{0,0,0,0,0,.05,.6,3.6,5,2.2},p=keys{-.1,0,0,0,.05,.22,.6,.9,.3,-.14}},
    {x=keys{8,3.4,-1.2,-5.8,-10.3,-12,-6.4,2.6,9.8,11.6},z=keys{0,0,0,.05,.8,4.8,7.6,6.6,4,1.6},p=keys{-.1,0,.05,.25,.75,1.25,1.2,.6,.1,-.15}}}
  local UP,LOW,ARM,FORE=8.2,7.6,8.6,8.4          -- The bones of a leg and of an arm.
  local WIDE=5.6                                 -- The way from the middle of the body to a hoof.
  local LINK=3.5                                 -- The length of one link of the chain.
  local TIP=23.4                                 -- The way from the hand to the end of the weapon.

  -- The options of a look. Only c is necessary, and the other colours follow from it.
  --   c, front, dark, fur     The skin, the chest and the belly, the burnt parts, and the hair on the legs. back is the hair on the back.
  --   horn, tip, claw         The horns and the hoofs, the ends of the horns, and the claws.
  --   fire, fire2, fire3      The flames from the outside to the inside, and crack for the cracks in the skin.
  --   chain                   true for the chain of fire in the left hand.
  --   crown, band, broad      A crown of six horns with one great horn that is broken, the metal of the bands, and the width of the sword.
  --   ice                     The colour of the ice. Spikes take the place of the flames, the weapon is a club, and mist lies at the feet.
  --   wings and so on         See wings.lua.
  --   k                       The size.
  local MANES=8                                  -- The number of flames on the back and the tail. A crown adds 3.
  local function sword(s,o,fire,fire2,fire3,metal)
    local b=o.broad or 1
    limb(s,-4,0,0,2,0,0,1.15,.8,metal)
    for d=-1,1,2 do limb(s,2,0,d*.4,3.6,0,d*3.8*b,1.1,.25,metal) end
    s.node=EDGE
    quad(s,{0,0,-1.6*b},{0,0,1.6*b},{.72,0,2.1*b},{.72,0,-2.1*b},fire,0,true) s.n=s.n-1 tri(s,{.72,0,-2.1*b},{.72,0,2.1*b},{1,0,.3},fire,0,true)
    limb(s,0,0,0,.93,0,0,b,.35,fire3,true)
    -- The back of a wide blade has two teeth.
    if b>1 then for i=0,1 do tri(s,{.3+.3*i,0,1.7*b},{.42+.3*i,0,1.9*b},{.27+.3*i,0,3.1*b},fire2,0,true) end end
    for i=0,3 do s.node=BURN+i limb(s,0,0,0,1,0,0,1.4-.1*i,.1,i%2==0 and fire2 or fire,true) end
  end
  local function club(s,o,ice,deep)
    limb(s,-4.4,0,0,3,0,0,1.1,1.3,o.wood or 0x5a4a50)
    limb(s,3,0,0,10,0,0,1.6,2.8,deep) limb(s,9,0,0,18.4,0,0,2.7,3.7,ice)
    for i=0,6 do
      local a,x=i*2.4,9+i*1.6
      limb(s,x,cos(a)*1.6,sin(a)*1.6,x+3+i*.2,cos(a)*(5.6+i*.3),sin(a)*(5.6+i*.3),1.6,.12,i%2==0 and o.tip or dim(ice,1.12))
    end
    limb(s,18.6,0,0,24.4,.6,.4,2.6,.15,dim(ice,1.12))
  end
  local function build(s,o)
    local m=s.m
    local c,dark,ice=o.c,o.dark or dim(o.c,.5),o.ice
    local front,fur=o.front or c,o.fur or dark
    local horn,tip,claw,back=o.horn or dark,o.tip or bone,o.claw or 0x17111c,o.back or dark
    local fire,fire2,fire3,crack=o.fire or 0xf0521c,o.fire2 or 0xff9a2a,o.fire3 or 0xffe07a,o.crack or 0xff7a22
    local metal=o.band or 0x3a3440
    m.size,m.stride,m.tread,m.leg=o.k or 1,{30,46,28,44,1.9},WIDE,.875
    m.anger,m.falls,m.held,m.flap=true,ice and 2 or 2.4,.5,1.15
    m.mouth={HEAD,5,0,-2.6}
    m.flames,m.ice,m.chain,m.broad=ice and 0 or o.crown and MANES+3 or MANES,ice,o.chain,o.broad
    -- The blade and the mane light the night: a node, a place on it and the radius of the light. more/daemons.lua places the lamps.
    m.lamps=not ice and {{EDGE,.5,0,0,30},{CHEST,-3.6,0,9,26}} or nil
    -- The arms of a body of ice are long, so its left hand is near the ground.
    m.long=ice and 1.16 or 1
    s.fine,s.stride=not ice,m.stride
    -- Body: the hips, the belly, the chest with two muscles, the back, and the muscles from the neck to the shoulders.
    s.node=HIPS egg(s,-.2,0,-.2,4.1,5.5,3.8,fur)
    bond(s,HIPS,.2,0,1.5,CHEST,-.2,0,-3.4,4.1,4.6,c)
    s.node=WAIST for d=-1,1,2 do egg(s,3,d*1.65,1,1.8,1.9,2.5,front) end
    s.node=CHEST
    egg(s,0,0,0,5,7.6,5.5,c)
    for d=-1,1,2 do
      egg(s,3,d*3.2,.9,2.7,3.7,3,front)
      egg(s,-2.4,d*3.7,.2,3.2,4.1,5.4,back)
      limb(s,-.8,d*1.2,5,-.4,d*7,3.8,2.9,2.4,back)
      if not ice then limb(s,-.6,d*8.6,5.2,-2,d*11.6,9.6,1.6,.15,horn) end
    end
    -- Belt.
    s.node=HIPS egg(s,0,0,2.6,4.7,5.7,1.05,metal)
    if not ice then s.node=EMBER ball(s,0,0,0,1.35,fire2,true) end
    -- The cloth has a thickness, because a flat shape vanishes in the view from the side.
    bond(s,HIPS,2.4,0,1.4,CLOTH,0,0,0,2.7,.3,o.cloth or dark) bond(s,HIPS,-2.2,0,1.4,CLOTH+1,0,0,0,2.7,.3,o.cloth or dark)
    -- Legs.
    for i=0,1 do
      s.node=THIGH+i egg(s,2.6,0,.2,5.6,3.4,4,fur) limb(s,4,0,-.4,7.2,0,-4.8,2.5,.25,dim(fur,1.25))
      bond(s,THIGH+i,5,0,0,SHIN+i,0,0,0,3.1,2.7,fur)
      s.node=SHIN+i limb(s,.4,0,.2,LOW,0,0,2.7,1.7,fur) limb(s,3.6,0,-.6,7.6,0,-3.6,1.7,.2,dim(fur,1.25))
      bond(s,SHIN+i,LOW,0,0,HOOF+i,-.5,0,1.7,1.6,2.05,fur)
      s.node=HOOF+i
      if ice then egg(s,.7,0,1.1,3,2.3,1.35,c) for j=-1,1 do limb(s,2.6,j*1.35,.9,5,j*1.9,.35,.85,.12,tip) end
      else for e=-1,1,2 do limb(s,-.7,e*.9,.95,2,e*1.25,.7,1.45,.7,horn) end end
      if o.crown then s.node=SHIN+i egg(s,5.8,0,0,.9,2.6,2.6,metal) end
    end
    -- Arms. The thick end of the forearm is at the elbow.
    for i=0,1 do
      s.node=UPPER+i egg(s,.4,0,.2,4,3.5,3.6,c) egg(s,4.6,0,.3,4,2.6,2.8,c)
      if o.crown then egg(s,4.6,0,.2,1,2.95,3.1,metal) end
      s.node=LOWER+i
      if ice then
        -- Long hair hangs from the forearm.
        limb(s,0,0,0,FORE,0,0,2.6,1.8,fur) egg(s,2.8,0,0,3.9,3,3.1,fur)
        for j=0,1 do limb(s,1.4+3*j,0,-1.6,4.4+3*j,0,-5.4+j,1.8,.15,dim(fur,.86+.1*j)) end
      else
        limb(s,0,0,0,FORE,0,0,2.4,1.8,dark) egg(s,2.8,0,0,3.7,2.8,2.9,dark)
        limb(s,.4,0,-1.2,-2.8,0,-2.6,1.2,.15,claw)
        egg(s,6.9,0,0,o.crown and 1.5 or .9,2.35,2.35,metal)
      end
    end
    local palm,brow=ice and c or dark,dark
    s.node=HAND ball(s,.6,0,0,2,palm)
    for j=-1,1 do limb(s,1.4,j*1.2,.2,4,j*1.6,-1.2,.95,.15,ice and tip or claw) end
    -- Neck and head.
    bond(s,CHEST,1.2,0,3.8,HEAD,-1.6,0,-.5,4.4,3.3,back)
    s.node=HEAD
    egg(s,-.2,0,.6,3.7,3.2,3.3,c) limb(s,1.4,0,-.5,4.7,0,-1.3,2.2,1.55,c)
    for d=-1,1,2 do
      s.node=HEAD
      limb(s,3.5,d*.5,1.7,.7,d*3.1,2.7,1.05,.8,brow)
      egg(s,1.2,d*2.5,-1,1.9,1.1,1.4,brow)
      if ice then
        -- Horns of ice grow up and back.
        limb(s,-.6,d*2.2,2.2,-2.6,d*4.8,5.6,1.6,1.15,ice) limb(s,-2.6,d*4.8,5.6,-2.2,d*5.6,10,1.15,.12,tip)
      else
        limb(s,4.4,d*1.1,-1.9,4.8,d*1.35,-4,.55,.12,bone)
        -- The great horns go out, up and then forward.
        limb(s,-.4,d*2.2,2.4,-1.2,d*6.4,4.4,1.95,1.65,horn)
        if o.crown then limb(s,-1,d*5.7,4.1,-1.1,d*6.2,4.3,2.1,2.05,metal) end
        if o.crown and d<0 then limb(s,-1.2,-6.4,4.4,-.2,-8,6.2,1.7,1.4,dim(horn,1.4))
        else
          limb(s,-1.2,d*6.4,4.4,1.4,d*9.4,7.6,1.65,1.1,dim(horn,1.4))
          limb(s,1.4,d*9.4,7.6,7.2,d*8.2,9.6,1.1,.12,tip)
        end
      end
      s.node=EYES limb(s,3.3,d*1.1,.6,2.5,d*2.2,1.15,.62,.4,fire3,true)
      if not ice then s.node=JAW limb(s,3.3,d*1.3,.2,4.1,d*2,2.6,.62,.12,bone) end
    end
    if o.crown then
      -- A ring of gold with six horns. The front ones are the longest.
      s.node=HEAD egg(s,-.6,0,2.7,3.5,3.3,.9,metal)
      for j=0,5 do
        local a=(j+.5)*TAU/6
        limb(s,-.6+2.9*cos(a),2.9*sin(a),2.8,-1+5.6*cos(a),5.8*sin(a),9+1.8*cos(a),1.15,.12,j%2==0 and tip or dim(tip,.86))
      end
    end
    s.node=JAW
    if ice then
      -- A heavy jaw of ice with long teeth, and icicles for a beard.
      limb(s,-.4,0,-.4,4.4,0,-.6,2.7,2.2,ice)
      for d=-1,1,2 do limb(s,4.6,d*1.5,.2,5.6,d*2.1,3.9,.85,.12,tip) limb(s,1.6,d*1.8,-1.4,1.9,d*2.2,-5.4,1.1,.12,dim(ice,.88)) end
      limb(s,4.2,0,-1.6,4.8,0,-6.6,1.3,.12,tip)
    else limb(s,0,0,0,3.7,0,-.5,1.95,1.4,dark) limb(s,3.4,0,-1,3.9,0,-4.4,1.1,.15,dark) end
    s.node=MAW egg(s,0,0,0,2.4,1.6,1,fire2,true)
    -- Cracks full of fire or of cold light.
    s.node=HEART
    limb(s,5.1,-1.6,3,5.5,.1,-.4,.2,.42,crack,true) limb(s,5.5,.1,-.4,4.5,1.2,-3.4,.42,.2,crack,true)
    if ice then
      -- Spikes on the back in two rows, and three on each shoulder.
      s.node=CHEST
      for i=0,2 do for d=-1,1,2 do
        local l=(1-.16*i)*(d<0 and 1 or .84)
        limb(s,-3.4,d*(1.6+.5*i),5.4-3.4*i,-3.4-(4+2.6*i)*l,d*(2.4+1.2*i),5.4-3.4*i+(10-3.4*i)*l,1.9-.2*i,.14,(i+d)%2==0 and ice or tip)
      end end
      for d=-1,1,2 do limb(s,-.8,d*7,4.6,-2.4,d*9.4,12.6+d*1.2,2.1,.14,ice) limb(s,.8,d*8.8,3.8,1.4,d*13.4,9-d*.8,1.6,.12,tip) limb(s,-2.4,d*8,3,-6.4,d*12,7.6,1.5,.12,dim(ice,.9)) end
      -- Cold mist lies around the feet: a wide spot on the ground and six puffs.
      Poses.mist(s,MANE,6,o.mist or 0xe4f6ff)
    else
      if o.crown then for d=-1,1,2 do limb(s,5.5,.1,-.4,4.6,d*5.2,-1.4,.4,.2,crack,true) end end
      -- Tail with a flame.
      bond(s,HIPS,-3.2,0,.2,TAIL,0,0,0,2.1,1.7,fur)
      for i=0,3 do bond(s,TAIL+i,0,0,0,TAIL+i+1,0,0,0,1.75-i*.3,1.45-i*.3,i%2==0 and c or dark) end
      -- Mane: red flames with a yellow heart. Every second one is shorter and brighter.
      for i=0,m.flames-1 do
        local long=i%2==0
        s.node=MANE+i
        limb(s,0,0,0,1,0,0,1,.05,long and fire or fire2,true)
        -- Both parts share a number, so there is no ink between them.
        s.n=s.n-1 tri(s,{-.02,-.62,.2},{-.02,.62,.2},{.66,0,.2},long and fire2 or fire3,1.7,true)
      end
      -- Sparks that rise from the mane.
      for i=0,1 do s.node=SPARK+i dot(s,0,0,0,i==1 and fire3 or fire2,1,3-i,3-i) end
    end
    -- The weapon. The hand is at the middle of the node, and the blade lies along x.
    s.node=SWORD egg(s,0,0,0,2,2.1,2.2,palm)
    if ice then club(s,o,ice,o.deep or dim(ice,.72)) else sword(s,o,fire,fire2,fire3,metal) end
    -- A faint fan between the hand and the last places of the end of the weapon.
    for j=0,3 do streak(s,{0,0,0,TRAIL+j,14-3*j},{0,0,0,TRAIL+j+1,11-3*j},{0,0,0,TRAIL+5,5},ice and tip or j==0 and fire3 or j==1 and fire2 or fire) end
    -- The chain of fire. Every second link shows its edge.
    if o.chain then
      for i=0,5 do
        s.node=CHAIN+i
        if i%2==0 then for d=-1,1,2 do limb(s,.1,d*.85,0,LINK-.1,d*.85,0,.46,.46,fire2,true) end
        else limb(s,-.4,0,0,LINK+.4,0,0,.6,.6,fire,true) end
      end
      s.node=CHAIN+6 ball(s,1.6,0,0,1.9,metal) for j=0,2 do local a=j*TAU/3 limb(s,1.8,cos(a),sin(a),2.8,cos(a)*3.6,sin(a)*3.6,.8,.12,metal) end
    end
    if o.wings then Wings.build(s,o,{n=WING,fingers=4,bent=2,at=CHEST,x=-3.4,y=2.8,z=2.4,hip=HIPS,hx=-3.4,hy=2.2,hz=2.4,k=1.3,thick=1.6}) end
  end

  -- Key poses. The hands are places from the shoulder, in axes that turn with the chest but do not lean with it.
  local normal={x=0,y=0,z=0,yaw=0,pitch=.04,roll=0,bend=.26,twist=0,tilt=0,np=.95,ny=0,hp=-.04,hy=0,ht=0,jaw=.12,
    -- The right hand, its elbow to the side, and the blade: its turn to the left and its rise.
    rx=2.8,ry=-3.2,rz=-13,re=.5,sa=-.1,se=-.5,
    -- The left hand and its elbow. grab moves it to the handle of the sword.
    lx=1.8,ly=3.4,lz=-13.4,le=.5,grab=0,
    -- The chain hangs at 0. whirl turns it in a circle, and cast makes it straight, with cl as its length and ce as its rise.
    whirl=0,cast=0,ce=0,cl=1,
    -- The hoofs: the place ahead, the height, the angle with the toe down, and the width of the stance.
    a0=2.4,a1=-2.4,h0=0,h1=0,t0=0,t1=0,b=0,
    -- The wings, the tail, the size of the flames and the heat of the cracks.
    wo=.1,wr=0,wl=0,wa=0,wc=0,wt=.1,tl=-.9,tb=.3,tc=0,ts=1,fire=1,heat=1}
  local pose,to,start=Poses.poser(normal)
  local READY=pose{z=-1.6,pitch=.08,bend=.3,np=1.05,hp=-.12,jaw=.5,rx=2.6,ry=-6.6,rz=-4,sa=.8,se=2.05,lx=6.5,ly=4.6,lz=-7.5,a0=4.4,a1=-4,b=1.4,wo=.72,wr=.5,wl=.4,wa=.1,wt=.4,tl=-.35,tb=.3,ts=1.6,fire=1.25,heat=1.15}
  -- The club rests on the shoulder, and the body bends low.
  local CALM=pose{z=-1.4,pitch=.12,bend=.4,np=1.2,hp=.02,jaw=.3,rx=5.4,ry=-3.4,rz=-7,re=.7,sa=.12,se=2.5,lx=4,ly=5.4,lz=-16,le=.7,a0=3,a1=-3,b=.8}
  local AIR=pose{pitch=.34,bend=.16,np=1.1,hp=0,jaw=.3,rx=1,ry=-6,rz=-11,sa=-.5,se=-.35,lx=2,ly=6,lz=-12,a0=-5,a1=-8,h0=3,h1=5.4,t0=1.2,t1=1.3,b=-1,wo=1,wr=.2,wl=.1,tl=0,tb=.05,ts=1.3}
  -- The rise, the blow and the way back of each movement with a blow.
  local acts={
    cut={
      pose{x=-1.6,z=.8,pitch=-.06,bend=.12,twist=-.6,roll=.03,np=.9,ny=.45,hp=-.06,jaw=.6,rx=-2.5,ry=-6,rz=9.5,sa=-.3,se=2.35,lx=9,ly=2,lz=-3,a0=5,a1=-4.5,b=1,wo=.85,wr=.65,wl=.5,wa=.1,tl=-.2,fire=1.4},
      pose{x=3.4,z=-3,pitch=.16,bend=.44,twist=.5,np=1.15,ny=-.3,hp=0,jaw=.9,rx=11.5,ry=5,rz=-9,sa=.45,se=-.45,lx=-4,ly=6.5,lz=-9,a0=7,a1=-6,b=1.2,wo=.95,wr=.3,wl=.45,wa=-.35,wt=.2,tl=0,fire=1.6,heat=1.2},
      pose{x=2.4,z=-2.2,pitch=.12,bend=.36,twist=.5,np=1.1,ny=-.25,hp=-.05,jaw=.6,rx=6,ry=7.5,rz=-11.5,sa=1.15,se=-.45,lx=-2,ly=6.5,lz=-9,a0=6,a1=-5,b=1.2,wo=.75,wr=.3,wl=.25,wa=-.1,wt=.3,tl=-.2,fire=1.3}},
    -- The sword comes down from above the head in both hands and stays in the ground.
    heavy={
      pose{x=-2.4,z=1.6,pitch=-.16,bend=-.08,np=.62,hp=-.28,jaw=.9,rx=-1.5,ry=6.5,rz=13.4,re=1,sa=0,se=2.55,le=1,grab=1,a0=3.4,a1=-5,b=1,wo=1,wr=.75,wl=.6,wa=.2,tl=-1,fire=1.8,heat=1.3},
      pose{x=3,z=-5.4,pitch=.32,bend=.58,np=1.35,hp=.05,jaw=1,rx=7,ry=7,rz=-9.6,re=1,sa=0,se=-.5,le=1,grab=1,a0=8,a1=-7,b=1.6,wo=1,wr=.4,wl=.6,wa=-.5,wt=.1,tl=.5,tb=.1,fire=2,heat=1.6},
      pose{x=2,z=-4.6,pitch=.28,bend=.5,np=1.2,hp=-.1,jaw=.7,rx=6.4,ry=6.6,rz=-9.8,re=1,sa=0,se=-.52,le=1,grab=1,a0=7,a1=-6,b=1.6,wo=.8,wr=.3,wl=.3,wa=-.25,wt=.25,tl=0,tb=.2,fire=1.3,heat=1.2}},
    -- A wide arc from the right to the left.
    sweep={
      pose{x=-1.4,z=-3.4,yaw=-.4,pitch=.05,bend=.24,twist=-.8,np=1,ny=.75,hp=-.05,jaw=.6,rx=-3.5,ry=-11,rz=-3.5,sa=-1.4,se=.14,lx=9,ly=-1,lz=-5,a0=5,a1=-5,b=2.4,wo=.75,wr=.35,wl=.25,wa=-.1,tl=-.2,tc=-.7,fire=1.4},
      pose{x=2,z=-3.8,yaw=.1,pitch=.14,bend=.36,twist=.3,np=1.15,ny=-.2,hp=0,jaw=1,rx=14,ry=1.5,rz=-7.4,sa=-.05,se=-.12,lx=-3,ly=8,lz=-7,a0=5.4,a1=-5,b=2.4,wo=.85,wr=.2,wl=0,wa=.5,tl=.1,tc=.4,fire=1.8,heat=1.3},
      pose{x=1.4,z=-3.2,yaw=.25,pitch=.1,bend=.32,twist=.6,np=1.05,ny=-.5,hp=-.05,jaw=.7,rx=4.5,ry=11,rz=-5.5,sa=.95,se=-.05,lx=-5,ly=7,lz=-8,a0=5,a1=-5,b=2.4,wo=.6,wr=.2,wl=.1,wa=.2,tl=-.1,tc=.7,fire=1.4}},
    -- The chain flies along a line, and the daemon pulls it back with the whole body.
    throw={
      pose{x=-2.2,z=-.6,yaw=.25,pitch=-.05,bend=.12,twist=.65,np=.85,ny=-.6,hp=-.1,jaw=.5,rx=7,ry=-5,rz=-7,sa=-.4,se=.5,lx=-3,ly=6,lz=9.6,whirl=1,a0=-4,a1=5,b=1.4,wo=.75,wr=.5,wl=.35,wa=.2,fire=1.4},
      pose{x=4,z=-2.8,yaw=-.2,pitch=.15,bend=.34,twist=-.5,np=1.05,ny=.5,hp=-.05,jaw=1,rx=-5,ry=-6.5,rz=-7,sa=-1.5,se=.3,lx=15.6,ly=-1,lz=-1.4,cast=1,cl=2,ce=-.16,a0=7.5,a1=-6,b=1.2,wo=.95,wr=.25,wl=.3,wa=-.2,wt=.3,tl=.2,fire=1.6,heat=1.3},
      pose{x=-3,z=-3.4,yaw=.2,pitch=-.14,bend=.2,twist=.5,np=.95,ny=-.55,hp=0,jaw=.8,rx=6,ry=-6,rz=-4,sa=-.6,se=.8,lx=-3,ly=5,lz=-5,cast=1,cl=1,ce=-.1,a0=6,a1=-5.4,b=2,wo=.9,wr=.3,wl=.2,wa=.4,tl=-.5,fire=1.4}},
    -- Both wings push forward.
    wing={
      pose{x=-2.6,z=-2.6,pitch=-.1,bend=.1,np=.9,hp=-.12,jaw=.4,rx=-5,ry=-8,rz=-6,sa=-2.3,se=.1,lx=-5,ly=8,lz=-6,a0=-3,a1=4.4,b=1.5,wo=1,wr=.7,wl=.55,wa=-.7,tl=-.6,fire=1.2},
      pose{x=3.8,z=-4,pitch=.26,bend=.5,np=1.35,hp=-.12,jaw=1,rx=1,ry=-11.5,rz=-3,sa=-1.3,se=.3,lx=1,ly=11.5,lz=-3,a0=7,a1=-6,b=1.5,wo=.95,wr=.06,wl=-.1,wa=1.1,wc=.45,tl=.3,tb=.1,fire=2,heat=1.5},
      pose{x=2.6,z=-3.2,pitch=.2,bend=.42,np=1.25,hp=-.12,jaw=.7,rx=1,ry=-10,rz=-6,sa=-1.2,se=.2,lx=1,ly=10,lz=-6,a0=6,a1=-5,b=1.5,wo=.7,wr=.16,wl=0,wa=.85,wc=.2,tl=0,fire=1.4}},
    -- The right hoof meets the ground.
    stomp={
      pose{x=-1.8,y=1.8,z=1.8,pitch=-.1,roll=.1,bend=.05,np=.8,hp=0,jaw=.6,rx=-2,ry=-10,rz=4,sa=-1.4,se=.9,lx=-1,ly=10.5,lz=3,a0=.4,a1=8.4,h1=13,t1=.35,b=.6,wo=.95,wr=.7,wl=.5,wa=.2,fire=1.5},
      pose{x=2.6,z=-5,pitch=.3,bend=.5,np=1.3,hp=0,jaw=1,rx=3,ry=-9,rz=-11,sa=-1,se=-.15,lx=3,ly=9,lz=-11,a0=-5,a1=8,b=1.4,wo=1,wr=.15,wl=.35,wa=-.2,wt=.2,tl=.4,tb=.1,fire=2.1,heat=1.7},
      pose{x=1.6,z=-3.6,pitch=.22,bend=.4,np=1.2,hp=-.05,jaw=.7,rx=3,ry=-8,rz=-11,sa=-1,se=-.2,lx=3,ly=8,lz=-11,a0=-4,a1=6,b=1.4,wo=.75,wr=.25,wl=.25,wa=0,wt=.3,fire=1.4,heat=1.3}},
    -- Fire comes out of the mouth.
    breath={
      pose{x=-2.4,z=.4,pitch=-.16,bend=-.08,np=.5,hp=-.4,jaw=.4,rx=-3,ry=-9,rz=-5,sa=-1.2,se=.4,lx=-3,ly=9,lz=-5,a0=4,a1=-5,b=1.4,wo=.85,wr=.6,wl=.45,wa=.2,fire=1.4,heat=2.2},
      pose{x=2.6,z=-2.8,pitch=.2,bend=.4,np=1.35,hp=.1,jaw=1.15,rx=-4,ry=-8.5,rz=-8,sa=-1.6,se=.3,lx=-4,ly=8.5,lz=-8,a0=7,a1=-6,b=1.6,wo=.85,wr=.35,wl=.2,wa=.3,tl=.1,fire=1.8,heat=1.4},
      pose{x=2,z=-2.6,pitch=.16,bend=.36,np=1.25,hp=.05,jaw=.8,rx=-3,ry=-8,rz=-8,sa=-1.5,se=.2,lx=-3,ly=8,lz=-8,a0=6,a1=-5,b=1.6,wo=.7,wr=.35,wl=.2,wa=.3,fire=1.3}},
    -- The body falls out of the air behind the sword.
    dive={
      pose{x=-1,pitch=.1,bend=-.1,np=.8,hp=.2,jaw=.9,rx=-1.5,ry=6.5,rz=13.4,re=1,sa=0,se=2.5,le=1,grab=1,a0=1,a1=-7,h0=6,h1=4,t0=.4,t1=1.3,wo=.7,wr=1,wl=.9,wa=-.3,tl=.6,fire=2,heat=1.5},
      pose{x=3,z=-6.4,pitch=.36,bend=.6,np=1.35,hp=0,jaw=1,rx=7,ry=7,rz=-8.4,re=1,sa=0,se=-.48,le=1,grab=1,a0=8.4,a1=-7.6,t1=.5,b=2,wo=1,wr=.55,wl=.75,wa=-.4,wt=.1,tl=.5,tb=.1,fire=2.2,heat=1.8},
      pose{x=2,z=-5,pitch=.3,bend=.52,np=1.2,hp=-.1,jaw=.7,rx=6.4,ry=6.6,rz=-9.2,re=1,sa=0,se=-.5,le=1,grab=1,a0=7,a1=-6.4,b=1.8,wo=.8,wr=.35,wl=.35,wa=-.25,wt=.25,tl=0,fire=1.4,heat=1.2}}}
  acts.leap=acts.dive
  local GATHER=pose{x=-.6,z=-5,pitch=.2,bend=.62,np=1.5,hp=.55,rx=6,ry=4,rz=-10,sa=.6,se=-.3,lx=6,ly=-4,lz=-10,a0=3.6,a1=-3.6,b=1.6,wo=.55,wr=.1,wl=-.2,wa=1,wc=.6,tl=-.6,fire=.55}
  local PROUD=pose{x=.6,z=1.2,pitch=-.14,bend=-.18,np=.55,hp=-.55,jaw=1.15,rx=-1,ry=-13,rz=3,sa=-1.3,se=.95,lx=-1,ly=13.5,lz=3,a0=3.6,a1=-3.6,b=2.4,wo=1,wr=.6,wl=.42,wa=0,tl=.2,tb=.2,fire=2.1,heat=1.8}
  local KNEEL=pose{z=-5.9,pitch=.08,bend=.4,np=1.3,hp=.6,jaw=.05,rx=9,ry=6,rz=-.5,sa=0,se=-1.5,lx=8,ly=0,lz=-8.4,a0=7,a1=-10.5,t1=1.35,b=.4,wo=.05,wr=-.12,wl=-.1,tl=-1.1,ts=.5,fire=.75,heat=.8}
  local CROUCH=pose{x=-1,z=-6,pitch=.3,bend=.5,np=1.1,hp=-.3,rx=-5,ry=-6,rz=-7,sa=-2.3,se=.3,lx=-5,ly=6,lz=-7,a0=3.6,a1=-3.6,b=1.6,wo=1,wr=.85,wl=.7,wa=-.1,tl=-.2}
  local SPRING=pose{z=3.4,pitch=.08,bend=.1,np=.7,hp=-.35,jaw=.8,rx=2,ry=-7,rz=-12,sa=-.9,se=-.6,lx=2,ly=7,lz=-12,a0=-1.5,a1=-4,h0=1.4,h1=2,t0=.9,t1=1.1,wo=1,wr=-.5,wl=-.65,wa=.35,tl=-.5,fire=1.5}
  local FLARE=pose{x=-1,pitch=-.3,bend=.1,np=.8,hp=.1,jaw=.5,rx=-2,ry=-11,rz=1,sa=-1.4,se=.6,lx=-2,ly=11,lz=1,a0=5,a1=3,h0=2,h1=3,t0=-.35,t1=-.35,b=1,wo=1,wr=.6,wl=.45,wa=.05,tl=-.4,fire=1.5}
  local IMPACT=pose{x=1,z=-7.8,pitch=.4,bend=.6,np=1.2,hp=-.3,jaw=.9,rx=-6,ry=-11,rz=0,sa=-1.9,se=.35,lx=6,ly=1,lz=-15,a0=7.6,a1=-8,t1=.6,b=2,wo=1,wr=.35,wl=.2,wa=-.12,tl=.3,fire=2.2,heat=1.7}
  local HURT=pose{x=-3,z=-1.4,yaw=.2,pitch=-.16,roll=-.06,bend=.1,twist=.35,tilt=-.1,np=.6,ny=.3,hp=-.15,hy=.4,ht=.25,jaw=.8,rx=3,ry=-9,rz=-6,sa=-1,se=.2,lx=8,ly=-4,lz=2,a0=2,a1=-6.4,b=1,wo=.75,wr=.5,wl=.1,wa=.1,tc=-.5,fire=.5,heat=1.6}
  local SKY=pose{z=1.4,pitch=-.08,bend=-.04,np=.6,hp=-.45,jaw=.9,rx=1.5,ry=1,rz=15.6,sa=0,se=1.5,lx=2,ly=12,lz=-2,a0=3.4,a1=-3.4,b=1.4,wo=.95,wr=.45,wl=.35,wa=.05,fire=2.2,heat=1.5}
  local RUSH=pose{x=2,z=-4,pitch=.34,bend=.4,np=1.6,hp=.5,jaw=.6,rx=-7,ry=-5,rz=-7,sa=-2.7,se=.25,lx=7,ly=2,lz=-6,wo=.22,wr=.1,wl=.1,wa=-.5,tl=.3,tb=.05,fire=1.6}
  -- The fall: the last cry, the knees and the ground.
  local CRY=pose({x=-2.4,z=0,pitch=-.22,a0=4,a1=-4.4,fire=2.3,heat=2},PROUD)
  local KNEES=pose{x=-1,z=-6.4,pitch=.1,bend=.5,np=1.3,hp=.5,jaw=.5,rx=6,ry=-4,rz=-12,sa=-.5,se=-.3,lx=5,ly=5,lz=-12,a0=-9.6,a1=-11.4,t0=1.35,t1=1.35,b=.4,wo=.55,wr=-.1,wl=-.5,wa=.1,tl=-1,ts=.3,fire=.7,heat=.7}
  -- A daemon that dies in the air falls head first, and the wind lifts its wings and its hoofs.
  local TUMBLE=pose{x=-2,z=4,pitch=.95,bend=.3,twist=.35,np=.8,ny=.3,hp=-.2,ht=.3,jaw=1.1,rx=3,ry=-10,rz=4,sa=-1.6,se=.9,lx=-2,ly=9.5,lz=6,a0=-7,a1=-13,h0=13,h1=17,t0=1.2,t1=1.7,b=.5,wo=.6,wr=1,wl=.85,wa=-.35,wt=-.45,tl=-1.6,tb=.3,ts=2,fire=1.7,heat=1.5}
  local DEAD=pose{x=3,z=-12.2,pitch=1.4,bend=.08,twist=.12,np=1.6,ny=.35,hp=.04,ht=.3,jaw=.22,rx=8,ry=-6,rz=-4.4,sa=-.5,se=0,lx=6,ly=8,lz=-5,a0=-13,a1=-15,t0=1.5,t1=1.5,b=1,wo=.9,wr=-.1,wl=-.25,wa=.42,wt=-.85,tl=-2.35,tb=-.03,tc=.2,ts=0,fire=0,heat=0}

  -- Let a hoof go from one place to another one. w goes from 0 to 1. The left hoof goes first, and each one leaves the ground.
  local function hoof(i,from,goal,w)
    local g=ease(.35*i,.65+.35*i,w)
    return mix(from,goal,g),min(1,abs(goal-from)/3)*2.2*sin(pi*g)
  end
  -- Blend the three poses of a blow with the weight k. The hoofs step from the stance of one pose to the stance of the next one.
  local function blow(q,set,w,h,f,k)
    local a0,a1=q.a0,q.a1
    strike(to,q,set[1],w*k,set[2],h*k,set[3],f*k)
    local from,goal,g
    if f>0 and h<=0 then from,goal,g=set[3],nil,1-f elseif f>0 then from,goal,g=set[2],set[3],f
    elseif h>0 then from,goal,g=set[1],set[2],h else from,goal,g=nil,set[1],w end
    local x,z=hoof(0,from and from.a0 or a0,goal and goal.a0 or a0,g) q.a0,q.h0=mix(a0,x,k),q.h0+z*k
    x,z=hoof(1,from and from.a1 or a1,goal and goal.a1 or a1,g) q.a1,q.h1=mix(a1,x,k),q.h1+z*k
  end

  -- Set q to the pose of a figure. w, h and f are the weights of the blow.
  local function posture(q,s,p,w,h,f)
    local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
    local gait=p.pace*(1-fall)
    local slow=TAU*p.time*.25
    local anger,air=(p.anger or 0)*(1-fall),p.air or 0
    start(q)
    if s.m.ice then to(q,CALM,1) end
    if anger>0 then
      to(q,READY,anger)
      local from=s.m.ice and CALM or normal
      local x,z=hoof(0,from.a0,READY.a0,anger) q.a0,q.h0=x,z
      x,z=hoof(1,from.a1,READY.a1,anger) q.a1,q.h1=x,z
      -- Each step beats the wings a little, and a run folds them.
      if gait>0 then q.wo=q.wo-.3*gait*p.run q.wl=q.wl+.14*gait*sin(2*TAU*p.step) q.wr=q.wr+.06*gait*sin(2*TAU*p.step+.8) end
    elseif gait>0 then q.wo=q.wo+gait*(.03+.16*p.run+.04*sin(2*TAU*p.step)) q.wl=q.wl+.1*gait*sin(2*TAU*p.step-.6) end
    -- Breath.
    q.bend=q.bend-.03*sin(slow*2) q.z=q.z+.3*sin(slow*2) q.rz=q.rz+.4*sin(slow*2-.6) q.lz=q.lz+.4*sin(slow*2-.6)
    q.wl=q.wl+.05*sin(slow*2-1) q.wr=q.wr+.03*sin(slow*2)
    if gait>0 then
      -- The body comes down on each hoof and leans over it. The shoulders turn against the hips.
      local a,run=TAU*p.step,p.run
      q.z=q.z-gait*(1.2+.5*run+(1+.4*run)*cos(2*a-.7)) q.y=q.y+gait*1.3*sin(a)*(1-.4*run) q.roll=q.roll-gait*.05*sin(a)
      q.yaw=q.yaw-gait*.1*cos(a) q.twist=q.twist+gait*(.24+.1*run)*cos(a) q.pitch=q.pitch+gait*(.04+.2*run) q.bend=q.bend+gait*.08*run
      q.ny=q.ny-gait*.16*cos(a) q.np=q.np+gait*.1*run
      q.rx=q.rx+gait*(3.4-2*anger)*cos(a-.4) q.lx=q.lx-gait*3.4*cos(a-.4) q.rz=q.rz+gait*run*2 q.lz=q.lz+gait*run*2.6
      q.tl=q.tl+gait*(.25+.3*run) q.fire=q.fire+gait*.25*run
    end
    if air>0 then
      -- The wings beat down open and come up half closed. Their outer parts follow later. The body goes up and down between them.
      to(q,AIR,air)
      local beat,flap=TAU*p.step,(1-(p.glide or 0))*(1-fall)
      local up,go=sin(beat),cos(beat)
      q.wo=mix(q.wo,1-.45*max(0,go)*flap,air)
      q.wr=mix(q.wr,.18+.6*up*flap+.05*sin(slow*2)*(1-flap),air)
      q.wl=mix(q.wl,.1+.72*sin(beat-.9)*flap,air)
      q.wa=mix(q.wa,(-.12*up-.3*min(0,go))*flap,air)
      q.z=q.z-2*sin(beat-.5)*air*flap q.pitch=q.pitch+(p.glide or 0)*.5*air q.np=q.np+(p.glide or 0)*.3*air
      q.h0=q.h0+.8*sin(beat-1.4)*air*flap q.roll=q.roll-.4*(p.bank or 0)*air q.tl=q.tl+.14*sin(beat-1)*air*flap
    end
    local still=1-k
    -- The blow without a movement is a cut from the right shoulder.
    if w+h+f>0 and still>0 then blow(q,acts.cut,w*still,h*still,f*still,1) q.rx=q.rx+30*w*h*still q.rz=q.rz+16*w*h*still end
    if k>0 then
      local set=acts[act]
      if set then
        if w+h+f<=0 and at>=1 then w,h,f=swing(u) end
        -- The rise does not stand still at its top. Before it, the body sinks a little.
        local hold=at<1 and ease(.3,.95,u/at) or 1
        blow(q,set,w*(.86+.14*hold),h,f,k)
        local c=w*h*k
        if act=='heavy' or act=='dive' or act=='leap' then
          q.z=q.z-10*w*(1-w)*k q.rx=q.rx+34*c q.rz=q.rz+34*c q.ry=q.ry-6*c
        elseif act=='sweep' then q.rx=q.rx+20*c q.ry=q.ry-20*c
        elseif act=='throw' then
          -- The chain is long at the blow and stays tight for a moment. Then the whole body pulls it back.
          local v=at<1 and max(0,(u-at)/(1-at)) or f>0 and 1-f or 0
          if f>0 then to(q,set[2],f*k*(1-ease(.16,.46,v))) end
          if h+f>0 then q.cl=mix(2,1,ease(.2,.66,v)) q.cast=q.cast*(1-ease(.6,.92,v)) end
        elseif act=='breath' then q.ny=q.ny+.16*sin(TAU*u*2.5)*(h+f)*k q.jaw=q.jaw+.1*sin(u*150)*(h+f)*k end
      elseif act=='roar' then
        -- The body closes, then it opens at the blow. The flames grow, and the wings tremble.
        local g,o=ease(0,.2,u),ease(.2,.32,u)
        if at<1 then g,o=ease(0,.5,u/at),ease(at-.05,at+.04,u) end
        local back=1-ease(.7,.97,u)
        to(q,GATHER,k*g*(1-o)) to(q,PROUD,k*o*back)
        local tremble=sin(u*95)*o*back*k
        q.jaw=q.jaw+.12*tremble q.hp=q.hp+.03*tremble q.wl=q.wl+.05*tremble q.hy=q.hy+.35*sin(TAU*u*1.5)*o*back*k q.rz=q.rz+.4*tremble q.lz=q.lz-.4*tremble
      elseif act=='kneel' then
        -- A great body goes down and up slowly. The weight of the pose that stays is slow already, and it has u=1.
        if u<1 then k=k*ease(0,.17,u)*(1-ease(.78,1,u)) end
        to(q,KNEEL,k)
      elseif act=='takeoff' then
        local a,b=bump(0,.3,.38,.52,u),bump(.36,.52,.82,1,u)
        to(q,CROUCH,a*k) to(q,SPRING,b*k)
      elseif act=='land' then
        local a,b=bump(0,.18,.34,.44,u),bump(.34,.46,.62,1,u)
        to(q,FLARE,a*k) to(q,IMPACT,b*k)
      elseif act=='flinch' then to(q,HURT,k*bump(0,.22,.4,1,u))
      elseif act=='raise' then
        local a=ease(.02,.26,u)*(1-ease(.78,1,u))*k
        q.z=q.z-3*bump(0,.12,.12,.3,u)*k
        to(q,SKY,a) q.fire=q.fire+.2*sin(u*60)*a
      elseif act=='charge' then to(q,RUSH,k)
      elseif act=='look' then
        local a=bump(0,.15,.4,.55,u)-bump(.45,.6,.82,1,u)
        q.ny=q.ny+.45*a*k q.hy=q.hy+.55*a*k q.twist=q.twist+.12*a*k q.hp=q.hp-.1*abs(a)*k q.jaw=q.jaw+.2*bump(.1,.2,.8,1,u)*k
      elseif act=='shake' then
        local a=bump(0,.18,.7,1,u)*k
        local r=sin(u*44)*a
        q.ht=q.ht+.3*r q.hy=q.hy+.25*sin(u*44+1)*a q.tilt=q.tilt+.08*r q.wo=q.wo+.3*a q.wr=q.wr+.12*a q.wl=q.wl+.16*r+.1*a q.fire=q.fire+.7*a q.bend=q.bend+.16*a q.np=q.np+.2*a
      end
    end
    if fall>0 then
      -- The daemon cries out, sinks on its knees and falls on its face. One that dies in the air does not kneel.
      if air>0 then
        to(q,TUMBLE,ease(0,.12,fall)) to(q,DEAD,ease(.76,.96,fall))
        local wind=sin(fall*70)*(1-ease(.7,.86,fall))
        q.wr,q.wl,q.roll=q.wr+.08*wind,q.wl+.22*wind,q.roll+.35*sin(fall*9)*(1-ease(.7,.9,fall))
      else
        local b=ease(.17,.36,fall)
        to(q,CRY,ease(0,.09,fall)*(1-b)) to(q,KNEES,b) to(q,DEAD,ease(.5,.7,fall)^1.5)
        if b>0 and b<1 then local x,z=hoof(0,CRY.a0,KNEES.a0,b) q.a0,q.h0=x,z*.4 q.a1=mix(CRY.a1,KNEES.a1,ease(.35,1,b)) end
        q.z=q.z+1.1*bump(.7,.74,.74,.8,fall) q.wl=q.wl+.5*bump(.6,.7,.7,.84,fall)
      end
      -- A club is thick, so it lies with its end higher than the hand. The beard of ice holds the head up.
      if s.m.ice then local b=ease(.5,.7,fall) q.se,q.np=q.se+.3*b,q.np-.55*b end
      -- The fire goes out in short flashes.
      q.fire=q.fire*(1-ease(.4,.86,fall))*(1+.35*sin(fall*140)*bump(.2,.4,.7,.86,fall)) q.heat=q.heat*(1-ease(.6,.95,fall))
    end
  end

  -- Set the nodes of the body, of the right arm and of the sword.
  local function upper(q)
    joint(HIPS,ROOT,q.x,q.y,17+q.z,q.yaw,q.pitch,q.roll)
    joint(WAIST,HIPS,.2,0,3,q.twist*.5,q.bend*.5,q.tilt*.5)
    joint(CHEST,WAIST,0,0,6.4,q.twist*.5,q.bend*.5,q.tilt*.5)
  end
  local long,toe=1,2.1                           -- The length of the arms and of a foot, which move sets.
  local function arm(i,q,x,y,z,e,cw,sw)
    local sx,sy,sz=place(CHEST,-.2,(1-2*i)*8,3.2)
    local hx,hy,hz=sx+cw*x-sw*y,sy+sw*x+cw*y,sz+z
    if i==0 and q.grab>0 then local a,b,c=place(SWORD,-2.8,0,0) hx,hy,hz=mix(hx,a,q.grab),mix(hy,b,q.grab),mix(hz,c,q.grab) end
    e=(1-2*i)*e
    -- The elbows of a body that lies on the ground point to the sides, not into the ground.
    local flat=max(0,-9-q.z)*.3
    x,y,z=reach(UPPER+i,LOWER+i,sx,sy,sz,hx,hy,max(2+flat,hz),ARM*long,FORE*long,-.8*cw-e*sw,-.8*sw+e*cw,-.35+.75*flat)
    if long~=1 then stretch(UPPER+i,long,1,1) stretch(LOWER+i,long,1,1) end
    return x,y,z
  end
  local function armed(q,ice)
    local yaw=q.yaw+q.twist
    local x,y,z=arm(1,q,q.rx,q.ry,q.rz,q.re,cos(yaw),sin(yaw))
    joint(SWORD,ROOT,x,y,z,yaw+q.sa,-q.se,0)
    if ice then return end
    -- The blade turns its flat side to the camera, so it looks broad from every direction.
    local o=SWORD*12
    joint(SWORD,ROOT,x,y,z,yaw+q.sa,-q.se,atan(N[o+10]/(abs(N[o+9])<1e-4 and 1e-4 or N[o+9])))
    spot(EDGE,SWORD,2.6,0,0) stretch(EDGE,21*min(1,q.fire*1.4),1,1)
  end

  -- The places where the flames of the mane start: a node, a place on it, the length, how far the flame leans back, and its width.
  local tongues={{HEAD,-1.4,-.7,2.8,9.4,.35,2.1},{HEAD,-2.4,1.2,2,7,.5,1.7},{CHEST,-2.6,-1.2,6.2,11,.6,2.4},{CHEST,-3.6,1.5,4.6,8,.8,2},{CHEST,-4.4,-1.1,2.2,10.4,.9,2.4},{CHEST,-4.5,1,-.6,7.6,1,2},{WAIST,-3.8,-.4,2.2,8.4,1.1,2},{TAIL+4,-.8,0,0,5,.5,1.2},
    -- The broken horn and the shoulders of a lord.
    {HEAD,-.6,-7.2,5.4,7,.3,1.7},{CHEST,-1.4,8.2,5.4,8,.6,1.9},{CHEST,-1.4,-8.2,5.4,8,.6,1.9}}
  local q,old,px,py,pz={},{},{},{},{}
  local tx,ty,tz=0,0,0                           -- The last place of the end of the weapon.
  -- These numbers belong to one picture, and move sets them: the weight of the steps, the slow clock, the clock of a movement,
  -- how far the flames stay behind a blow, and their size.
  local gait,slow,u,late,size=0,0,0,0,0
  -- Legs, cloth and tail. While a hoof stands, it moves back at the speed of the ground.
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
      -- The toe stays above the ground while the heel goes up.
      if a>0 then z=max(z,toe*sin(a)+.7*(1-cos(a))) end
      joint(HOOF+i,ROOT,x,y,z,q.yaw*.3+d*.14,a,0)
      local hx,hy,hz=place(HOOF+i,-2.2,0,6)
      local sx,sy,sz=place(HIPS,.2,d*3.6,-.6)
      reach(THIGH+i,SHIN+i,sx,sy,sz,hx,hy,hz,UP,LOW,1,d*.3,.12*max(0,-9-q.z)-.2)
      x,y,z=place(HIPS,i==0 and 4.4 or -4,0,1.8)
      spot(CLOTH+i,ROOT,x+(i==0 and .8+gait*2*abs(sin(TAU*p.step)) or -.8-gait*(2.4+1.6*p.run)),y+.7*sin(slow*2+i),max(.8,z-10+gait*(1+p.run)))
    end
    joint(TAIL,HIPS,-4.4,0,-.8,pi+q.tc*.4+.12*sin(slow*2)*q.ts,-q.tl-.9,0)
    for i=1,4 do joint(TAIL+i,TAIL+i-1,4.9,0,0,q.tc*.42+.24*sin(slow*2-i*.9)*q.ts+.18*gait*sin(TAU*p.step-i*.8),-q.tb*1.2*(i<4 and 1 or -.2),0) end
  end
  local function head()
    joint(NECK,CHEST,2,0,3.6,q.ny,q.np-q.pitch-q.bend,0)
    joint(HEAD,NECK,0,0,5.6,q.hy,q.hp-q.np,q.ht)
    joint(JAW,HEAD,.7,0,-2,0,.1+q.jaw*.62,0)
    spot(EYES,HEAD,0,0,0) spot(HEART,CHEST,0,0,0) spot(EMBER,HIPS,4.5,0,2.4)
    joint(MAW,HEAD,2.6,0,-2.2-.8*q.jaw,0,.1+q.jaw*.3,0) stretch(MAW,1,1,.5+.7*q.jaw)
    local live=min(1,q.heat*1.5)
    Z[EYES],Z[MAW],Z[HEART],Z[EMBER]=live*(1+.25*max(0,q.heat-1)),live,min(1.7,q.heat),min(1.25,q.heat)
  end
  -- The flames of the blade burn up. In a blow they stay behind it.
  local function burn()
    Z[EDGE]=q.fire>.04 and 1 or 0
    local back=N[EDGE*12+9]>0 and -1 or 1
    for i=0,3 do
      local g=slow*(9+i%3*2)+i*2.1+u*(3+i%2)
      local x,y,z=place(EDGE,.16+.24*i,back,(1-i%2*2)*(i==3 and .3 or 1.2))
      local l=(4.8+1.3*sin(g))*size
      local dx,dy,dz=(-.35-.6*gait+.3*sin(g*2))*l,.3*cos(g)*l,l
      if late>0 then local v=1.15*late dx,dy,dz=dx*(1-late)+(px[i]-x)*v,dy*(1-late)+(py[i]-y)*v,dz*(1-.6*late)+(pz[i]-z)*v end
      aim(BURN+i,ROOT,x,y,z,dx,dy,dz) stretch(BURN+i,max(.5,min(6+3.6*i,sqrt(dx*dx+dy*dy+dz*dz))),1,1)
      Z[BURN+i]=size
    end
  end
  -- The streak follows the arc of the weapon around the shoulder.
  local function trail(on)
    if not on then for j=0,3 do Z[TRAIL+j]=0 end return end
    local sx,sy,sz=place(CHEST,-.2,-8,3.2)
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
  local function mane(p,count)
    for i=0,count-1 do
      local e=tongues[i+1]
      flame(MANE+i,e[1],e[2],e[3],e[4],e[5]*(.3+.7*q.fire),e[7]*size,-e[6]-.9*gait,.3*(i%2*2-1)*(i==MANES-1 and 0 or 1),1,slow*(10+i%3)+i*1.9+u*(4+i%3))
      Z[MANE+i]=e[7]*size
    end
    for i=0,1 do
      local v=p.time*.75+u*.32+i*.45
      v=v-floor(v)
      local x,y,z=place(CHEST,-4+i*1.5,0,6)
      spot(SPARK+i,ROOT,x-v*(5+16*gait)+1.6*sin(v*9+i),y+3*sin(v*7+i*2),z+4+22*v)
      Z[SPARK+i]=q.fire>.3 and v<.9 and 1 or 0
    end
  end
  -- The chain hangs from the left hand. In a throw it turns above the head, flies along a line and comes back.
  -- vx,vy,vz is the way back to the last place of the hand.
  local function links(at,vx,vy,vz)
    local x,y,z=place(HAND,1,0,0)
    local ring=u*3.2/max(.2,at)
    local long=LINK*q.cl
    for i=0,6 do
      local v=slow*4-i*.7
      local dx,dy,dz=-.07*i-.5*gait*(.3+i*.14)+.16*sin(v)*(1+gait)+vx*.05*i,.1*sin(v+1)+vy*.05*i,-1+vz*.05*i
      if q.whirl>0 then local g=ring-i*.24 dx,dy,dz=mix(dx,1.6*cos(g),q.whirl),mix(dy,1.6*sin(g),q.whirl),mix(dz,.25,q.whirl) end
      if q.cast>0 then dx,dy,dz=mix(dx,1,q.cast),mix(dy,.05*sin(v),q.cast),mix(dz,q.ce-(q.cl<1.6 and .1*(i-3) or 0),q.cast) end
      local l=1/sqrt(dx*dx+dy*dy+dz*dz)
      dx,dy,dz=dx*l,dy*l,dz*l
      -- A link on the ground lies flat. The heavy end is a ball, so its middle is higher.
      local least,len=.8,long
      if i==6 then least,len,z=2.2,1.6,max(z,2.2) end
      if z+dz*len<least then
        dz=max(-1,min(1,(least-z)/len))
        l=sqrt(max(0,1-dz*dz)/max(1e-4,dx*dx+dy*dy))
        dx,dy=dx*l,dy*l
      end
      aim(CHAIN+i,ROOT,x,y,z,dx,dy,dz)
      x,y,z=x+dx*long,y+dy*long,z+dz*long
      if i<6 then stretch(CHAIN+i,q.cl,1,1) Z[CHAIN+i]=min(1,max(0,q.fire*7-i)) end
    end
  end
  local function left(q) local yaw=q.yaw+q.twist return arm(0,q,q.lx,q.ly,q.lz,q.le,cos(yaw),sin(yaw)) end
  -- A picture has a depth of 250 to both sides, and a part that goes farther vanishes. Bring far parts closer and keep their order.
  local function closer()
    for i=11,LAST*12+11,12 do
      local z=N[i]
      if z>160 then N[i]=160+(z-160)*.4 elseif z<-160 then N[i]=-160+(z+160)*.4 end
    end
  end
  local function move(s,p)
    local m=s.m
    -- The body and its wings are high, so their depth goes to the camera. Move the figure back to the middle of the range.
    N[11]=N[11]-14*Rig.k
    local w,h,f=p.wind,p.hit,p.follow
    gait,slow,u,long,toe=p.pace*(1-p.fall),TAU*p.time*.25,TAU*(p.u or 0),m.long,m.ice and 4.7 or 2.1
    -- During a blow, the flames of the blade and the links of the chain stay behind. They need the places of the last moment.
    late=h>0 and 1 or max(0,(f-.7)/.3)
    local vx,vy,vz=0,0,0
    local phase=1
    if late>0 then
      local a,b,c
      a,b,c,phase=Poses.before(w,h,f,.38)
      posture(old,s,p,a,b,c)
      upper(old) armed(old,m.ice)
      if not m.ice then for i=0,3 do px[i],py[i],pz[i]=place(EDGE,.16+.24*i,0,0) end end
      tx,ty,tz=place(SWORD,TIP,0,0)
      vx,vy,vz=left(old)
    end
    posture(q,s,p,w,h,f)
    size=min(1.35,.35+.65*q.fire)*min(1,q.fire*4)
    s.fire=size
    upper(q) armed(q,m.ice)
    local lx,ly,lz=left(q)
    joint(HAND,LOWER,FORE+.4,0,0,0,.2-.5*q.cast,0)
    head() below(p) trail(late>0 and phase<0)
    if m.ice then Poses.drift(MANE,6,q.x-1,q.y,(13+2*gait)*(1-.25*p.fall),5*gait,.5*(1-.4*p.fall),p.time) else burn() mane(p,m.flames) end
    if late>0 then vx,vy,vz=(vx-lx)*late,(vy-ly)*late,(vz-lz)*late end
    if m.chain then links(p.at or 1,vx,vy,vz) end
    if m.wing then
      -- The wings turn less than the chest, so none of them hides the body.
      local turn,tilt=.75*(q.yaw+q.twist)*q.wo,q.wt+.7*(q.pitch+q.bend)
      for i=0,1 do Wings.place(m.wing,i,q.wo-.02*i,q.wr,q.wl+.03*i,q.wa+(1-2*i)*turn,q.wc,(p.air or 0)<.5,tilt) end
    end
    closer()
  end
  M.fiend={build=build,move=move,acts={'flinch','roar','heavy','sweep','throw','wing','stomp','kneel','takeoff','land','raise','breath','dive','leap','charge','look','shake'},idle={{'look',2.8},{'shake',1.5}}}
  end
end

function P.motion(T)
  T.clocks.fiend=1.1
end

function P.cast(add)
  add('balewing','fiend',{c=0x6e262c,front=0x84322e,dark=0x35202a,fur=0x2c1c26,horn=0x54403e,tip=0xdcc89c,wings=0x6e1c26,wingKind='torn',wingBone=0x3a1a22,chain=true,k=2.3},230,170)
  add('grimbrand','fiend',{c=0x4a3038,front=0x7c3026,dark=0x2a1c26,fur=0x241a22,horn=0x5c4a48,tip=0xf4c04a,band=0xe0a02c,crown=true,broad=1.55,wings=0x5e1a26,wingKind='torn',wingBone=0x3c222c,wingSpan=.96,chain=true,k=2.45},240,180)
  add('rime_fiend','fiend',{c=0x5684b4,front=0x7aa8d0,dark=0x2e4874,fur=0xa9c0da,back=0xb9cde2,ice=0x9ad2f6,tip=0xd6f2ff,cloth=0x38466a,band=0x454a68,fire2=0x7fe0ff,fire3=0xd8fcff,crack=0x8fe4ff,k=1.8},170,140)
end
return P
