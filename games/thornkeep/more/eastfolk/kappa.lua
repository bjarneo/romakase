-- The kappa: a wrestler of the rivers and a joker with manners. The water in the dish on his head is his strength,
-- so he keeps his head level in each movement except the bow.
local sin,cos,pi,max,min,abs,sqrt,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor
return function(M,kit,H)
  local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
  local limb,egg,ball,dot,bond,tri=Rig.limb,Rig.egg,Rig.ball,Rig.dot,Rig.bond,Rig.tri
  local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
  local ease,bump,mix,ring,swing,tone,point,reach=H.ease,H.bump,H.mix,H.ring,H.swing,H.tone,H.point,H.reach
  local ink=0x1a1026
  -- Nodes. The left part of a pair comes first. BASE carries the whole body and tips over in a fall.
  local BASE,HIPS,TORSO,SHELL,HEAD,JAW,EYES,LIDS,DISH,WATER,BEAK=1,2,3,4,5,6,7,8,9,10,11
  local ARM,FORE,HAND,THIGH,SHIN,FOOT=12,14,16,18,20,22
  local SNACK,STREAM,RING,DROP,HAIR=24,25,28,30,32
  local HIP,UP,LOW,ARMUP,ARMLOW=9.4,5.4,5.2,6.2,6
  local TREAD,WALK,RUN=6.5,24,40
  local LOCKS=8

  -- The options of a look: c the skin, belly, web, shell, plate, rim, hair, beak, eye, dish, water, and k the size.
  local function build(s,o)
    local m=s.m
    local c=o.c or 0x5f9a4a
    local belly,web=o.belly or 0xd9cf86,o.web or tone(c,1.35)
    local shell,plate,rim=o.shell or 0x4a4a2a,o.plate or 0x7c7440,o.rim or 0xb8a868
    local hair,beak=o.hair or 0x2c2836,o.beak or 0xe8b040
    local water,wet=o.water or 0x8fdcff,o.wet or 0xdcffd8
    m.size,m.tread,m.leg=o.k or .8,TREAD,RUN/13.6/1.26
    m.stride,m.first,m.falls,m.held={WALK,RUN,20,64,3.2},.52,2.2,.45
    m.mouth={BEAK,7,0,-1.4}
    s.node=HIPS
    egg(s,0,0,0,4,4.7,3.5,c) limb(s,-3,0,-1,-6.6,0,-2.4,1.5,.3,c)
    s.node=TORSO
    egg(s,.2,0,4.6,4.3,5,6.2,c) egg(s,1.8,0,4.3,3.4,4,5.4,belly)
    limb(s,5.1,-2.6,3.4,5.1,2.6,3.4,.4,.4,tone(belly,.74))
    limb(s,.8,0,8.8,2.2,0,12,2.8,2.4,c)
    -- The shell with its plates. The dome points to the back.
    s.node=SHELL
    egg(s,1.2,0,0,1.6,7,8,rim) egg(s,0,0,0,3.4,6.2,7.3,shell)
    for i,q in ipairs{{0,4.8,2.1,2},{0,.1,2.5,2.3},{0,-4.7,2.1,2},{3.7,2.6,1.7,2.1},{-3.7,2.6,1.7,2.1},{3.7,-2.5,1.7,2.1},{-3.7,-2.5,1.7,2.1}} do
      local y,z=q[1],q[2]
      egg(s,-3.1*sqrt(1-(y/6.2)^2-(z/7.3)^2),y,z,1.1,q[3],q[4],i<4 and plate or tone(plate,.88))
    end
    -- The head: round eyes that stand out, a short beak, and a ring of hair around the dish.
    s.node=HEAD
    egg(s,0,0,0,5.8,6,5.1,c)
    dot(s,1.4,5.2,1.6,wet,2.5,2,2) dot(s,-3.6,4.2,1.4,wet,2.5,1,2)
    s.node=BEAK
    egg(s,5.4,0,-1.5,3.4,3,1.7,beak) limb(s,7.4,0,-1.6,9.2,0,-3,1.4,.4,beak)
    for d=-1,1,2 do dot(s,7.4,d*1.2,-.5,ink,2.5,1,1) end
    s.node=JAW
    egg(s,4.6,0,-.5,3,2.6,1.2,tone(beak,.82)) egg(s,4.2,0,.3,2.6,2,.7,0x9a2c3c)
    s.node=EYES
    for d=-1,1,2 do ball(s,3.3,d*3.5,1.5,2.4,o.eye or 0xfff2b0) egg(s,4.95,d*4.1,2.05,.95,1,1.15,ink) end
    s.node=LIDS
    for d=-1,1,2 do ball(s,3.2,d*3.5,1.5,2.45,tone(c,1.12)) limb(s,5.4,d*2,1.3,4.7,d*5.3,1.3,.4,.4,ink) end
    for i=0,LOCKS-1 do
      local a=(i+.5)*TAU/LOCKS
      bond(s,HEAD,-.6+cos(a)*3.7,sin(a)*3.7,4,HAIR+i,0,0,0,1.7,.3,i%2==0 and hair or tone(hair,1.4))
    end
    s.node=DISH
    egg(s,0,0,0,4.7,4.7,1.3,o.dish or 0xe9e0bc) egg(s,0,0,.7,3.6,3.6,.9,0x54583f)
    s.node=WATER
    egg(s,0,0,.9,3.8,3.8,.9,water,true) dot(s,-1.2,1.2,1.7,0xffffff,3,3,1)
    -- The limbs with webs between the fingers and the toes.
    for i=0,1 do
      local d=1-2*i
      s.node=ARM+i limb(s,.2,0,0,6.2,0,0,2.1,1.5,c)
      dot(s,1.4,d*1.2,1.4,wet,2.5,2,1)
      s.node=FORE+i limb(s,0,0,0,5.8,0,0,1.55,1.35,c)
      s.node=HAND+i
      for k=-1,1 do limb(s,.2,k*.7,0,4.9-abs(k)*.6,k*2.7,-.5,1.3,.65,c) end
      for k=-1,1,2 do tri(s,{.4,0,-.1},{4.7,0,-.5},{4.1,k*2.6,-.5},web,.3) end
      s.node=THIGH+i limb(s,0,0,0,5.2,0,0,2.7,2.1,c)
      s.node=SHIN+i limb(s,0,0,0,5,0,0,2.1,1.5,c)
      s.node=FOOT+i egg(s,2.2,0,-.5,3.1,2.8,.9,web)
      for k=-1,1 do limb(s,.2,k*.5,0,5.4-abs(k)*.7,k*2.6,-.7,1.2,.65,c) end
    end
    -- The cucumber. Its bitten end is at the origin.
    s.node=SNACK
    limb(s,.5,0,0,9.4,0,0,1.6,1.4,0x2b6a2e) ball(s,0,0,0,1.4,0xe2f6bc)
    -- The water that runs out of the dish, drops, and rings on the water.
    for i=0,1 do bond(s,STREAM+i,0,0,0,STREAM+1+i,0,0,0,1.1-i*.1,1-i*.2,water,true) end
    for i=0,1 do s.node=DROP+i ball(s,0,0,0,.9,water,true) end
    H.foam(s,RING,{{.1,1.6,3},{3.2,4.7,3}},.72) H.foam(s,RING+1,{{1.6,3.1,3},{4.7,6.2,3}},.72)
  end

  -- Key poses --------------------------------------------------------------------
  -- The hands move in the axes of the upper body. out moves the head out of the shell or into it.
  local q,feet,pose,rest,go=H.actor({x=0,y=0,z=0,hiproll=0,yaw=0,pitch=.32,roll=0,out=0,hy=0,hp=-.1,ht=0,jaw=0,lid=0,sh=0,
    lx=6,ly=8.6,lz=1,rx=6,ry=-8.6,rz=1,lw=.5,rw=.5,le=.5,re=.5,lt=0,rt=0,fan=0,hang=0,knee=0,snack=0,bite=0},{.8,5,0,-1,5,0})
  local K={
    -- The light blow is a slap with a wide hand.
    lift=pose{x=-1.2,z=-.4,yaw=-.55,pitch=.3,hy=.45,jaw=.5,rx=-1,ry=-12.5,rz=10,rw=-.9,lx=8,ly=5,lz=3,fan=.2},
    cut=pose{x=3,z=-1.4,yaw=.65,pitch=.52,hy=-.45,jaw=1,rx=13.4,ry=-1,rz=5.4,rw=-.1,lx=-2,ly=10,lz=3},
    -- The stamp of a wrestler: the hands are on the knees, and one leg goes far out to the side.
    squat=pose{z=-3,pitch=.34,jaw=.1,lx=4.4,ly=8.6,lz=-1,rx=4.4,ry=-8.6,rz=-1,lw=.9,rw=.9,le=1,re=1},
    raise=pose{y=4,z=.8,pitch=.24,roll=-.5,hiproll=-.42,ht=.24,jaw=.3,lx=4,ly=7.6,lz=-1.6,rx=4,ry=-9.4,rz=1.4,lw=.9,rw=.9,le=1,re=1},
    stamp=pose{z=-4.4,pitch=.5,jaw=1.1,lx=5,ly=9.4,lz=-1.8,rx=5,ry=-9.4,rz=-1.8,lw=.9,rw=.9,le=1,re=1,sh=-.5},
    -- The roar is a croak. The head goes into the shell, and then the long neck shoots out and the arms go back.
    duck=pose{x=-1.4,z=-3.6,pitch=.3,out=-4.2,hp=.1,lid=1,lx=6,ly=4.4,lz=4,rx=6,ry=-4.4,rz=4,le=1,re=1,sh=.7},
    croak=pose{x=1.6,z=1.4,pitch=.42,out=5,hp=-.34,jaw=1.5,lx=-6,ly=9.6,lz=5.4,rx=-6,ry=-9.6,rz=5.4,lw=-.9,rw=-.9,le=.1,re=.1,sh=-.4,fan=1},
    -- He makes himself as large as he can.
    threat=pose{x=.6,z=1.6,pitch=-.12,out=2.6,jaw=1.3,lx=2.6,ly=14,lz=14,rx=2.6,ry=-14,rz=14,lw=-.7,rw=-.7,le=.2,re=.2,sh=1,fan=1},
    -- The grab: wide arms close around the hero.
    open=pose{x=-2,z=-2,pitch=.26,jaw=.6,lx=6,ly=13,lz=8,rx=6,ry=-13,rz=8,lw=-.4,rw=-.4,le=.8,re=.8,fan=.5},
    clutch=pose{x=4.6,z=-2,pitch=.56,out=1.4,jaw=.2,lx=12.4,ly=1.6,lz=6.4,rx=12.4,ry=-1.6,rz=3.6,lw=.2,rw=.2,le=1.2,re=1.2},
    -- The push with both palms.
    load=pose{x=-3,z=-3,pitch=.16,jaw=.1,lx=.6,ly=7.4,lz=6.4,rx=.6,ry=-7.4,rz=6.4,lw=-1.1,rw=-1.1,le=.9,re=.9,sh=-.3},
    push=pose{x=5.4,z=-1.2,pitch=.5,out=1,jaw=1.2,lx=13.8,ly=3.4,lz=8.6,rx=13.8,ry=-3.4,rz=8.6,lw=-1.3,rw=-1.3,fan=.4},
    -- The jump starts from a deep crouch, and the arms and the legs spread in the air.
    fold=pose{x=-.6,z=-4.8,pitch=.62,jaw=.1,lx=9.4,ly=3.6,lz=-.8,rx=9.4,ry=-3.6,rz=-.8,lw=-.3,rw=-.3},
    fly=pose{x=1,z=2,pitch=.75,out=1,jaw=.6,lx=12,ly=6,lz=8,rx=12,ry=-6,rz=8,lw=-.2,rw=-.2,fan=.7,lt=.9,rt=.9},
    land=pose{x=.6,z=-4.6,pitch=.7,jaw=.5,lx=10.6,ly=6,lz=-1.4,rx=10.6,ry=-6,rz=-1.4,lw=-.2,rw=-.2,sh=-.4},
    -- The bow: he stands straight, and then he bends until the dish looks at the ground.
    stand=pose{x=-.6,z=.9,pitch=.04,hp=.06,lx=2.4,ly=6,lz=-2.8,rx=2.4,ry=-6,rz=-2.8,lw=.1,rw=.1,le=.1,re=.1},
    bend=pose{x=-3.4,z=.6,pitch=1.3,out=.6,hp=1.75,lid=1,lx=7.4,ly=5.4,lz=1.4,rx=7.4,ry=-5.4,rz=1.4,lw=.3,rw=.3,le=.2,re=.2,hang=1},
    shock=pose{z=.4,pitch=.12,hp=-.1,jaw=1.2,lx=2.6,ly=5.6,lz=17,rx=2.6,ry=-5.6,rz=17,lw=.3,rw=.3,le=1,re=1,sh=.8,fan=.4},
    -- Without water he can hardly stand, and he holds his head.
    weak=pose{z=-2.6,pitch=.5,hp=.34,ht=.12,jaw=.35,lid=1,lx=5,ly=5.2,lz=13.4,rx=5,ry=-5.2,rz=13.4,lw=.5,rw=.5,le=1.1,re=1.1,hang=.4},
    kneel=pose{x=-3.4,z=-4.4,pitch=.95,out=1,lx=9.4,ly=6.6,lz=-1.2,rx=9.4,ry=-6.6,rz=-1.2,lw=-.5,rw=-.5,knee=.6},
    dip=pose{x=-3.4,z=-3.4,pitch=1.34,out=2,hp=1.5,lid=1,lx=9.6,ly=7,lz=2.6,rx=9.6,ry=-7,rz=2.6,lw=-.7,rw=-.7,knee=.6,hang=1},
    full=pose{z=.8,pitch=0,hp=-.02,jaw=.8,lx=3,ly=11.4,lz=12.6,rx=3,ry=-11.4,rz=12.6,lw=-.5,rw=-.5,sh=.6,fan=.7},
    eat=pose{z=-1.2,pitch=.2,hp=.1,lx=8.6,ly=2.2,lz=7.4,rx=10,ry=-2.6,rz=7,lw=-.5,rw=-.5,le=1,re=1,snack=1},
    -- He lies on the front in the water, and his head is in the shell as far as it goes.
    float=pose{x=-8.4,z=-4.8,pitch=1.42,out=-4,hp=0,lx=4,ly=7,lz=2,rx=4,ry=-7,rz=2,lw=0,rw=0},
    sit=pose{x=-2.4,z=-6.2,pitch=.2,lx=6.4,ly=6.6,lz=.6,rx=6.4,ry=-6.6,rz=.6,lw=.7,rw=.7,le=.5,re=.5,knee=1},
    wave=pose{y=1,z=1.6,yaw=.1,pitch=.04,roll=-.14,ht=-.18,jaw=.7,sh=.6,rx=1.4,ry=-10.6,rz=20.6,rw=-.3,re=.1,lx=3,ly=8,lz=-1.6,fan=.5},
    -- He holds his belly and points at the hero. Then he bends and beats his knee.
    laugh=pose{x=-1.4,z=.8,pitch=-.24,out=1,hp=-.34,jaw=1.3,lid=1,lx=6,ly=3,lz=3.4,rx=12.8,ry=-8,rz=6.6,lw=.4,rw=0,le=1,re=.1},
    slap=pose{x=-.6,z=-2.6,pitch=.66,out=1,hp=.06,jaw=1.3,lid=1,lx=6,ly=3,lz=3.4,rx=7.4,ry=-7.6,rz=3,lw=.4,rw=.5,le=1,re=.9},
    -- His head goes back into the shell, and his arms cover the rest.
    hurt=pose{x=-3.4,z=-2.4,pitch=.2,out=-4.4,hp=.12,lid=1,jaw=.1,lx=7,ly=4,lz=9.4,rx=7,ry=-4,rz=8,lw=-.6,rw=-.6,le=1,re=1,sh=.8},
    tip=pose{pitch=.24,rx=1.4,ry=-6.2,rz=19.6,rw=1,re=1.3,ht=.1,lx=6,ly=7.4,lz=1,jaw=.1},
    itch=pose{pitch=.46,yaw=-.2,hy=.4,rx=-5.4,ry=-8,rz=7.4,rw=.4,re=.6,lx=7,ly=7,lz=1,jaw=.3},
    flail=pose{x=-1.6,z=.4,pitch=-.2,jaw=1.3,lx=1,ly=13,lz=13,rx=5,ry=-13,rz=8,lw=-.5,rw=-.5,sh=1,fan=.8},
    dead=pose{z=-.6,pitch=.12,hp=-.2,ht=.25,jaw=.8,lid=1,lx=8.6,ly=9,lz=6.4,rx=7.6,ry=-10,rz=4.4,lw=.9,rw=.8,le=.3,re=.3,hang=.7}
  }
  K.lift.feet,K.cut.feet={-.6,5,0,-2.6,5,0},{4.6,5,0,-3,5.2,0}
  K.squat.feet,K.raise.feet,K.stamp.feet={1,8,0,1,8,0},{.4,3.4,0,3,14,12},{1.2,8.6,0,1.2,9.2,0}
  K.threat.feet={1,7,0,-.6,7,0}
  K.open.feet,K.clutch.feet={-1,6.4,0,-3,6.2,0},{5,6,0,-2.6,6.4,0}
  K.load.feet,K.push.feet={-.6,6,0,-4.6,5.8,0},{6,5.2,0,-3.4,5.6,0}
  K.fold.feet,K.fly.feet,K.land.feet={1,6.6,0,1,6.6,0},{-6.6,3.6,3.4,-7.6,3.6,2.6},{1.6,7,0,1.2,7,0}
  K.stand.feet={0,2.7,0,0,2.7,0} K.bend.feet=K.stand.feet
  K.weak.feet={1.6,4.4,0,-.6,4.4,0}
  K.kneel.feet={-1.4,5.6,0,-2.4,5.6,0} K.dip.feet=K.kneel.feet
  K.eat.feet,K.sit.feet={1.4,5.6,0,-.4,5.6,0},{5.2,6.4,0,4.8,6.4,0}
  K.laugh.feet={1.4,6.2,0,-1.2,6.2,0} K.slap.feet=K.laugh.feet
  K.hurt.feet,K.flail.feet={-1.6,5,0,-4.2,5.2,0},{2.6,6,2,-3,5,0}
  K.dead.feet={5,6.6,5.4,4,7,3.6}

  -- The state of this picture: the water in the dish, the water that runs out, the rings, the drops, and how deep he is in the river.
  local wet,flow,wave,rings,splash,deep=true,0,0,0,0,0

  -- The movements. k is the weight, u the progress, and stand is 0 for a body that walks on.
  local moves={}
  function moves.heavy(k,u,p,stand)
    local w,h,f=swing(p)
    go(K.load,k*w,stand) go(K.push,k*min(1,h+f),stand)
    q.z=q.z+.25*sin(TAU*10*u)*w*k
  end
  function moves.stomp(k,u,p,stand)
    local w,h,f=swing(p)
    local t=u/max(.05,(p.at or 1)<1 and p.at or .5)
    go(K.squat,k*min(1,3*w),stand) go(K.raise,k*w*ease(.32,.66,t),stand) go(K.stamp,k*min(1,h+f),stand)
    q.z,q.sh=q.z+.6*sin(26*f)*f*k,q.sh-.6*h*k
  end
  function moves.threat(k,u,p,stand)
    local a,b=k*bump(0,.14,.2,.34,u),k*bump(.18,.32,.82,1,u)
    go(K.fold,a*.8,stand) go(K.threat,b,stand)
    -- He hisses and shakes his hands.
    local s=sin(TAU*9*u)*b
    q.ly,q.ry,q.jaw,q.roll=q.ly+.7*s,q.ry+.7*s,q.jaw+.1*s,q.roll+.12*sin(TAU*2*u)*b
  end
  function moves.roar(k,u,p,stand)
    local a,b=k*bump(0,.16,.2,.28,u),k*bump(.2,.28,.84,1,u)
    go(K.duck,a,stand) go(K.croak,b,stand)
    -- Three croaks. The neck moves with each one, and drops fly from the dish.
    local s=.5-.5*math.cos(TAU*3*max(0,min(1,(u-.28)/.54)))
    q.jaw,q.out,q.sh=q.jaw-.8*s*b,q.out-1.8*s*b,q.sh+.7*s*b
    if u>.28 and u<.8 then rings=b end
  end
  function moves.grab(k,u,p,stand)
    local w,h,f=swing(p)
    go(K.open,k*w,stand) go(K.clutch,k*min(1,h+f),stand)
    q.yaw,q.z=q.yaw+.3*sin(16*f)*f*k,q.z-.8*f*k
  end
  function moves.leap(k,u,p,stand)
    -- The rules gather for .3 of the time until the landing.
    local at=(p.at or 1)<1 and p.at or .79
    local v=(u/at-.3)/.7
    local gone,back=ease(-.08,.05,v),ease(.84,1,v)
    go(K.fold,k*ease(-.42,-.12,v)*(1-gone),stand) go(K.fly,k*gone*(1-back),stand)
    go(K.land,k*back*(1-ease(.35,1,(u-at)/(1-at))),stand)
  end
  function moves.bow(k,u,p,stand)
    local a,b,c=k*bump(0,.13,.94,1,u),k*bump(.15,.33,.6,.74,u),k*bump(.72,.8,.92,1,u)
    go(K.stand,a,stand) go(K.bend,b,stand) go(K.shock,c,stand)
    q.yaw=q.yaw+.25*sin(TAU*8*u)*c
    -- The water leaves the dish while he is polite.
    if p.start~=1 and k>.05 then
      wet=u<.42
      flow=bump(.36,.42,.52,.62,u)
      splash,wave=bump(.4,.44,.66,.76,u),(u-.4)/.34
    end
  end
  function moves.weak(k,u,p,stand)
    go(K.weak,ease(0,1,k),stand)
    local t=TAU*p.time*.25
    local s,c=sin(t),cos(t)
    q.y,q.roll,q.ht,q.hy=q.y+2.2*s*k,q.roll+.16*s*k,q.ht+.2*sin(t-.6)*k,q.hy+.24*c*k
    q.x,q.pitch,q.z=q.x+1.2*sin(2*t)*k,q.pitch+.1*sin(2*t-.5)*k,q.z-.8*abs(c)*k
  end
  function moves.refill(k,u,p,stand)
    local a,b,c=k*bump(0,.16,.62,.76,u),k*bump(.16,.32,.5,.64,u),k*bump(.7,.82,.9,1,u)
    go(K.kneel,a,stand) go(K.dip,b,stand) go(K.full,c,stand)
    q.jaw=q.jaw+.2*sin(TAU*6*u)*c
    if p.start==1 and k>.05 then wet=u>.44 end
    splash,wave=bump(.26,.32,.6,.7,u)*k,(u-.26)/.24
    rings=bump(.7,.72,.95,1,u)*k
  end
  function moves.eat(k,u,p,stand)
    go(K.eat,k*bump(0,.14,.88,1,u),stand)
    -- Three bites. The head goes to the cucumber, and then he chews.
    local at=(u-.2)/.2
    local n=max(0,min(2,at-at%1))
    local g=at-n
    local bite=at>=0 and at<3 and bump(0,.22,.3,.46,g) or 0
    q.jaw=q.jaw+k*(bite*1.1+(g>.4 and at<3.4 and at>0 and .28*(1+sin(TAU*3*g)) or 0))
    q.out,q.hp=q.out+2.2*bite*k,q.hp+.14*bite*k
    q.bite=max(0,min(1,(at<0 and 0 or n+(g>.26 and 1 or 0))/3))
    q.snack=u>.05 and u<.8 and k or 0
    -- The last piece is a joy.
    q.ht=q.ht+.2*sin(TAU*3*u)*bump(.78,.82,.88,.96,u)*k
    if k>.5 and u>.8 and u<.93 then q.lid=1 end
  end
  function moves.swim(k,u,p,stand)
    -- He bends into the water, and it closes over all of him except the dish, the eyes and the shell. The drops fly while he moves.
    deep=ease(.15,1,k)
    go(K.fold,.8*bump(0,.3,.35,.7,k),stand) go(K.float,deep,1)
    rings=k<.95 and bump(.2,.4,.6,.9,k) or 0
  end
  function moves.sit(k,u,p,stand)
    go(K.sit,ease(0,1,k),stand)
    local t=TAU*p.time*.25
    q.hy,q.ht,q.pitch=q.hy+.4*sin(t)*k,q.ht+.08*sin(2*t)*k,q.pitch+.03*sin(2*t)*k
  end
  function moves.wave(k,u,p,stand)
    local w=k*bump(0,.18,.82,1,u)
    go(K.wave,w,stand)
    local s=sin(TAU*4*u)*w
    q.ry,q.rz,q.roll,q.ht=q.ry+3*s,q.rz-abs(s)*.8,q.roll+.05*s,q.ht-.08*s
  end
  function moves.laugh(k,u,p,stand)
    local w=k*bump(0,.14,.86,1,u)
    local bend=bump(.36,.46,.64,.74,u)*w
    go(K.laugh,w,stand) go(K.slap,bend,stand)
    -- Each laugh throws the shoulders up. In the bend the hand goes up and down with it.
    local s=abs(sin(TAU*4*u))*w
    q.z,q.hp,q.jaw,q.sh=q.z+.9*s,q.hp-.1*s,q.jaw-.45*s,q.sh+.8*s
    q.rz,q.roll=q.rz+.7*s+4.6*s*bend,q.roll+.08*sin(TAU*2*u)*w
  end
  function moves.flinch(k,u,p,stand)
    go(K.hurt,k*bump(0,.16,.5,1,u),stand)
    q.roll=q.roll+.2*ring(.1,1,2,u)*k
  end
  function moves.look(k,u)
    local a,b=bump(.02,.18,.4,.54,u)*k,bump(.46,.62,.84,1,u)*k
    q.hy,q.yaw,q.out=q.hy+.8*a-.8*b,q.yaw+.14*a-.14*b,q.out+1.6*(a+b)
    q.ht=q.ht+.16*a-.12*b
  end
  function moves.tip(k,u,p,stand)
    -- One finger feels how much water there is.
    local w=k*bump(0,.26,.76,1,u)
    go(K.tip,w,stand)
    local s=bump(.3,.4,.5,.6,u)*w
    q.rz=q.rz-1.4*s
    if k>.5 then q.lid=u>.36 and u<.62 and 1 or 0 end
  end
  function moves.scratch(k,u,p,stand)
    local w=k*bump(0,.2,.8,1,u)
    go(K.itch,w,stand)
    local s=sin(TAU*7*u)*w
    q.rz,q.roll,q.ht=q.rz+1.6*s,q.roll-.05*s,q.ht+.05*s
  end

  -- He walks low and quickly, with a swing of the hips. a is the place in the cycle.
  local walk=H.plain(function(p,gait,a)
    local run=p.run
    q.lt,q.rt=H.steps(feet,p,gait,WALK+(RUN-WALK)*run,.6-.2*run,2.6+2.2*run,TREAD,.4,4.6-1.2*run)
    run=run*max(0,cos(p.turn or 0))
    local w=1-.4*run
    q.y=q.y+1.2*w*sin(a+.5)*gait
    q.z=q.z+(-.7-.9*run+(.5+.9*run)*cos(2*a-1.5-.6*run))*gait
    q.hiproll,q.roll,q.yaw=q.hiproll+.12*w*sin(a+.5)*gait,q.roll-.08*w*sin(a+.3)*gait,q.yaw+.24*cos(a)*gait
    q.pitch,q.out=q.pitch+(.06+.3*run)*gait,q.out+(.4+1*run)*gait
    q.hy=q.hy-.22*cos(a)*gait
    local s=cos(a)
    q.lx,q.lz=q.lx-(3.4+3.2*run)*s*gait,q.lz+(.8*abs(s)+2.6*run)*gait
    q.rx,q.rz=q.rx+(3.4+3.2*run)*s*gait,q.rz+(.8*abs(s)+2.6*run)*gait
    q.lw,q.rw=q.lw+.3*s*gait,q.rw-.3*s*gait
  end)

  -- The fall: he goes over on his shell. There he swings from his head to his feet and turns a little.
  -- The shell is an egg, so its centre goes up while it swings. Return the place, the turn and the lean of the body.
  local CX,CZ=-3.6,HIP+7.4
  local tumble=H.plain(function(fall,fell)
    local down=ease(.12,.36,fall)
    down=down*down*(1.5-.5*down)
    local g=max(0,(fall-.33)/.67)
    local rock=.62*sin(TAU*3.1*g)*(1-g)*(1-g)
    local float=0
    if fell=='swim' then
      -- He goes under. Then he comes up on his shell, and the water carries him.
      if fall<.18 then
        go(K.float,1,1)
        deep=1
        return 0,-10*ease(0,.16,fall),0,0,1
      end
      down,rock,float=1,.4*rock,-2.4-12*(1-ease(.18,.36,fall))+1.6*sin(TAU*2.4*g)*(1-g)*(1-g)
      go(K.dead,1,1)
    elseif fell=='sit' then
      -- He goes over from his seat.
      go(K.sit,1,1) go(K.flail,.45*bump(0,.12,.3,.5,fall),0) go(K.dead,ease(.2,.42,fall),1)
    else go(K.flail,bump(0,.12,.3,.5,fall),1) go(K.dead,ease(.24,.46,fall),1) end
    -- The arms and the legs follow the swing with their own weight.
    local late=.62*sin(TAU*3.1*g-1.1)*(1-g)*(1-g)
    q.lx,q.rx,q.lz,q.rz=q.lx+3*late,q.rx+3*late,q.lz-4*late,q.rz-4*late
    feet[1],feet[4],feet[3],feet[6]=feet[1]+3*late,feet[4]+3*late,feet[3]-4*late*down,feet[6]-4*late*down
    q.hy=q.hy+.5*late
    local tilt=-pi/2*down+rock
    local s,c=sin(tilt),cos(tilt)
    local h=sqrt((3.4*s)^2+(7.3*c)^2)+.9
    local z=(h-(-s*CX+c*CZ))*down+float
    return (6+9*rock)*down,z,-.7*ease(.3,1,fall),tilt,down
  end)

  local hips,fromHips=H.frame(HIPS,BASE)
  local lower=H.plain(function(hz)
    hips(q.x,q.y,hz,0,q.pitch*.4,q.hiproll)
    for i=0,1 do
      local d,n=1-2*i,i*3
      local sx,sy,sz=fromHips(.4,d*2.9,-.6)
      local foot=i==0 and q.lt or q.rt
      local lift=max(0,feet[n+3])
      local _,_,_,wx,wy,wz=reach(BASE,THIGH+i,SHIN+i,sx,sy,sz,feet[n+1]-1.2*sin(max(0,foot)),d*feet[n+2],1.5+lift+2.2*max(0,sin(foot)),UP,LOW,1,d*.8,.2+q.knee)
      joint(FOOT+i,BASE,wx,wy,max(1.3,wz)-.1,d*(.34+.3*q.knee),foot+.4*min(1,lift/5),0)
    end
  end)
  local top=H.plain(function(a,t,gait,still)
    -- The neck is long, and the head stays level, because he guards the water. The head can look to the side, so the lean of
    -- the body is a part of its pitch and a part of its roll.
    local h=q.hy-.6*q.yaw
    local c,s=cos(h),sin(h)
    joint(HEAD,TORSO,3.2+q.out,0,14.4+.4*q.sh-.3*abs(q.out),h,q.hp-q.pitch*c+q.roll*s+.03,q.ht-.8*q.roll*c-q.pitch*s)
    -- In the river the lower half of the head is below the water. A flat egg has that outline.
    joint(JAW,HEAD,0,0,-2-.5*q.jaw,0,.42*q.jaw,0)
    spot(EYES,HEAD,0,0,.9*deep) spot(LIDS,HEAD,0,0,.9*deep) spot(BEAK,HEAD,0,0,0)
    spot(DISH,HEAD,-.6,0,4.7-1.2*deep) spot(WATER,HEAD,-.6,0,4.7-1.2*deep)
    -- The water moves behind the head.
    if wet then joint(WATER,DISH,-.25*sin(2*a)*gait,.3*sin(a)*gait+.2*sin(t*.5)*still,0,0,.05*sin(2*a)*gait,.07*sin(a)*gait) end
    local hang=q.hang
    for i=0,LOCKS-1 do
      local e=(i+.5)*TAU/LOCKS
      local x,y=cos(e),sin(e)
      -- The hair is short over the eyes. In a bow it falls to the front, and in the river it floats on the water.
      local r=(x>.5 and 6.2 or 7.6)+.5*deep
      local high=mix(x>.5 and 4.4 or x>-.2 and 3.4 or 1.6,x>.5 and 3 or .4,deep)
      point(HAIR+i,HEAD,-.6+x*r-(.5+.7*deep)*gait+.25*sin(2*a+i)*gait,y*r+.3*sin(t*.5+i*1.7)*still,high+2.4*hang+.5*gait*abs(cos(a)))
    end
    if deep>0 then stretch(HEAD,1,1,1-.38*deep) end
    local shut=q.lid>.5
    Z[EYES],Z[LIDS],Z[WATER]=shut and 0 or 1,shut and 1 or 0,wet and 1 or 0
  end)
  local arms=H.plain(function()
    local sh=9.2+.7*q.sh
    for i=0,1 do
      local d=1-2*i
      local e=i==0 and q.le or q.re
      reach(TORSO,ARM+i,FORE+i,.8,d*4.9,sh,i==0 and q.lx or q.rx,i==0 and q.ly or q.ry,i==0 and q.lz or q.rz,ARMUP,ARMLOW,-.5-.2*e,d*(.4+e),-.5+.4*e)
      joint(HAND+i,FORE+i,ARMLOW-.2,0,0,0,i==0 and q.lw or q.rw,0)
      stretch(HAND+i,1+.1*q.fan,1+.35*q.fan,1)
    end
  end)
  -- The cucumber, the water that runs, the rings and the drops.
  local extras=H.plain(function(u,t)
    local eats=q.snack>.4
    Z[SNACK]=eats and 1 or 0
    if eats then joint(SNACK,HEAD,9.4-.9*q.out,.2,-2.4,-.5,.2,0) stretch(SNACK,1-.8*q.bite,1,1) end
    local runs=flow>.05
    for i=0,2 do Z[STREAM+i]=runs and .5+.5*flow or 0 end
    if runs then
      -- The water leaves the edge of the dish and falls in an arc to the ground.
      point(STREAM,HEAD,3.4,0,5.6) point(STREAM+1,DISH,4.2,0,3.4) point(STREAM+2,BASE,q.x+17.5,q.y,.6)
      local m,n=(STREAM+1)*12,(STREAM+2)*12
      N[m+3],N[m+7],N[m+11]=mix(N[m+3],N[n+3],.4),mix(N[m+7],N[n+7],.25),mix(N[m+11],N[n+11],.4)
    end
    local on=splash>.05
    for i=0,1 do
      local v=wave+i*.5
      v=v-floor(v)
      Z[RING+i]=on and (1-v)*splash+.2 or 0
      if on then spot(RING+i,BASE,q.x+17.5,q.y,.4) stretch(RING+i,2+7*v,2+7*v,1) end
      Z[DROP+i]=rings>.1 and 1 or 0
      if rings>.1 then
        local g=(u*6+i*.5)%1
        spot(DROP+i,HEAD,1.5-3*i,(1-2*i)*(4.6+2.6*g),4+2*g-9*g*g)
      end
    end
  end)
  -- What is below the water does not show, and rings go out from him. fade is the weight of the rings.
  local river=H.plain(function(v,pace,fade)
    H.dive(HIPS,TORSO,1.6,2.4) H.dive(ARM,FOOT+1,1.6,2.4)
    H.dive(SHELL,DISH,-2,3) H.dive(HAIR,HAIR+LOCKS-1,-2,3)
    -- The arms lie just below the water, so they get thin on the way down and do not disappear at once.
    local dry=1-ease(.55,.95,deep)
    for i=ARM,HAND+1 do Z[i]=dry>.33 and Z[i]*dry or 0 end
    Z[BEAK]=Z[HEAD]*(1-ease(.4,.85,deep)) Z[JAW],Z[WATER]=Z[BEAK],Z[WATER]*Z[DISH]
    for i=0,1 do
      local g=v+i*.5
      g=g-floor(g)
      Z[RING+i]=H.fade(g)*fade
      spot(RING+i,ROOT,-1-(6+10*g)*pace,0,0) stretch(RING+i,(10+8*g)*(1+.25*pace),(8.6+8*g)*(1-.1*pace),1)
    end
  end)

  local function move(s,p)
    local fall,fell=p.fall,H.fell(p)
    local live=1-fall
    local gait=H.gait(p)*live
    local t,a=TAU*p.time,TAU*p.step
    rest()
    wet,flow,wave,rings,splash,deep=p.extra~=1,0,0,0,0,0
    local still=(1-gait)*live
    -- He breathes, and he is never quite still.
    q.z,q.pitch,q.lz,q.rz=q.z+.35*sin(t*.5)*still,q.pitch+.02*sin(t*.5-.7)*still,q.lz+.4*sin(t*.5-.5)*still,q.rz+.4*sin(t*.5-.9)*still
    q.y,q.roll=q.y+.5*sin(t*.25)*still,q.roll+.02*sin(t*.25)*still
    q.lid=p.time%2>1.84 and still>.5 and 1 or 0
    if gait>0 then walk(p,gait,a) end
    local k,u=p.k or 0,p.u or 0
    local stand=(1-gait)*(p.act and p.stand or 1)
    local act=p.act and moves[p.act]
    if act then act(k,u,p,stand) end
    local w,h,f=H.blow(p)
    if w+h+f>0 then go(K.lift,w,stand) go(K.cut,min(1,h+f),stand) end
    local x,z,yaw,tilt,down=0,0,0,0,0
    if fall>0 then
      rings,deep=0,0
      x,z,yaw,tilt,down=tumble(fall,fell)
      if fall>.3 then wet=false end
    end
    -- In the river the whole body goes down, and it turns a little with each stroke.
    local bob=.5*sin(t*.5)*live
    joint(BASE,ROOT,x,0,z+(bob-8.3)*deep,yaw+.1*sin(a)*gait*deep,tilt,0)
    local hz=HIP+q.z
    lower(hz)
    joint(TORSO,BASE,q.x+.3*q.pitch,q.y,hz+1.6,q.yaw,q.pitch,q.roll)
    spot(SHELL,TORSO,-3.6+1.6*deep,0,5.8-3.8*deep)
    top(a,t,gait,still)
    arms()
    extras(p.act=='swim' and k or u,t)
    p.under=max(deep,.5*down)
    if fell=='swim' then
      river(fall*3.4,0,1-ease(.55,.95,fall))
      p.under=1
    elseif deep>0 then river(p.time*.5,gait,ease(.2,.7,deep)) end
  end
  M.kappa={build=build,move=move,
    acts={'flinch','roar','heavy','stomp','threat','grab','leap','bow','weak','refill','swim','eat','sit','wave','laugh','look','tip','scratch'},
    idle={{'look',2.4},{'tip',2.6},{'scratch',2}}}
end
