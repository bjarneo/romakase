-- The karakasa: an old umbrella with one leg, one eye and a long tongue. The paper is a net of points on seven ribs.
-- One number opens and closes it: 0 is closed, .2 is the normal shape, and 1 is wide open.
local sin,cos,pi,max,min,abs,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor
return function(M,kit,H)
  local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
  local limb,egg,ball,dot,bond,tri,quad=Rig.limb,Rig.egg,Rig.ball,Rig.dot,Rig.bond,Rig.tri,Rig.quad
  local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
  local ease,bump,mix,ring,swing,tone,chance,point,reach=H.ease,H.bump,H.mix,H.ring,H.swing,H.tone,H.chance,H.point,H.reach
  local ink=0x1a1026
  -- Nodes. AXIS leans, and BODY turns around it. The left part of a pair comes first.
  local AXIS,BODY,EYE,IRIS,LID,MOUTH=1,2,3,4,5,6
  local TONGUE,ARM,FORE,HAND,THIGH,SHIN,FOOT,CORD=8,14,16,18,20,21,22,23
  local TOP,RIB,PATCH,DROP=24,32,64,80
  local COLS=7
  local HIP,LONG,HUB,UPPER,LOWER,ARMUP,ARMLOW=14,25,24.5,6,5.8,4.8,4.6
  -- One cycle of the walk has two hops.
  local WALK,RUN,TREAD=38,62,22

  -- The options of a look: c the paper around the eye, hem the paper below it, cap the paper at the top, rib, wood, skin, strap, iris,
  -- tongue, patch a list of three colours, seed the bends of the old ribs, tear false for whole paper, and k the size.
  local function build(s,o)
    local m=s.m
    local c,hem,cap=o.c or 0xb8452e,o.hem or 0xe8dcc0,o.cap or 0x74281f
    local rib,wood,skin=o.rib or 0x4a2c20,o.wood or 0xa87844,o.skin or 0xdfae82
    local red=o.tongue or 0xe8455a
    m.size,m.tread,m.leg=o.k or 1.1,TREAD,RUN/13.6/1.26
    m.stride,m.first,m.falls,m.held={WALK,RUN,24,86,2.8},.2,1.7,.45
    m.mouth={MOUTH,1.8,0,0}
    m.ca,m.sa,m.bent={},{},{}
    -- The middle of a piece of paper looks to the front, and there sits the face.
    for j=0,COLS-1 do
      local a=(j+.5)*TAU/COLS
      m.ca[j],m.sa[j]=cos(a),sin(a)
      m.bent[j]=(o.bend or 1)*(chance(j,o.seed or 5)-.5)
    end
    -- The paper: the top, the part with the eye, and the part below. Two pieces that meet lie over each other for one pixel.
    -- Each piece has its own depth there, so the seam is a line and not a row of dots. The lower paper lies behind the ribs.
    for j=0,COLS-1 do
      local i=(j+1)%COLS
      local f,up=j%2==0 and 1.05 or .9,.12*j
      tri(s,{0,0,0,TOP},{0,0,0,RIB+j},{0,0,0,RIB+i},tone(cap,f),1+up)
      quad(s,{0,0,0,RIB+j},{0,0,0,RIB+i},{0,0,0,RIB+8+i},{0,0,0,RIB+8+j},tone(c,f),up-.1)
      quad(s,{0,0,0,RIB+8+j},{0,0,0,RIB+8+i},{0,0,0,RIB+16+i},{0,0,0,RIB+16+j},tone(hem,f),up-1.2)
    end
    -- The ribs show below the paper as small ends.
    for j=0,COLS-1 do bond(s,RIB+8+j,0,0,0,RIB+24+j,0,0,0,.5,.62,rib) end
    -- Patches lie on three pieces of the paper, and one piece has a tear.
    local patch=o.patch or {0xc9a86a,0x8a7a5a,0x9aa27c}
    for i=0,2 do local n=PATCH+i*4 quad(s,{0,0,0,n},{0,0,0,n+1},{0,0,0,n+2},{0,0,0,n+3},patch[i+1],i==0 and .9 or .2) end
    if o.tear~=false then local n=PATCH+12 quad(s,{0,0,0,n},{0,0,0,n+1},{0,0,0,n+2},{0,0,0,n+3},0x2c1a22,.2) end
    s.node=BODY
    limb(s,0,0,-1,0,0,HUB-1,1.1,1,wood) limb(s,0,0,HUB-1.4,0,0,HUB+2,1.6,1,rib) ball(s,0,0,HUB+2.6,1.4,o.knob or 0xd8b04a)
    -- The eye.
    s.node=EYE egg(s,0,0,0,3.9,4.7,4.8,0xfff8e4)
    s.node=IRIS egg(s,3.3,0,0,1.3,2.9,3,o.iris or 0xe09a2a) egg(s,4.1,0,0,.75,1.05,1.3,ink) dot(s,3.6,1,1.5,0xffffff,3.2,2,2)
    s.node=LID egg(s,.6,0,0,3.8,4.9,5.05,tone(c,.86)) limb(s,3.8,-3.4,-1.7,3.8,3.4,-1.7,.6,.6,ink)
    -- The mouth and the tongue.
    s.node=MOUTH egg(s,-.6,0,0,1.7,5.1,2.7,0xb8303c) egg(s,.1,0,0,1.5,4.2,1.9,0x3a0f1c) limb(s,1,-2.8,1.1,1,2.8,1.1,.6,.6,0xfff2d8)
    -- The parts of the tongue share one number, so no ink divides them.
    local n=s.n
    for i=0,3 do s.n=n bond(s,TONGUE+i,0,0,0,TONGUE+i+1,0,0,0,i<3 and 2 or 1.98,i<3 and 2 or 1.6,red) end
    -- Thin arms, one bare leg, and a sandal of wood with two teeth.
    for i=0,1 do
      s.node=ARM+i limb(s,0,0,0,ARMUP,0,0,1.05,.95,skin)
      s.node=FORE+i limb(s,0,0,0,ARMLOW,0,0,.95,.85,skin)
      s.node=HAND+i egg(s,.8,0,0,1.6,1.4,1.1,skin) limb(s,1.6,-.7,0,3.4,-1.3,-.3,.6,.4,skin) limb(s,1.6,.7,0,3.4,1.3,-.3,.6,.4,skin)
    end
    s.node=THIGH limb(s,0,0,0,UPPER,0,0,2.5,2.1,skin)
    s.node=SHIN limb(s,0,0,0,LOWER,0,0,2.2,1.5,skin)
    s.node=FOOT
    egg(s,1.4,0,-.1,3.4,1.8,1.3,skin)
    egg(s,1.2,0,-1.6,4.7,2.5,.7,wood)
    for x=-1,3.4,4.4 do egg(s,x,0,-3,1,2.3,1.5,tone(wood,.66)) end
    for d=-1,1,2 do limb(s,3.6,0,.5,.6,d*2,-.6,.5,.5,o.strap or 0xd8342e) end
    -- Drops of rain.
    for i=0,2 do s.node=DROP+i ball(s,0,0,0,.95,0xa8def4,true) end
  end

  -- Key poses --------------------------------------------------------------------
  -- The hip, the lean, the paper, the foot, the eye, the mouth, the tongue and the hands. The tongue starts with the angle tp:
  -- 0 is straight ahead and pi/2 is down. Each part of it then turns by tc.
  local pose,to,rest=H.poses{x=0,y=0,z=0,yaw=0,pitch=.06,roll=0,spin=0,open=.24,flap=0,fx=0,fy=0,fz=0,ft=0,ey=0,ep=0,lid=0,wide=1,jaw=.3,
    len=12,tp=1.25,tc=.05,ts=0,lx=4.6,ly=8.6,lz=8,rx=4.6,ry=-8.6,rz=8,lw=.3,rw=.3,drops=0,sink=0}
  local K={
    -- The light blow: he bends down and stabs with the tip.
    draw=pose{x=-2.6,z=-1.8,pitch=-.5,open=.1,ep=.4,lid=.25,jaw=.1,len=6,lx=5,ly=6,lz=12,rx=5,ry=-6,rz=12},
    stab=pose{x=5,z=-3.4,pitch=1.3,open=.06,fx=-2,ep=-.7,jaw=.7,len=8,tp=1.5,lx=-3.4,ly=10,lz=14,rx=-3.4,ry=-10,rz=14,lw=-.4,rw=-.4},
    -- The heavy blow: he jumps up with open paper, and stamps with the sandal.
    crouch=pose{z=-5.4,pitch=.16,open=.04,ep=-.2,lid=.2,jaw=.15,len=7,lx=5,ly=6.4,lz=4,rx=5,ry=-6.4,rz=4},
    high=pose{z=15,pitch=-.1,open=.72,fz=16,fx=3,ft=-.5,wide=1.12,jaw=1,len=13,tp=.5,lx=0,ly=11,lz=20,rx=0,ry=-11,rz=20,lw=-.5,rw=-.5},
    stamp=pose{x=.6,z=-5.8,pitch=.3,open=.52,flap=1,fx=2,ep=-.3,jaw=1.2,len=15,tp=-.1,tc=.3,lx=2,ly=10.6,lz=3,rx=2,ry=-10.6,rz=3},
    -- The eye opens wide, the paper closes, and then it opens with a jerk.
    stare=pose{z=-4,pitch=.1,open=.01,wide=1.26,jaw=.05,len=4,lx=5,ly=4,lz=9,rx=5,ry=-4,rz=9},
    burst=pose{x=.8,z=1,pitch=-.06,open=1.04,wide=1.26,jaw=1.4,len=17,tp=.15,tc=.2,lx=2,ly=17,lz=24,rx=2,ry=-17,rz=24,lw=-.4,rw=-.4},
    wide=pose{z=.4,pitch=0,open=.96,wide=1.12,jaw=.9,len=14,tp=.9,lx=2,ly=17,lz=15,rx=2,ry=-17,rz=15},
    -- Open in the air. The leg hangs down and swings.
    float=pose{z=9,pitch=.02,open=.92,fz=8.4,ft=.55,jaw=.6,len=14,tp=1.2,lx=3,ly=14.4,lz=9,rx=3,ry=-14.4,rz=9,lw=.8,rw=.8},
    whirl=pose{z=.6,pitch=0,open=.62,ft=.35,jaw=1,len=15,tp=.35,tc=.05,lx=0,ly=15,lz=16,rx=0,ry=-15,rz=16},
    lick=pose{x=2,z=-1.6,pitch=.34,open=.14,lid=.42,jaw=1.1,len=27,tp=.75,tc=-.12,lx=0,ly=9,lz=13,rx=0,ry=-9,rz=13},
    taste=pose{pitch=-.06,ep=.5,lid=.3,jaw=.9,len=20,tp=-.35,tc=-.56},
    wet=pose{z=-1.8,open=.3,lid=1,jaw=.1,len=5,lx=3,ly=10.5,lz=11,rx=3,ry=-10.5,rz=11},
    -- He leans to the side with closed paper.
    sleep=pose{x=-.4,y=-3.4,z=-2.6,pitch=.14,roll=.5,open=.03,fx=1,fy=1.4,lid=1,jaw=.15,len=8,tp=1.5,tc=.02,lx=3.4,ly=6,lz=3.4,rx=3.4,ry=-6,rz=3.4,lw=.9,rw=.9},
    joy=pose{pitch=-.12,open=.3,lid=.35,jaw=1.2,len=13,tp=.7,lx=1,ly=9.4,lz=21,rx=1,ry=-9.4,rz=21,lw=-.3,rw=-.3},
    shout=pose{x=1,z=.6,pitch=.12,open=.5,wide=1.2,jaw=1.5,len=20,tp=0,tc=.1,lx=1,ly=12,lz=19,rx=1,ry=-12,rz=19,lw=-.4,rw=-.4},
    hurt=pose{x=-3,z=-1.6,pitch=-.42,roll=.12,open=.02,lid=1,jaw=1,len=11,tp=.1,tc=.3,lx=2,ly=9.6,lz=17,rx=3,ry=-9.6,rz=11},
    dead=pose{open=.015,flap=0,lid=1,jaw=.5,len=13,tp=1.2,tc=.05,lx=1.4,ly=6.4,lz=16,rx=1.4,ry=-6.4,rz=3.4,lw=.6,rw=.6}
  }

  -- One hop. v goes from the landing at 0 over the ground until duty, and through the air until 1.
  -- The paper opens while he comes down, and it closes when he jumps.
  local hop=H.plain(function(q,v,duty,high,deep,w)
    if v<duty then
      local g=v/duty
      local shock,bow=ease(0,.12,g)*(1-ease(.18,.5,g)),ease(.36,.74,g)*(1-ease(.84,1,g))
      q.z=q.z-w*(3*shock+deep*bow)
      q.open=q.open+w*(.24*(1-ease(.08,.46,g))-.14*ease(.3,.7,g))
      q.flap=q.flap+w*(1-ease(.05,.6,g))
      q.pitch=q.pitch+w*(.05*shock+.1*bow+.08*ease(.84,1,g))
      local s=w*(1-ease(.1,.55,g))
      q.lz,q.rz,q.ly,q.ry=q.lz+5*s-1.4*bow*w,q.rz+5*s-1.4*bow*w,q.ly+1.6*s,q.ry-1.6*s
      q.tp,q.len=q.tp+w*(-.7*(1-ease(0,.4,g))+.35*bump(.3,.5,.6,.9,g)),q.len+w*1.5*shock
      q.lid=max(q.lid,.5*w*shock)
    else
      local h=(v-duty)/(1-duty)
      local up=4*h*(1-h)
      q.z,q.fz=q.z+w*high*up,q.fz+w*(high*.92*up+1.4*sin(pi*h))
      q.open=q.open+w*(-.14*(1-ease(0,.4,h))+.24*ease(.45,1,h))
      q.flap=q.flap+w*ease(.6,1,h)
      q.pitch=q.pitch+w*(.08-.14*ease(.1,.8,h))
      local s=w*ease(.35,1,h)
      q.lz,q.rz,q.ly,q.ry=q.lz+5*s,q.rz+5*s,q.ly+1.6*s,q.ry-1.6*s
      q.tp=q.tp+w*(.3*(1-ease(0,.4,h))-.7*ease(.4,1,h))
      q.ft=q.ft+w*.75*bump(0,.12,.6,1,h)
    end
  end)

  -- The movements. k is the weight of the movement and u its progress.
  local moves={}
  function moves.heavy(q,k,u,p)
    local w,h,f=swing(p)
    local t=u/max(.05,(p.at or 1)<1 and p.at or .5)
    local up=ease(.4,.72,t)
    to(q,K.crouch,k*w*(1-up)) to(q,K.high,k*w*up) to(q,K.stamp,k*min(1,h+f))
    q.flap=q.flap+k*w*up
  end
  function moves.snap(q,k,u,p)
    local w,h,f=swing(p)
    to(q,K.stare,k*w)
    local e=sin(TAU*11*u)*w*w*k
    q.roll,q.yaw=q.roll+.03*e,q.yaw+.05*e
    -- The paper stays open for a moment and trembles.
    to(q,K.burst,k*h) to(q,K.wide,k*ease(0,.35,f))
    q.open=q.open+.09*sin(34*f)*f*k*ease(0,.2,f)
  end
  function moves.roar(q,k,u)
    local a,b=k*bump(0,.12,.18,.32,u),k*bump(.16,.28,.8,1,u)
    to(q,K.crouch,a*.8) to(q,K.shout,b)
    local e=sin(TAU*8*u)*b
    q.open,q.ts,q.lz,q.rz,q.tp=q.open+.05*e,q.ts+.35*sin(TAU*4*u)*b,q.lz+1.4*e,q.rz-1.4*e,q.tp+.15*e
  end
  function moves.leap(q,k,u,p)
    -- The rules gather for .3 of the time until the landing. He opens the paper on the way down.
    local at=(p.at or 1)<1 and p.at or .79
    local v=(u/at-.3)/.7
    local gone,back=ease(-.06,.06,v),ease(.94,1.02,v)
    local f=k*gone*(1-back)
    to(q,K.crouch,k*ease(-.42,-.12,v)*(1-gone))
    q.open,q.ft,q.fz=mix(q.open,mix(.08,.85,ease(.35,.75,v)),f),q.ft+.6*f*(1-ease(.6,1,v)),q.fz+2.6*f*sin(pi*max(0,min(1,v)))
    q.lz,q.rz,q.ly,q.ry=q.lz+9*f*ease(.3,.8,v),q.rz+9*f*ease(.3,.8,v),q.ly+5*f*ease(.3,.8,v),q.ry-5*f*ease(.3,.8,v)
    q.jaw,q.tp=q.jaw+.6*f,q.tp-.8*f
    to(q,K.stamp,k*back*(1-ease(.2,1,(u-at)/(1-at))))
  end
  function moves.float(q,k,u,p)
    to(q,K.float,ease(0,1,k))
    local t=TAU*p.time*.25
    local s,c=sin(t),cos(t)
    q.x,q.y=q.x+1.4*sin(2*t)*k,q.y+3.4*s*k
    q.roll,q.pitch=q.roll-.15*c*k,q.pitch+.06*sin(2*t+.8)*k
    q.z,q.open=q.z+1.6*sin(2*t-1)*k,q.open+.05*sin(2*t+.6)*k
    -- The leg and the hands follow later.
    q.fx,q.fy,q.fz=q.fx+1.5*sin(2*t-1)*k,q.fy+4.6*sin(t-.7)*k,q.fz+1.6*sin(2*t-1.3)*k
    q.ey,q.ep=q.ey+.5*sin(t+1)*k,q.ep-.25*k
    q.ts,q.ly,q.ry=q.ts+.3*sin(t-1)*k,q.ly+1.4*sin(t-.9)*k,q.ry+1.4*sin(t-.9)*k
  end
  function moves.spin(q,k,u)
    local w=k*bump(.04,.24,.72,.94,u)
    to(q,K.crouch,k*bump(0,.08,.12,.24,u)*.7)
    to(q,K.whirl,w)
    -- Three turns. The eye is dizzy at the end.
    -- When something ends the movement, the umbrella goes back the short way.
    local e=TAU*3*ease(.1,.9,u)
    q.spin=q.spin+(e-TAU*floor(e/TAU+.5))*k
    q.roll,q.pitch=q.roll+.09*sin(TAU*2*u)*w,q.pitch+.09*cos(TAU*2*u)*w
    local d=k*bump(.82,.88,.93,1,u)
    q.roll,q.ey,q.lid=q.roll+.14*sin(TAU*5*u)*d,q.ey+.6*sin(TAU*7*u)*d,max(q.lid,.4*d)
  end
  function moves.lick(q,k,u)
    local w=k*bump(0,.2,.78,1,u)
    to(q,K.draw,k*bump(0,.1,.14,.26,u)*.6) to(q,K.lick,w)
    -- The tongue goes from the ground up to the face, two times.
    local v=max(0,min(1,(u-.2)/.56))*2
    v=v-floor(v)
    local e=bump(0,.62,.72,1,v)
    q.tp,q.tc,q.ts,q.x=q.tp-(1.15*e)*w,q.tc-.1*e*w,q.ts+.35*sin(TAU*2*u)*w,q.x+1.5*e*w
  end
  function moves.taste(q,k,u)
    -- The tongue cleans the eye.
    local w=k*bump(0,.28,.74,1,u)
    to(q,K.taste,w)
    q.ts,q.lid=q.ts+.3*sin(TAU*3*u)*w,max(q.lid,bump(.3,.38,.66,.74,u)*k)
  end
  function moves.shake(q,k,u)
    -- He shakes the rain off. The shake starts at the paper and goes down to the leg.
    local w=k*bump(0,.14,.74,.94,u)
    to(q,K.wet,w)
    local e=sin(TAU*9*u)*w
    q.roll,q.spin,q.open=q.roll+.13*sin(TAU*9*u-1)*w,q.spin+.5*e,q.open+.07*sin(TAU*9*u+1)*w+.12*bump(.7,.78,.82,.95,u)*k
    q.drops=bump(.12,.16,.72,.82,u)*k
  end
  function moves.sleep(q,k,u,p)
    to(q,K.sleep,ease(0,1,k))
    local t=TAU*p.time*.25
    q.open,q.roll,q.jaw,q.z=q.open+.035*(1+sin(t*2))*k,q.roll+.02*sin(t*2-.8)*k,q.jaw+.14*(1+sin(t*2))*k,q.z+.3*sin(t*2)*k
  end
  function moves.cheer(q,k,u)
    local w=k*bump(0,.12,.88,1,u)
    to(q,K.joy,w)
    -- Three jumps, and the paper claps with each of them.
    local v=max(0,min(.9999,(u-.06)/.86))*3
    v=v-floor(v)
    hop(q,(v+.5)%1,.5,8,4.4,w)
    q.roll,q.lz,q.rz=q.roll+.1*sin(TAU*1.5*u)*w,q.lz+2*sin(TAU*6*u)*w,q.rz-2*sin(TAU*6*u)*w
  end
  function moves.look(q,k,u)
    local a,b=bump(.02,.16,.4,.52,u)*k,bump(.46,.6,.86,1,u)*k
    q.ey,q.ep=q.ey+.75*a-.75*b,q.ep+.22*a-.1*b
    q.yaw,q.roll,q.pitch=q.yaw+.34*a-.34*b,q.roll+.06*a-.06*b,q.pitch+.05*(a+b)
    q.wide=q.wide+.1*(a+b)
    q.lid=max(q.lid,bump(.42,.46,.5,.54,u)*k)
  end
  function moves.bounce(q,k,u)
    -- Two small hops on the spot.
    local v=max(0,min(.9999,u))*2
    v=v-floor(v)
    hop(q,(v+.3)%1,.55,4.6,3.6,k*bump(0,.08,.92,1,u))
  end
  function moves.flinch(q,k,u)
    to(q,K.hurt,k*bump(0,.16,.42,1,u))
    q.open,q.roll,q.ts=q.open+.2*bump(.34,.5,.6,.9,u)*k,q.roll+.16*ring(.15,1,2,u)*k,q.ts+.7*ring(.05,1,2,u)*k
  end

  -- The paper: three rings of points on the ribs, and the ends of the ribs. The angle between a rib and the pole grows to the top,
  -- so the paper is round. Return the place on the front for the part v of a rib, and the angle there.
  local function line(phi,v)
    local a=phi*(1.32-.32*v)
    return LONG*v*sin(a),HUB-LONG*v*cos(a),a
  end
  local marks={.32,.67,1,1.07}
  -- The piece of paper and the ring of each patch and of the tear.
  local places={1,0,5,1,2,1,4,1}
  -- Each corner of a patch is a place between the four corners of its piece of paper. share holds the four weights of each one.
  local share={}
  for i=0,3 do for c=0,3 do
    local s,t=((c==1 or c==2) and .78 or .2)+.1*sin(i*3+c*2),(c>1 and .74 or .24)+.08*sin(i*5+c)
    -- The tear goes from the edge up to a point.
    if i==3 then s,t=c>1 and (c==2 and .7 or .3) or .5+.06*c,c>1 and 1.03 or .42 end
    local n=#share
    share[n+1],share[n+2],share[n+3],share[n+4]=(1-s)*(1-t),s*(1-t),s*t,(1-s)*t
  end end
  local paper=H.plain(function(m,phi,flap,wave,puff)
    local ca,sa,bent=m.ca,m.sa,m.bent
    point(TOP,BODY,0,0,HUB+.6)
    local o=BODY*12
    local a1,a2,a3,a4,b1,b2,b3,b4,c1,c2,c3,c4=N[o],N[o+1],N[o+2],N[o+3],N[o+4],N[o+5],N[o+6],N[o+7],N[o+8],N[o+9],N[o+10],N[o+11]
    for j=0,COLS-1 do
      -- Old ribs are bent, and the lower half of the paper beats in the wind.
      local bow,gust,long=.24*phi*bent[j],.1*flap+puff*sin(wave+j*2.4),.05*bent[(j+3)%COLS]
      local cj,sj=ca[j],sa[j]
      for r=0,3 do
        local v=marks[r+1]
        local d,h=line(phi+bow*v+(r>0 and gust*v*v or 0),r>1 and v+long or v)
        local x,y=cj*d,sj*d
        local n=(RIB+r*8+j)*12
        N[n+3],N[n+7],N[n+11]=a1*x+a2*y+a3*h+a4,b1*x+b2*y+b3*h+b4,c1*x+c2*y+c3*h+c4
      end
    end
    local g,n=0,PATCH*12
    for i=1,7,2 do
      local j,r=places[i],RIB+places[i+1]*8
      local e=(j+1)%COLS
      local n1,n2,n3,n4=(r+j)*12,(r+e)*12,(r+8+e)*12,(r+8+j)*12
      for _=1,4 do
        local w1,w2,w3,w4=share[g+1],share[g+2],share[g+3],share[g+4]
        g=g+4
        N[n+3]=N[n1+3]*w1+N[n2+3]*w2+N[n3+3]*w3+N[n4+3]*w4
        N[n+7]=N[n1+7]*w1+N[n2+7]*w2+N[n3+7]*w3+N[n4+7]*w4
        N[n+11]=N[n1+11]*w1+N[n2+11]*w2+N[n3+11]*w3+N[n4+11]*w4
        n=n+12
      end
    end
  end)

  local q=pose()
  -- The eye, the mouth and the tongue sit on the front of the paper.
  local face=H.plain(function(phi)
    local front=cos(pi/COLS)
    local d,h,a=line(phi,.47)
    local w=q.wide
    -- A closed umbrella is thin, so the eye comes out of it.
    joint(EYE,BODY,d*front+.6+2*max(0,1-q.open*5),0,h,0,-.8*a-.2,0) stretch(EYE,w,w,w)
    joint(IRIS,EYE,0,0,0,q.ey,q.ep,0)
    -- The lid sits on top of the eye, and it comes down to close the eye.
    local lid=max(0,min(1,q.lid))
    joint(LID,EYE,0,0,3.9*(1-lid),0,.1*(1-lid),0) stretch(LID,1,1,.3+.7*lid)
    Z[IRIS]=lid<.9 and 1 or 0 Z[EYE]=Z[IRIS]
    d,h,a=line(phi,.83)
    joint(MOUTH,BODY,d*front+.2,0,h,0,-.7*a,0) stretch(MOUTH,1,1,.55+.75*q.jaw)
    -- The tongue hangs down to the ground, also when he leans.
    local x,z,y,g,s=d*front+.8,h-.6-.5*q.jaw,0,q.tp-q.pitch*cos(q.spin),q.ts
    -- Each joint shows on a tongue that comes to the viewer. So a tongue that is almost straight has two long parts and two short
    -- ones, and a curved tongue has four equal parts.
    local c=.25*min(1,max(0,2.4*abs(q.tc)+.9*abs(q.ts)-.3))
    point(TONGUE,BODY,x-1.6,0,z)
    for i=1,4 do
      local l=q.len*(i%2==1 and .46-.84*c or .04+.84*c)
      x,y,z=x+l*cos(g)*cos(s),y+l*sin(s),z-l*sin(g)*cos(s)
      g,s=g+q.tc,s*1.25
      point(TONGUE+i,BODY,x,y,z)
    end
  end)
  local arms=H.plain(function(phi)
    -- The arms start below the paper.
    local d,h=line(phi,.5)
    d,h=d*.84-1.5*max(0,q.open-.3),h-3.4*max(0,q.open-.24)
    for i=0,1 do
      local e=1-2*i
      reach(BODY,ARM+i,FORE+i,.4,e*d,h,i==0 and q.lx or q.rx,i==0 and q.ly or q.ry,i==0 and q.lz or q.rz,ARMUP,ARMLOW,-.6,e*.7,-.6)
      joint(HAND+i,FORE+i,ARMLOW-.3,0,0,0,i==0 and q.lw or q.rw,0)
    end
  end)
  -- The fall: the paper closes, and he tips over on his side. A closed umbrella is a cone, so it rolls in an arc around its tip.
  -- He can die in a spin, and then the turn goes on into the fall. Return the place and the turn of the body.
  local tumble=H.plain(function(p,fall)
    local a,b=bump(0,.08,.12,.26,fall),ease(.16,.44,fall)
    b=b*b*(1.5-.5*b)
    to(q,K.burst,.5*a) to(q,K.dead,ease(.12,.34,fall))
    local jump=sin(pi*max(0,min(1,(fall-.44)/.12)))
    local way=max(0,min(1,(fall-.4)/.56))
    way=1-(1-way)*(1-way)
    q.flap,q.spin=q.flap+.8*bump(.4,.45,.5,.62,fall),(p.spun or 0)*(1-ease(0,.36,fall))-TAU*1.12*way
    q.x,q.y,q.roll,q.pitch=0,0,0,(pi/2+.12)*b-.1*jump
    q.z=(4.2-HIP)*b+2.4*jump
    q.tp=mix(q.tp,1.2,b)
    q.sink=b
    -- The tip stays on its place, and the leg goes around it.
    return -10*b,-.95*way
  end)

  local function move(s,p)
    local m=s.m
    local fall=p.fall
    local run,live=p.run,1-fall
    local turn=p.turn or 0
    local t,k,u=TAU*p.time,p.k or 0,p.u or 0
    rest(q)
    -- He balances on one leg: the tip sways, and the hands move against it.
    local still=(1-p.pace)*live
    local a,b=sin(t*.25),sin(t*.5)
    q.roll,q.pitch,q.y=q.roll+.045*a*still,q.pitch+.03*sin(t*.5+1)*still,q.y+.5*a*still
    q.lz,q.rz,q.open=q.lz+1.1*a*still,q.rz-1.1*a*still,q.open+.018*b*still
    q.ts,q.tp,q.ey=q.ts+.16*sin(t*.5-.9)*still,q.tp+.05*sin(t*.5)*still,q.ey+.3*sin(t*.25+.7)*still
    q.lid=p.time%2>1.84 and still>.5 and 1 or 0
    -- The hops. The foot stays on the ground while the body goes over it. In a turn on the spot, the body turns in the air.
    local gait=H.gait(p)*live
    if gait>0 then
      local v=p.step*2
      local side=v%2<1 and 1 or -1
      v=v-floor(v)
      local duty=.52-.1*run
      hop(q,v,duty,6.4+3.4*run,3.4+1.4*run,gait)
      local far=.5*(WALK+(RUN-WALK)*run)
      local x=H.step(v,far,duty,0)
      x=x*gait
      q.fx,q.fy,q.yaw=q.fx+x*cos(turn),q.fy,q.yaw-x*sin(turn)/TREAD
      q.pitch,q.roll,q.ts=q.pitch+(.05+.16*run)*gait*max(0,cos(turn)),q.roll+.05*side*gait,q.ts+.3*side*gait*sin(TAU*v)
    end
    local act=p.act and moves[p.act]
    if act then act(q,k,u,p) end
    local w,h,f=H.blow(p)
    if w+h+f>0 then to(q,K.draw,w) to(q,K.stab,min(1,h+f)) end
    local x,yaw=0,0
    if fall>0 then x,yaw=tumble(p,fall) else p.spun=q.spin end

    local hz=HIP+q.z
    if fall>0 then
      -- Turn around the tip of the umbrella.
      local r=HUB*q.sink
      joint(AXIS,ROOT,x+q.x+r-r*cos(yaw),-r*sin(yaw),hz,q.yaw+yaw,q.pitch,q.roll)
    else joint(AXIS,ROOT,q.x,q.y,hz,q.yaw,q.pitch,q.roll) end
    joint(BODY,AXIS,0,0,0,q.spin,0,0)
    local phi=.15+1.07*max(0,q.open)
    paper(m,phi,q.flap,t*.5,.012+.03*q.flap+.02*gait)
    face(phi)
    arms(phi)
    if fall>0 then
      -- The leg is stiff now, and it rolls with the body.
      local _,_,_,wx,wy,wz=reach(BODY,THIGH,SHIN,0,0,0,mix(q.fx,1.6,q.sink),0,-HIP+4.4-q.z*(1-q.sink),UPPER,LOWER,1,.1,.1)
      joint(FOOT,BODY,wx,wy,wz,0,.55*q.sink,0)
    else
      local e=q.spin
      local _,_,_,wx,wy,wz=reach(ROOT,THIGH,SHIN,q.x,q.y,hz,q.x*.25+q.fx-1.4*sin(max(0,q.ft)),q.fy,4.4+q.fz+1.8*max(0,sin(q.ft)),UPPER,LOWER,cos(e),sin(e),.1)
      joint(FOOT,ROOT,wx,wy,wz,q.yaw+e,q.ft,0)
    end
    -- Drops fly from the paper.
    for i=0,2 do
      Z[DROP+i]=q.drops>.2 and 1 or 0
      if q.drops>.2 then
        local v=(u*7+i*.37)%1
        local g=i*2.2+floor(u*7+i*.37)*1.9
        local r=8+17*v
        spot(DROP+i,ROOT,q.x+cos(g)*r,sin(g)*r,hz+14-2*i+9*v-22*v*v)
      end
    end
    p.under=.4*q.sink
  end
  M.karakasa={build=build,move=move,
    acts={'flinch','roar','heavy','leap','snap','float','spin','lick','shake','sleep','cheer','look','taste','bounce'},
    idle={{'look',2.6},{'taste',2},{'bounce',1.3},{'shake',1.5}}}
end
