-- The Bale Guard: a daemon in black iron without wings. His shield is a wall, and it covers him from the feet to the eyes.
local P={}
local sin,cos,atan,asin,pi,max,min,abs,sqrt,floor=math.sin,math.cos,math.atan,math.asin,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor
local TAU=2*pi
function P.models(M,kit)
  local Rig,Poses,Fire,Body,ROOT,curve,keys=kit.Rig,require 'poses',require 'more.firstflame.fire',require 'more.firstflame.body',kit.ROOT,kit.curve,kit.keys
  local ease,bump,mix,place,reach,swing=Poses.ease,Poses.bump,Poses.mix,Poses.place,Poses.reach,Poses.swing
  local limb,egg,tri,quad,dot,bond,streak=Rig.limb,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond,Rig.streak
  local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
  local foot=Body.foot

  -- The nodes. The left part of a pair comes first.
  local HIPS,WAIST,CHEST,NECK,HEAD,EYES,HEART=1,2,3,4,5,6,7
  local THIGH,SHIN,FOOT,UPPER,LOWER,HAND,DOME=8,10,12,14,16,18,20
  local SHIELD,SPEAR,SKIRT,SMOKE,SPARK,TRAIL,VEIN,EMBER,SEAM=22,23,24,28,31,33,39,41,42
  local UP,LOW,ARM,FORE=7.4,7,6.6,6.4            -- The bones of a leg and of an arm.
  local HIGH,WIDE=14.4,3.9                       -- The height of the hips, and the way from the middle of the body to a foot.
  local TALL,BROAD=26.5,7.6                      -- The height of the shield, and half its width.
  local TIP,BUTT=21,13                           -- The way from the hand to the point of the spear, and to its other end.
  -- The heavy steps. x is the place of the foot ahead of the hips, z its height, and p its angle with the toe down.
  -- One stride covers 26 units in a walk and 40 in a run.
  local steps={
    [0]={x=keys{7.8,5.2,2.6,0,-2.6,-5.2,-7.6,-6.6,1.1,8.6},z=keys{0,0,0,0,0,.05,.4,2.6,3.9,1.9},p=keys{-.12,0,0,0,.04,.18,.5,.75,.28,-.15}},
    {x=keys{7,3,-1,-5,-9,-10.4,-5.6,2.1,8.3,9.9},z=keys{0,0,0,.05,.6,3.7,5.8,5.2,3.4,1.4},p=keys{-.1,0,.05,.25,.65,1.1,1.05,.55,.1,-.15}}}

  -- The options of a look.
  --   c, plate, rim             The dark iron, the lighter plates, and the metal of the rims.
  --   horn, tip                 The horns.
  --   fire, fire2, hot          The fire in the veins and in the eyes.
  --   cloth, smoke              The skirt, and the smoke that comes out of the helm.
  --   k                         The size.
  local function build(s,o)
    local m=s.m
    local c,plate,rim,horn,fire,fire2,hot=o.c,o.plate,o.rim,o.horn,o.fire,o.fire2,o.hot
    m.size,m.stride,m.tread,m.leg=o.k or 1,{26,40,24,38,1.7},WIDE,1
    m.anger,m.falls,m.held,m.rate=true,2.8,.55,30
    m.lamps={{SHIELD,1.4,0,13,26},{HEAD,3,0,1,16}}
    s.fine,s.stride=true,m.stride
    -- The trunk.
    s.node=HIPS egg(s,0,0,-.4,3.4,4.4,2.6,c) egg(s,0,0,1.4,3.6,4.6,1,rim)
    bond(s,WAIST,0,0,.4,CHEST,0,0,-2.4,3.3,4,c)
    s.node=CHEST
    egg(s,-.2,0,.2,4.2,6,4.6,c) egg(s,1.6,0,.3,3.4,5,3.8,plate) limb(s,-1,-3.4,3.8,-1,3.4,3.8,2.1,2.1,c) limb(s,1.4,-2,4.2,1.4,2,4.2,1.1,1.1,rim)
    -- The veins of fire open to both sides from the heart.
    s.node=HEART limb(s,4.9,0,1.8,4.7,0,-2.4,.8,.4,hot,true)
    for d=-1,1,2 do limb(s,4.9,0,.8,3.7,d*3.4,2.6,.6,.22,fire,true) limb(s,4.8,0,-.8,3.9,d*2.6,-2,.5,.2,fire,true) end
    -- Three plates hang from the belt. Behind hangs a heavy cloth with a fold in the middle and a torn end.
    bond(s,HIPS,2.4,0,.6,SKIRT,0,0,0,2.4,2.2,plate)
    for d=-1,1,2 do
      quad(s,{-3.8,0,1,HIPS},{-2,d*3.8,1,HIPS},{.6,d*3.4,-1,SKIRT+1},{-1.6,0,-.4,SKIRT+1},o.cloth,1)
      s.n=s.n-1 tri(s,{.6,d*3.4,-1,SKIRT+1},{-1.6,0,-.4,SKIRT+1},{-.4,d*2,-4,SKIRT+1},o.cloth,1)
    end
    for i=0,1 do local d=1-2*i bond(s,HIPS,0,d*3.2,.8,SKIRT+2+i,0,0,0,2.4,2.3,plate) end
    for i=0,1 do
      local d=1-2*i
      -- Legs like pillars.
      s.node=THIGH+i limb(s,0,0,0,UP,0,0,3,2.4,c)
      s.node=SHIN+i limb(s,0,0,0,LOW,0,0,2.4,2.5,plate) egg(s,-.2,0,-1.4,2,1.9,1.6,rim) limb(s,-.4,0,-2.2,-2.6,0,-3.8,.9,.16,horn)
      s.node=VEIN+i limb(s,2,0,-2.4,5.8,0,-2.6,.5,.3,fire2,true)
      s.node=FOOT+i egg(s,1.2,0,-.3,3.5,2.3,1.6,c) egg(s,3,0,-.5,1.9,2,1.2,plate)
      -- Arms. The dome of the shoulder has a rim, a thorn and a vein.
      s.node=UPPER+i limb(s,0,0,0,ARM,0,0,2.3,1.9,c)
      s.node=LOWER+i limb(s,0,0,0,FORE,0,0,2,2.2,plate) limb(s,.4,0,-.8,-2.4,0,-2.4,1.1,.16,horn)
      s.node=HAND+i egg(s,.9,0,0,1.9,1.8,1.6,c)
      s.node=DOME+i egg(s,0,d*.6,.9,3.4,3.3,2.5,plate) egg(s,.2,d*1.2,-1.1,2.8,2.7,1.4,c) limb(s,-.2,d*1.2,2.4,-.6,d*3.8,6.4,1.5,.16,horn) s.node=SEAM+i limb(s,2.6,-d*1,2,2.2,d*1.4,2.4,.5,.2,fire2,true)
    end
    -- The helm. The horns break through it, and a bar of light looks out of the slit.
    s.node=HEAD
    egg(s,-.2,0,1.2,3,2.8,3.2,c) egg(s,.9,0,-.6,2.4,2.3,2.4,plate) limb(s,2.9,0,3.6,3.4,0,-1.8,.55,.85,rim) limb(s,2.3,-2,2.3,2.3,2,2.3,.7,.7,c)
    for d=-1,1,2 do
      limb(s,-.2,d*2,2.6,-.4,d*5.4,4,1.45,1.2,horn) limb(s,-.4,d*5.4,4,1.2,d*6.8,7.8,1.2,.75,horn) limb(s,1.2,d*6.8,7.8,3.8,d*6,10.6,.75,.12,o.tip)
      limb(s,1.9,d*1.7,-1.4,2.8,d*.9,-3.2,.6,.14,horn)
    end
    s.node=EYES for d=-1,1,2 do limb(s,3.15,d*.5,1.1,2.4,d*1.9,1.4,.55,.4,hot,true) end
    -- The shield: three boards of iron, a rim, a spine with a thorn, and veins that burn in the middle.
    local w,h=BROAD,TALL
    s.node=SHIELD
    quad(s,{1,-w*.5,.4},{1,w*.5,.4},{1,w*.5,h},{1,-w*.5,h},plate,.3)
    for d=-1,1,2 do quad(s,{1,d*w*.5,.4},{-.9,d*w,2},{-.9,d*w,h-1.6},{1,d*w*.5,h},c,.3) end
    for d=-1,1,2 do
      limb(s,-.9,d*w,2,-.9,d*w,h-1.6,1,1,rim) limb(s,-.9,d*w,h-1.6,1,d*w*.5,h,1,1,rim) limb(s,-.9,d*w,2,1,d*w*.5,.6,1,.9,rim)
      limb(s,1.3,d*w*.5,h*.3,1.3,d*w*.5,h*.94,.55,.55,c)
      s.node=EMBER limb(s,1.6,0,h*.56,1.5,d*w*.46,h*.8,.7,.3,fire,true) limb(s,1.6,0,h*.5,1.5,d*w*.42,h*.24,.7,.3,fire,true)
      s.node=SHIELD
    end
    limb(s,1,-w*.5,h,1,w*.5,h,1,1,rim) limb(s,1,-w*.5,.6,1,w*.5,.6,.9,.9,rim)
    s.node=EMBER limb(s,1.6,0,h*.92,1.6,0,h*.1,.8,.5,fire2,true)
    s.node=SHIELD egg(s,1.4,0,h*.53,1.7,2.4,2.8,rim) limb(s,2.4,0,h*.53,5.6,0,h*.53,1.3,.14,horn)
    limb(s,-1.3,-2,h*.55,-1.3,2,h*.55,.6,.6,rim)
    -- The spear: a long blade with a vein of fire and two hooks.
    s.node=SPEAR
    limb(s,-BUTT,0,0,TIP-8,0,0,.75,.7,o.wood) egg(s,-BUTT,0,0,1.3,1.1,1.1,rim) egg(s,TIP-8.4,0,0,1.3,1.1,1.1,rim)
    tri(s,{TIP-8,0,-1.9},{TIP-8,0,1.9},{TIP-4.4,0,2.3},plate,1) tri(s,{TIP-8,0,-1.9},{TIP-4.4,0,2.3},{TIP-4.4,0,-2.3},plate,1) tri(s,{TIP-4.4,0,-2.3},{TIP-4.4,0,2.3},{TIP+1,0,0},o.steel,1.2)
    limb(s,TIP-8,0,0,TIP-1.4,0,0,.6,.24,fire2,true)
    for d=-1,1,2 do limb(s,TIP-8.6,0,d*.6,TIP-6.8,0,d*3.4,.9,.14,horn) end
    for j=0,3 do streak(s,{0,0,0,TRAIL+j,9-2*j},{0,0,0,TRAIL+j+1,7-2*j},{0,0,0,TRAIL+5,3},j==0 and hot or j==1 and fire2 or fire) end
    for i=0,2 do s.node=SMOKE+i Rig.mist(s,0,0,0,1,1,o.smoke) end
    for i=0,1 do s.node=SPARK+i dot(s,0,0,0,i==1 and hot or fire2,1,2,2) end
  end

  -- Key poses. The right hand is a place from the shoulder, in axes that turn with the chest but do not lean with it.
  local normal={x=0,y=0,z=0,yaw=0,pitch=0,roll=0,bend=.06,twist=0,tilt=0,np=.1,ny=0,hp=0,hy=0,ht=0,eye=1,heat=1,smoke=1,
    -- The right hand, its elbow to the side, and the spear: its turn to the left and its rise.
    rx=5.4,ry=-2.4,rz=-7,re=.7,sa=0,se=1.56,
    -- The shield: its place from the middle of the body, the height of its lower edge, its turn, its lean back and its roll. limp is 1
    -- while the left hand only holds its upper edge.
    sx=6.4,sy=4.6,sz=0,st=.3,sl=.04,sr=0,limp=0,
    -- The feet: the place ahead, the height, the angle with the toe down, and the width of the stance.
    a0=1.6,a1=-1.4,h0=0,h1=0,t0=0,t1=0,b=0}
  local pose,to,start=Poses.poser(normal)
  local blow=Body.blow(to)
  -- He goes low behind the wall. The spear lies on the upper edge of the shield.
  local GUARD=pose{x=-1.2,z=-1.5,pitch=.06,bend=.14,np=.16,hp=0,heat=.95,eye=1.25,rx=.6,ry=.4,rz=3,re=.9,sa=.04,se=.02,sx=6,sy=0,st=0,sl=.03,a0=3.6,a1=-4.4,b=1}
  local READY=pose{x=-.4,z=-1.6,pitch=.06,bend=.16,np=.22,heat=1.2,rx=-1,ry=-3.4,rz=-1.6,re=.9,sa=.1,se=.06,sx=6.8,sy=3,st=.12,sl=.05,a0=3.4,a1=-3.6,b=.8}
  local acts={
    -- The shield goes back to the body, and then the whole weight goes behind it.
    bash={
      pose{x=-3,z=-2.8,yaw=-.2,pitch=-.04,bend=.1,twist=-.4,np=.2,ny=.4,rx=-3,ry=-4.4,rz=-3,sa=-.4,se=.3,sx=3.2,sy=2.6,sz=1.2,st=.1,sl=.16,a0=1.8,a1=-5.6,b=1},
      pose{x=5,z=-2.6,yaw=.1,pitch=.24,bend=.26,twist=.3,np=.36,ny=-.25,heat=1.8,rx=-4.6,ry=-4.6,rz=-3,sa=-.5,se=.25,sx=13.4,sy=.6,sz=2.4,st=-.05,sl=-.2,a0=8.4,a1=-7,t1=.5,b=1},
      pose{x=3.4,z=-2.2,pitch=.16,bend=.2,twist=.2,np=.28,ny=-.15,heat=1.3,rx=-3.4,ry=-4.4,rz=-3,sa=-.4,se=.3,sx=9.6,sy=1.4,st=.02,sl=-.04,a0=6.4,a1=-5,b=1}},
    -- The spear falls from above the horns, and the shield opens to the left.
    heavy={
      pose{x=-2.2,z=.4,pitch=-.14,bend=-.08,twist=-.45,np=.1,ny=.4,heat=1.3,rx=-3,ry=-3.4,rz=8.6,re=1,sa=-.1,se=2.5,sx=6,sy=5.4,sz=1,st=.5,sl=.1,a0=3.4,a1=-4.4,b=1},
      pose{x=3.4,z=-4.4,pitch=.34,bend=.44,twist=.4,np=.5,ny=-.35,heat=1.9,rx=9.6,ry=3,rz=-7.6,re=.8,sa=0,se=-.4,sx=-1,sy=9.6,sz=.6,st=1.2,sl=.1,sr=.12,a0=7.6,a1=-6.4,t1=.4,b=1.4},
      pose{x=2.4,z=-3.4,pitch=.26,bend=.36,twist=.3,np=.4,ny=-.25,heat=1.4,rx=8,ry=2,rz=-8,re=.8,sa=0,se=-.42,sx=1,sy=9,st=1,sl=.08,sr=.08,a0=6.4,a1=-5.4,b=1.4}},
    -- The blade makes a wide arc from the right to the left at the height of the knees.
    sweep={
      pose{x=-1,z=-2.6,yaw=-.3,pitch=.06,bend=.14,twist=-.75,np=.2,ny=.75,heat=1.3,rx=-3.4,ry=-8.4,rz=-3,sa=-1.3,se=.02,sx=5.6,sy=4.4,sz=1,st=.4,sl=.06,a0=3.6,a1=-4,b=1.8},
      pose{x=1.6,z=-3,yaw=.1,pitch=.16,bend=.24,twist=.3,np=.3,ny=-.2,heat=1.8,rx=10,ry=0,rz=-6.4,sa=-.02,se=-.12,sx=-2,sy=9.4,sz=1.4,st=1.3,sl=.06,a0=4.4,a1=-4,b=1.8},
      pose{x=1,z=-2.4,yaw=.2,pitch=.1,bend=.2,twist=.6,np=.26,ny=-.5,heat=1.3,rx=4,ry=7.4,rz=-5.4,sa=.9,se=-.05,sx=-1,sy=9.6,sz=.6,st=1.2,sl=.05,a0=4,a1=-4,b=1.8}},
    stomp={
      pose{x=-1.4,y=1.6,z=1,pitch=-.08,roll=.1,bend=0,np=.16,heat=1.3,rx=-1,ry=-6.6,rz=3,sa=-.6,se=1.2,sx=5.4,sy=6.6,sz=3.4,st=.4,sl=.1,a0=.2,a1=6.6,h1=9.4,t1=.3,b=.4},
      pose{x=2,z=-3.8,pitch=.26,bend=.36,np=.4,heat=2,rx=2,ry=-6.4,rz=-5,sa=-.7,se=.9,sx=6.4,sy=7,sz=0,st=.45,sl=-.1,a0=-3.6,a1=6,b=1.2},
      pose{x=1.4,z=-2.8,pitch=.18,bend=.28,np=.32,heat=1.4,rx=2,ry=-6,rz=-5,sa=-.6,se=1,sx=6.4,sy=6.6,st=.42,sl=-.02,a0=-3,a1=4.8,b=1.2}}}
  -- The shield hangs from his hand, and he holds himself on the spear.
  local OPEN=pose{x=.6,z=-3,y=-.8,pitch=.2,roll=-.06,bend=.34,np=.6,hp=.2,eye=.75,heat=.6,smoke=1.8,rx=8.6,ry=-.6,rz=-3.4,re=.6,sa=0,se=1.42,sx=-2.6,sy=9.2,sz=0,st=1.25,sl=-.34,sr=.5,limp=1,a0=3.6,a1=-2.6,b=1.4}
  local COIL=pose{x=-.4,z=-3.4,pitch=.16,bend=.34,np=.4,hp=.2,heat=.8,rx=3,ry=-3,rz=-5,sa=.4,se=1.2,sx=5.4,sy=4,sz=2.8,st=.3,sl=.14,a0=2.8,a1=-2.8,b=1.2}
  local PROUD=pose{x=.4,z=.4,pitch=-.12,bend=-.12,np=-.1,hp=-.3,heat=2.2,rx=-1,ry=-8.4,rz=3.4,sa=-.9,se=1.2,sx=6,sy=8.4,sz=0,st=.7,sl=-.12,a0=3,a1=-3,b=2}
  -- The blade stands upright before his face.
  local SALUTE=pose{z=.4,pitch=-.03,bend=0,np=.02,hp=.05,heat=1.3,rx=6.4,ry=5.8,rz=.6,re=1,sa=0,se=1.57,sx=4.6,sy=7.4,sz=0,st=.5,sl=.02,a0=.4,a1=-.4,b=-.6}
  local HURT=pose{x=-1.6,z=-.8,yaw=.12,pitch=-.14,roll=-.05,bend=0,twist=.25,np=0,ny=.2,hy=.3,ht=.2,heat=1.6,rx=2,ry=-5.6,rz=-5,sa=-.4,se=1.1,sx=3.6,sy=5.4,sz=.4,st=.4,sl=.18,a0=1.6,a1=-4.6,b=.8}
  -- He sinks on his knees behind the shield, falls on his back, and the shield falls on him.
  local SINK=pose{x=-1,z=-8,pitch=.16,bend=.36,np=.7,hp=.3,heat=1.2,rx=6,ry=-3,rz=-6,sa=-.1,se=1.1,a0=2.6,a1=-7.4,t0=.1,t1=1.2,b=.8,sx=7.6,sy=2.6,st=.1,sl=.02}
  local BACK=pose{x=-6,z=-11.2,pitch=-1.46,bend=-.02,np=-.1,hp=.1,hy=.35,heat=0,eye=0,smoke=.3,rx=-1,ry=-8.4,rz=-.6,re=.2,sa=-1.2,se=0,a0=7.6,a1=3.4,h1=1.6,t0=-1.1,t1=-.5,b=1.6,sx=7.6,sy=2.6,st=.1,sl=.02}

  local function posture(q,s,p,w,h,f)
    local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
    local gait=p.pace*(1-fall)
    local slow=TAU*p.time*.25
    local anger=(p.anger or 0)*(1-fall)
    start(q)
    if anger>0 then
      to(q,READY,anger)
      local x,z=foot(0,normal.a0,READY.a0,anger) q.a0,q.h0=x,z
      x,z=foot(1,normal.a1,READY.a1,anger) q.a1,q.h1=x,z
    end
    local calm=1-gait
    q.bend=q.bend-.025*sin(slow*2) q.z=q.z+.16*sin(slow*2)*calm q.rz=q.rz+.14*sin(slow*2-.6)*calm q.hp=q.hp+.03*sin(slow*2-1.2) q.heat=q.heat+.14*sin(slow*2-.4)
    if gait>0 then
      -- The shield leaves the ground and swings little. The iron comes down hard on each foot.
      local a,run=TAU*p.step,p.run
      q.z=q.z-gait*(.6+.5*run+(.7+.4*run)*cos(2*a-.7)) q.y=q.y+gait*.9*sin(a)*(1-.4*run) q.roll=q.roll-gait*.05*sin(a)
      q.yaw=q.yaw-gait*.08*cos(a) q.twist=q.twist+gait*.16*cos(a) q.pitch=q.pitch+gait*(.05+.2*run) q.bend=q.bend+gait*.06*run q.ny=q.ny-gait*.1*cos(a)
      q.np=q.np-gait*.03*run
      q.sz=q.sz+gait*(2.2+.8*run+(.4+.3*run)*cos(2*a-1.1)) q.sx=q.sx+gait*.7*cos(a) q.sr=q.sr+gait*.04*sin(a-.5) q.st=mix(q.st,.14,gait*run)
      -- The spear is upright in a walk, and it points ahead in a run.
      local g=gait*(1-anger)
      q.rz=q.rz+g*(1.8+.5*cos(2*a-1)) q.rx=q.rx-g*(.8-1.1*cos(a-.4)) q.se=mix(q.se,1.42+.05*sin(a),g)
      q.se=mix(q.se,.12,g*run) q.rx=mix(q.rx,-2,g*run) q.rz=mix(q.rz,-3,g*run)
      q.rx=q.rx+gait*anger*1.2*cos(a-.4)
    end
    local still=1-k
    if w+h+f>0 and still>0 then blow(q,acts.heavy,w*still,h*still,f*still,1) q.rx=q.rx+16*w*h*still q.rz=q.rz+12*w*h*still end
    if k>0 then
      local set=acts[act]
      if set then
        if w+h+f<=0 and at>=1 then w,h,f=swing(u) end
        local hold=at<1 and ease(.3,.95,u/at) or 1
        blow(q,set,w*(.86+.14*hold),h,f,k)
        local c=w*h*k
        if act=='heavy' then q.rx=q.rx+20*c q.rz=q.rz+18*c q.z=q.z-6*w*(1-w)*k
        elseif act=='sweep' then q.rx=q.rx+12*c q.ry=q.ry-14*c end
      elseif act=='guard' then
        if u<1 then k=k*ease(0,.2,u)*(1-ease(.78,1,u)) end
        to(q,GUARD,k)
        -- Only the eyes and the point of the spear move behind the wall.
        q.hy=q.hy+.2*sin(slow)*k q.sa=q.sa+.05*sin(slow+.6)*k
      elseif act=='open' then
        if u<1 then k=k*ease(0,.2,u)*(1-ease(.78,1,u)) end
        to(q,OPEN,k)
        q.bend=q.bend-.08*sin(slow*4)*k q.z=q.z+.4*sin(slow*4)*k q.sr=q.sr+.05*sin(slow*2)*k
      elseif act=='roar' then
        -- He lifts the shield and drives it into the ground.
        local g,o=ease(0,.24,u),ease(.24,.34,u)
        if at<1 then g,o=ease(0,.6,u/at),ease(at-.05,at+.04,u) end
        local back=1-ease(.72,.98,u)
        to(q,COIL,k*g*(1-o)) to(q,PROUD,k*o*back)
        local tremble=sin(u*95)*o*back*k
        q.hp=q.hp+.03*tremble q.hy=q.hy+.25*sin(TAU*u*1.5)*o*back*k q.rz=q.rz+.2*tremble
      elseif act=='salute' then
        local a=ease(0,.26,u)*(1-ease(.6,.78,u))
        to(q,SALUTE,a*k)
        -- The end of the spear knocks on the ground.
        q.rz=q.rz+2.4*bump(.68,.8,.8,.86,u)*k q.hp=q.hp+.22*bump(.24,.36,.5,.62,u)*k
      elseif act=='flinch' then to(q,HURT,k*bump(0,.22,.4,1,u))
      elseif act=='look' then
        local a=bump(0,.2,.4,.6,u)-bump(.46,.66,.8,1,u)
        q.ny=q.ny+.4*a*k q.hy=q.hy+.35*a*k q.twist=q.twist+.1*a*k
      elseif act=='shift' then
        -- He lifts the shield and puts it down in a better place.
        local a=bump(.1,.35,.5,.62,u)*k
        q.sz=q.sz+3*a q.z=q.z-.8*bump(.55,.64,.7,.95,u)*k q.st=q.st-.2*bump(.1,.4,.7,1,u)*k q.twist=q.twist-.12*a q.np=q.np+.15*a
      end
    end
    if fall>0 then
      local a,b=ease(0,.2,fall),ease(.26,.5,fall)
      to(q,SINK,a) to(q,BACK,b)
      q.z=q.z+.9*bump(.49,.53,.54,.6,fall)
      -- The shield stands alone for a moment. Then it falls, and it is the last thing that makes a sound.
      local c=ease(.6,.86,fall)
      c=c*c-.05*bump(.86,.9,.91,.97,fall)
      -- It lies on his body at the end, and its weight pushes his knees down.
      q.sl,q.sz,q.sx=mix(q.sl,1.28,c),mix(q.sz,4.6,c),mix(q.sx,7,c)
      q.a0,q.a1,q.h1=mix(q.a0,12.6,c),mix(q.a1,11.8,c),mix(q.h1,0,c)
      q.sr=q.sr+.05*sin(fall*60)*bump(.5,.56,.6,.66,fall) q.limp=max(q.limp,ease(.22,.3,fall)*2)
    end
  end
  local q,old={},{}
  local tx,ty,tz=0,0,0                           -- The last place of the point of the spear.
  local slow,gait=0,0
  local function upper(q)
    joint(HIPS,ROOT,q.x,q.y,HIGH+q.z,q.yaw,q.pitch,q.roll)
    joint(WAIST,HIPS,.2,0,2.4,q.twist*.5,q.bend*.5,q.tilt*.5)
    joint(CHEST,WAIST,0,0,5.4,q.twist*.5,q.bend*.5,q.tilt*.5)
  end
  local function armed(q)
    local yaw=q.yaw+q.twist
    local cw,sw=cos(yaw),sin(yaw)
    local sx,sy,sz=place(CHEST,-.4,-6.4,2.6)
    local e=-q.re
    local x,y,z=reach(UPPER+1,LOWER+1,sx,sy,sz,sx+cw*q.rx-sw*q.ry,sy+sw*q.rx+cw*q.ry,max(1.4,sz+q.rz),ARM,FORE,-.8*cw-e*sw,-.8*sw+e*cw,-.4)
    -- Both ends of the spear stay above the ground.
    local least,most=asin(max(-1,min(1,(.7-z)/TIP))),asin(max(-1,min(1,(z-.9)/BUTT)))
    local e=q.se
    if e<=pi/2 then e=max(least,min(e,most<pi/2 and max(most,least) or e)) if q.se>most and most>1.1 then e=q.se end
    elseif e>pi-least then e=pi-least end
    -- An upright spear lifts the hand, so its end stands on the ground.
    if sin(e)*BUTT>z-.9 then z=sin(e)*BUTT+.9 x,y,z=reach(UPPER+1,LOWER+1,sx,sy,sz,x,y,z,ARM,FORE,-.8*cw+q.re*sw,-.8*sw-q.re*cw,-.4) end
    Fire.hang(SPEAR,x,y,z,yaw+q.sa,e)
  end
  local function shielded(q,out)
    local yaw=q.yaw
    local c,s=cos(yaw),sin(yaw)
    -- The shield leans around its lower edge. In the fall it stays where it stood.
    joint(SHIELD,ROOT,c*q.sx-s*q.sy,s*q.sx+c*q.sy,max(0,q.sz),yaw+q.st,-q.sl,q.sr)
    -- The veins of the shield go out after it lies on the ground.
    spot(EMBER,SHIELD,0,0,0) Z[EMBER]=out
    local sx,sy,sz=place(CHEST,-.4,6.4,2.6)
    local x,y,z=place(SHIELD,-2.2,0,TALL*.55)
    if q.limp>0 then
      local a,b,d=place(SHIELD,-1,0,TALL*.96)
      local g=min(1,q.limp)
      x,y,z=mix(x,a,g),mix(y,b,g),mix(z,d,g)
      if q.limp>1 then
        -- The hand lets it go and falls to the side.
        local a,b=place(CHEST,-2,14,-1)
        g=min(1,q.limp-1) x,y,z=mix(x,a,g),mix(y,b,g),mix(z,1.6,g)
      end
    end
    reach(UPPER,LOWER,sx,sy,sz,x,y,z,ARM,FORE,-.7*c-.8*s,-.7*s+.8*c,-.5)
  end
  local function below(p)
    local on,round,run=1,0,p.run
    if (p.turn or 0)~=0 then on,round=cos(p.turn),sin(p.turn) end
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
      if a>0 then z=max(z,3.6*sin(a)-.5*(1-cos(a))) elseif a<0 then z=max(z,-1.6*sin(a)) end
      joint(FOOT+i,ROOT,x+min(0,q.x+2)*(q.pitch<-.5 and 1 or 0),y,z+1.8,q.yaw*.3+d*.18,a,0)
      local hx,hy,hz=place(FOOT+i,-.8,0,.6)
      local sx,sy,sz=place(HIPS,.1,d*2.7,-.6)
      -- The knees of a body that lies on its back point up.
      reach(THIGH+i,SHIN+i,sx,sy,sz,hx,hy,hz,UP,LOW,1,d*.3,q.pitch<-.3 and min(1.2,-.1+2*(-.3-q.pitch)) or -.1)
      spot(VEIN+i,SHIN+i,0,0,0) Z[VEIN+i]=min(1.3,q.heat)
      -- The plates of the skirt hang down and swing with the steps.
      x,y,z=place(HIPS,i==0 and 3.6 or -3.4,0,1)
      spot(SKIRT+i,ROOT,x+(i==0 and .4+gait*1.4*abs(sin(TAU*p.step)) or -.5-gait*(1.4+1.2*p.run)),y+.3*sin(slow*2+i),max(1.6,z-6.6+gait*(.8+p.run)))
      x,y,z=place(HIPS,0,d*4.6,.8)
      spot(SKIRT+2+i,ROOT,x+gait*.8*sin(TAU*(p.step+i*.5)),y+d*.8,max(1.4,z-5.4))
    end
  end
  local function trail(on)
    if not on then for j=0,3 do Z[TRAIL+j]=0 end return end
    local sx,sy,sz=place(CHEST,-.4,-6.4,2.6)
    local x,y,z=place(SPEAR,TIP,0,0)
    local ax,ay,az,bx,by,bz=x-sx,y-sy,z-sz,tx-sx,ty-sy,tz-sz
    local la,lb=sqrt(ax*ax+ay*ay+az*az),sqrt(bx*bx+by*by+bz*bz)
    for j=0,4 do
      local v=j*.25
      local g,h=(1-v)/max(.1,la),v/max(.1,lb)
      local vx,vy,vz=ax*g+bx*h,ay*g+by*h,az*g+bz*h
      local l=(la*(1-v)+lb*v)/max(.2,sqrt(vx*vx+vy*vy+vz*vz))
      spot(TRAIL+j,ROOT,sx+vx*l,sy+vy*l,max(.5,sz+vz*l))
    end
    spot(TRAIL+5,SPEAR,TIP-10,0,0)
  end
  local function move(s,p)
    local w,h,f,fall=p.wind,p.hit,p.follow,p.fall
    gait,slow=p.pace*(1-fall),TAU*p.time*.25
    N[11]=N[11]-8*Rig.k
    local late,phase=h>0 and 1 or max(0,(f-.7)/.3),1
    if late>0 and (p.act==nil or p.act=='heavy' or p.act=='sweep') then
      local a,b,c
      a,b,c,phase=Poses.before(w,h,f,.38)
      posture(old,s,p,a,b,c)
      upper(old) armed(old)
      tx,ty,tz=place(SPEAR,TIP,0,0)
    end
    posture(q,s,p,w,h,f)
    s.fire=min(1.4,q.heat)*.9
    upper(q) armed(q) shielded(q,1-ease(.9,1,fall))
    for i=0,1 do
      joint(HAND+i,LOWER+i,FORE,0,0,0,.2,0)
      -- The dome follows the chest more than the arm.
      local o,m=(UPPER+i)*12,CHEST*12
      local up=(N[m+2]*N[o]+N[m+6]*N[o+4]+N[m+10]*N[o+8])/max(1e-9,Rig.k*Rig.k)
      joint(DOME+i,CHEST,-.4,(1-2*i)*6.4,2.9+.9*max(0,up),0,0,(1-2*i)*(.1+.55*max(-.4,up)))
      spot(SEAM+i,DOME+i,0,0,0) Z[SEAM+i]=q.heat>.2 and 1 or 0
    end
    joint(NECK,CHEST,.4,0,3.6,q.ny,q.np-(q.pitch<-.5 and 0 or q.pitch+q.bend),0)
    joint(HEAD,NECK,.2,0,3.2,q.hy,q.hp-q.np,q.ht)
    spot(EYES,HEAD,0,0,0) Z[EYES]=max(0,q.eye)*(1+.2*max(0,q.heat-1))
    spot(HEART,CHEST,0,0,0) Z[HEART]=min(1.7,q.heat)
    below(p) trail(late>0 and phase<0)
    -- Smoke comes out of the helm, and sparks out of the shield.
    for i=0,2 do
      local v=p.time*.5+(p.u or 0)*1.4+i*.33
      v=v-floor(v)
      local x,y,z=place(HEAD,1.6,(i-1)*1.2,3)
      spot(SMOKE+i,ROOT,x-2*v-9*gait*v,y+1.2*sin(v*5+i*2),z+13*v)
      local r=(1.3+2.6*v)*Rig.k
      Poses.puff(SMOKE+i,r*.8,0,r,.5*q.smoke*sin(pi*min(1,v*1.2+.05))*(1-ease(.8,1,fall)))
    end
    for i=0,1 do
      local v=p.time*.75+(p.u or 0)*1.1+i*.5
      v=v-floor(v)
      local x,y,z=place(SHIELD,2,(i-.5)*5,9+6*i)
      spot(SPARK+i,ROOT,x+1.5*v,y+1.6*sin(v*7+i),z+12*v) Z[SPARK+i]=q.heat>.5 and v<.85 and 1 or 0
    end
  end
  M.bale_guard={build=build,move=move,acts={'flinch','roar','guard','open','bash','heavy','sweep','stomp','salute','look','shift'},idle={{'look',3.6},{'shift',2}}}
end
-- The times of the movements, as in surtar.lua:
--   bash 1.3@.6    The shield strikes 1.9 tiles ahead.
--   heavy 1.5@.7   The spear strikes 2.5 tiles ahead.
--   sweep 1.5@.7   The spear goes from right to left, 2.3 tiles around him.
--   stomp 1.5@.7, roar 1.8@.6, salute 2.4, flinch .5
-- The holds are guard, with the shield in front from the feet to the eyes, and open, with the shield at the side and the chest free.
-- A death takes 2.8 seconds. The shield stands for a moment after the body lies, and it falls last.
function P.motion(T) T.clocks.bale_guard=1.05 T.others.bale_guard={40,1.6} end
function P.cast(add)
  add('bale_guard','bale_guard',{c=0x2f2c34,plate=0x514d58,rim=0x86583a,horn=0x5a4c44,tip=0x9a8874,steel=0x9a98a4,wood=0x3c2c28,cloth=0x4a1c1a,smoke=0x6a6066,
    fire=0xe8481a,fire2=0xff8c24,hot=0xffdc78,k=1.55},130,130)
end
return P
