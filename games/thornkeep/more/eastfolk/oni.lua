-- The oni: a horned giant with an iron club. The hands and the club move in the axes of the upper body.
local sin,cos,pi,max,min,abs=math.sin,math.cos,math.pi,math.max,math.min,math.abs
return function(M,kit,H)
  local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
  local limb,egg,ball,dot,bond=Rig.limb,Rig.egg,Rig.ball,Rig.dot,Rig.bond
  local joint,spot,aim,stretch,Z=Rig.joint,Rig.spot,Rig.aim,Rig.stretch,Rig.Z
  local ease,bump,mix,ring,swing,tone,point,reach,drop=H.ease,H.bump,H.mix,H.ring,H.swing,H.tone,H.point,H.reach,H.drop
  local ink,bone=0x1a1026,0xf1e6c8
  -- Nodes. The left part of a pair comes first. BASE carries the whole body and tips over in a fall.
  local BASE,HIPS,TORSO,HEAD,JAW,EYES,LIDS=1,2,3,4,5,6,7
  local ARM,FORE,HAND,THIGH,SHIN,FOOT=8,10,12,14,16,18
  local CLUB,BARREL,GOURD,ROCK,STREAM,ROPE,HAIR,HEM,BEARD=20,21,22,23,24,25,28,40,48
  local HIP,UP,LOW,ARMUP,ARMLOW=13.2,6.6,6.4,7.4,7.2
  local TREAD,WALK,RUN=8,27,40
  -- The free ends of the hair: the root and the end of each bundle on the head, and its thickness.
  local locks={{-.6,0,4,-3.4,0,10,2},{0,2.4,3.4,-1.4,5.4,8.6,1.9},{0,-2.4,3.4,-1.4,-5.4,8.6,1.9},{-2,2.8,2.4,-6.4,7,5.6,2.2},{-2,-2.8,2.4,-6.4,-7,5.6,2.2},
    {-1.6,3.6,.2,-4.6,8.4,-1.4,2.2},{-1.6,-3.6,.2,-4.6,-8.4,-1.4,2.2},{-3,1.8,-.6,-7,4,-6.6,2.3},{-3,-1.8,-.6,-7,-4,-6.6,2.3},{-3.4,0,1.6,-9.6,0,2,2.4}}

  -- The options of a look: c the skin, front the lighter skin of the chest and the belly, hair, hair2, cloth and stripe of the hip cloth,
  -- rope, iron the club and the rings, stud, horns 1 or 2, horn, eye, beard, strap and gourd, and k the size.
  local function build(s,o)
    local m=s.m
    local c=o.c
    local front,dark=o.front or tone(c,1.16),tone(c,.72)
    local hair,hair2=o.hair,o.hair2 or tone(o.hair,1.35)
    local cloth,stripe,rope=o.cloth or 0xe8b030,o.stripe or 0x33202a,o.rope or 0xd8c08a
    local iron,stud=o.iron or 0x4c4c5c,o.stud or 0xa4aabc
    local claw=o.claw or 0x2c2230
    m.size,m.tread,m.leg=o.k or 1.7,TREAD,RUN/13.6/1.26
    m.stride,m.first,m.falls,m.held={WALK,RUN,18,58,2},.52,1.6,.6
    m.gourd=o.gourd and true
    m.mouth={HEAD,5.8,0,-2.9}
    -- The hips with a striped cloth and a belt of rope.
    s.node=HIPS egg(s,0,0,.2,4.6,5.4,3.6,cloth)
    for j=0,7 do
      local a=(j+.5)*TAU/8
      local x,y=cos(a),sin(a)
      bond(s,HIPS,x*3.4,y*4.4,1.2,HEM+j,0,0,0,2.2,2.5,j%2==0 and cloth or tone(cloth,.9))
      -- Dark stripes lie around each fold.
      s.node=HEM+j
      local n=j%2
      egg(s,-x*.4,-y*.36,2.2-n*1.6,2.54,2.54,.72,stripe)
      if n==0 then egg(s,x*.1,y*.1,-.9,2.5,2.5,.62,stripe) end
    end
    s.node=HIPS
    egg(s,0,0,2.4,5.5,6.5,1.35,rope)
    for i=-2,2 do local a=i*.55 limb(s,cos(a)*5.3,sin(a)*6.2-.5,1.6,cos(a)*5.3,sin(a)*6.2+.5,3.2,.42,.42,tone(rope,.62)) end
    ball(s,5.6,1.4,2.2,1.35,rope)
    for i=0,1 do bond(s,HIPS,5.6,1.4,1.8,ROPE+i,0,0,0,.75,.9,tone(rope,i==0 and 1 or .85)) end
    -- The upper body: a broad chest over a round belly.
    s.node=TORSO
    egg(s,.7,0,2.6,5.1,6,4.6,c) egg(s,1.6,0,2.6,4.6,4.6,3.9,front)
    egg(s,-.2,0,8.6,4.9,7.8,5.2,c)
    for d=-1,1,2 do egg(s,2.6,d*3,9.4,2.7,3.5,2.7,front) end
    egg(s,-1.6,0,11.6,3.7,5.8,3,dark)
    dot(s,6.1,0,1.8,dark,1.5,2,2)
    if o.strap then
      limb(s,4.6,-4.6,12,5.2,5,3.4,.95,.95,o.strap) limb(s,-4.6,-4.6,12,-4.4,5.2,3,.95,.95,o.strap)
    end
    -- The head.
    s.node=HEAD
    egg(s,0,0,0,4.9,4.5,4.8,c) egg(s,-1.8,0,1.2,4.4,4.8,4.5,hair)
    for i,q in ipairs(locks) do bond(s,HEAD,q[1],q[2],q[3],HAIR+i-1,0,0,0,q[7],.25,i%2==0 and hair2 or hair) end
    for d=-1,1,2 do
      limb(s,.4,d*4.2,-.4,-1,d*8,1.6,1.4,.2,c)
      -- The heavy brows go down to the nose.
      limb(s,4.7,d*.7,1.5,3.6,d*3.4,3,1.15,.85,hair)
      dot(s,4.4,d*2,.5,ink,2,6,4)
      dot(s,5.6,d*.9,-1.5,ink,2.4,2,2)
    end
    egg(s,4.9,0,-.8,1.5,2.2,1.25,dark)
    egg(s,3,0,-2.9,2.5,3.2,1.5,ink)
    for d=-1,1,2 do limb(s,4.9,d*1.2,-2,5.1,d*1.3,-3.2,.6,.2,bone) end
    if o.horns==1 then
      limb(s,2.4,0,4,3.9,0,7.4,2,1.45,o.horn or bone) limb(s,3.9,0,7.4,4.2,0,11.6,1.45,.2,o.horn or bone)
      limb(s,1.8,0,3.4,2.6,0,4.7,2.5,2.2,dark)
    else
      for d=-1,1,2 do
        limb(s,1.8,d*2.8,3.4,2.8,d*5,6.4,1.8,1.35,o.horn or bone) limb(s,2.8,d*5,6.4,3.4,d*5.2,10.8,1.35,.2,o.horn or bone)
      end
    end
    s.node=EYES
    for d=-1,1,2 do dot(s,4.6,d*2,.4,o.eye or 0xffd83a,3,4,3) dot(s,4.9,d*1.75,.35,ink,3.6,2,2) end
    s.node=LIDS
    for d=-1,1,2 do limb(s,4.6,d*1,.3,3.9,d*3,.1,.95,.8,c) limb(s,5.3,d*1.1,-.4,4.5,d*3,-.5,.4,.4,ink) end
    -- The jaw comes far to the front, and the tusks point up.
    s.node=JAW
    egg(s,2.6,0,-.8,3,3.7,1.9,c)
    for d=-1,1,2 do limb(s,4.8,d*2.4,-.4,5.4,d*2.9,3.7,1.15,.22,bone) end
    if o.beard then for i=0,2 do bond(s,JAW,3-abs(i-1)*.7,(i-1)*2.1,-1.5,BEARD+i,0,0,0,1.6,.2,i==1 and hair or hair2) end end
    -- The limbs.
    for i=0,1 do
      local d=1-2*i
      s.node=ARM+i egg(s,.6,0,0,3.5,3.2,3.3,c) limb(s,1,0,0,7.4,0,0,2.7,2.2,c)
      egg(s,4.3,0,0,.95,3.05,3.05,iron)
      s.node=FORE+i limb(s,0,0,0,6.6,0,0,2.3,2.2,c)
      egg(s,3.6,0,0,.8,2.8,2.8,iron) egg(s,5.3,0,0,.8,2.75,2.75,iron)
      s.node=HAND+i egg(s,1.4,0,0,2.4,2,1.7,c)
      for k=-1,1 do limb(s,2.4,k*1.2,-.3,4.6-abs(k)*.4,k*1.5,-1.3,.85,.2,claw) end
      s.node=THIGH+i limb(s,.4,0,0,6.4,0,0,3.3,2.5,c)
      s.node=SHIN+i limb(s,0,0,0,6,0,0,2.5,1.7,c) egg(s,2.2,0,-.7,2.7,2.1,1.9,c)
      s.node=FOOT+i egg(s,1.4,0,-.2,3.7,2.3,1.6,c)
      for k=-1,1 do limb(s,4,k*1.3,-.4,5.9-abs(k)*.4,k*1.6,-1.2,.85,.2,claw) end
    end
    -- The club. Each short bar through the iron shows two studs.
    s.node=CLUB
    limb(s,-3.8,0,0,6,0,0,.95,1.1,o.grip or 0x6a3f2c) ball(s,-4.4,0,0,1.5,stud)
    limb(s,5.6,0,0,20.6,0,0,1.7,3,iron) limb(s,20.8,0,0,21.8,0,0,3.1,2.6,tone(iron,.8))
    limb(s,5.4,0,0,6.2,0,0,2.1,2.1,stud)
    for i=0,3 do
      local x=8.6+i*3.6
      local r=1.7+1.3*(x-5.6)/15+.55
      local a=i%2*TAU/8
      for j=0,1 do local e=a+j*TAU/4 limb(s,x,cos(e)*r,sin(e)*r,x,-cos(e)*r,-sin(e)*r,.72,.72,stud) end
    end
    -- What he carries or throws.
    s.node=BARREL
    limb(s,-3.2,0,0,3.2,0,0,4.3,4.3,o.barrel or 0x9a6238) egg(s,0,0,0,3.4,5,5,o.barrel or 0x9a6238)
    for d=-1,1,2 do egg(s,d*3,0,0,.8,4.9,4.9,0x4c4048) end
    s.node=ROCK egg(s,0,0,0,4.4,3.9,3.6,0x8f8a92) egg(s,1.4,1.2,1,3.2,3,2.8,0xa39e9f)
    s.node=STREAM limb(s,0,0,0,1,0,0,1,.7,o.drink or 0x9fe0f0,true)
    if o.gourd then s.node=GOURD ball(s,0,0,0,2.5,o.gourd) ball(s,0,0,3.4,1.7,o.gourd) limb(s,0,0,4.8,0,0,6.2,.8,.7,0x6a3a24) end
  end

  -- Key poses --------------------------------------------------------------------
  -- The hips, the upper body, the head, the hands, the club and the parts that he carries. The hands start at the belt.
  -- The club has a direction: ca goes from the front over the top to the back, and cw goes to the left.
  local q,feet,pose,rest,go=H.actor({x=0,y=0,z=0,hipyaw=0,hiproll=0,yaw=0,pitch=.1,roll=0,hy=0,hp=-.08,ht=0,jaw=.12,lid=0,sh=0,gut=1,
    lx=1.8,ly=11.4,lz=-1.4,rx=7.2,ry=-8.8,rz=7.2,ca=2.26,cw=.3,both=0,lw=.2,rw=0,le=0,re=0,
    knee=0,lt=0,rt=0,wild=0,drag=0,plant=0,ahead=3.4,lay=0,barrel=0,bx=0,by=0,bz=0,bp=0,byaw=0,slip=0,roam=0,gourd=0,rock=0,stream=0,sink=0},{1.4,4.9,0,-1.6,4.9,0})
  local K={
    -- The light blow: a short stroke from the shoulder with one hand.
    lift=pose{x=-1.2,z=.3,yaw=-.4,pitch=-.12,hy=.3,jaw=.4,rx=.5,ry=-11,rz=16.5,ca=2.2,cw=-.1,lx=6,ly=9,lz=5,sh=.5,wild=.2},
    cut=pose{x=2.6,z=-1.4,yaw=.42,pitch=.42,hy=-.2,jaw=.9,rx=12,ry=-2.5,rz=5.5,ca=.42,cw=.35,lx=-3,ly=12.5,lz=2,wild=.5,drag=.5},
    -- The heavy blow: both hands lift the club behind the head, one foot stamps, and the club hits the ground.
    high=pose{x=-1.4,z=.9,pitch=-.26,hp=-.1,jaw=.6,rx=-.6,ry=-2.6,rz=21,ca=2.55,cw=0,both=1,sh=1.2,wild=.35},
    smash=pose{x=3,z=-3.2,pitch=.8,hp=.1,jaw=1.1,rx=11.6,ry=-1.6,rz=3.4,ca=.6,cw=0,both=1,wild=.9,drag=.4},
    low=pose{x=2.4,z=-2.4,pitch=.62,jaw=.7,rx=11,ry=-2,rz=1.6,ca=.4,cw=0,both=1,wild=.2},
    -- The sweep.
    round=pose{x=-.8,z=-1,yaw=-1.05,pitch=.12,roll=.08,hipyaw=-.3,hy=.85,jaw=.5,rx=-1,ry=-13.4,rz=6,ca=.22,cw=-2.3,lx=7.4,ly=.5,lz=7,sh=.3},
    past=pose{x=1.6,z=-1.8,yaw=.95,pitch=.22,roll=-.1,hipyaw=.3,hy=-.55,jaw=1,rx=11.4,ry=1.6,rz=5,ca=.02,cw=.95,lx=-3.4,ly=12,lz=5,wild=.7,drag=.7},
    -- The stamp: one knee goes up, and all of his weight comes down.
    raise=pose{x=-1,y=3,z=1.1,pitch=-.16,roll=.3,hiproll=.16,hp=-.05,ht=-.12,jaw=.6,lx=3,ly=14.6,lz=13,rx=1,ry=-13.4,rz=14,ca=1.9,cw=.3,le=.5,re=.5,sh=.8,wild=.2},
    stamp=pose{x=1.4,z=-3.4,pitch=.42,roll=-.05,hp=-.12,jaw=1.2,lx=-1,ly=13.4,lz=0,rx=2,ry=-13,rz=3,ca=1.8,cw=.3,sh=-.6,wild=1},
    -- The throw: he takes a rock from the ground, lifts it over his head and sends it off.
    bow=pose{x=1,z=-5.4,pitch=1,hp=-.1,jaw=.3,lx=11.6,ly=4,lz=-.6,rx=-1,ry=-12,rz=9,ca=2.5,cw=.5,rock=1},
    load=pose{x=-1.6,z=.4,yaw=.5,pitch=-.3,hy=-.4,jaw=.6,lx=-3,ly=8.4,lz=21.4,rx=7,ry=-9.6,rz=6,ca=1.3,cw=-.2,rock=1,sh=1},
    send=pose{x=3,z=-1.6,yaw=-.55,pitch=.5,hy=.3,jaw=1.1,lx=13,ly=2.4,lz=9.6,rx=-2,ry=-12.6,rz=5,ca=2.4,cw=.4,wild=.7,rock=1},
    -- The roar.
    gather=pose{x=-.6,z=-2.4,pitch=.55,hp=.35,jaw=0,lx=6,ly=8,lz=1,rx=7,ry=-8,rz=2,ca=2,cw=.4,sh=-.3},
    proud=pose{x=.4,z=.9,pitch=-.26,hp=-.42,jaw=1.45,lx=1.4,ly=15.4,lz=12.6,rx=.6,ry=-14.6,rz=13.4,ca=1.7,cw=-.3,le=.4,re=.4,sh=.9,wild=1},
    hurt=pose{x=-3,z=-1.4,yaw=.35,pitch=-.36,roll=.14,hy=.4,hp=-.3,ht=.3,jaw=.9,lid=1,lx=-1.6,ly=14,lz=9.6,rx=6,ry=-12.4,rz=11,ca=1.8,cw=-.2,wild=.8,drag=.6},
    -- He holds his belly. The club stands beside him.
    laugh=pose{z=-.6,pitch=-.2,hp=-.5,jaw=1.35,lid=1,lx=7.6,ly=3.4,lz=2.6,rx=7.6,ry=-3.6,rz=1.8,le=.7,re=.7,sh=.6,plant=1,wild=.3},
    -- Beans are in his eyes. The club lies on the ground.
    cover=pose{x=-.8,z=-2.6,pitch=.34,hp=.24,jaw=.8,lid=1,lx=7.6,ly=2,lz=14.6,rx=7.6,ry=-2,rz=14.6,le=.9,re=.9,lw=-.5,rw=-.5,sh=1,lay=1},
    -- He takes the club from the ground.
    pick=pose{x=-1,z=-6.4,yaw=-.5,pitch=.7,roll=.3,hy=-.35,hp=.2,jaw=.4,rx=7.4,ry=-12,rz=1.8,ca=.3,cw=.6,lx=3,ly=11,lz=2,lay=1},
    -- He drinks from the gourd in his left hand, or from a barrel in both hands.
    take=pose{pitch=.06,hy=.5,hp=.3,lx=3,ly=8.6,lz=-1.4},
    gulp=pose{x=-.4,pitch=-.2,hp=-.52,jaw=.55,lx=8.6,ly=3,lz=13.6,le=.9,gourd=1,lw=0},
    hoist=pose{x=-.8,z=-.4,pitch=-.36,hp=-.5,jaw=1,lx=6.8,ly=5,lz=22.6,rx=6.8,ry=-5,rz=22.6,le=.6,re=.6,plant=1,barrel=1,bx=8.2,bz=24.6,bp=.62,sh=1},
    fetch=pose{x=1,z=-6,pitch=.85,hp=-.2,lx=9.5,ly=5.2,lz=3.2,rx=9.5,ry=-5.2,rz=3.2,plant=1,barrel=1,bx=9,bz=3.6,bp=-.85},
    -- He sits with crossed legs. One hand lies on the knee, and one holds the club that stands beside him.
    sit=pose{x=-1.6,z=-9.6,pitch=.2,hp=.06,lx=6.6,ly=8.4,lz=-.4,rx=7.6,ry=-10.6,rz=11.4,knee=1,le=.3,plant=1,ahead=8.4,sh=-.2},
    dance=pose{z=-1.2,pitch=-.04,jaw=.8,lx=2,ly=11,lz=18,rx=2,ry=-11,rz=18,le=.6,re=.6,plant=1,sh=.5,wild=.3},
    -- He bends for a barrel beside his left foot. Then it lies on his left shoulder.
    stoop=pose{x=.6,z=-6,yaw=.5,pitch=.8,roll=-.1,hp=-.1,lx=12.6,ly=6.6,lz=5.4,rx=-1,ry=-12,rz=9,ca=2.5,cw=.5,barrel=1,bx=10.3,by=3.6,bz=4.7,bp=-.8,byaw=-.3},
    carry=pose{roll=-.1,pitch=.12,hy=-.12,ht=-.2,lx=4.4,ly=11.6,lz=13.6,le=.8,barrel=1,bx=-.4,by=8.6,bz=17.4,bp=0,byaw=.06,sh=.3},
    itch=pose{pitch=.02,hp=.2,hy=.2,lx=7.4,ly=2.4,lz=2,le=.6,jaw=.3},
    yawn=pose{z=.5,pitch=-.2,hp=-.45,jaw=1.3,lid=1,lx=-1,ly=10.4,lz=19,le=.4,sh=1},
    squat=pose{x=-1,z=-5.4,pitch=.42,jaw=.4,rx=4,ry=-9,rz=8,ca=2.5,cw=.3,lx=-2,ly=11,lz=2,sh=-.4},
    jump=pose{x=1,z=1,pitch=.05,hp=.2,jaw=1,rx=-.6,ry=-2.6,rz=20.6,ca=2.4,cw=0,both=1,sh=1,wild=.6},
    dead=pose{z=-1.4,pitch=.1,yaw=.12,hp=-.2,hy=.35,ht=.2,jaw=.7,lid=1,lx=-2,ly=15,lz=9.4,rx=-1.4,ry=-14.6,rz=13.4,lw=-.3,rw=-.3,wild=.3,lay=1}
  }
  K.lift.feet,K.cut.feet={-.4,5,0,-2,5,0},{5.4,5,0,-3.6,5.2,0}
  K.high.feet,K.smash.feet={2,5,0,-2.4,5.2,0},{5.6,5.6,0,-3,5.6,0} K.low.feet=K.smash.feet
  K.round.feet,K.past.feet={3,5,0,-3.4,5.4,0},{1,5.6,0,3,5.4,0}
  K.raise.feet,K.stamp.feet={.4,3.4,0,5,8.4,11.5},{1,5.8,0,3.8,6.4,0}
  K.bow.feet,K.load.feet,K.send.feet={2.4,6,0,-2.6,5.6,0},{-2.6,5,0,3,5.2,0},{-2,5.4,0,4.4,5.2,0}
  K.gather.feet,K.proud.feet={1.6,5.8,0,-1.6,5.8,0},{1.6,6.4,0,-1.4,6.4,0}
  K.hurt.feet={-1.4,5.2,0,-5,5.4,0}
  K.laugh.feet,K.cover.feet={1,5.6,0,-.6,5.6,0},{1.6,5.8,0,-2.4,5.8,0}
  K.pick.feet,K.stoop.feet={2.2,5.6,0,-2.8,6.4,0},{2.4,6.4,0,-2,5.6,0}
  K.hoist.feet,K.fetch.feet={2,6,0,-2,6,0},{1.6,6.4,0,-1.4,6.4,0}
  K.sit.feet={8.4,2.4,.6,9.4,-1.4,.6}
  K.squat.feet,K.jump.feet={1.6,5.6,0,-1.6,5.6,0},{-2,4,0,-3.4,4.2,0}
  K.dead.feet={3,5.4,1.4,2.2,5,1}

  -- The movements. k is the weight, u the progress, and stand is 0 for a body that walks on.
  local moves={}
  function moves.heavy(k,u,p,stand)
    local w,h,f=swing(p)
    local t=u/max(.05,(p.at or 1)<1 and p.at or .5)
    go(K.high,k*w,stand)
    -- One foot stamps before the blow. The hair and the shoulders jump with it.
    local up,down=bump(.3,.52,.56,.64,t)*w*k,bump(.62,.67,.7,.9,t)*w*k
    feet[1],feet[3]=feet[1]+3*up*stand,feet[3]+8*up*stand
    q.y,q.roll,q.pitch=q.y-1.4*up,q.roll-.14*up,q.pitch-.08*up
    q.z,q.wild,q.jaw=q.z-1.8*down,q.wild+.8*down,q.jaw+.5*down
    q.rz=q.rz+.3*sin(TAU*9*u)*w*k
    go(K.smash,k*h,stand) go(K.low,k*f,stand)
  end
  function moves.sweep(k,u,p,stand)
    local w,h,f=swing(p)
    go(K.round,k*w,stand) go(K.past,k*min(1,h+f),stand)
  end
  function moves.stomp(k,u,p,stand)
    local w,h,f=swing(p)
    go(K.raise,k*w,stand) go(K.stamp,k*min(1,h+f),stand)
    q.z=q.z+.5*sin(26*f)*f*k
  end
  function moves.throw(k,u,p,stand)
    local w,h,f=swing(p)
    local t=u/max(.05,(p.at or 1)<1 and p.at or .5)
    -- The rock lies on the ground until his hand is there.
    local a=ease(.05,.3,t)*(1-ease(.42,.72,t))
    go(K.load,k*w*ease(.42,.72,t),stand) go(K.bow,k*a*min(1,w*3),stand) go(K.send,k*min(1,h+f),stand)
    q.rock=t>.2 and h<.55 and f<=0 and k>.2 and 1 or 0
  end
  function moves.roar(k,u,p,stand)
    local a,b=k*bump(0,.12,.18,.32,u),k*bump(.16,.3,.8,1,u)
    go(K.gather,a,stand) go(K.proud,b,stand)
    local s=sin(TAU*8*u)*b
    q.ht,q.jaw,q.lz,q.rz,q.wild=q.ht+.05*s,q.jaw+.12*s,q.lz+.5*s,q.rz-.4*s,q.wild+.15*s
  end
  function moves.flinch(k,u,p,stand)
    go(K.hurt,k*bump(0,.18,.4,1,u),stand)
    q.ht=q.ht+.25*ring(.3,1,2,u)*k
  end
  function moves.laugh(k,u,p,stand)
    local w=k*bump(0,.16,.84,1,u)
    go(K.laugh,w,stand)
    -- Each laugh throws the shoulders up and makes the belly jump.
    local s=abs(sin(TAU*4.5*u))*w
    local bend=bump(.42,.52,.62,.74,u)*w
    q.z,q.sh,q.hp,q.gut=q.z+.9*s-1.6*bend,q.sh+1.1*s,q.hp-.12*s+.5*bend,q.gut+.09*s
    q.pitch,q.jaw,q.lz,q.rz=q.pitch-.05*s+.5*bend,q.jaw-.45*s,q.lz+.8*s,q.rz+.8*s
  end
  function moves.cover(k,u,p,stand)
    if H.leaves(p) then
      -- His hands leave the eyes, and he takes the club before he stands up.
      local e=1-k
      go(K.cover,1-ease(0,.5,e),stand) go(K.pick,bump(.05,.44,.54,1,e),stand)
      q.lay=1-ease(.44,.72,e)
    else
      go(K.cover,ease(0,1,k),stand)
      q.lay=min(1,k*k*1.8)
    end
    local t=TAU*p.time
    q.hy,q.roll,q.yaw=q.hy+.3*sin(t)*k,q.roll+.07*sin(t*.5)*k,q.yaw+.16*sin(t*.5+.8)*k
    q.y,q.z,q.jaw=q.y+.9*sin(t*.5)*k,q.z-.5*abs(sin(t))*k,q.jaw+.3*sin(t*2)*k
    q.lz,q.rz=q.lz+.5*sin(t*2)*k,q.rz-.5*sin(t*2)*k
  end
  function moves.drink(k,u,p,stand,m)
    local gulps=max(0,sin(TAU*6*u))
    if m.gourd and p.extra~=1 then
      local w,b=k*bump(0,.12,.88,1,u),k*bump(.16,.32,.74,.86,u)
      go(K.take,w*(1-b),stand) go(K.gulp,b,stand)
      q.gourd=u>.1 and u<.92 and k or 0
      local g=gulps*bump(.32,.38,.68,.74,u)*k
      q.hp,q.lz,q.gut,q.stream=q.hp-.08*g,q.lz+.4*g,q.gut+.04*g,0
      -- He breathes out with a wide mouth.
      q.jaw=q.jaw+.7*bump(.78,.84,.9,.98,u)*k
    else
      -- The barrel shows only while his hands hold it. He lifts it from the ground, and he puts it back there.
      go(K.fetch,k*bump(0,.13,.89,1,u),stand) go(K.hoist,k*bump(.17,.36,.7,.87,u),stand)
      q.barrel=u>.12 and u<.9 and k>.7 and 1 or 0
      local g=bump(.34,.4,.66,.72,u)*k
      q.stream,q.hp,q.gut=g,q.hp-.05*gulps*g,q.gut+.1*ease(.36,.7,u)*(1-ease(.85,1,u))*k+.04*gulps*g
      q.jaw=q.jaw+.2*gulps*g
    end
  end
  function moves.sit(k,u,p,stand)
    go(K.sit,ease(0,1,k),stand)
    local t=TAU*p.time*.25
    q.pitch,q.hp,q.hy=q.pitch+.03*sin(t*2)*k,q.hp+.05*sin(t*2-.8)*k,q.hy+.28*sin(t)*k
    q.gut=q.gut+.03*sin(t*2)*k
  end
  function moves.dance(k,u,p,stand)
    go(K.dance,ease(0,1,k),stand)
    -- One cycle holds two steps: a knee goes up, and the foot stamps on the beat. The arms and the body swing with it.
    local a=TAU*p.time*.5
    local s,c=sin(a),cos(a)
    local l,r=max(0,s),max(0,-s)
    l,r=l*l*(3-2*l),r*r*(3-2*r)
    feet[1],feet[3]=feet[1]+2.4*l*k*stand,feet[3]+6.4*l*k*stand
    feet[4],feet[6]=feet[4]+2.4*r*k*stand,feet[6]+6.4*r*k*stand
    q.y,q.z,q.roll,q.yaw=q.y-1.9*s*k,q.z+(1.4*abs(s)-1.2*(1-abs(s)))*k,q.roll-.2*s*k,q.yaw+.3*c*k
    q.ht,q.hy,q.jaw=q.ht+.24*s*k,q.hy-.2*c*k,q.jaw+.4*abs(c)*k
    q.lx,q.lz,q.ly=q.lx+3*c*k,q.lz+4*s*k,q.ly-1.5*s*k
    q.rx,q.rz,q.ry=q.rx-3*c*k,q.rz-4*s*k,q.ry-1.5*s*k
    q.wild,q.sh=q.wild+.5*(1-abs(s))*k,q.sh+.5*abs(s)*k
  end
  function moves.carry(k,u,p,stand)
    -- The barrel goes around the chest on its way up to the shoulder.
    local up=ease(.36,1,k)
    go(K.stoop,ease(0,.36,k),stand) go(K.carry,up,stand)
    local round=4*up*(1-up)
    q.barrel,q.bx,q.by,q.lx=k>.34 and 1 or 0,q.bx+3.4*round,q.by+2.6*round,q.lx+2*round
  end
  function moves.look(k,u)
    local a,b=bump(.02,.2,.42,.55,u)*k,bump(.48,.64,.84,1,u)*k
    q.hy,q.yaw,q.ht=q.hy+.75*a-.7*b,q.yaw+.16*a-.16*b,q.ht+.12*b
    q.jaw=q.jaw+.25*(a+b)
  end
  function moves.scratch(k,u,p,stand)
    local w=k*bump(0,.2,.8,1,u)
    go(K.itch,w,stand)
    local a=sin(TAU*6*u)*w*bump(.18,.26,.74,.8,u)
    q.lz,q.ly,q.gut=q.lz+1.3*a,q.ly+.5*a,q.gut+.015*a
  end
  function moves.tap(k,u)
    -- The club jumps on his shoulder two times.
    local a=max(0,sin(TAU*2.5*u))*k*bump(0,.1,.7,.9,u)
    q.ca,q.rz,q.rx,q.sh,q.z=q.ca-.42*a,q.rz+.7*a,q.rx-.6*a,q.sh+.3*a,q.z-.25*(1-a)*k*bump(0,.1,.7,.9,u)
    q.hy=q.hy-.2*k*bump(.05,.2,.8,1,u)
  end
  function moves.yawn(k,u,p,stand)
    local w=k*bump(0,.3,.7,1,u)
    go(K.yawn,w,stand)
    q.ht=q.ht+.1*sin(TAU*3*u)*w
  end
  function moves.leap(k,u,p,stand)
    -- The rules gather for .3 of the time until the landing. He comes down with the club.
    local at=(p.at or 1)<1 and p.at or .79
    local v=(u/at-.3)/.7
    local gone,back=ease(-.06,.06,v),ease(.86,1.02,v)
    go(K.squat,k*ease(-.42,-.1,v)*(1-gone),stand)
    go(K.jump,k*gone*(1-back),stand)
    local e=ease(.3,1,(u-at)/(1-at))
    go(K.smash,k*back*(1-e),stand)
  end

  -- The club stands or lies on the ground in many movements. When he walks, his right hand has it on the shoulder.
  local function shoulder(w)
    q.rx,q.ry,q.rz,q.ca,q.cw=mix(q.rx,7.2,w),mix(q.ry,-8.8,w),mix(q.rz,7.2,w),mix(q.ca,2.26,w),mix(q.cw,.3,w)
    q.rw,q.re,q.plant,q.lay=q.rw*(1-w),q.re*(1-w),q.plant*(1-w),q.lay*(1-w)
  end

  -- The walk. gait is its weight, a the place in the cycle, and t the slow clock.
  local walk=H.plain(function(p,gait,a)
    -- A wide walk: the weight swings from leg to leg, and the shoulders go against the hips.
    local run=p.run
    q.lt,q.rt=H.steps(feet,p,gait,WALK+(RUN-WALK)*run,.62-.16*run,3+2.6*run,TREAD,.2,4.4-.9*run)
    -- He does not lean when he turns on the spot.
    run=run*max(0,cos(p.turn or 0))
    -- The left foot meets the ground at 0.
    local w=1-.45*run
    q.y=q.y+1.9*w*sin(a+.5)*gait
    q.z=q.z+(-.9-1.2*run+(.7+.9*run)*cos(2*a-1.5-.6*run))*gait
    q.hiproll,q.hipyaw=q.hiproll+.09*w*sin(a+.5)*gait,q.hipyaw-.16*cos(a)*gait
    q.roll,q.yaw,q.pitch=q.roll-.1*w*sin(a+.3)*gait,q.yaw+.2*cos(a)*gait,q.pitch+(.05+.3*run)*gait
    q.hy,q.ht,q.hp=q.hy-.12*cos(a)*gait,q.ht+.07*w*sin(a+.3)*gait,q.hp-.05*gait*cos(2*a)
    -- The free arm swings, and the club jumps a little on the shoulder.
    q.lx,q.lz,q.ly=q.lx-(4.6+2.4*run)*cos(a)*gait,q.lz+(.8*abs(cos(a))+3.4*run)*gait,q.ly+(.6-1.2*run)*gait
    q.rz,q.ca=q.rz+.5*cos(2*a-.6)*gait,q.ca+.07*cos(2*a-1)*gait
    q.wild,q.drag=q.wild+.25*run*gait,q.drag+(.25+.55*run)*gait
  end)
  -- The fall: the knees bend and the club slips out of the hand, and then he goes down on his back.
  -- p holds where the club and a barrel were at the last moment of his life, and fell is the pose of that moment.
  -- Return the way of the body, its height and its turn.
  local tumble=H.plain(function(p,fall,fell)
    local sag,down=bump(0,.2,.3,.5,fall),ease(.28,.62,fall)
    down=down*down*(1.6-.6*down)
    local jump=sin(pi*max(0,min(1,(fall-.62)/.16)))*.13+sin(pi*max(0,min(1,(fall-.78)/.12)))*.04
    if fell=='sit' then
      -- He goes over from his seat, and his legs open late.
      go(K.sit,1-ease(.42,.74,fall),1)
      q.hp,q.pitch=q.hp+.5*sag,q.pitch+.14*sag
      go(K.dead,ease(.4,.74,fall),1)
    else
      go(K.hurt,.55*sag,1)
      q.z=q.z-3.4*sag
      go(K.dead,ease(.2,.6,fall),1)
    end
    q.x=q.x*(1-fall)
    q.wild,q.gut=q.wild+1.1*bump(.56,.64,.66,.85,fall),q.gut+.1*bump(.58,.64,.66,.8,fall)
    -- The club and the barrel gain speed until they meet the ground. The barrel then rolls away from him.
    local g=max(0,min(1,(fall-.02)/.26))
    q.plant,q.lay,q.barrel=p.plant or 0,max(p.lay or 0,g*g),p.load and 1 or 0
    if p.load then
      local v=max(0,min(1,(fall-.26)/.5))
      q.bx,q.by,q.bz,q.bp,q.byaw,q.slip,q.roam=p.bx,p.by,p.bz,p.bp,p.byaw,g*g,12*v*(2-v)
    end
    q.sink=down
    return 5*down,6.2*down+7*jump,-pi/2*down+jump
  end)

  local hips,fromHips=H.frame(HIPS,BASE)
  local knees={0,0,0,0,0,0}
  -- The hips, the legs and the cloth around them.
  local lower=H.plain(function(hz,a,t,gait,still)
    hips(q.x,q.y,hz,q.hipyaw,q.pitch*.25,q.hiproll)
    for i=0,1 do
      local d,n=1-2*i,i*3
      local sx,sy,sz=fromHips(0,d*3,-.8)
      local foot=i==0 and q.lt or q.rt
      local lift=max(0,feet[n+3])
      local ex,ey,ez,wx,wy,wz=reach(BASE,THIGH+i,SHIN+i,sx,sy,sz,feet[n+1]-1.6*sin(max(0,foot)),d*feet[n+2],1.8+lift+2.6*max(0,sin(foot)),UP,LOW,1-.9*q.knee,d*(.42+q.knee),.3*q.knee)
      joint(FOOT+i,BASE,wx,wy,max(1.6,wz)-.2,d*(.3+.6*q.knee),foot+.35*min(1,lift/6)*(1-q.knee),0)
      knees[n+1],knees[n+2],knees[n+3]=ex-q.x,ey-q.y,ez-hz
    end
    -- The cloth goes with the thighs.
    for j=0,7 do
      local e=(j+.5)*TAU/8
      local x,y=cos(e),sin(e)
      local n=y>0 and 0 or 3
      local kx,ky,kz=knees[n+1],knees[n+2],knees[n+3]
      local hx,hy,h=x*5+.28*kx-.8*q.drag,y*5.9+.12*ky,-4.4+.4*sin(t*.5+j)*still
      -- A knee that goes up lifts the front of the cloth.
      if x>0 then hx,h=max(hx,.55*kx+2.2*x),max(h,.6*kz+.6) end
      if q.knee>0 then hx,hy,h=mix(hx,x*5.6+1.5,q.knee),mix(hy,y*7.4,q.knee),mix(h,-2.2,q.knee) end
      spot(HEM+j,HIPS,hx,hy,h)
    end
    for i=0,1 do point(ROPE+i,HIPS,6.2+.25*max(0,knees[1])-q.drag,1.4+(1-2*i)*1.1+.3*sin(t*.5+i*2)*still-1.2*sin(a)*gait,-3.6+i*.8) end
  end)
  -- The head with its hair. It keeps its direction while the body leans.
  local top=H.plain(function(beard,a,t,gait,still)
    joint(HEAD,TORSO,3.4,0,14.8+.5*q.sh,q.hy-.5*q.yaw,q.hp-.72*q.pitch,q.ht-.5*q.roll)
    joint(JAW,HEAD,.4,0,-3.1-.65*q.jaw,0,.36*q.jaw,0)
    spot(EYES,HEAD,0,0,0) spot(LIDS,HEAD,0,0,0)
    local shut=q.lid>.5
    Z[EYES],Z[LIDS]=shut and 0 or 1,shut and 1 or 0
    -- The bundles of hair stand up when he roars and stay behind when he moves.
    local wild,drag=q.wild,q.drag
    for i=1,#locks do
      local l=locks[i]
      local w=.35*sin(t*.5+i*1.9)*still+.7*sin(2*a+i*1.4)*gait
      point(HAIR+i-1,HEAD,l[4]*(1+.12*wild)-1.8*drag,l[5]*(1+.2*wild)+w,l[6]*(1+.12*wild)+2.4*wild*(l[6]<4 and 1 or .3)+1.2*drag*(l[6]<3 and 1 or -.4)+w*.5)
    end
    if beard then for i=0,2 do point(BEARD+i,JAW,4-abs(i-1)-1.2*drag+.6*wild,(i-1)*(2.4+.8*wild),-5.6+abs(i-1)*1.2+1.4*wild+.3*sin(t*.5+i)*still) end end
  end)
  -- The arms, the club and what he carries. The left hand takes the end of the club when both hands hold it.
  local arms=H.plain(function(gourd,a,gait)
    local sh=11+.9*q.sh
    local ca,cw=q.ca,q.cw
    local dx,dy,dz=cos(ca)*cos(cw),cos(ca)*sin(cw),sin(ca)
    local lx,ly,lz=mix(q.lx,q.rx-dx*2.6,q.both),mix(q.ly,q.ry-dy*2.6+1.4,q.both),mix(q.lz,q.rz-dz*2.6,q.both)
    local gx,gy,gz=0,0,0
    for i=0,1 do
      local d=1-2*i
      local e=i==0 and q.le or q.re
      local _,_,_,wx,wy,wz=reach(TORSO,ARM+i,FORE+i,-.3,d*7.6,sh,i==0 and lx or q.rx,i==0 and ly or q.ry,i==0 and lz or q.rz,ARMUP,ARMLOW,-.7-.3*e,d*(.55+e),-.5+.5*e)
      joint(HAND+i,FORE+i,ARMLOW-.6,0,0,0,i==0 and q.lw or q.rw,0)
      if i==1 then gx,gy,gz=wx,wy,wz end
    end
    aim(CLUB,TORSO,gx+dx*1.2,gy+dy*1.2,gz+dz*1.2,dx,dy,dz)
    -- The club stands on its thick end beside him, or it lies on the ground.
    if q.plant>0 then drop(CLUB,ease(0,.8,q.plant),ROOT,q.ahead,-11.6,22,-.5,pi/2-.1,0,1) end
    if q.lay>0 then drop(CLUB,q.lay,ROOT,-4,-13,2.8,.35,.02,.4,1.5) end
    local b,r=q.barrel,q.rock>.5 and 1 or 0
    if b>0 then
      joint(BARREL,TORSO,q.bx,q.by,q.bz,q.byaw,q.bp,0)
      if q.slip>0 then drop(BARREL,q.slip,ROOT,7,13+q.roam,5,.15,0,-q.roam/5,1) end
    end
    Z[BARREL],Z[ROCK]=b>.4 and 1 or 0,r
    Z[STREAM]=q.stream>.3 and 1 or 0
    if q.stream>.3 then aim(STREAM,TORSO,11.6,0,18.6,-1.7,0,-5) stretch(STREAM,5.2,1,1) end
    if r>0 then spot(ROCK,HAND,3.4,0,0) end
    if gourd then
      if q.gourd>.5 then joint(GOURD,HAND,3.2,0,.4,0,2.2,0)
      else joint(GOURD,TORSO,-1.6,8.4,-1.4,0,.12*sin(2*a)*gait,.16+.1*sin(a)*gait) end
    end
  end)
  local function move(s,p)
    local m=s.m
    local fall=p.fall
    local live,fell=1-fall,H.fell(p)
    local gait=H.gait(p)*live
    local t,a=TAU*p.time,TAU*p.step
    rest()
    -- He breathes with his whole chest.
    local still=(1-gait)*live
    q.sh,q.pitch,q.gut,q.lz=q.sh+.3*sin(t*.5)*still,q.pitch+.016*sin(t*.5-.6)*still,q.gut+.02*sin(t*.5)*still,q.lz+.25*sin(t*.5)*still
    q.y,q.roll=q.y+.35*sin(t*.25)*still,q.roll+.014*sin(t*.25)*still
    if gait>0 then walk(p,gait,a) end
    local k,u=p.k or 0,p.u or 0
    local stand=(1-gait)*(p.act and p.stand or 1)
    local act=p.act and moves[p.act]
    if act then act(k,u,p,stand,m) end
    if fall<=0 then
      if q.plant+q.lay>0 and stand<1 then shoulder(1-stand) end
      p.plant,p.lay,p.load=q.plant,q.lay,q.barrel>0
      if p.load then p.bx,p.by,p.bz,p.bp,p.byaw=q.bx,q.by,q.bz,q.bp,q.byaw end
    end
    local w,h,f=H.blow(p)
    if w+h+f>0 then go(K.lift,w,stand) go(K.cut,min(1,h+f),stand) end
    local x,z,tilt=0,0,0
    if fall>0 then x,z,tilt=tumble(p,fall,fell) end
    joint(BASE,ROOT,x,0,z,0,tilt,0)
    local hz=HIP+q.z
    lower(hz,a,t,gait,still)
    joint(TORSO,BASE,q.x+.4*q.pitch,q.y,hz+2.2,q.yaw+q.hipyaw*.4,q.pitch,q.roll)
    top(s.o.beard,a,t,gait,still)
    arms(m.gourd,a,gait)
    p.under=.6*q.sink
  end
  M.oni={build=build,move=move,
    acts={'flinch','roar','heavy','sweep','stomp','throw','laugh','cover','drink','sit','dance','carry','leap','look','scratch','tap','yawn'},
    idle={{'look',2.8},{'scratch',2.4},{'tap',1.6},{'yawn',2.6}}}
end
