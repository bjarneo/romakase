-- The ushi-oni: the body and the legs of a giant spider with the head of an ox. Its claws have the shape of sickles, its eyes burn,
-- and its tongue reaches 4 tiles far.
local sin,cos,pi,max,min,abs,sqrt,floor,atan2=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor,math.atan2
return function(M,kit,H)
  local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
  local limb,egg,ball,dot,bond,tri=Rig.limb,Rig.egg,Rig.ball,Rig.dot,Rig.bond,Rig.tri
  local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
  local ease,bump,mix,ring,swing,tone,point,reach=H.ease,H.bump,H.mix,H.ring,H.swing,H.tone,H.point,H.reach
  local ink=0x1a1026
  -- Nodes. BODY is the front body and REAR the round rear body. The legs go from the front to the back, first the left side.
  local BODY,REAR,NECK,HEAD,JAW,EYES,LIDS,FLAME=1,2,3,4,5,6,7,8
  local TONGUE,STEAM,TAIL,JAR,RING,MANE,LEG,SHIN,CLAW=10,64,20,23,24,28,40,48,56
  local TALL,UPPER,LOWER=11,10.6,9.2
  -- The hip of each pair and its foot on the ground.
  local pairs4={{4,3.4,-.6,15.8,10.8},{1.5,4.2,-.8,6.6,16.8},{-1.6,4.2,-.8,-5.8,17.2},{-4.2,3.4,-.6,-16.4,12.8}}
  -- The point of a claw in the axes of its ankle.
  local PX,PZ=1,-7.4
  local BUNDLES=9
  local mane={{1,0,3.4,-3.6,0,6.4},{1,1.6,3,-2.8,5.4,4.6},{1,-1.6,3,-2.8,-5.4,4.6},{3.4,1.4,2.8,1,5.6,3.6},{3.4,-1.4,2.8,1,-5.6,3.6},
    {1.6,2.8,.6,-1.6,6.6,-1.6},{1.6,-2.8,.6,-1.6,-6.6,-1.6},{4,2.6,-.6,2.8,4.8,-5},{4,-2.6,-.6,2.8,-4.8,-5}}

  -- A point on the skin of the rear body: u goes from the back to the front, and a is the angle to the left of the top.
  local function skin(u,a) local r=sqrt(1-u*u) return {-7.4+8*u,6.75*r*sin(a),1.8+6.35*r*cos(a)} end

  -- A horn or a claw in three parts from a to d with the thickness r. The parts share one number, so no ink divides them.
  local function curve(s,c,ax,ay,az,ar,bx,by,bz,br,cx,cy,cz,cr,dx,dy,dz,dr)
    local n=s.n
    limb(s,ax,ay,az,bx,by,bz,ar,br,c) s.n=n
    limb(s,bx,by,bz,cx,cy,cz,br,cr,c) s.n=n
    limb(s,cx,cy,cz,dx,dy,dz,cr,dr,c)
  end

  -- The options of a look: c the body, fur the head and the neck, muzzle, mark the bars on the back, knee, claw, horn, hair, hair2,
  -- eye, flame, tongue, and k the size.
  local function build(s,o)
    local m=s.m
    local c,fur=o.c or 0x4b3659,o.fur or 0x5a4058
    local muzzle,mark,knee,claw,horn=o.muzzle or 0x8d6a78,o.mark or 0xb23a4c,o.knee or 0x7c5a86,o.claw or 0xe8dcc0,o.horn or 0xe8dcc0
    local hair,hair2=o.hair or 0x271c33,o.hair2 or 0x46355a
    m.size,m.turn,m.held,m.falls=o.k or 1.6,16,.6,1.6
    m.stride,m.first={17,28,24,84,3.6},0
    m.mouth={HEAD,9.4,0,-3.6}
    m.seat={BODY,-1,0,3.6}
    s.node=BODY
    egg(s,0,0,0,6,4.9,3.9,c) egg(s,1.8,0,1.8,3.9,4.3,3.3,hair2)
    -- The rear body with bars and with bundles of hair.
    s.node=REAR
    egg(s,-7.4,0,1.8,8,6.7,6.3,c)
    for i=0,2 do
      local u=.62-i*.5
      for d=-1,1,2 do tri(s,skin(u,0),skin(u-.34,0),skin(u-.46,d*(1.15-i*.12)),mark,1.6) end
    end
    for i,q in ipairs{{-1.4,0,7,-4.6,0,10.6},{-6.4,1.6,7.4,-10,2.8,11},{-6.4,-1.6,7.4,-10,-2.8,11},{-11.4,0,6.4,-16.4,0,8.6},{-12.6,2.8,3.8,-17.4,5,4.6},{-12.6,-2.8,3.8,-17.4,-5,4.6}} do
      limb(s,q[1],q[2],q[3],q[4],q[5],q[6],1.9,.2,i%2==0 and hair2 or hair)
    end
    -- The tail of an ox.
    bond(s,REAR,-14.6,0,1.6,TAIL,0,0,0,1,.7,c) bond(s,TAIL,0,0,0,TAIL+1,0,0,0,1,1.7,hair) bond(s,TAIL+1,0,0,0,TAIL+2,0,0,0,1.7,.2,hair)
    -- The neck and its hair.
    s.node=NECK
    limb(s,-1.6,0,-.4,5.6,0,.2,4.5,3.6,fur)
    for i,q in ipairs(mane) do bond(s,NECK,q[1],q[2],q[3],MANE+i-1,0,0,0,2,.25,i%2==0 and hair2 or hair) end
    -- The head of an ox: a heavy skull, a long muzzle with a wet nose, and horns that go out, up and forward.
    s.node=HEAD
    egg(s,1.6,0,.6,4.7,4.3,4.2,fur)
    limb(s,3.4,0,.2,9,0,-1.6,3.7,2.9,fur)
    egg(s,10,0,-1.9,2.5,3.2,2.4,muzzle)
    egg(s,11.5,0,-1.1,1.3,2.3,1.3,o.nose or 0x33222f)
    for d=-1,1,2 do dot(s,12.5,d*1.5,-1.5,ink,2.4,3,3) end
    dot(s,12.2,.3,-.2,0xf0e4ee,2.8,3,1)
    for d=-1,1,2 do
      curve(s,horn,1.2,d*3,3.2,2.1, .4,d*8,4.6,1.75, 2.6,d*11.4,8,1.15, 7.4,d*11.2,11.6,.2)
      limb(s,-.4,d*3.6,1.4,-2.2,d*8.4,-.6,1.5,.5,fur)
      limb(s,5.6,d*1.2,2.9,3.4,d*4.2,3.3,1.2,.95,hair)
      limb(s,10.2,d*2.2,-3.2,10.2,d*2.4,-4.9,.7,.15,horn)
    end
    bond(s,HEAD,1.6,0,4.2,MANE+BUNDLES,0,0,0,2.2,.3,hair)
    s.node=EYES
    for d=-1,1,2 do egg(s,4.5,d*3.3,1.7,1.5,1.1,1.25,o.eye or 0xffd24a,true) end
    s.node=FLAME
    for d=-1,1,2 do limb(s,0,d*3.7,0,-2.8,d*5.6,2.6,1,.12,o.flame or 0xff6a28,true) end
    s.node=LIDS
    for d=-1,1,2 do limb(s,5.4,d*2.4,2.4,3.5,d*4.4,2.4,1.25,1.1,tone(fur,1.12)) end
    s.node=JAW
    limb(s,.6,0,-.4,7.6,0,-.2,2.5,2.1,tone(fur,.9)) egg(s,5.6,0,1,4,2.2,.9,0x8c1e2e)
    for d=-1,1,2 do limb(s,8.2,d*1.7,.8,8.6,d*1.9,3.2,.8,.15,horn) end
    -- The parts of the tongue share one number, so no ink divides them.
    local n=s.n
    for i=0,4 do s.n=n bond(s,TONGUE+i,0,0,0,TONGUE+i+1,0,0,0,1.75,i<4 and 1.75 or 1.5,o.tongue or 0xe0394a) end
    -- The legs. Each claw has the shape of a sickle.
    for n=0,7 do
      s.node=LEG+n limb(s,0,0,0,UPPER,0,0,2.5,1.8,c)
      s.node=SHIN+n ball(s,0,0,0,2.1,knee) limb(s,0,0,0,LOWER,0,0,1.8,1.05,c)
      if n%4%3==0 then limb(s,.8,0,1,-3.6,0,3.6,1.5,.15,hair) end
      s.node=CLAW+n
      curve(s,claw,-.5,0,.7,.95, 3.6,0,-.3,1.1, 5,0,-3.8,.85, PX,0,PZ,.05)
    end
    -- Steam from the nostrils: a jet and a small cloud for each side. Then a jar of wine, and rings on the water.
    for i=0,1 do
      bond(s,STEAM+i,0,0,0,STEAM+2+i,0,0,0,.5,1.4,0xc3bcd2,true)
      s.node=STEAM+4+i ball(s,0,0,0,1.5,0xa39ab4,true)
    end
    s.node=JAR
    egg(s,0,0,4.6,5.2,5.2,4.8,o.jar or 0x9c5a34) limb(s,0,0,8,0,0,9.6,3.2,3.2,tone(o.jar or 0x9c5a34,.8)) egg(s,0,0,10.4,3.9,3.9,1,o.jar or 0x9c5a34) egg(s,0,0,11,2.8,2.8,.7,0x2a1620)
    H.foam(s,RING,{{-.2,1.5,4},{2.9,4.6,4}},.62) H.foam(s,RING+1,{{1.35,3.05,4},{4.5,6.2,4}},.62)
  end

  -- Key poses --------------------------------------------------------------------
  -- The body, the rear body, the neck and the head. fw is the weight of a point for the front claws: ahead, to the outside, the height
  -- and the turn of the claw. The second pair has the same with s. fold draws the legs in, and air lifts them from the ground.
  local pose,to,rest=H.poses{x=0,y=0,z=0,yaw=0,pitch=0,roll=0,ry=0,rp=0,ny=0,np=-.34,hy=0,hp=.42,hr=0,jaw=.12,lid=0,burn=1,steam=.1,
    fw=0,fx=15.8,fy=10.8,fz=0,fc=0,fs=0,fd=0,sw=0,sx=6.6,sy=16.8,sz=0,sc=0,fold=0,air=0,wide=0,
    reach=0,tl=7.5,tp=1.3,tc=.08,ts=.12,lift=0,jar=0,sink=0}
  local K={
    -- The light blow is a stroke with the horns.
    duck=pose{x=-3,z=-1.2,pitch=.08,np=.06,hp=.72,steam=1.4,tl=2},
    toss=pose{x=4.6,z=.8,pitch=-.1,np=-.62,hp=.12,jaw=.7,wide=.04},
    -- The large stroke with the horns.
    aim=pose{x=-5,z=-3.4,pitch=.2,rp=.12,np=.42,hp=.78,jaw=.05,steam=2.4,tl=1.5,wide=.08},
    gore=pose{x=8.6,z=2,pitch=-.3,rp=.1,np=-.72,hp=-.02,jaw=.9,tl=7,tp=.6,wide=.06},
    -- Two front legs go up and stab.
    raise=pose{x=-4,z=5.8,pitch=-.62,rp=.38,np=.02,hp=.66,jaw=.8,steam=1.4,fw=1,fx=9,fy=14.5,fz=37,fc=-1.2,sw=.6,sx=8,sy=17.6,sz=9,sc=-.4},
    -- The claws land far ahead of the head, so the outline shows them.
    stab=pose{x=5.4,z=-.6,pitch=.1,rp=.1,np=-.72,hp=.46,jaw=1.3,tl=6,tp=.5,fw=1,fx=31.5,fy=6.6,fz=0,fc=-.5},
    roar=pose{x=-2.6,z=4.6,pitch=-.42,rp=.32,np=-.72,hp=-.1,jaw=1.6,burn=1.7,steam=2.6,tl=8,tp=.2,tc=.35,fw=1,fx=10.4,fy=15.4,fz=17,fc=-1,sw=.5,sx=8,sy=18.6,sz=7,sc=-.4},
    hurt=pose{x=-6,z=1.4,pitch=-.28,roll=.16,np=-.7,ny=.25,hy=.35,hp=.1,hr=.3,jaw=1,lid=1,tl=8,tp=.3,ts=.5,fw=.8,fx=9,fy=13.6,fz=9,fc=-.5,sw=.4,sx=6,sy=17,sz=5},
    -- The head goes back, and the tongue shoots out.
    coil=pose{x=-5,z=.6,pitch=-.16,rp=.1,np=-1.1,hp=.62,jaw=.25,steam=1.8,burn=1.4,tl=2,tp=.6},
    lash=pose{x=4.4,z=-2.4,pitch=.12,np=.06,hp=.16,jaw=1.5,burn=1.4,wide=.06},
    crouch=pose{z=-5,pitch=.08,np=-.1,hp=.44,steam=1.6,wide=.1},
    fly=pose{z=1.4,pitch=-.14,rp=.12,np=-.4,hp=.16,jaw=1.2,air=1,tl=8,tp=.3},
    land=pose{z=-4.6,pitch=.14,rp=-.16,np=.1,hp=.24,jaw=.8,wide=.16,tl=6,tp=1},
    -- The muzzle goes into the jar.
    sniff=pose{x=.5,z=-1,np=-.02,hp=.5,jaw=.1,steam=1.6,jar=1},
    drink=pose{x=1.6,z=-1.2,pitch=.1,np=.12,hp=.98,jaw=.5,steam=.2,burn=.7,tl=1,jar=1},
    happy=pose{x=-.6,z=.6,pitch=-.1,np=-.75,hp=.02,jaw=1,lid=1,burn=.4,steam=1.8,tl=9,tp=1.2,ts=.4,jar=1},
    calm=pose{z=-6.6,pitch=.03,rp=-.04,np=-.02,hp=.4,hr=.1,lid=1,burn=.35,steam=.35,jaw=.2,tl=8,tp=1.35,ts=.3,fold=1},
    -- In the water the neck goes up, so the nose stays dry.
    swim=pose{x=1,z=-10,np=-.5,hp=.34,tl=1,ts=0},
    scrape=pose{x=-2,z=-1.4,pitch=.12,np=.22,hp=.72,steam=2.4,burn=1.3,tl=2,fw=1,fx=14,fy=9.6,fz=3},
    snort=pose{x=.6,np=-.2,hp=.56,steam=3,jaw=.05,tl=1.5},
    clean=pose{np=-.4,hp=.26,jaw=.6,lid=1,tl=11},
    dead=pose{x=1.6,z=-6.9,pitch=.06,rp=-.12,np=.52,ny=.12,hy=.22,hp=-.2,hr=.42,jaw=.7,lid=1,burn=0,steam=0,tl=10,tp=.9,ts=.35}
  }

  -- How deep he is in the water, and how far a dead body goes down in it.
  local deep,sunk=0,0
  local moves={}
  function moves.tongue(q,k,u,p)
    local w,h,f=swing(p)
    to(q,K.coil,k*w) to(q,K.lash,k*min(1,h+f))
    q.jaw=q.jaw+.3*w*w*w*k
    -- The tongue lies on the ground for a moment, and then it comes back with a wave.
    q.reach=k*max(min(1,h*1.25),ease(.2,.72,f))
    q.lift=sin(pi*(1-ease(0,.8,f)))*(f>0 and 1 or 0)*k
    q.hr=q.hr+.05*sin(TAU*12*u)*w*k
  end
  function moves.gore(q,k,u,p)
    local w,h,f=swing(p)
    to(q,K.aim,k*w) to(q,K.gore,k*min(1,h+f))
    q.hr=q.hr+(.3*sin(12*f)*f-.06*sin(TAU*8*u)*w)*k
  end
  function moves.heavy(q,k,u,p)
    local w,h,f=swing(p)
    to(q,K.raise,k*w) to(q,K.stab,k*min(1,h+f))
    q.fd=q.fd+1.6*sin(u*TAU*9)*w*k
    q.z=q.z+.6*sin(22*f)*f*k
  end
  function moves.roar(q,k,u)
    local a,b=k*bump(0,.12,.18,.32,u),k*bump(.16,.3,.8,1,u)
    to(q,K.aim,a*.8) to(q,K.roar,b)
    local e=sin(TAU*7*u)*b
    q.hr,q.jaw,q.fd,q.hy=q.hr+.07*e,q.jaw+.15*e,q.fd+1.4*e,q.hy+.16*sin(TAU*2*u)*b
  end
  function moves.flinch(q,k,u)
    to(q,K.hurt,k*bump(0,.16,.42,1,u))
    q.hr,q.roll=q.hr+.35*ring(.1,1,2,u)*k,q.roll+.06*ring(.1,1,2,u)*k
  end
  function moves.leap(q,k,u,p)
    -- The rules gather for .3 of the time until the landing.
    local at=(p.at or 1)<1 and p.at or .79
    local v=(u/at-.3)/.7
    local gone,back=ease(-.08,.05,v),ease(.92,1.02,v)
    to(q,K.crouch,k*ease(-.42,-.12,v)*(1-gone)) to(q,K.fly,k*gone*(1-back))
    to(q,K.land,k*back*(1-ease(.25,1,(u-at)/(1-at))))
  end
  function moves.drink(q,k,u,p)
    -- He smells the wine, drinks, lifts his head with joy, and drinks once more.
    local a=k*bump(0,.1,.92,1,u)
    to(q,K.sniff,a)
    local b=k*(bump(.12,.2,.38,.45,u)+bump(.6,.67,.84,.91,u))
    to(q,K.drink,b) to(q,K.happy,k*bump(.42,.5,.56,.63,u))
    local e=sin(TAU*9*u)*b
    q.hp,q.np,q.jaw=q.hp+.06*e,q.np-.03*e,q.jaw+.25*e
    q.jar=u>.04 and u<.96 and not p.goal and k or 0
  end
  function moves.calm(q,k,u,p)
    to(q,K.calm,ease(0,1,k))
    local t=TAU*p.time*.25
    -- He sways, and he chews.
    q.hr,q.hy,q.np=q.hr+.14*sin(t)*k,q.hy+.2*sin(t-.5)*k,q.np+.05*sin(2*t)*k
    q.z,q.jaw,q.ts=q.z+.3*sin(2*t)*k,q.jaw+.1*sin(4*t)*k,q.ts+.12*sin(t-1)*k
    q.rp=q.rp+.03*sin(2*t-.6)*k
  end
  function moves.swim(q,k,u,p)
    -- The legs bend, and the body goes down until only the head and the back show.
    deep=ease(.15,1,k)
    to(q,K.crouch,bump(0,.35,.4,.8,k)) to(q,K.swim,deep)
    q.z,q.steam=q.z+.3*sin(TAU*p.time*.5)*deep,q.steam+1.4*bump(.3,.5,.7,1,k)
  end
  function moves.scrape(q,k,u)
    -- One front claw scrapes the ground three times.
    local w=k*bump(0,.16,.84,1,u)
    to(q,K.scrape,w)
    local e=max(0,min(.9999,(u-.16)/.68))*3
    e=e-floor(e)
    local back=ease(0,.45,e)*(1-ease(.6,1,e))
    -- Only the left claw moves. The right one stays on the ground.
    q.fx,q.fz,q.fd=q.fx+(2.4-6.4*back)*w,q.fz+(-1.5+1.6*sin(pi*ease(.55,1,e)))*w,(1.5+1.6*sin(pi*ease(.55,1,e)))*w
    q.hp,q.steam=q.hp+.1*back*w,q.steam+1.2*back*w
  end
  function moves.snort(q,k,u)
    local w=k*(bump(.05,.14,.2,.4,u)+bump(.5,.58,.64,.86,u))
    to(q,K.snort,w)
    q.hr,q.hp=q.hr+.14*sin(TAU*6*u)*w,q.hp-.14*k*(bump(0,.06,.08,.14,u)+bump(.44,.5,.52,.58,u))
  end
  function moves.look(q,k,u)
    local a,b=bump(.02,.2,.42,.54,u)*k,bump(.48,.64,.84,1,u)*k
    q.ny,q.hy,q.yaw=q.ny+.35*a-.35*b,q.hy+.4*a-.4*b,q.yaw+.08*a-.08*b
    q.hr,q.np=q.hr+.14*a-.14*b,q.np-.1*(a+b)
  end
  function moves.lick(q,k,u)
    -- The tongue goes over the wet nose, from one side to the other.
    local w=k*bump(0,.24,.76,1,u)
    to(q,K.clean,w)
    q.tp,q.tc,q.ts=mix(q.tp,.25,w),mix(q.tc,-.8,w),q.ts+.6*sin(TAU*1.5*u)*w
  end

  local body,fromBody=H.frame(BODY,ROOT)
  local neck,fromNeck=H.frame(NECK,BODY)
  local head,fromHead=H.frame(HEAD,NECK)
  local q=pose()
  -- One leg. x,y,z is the point on the ground, c the turn of the claw, and up is 1 for a leg that hangs in the air.
  local function leg(n,x,y,z,c)
    local h=pairs4[n%4+1]
    local d=n<4 and 1 or -1
    local hx,hy,hz=fromBody(h[1],h[2]*d,h[3])
    local a=atan2(y-hy,x-hx)
    local ca,sa=cos(a),sin(a)
    -- The ankle is above the point of the claw.
    local r,v=PX*cos(c)+PZ*sin(c),-PX*sin(c)+PZ*cos(c)
    local _,_,_,wx,wy,wz=reach(ROOT,LEG+n,SHIN+n,hx,hy,hz,x-ca*r,y-sa*r,z-v,UPPER,LOWER,ca*.3,sa*.3,1)
    joint(CLAW+n,ROOT,wx,wy,wz,a,c,0)
  end
  -- The feet: a wave of steps goes over the eight legs, and a pose can take the first two pairs from the ground.
  local legs=H.plain(function(p,gait,fall)
    local run,turn=p.run,p.turn or 0
    local duty=.64-.14*run
    local far=duty*.5*(17+11*run)*gait
    local go,round,high=far*(1-abs(turn)),-turn*far/16,(3.4+1.6*run)*gait
    local fold,air=q.fold,q.air
    for n=0,7 do
      local i=n%4
      local h,d=pairs4[i+1],n<4 and 1 or -1
      local v=p.step+(i%2==(n<4 and 0 or 1) and 0 or .5)-i*.05
      v=v-floor(v)
      local f,z,c=1-2*v/duty,0,0
      if v>duty then
        v=(v-duty)/(1-duty)
        f,z,c=-1+2*v*v*(3-2*v),sin(v*pi)*high,-.35*sin(v*pi)*gait
      end
      local cs,sn=cos(round*f),sin(round*f)
      local wide=1+q.wide-.44*fold
      local x,y=h[4]*wide,h[5]*d*wide
      x,y=x*cs-y*sn+go*f,x*sn+y*cs
      if i==0 and q.fw>0 then
        local w,e=q.fw,d>0 and q.fd or -q.fd
        x,y,z,c=mix(x,q.fx,w),mix(y,q.fy*d+q.fs,w),max(0,mix(z,q.fz,w)+e*w),mix(c,q.fc,w)
      elseif i==1 and q.sw>0 then
        local w=q.sw
        x,y,z,c=mix(x,q.sx,w),mix(y,q.sy*d,w),mix(z,q.sz,w),mix(c,q.sc,w)
      end
      if air>0 then
        -- In a jump the front claws go forward and the rear ones hang.
        x,y,z,c=x+(i==0 and 5 or i==1 and 3 or i==3 and -2 or 0)*air,y*(1-.14*air),z+(i==0 and 8 or i==1 and 5 or i==2 and 2 or 0)*air,c-(i==0 and .7 or .2)*air
      end
      if fall>0 then
        -- The legs slide to the outside, and then they fold over the body, one after the other.
        local out,curl=bump(.16,.42,.5,.8,fall),ease(.52+.04*i,.84+.04*i,fall)
        x,y=x*(1+.12*out),y*(1+.16*out)
        x,y,z,c=mix(x,h[1]*1.5,curl),mix(y,(h[2]+2.2)*d,curl),mix(z,8.4-i*.8,curl),mix(c,.9,curl)
      end
      -- In the water the legs hang down, so the knees go under too.
      leg(n,x*(1-.3*deep),y*(1-.3*deep),z-23*deep-sunk,c)
    end
  end)
  -- The head with its burning eyes, the hair, the tongue and the steam.
  local face=H.plain(function(p,t,a,gait,still)
    joint(JAW,HEAD,1.6,0,-2.9,0,.1+.4*q.jaw,0)
    spot(EYES,HEAD,0,0,0) spot(LIDS,HEAD,0,0,.45*(1-q.lid))
    local burn=q.burn
    spot(FLAME,HEAD,4,0,2)
    local f=burn*(1+.22*sin(t*2)+.12*sin(t*3+1))
    stretch(FLAME,f,1,f)
    Z[FLAME],Z[LIDS]=burn>.5 and 1 or 0,q.lid>.4 and 1 or 0
    -- The mane stays behind the body.
    for i=1,BUNDLES do
      local l=mane[i]
      local w=.35*sin(t*.5+i*1.7)*still+.6*sin(2*a+i*1.3)*gait
      point(MANE+i-1,NECK,l[4]-1.2*gait*p.run+.6*(burn-1),l[5]*(1+.16*max(0,burn-1))+w,l[6]+1.8*max(0,burn-1)*(l[6]>0 and 1 or .4)+.5*w)
    end
    point(MANE+BUNDLES,HEAD,6.4+.4*sin(t*.5)*still,.9*sin(a)*gait+.4*sin(t*.5+1)*still,4+.8*(burn-1))
    -- The steam shoots out of the nostrils, and then a small cloud rises.
    local v=(p.time*1.5)%1
    local on=q.steam>.25
    local jet,cloud=min(1.5,.4+.5*q.steam)*(1-ease(.4,.7,v)),min(1.6,.5+.5*q.steam)*bump(.25,.5,.6,1,v)
    for i=0,1 do
      local d=1-2*i
      Z[STEAM+i],Z[STEAM+2+i],Z[STEAM+4+i]=on and jet>.1 and .8 or 0,on and jet or 0,on and cloud or 0
      if on then
        local l=(2.4+2.4*q.steam)*ease(0,.4,v)
        point(STEAM+i,HEAD,12.2,1.5*d,-1.7) point(STEAM+2+i,HEAD,12.4+l,(1.6+.35*l)*d,-2-.5*l)
        local x,y,z=fromNeck(fromHead(12.4+l,(1.6+.35*l)*d,-2-.5*l))
        point(STEAM+4+i,BODY,x+2*v,y,z+7*max(0,v-.25))
      end
    end
  end)
  local tongue=H.plain(function()
    local sx,sy,sz=fromBody(fromNeck(fromHead(7.6,0,-3.2-.6*q.jaw)))
    point(TONGUE,ROOT,sx,sy,sz)
    local e=q.reach
    -- 4 tiles from the middle of the body.
    local tip=sx+(56-sx)*e
    local g,s=q.tp,q.ts
    local x,y,z=fromBody(fromNeck(fromHead(9.6,0,-3.7-1.2*q.jaw)))
    -- A tongue that hangs has only two long parts and one bend, so its light has no steps.
    for i=1,5 do
      if i>1 then
        local l=q.tl*(i%2==0 and .06 or .44)
        x,y,z=x+l*cos(g)*cos(s),y+l*sin(s),max(.9,z-l*sin(g)*cos(s))
        g=g+q.tc
      end
      if e>0 then
        local v=i/5
        local lx,lz=sx+(tip-sx)*v,1+(sz-1)*(1-v)^2.4+3.4*q.lift*sin(v*7-q.lift*5)*v
        point(TONGUE+i,ROOT,mix(x,lx,min(1,e*4)),mix(y,.6*sin(v*8)*q.lift,min(1,e*4)),mix(z,max(.9,lz),min(1,e*4)))
      else point(TONGUE+i,ROOT,x,y,z) end
    end
  end)
  -- What is below the water does not show, and rings go out from him. fade is the weight of the rings.
  local river=H.plain(function(v,pace,fade)
    H.dive(LEG,CLAW+7,5*deep,3.4)
    -- The tail starts on the body, so it becomes a point there. The hair below the neck hides too.
    local dry=1-ease(.4,.85,deep)
    for i=0,2 do Z[TAIL+i]=Z[TAIL+i]*dry end
    for i=0,5 do Z[TONGUE+i]=Z[TONGUE+i]*dry end
    for i=5,BUNDLES-1 do Z[MANE+i]=Z[MANE+i]*dry end
    -- A flat egg above the ground has the outline of a round one that the water cuts.
    if deep>0 then stretch(BODY,1,1,1-.38*deep) stretch(REAR,1,1,1-.38*deep) end
    for i=0,1 do
      local g=v+i*.5
      g=g-floor(g)
      Z[RING+i]=H.fade(g)*fade
      spot(RING+i,ROOT,-4-(8+12*g)*pace,0,0) stretch(RING+i,(16+9*g)*(1+.2*pace),(10.5+9*g)*(1-.1*pace),1)
    end
  end)

  local function move(s,p)
    local fall,fell=p.fall,H.fell(p)
    local live=1-fall
    local gait,run=p.pace*live,p.run
    local t,a=TAU*p.time,TAU*p.step
    rest(q)
    deep,sunk=0,0
    local still=(1-gait)*live
    -- The heavy body breathes, and the head nods in the walk.
    q.z,q.rp,q.np=q.z+.45*sin(t*.5)*still,q.rp+.035*sin(t*.5-.7)*still,q.np+.035*sin(t*.5-.4)*still
    q.hr,q.hy,q.steam=q.hr+.04*sin(t*.25)*still,q.hy+.06*sin(t*.25+1)*still,q.steam+.9*max(0,-sin(t*.5))*still
    if gait>0 then
      q.z,q.x=q.z+(.5*sin(2*a+.6)-.8*run)*gait,q.x+.4*sin(2*a)*gait
      q.yaw,q.roll,q.pitch=q.yaw+.05*cos(a)*gait,q.roll+.045*sin(a)*gait,q.pitch+(.02*sin(2*a)+.05*run)*gait
      q.ry,q.rp=q.ry-.09*cos(a-.6)*gait,q.rp+.05*sin(2*a-1)*gait
      q.np,q.hp,q.hr=q.np+(.08*sin(2*a-.8)+.2*run)*gait,q.hp+(.05*sin(2*a-1.4)-.14*run)*gait,q.hr-.05*sin(a)*gait
      q.ts,q.tp,q.steam=q.ts+.3*sin(a-.8)*gait,q.tp-.5*run*gait,q.steam+.7*run*gait
    end
    local k,u=p.k or 0,p.u or 0
    local act=p.act and moves[p.act]
    if act then act(q,k,u,p) end
    local w,h,f=H.blow(p)
    if w+h+f>0 then to(q,K.duck,w) to(q,K.toss,min(1,h+f)) end
    if fall>0 then
      -- He throws his head up, the legs slide out, and the chin hits the ground.
      local down=ease(.2,.46,fall)
      deep=0
      if fell=='swim' then
        -- The water carries him. The legs come up from below and fold over the body.
        local e=1-ease(.2,.5,fall)
        deep,sunk=e,4.4*(1-e)
        to(q,K.swim,e)
        q.np,q.hp,q.jaw,q.z=q.np-.5*bump(0,.12,.2,.36,fall),q.hp-.3*bump(0,.12,.2,.36,fall),q.jaw+bump(0,.12,.2,.36,fall),q.z+2*bump(0,.12,.2,.36,fall)
      elseif fell=='calm' then
        -- He lies already, so only the head goes up.
        to(q,K.calm,1-ease(.2,.5,fall))
        q.np,q.hp,q.jaw,q.lid=q.np-.5*bump(0,.14,.2,.36,fall),q.hp-.3*bump(0,.14,.2,.36,fall),q.jaw+bump(0,.14,.2,.36,fall),fall<.3 and 0 or 1
      else to(q,K.hurt,.7*bump(0,.12,.2,.36,fall)) end
      to(q,K.dead,down*down*(1.4-.4*down))
      local e=sin(pi*max(0,min(1,(fall-.45)/.16)))
      q.z,q.np,q.hr=q.z+1.7*e,q.np-.16*e,q.hr+.1*e
      q.fw,q.sw,q.steam=q.fw*live,q.sw*live,q.steam+2*bump(.44,.5,.6,.8,fall)
      q.sink=down
    end
    -- In the water the body turns a little with each stroke of the legs.
    local swing=sin(a)*gait*deep
    body(q.x,q.y,TALL+q.z-sunk,q.yaw+.08*swing,q.pitch,q.roll)
    joint(REAR,BODY,-4.2-1.2*deep,0,.6-.5*deep,q.ry-.16*swing,q.rp,0)
    neck(4.2,0,1.8,q.ny,q.np-.35*q.pitch,0) head(5.4,0,.9,q.hy,q.hp-.3*q.pitch,q.hr)
    face(p,t,a,gait,still)
    tongue()
    -- The tail beats from side to side.
    local w=.5*sin(t*.5)*still+.7*sin(a)*gait
    point(TAIL,REAR,-18+5*deep,2*w*(1-deep),4.4-2.8*deep) point(TAIL+1,REAR,-20.6,4*w,1.4+.6*abs(w)) point(TAIL+2,REAR,-22,6.4*w,-3)
    legs(p,gait,fall)
    Z[JAR],Z[RING],Z[RING+1]=q.jar>.3 and 1 or 0,0,0
    if q.jar>.3 then joint(JAR,ROOT,24.5,0,0,0,0,0) end
    p.under=max(deep,.3*q.sink)
    if fell=='swim' then
      river(fall*2.6,0,1-ease(.6,.95,fall))
      p.under=1
    elseif deep>0 then river(p.time*.5,gait,ease(.2,.7,deep)) end
  end
  M.ushi_oni={build=build,move=move,
    acts={'flinch','roar','heavy','leap','tongue','gore','drink','calm','swim','scrape','snort','look','lick'},
    idle={{'snort',2.2},{'scrape',2.4},{'look',2.8},{'lick',2}}}
end
