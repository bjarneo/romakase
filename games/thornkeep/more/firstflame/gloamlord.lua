-- The Gloam Lord: a tall body of shadow with a crown of thorns. Four arms of smoke come and go behind his own two arms, and his cloak
-- lies on the ground around him.
local P={}
local sin,cos,pi,max,min,abs,sqrt,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor
local TAU=2*pi
function P.models(M,kit)
  local Rig,Poses,Fire,ROOT=kit.Rig,require 'poses',require 'more.firstflame.fire',kit.ROOT
  local ease,bump,mix,place,reach,above,strike,swing=Poses.ease,Poses.bump,Poses.mix,Poses.place,Poses.reach,Poses.above,Poses.strike,Poses.swing
  local limb,ball,egg,tri,dot,bond,streak=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.dot,Rig.bond,Rig.streak
  local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
  local dim=require('wings').dim

  -- The nodes. The left part of a pair comes first. SMOKE holds the four arms of smoke with four nodes each: upper left, upper right,
  -- lower left and lower right. SHADE holds the three shadows with two nodes each.
  local CHEST,RIBS,CORE,HEAD,EYES,CROWN,TAIL,UPPER,LOWER,HAND,CLAW=1,2,4,5,6,7,8,10,12,14,16
  local SMOKE,MID,TIPS,FOG,POOL,HOLE,RAY,PUFF,ORB,MOTE,SHADE,HEM=18,34,46,58,63,64,68,76,80,82,87,93
  local STRIPS,FOGS,HOLES,DROPS,MOTES,THORNS,HEMS=10,4,4,2,4,6,4
  local ARM,FORE=10.4,10.8                       -- The bones of his own arms.
  local LONG,FAR=9.4,10                          -- The bones of the arms of smoke.
  local HIGH=25                                  -- The height of the chest.
  -- The strips of the cloak hang from the front of the left shoulder around the back to the right one: an angle and a place.
  local seam={}
  for i=0,STRIPS do
    local a=(34+292*i/STRIPS)*pi/180
    seam[i]={cos(a),sin(a),-1.8+4.2*cos(a),6.4*sin(a),5.2-1*max(0,cos(a))}
  end
  -- The places of the shoulders of smoke on the chest.
  local roots={{-2.4,3.6,6.4},{-2.4,-3.6,6.4},{-1.6,3.4,-.6},{-1.6,-3.4,-.6}}
  -- The options of a look:
  --   c, plate, dark      The body, the smooth face and the ribs, and the cloak.
  --   claw, glow, eye     The claws, the light in the chest, and the eyes.
  --   smoke, thorn        The smoke of the four arms, and the crown.
  --   k                   The size.
  local function build(s,o)
    local m=s.m
    local c,plate,dark,claw,glow,eye,smoke,thorn=o.c,o.plate,o.dark,o.claw,o.glow,o.eye or 0xffffff,o.smoke,o.thorn
    m.size,m.anger,m.falls,m.held,m.rate=o.k or 1,true,3.2,.9,30
    m.mouth={HEAD,3,0,-1}
    m.lamps={{EYES,2.4,0,1,13,{214,204,255}},{ORB,0,0,0,34,{255,214,140},sized=true},{ORB+1,0,0,0,34,{255,214,140},sized=true},{HOLE,4,0,0,40,{255,214,140},sized=true}}
    s.fine=true
    local fine=.36/(o.k or 1)
    -- The body: a thin chest, ribs that open like two doors, and the light behind them.
    s.node=CHEST
    egg(s,-1.4,0,.2,3.2,4.4,5.8,c) limb(s,-1,-5.4,4.4,-1,5.4,4.4,1.9,1.9,c)
    for d=-1,1,2 do
      limb(s,-1,d*5,4.6,-3.8,d*9,10.4,1.9,fine,dark)
    end
    s.node=CORE egg(s,0,0,0,1.8,2.8,4.1,glow,true) egg(s,.9,0,.2,1.3,1.5,2.6,0xeed4ff,true)
    for i=0,1 do
      local d=1-2*i
      s.node=RIBS+i for j=0,2 do limb(s,0,0,3.2-2.8*j,2.9-.3*j,-d*3.6,2.5-2.9*j,1.05-.08*j,.5,plate) end
    end
    -- Below the ribs the body is a column of shadow.
    bond(s,CHEST,-1,0,-3,TAIL,0,0,0,3.6,3.4,c) bond(s,TAIL,0,0,0,TAIL+1,0,0,0,3.4,3.8,dark)
    for i=0,HEMS-1 do bond(s,TAIL+1,0,0,.6,HEM+i,0,0,0,2.7,fine,i%2==0 and c or dark) end
    Poses.mist(s,FOG,FOGS,smoke)
    -- The head: a tall smooth plate without a mouth, and two white eyes.
    bond(s,CHEST,-.6,0,5,HEAD,-1,0,-1.8,2,1.6,c)
    s.node=HEAD
    egg(s,-.5,0,1,3.1,2.8,4.1,c) egg(s,.8,0,.6,2.2,2.3,3.8,plate) limb(s,1,0,-1.4,2.2,0,-6,1.6,.24,plate)
    s.node=EYES for d=-1,1,2 do limb(s,2.8,d*1.05,.5,1.7,d*2.3,2,.7,.26,eye,true) end
    -- The crown: a ring with thorns of shadow. The thorns bend out and then up, so it stays a crown from every side.
    s.node=CROWN
    for i=0,THORNS-1 do
      local a=i*TAU/THORNS
      local x,y=cos(a),sin(a)
      local h=i==0 and 1.25 or i==3 and 1.1 or .9
      limb(s,x*2.7,y*2.7,-.4,x*4.8,y*4.8,2.4,1.25,.95,thorn) limb(s,x*4.8,y*4.8,2.4,x*4.5,y*4.5,2.4+6*h,.95,fine,i%2==0 and thorn or dim(thorn,1.3))
    end
    -- His own arms, and hands with four long claws and a thumb.
    for i=0,1 do
      local d=1-2*i
      s.node=UPPER+i limb(s,0,0,0,ARM,0,0,1.7,1.2,c)
      s.node=LOWER+i limb(s,0,0,0,FORE,0,0,1.35,.95,c)
      s.node=HAND+i egg(s,1.3,0,0,2,1.8,1,c) limb(s,.7,-d*1.2,0,3.4,-d*3.2,-1.6,.7,fine,claw)
      s.node=CLAW+i for j=-1.5,1.5 do limb(s,-2.4,j*.8,0,0,j*1.5,.2,.7,.6,c) limb(s,0,j*1.5,.2,6.4,j*2,-1.2,.66,fine,claw) end
      s.node=ORB+i ball(s,0,0,0,3.2,0xffc45c,true) ball(s,0,0,1.8,2.4,0xfff6d8,true)
    end
    -- The arms of smoke.
    for i=0,3 do
      local n=SMOKE+4*i
      local col=i<2 and smoke or dim(smoke,.86)
      s.node=n limb(s,0,0,0,LONG,0,0,.8,1.35,col)
      s.node=n+1 limb(s,0,0,0,FAR,0,0,1.35,.8,col)
      s.node=n+2 egg(s,1.2,0,0,1.8,1.6,.95,col)
      s.node=n+3 for j=-1,1 do limb(s,-1.4,j*.9,0,5.6,j*2.1,-1,.8,fine,claw) end
    end
    -- The cloak: strips that hang from the shoulders and lie on the ground in long ends.
    for i=0,STRIPS-1 do
      local a,b=seam[i],seam[i+1]
      local col=i%2==0 and dark or dim(dark,1.34)
      local p,q={a[3],a[4],a[5],CHEST},{b[3],b[4],b[5],CHEST}
      tri(s,p,q,{0,0,0,MID+i+1},col) s.n=s.n-1 tri(s,p,{0,0,0,MID+i+1},{0,0,0,MID+i},col)
      tri(s,{0,0,0,MID+i},{0,0,0,MID+i+1},{0,0,0,TIPS+i},col)
      s.n=s.n-1 bond(s,MID+(i<STRIPS/2 and i+1 or i),0,0,0,TIPS+i,0,0,0,fine*1.6,fine,col)
    end
    for i=0,HOLES-1 do
      s.node=HOLE+i ball(s,0,0,0,1.6,0xffb648,true) ball(s,.2,0,.1,1.1,0xfffdf0,true)
      streak(s,{0,0,0,HOLE+i,11},{0,0,0,RAY+2*i,0},{0,0,0,RAY+2*i+1,0},0xffeeb0)
    end
    for i=0,DROPS-1 do s.node=PUFF+i limb(s,0,0,0,0,0,5.4,2.3,fine,i%2==0 and smoke or c) end
    for i=0,MOTES-1 do s.node=MOTE+i ball(s,0,0,0,1,i%2==0 and 0xffd884 or 0xfff2c4,true) end
    s.node=POOL egg(s,0,0,0,11,11,.5,dim(dark,.75))
    -- The three shadows: a cloak, a head and two eyes.
    for i=0,2 do
      s.node=SHADE+2*i limb(s,-2.6,0,.8,0,0,14.4,1.1,3.9,o.shade) for d=-1,1,2 do limb(s,0,d*2.4,16,5.4,d*7.6,10,1.9,fine,o.shade) end
      s.node=SHADE+2*i+1 egg(s,0,0,0,2.6,2.3,3.6,o.shade) limb(s,-.6,0,2.4,-1.6,0,7,1.4,fine,o.shade) limb(s,2.4,-1.5,.9,2.4,1.5,.9,.62,.62,eye,true)
    end
  end

  -- Key poses. The hands are places from the shoulder, in axes that turn with the chest but do not lean with it.
  local normal={x=0,y=0,z=0,yaw=0,pitch=.1,roll=0,twist=0,np=.36,ny=0,hp=.05,ht=0,
    rx=6,ry=-1.6,rz=-15,re=.6,lx=7,ly=2.4,lz=-13.6,le=.6,drop=0,curl=.4,palm=.35,
    -- The pairs of arms of smoke. big is the size of a pair, and the hand of the left arm is a place from its shoulder.
    -- side lets the right arms of smoke follow the right hand.
    b1=.5,x1=2,y1=11.5,z1=7,b2=.5,x2=9,y2=7.4,z2=-5,side=0,
    -- The ribs are closed at 0. flare lifts the cloak to the sides, stream blows it back, and rim is the way of its ends on the ground.
    open=.1,flare=.3,stream=0,rim=1,
    -- sink goes from 0 to 1 while the body falls into the ground. burn and heat show the holes, and puff the clouds.
    sink=0,burn=0,heat=1,puff=0,eye=1,orb=0,
    -- The crown leaves the head at 1.
    crown=0}
  local pose,to,start=Poses.poser(normal)
  local READY=pose{z=2,pitch=.2,np=.42,hp=-.05,rx=1,ry=-10.6,rz=6,re=.7,lx=12,ly=6,lz=-2,le=.6,drop=.8,curl=.45,palm=.6,b1=1,x1=-1,y1=11,z1=11,b2=1,x2=9,y2=10,z2=-5,open=.4,flare=.5,eye=1.2}
  local acts={
    claw={
      pose{x=-2,z=2.4,pitch=.04,twist=-.75,np=.4,ny=.6,hp=-.1,rx=-4,ry=-9,rz=9,re=.6,lx=8,ly=5,lz=-6,curl=.05,palm=-.5,b1=1,x1=-1,y1=11,z1=10,b2=1,x2=9,y2=9,z2=-4,flare=.5,open=.3,eye=1.2},
      pose{x=5,z=-2,pitch=.4,twist=.7,np=.6,ny=-.5,hp=-.1,rx=14.6,ry=6,rz=-7,re=.8,lx=-3,ly=8,lz=-8,curl=.75,palm=.3,b1=1,x1=-3,y1=12,z1=8,b2=1,x2=2,y2=12,z2=-2,flare=.6,stream=.2,open=.5,eye=1.3},
      pose{x=3.6,z=-1.4,pitch=.32,twist=.6,np=.55,ny=-.4,rx=8,ry=9,rz=-9,re=.9,lx=-1,ly=7,lz=-9,curl=.7,palm=.4,b1=1,x1=-2,y1=12,z1=8,b2=1,x2=4,y2=11,z2=-3,flare=.4,stream=.1,open=.3}},
    -- Three right arms come down together.
    heavy={
      pose{x=-3.4,z=4.6,pitch=-.14,twist=-.55,np=.2,ny=.5,hp=-.2,rx=-3,ry=-8,rz=16,re=1.1,lx=12,ly=5,lz=-1,le=.6,curl=0,palm=-.7,side=1,b1=1.15,x1=4,y1=12,z1=6,b2=1.15,x2=9,y2=9,z2=-4,open=.5,flare=.8,eye=1.5},
      pose{x=6,z=-6,pitch=.62,twist=.6,np=.85,ny=-.4,hp=-.25,rx=15,ry=2,rz=-14,re=.7,lx=-5,ly=10,lz=2,le=.6,curl=.85,palm=.4,side=1,b1=1.15,x1=-4,y1=12,z1=9,b2=1.15,x2=-2,y2=13,z2=2,open=.6,flare=1,stream=.3,eye=1.5},
      pose{x=4.8,z=-5,pitch=.54,twist=.5,np=.75,ny=-.3,hp=-.2,rx=12.5,ry=3,rz=-14.5,re=.8,lx=-3,ly=9,lz=-3,le=.6,curl=.8,palm=.5,side=1,b1=1,x1=-3,y1=12,z1=8,b2=1,x2=2,y2=12,z2=-1,open=.4,flare=.5,stream=.1,eye=1.3}},
    -- His hands go into the ground, and the arms of smoke come out of it at another place.
    reach={
      pose{x=1,z=-3,pitch=.34,np=.55,hp=-.1,rx=11,ry=-3,rz=-19,re=.8,lx=11,ly=3,lz=-19,le=.8,curl=.2,palm=.9,b1=0,b2=0,flare=.7,open=.3,eye=1.3},
      pose{x=2.6,z=-5.6,pitch=.56,np=.8,hp=-.25,rx=13,ry=-4,rz=-18.6,re=.8,lx=13,ly=4,lz=-18.6,le=.8,curl=.2,palm=1.1,b1=1.2,b2=1.2,flare=1,open=.7,eye=1.6},
      pose{x=2,z=-4.6,pitch=.48,np=.7,hp=-.15,rx=12,ry=-4,rz=-18.6,re=.8,lx=12,ly=4,lz=-18.6,le=.8,curl=.4,palm=1,b1=1,b2=1,flare=.7,open=.5,eye=1.4}},
    -- All light goes into his hands. At the blow he closes them.
    snuff={
      pose{x=-1,z=7,pitch=-.22,np=-.1,hp=-.35,rx=3,ry=-14,rz=8,re=.3,lx=3,ly=14,lz=8,le=.3,curl=-.1,palm=-1,b1=1.2,x1=-1,y1=13,z1=12,b2=1.2,x2=5,y2=13,z2=-1,open=.8,flare=1,orb=1,eye=1.2},
      pose{x=1,z=-1,pitch=.3,np=.7,hp=.1,rx=12,ry=2.4,rz=-3,re=1.1,lx=12,ly=-2.4,lz=-3,le=1.1,curl=1.25,palm=.3,b1=1.1,x1=8,y1=5,z1=4,b2=1.1,x2=10,y2=5,z2=-1,open=0,flare=.1,orb=.2,eye=1.9},
      pose{x=.6,z=.4,pitch=.2,np=.5,hp=.05,rx=11,ry=.4,rz=-5,re=1,lx=11,ly=-.4,lz=-5,le=1,curl=1.2,palm=.3,b1=1,x1=6,y1=8,z1=4,b2=1,x2=10,y2=7,z2=-2,open=.1,flare=.25,orb=0,eye=1.7}}}
  local GATHER=pose{x=-1,z=-5,pitch=.56,np=1.1,hp=.4,rx=7,ry=4.5,rz=-3,re=1.3,lx=7,ly=-4.5,lz=-3,le=1.3,curl=.7,palm=.4,b1=.7,x1=8,y1=2,z1=2,b2=.7,x2=8,y2=2,z2=-2,flare=.05,rim=.7,open=0,eye=.7}
  local PROUD=pose{x=1,z=7,pitch=-.34,np=-.25,hp=-.45,rx=-1,ry=-16,rz=6,re=.3,lx=-1,ly=16,lz=6,le=.3,curl=0,palm=-.4,b1=1.35,x1=-3,y1=11,z1=14,b2=1.35,x2=3,y2=14,z2=-6,open=1,flare=1.2,rim=1.15,eye=1.7}
  local HURT=pose{x=-3.4,z=-.6,yaw=.25,pitch=-.14,twist=.3,np=.15,ny=.4,hp=.1,ht=.3,rx=6,ry=-3,rz=2,re=1.2,lx=2,ly=10,lz=-3,curl=.3,palm=-.6,b1=.3,b2=.3,flare=.5,stream=-.3,eye=.8}
  -- Light burns him. The arms cross before the face, and the arms of smoke are gone.
  local BURNT=pose{x=-5,z=-4,yaw=-.2,pitch=-.2,twist=-.3,np=.5,ny=-.5,hp=.4,ht=-.3,rx=9.4,ry=6.4,rz=6.4,re=1.3,lx=9.4,ly=-5,lz=8,le=1.3,curl=.2,palm=-.9,b1=0,b2=0,flare=.75,rim=.7,stream=-.5,open=.4,eye=.6}
  local RISEN=pose{x=2,z=3,pitch=.04,np=.25,hp=-.2,rx=4,ry=-13,rz=1,re=.6,lx=4,ly=13,lz=1,le=.6,curl=.05,palm=-.2,b1=1.2,x1=-2,y1=12,z1=12,b2=1,x2=6,y2=12,z2=-3,open=.6,flare=.9,eye=1.5}
  local BOW=pose{x=1,z=-4,pitch=.5,np=.8,hp=.1,rx=2,ry=-13,rz=-5,re=.4,lx=2,ly=13,lz=-5,le=.4,curl=0,palm=-.6,b1=0,b2=0,flare=.7,open=1,eye=1.6}
  local SIT=pose{x=-3,z=-6.4,pitch=-.02,np=.36,hp=.1,rx=11.4,ry=-3.4,rz=-6.6,re=.9,lx=11.4,ly=3.4,lz=-6.6,le=.9,drop=.2,curl=.9,palm=.35,b1=.45,x1=-2,y1=9,z1=9,b2=0,flare=.42,rim=1.25,open=.05,eye=.9}
  local LOOK=pose{x=.6,z=.6,pitch=.14,np=.6,hp=.2,rx=10,ry=-1,rz=-2,re=1,curl=.25,palm=-.9}
  -- Dead: the cloak lies on the ground, and the crown lies on it.
  local HEAP=pose{x=1,z=-22,pitch=1.1,np=1.3,hp=.1,rx=12,ry=-6,rz=-3,re=.6,lx=9,ly=8,lz=-3,le=.6,curl=.45,palm=.1,b1=0,b2=0,flare=1.05,rim=1.2,sink=.36,eye=0,crown=1}

  local function posture(q,s,p,w,h,f)
    local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
    local gait=p.pace*(1-fall)
    local slow=TAU*p.time*.25
    local anger=(p.anger or 0)*(1-fall)
    start(q)
    -- One pair of the arms of smoke comes while the other one goes.
    q.b1,q.b2=max(0,.45+.6*sin(slow)),max(0,.45-.6*sin(slow))
    to(q,READY,anger)
    q.z=q.z+1*sin(slow*2) q.y=q.y+.6*sin(slow) q.rz=q.rz+.7*sin(slow*2-.9) q.lz=q.lz+.7*sin(slow*2-1.3) q.flare=q.flare+.04*sin(slow*2-1)
    q.z1=q.z1+1.4*sin(slow*2-.6) q.y1=q.y1+.8*sin(slow*2+.6) q.z2=q.z2+1.2*sin(slow*2-2)
    if gait>0 then
      local a=TAU*p.step
      q.x=q.x+2.6*gait q.pitch=q.pitch+.26*gait q.np=q.np+.18*gait q.stream=q.stream+gait*(.8+.08*sin(2*a)) q.flare=q.flare*(1-.4*gait)
      q.z=q.z+gait*(1.1*sin(2*a)-1) q.twist=q.twist+.12*gait*sin(a) q.roll=q.roll+.05*gait*sin(a)
      local g=gait*(1-anger)
      q.rx,q.lx=q.rx-8*g-2.4*gait*sin(a),q.lx-8*g+2.4*gait*sin(a) q.ry,q.ly=q.ry-2.6*g,q.ly+2.6*g q.rz,q.lz=q.rz+2*g,q.lz+2*g q.palm=q.palm-.6*g
      q.x1,q.x2=q.x1-6*g,q.x2-8*g
    end
    local still=1-k
    if w+h+f>0 and still>0 then
      strike(to,q,acts.claw[1],w*still,acts.claw[2],h*still,acts.claw[3],f*still)
      q.rx,q.ry,q.rz=q.rx+16*w*h*still,q.ry-12*w*h*still,q.rz+8*w*h*still
    end
    q.ground=0 q.split=0 q.pull=0
    if k>0 then
      local set=acts[act]
      if set then
        if w+h+f<=0 and at>=1 then w,h,f=swing(u) end
        local hold=at<1 and ease(.3,.95,u/at) or 1
        w=w*(.86+.14*hold)
        strike(to,q,set[1],w*k,set[2],h*k,set[3],f*k)
        local c=w*h*k
        local v=at<1 and max(0,(u-at)/(1-at)) or f>0 and 1-f or 0
        if act=='heavy' then q.rx,q.rz=q.rx+34*c,q.rz+26*c q.z=q.z-8*w*(1-w)*k
        elseif act=='reach' then
          -- ground goes from 0 to 1 while the arms come out of the ground, and back to 0 at the end.
          q.ground=u<at and .02+.16*ease(.4,.9,u/at) or (.18+.82*ease(0,.07,v))*(1-ease(.6,.94,v))
          if q.ground>0 then local g=ease(.35,.5,u/at) q.b1,q.b2=u<at and g or 1.15*(1-ease(.86,.97,v)),u<at and g or 1.15*(1-ease(.86,.97,v)) end
          q.pull=u<at and 0 or ease(.12,.4,v) q.puff=q.puff+.8*bump(0,.1,.4,1,v)*k
        elseif act=='snuff' then q.pull=u<at and u/at or 1 q.orb=u<at and ease(.12,.9,u/at)*k or (1-ease(0,.12,v))*k q.puff=q.puff+bump(0,.1,.3,.8,v)*k end
        local tremble=sin(u*110)*w*k*.35
        q.rz,q.lz=q.rz+tremble,q.lz-tremble
      elseif act=='roar' then
        local g,o=ease(0,.24,u),ease(.24,.4,u)
        if at<1 then g,o=ease(0,.5,u/at),ease(at-.06,at+.05,u) end
        local back=1-ease(.64,.97,u)
        to(q,GATHER,k*g*(1-o)) to(q,PROUD,k*o*back)
        local tremble=sin(u*90)*o*back*k
        q.open=q.open+.08*tremble q.rz,q.lz=q.rz+.7*tremble,q.lz-.7*tremble q.z1=q.z1+.8*tremble q.flare=q.flare+.06*tremble q.ht=q.ht+.1*tremble
      elseif act=='split' then
        -- He bows and closes. At the blow three shadows step out of him, and they go into the ground at the end.
        local g,o=ease(0,.3,u),ease(.34,.46,u)
        if at<1 then g,o=ease(0,.7,u/at),ease(at-.04,at+.06,u) end
        local back=1-ease(.8,1,u)
        to(q,GATHER,k*g*(1-o)) to(q,BOW,k*o*back)
        q.split=at<1 and max(0,(u-at)/(1-at)) or max(0,(u-.42)/.58) if q.split>0 and q.split<1 then q.split=max(.001,q.split) else q.split=0 end
        q.puff=q.puff+bump(.1,.4,.6,.9,u)*k
      elseif act=='fade' then
        -- He falls into the ground, and only a dark place stays. A pose that stays keeps the dark place.
        if u<1 then k=u>.5 and 1 or k else u,k=k,min(1,k*5) end
        to(q,GATHER,ease(0,.3,u)*k) q.sink=max(q.sink,ease(.14,.92,u)*k) q.puff=q.puff+bump(.12,.45,.7,1,u)*k
        q.eye=q.eye*(1+.5*bump(.2,.4,.5,.8,u)*k)
      elseif act=='rise' then
        -- The crown comes first out of the ground, then the body, and the arms of smoke open last.
        if u<.7 then k=1 end
        local out=ease(.08,.62,u)
        to(q,GATHER,k*(1-ease(.2,.6,u))) to(q,RISEN,k*bump(.46,.72,.8,1,u)) q.sink=max(q.sink,(1-out)*k) q.puff=q.puff+bump(.0,.15,.5,.8,u)*k
      elseif act=='flinch' then to(q,HURT,k*bump(0,.2,.45,1,u))
      elseif act=='burn' then
        to(q,BURNT,k*bump(0,.12,.7,1,u)) q.burn,q.heat=max(.02,u),k
        local shiver=sin(u*120)*bump(0,.1,.6,.8,u)*k q.x,q.ht=q.x+.4*shiver,q.ht+.05*shiver
        q.puff=q.puff+.7*bump(.05,.2,.6,1,u)*k
      elseif act=='sit' then
        if u<1 then k=k*ease(0,.3,u)*(1-ease(.76,1,u)) end
        local b=q.b1
        to(q,SIT,k) q.b1=mix(q.b1,b*.8,k)
        -- One claw after the other one knocks on the arm of the throne.
        q.curl=q.curl+.12*sin(slow*8)*max(0,sin(slow))*k
      elseif act=='look' then
        local a=bump(0,.15,.4,.55,u)-bump(.45,.6,.82,1,u)
        q.ny,q.ht=q.ny+.6*a*k,q.ht+.25*a*k q.twist=q.twist+.2*a*k
      elseif act=='shift' then
        -- He lifts a hand and looks at it.
        local a=bump(0,.25,.75,1,u)*k
        to(q,LOOK,a) q.curl=q.curl+.35*a*sin(u*20)
      end
    end
    if fall>0 then
      -- Light breaks out of him. He grows once more, the arms tear away, and he falls together. The crown falls last on the cloak.
      local a,b=ease(0,.16,fall),ease(.42,.76,fall)
      to(q,PROUD,a*(1-b)) to(q,HEAP,b)
      q.crown=ease(.56,.84,fall)
      q.burn,q.heat=max(q.burn,bump(.04,.3,.55,.8,fall)*.55),1.15 q.puff=q.puff+bump(.35,.6,.75,1,fall) q.open=q.open*(1-b) q.eye=q.eye*(1-ease(.4,.62,fall))
      q.b1,q.b2=q.b1*(1-ease(.2,.42,fall)),q.b2*(1-ease(.28,.5,fall))
      local shiver=sin(fall*200)*bump(.1,.2,.4,.5,fall) q.x,q.ht=q.x+.3*shiver,q.ht+.06*shiver
    end
  end

  local q={}
  local function arm(i,x,y,z,e,cw,sw)
    local d=1-2*i
    local sx,sy,sz=place(CHEST,-1,d*5.6,4.4)
    -- While the body goes into the ground, the hands follow it into the dark place.
    local g=1-.8*ease(.4,.92,q.sink)
    local hx,hy,hz=sx+(cw*x-sw*y)*g,sy+(sw*x+cw*y)*g,max(1.4,sz+z)
    e=d*e
    reach(UPPER+i,LOWER+i,sx,sy,sz,hx,hy,hz,ARM,FORE,-.8*cw-e*sw,-.8*sw+e*cw,-.15-1.5*q.drop)
    joint(HAND+i,LOWER+i,FORE,0,0,0,q.palm,0)
    above(HAND+i,4.6,.9)
    joint(CLAW+i,HAND+i,4.6,0,.3,0,q.curl*1.7,0)
    above(CLAW+i,6.4,1.4)
  end
  -- The three shadows step out ahead and to both sides, bend to the ground and vanish.
  local function shades()
    local v=q.split
    for i=0,2 do
      local n=SHADE+2*i
      local on=v>0 and ease(0,.12,v)*(1-ease(.78,.98,v)) or 0
      if on>0 then
        local a=(i-1)*1.9
        local r=27*ease(0,.42,v)
        local down=ease(.62,.95,v)
        joint(n,ROOT,q.x*.4+cos(a)*r,sin(a)*r,-6*down,a*.5,.22*(1-ease(.2,.5,v)),0)
        -- The whole shadow becomes small, so no thin lines stay at its end.
        stretch(n,on,on,on*(1-.7*down))
        spot(n+1,n,.6,0,20)
      end
      if on<.45 then on=0 end
      Z[n],Z[n+1]=on,on
    end
  end
  -- Drops of dark smoke rise from the ground around the body. t is their clock.
  local function drops(t)
    for i=0,DROPS-1 do
      local v=t+i*.29
      v=v-floor(v)
      local a=i*2.4+v*1.2
      local r=7+9*v
      local size=q.puff>.02 and min(1,q.puff)*sin(pi*min(1,v*1.1))*(1.15-.4*v) or 0
      joint(PUFF+i,ROOT,q.x*.5+cos(a)*r,sin(a)*r,.8+13*v,0,.35*sin(v*7+i),.35*cos(v*6+i*2)) stretch(PUFF+i,1,1,max(.01,size)) Z[PUFF+i]=size
    end
  end
  local function move(s,p)
    posture(q,s,p,p.wind,p.hit,p.follow)
    -- The body is high, so its depth goes to the camera. Move it back to the middle of the range.
    N[11]=N[11]-10*Rig.k
    local gait=p.pace*(1-p.fall)
    local slow,step,u=TAU*p.time*.25,TAU*p.step,p.u or 0
    local sink=q.sink
    local full,thin=1-ease(.62,.94,sink),1-ease(.86,1,sink)
    local yaw=q.yaw+q.twist
    local cw,sw=cos(yaw),sin(yaw)
    joint(CHEST,ROOT,q.x,q.y,(HIGH+q.z)*(1-sink)+1.4*sink,yaw,q.pitch+.5*sink,q.roll)
    spot(CORE,CHEST,1,0,.4) Z[CORE]=(.6+.75*max(0,q.open))*full
    for i=0,1 do joint(RIBS+i,CHEST,.7,(1-2*i)*4.1,.4,(1-2*i)*1.75*max(0,min(1.1,q.open)),0,0) end
    joint(HEAD,CHEST,-.2,0,9.6,q.ny,q.np-q.pitch+q.hp,q.ht)
    spot(EYES,HEAD,0,0,0) Z[EYES]=q.eye*(1-ease(.8,.96,sink))
    -- The crown sits on the head. In the death it falls down and lies on the cloak.
    joint(CROWN,HEAD,-.6,0,4.2,.45,-.1,0)
    if q.crown>0 then
      local v=q.crown
      local hx,hy,hz=place(HEAD,-.6,0,4.2)
      joint(CROWN,ROOT,mix(hx,q.x+5,v),mix(hy,2.4,v),max(2.4,hz*(1-v*v)+3.2*v*v+3.4*sin(pi*v)),.45+1.4*v,.5*v+2.2*sin(pi*v)*(1-v),.34*v)
    end
    local x0,y0,z0=place(CHEST,-1,0,-4.6)
    local bx,by=q.x*.4-1.2-4*gait,.8*sin(slow)+1.2*gait*sin(step)
    spot(TAIL,ROOT,mix(x0,bx,.5),mix(y0,by,.5),max(1.2,z0*.5+3*(1-sink))) spot(TAIL+1,ROOT,bx,by,max(1,3.4*(1-sink)))
    Z[TAIL],Z[TAIL+1]=full,full*(1+.3*min(1,q.flare))
    -- The lower end of the body lies on the ground in front of the cloak.
    for i=0,HEMS-1 do
      local a=(i-1.5)*.62
      local l=(8.6+1.6*(i%2)+.6*sin(slow*2-i*1.7))*(1-ease(.7,1,sink))
      spot(HEM+i,ROOT,bx+cos(a)*l-3*gait,by+sin(a)*l+.6*sin(slow*2-i),.5) Z[HEM+i]=thin
    end
    local wide=(12+2*gait+9*sin(pi*min(1,sink*1.05)))*(1-.55*ease(.9,1,sink))
    Poses.drift(FOG,FOGS,bx,by,wide,4*gait,.55,p.time)
    spot(POOL,ROOT,bx+1,by,.2) Z[POOL]=bump(.25,.7,.9,1.06,sink)
    arm(0,q.lx,q.ly,q.lz,q.le,cw,sw) arm(1,q.rx,q.ry,q.rz,q.re,cw,sw)
    -- The light in his hands, and the sparks that fly into them.
    for i=0,1 do local x,y,z=place(HAND+i,4.4,0,0) spot(ORB+i,ROOT,x,y,z+3.6) Z[ORB+i]=q.orb*(1+.12*sin(u*60+i*2)) end
    for i=0,MOTES-1 do
      local v,on=0,q.orb>.02 and u<max(.01,p.at or 1)
      if on then
        v=(u*3.2/max(.2,p.at or 1)+i*.37)%1
        local x,y,z=place(ORB+i%2,0,0,0)
        local a=i*2.5+1
        local r=26*(1-v)^1.4
        spot(MOTE+i,ROOT,x+r*cos(a+v*1.6),y+r*sin(a+v*1.6),max(1,z+r*.35*sin(i*2)))
      end
      Z[MOTE+i]=on and min(1,v*6)*(1.25-.5*v) or 0
    end
    -- The arms of smoke. e.extra takes a pair away for each number.
    local lost=p.extra or 0
    local goal=p.goal
    local tile=22.63/s.m.size
    local gx,gy=goal and goal[1]*tile or 2.6*tile,goal and goal[2]*tile or 0
    for i=0,3 do
      local n,d,r=SMOKE+4*i,1-2*(i%2),roots[i+1]
      local size=(i<2 and q.b1 or q.b2)*full
      if (i<2 and lost>=2) or (i>1 and lost>=1) then size=0 end
      if q.ground>0 then
        -- Out of the ground, in a ring around the goal. Then the claws close, and the arms pull down.
        local a=i*TAU/4+.7
        local ox,oy=cos(a),sin(a)
        local g=q.ground
        local x,y=gx+ox*7.4,gy+oy*7.4
        local lean=1.5+5*q.pull
        local hz=19*g-7*q.pull*g-3*(i%2)*g
        reach(n,n+1,x,y,-2,x-ox*lean,y-oy*lean,hz-1,LONG,FAR,ox,oy,.2)
        joint(n+2,n+1,FAR,0,0,0,.5+.9*q.pull,0) joint(n+3,n+2,3.4,0,0,0,.2+1.1*q.pull,0)
        size=size*min(1,g*5)
      elseif size>.02 then
        local x,y,z,e
        if i<2 then x,y,z,e=q.x1,d*q.y1,q.z1,.6 else x,y,z,e=q.x2,d*q.y2,q.z2,.4 end
        if i%2==1 and q.side>0 then
          -- The right arms of smoke follow the right hand, one above it and one below it.
          local v=q.side
          x,y,z=mix(x,q.rx-(i==1 and -1.5 or 2),v),mix(y,q.ry-(i==1 and 5.5 or -4.6),v),mix(z,q.rz-(i==1 and 1 or -2),v)
        end
        local g=.1+.9*min(1.15,size)
        local sx,sy,sz=place(CHEST,r[1],r[2],r[3])
        reach(n,n+1,sx,sy,sz,sx+(cw*x-sw*y)*g,sy+(sw*x+cw*y)*g,max(1.6,sz+z*g),LONG*g,FAR*g,-.6*cw-d*e*sw,-.6*sw+d*e*cw,i<2 and .5 or -.8)
        joint(n+2,n+1,FAR*g,0,0,0,q.side>0 and i%2==1 and q.palm or .5,0) joint(n+3,n+2,3.4,0,0,0,(q.side>0 and i%2==1 and q.curl or .45)*1.5,0)
        stretch(n,g,1,1) stretch(n+1,g,1,1)
        above(n+3,5.6,.8)
      end
      -- An arm comes out of the body in its full width and grows longer, because thin smoke breaks into loose dots.
      size=min(1.1,size)
      for j=0,2 do Z[n+j]=size>.08 and .5+.5*size or 0 end
      stretch(n+3,.4+.6*min(1,size),1,1) Z[n+3]=size>.42 and max(.95,size) or 0
    end
    -- The cloak. flare turns the strips from down to the side, and stream turns them back. Its ends lie on the ground around him.
    local e=max(q.flare,sink*1.5)
    local size=1-ease(.7,1,sink)
    for i=0,STRIPS do
      local a=seam[i]
      local x,y,z=place(CHEST,a[3],a[4],a[5])
      local ox,oy=a[1]*cw-a[2]*sw,a[1]*sw+a[2]*cw
      local g=slow*2-i*.9
      local e1=.16+e*(.7+.2*abs(a[2]))+.05*sin(g)
      local vx,vy,vz=ox*sin(e1)-.7*q.stream,oy*sin(e1)+.05*sin(g+step),-cos(e1)+.12*max(0,q.stream)
      local l=min(19,max(8,z-6))*size/sqrt(vx*vx+vy*vy+vz*vz)
      spot(MID+i,ROOT,x+vx*l,y+vy*l,max(.9,z+vz*l))
      if i<STRIPS then
        -- The end of the strip lies on the ground and follows later. Every second strip is longer.
        local b=seam[i+1]
        ox,oy=(a[1]+b[1])*.5*cw-(a[2]+b[2])*.5*sw,(a[1]+b[1])*.5*sw+(a[2]+b[2])*.5*cw
        g=slow*2-i*.9-1.2
        l=((i%2==0 and 23 or 18.5)+3*e)*q.rim*size+.8*sin(g)
        spot(TIPS+i,ROOT,bx+ox*l-q.stream*(11+4*(i%3))+1.2*gait*sin(2*step-i),by+oy*l*(1-.35*min(1,abs(q.stream)))+1*sin(g*.5+i)+1.6*gait*sin(step*2-i*1.4),.5+.5*(i%3))
      end
    end
    if full<1 then
      local small=full>.45 and full or 0
      Z[CHEST],Z[HEAD]=full,full
      if q.crown<=0 then local g=1-ease(.72,.94,sink) stretch(CROWN,g,g,g) Z[CROWN]=g>.4 and g or 0 end
      if size<=0 then for i=0,STRIPS do Z[MID+i]=0 end end
      for i=0,1 do Z[RIBS+i],Z[UPPER+i],Z[LOWER+i],Z[HAND+i],Z[CLAW+i]=small,small,small,small,small>0 and max(.9,small) or 0 end
    end
    if q.burn>0 then
      spot(HOLE,CHEST,1.8,2.4,2) spot(HOLE+1,CHEST,-.6,-5.4,5) spot(HOLE+2,HEAD,.6,1.9,2.2) spot(HOLE+3,TAIL,3,-1.6,1)
    end
    for i=0,HOLES-1 do
      local size=q.burn>0 and bump(0,.12,.3,.95,q.burn-i*.05)*(1.1-.1*(i%3))*q.heat*full or 0
      Z[HOLE+i]=size
      if size>0 then
        local h,o,m=(HOLE+i)*12,CHEST*12,(RAY+2*i)*12
        -- The body hides the start of a ray, so the one from the lowest hole goes to the side and is longer.
        local x,y=N[h+3]-N[o+3]+(i%2-.5)*4,min(N[h+7]-N[o+7]-2,2*Rig.k)
        local l=((i==3 and 27 or 18)+3*sin(q.burn*30+i*2))*size*Rig.k/max(1,sqrt(x*x+y*y))
        x,y=x*l,y*l
        for e=0,1 do
          local d=(e*2-1)*.24
          N[m+12*e+3],N[m+12*e+7],N[m+12*e+11]=N[h+3]+x-y*d,N[h+7]+y+x*d,N[h+11]
        end
      end
    end
    drops(p.time*.75+u*1.5) shades()
    s.fire=max(.001,Z[ORB],Z[EYES]*.9,Z[HOLE])
    -- The arms of reach come out of the ground far from the body.
    Fire.closer(HEM+HEMS,140,.2)
  end
  M.gloam_lord={build=build,move=move,acts={'flinch','roar','heavy','snuff','fade','rise','reach','split','burn','sit','look','shift'},idle={{'look',3.4},{'shift',3.4}},joins={rise='fade'}}
end
-- The times of the movements, as in surtar.lua:
--   snuff 2.2@1.2  Light flies into the upper hands, and they close at the blow.
--   heavy 1.6@.8   Three arms strike at once, 2.7 tiles ahead.
--   reach 2@.8     Arms come out of the ground at e.goal at the blow, or 2.6 tiles ahead without it.
--   split 2.2@.8   Three shadows step out of the body at the blow and stop 2.3 tiles from it.
--   roar 1.8@.7, burn 1.4, flinch .5
--   fade 1.2       The body goes into the ground. rise 1.4 follows it at another place.
-- The hold is sit. e.extra is the number of the pairs of arms that he lost, from 0 to 2. A death takes 3.2 seconds.
function P.motion(T) T.clocks.gloam_lord,T.others.gloam_lord=1.1,{52,1.5} end
function P.cast(add)
  add('gloam_lord','gloam_lord',{c=0x32264e,plate=0x8878ae,shade=0x43346e,dark=0x281a52,claw=0xcfc0ee,glow=0x9a54ff,smoke=0x5e4a8c,thorn=0x6450a0,k=1.95},170,150)
end
return P
