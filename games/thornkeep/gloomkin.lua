-- The bodies of the shadow daemons. more/daemons.lua loads this file.
-- The plan gloam is a tall body that ends in smoke in place of feet: the Gloam Daemon.
-- The plan seer is a robe that floats, with one large eye and four arms: the Gloam Seer.
-- The plan gloamling is small and bent, and it runs on its hands and feet: the Gloamling.
local P={}
local sin,cos,atan2,pi,max,min,abs,sqrt,floor=math.sin,math.cos,math.atan2,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor
local TAU=2*pi

function P.models(M,kit)
  local Rig,Poses,ROOT,curve,keys=kit.Rig,require 'poses',kit.ROOT,kit.curve,kit.keys
  local ease,bump,mix,place,reach,above,strike,swing=Poses.ease,Poses.bump,Poses.mix,Poses.place,Poses.reach,Poses.above,Poses.strike,Poses.swing
  local limb,ball,egg,tri,dot,bond,streak=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.dot,Rig.bond,Rig.streak
  local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
  local dim=require('wings').dim

  -- Parts that both bodies of smoke use --------------------------------------------------
  local FOGS=5                                   -- The puffs of faint smoke that leave the spot on the ground.
  -- A point thinner than one pixel breaks into loose dots, so no claw and no wisp gets thinner than this radius.
  local function finest(o) return .34/(o.k or 1) end
  -- Drops of dark smoke that rise from the ground around the body.
  local DROPS=5
  local function dropShapes(s,n,c,c2,thin) for i=0,DROPS-1 do s.node=n+i limb(s,0,0,0,0,0,4.8,2.1,thin,i%2==0 and c or c2) end end
  local function drops(n,x,amount,p)
    for i=0,DROPS-1 do
      local v=p.time*.75+i*.29+(p.u or 0)*1.5
      v=v-floor(v)
      local a=i*2.4+v*1.2
      local r=5+7*v
      local size=amount>.02 and min(1,amount)*sin(pi*min(1,v*1.1))*(1.15-.4*v) or 0
      joint(n+i,ROOT,x+cos(a)*r,sin(a)*r,.8+12*v,0,.35*sin(v*7+i),.35*cos(v*6+i*2)) stretch(n+i,1,1,max(.01,size)) Z[n+i]=size
    end
  end
  -- Holes that light burns into the body, with a ray that comes out of each one. The caller places the nodes n to n+count-1.
  -- burn goes from 0 to 1, and heat is the size. Each hole opens fast and closes slowly.
  -- The ray lies in the picture and points away from the node middle.
  local function holeShapes(s,n,ray,count)
    for i=0,count-1 do
      s.node=n+i ball(s,0,0,0,1.5,0xffb648,true) ball(s,.2,0,.1,1.05,0xfffdf0,true)
      streak(s,{0,0,0,n+i,11},{0,0,0,ray+2*i,0},{0,0,0,ray+2*i+1,0},0xffeeb0)
    end
  end
  local function holes(n,ray,count,burn,heat,middle)
    for i=0,count-1 do
      local size=burn>0 and bump(0,.12,.3,.95,burn-i*.05)*(1.1-.1*(i%3))*heat or 0
      Z[n+i]=size
      if size>0 then
        local h,o,m=(n+i)*12,middle*12,(ray+2*i)*12
        local x,y=N[h+3]-N[o+3]+(i%2-.5)*4,N[h+7]-N[o+7]-2
        local l=(15+3*sin(burn*30+i*2))*size*Rig.k/max(1,sqrt(x*x+y*y))
        x,y=x*l,y*l
        for e=0,1 do
          local d=(e*2-1)*.24
          N[m+12*e+3],N[m+12*e+7],N[m+12*e+11]=N[h+3]+x-y*d,N[h+7]+y+x*d,N[h+11]
        end
      end
    end
  end

  -- The progress and the weight of the movement fade. After its middle a timed fade keeps its weight, so the body does not come
  -- back before the rules start rise or the pose that stays. That pose has only a weight, so this weight is its progress.
  local function course(u,k) if u<1 then return u,u>.5 and 1 or k end return k,min(1,k*5) end

  -- The gloam ------------------------------------------------------------------------
  do
  local CHEST,RIBS,CORE,HEAD,EYES=1,2,4,5,6
  local TAIL,UPPER,LOWER,HAND,CLAW=8,14,18,22,26
  local HAIR,MID,TIPS,WISP,FOG,POOL,HOLE,RAY,PUFF=30,42,54,78,96,103,104,112,130
  local STRANDS,STRIPS,ENDS=5,10,8               -- The strands of smoke on the head, the strips of the cloak, and the ends of the body.
  local HOLES=5                                  -- The holes that light burns into it.
  local ARM,FORE=10.2,10.6                       -- The bones of an arm.
  local LOW=4.6                                  -- The way from the middle of the chest to its lower end.
  -- The strips of the cloak hang from the front of the left shoulder around the back to the right one: an angle and a place.
  local seam={}
  for i=0,STRIPS do
    local a=(40+280*i/STRIPS)*pi/180
    seam[i]={cos(a),sin(a),-1.6+3.8*cos(a),5.7*sin(a),4.7-.9*max(0,cos(a))}
  end
  -- The options of a look:
  --   c, plate, dark    The body, the smooth face and the ribs, and the cloak.
  --   claw, glow, eye   The claws, the light in the chest, and the eyes.
  --   smoke             The smoke in place of the feet.
  --   k                 The size.
  local function build(s,o)
    local m=s.m
    local c,plate,dark,claw,glow,eye,smoke=o.c,o.plate or dim(o.c,1.5),o.dark or dim(o.c,.7),o.claw or 0xb9a8d8,o.glow or 0x9a5cf0,o.eye or 0xffffff,o.smoke or dim(o.c,1.3)
    m.size,m.anger,m.falls,m.held=o.k or 1,true,1.8,.8
    m.mouth={HEAD,3,0,-1}
    -- The eyes stay bright in the dark.
    m.lamps={{EYES,2.4,0,1,11,{214,204,255}}}
    s.fine=true
    local fine=finest(o)
    -- The body: a thin chest, ribs that open like two doors, and the light behind them.
    s.node=CHEST
    egg(s,-1.5,0,.2,2.9,4,5.2,c)
    limb(s,-.8,-4.8,3.9,-.8,4.8,3.9,1.75,1.75,c)
    for d=-1,1,2 do limb(s,-1,d*4.6,4,-3.4,d*7.6,9.6,1.7,.1,dark) end
    s.node=CORE egg(s,0,0,0,1.7,2.5,3.7,glow,true) egg(s,.9,0,.2,1.2,1.3,2.3,0xeed4ff,true)
    for i=0,1 do
      local d=1-2*i
      s.node=RIBS+i
      for j=0,2 do limb(s,0,0,2.9-2.5*j,2.7-.3*j,-d*3.3,2.3-2.6*j,.95-.08*j,.45,plate) end
    end
    -- Below the belly the body tears into ends of smoke that hang to the ground.
    bond(s,CHEST,-1,0,-2.6,TAIL,0,0,0,3.2,2.7,c)
    for i=0,1 do bond(s,TAIL+i,0,0,0,TAIL+i+1,0,0,0,2.7-i*.3,2.4-i*.3,c) end
    for i=0,ENDS-1 do
      local col=i%3==0 and smoke or i%3==1 and c or dark
      bond(s,TAIL+1+i%2,0,0,0,WISP+2*i,0,0,0,1.75,1.15,col) bond(s,WISP+2*i,0,0,0,WISP+2*i+1,0,0,0,1.15,fine,col)
    end
    Poses.mist(s,FOG,FOGS,smoke)
    -- Head: a smooth plate without a mouth, and two white eyes.
    bond(s,CHEST,-.6,0,4.6,HEAD,-1,0,-1.8,1.9,1.5,c)
    s.node=HEAD
    egg(s,-.5,0,.8,3,2.6,3.7,c) egg(s,.7,0,.5,2.1,2.15,3.3,plate) limb(s,.9,0,-1.2,2,0,-5,1.45,.2,plate)
    s.node=EYES for d=-1,1,2 do limb(s,2.7,d*1.05,.5,1.7,d*2.15,1.7,.62,.22,eye,true) end
    for i=0,STRANDS-1 do
      bond(s,HEAD,-1.4,(i-2)*1,2.8-abs(i-2)*.5,HAIR+2*i,0,0,0,1.35,.95,i%2==0 and dark or c) bond(s,HAIR+2*i,0,0,0,HAIR+2*i+1,0,0,0,.95,fine,i%2==0 and dark or c)
    end
    -- Arms with a thorn at the elbow, and hands with four long claws and a thumb.
    for i=0,1 do
      local d=1-2*i
      s.node=UPPER+i limb(s,0,0,0,ARM,0,0,1.5,1.05,c)
      s.node=LOWER+i limb(s,0,0,0,FORE,0,0,1.2,.85,c) limb(s,.2,0,-.2,-3.2,0,-2,.9,fine,dark)
      s.node=HAND+i egg(s,1.3,0,0,1.9,1.7,.95,c) limb(s,.7,-d*1.2,0,3.4,-d*3,-1.6,.65,fine,claw)
      for j=-1.5,1.5 do s.node=HAND+i limb(s,2,j*.75,0,4.6,j*1.45,.3,.66,.55,c) s.node=CLAW+i limb(s,0,j*1.45,0,6.2,j*1.9,-1.2,.62,fine,claw) end
    end
    -- The cloak: strips that hang from a short cape. A thin bone holds the end of each strip, because the edge of a flat shape
    -- is thinner than one pixel.
    for i=0,STRIPS-1 do
      local a,b=seam[i],seam[i+1]
      local col=i%2==0 and dark or dim(dark,1.28)
      local p,q={a[3],a[4],a[5],CHEST},{b[3],b[4],b[5],CHEST}
      tri(s,p,q,{0,0,0,MID+i+1},col) s.n=s.n-1 tri(s,p,{0,0,0,MID+i+1},{0,0,0,MID+i},col)
      tri(s,{0,0,0,MID+i},{0,0,0,MID+i+1},{0,0,0,TIPS+i},col)
      s.n=s.n-1 bond(s,MID+(i<STRIPS/2 and i+1 or i),0,0,0,TIPS+i,0,0,0,fine,fine,col)
    end
    holeShapes(s,HOLE,RAY,HOLES)
    -- Dark smoke for the moments when the body is in the ground: drops that rise, and a black pool.
    dropShapes(s,PUFF,smoke,c,finest(o))
    s.node=POOL egg(s,0,0,0,9.5,9.5,.5,dim(dark,.75))
  end

  -- Key poses. The hands are places from the shoulder, in axes that turn with the chest but do not lean with it.
  local normal={x=0,y=0,z=0,yaw=0,pitch=.2,roll=0,twist=0,np=.5,ny=0,hp=.05,ht=0,
    -- The hands and their elbows. ground moves both hands to a place on the ground, at the height gz.
    rx=4.6,ry=-.6,rz=-16,re=.5,lx=6,ly=1.6,lz=-14.6,le=.5,ground=0,gx=10,gy=8,gz=1,
    -- drop lets the elbows hang. The claws: how far they close, the angle of the palm, and the length of the right arm.
    drop=0,curl=.4,palm=.35,long=1,
    -- The ribs are closed at 0. flare lifts the cloak to the sides, and stream blows it back.
    open=0,flare=.2,stream=0,
    -- sink goes from 0 to 1 while the body falls into the ground. burn and heat show the holes, and puff the clouds. eye is the size of the eyes.
    -- hands is the size of the hands while only they are above the ground.
    sink=0,burn=0,heat=1,puff=0,eye=1,hands=1}
  local pose,to,start=Poses.poser(normal)
  local READY=pose{z=1.8,pitch=.36,np=.62,hp=-.12,rx=-1.5,ry=-9.6,rz=9,re=.7,lx=13,ly=3.5,lz=-3.4,le=.6,drop=.9,curl=.5,palm=.7,open=.14,flare=.42,eye=1.15}
  local acts={
    -- One hand tears from the right to the left.
    claw={
      pose{x=-2,z=2.4,pitch=.1,twist=-.75,np=.5,ny=.6,hp=-.1,rx=-4,ry=-8,rz=8.5,re=.6,lx=8,ly=4,lz=-6,curl=.05,palm=-.5,flare=.5,eye=1.2},
      pose{x=5,z=-2,pitch=.5,twist=.7,np=.7,ny=-.5,hp=-.1,rx=14,ry=6,rz=-7,re=.8,lx=-3,ly=7,lz=-8,curl=.75,palm=.3,flare=.55,stream=.3,eye=1.3},
      pose{x=3.6,z=-1.4,pitch=.42,twist=.6,np=.65,ny=-.4,rx=8,ry=9,rz=-9,re=.9,lx=-1,ly=6,lz=-9,curl=.7,palm=.4,flare=.35,stream=.15}},
    -- Both claws come down from above the head.
    heavy={
      pose{x=-3,z=6,pitch=-.16,np=.3,hp=-.3,rx=-1.5,ry=-3.6,rz=15.5,re=1.2,lx=-1.5,ly=3.6,lz=15.5,le=1.2,curl=0,palm=-.7,open=.35,flare=.85,eye=1.4},
      pose{x=6.5,z=-7,pitch=.95,np=1.15,hp=-.35,rx=13,ry=2.5,rz=-13,re=.7,lx=13,ly=-2.5,lz=-13,le=.7,curl=.85,palm=.4,flare=.95,stream=.5,eye=1.4},
      pose{x=5,z=-6,pitch=.82,np=1,hp=-.3,rx=11,ry=3,rz=-13.5,re=.8,lx=11,ly=-3,lz=-13.5,le=.8,curl=.8,palm=.5,flare=.4,stream=.2,eye=1.2}},
    -- The right arm grows to twice its length and takes hold of something.
    reach={
      pose{x=-2.6,z=1,pitch=.12,twist=-.6,np=.55,ny=.5,hp=-.1,rx=-3,ry=-6,rz=-1,re=1.2,lx=6,ly=3,lz=-6,curl=.1,palm=-.3,flare=.45,eye=1.2},
      pose{x=5,z=-4,pitch=.62,twist=.5,np=.85,ny=-.35,hp=-.2,rx=39,ry=2.5,rz=-12,re=.2,lx=-4,ly=6.5,lz=-6,curl=0,palm=0,long=2,flare=.6,stream=.6,eye=1.5},
      pose{x=2.6,z=-2.4,pitch=.42,twist=.3,np=.7,ny=-.25,rx=30,ry=2,rz=-9,re=.3,lx=-1,ly=6,lz=-8,curl=1,palm=.5,long=1.62,flare=.4,stream=.25,eye=1.3}}}
  local GATHER=pose{x=-1,z=-4,pitch=.75,np=1.3,hp=.5,rx=6.5,ry=4.5,rz=-3,re=1.3,lx=6.5,ly=-4.5,lz=-3,le=1.3,curl=.7,palm=.4,flare=.05,eye=.6}
  local PROUD=pose{x=1,z=6.5,pitch=-.42,np=-.35,hp=-.5,rx=-3,ry=-15,rz=6,re=.3,lx=-3,ly=15,lz=6,le=.3,curl=0,palm=-.4,open=1,flare=1.15,eye=1.6}
  local HURT=pose{x=-4,z=-1,yaw=.3,pitch=-.2,twist=.4,np=.2,ny=.5,hp=.1,ht=.35,rx=7,ry=4,rz=7.5,re=1.2,lx=-3,ly=9,lz=-3,curl=.3,palm=-.8,flare=.55,stream=-.4,eye=.8}
  local COLD=pose{x=-1,z=-2,pitch=.5,np=1.2,hp=.4,rx=7,ry=3.5,rz=-7,re=1.2,lx=7,ly=-3.5,lz=-7,le=1.2,curl=.6,palm=.4,flare=.1,eye=.8}
  local RISEN=pose{x=2,z=3,pitch=.1,np=.35,hp=-.25,rx=4,ry=-12,rz=1,re=.6,lx=4,ly=12,lz=1,le=.6,curl=.05,palm=-.2,open=.4,flare=.8,eye=1.4}
  -- Dead: the cloak lies on the ground, and the claws stick out of it.
  local HEAP=pose{x=2,z=-19,pitch=1.2,np=1.4,hp=.1,rx=11,ry=-5,rz=-3,re=.6,lx=8,ly=7,lz=-3,le=.6,curl=.45,palm=.1,flare=1.05,sink=.32,eye=0}

  local function posture(q,s,p,w,h,f)
    local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
    local gait=p.pace*(1-fall)
    local slow=TAU*p.time*.25
    local anger=(p.anger or 0)*(1-fall)
    start(q)
    to(q,READY,anger)
    -- The body hovers and breathes. In motion it leans forward, and the cloak and the arms stay behind.
    q.z=q.z+.9*sin(slow*2) q.y=q.y+.6*sin(slow) q.rz=q.rz+.7*sin(slow*2-.9) q.lz=q.lz+.7*sin(slow*2-1.3) q.flare=q.flare+.04*sin(slow*2-1)
    if gait>0 then
      local a=TAU*p.step
      q.x=q.x+3*gait q.pitch=q.pitch+.34*gait q.np=q.np+.22*gait q.stream=q.stream+gait*(.95+.08*sin(2*a)) q.flare=q.flare*(1-.5*gait)
      q.z=q.z+gait*(1.1*sin(2*a)-1) q.twist=q.twist+.12*gait*sin(a) q.roll=q.roll+.06*gait*sin(a)
      -- With a foe in sight, the claws reach ahead.
      local g=gait*(1-anger)
      q.rx,q.lx=q.rx-9*g-2.4*gait*sin(a),q.lx-9*g+2.4*gait*sin(a) q.ry,q.ly=q.ry-2.4*g,q.ly+2.4*g q.rz,q.lz=q.rz+2*g,q.lz+2*g q.palm=q.palm-.7*g
    end
    local still=1-k
    if w+h+f>0 and still>0 then
      strike(to,q,acts.claw[1],w*still,acts.claw[2],h*still,acts.claw[3],f*still)
      q.rx,q.ry,q.rz=q.rx+16*w*h*still,q.ry-12*w*h*still,q.rz+8*w*h*still
    end
    if k>0 then
      local set=acts[act]
      if set then
        if w+h+f<=0 and at>=1 then w,h,f=swing(u) end
        local hold=at<1 and ease(.3,.95,u/at) or 1
        w=w*(.86+.14*hold)
        strike(to,q,set[1],w*k,set[2],h*k,set[3],f*k)
        local c=w*h*k
        if act=='heavy' then q.rx,q.lx,q.rz,q.lz=q.rx+44*c,q.lx+44*c,q.rz+24*c,q.lz+24*c q.z=q.z-9*w*(1-w)*k
        elseif act=='reach' then
          -- The hand closes at the end of its way.
          if h+f>0 then q.curl=max(q.curl,ease(0,.3,f)*k) end
        end
        local tremble=sin(u*110)*w*k*.35
        q.rz,q.lz=q.rz+tremble,q.lz-tremble
      elseif act=='roar' then
        -- It makes no sound. The body closes, then the ribs open wide, and the light in the chest comes out.
        local g,o=ease(0,.24,u),ease(.24,.4,u)
        if at<1 then g,o=ease(0,.5,u/at),ease(at-.06,at+.05,u) end
        local back=1-ease(.64,.97,u)
        to(q,GATHER,k*g*(1-o)) to(q,PROUD,k*o*back)
        local tremble=sin(u*90)*o*back*k
        q.open=q.open+.08*tremble q.rz,q.lz=q.rz+.7*tremble,q.lz-.7*tremble q.flare=q.flare+.06*tremble q.ht=q.ht+.12*tremble
      elseif act=='fade' then
        -- It bows, falls into the ground as smoke, and only a dark place stays. A pose that stays keeps the dark place.
        u,k=course(u,k)
        to(q,GATHER,ease(0,.3,u)*k) q.sink=max(q.sink,ease(.14,.92,u)*k) q.puff=q.puff+bump(.12,.45,.7,1,u)*k
        q.eye=q.eye*(1+.5*bump(.2,.4,.5,.8,u)*k)
      elseif act=='rise' then
        -- Two hands come out of the ground and hold it. Then the body pulls itself up between them.
        -- The movement starts out of sight, so its first part needs no time to come in.
        if u<.7 then k=1 end
        local up,hold,out=ease(0,.2,u),bump(.2,.32,.62,.84,u),ease(.34,.8,u)
        q.sink=max(q.sink,(1-out)*k)
        q.ground=k*(1-ease(.6,.84,u)) q.gz=mix(0,11,up)*(1-ease(.2,.32,u))+1.1*ease(.2,.32,u) q.hands=ease(0,.09,u) q.gx=mix(8,11,ease(.2,.32,u)) q.gy=8+2*ease(.2,.32,u)
        q.curl=mix(q.curl,.05+.5*hold,k*(1-ease(.7,1,u))) q.palm=mix(q.palm,up*(1-ease(.18,.32,u))*-1.1+.1,q.ground)
        to(q,RISEN,k*bump(.5,.76,.82,1,u)) q.puff=q.puff+bump(.0,.2,.55,.9,u)*k q.pitch=q.pitch+.5*(1-out)*k
      elseif act=='flinch' then to(q,HURT,k*bump(0,.2,.45,1,u)) q.burn,q.heat=max(.02,u),k
      elseif act=='look' then
        local a=bump(0,.15,.4,.55,u)-bump(.45,.6,.82,1,u)
        q.ny,q.ht=q.ny+.8*a*k,q.ht+.4*a*k q.twist=q.twist+.2*a*k
      elseif act=='shift' then
        -- It bends down and looks at its claws, which open and close.
        local a=bump(0,.2,.78,1,u)*k
        to(q,COLD,a*.7) q.rz,q.rx=q.rz+7*a,q.rx+2*a q.palm=q.palm-1.2*a q.curl=q.curl+.3*a*sin(u*22)
      end
    end
    if fall>0 then
      -- It stretches up in pain, light breaks out of it, and it falls together. The empty cloak stays.
      local a,b=ease(0,.2,fall),ease(.36,.78,fall)
      to(q,PROUD,a*(1-b)) to(q,HEAP,b)
      q.burn,q.heat=max(q.burn,bump(.04,.3,.5,.8,fall)*.55),1 q.puff=q.puff+bump(.35,.6,.75,1,fall) q.open=q.open*(1-b) q.eye=q.eye*(1-ease(.3,.6,fall))
    end
  end

  local q={}
  local function arm(i,x,y,z,e,long,cw,sw)
    local d=1-2*i
    local sx,sy,sz=place(CHEST,-.8,d*4.9,3.9)
    local hx,hy,hz=sx+cw*x-sw*y,sy+sw*x+cw*y,sz+z
    local g=q.ground
    if g>0 then hx,hy,hz=mix(hx,q.gx,g),mix(hy,d*q.gy,g),mix(hz,q.gz,g) else hz=max(1.4,hz) end
    e=d*e
    reach(UPPER+i,LOWER+i,sx,sy,sz,hx,hy,hz,ARM*long,FORE*long,-.8*cw-e*sw,-.8*sw+e*cw,-.15-1.5*q.drop)
    if long~=1 then stretch(UPPER+i,long,1,1) stretch(LOWER+i,long,1,1) end
    joint(HAND+i,LOWER+i,FORE,0,0,0,q.palm,0)
    if long~=1 then stretch(HAND+i,1/long,1,1) end
    above(HAND+i,4.6,.9)
    joint(CLAW+i,HAND+i,4.6,0,.3,0,q.curl*1.7,0)
    above(CLAW+i,6.4,1.4)
  end
  local function move(s,p)
    posture(q,s,p,p.wind,p.hit,p.follow)
    local gait=p.pace*(1-p.fall)
    local slow,step=TAU*p.time*.25,TAU*p.step
    local sink=q.sink
    -- full is the size of the parts that vanish in the ground, and thin that of the last wisps.
    local full,thin=1-ease(.62,.94,sink),1-ease(.86,1,sink)
    local yaw=q.yaw+q.twist
    local cw,sw=cos(yaw),sin(yaw)
    joint(CHEST,ROOT,q.x,q.y,(23+q.z)*(1-sink)+1.4*sink,yaw,q.pitch+.5*sink,q.roll)
    spot(CORE,CHEST,.9,0,.4) Z[CORE]=(.62+.75*q.open)*full
    for i=0,1 do joint(RIBS+i,CHEST,.6,(1-2*i)*3.7,.4,(1-2*i)*1.75*min(1.1,q.open),0,0) end
    joint(HEAD,CHEST,-.2,0,8.6,q.ny,q.np-q.pitch+q.hp,q.ht)
    spot(EYES,HEAD,0,0,0) Z[EYES]=q.eye*(1-ease(.8,.96,sink))
    -- The body bends below the chest. Its ends hang to the ground, wave, and stay behind in motion.
    local x0,y0,z0=place(CHEST,-1.2,0,-LOW)
    local bx,by=q.x*.3-1.5-5*gait,1.2*sin(slow)+1.4*gait*sin(step)
    for i=0,2 do
      local v=i*.5
      spot(TAIL+i,ROOT,x0+(bx-x0)*v+1.6*sin(pi*v)*(1-gait),y0+(by-y0)*v+.8*sin(pi*v)*sin(slow*2-v*3),max(1.2,z0*(1-v)+9.4*v*(1-sink)))
      Z[TAIL+i]=full
    end
    for i=0,ENDS-1 do
      local a,g=i*TAU/ENDS+.5,slow*2-i*2.1
      local n=(TAIL+1+i%2)
      local x,y,z=place(n,0,0,0)
      local r=(2.6+.5*(i%3)+7*sink)*thin
      local ox,oy=cos(a),sin(a)
      x,y,z=x+ox*r-(3.4+i%3)*gait+.5*sin(g),y+oy*r+1.1*sin(g)*(1+.4*gait),max(.9,z*(.52+.06*(i%2)))
      spot(WISP+2*i,ROOT,x,y,z)
      r=(2.2+.8*sin(g-1)+6*sink)*thin
      spot(WISP+2*i+1,ROOT,x+ox*r-(6.5+3*(i%3))*gait+1.2*sin(g-1.1),y+oy*r+2*sin(g-1.1)*(1+.3*gait),max(.4,(.5+(i%3)*1.5+.6*sin(g*.5))*(1-sink)+gait*2.4))
      Z[WISP+2*i],Z[WISP+2*i+1]=thin,thin
    end
    local wide=(9+2*gait+9*sin(pi*min(1,sink*1.05)))*(1-.55*ease(.9,1,sink))
    Poses.drift(FOG,FOGS,bx+1,by,wide,4*gait,.55,p.time)
    spot(POOL,ROOT,bx+1,by,.2) Z[POOL]=bump(.25,.7,.9,1.06,sink)
    -- Strands of smoke rise from the head.
    for i=0,STRANDS-1 do
      local d=i-2
      local x,y,z=place(HEAD,-1.4,d,2.8-abs(d)*.5)
      local g=slow*3-i*1.3
      local back=3.2+4.6*q.stream+.8*sin(g)
      x,y,z=x-back,y+d*.9+1.1*sin(g+1),z+(3.4-2.6*min(1,q.stream))*(1-sink)+.5*sin(g*2)
      spot(HAIR+2*i,ROOT,x,y,max(.6,z))
      back=2.6+5*q.stream+1.1*sin(g-1.2)
      spot(HAIR+2*i+1,ROOT,x-back,y+d*.7+1.6*sin(g-.4),max(.4,z+(4.6-4*min(1,q.stream)-abs(d)*.5)*(1-sink)))
    end
    arm(0,q.lx,q.ly,q.lz,q.le,1,cw,sw) arm(1,q.rx,q.ry,q.rz,q.re,q.long,cw,sw)
    -- The cloak. flare turns the strips from down to the side, and stream turns them back. In the ground they lie flat.
    local e=max(q.flare*1.35,sink*1.5)
    local size=1-ease(.7,1,sink)
    for i=0,STRIPS do
      local a=seam[i]
      local x,y,z=place(CHEST,a[3],a[4],a[5])
      local ox,oy=a[1]*cw-a[2]*sw,a[1]*sw+a[2]*cw
      local g=slow*2-i*.9
      local e1=e*(.8+.2*abs(a[2]))+.07*sin(g)
      local vx,vy,vz=ox*sin(e1)-.95*q.stream,oy*sin(e1)+.05*sin(g+step),-cos(e1)+.35*max(0,q.stream)
      local l=9.4*size/sqrt(vx*vx+vy*vy+vz*vz)
      x,y,z=x+vx*l,y+vy*l,max(.7,z+vz*l)
      spot(MID+i,ROOT,x,y,z)
      if i<STRIPS then
        -- The end of the strip follows later. Every second strip is longer.
        local b=seam[i+1]
        ox,oy=(a[1]+b[1])*.5*cw-(a[2]+b[2])*.5*sw,(a[1]+b[1])*.5*sw+(a[2]+b[2])*.5*cw
        g=slow*2-i*.9-1.2
        local e2=e*.72+.16*sin(g)
        vx,vy,vz=ox*sin(e2)-1.35*q.stream+.1*gait*sin(2*step-i),oy*sin(e2)+.12*sin(g*.5+i)+.16*gait*sin(step*2-i*1.4),-cos(e2)+.3*max(0,q.stream)
        l=((i%2==0 and 12.5 or 9.5)-(i*(STRIPS-1-i)==0 and 4 or 0))*size/sqrt(vx*vx+vy*vy+vz*vz)
        spot(TIPS+i,ROOT,x+vx*l+(b[3]-a[3])*.5,y+vy*l+(b[4]-a[4])*.5,max(.4,z+vz*l))
      end
    end
    -- The body becomes smaller while it goes into the ground. The thin parts go first.
    if full<1 then
      local small=full>.45 and full or 0
      Z[CHEST],Z[HEAD]=full,full
      if size<=0 then for i=0,STRIPS do Z[MID+i]=0 end end
      for i=0,1 do
        Z[RIBS+i],Z[UPPER+i],Z[LOWER+i]=small,small,small
        Z[HAND+i]=q.ground>0 and q.hands or small Z[CLAW+i]=Z[HAND+i]
      end
      for i=0,2*STRANDS-1 do Z[HAIR+i]=small end
      if small==0 then for i=0,2*ENDS-1 do Z[WISP+i]=0 end end
    end
    if q.burn>0 then
      spot(HOLE,CHEST,1.4,1.8,2) spot(HOLE+1,CHEST,-.8,-4.8,5) spot(HOLE+2,HEAD,-.2,1.9,2.2) spot(HOLE+3,CHEST,-4,2,1) spot(HOLE+4,TAIL+1,2,-1.4,0)
    end
    holes(HOLE,RAY,HOLES,q.burn,q.heat,CHEST)
    s.fire=Z[EYES]
    drops(PUFF,q.x*.5,q.puff,p)
  end
  M.gloam={build=build,move=move,acts={'flinch','roar','heavy','fade','rise','reach','look','shift'},idle={{'look',3},{'shift',3.2}},joins={rise='fade'}}
  end

  -- The seer -------------------------------------------------------------------------
  do
  local CHEST,HOOD,EYE,LID,PUPIL=1,2,3,4,6
  local UPPER,LOWER,HAND,CLAW=10,14,18,22        -- The left and the right arm of the upper pair, then those of the lower pair.
  local ROBE,TIPS,STONE,FOG,POOL,HOLE,RAY,PUFF,BEAM=30,64,74,82,89,90,96,104,112
  local C,R,STONES,BEAMS=8,3,5,4                 -- The columns and the rows of the robe, the stones and the rays of light.
  local ARM,FORE=8.6,8.8
  -- The rings of the robe from the neck to the hem: the height, the width ahead and to the side, and the depth of the folds.
  local rings={[0]={27.4,2,2.5,.1},{22.8,4.3,6.2,.6},{15.5,2.9,3.6,.45},{6.4,6.3,7.4,1.3}}
  local ca,sa={},{}
  for j=0,C-1 do ca[j],sa[j]=cos((j+.5)*TAU/C),sin((j+.5)*TAU/C) end
  -- The options of a look:
  --   c, dark, trim     The robe, its folds and the hood, and the thorns of the collar.
  --   skin, claw        The arms and the fingers.
  --   eye, iris         The eye and its light.
  --   stone, smoke      The stones and the smoke below the robe.
  --   k                 The size.
  local function build(s,o)
    local m=s.m
    local c,dark,trim,skin,claw,smoke,stone=o.c,o.dark or dim(o.c,.7),o.trim or dim(o.c,1.4),o.skin or dim(o.c,1.5),o.claw or 0xb9a8d8,o.smoke or dim(o.c,1.3),o.stone or 0x3b3648
    m.size,m.anger,m.falls,m.held=o.k or 1,true,1.7,.8
    m.mouth={HOOD,4,0,0}
    -- The light that the eye draws in. It also shows the rays at night.
    m.lamps={act='snuff',{EYE,0,0,0,74}}
    s.fine=true
    local fine=finest(o)
    -- The robe: a cowl over the shoulders, a net of eight columns with folds, and torn points below the hem.
    -- The two columns in front have the colour of the cowl.
    for r=0,R-1 do for j=0,C-1 do
      local a,b=ROBE+r*C+j,ROBE+r*C+(j+1)%C
      local col=(r==0 or j==0 or j==C-1) and dim(trim,(j%2==0 and 1 or .8)-.08*r) or dim(j%2==0 and c or dark,1.05-.07*r)
      tri(s,{0,0,0,a},{0,0,0,b},{0,0,0,b+C},col) s.n=s.n-1 tri(s,{0,0,0,a},{0,0,0,b+C},{0,0,0,a+C},col)
    end end
    for j=0,C-1 do tri(s,{0,0,0,ROBE+R*C+j},{0,0,0,ROBE+R*C+(j+1)%C},{0,0,0,TIPS+j},j%2==0 and dim(c,.9) or dim(dark,.9)) end
    Poses.mist(s,FOG,FOGS,smoke)
    -- A fan of thorns behind the hood, and the hood around the eye.
    s.node=HOOD
    for i=-3,3 do
      local a,l=i*.43,14.6-1.25*abs(i)
      limb(s,-2.2,sin(a)*4,cos(a)*4,-4.2-.5*abs(i),sin(a)*l,cos(a)*l,1.55,fine,i%2==0 and trim or dark)
    end
    egg(s,-2.2,0,.3,4.8,5.8,6,dark) limb(s,-1.8,0,-3,-1.2,0,-7,3,2.4,dark)
    -- The eye with a slit, and two heavy lids that turn around it.
    s.node=EYE ball(s,0,0,0,5,o.eye or 0xf2eccf) egg(s,3.9,0,0,1.5,2.3,2.6,o.iris or 0xa45cff,true)
    s.node=PUPIL egg(s,0,0,0,.5,.85,2,0x0c0614,true) dot(s,.2,-1,1.5,0xffffff,2.4,2,2)
    for i=0,1 do s.node=LID+i egg(s,2.9,0,0,2.75,5.45,4,i==0 and c or dim(c,.8)) end
    -- Four thin arms with three long fingers and a thumb.
    for i=0,3 do
      local d=1-2*(i%2)
      s.node=UPPER+i limb(s,0,0,0,ARM,0,0,1.15,.8,skin)
      s.node=LOWER+i limb(s,0,0,0,FORE,0,0,.9,.65,skin)
      s.node=HAND+i egg(s,.9,0,0,1.5,1.25,.75,skin) limb(s,.4,-d*.9,0,2.6,-d*2.4,-1,.5,fine,claw)
      s.node=CLAW+i for j=-1,1 do limb(s,0,j*.8,0,5.4,j*1.7,-.9,.55,fine,claw) end
    end
    -- Small dark stones with two points.
    for i=0,STONES-1 do s.node=STONE+i limb(s,0,0,0,-2.6,.2,-.3,1.35,.15,dim(stone,.7)) limb(s,0,0,0,2.3,-.1,.4,1.35,.15,stone) end
    -- Rays of light that the eye draws in.
    for i=0,BEAMS-1 do streak(s,{0,0,0,BEAM+3*i,12},{0,0,0,BEAM+3*i+1,2},{0,0,0,BEAM+3*i+2,2},o.light or 0xffe6a8) end
    holeShapes(s,HOLE,RAY,4)
    dropShapes(s,PUFF,smoke,c,finest(o))
    s.node=POOL egg(s,0,0,0,8.5,8.5,.5,dim(dark,.75))
  end

  -- Key poses. The hands of both pairs are places from their shoulders, and the right hand mirrors the left one.
  local normal={x=0,y=0,z=0,yaw=0,pitch=.08,roll=0,ny=0,np=.12,ht=0,
    -- The upper pair, what the right hand of it adds, and the lower pair, whose hands meet before the belly.
    ax=6,ay=5.4,az=-2,rx=0,ry=0,rz=0,bx=7.4,by=-2.4,bz=-2.4,
    -- The angle of the palm and the bend of the fingers for each pair.
    ap=-.7,ac=.35,bp=.1,bc=.6,
    -- The eye: its look to the left and up, the lids from 0 for open to 1 for closed, the width of the slit and the size.
    gy=0,gz=0,lid=.18,slit=1,eye=1,
    -- The stones: the radius and the height of their way, their extra turn, and ring sets them in a wheel before the body.
    orbit=12.5,oz=19,whirl=0,ring=0,
    -- The robe: its width at the hem, and the wind that blows it back.
    wide=1,stream=0,
    sink=0,burn=0,heat=1,puff=0,draw=0,empty=0}
  local pose,to,start=Poses.poser(normal)
  local READY=pose{z=1.4,pitch=.16,np=.2,ax=8.4,ay=7,az=3.4,bx=9,by=3,bz=-1,ap=-.35,ac=.5,bp=-.2,bc=.45,lid=.34,slit=.7,orbit=11,oz=21,wide=1.05}
  local acts={
    -- A blow with both right hands.
    claw={
      pose{x=-1.6,z=1.4,yaw=-.55,pitch=.02,np=.1,ny=.45,ax=4,ay=7,az=4,rx=-6,ry=-2,rz=6,bx=4,by=6,bz=1,ap=-.6,ac=.15,bc=.2,lid=.1,whirl=.3},
      pose{x=3.6,z=-1,yaw=.5,pitch=.34,np=.4,ny=-.3,ax=9,ay=5,az=-1,rx=5,ry=8,rz=-5,bx=12,by=-3,bz=-2,ap=.3,ac=.8,bc=.7,lid=.4,slit=.5,whirl=.6,stream=.3},
      pose{x=2.6,z=-.6,yaw=.4,pitch=.26,np=.3,ny=-.2,ax=8,ay=5,az=-2,rx=2,ry=6,rz=-3,bx=9,by=-2,bz=-2,ap=.2,ac=.6,lid=.3,slit=.7,whirl=.7,stream=.1}},
    -- The stones make a wheel before the body, and the hands push their force forward.
    cast={
      pose{x=-2,z=2,pitch=-.08,np=.05,ax=4.6,ay=3.6,az=2.6,bx=5,by=1.6,bz=0,ap=-1.2,ac=.2,bp=-1,bc=.2,lid=.5,slit=.35,orbit=6.6,oz=24,ring=1,whirl=.8},
      pose{x=3.4,z=0,pitch=.24,np=.25,ax=15,ay=4,az=1,bx=14.6,by=3,bz=1,ap=-1.3,ac=0,bp=-1.3,bc=0,lid=0,slit=1.7,eye=1.16,orbit=11,oz=24,ring=1.5,whirl=1.3,stream=.35},
      pose{x=2,z=0,pitch=.16,np=.2,ax=12,ay=5,az=0,bx=11,by=3.4,bz=-1,ap=-1,ac=.15,bp=-1,bc=.15,lid=.1,slit=1.2,orbit=13,oz=22,ring=.6,whirl=1.6,stream=.1}},
    -- All hands lift something out of the ground.
    raise={
      pose{x=-.6,z=-2.6,pitch=.42,np=.7,ax=9,ay=7,az=-13,bx=8,by=5,bz=-11,ap=-1.4,ac=.5,bp=-1.4,bc=.5,lid=.45,slit=.5,orbit=15,oz=5,whirl=.5,wide=1.2},
      pose{x=.4,z=4,pitch=-.2,np=-.35,ax=4,ay=9,az=12,bx=6,by=9.5,bz=6,ap=-1,ac=.1,bp=-1.1,bc=.1,lid=0,slit=1.5,eye=1.14,orbit=14,oz=33,whirl=1.4,wide=.9},
      pose{x=.2,z=3,pitch=-.12,np=-.2,ax=4.6,ay=9.4,az=9,bx=7,by=9,bz=4,ap=-.9,ac=.2,bp=-1,bc=.2,lid=.05,slit=1.2,orbit=14,oz=28,whirl=1.7}},
    -- The light goes into the eye. The hands pull it in, the stones follow, and the lids close over it.
    snuff={
      pose{x=.6,z=3,pitch=-.14,np=-.1,ax=5,ay=14.5,az=6,bx=6,by=13,bz=0,ap=-.5,ac=0,bp=-.3,bc=0,lid=0,slit=2.6,eye=1.22,orbit=16,oz=24,whirl=1,wide=1.25,draw=1},
      pose{x=-.8,z=-1.4,pitch=.3,np=.45,ax=6.4,ay=1,az=5.4,bx=6.4,by=0,bz=6,ap=-.6,ac=1.1,bp=-.8,bc=1.1,lid=1,slit=.3,eye=.94,orbit=5.4,oz=25,whirl=2.4,wide=.72},
      pose{x=-.4,z=-.8,pitch=.24,np=.36,ax=6.4,ay=2,az=3.4,bx=6.6,by=1,bz=3.4,ap=-.5,ac=.9,bp=-.6,bc=.9,lid=.86,slit=.4,orbit=8,oz=22,whirl=2.8,wide=.85}}}
  local WIDE=pose{x=.6,z=4,pitch=-.24,np=-.3,ax=2,ay=14,az=8,bx=3,by=13,bz=2,ap=-.8,ac=0,bp=-.7,bc=0,lid=0,slit=.5,eye=1.25,orbit=17,oz=25,wide=1.3}
  local GATHER=pose{x=-.6,z=-2.4,pitch=.42,np=.5,ax=5.4,ay=1,az=2,bx=5.4,by=0,bz=1,ap=-.4,ac=1,bp=-.4,bc=1,lid=.9,orbit=7,oz=19,wide=.8}
  local HURT=pose{x=-3.4,z=-.6,yaw=.3,pitch=-.16,roll=-.1,np=-.05,ny=.45,ht=.3,ax=8,ay=1,az=6.4,bx=4,by=8,bz=2,ap=-.9,ac=.3,bc=.2,lid=1,orbit=16,oz=16,stream=-.35}
  -- Dead: an empty robe on the ground, and stones that lie around it.
  local EMPTY=pose{x=1,z=-21,pitch=.5,np=.6,ax=9,ay=8,az=-2,bx=8,by=6,bz=1,ap=.2,ac=.6,bp=.2,bc=.6,lid=1,eye=.8,orbit=13,oz=1.4,wide=1.5,empty=1}

  local function posture(q,s,p,w,h,f)
    local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
    local gait=p.pace*(1-fall)
    local slow=TAU*p.time*.25
    local anger=(p.anger or 0)*(1-fall)
    start(q)
    to(q,READY,anger)
    -- It floats up and down, the hands move like weed in water, and the eye never rests.
    q.z=q.z+1.1*sin(slow*2) q.y=q.y+.5*sin(slow) q.az=q.az+.8*sin(slow*2-1) q.bz=q.bz+.6*sin(slow*2-1.8) q.ay=q.ay+.5*sin(slow-1)
    q.gy=q.gy+.28*sin(slow)+.12*sin(slow*3) q.wide=q.wide+.03*sin(slow*2-1.4)
    -- A blink.
    q.lid=max(q.lid,bump(.46,.49,.5,.54,p.time%1)*(p.time>=3 and 1 or 0))
    if gait>0 then
      local a=TAU*p.step
      q.x=q.x+1.6*gait q.pitch=q.pitch+.26*gait q.np=q.np+.05*gait q.stream=q.stream+gait*(.9+.06*sin(2*a)) q.z=q.z+gait*(.8*sin(2*a)+.6) q.roll=q.roll+.05*gait*sin(a)
      q.ax,q.bx=q.ax-2.4*gait*(1-anger),q.bx-2*gait*(1-anger)
    end
    local still=1-k
    if w+h+f>0 and still>0 then strike(to,q,acts.claw[1],w*still,acts.claw[2],h*still,acts.claw[3],f*still) end
    if k>0 then
      local set=acts[act]
      if set then
        if w+h+f<=0 and at>=1 then w,h,f=swing(u) end
        local hold=at<1 and ease(.3,.95,u/at) or 1
        strike(to,q,set[1],w*(.86+.14*hold)*k,set[2],h*k,set[3],f*k)
        local tremble=sin(u*105)*w*k
        q.az,q.bz=q.az+.3*tremble,q.bz-.3*tremble
        if act=='snuff' then
          -- The light flows until the lids close. Then the eye opens slowly.
          q.draw=k*(at<1 and bump(.12,.35,.98,1.05,u/at) or bump(.04,.14,.44,.52,u))
        end
      elseif act=='roar' then
        local g,o=ease(0,.24,u),ease(.24,.4,u)
        if at<1 then g,o=ease(0,.5,u/at),ease(at-.06,at+.05,u) end
        local back=1-ease(.7,.97,u)
        to(q,GATHER,k*g*(1-o)) to(q,WIDE,k*o*back)
        local tremble=sin(u*95)*o*back*k
        q.az,q.bz=q.az+.6*tremble,q.bz-.6*tremble q.eye=q.eye+.05*tremble q.whirl=q.whirl+1.2*o*k
      elseif act=='fade' then u,k=course(u,k) to(q,GATHER,ease(0,.3,u)*k) q.sink=max(q.sink,ease(.14,.92,u)*k) q.puff=q.puff+bump(.12,.45,.7,1,u)*k
      elseif act=='rise' then
        if u<.7 then k=1 end
        q.sink=max(q.sink,(1-ease(.12,.7,u))*k) q.puff=q.puff+bump(0,.2,.5,.9,u)*k to(q,acts.raise[2],k*bump(.4,.7,.8,1,u))
      elseif act=='flinch' then to(q,HURT,k*bump(0,.2,.45,1,u)) q.burn,q.heat=max(.02,u),k
      elseif act=='look' then
        -- The eye looks around, and the hood follows late.
        local a=bump(0,.1,.42,.5,u)-bump(.46,.56,.86,.96,u)
        q.gy=q.gy*(1-k)+.75*a*k q.ny=q.ny+.5*k*(bump(.08,.24,.46,.58,u)-bump(.5,.66,.88,1,u)) q.lid=mix(q.lid,.05,k)
      elseif act=='shift' then
        -- The hands draw signs in the air, and the stones come closer.
        local a=bump(0,.2,.78,1,u)*k
        q.ax,q.ay,q.az=q.ax+a*(2+2*sin(u*18)),q.ay+a*2.4*cos(u*18),q.az+a*(4+2*sin(u*18+1)) q.bz=q.bz+a*1.6*sin(u*18+2) q.orbit=q.orbit-3*a q.lid=q.lid+.3*a
      end
    end
    if fall>0 then
      -- The eye opens wide, light comes out of the robe, the lids close, and the empty robe falls.
      local a,b=ease(0,.18,fall),ease(.34,.74,fall)
      to(q,WIDE,a*(1-b)) to(q,EMPTY,b) q.burn,q.heat=max(q.burn,bump(.04,.3,.5,.8,fall)*.55),1 q.puff=q.puff+bump(.35,.6,.75,1,fall)
      q.lid=mix(q.lid,1,ease(.26,.44,fall))
    end
  end

  local q={}
  local function move(s,p)
    posture(q,s,p,p.wind,p.hit,p.follow)
    local gait=p.pace*(1-p.fall)
    local slow,step=TAU*p.time*.25,TAU*p.step
    local sink,empty=q.sink,q.empty
    local full=1-ease(.62,.94,sink)
    local cw,sw=cos(q.yaw),sin(q.yaw)
    local high=(25+q.z)*(1-sink)+1.6*sink
    joint(CHEST,ROOT,q.x,q.y,high,q.yaw,q.pitch+.4*sink,q.roll)
    joint(HOOD,CHEST,.8,0,7.6-3.4*empty,q.ny,q.np-q.pitch,q.ht)
    -- The eye, its slit and the lids.
    local g=1-q.lid
    joint(EYE,HOOD,0,0,0,q.gy,-q.gz,0) stretch(EYE,q.eye,q.eye,q.eye) Z[EYE]=q.eye
    spot(PUPIL,EYE,5.2,0,0) stretch(PUPIL,1,max(.3,q.slit),.85+.15*min(1.6,q.slit)) Z[PUPIL]=g>.25 and full or 0
    -- The lids turn from the front of the eye to its top and to its lower side.
    for i=0,1 do joint(LID+i,HOOD,0,0,0,0,(2*i-1)*(.5+1.5*g),0) stretch(LID+i,q.eye,q.eye,q.eye) Z[LID+i]=q.eye end
    -- The robe. Each ring stays behind the one above it, and the hem hangs above the ground.
    local bx=q.x*.4-10*q.stream
    local lift=max(0,q.z)*.8
    for r=0,R do
      local e=rings[r]
      local v=r/R
      local z=mix(e[1]/26.6*(high+1.6),e[1]+lift,v*v)*(1-sink)
      if r>1 then z=mix(z,(3.4-r)*2.2,empty) else z=mix(z,high+1.6-2.2*r,empty) end
      local x,y=mix(q.x+q.pitch*(e[1]-25)*.6,bx,v*v),q.y*(1-v)+.9*v*sin(slow*2-2*v)
      local turn=q.yaw*(1-.6*v)
      local c,s1=cos(turn),sin(turn)
      local wide=(r==R and q.wide or r==2 and .5+.5*q.wide or 1)*(1+.6*empty*v)*(1+.5*sink)*(1-ease(.66,1,sink))
      for j=0,C-1 do
        local fold=e[4]*(j%2*2-1)
        local wave=(.05+.05*gait)*v*sin(slow*3-r*1.3+j*2.2)+.12*gait*v*sin(2*step-r+j*1.6)
        local ex,ey=ca[j]*(e[2]+fold)*wide*(1+wave),sa[j]*(e[3]+fold)*wide*(1+wave)
        spot(ROBE+r*C+j,ROOT,x+c*ex-s1*ey,y+s1*ex+c*ey,max(.5,z+(r>0 and .5*sin(slow*2+j*1.9)*v or 0)))
      end
    end
    for j=0,C-1 do
      local n=ROBE+R*C
      local x,y,z=place(n+j,0,0,0)
      local x2,y2,z2=place(n+(j+1)%C,0,0,0)
      local l=(j%2==0 and 6 or 3.6)*(1-sink)
      local a=sin(slow*2-1.6+j*2.2)
      spot(TIPS+j,ROOT,(x+x2)*.5+ca[j]*.6-4.5*q.stream+.8*a+ca[j]*3*empty,(y+y2)*.5+.9*a+gait*sin(2*step+j*2)+sa[j]*3*empty,max(.4,(z+z2)*.5-l*(1-.5*min(1,abs(q.stream)))))
    end
    Poses.drift(FOG,FOGS,bx*.6,0,(7.5+7*sin(pi*min(1,sink*1.05)))*(1-.55*ease(.9,1,sink)),3*gait,.55,p.time)
    spot(POOL,ROOT,bx*.6,0,.2) Z[POOL]=bump(.25,.7,.9,1.06,sink)
    -- Arms.
    for i=0,3 do
      local d,low=1-2*(i%2),i>1
      local sx,sy,sz=place(CHEST,low and .4 or -.4,d*(low and 3.3 or 4.2),low and -5 or -1.4)
      local x,y,z=low and q.bx or q.ax,low and q.by or q.ay,low and q.bz or q.az
      if i%2==1 then local g=low and .6 or 1 x,y,z=x+q.rx*g,y-q.ry*g,z+q.rz*g end
      -- The two hands of a pair do not move in step.
      z=z+(i%2*2-1)*.5*sin(slow*2+i*1.7) y=d*y
      -- The elbows of a body near the ground point to the sides and up.
      reach(UPPER+i,LOWER+i,sx,sy,sz,sx+cw*x-sw*y,sy+sw*x+cw*y,max(1,sz+z),ARM,FORE,-.5*cw-d*sw,-.5*sw+d*cw,(low and -.9 or -.5)+2.2*max(0,min(1,(13-high)/8)))
      joint(HAND+i,LOWER+i,FORE,0,0,0,low and q.bp or q.ap,0) above(HAND+i,2,.8)
      joint(CLAW+i,HAND+i,2,0,.1,0,1.6*(low and q.bc or q.ac),0) above(CLAW+i,5.6,.5)
    end
    -- The stones go around the body, or they make a wheel before it.
    for i=0,STONES-1 do
      local a=slow+i*TAU/STONES+q.whirl*TAU*.5
      local ring=min(1,q.ring)
      local x,y,z=cos(a)*q.orbit,sin(a)*q.orbit,q.oz+2*sin(slow*2+i*2.1)*(1-empty)+2.2*sin(a)*(1-empty)
      if ring>0 then x,y,z=mix(x,10+9*max(0,q.ring-1),ring),mix(y,sin(a*2)*q.orbit,ring),mix(z,q.oz+cos(a*2)*q.orbit,ring) end
      if empty>0 then local e=i*TAU/STONES+.4 x,y=mix(x,cos(e)*(9+4*(i%2)),empty),mix(y,sin(e)*(11+3*(i%2)),empty) end
      local shut=1-ease(.3,.8,sink)
      joint(STONE+i,ROOT,q.x+x*mix(1,.3,1-shut),y*mix(1,.3,1-shut),max(1.2,z*shut),a*2,slow*2+i,0) Z[STONE+i]=shut
    end
    -- The light comes from all sides and becomes narrow before the eye.
    s.fire=q.draw
    for i=0,BEAMS-1 do
      if q.draw>.02 then
        local v=p.u*5+i*.37
        v=v-floor(v)
        local a=i*TAU/BEAMS*1.0+.5+i%2*.3
        local n,m=EYE*12,(BEAM+3*i)*12
        -- A ray is long and narrow, and its bright end runs ahead to the eye.
        local near=(30*(1-v*v)+4)*Rig.k
        local far=near+(9+12*sin(pi*v))*Rig.k
        local dx,dy=cos(a),sin(a)*.8
        local w=(.022+.05*v)*q.draw
        N[m+3],N[m+7],N[m+11]=N[n+3]+dx*near,N[n+7]+dy*near,N[n+11]
        for e=1,2 do local d=(e*2-3)*w N[m+12*e+3],N[m+12*e+7],N[m+12*e+11]=N[n+3]+(dx-dy*d)*far,N[n+7]+(dy+dx*d)*far,N[n+11] end
      else Z[BEAM+3*i]=0 end
    end
    if full<1 then
      local small=full>.45 and full or 0
      Z[HOOD],Z[EYE],Z[LID],Z[LID+1]=full,full*q.eye,full*q.eye,full*q.eye
      for i=0,3 do Z[UPPER+i],Z[LOWER+i],Z[HAND+i],Z[CLAW+i]=small,small,small,small end
      if sink>.97 then for i=0,(R+1)*C-1 do Z[ROBE+i]=0 end end
    end
    if q.burn>0 then spot(HOLE,CHEST,2.6,1.6,-3) spot(HOLE+1,HOOD,-3,-3.4,3) spot(HOLE+2,CHEST,.6,-3.6,-8+7*empty) spot(HOLE+3,CHEST,-3.6,1.6,-4) end
    holes(HOLE,RAY,4,q.burn,q.heat,CHEST)
    drops(PUFF,q.x*.5,q.puff,p)
  end
  M.seer={build=build,move=move,acts={'flinch','roar','raise','cast','snuff','fade','rise','look','shift'},idle={{'look',2.6},{'shift',3.4}},joins={rise='fade'}}
  end

  -- The gloamling --------------------------------------------------------------------
  do
  local HIPS,CHEST,HEAD,JAW,EYES,MAW=1,2,3,4,5,6
  local UPPER,LOWER,HAND,CLAW,THIGH,SHIN,FOOT=8,10,12,14,16,18,20
  local WISP,POOL,PUFF=24,31,32
  local ARM,FORE,LEG,CALF=8.2,8.8,6.4,6.4        -- The bones of an arm and of a leg.
  local STRANDS=3                                -- The shreds of shadow on the back.
  local WAY=8                                    -- The way from the middle of the body to a hand or a foot in a turn.
  -- The steps. x is the place of a hand or a foot from its place at rest, z its height, and p its angle with the fingers down.
  -- While it stands, it moves back at the speed of the ground. One stride covers 22 units in a walk and 36 in a run.
  local steps={
    [0]={x=keys{6.6,4.4,2.2,0,-2.2,-4.4,-6.5,-5,1.4,7.4},z=keys{0,0,0,0,0,.05,.5,2.8,3.8,1.8},p=keys{0,0,0,0,.05,.2,.6,1,.5,-.1}},
    {x=keys{6.2,2.6,-1,-4.6,-8.1,-8.8,-4.4,2.4,7.8,8.8},z=keys{0,0,0,.05,.6,3.2,5.4,5,3.2,1.2},p=keys{0,0,.05,.25,.7,1.2,1.1,.6,.1,-.1}}}
  -- The place of each limb in the stride: the left hand, the right hand, the left foot and the right foot.
  local offs={[0]=0,.5,.56,.06}
  -- The options of a look:
  --   c, plate, dark    The body, the face and the lower parts of the limbs, and the back.
  --   claw, tooth, eye  The claws, the teeth and the eyes.
  --   smoke             The shreds on the back.
  --   k                 The size.
  local function build(s,o)
    local m=s.m
    local c,plate,dark,claw,tooth,eye,smoke=o.c,o.plate or dim(o.c,1.5),o.dark or dim(o.c,.7),o.claw or 0xb9a8d8,o.tooth or 0xf2ecff,o.eye or 0xffffff,o.smoke or dim(o.c,1.3)
    m.size,m.stride,m.tread,m.leg=o.k or 1,{22,36,34,70,4.5},WAY,.93
    m.anger,m.falls=true,.9
    m.mouth={HEAD,4.6,0,-1.6}
    m.lamps={{EYES,3.1,0,.75,12,{214,204,255}}}
    local fine=finest(o)
    -- Body with a hump.
    s.node=HIPS egg(s,-.4,0,0,3.2,3.2,3,c)
    bond(s,HIPS,.4,0,.4,CHEST,-1.4,0,.4,2.8,3.3,c)
    s.node=CHEST egg(s,0,0,0,4.1,4,3.6,c) egg(s,-1.6,0,1.9,3.6,3.5,2.6,dark)
    for i=0,STRANDS-1 do
      local col=i==1 and dark or smoke
      bond(s,CHEST,-2.4,(i-1)*1.9,2.8,WISP+2*i,0,0,0,1.5,1,col) bond(s,WISP+2*i,0,0,0,WISP+2*i+1,0,0,0,1,fine,col)
    end
    -- Head: a wide mouth from one ear to the other, and two eyes below a heavy brow.
    bond(s,CHEST,2.4,0,.4,HEAD,-1.2,0,0,2.6,2.5,c)
    s.node=HEAD
    egg(s,0,0,.6,3.9,4,3.2,c) egg(s,1.3,0,-.6,3.3,3.9,1.35,plate)
    for d=-1,1,2 do limb(s,3.4,d*.4,1.5,1.9,d*3.2,3,.95,.7,dark) limb(s,-1.2,d*2.6,1.8,-5.4,d*6.4,4.8,1.3,fine,dark) end
    for j=-3,3 do local a=j*.42 limb(s,1.2+3*cos(a),3.6*sin(a),-1.3,1.3+3.2*cos(a),3.75*sin(a),-3.3,.62,.1,tooth) end
    s.node=EYES for d=-1,1,2 do ball(s,3.1,d*1.75,.75,1.1,eye,true) end
    s.node=JAW egg(s,2.2,0,-1.1,3.4,3.7,1.25,c)
    for j=-2,2 do local a=j*.5+.12 limb(s,2+3*cos(a),3.4*sin(a),-.7,2.1+3.1*cos(a),3.5*sin(a),1.1,.6,.1,tooth) end
    s.node=MAW egg(s,0,0,0,3,3.4,1,0x1a0a20)
    -- Limbs.
    for i=0,1 do
      local d=1-2*i
      s.node=UPPER+i limb(s,0,0,0,ARM,0,0,1.5,1,c)
      s.node=LOWER+i limb(s,0,0,0,FORE,0,0,1.15,.95,plate) limb(s,.2,0,-.2,-2.6,0,-1,.8,fine,dark)
      s.node=HAND+i egg(s,.8,0,0,1.8,1.6,.85,plate) limb(s,.4,-d*1,0,2.6,-d*2.7,-.5,.55,fine,claw)
      s.node=CLAW+i for j=-1,1 do limb(s,0,j*1,0,4.2,j*1.9,-.5,.65,fine,claw) end
      s.node=THIGH+i limb(s,0,0,0,LEG,0,0,2,1.3,c)
      s.node=SHIN+i limb(s,0,0,0,CALF,0,0,1.2,.85,plate)
      s.node=FOOT+i limb(s,-1,0,.4,2,0,0,.95,.8,plate) for j=-1,1,2 do limb(s,1.8,j*.5,.1,4.6,j*1.4,-.2,.6,fine,claw) end
    end
    -- A black pool and three drops of smoke, for the moment when it comes out of the ground.
    s.node=POOL egg(s,0,0,0,7,7,.5,dim(dark,.75))
    for i=0,2 do s.node=PUFF+i limb(s,0,0,0,0,0,4,1.7,fine,i==1 and smoke or c) end
  end

  -- Key poses. The hands and the feet are places from the middle of the body. free is 1 for a hand that does not stand on the ground.
  local normal={x=0,y=0,z=0,yaw=0,pitch=-.2,roll=0,bend=.32,twist=0,hp=.06,hy=0,ht=0,jaw=.5,ear=0,eye=1,
    lx=8.8,ly=6.2,lz=0,lf=0,rx=8.2,ry=-6.2,rz=0,rf=0,
    -- curl bends the claws. low turns the elbows of free arms to the front and down.
    lc=.2,rc=.2,low=0,
    -- The left foot and the right foot, and their angles with the toes down.
    ax=-4.4,ay=4.8,az=0,at=0,bx=-5,by=-4.8,bz=0,bt=0,
    -- How far the shreds on the back lie behind it.
    stream=0,sink=0,hands=1,puff=0}
  local pose,to,start=Poses.poser(normal)
  local READY=pose{x=-1.6,z=-1.7,pitch=.02,bend=.16,hp=-.1,jaw=.95,ear=1,eye=1.15,lx=10,ly=7.4,rx=10.6,ry=-7.2,lc=.05,rc=.05,ax=-4,ay=5.6,bx=-5.6,by=-5.6}
  local acts={
    -- The right hand tears from above.
    claw={
      pose{x=-2.4,z=1.2,pitch=-.95,bend=.36,twist=-.5,hp=-.06,hy=.35,jaw=1.2,ear=1,lx=9.4,ly=6.4,lz=9,lf=1,rx=1.5,ry=-11,rz=31,rf=1,lc=.3,rc=0,ax=-3.4,bx=-6.6},
      pose{x=3.4,z=-1.6,pitch=.02,bend=.3,twist=.5,hp=.1,hy=-.3,jaw=.7,ear=1,lx=7.4,ly=7.6,rx=17,ry=1.6,rz=4.4,rf=1,rc=.8,ax=-2.6,bx=-7.4,stream=.4},
      pose{x=2.6,z=-1.4,pitch=.04,bend=.26,twist=.4,hp=.05,hy=-.2,jaw=.6,ear=1,lx=7.8,ly=7.4,rx=13,ry=5,rz=2,rf=1,rc=.7,ax=-3,bx=-7}},
    -- Both hands and the teeth come down.
    heavy={
      pose{x=-2.6,z=1.6,pitch=-1.12,bend=.3,hp=-.35,jaw=1.3,ear=1,eye=1.2,lx=1,ly=7.4,lz=32.6,lf=1,rx=1,ry=-7.4,rz=32.6,rf=1,lc=0,rc=0,ax=-3.4,bx=-4.6,ay=5.4,by=-5.4},
      pose{x=4.4,z=-3,pitch=.26,bend=.42,hp=.4,jaw=.1,ear=1,eye=1.2,lx=16.4,ly=3.6,rx=16.4,ry=-3.6,lc=.7,rc=.7,ax=-2,bx=-3.4,ay=5.4,by=-5.4,stream=.6},
      pose{x=3.6,z=-2.6,pitch=.2,bend=.36,hp=.3,jaw=.5,ear=1,lx=15,ly=4,rx=15,ry=-4,lc=.6,rc=.6,ax=-2.6,bx=-4,ay=5.4,by=-5.4,stream=.2}},
    -- It crouches, flies with open hands and lands on its prey. The rules lift the body.
    leap={
      pose{x=1,z=2,pitch=-.22,bend=.12,hp=-.05,jaw=1.3,ear=1,eye=1.2,lx=18,ly=7,lz=13,lf=1,rx=18,ry=-7,rz=13,rf=1,lc=0,rc=0,ax=-15,ay=4,az=7.4,at=1.2,bx=-13.4,by=-4,bz=6,bt=1.2,stream=1},
      pose{x=2,z=-3.8,pitch=.24,bend=.4,hp=.3,jaw=.15,ear=1,eye=1.2,lx=13.6,ly=4.6,rx=13.6,ry=-4.6,lc=.8,rc=.8,ax=-1.4,ay=6.2,bx=-2,by=-6.2,stream=.3},
      pose{x=1.4,z=-3,pitch=.16,bend=.34,hp=.2,jaw=.7,ear=1,lx=12.6,ly=5.4,rx=12.6,ry=-5.4,lc=.6,rc=.6,ax=-2.4,ay=6,bx=-3,by=-6}}}
  local CROUCH=pose{x=-3.6,z=-3.6,pitch=.08,bend=.14,hp=-.18,jaw=.4,ear=1,eye=1.2,lx=7,ly=6.4,rx=7,ry=-6.4,lc=.5,rc=.5,ax=-2.8,ay=5.6,bx=-3.6,by=-5.6}
  local HOWL=pose{x=.6,z=-3.6,pitch=-1.16,bend=-.1,hp=-1.1,jaw=1.5,ear=1,eye=.6,lx=5.4,ly=4.2,rx=5,ry=-4.2,lc=.4,rc=.4,ax=.4,ay=7,bx=0,by=-7}
  local COWER=pose{x=-3,z=-3.7,pitch=.16,bend=.5,hp=.7,jaw=.12,ear=1.2,eye=0,lx=6.4,ly=3,lz=11,lf=1,rx=5.4,ry=-3,rz=11.4,rf=1,lc=1,rc=1,low=1,ax=-3,ay=4.6,bx=-3.4,by=-4.6}
  local HURT=pose{x=-4.4,z=.4,yaw=.2,pitch=-.62,bend=.1,twist=.4,roll=-.12,hp=-.2,hy=.5,ht=.45,jaw=1.1,ear=1,eye=.5,lx=5,ly=2,lz=15,lf=1,rx=-1,ry=-11,rz=11,rf=1,lc=.1,rc=0,ax=-6.6,ay=5.4,bx=-7.6,by=-4.6,stream=-.6}
  local HISS=pose{x=-1,z=.4,pitch=-.7,bend=.36,hp=.08,jaw=1.5,ear=.2,eye=1.35,lx=5,ly=13,lz=22,lf=1,rx=5,ry=-13,rz=22,rf=1,lc=.15,rc=.15,ax=-3.4,ay=6,bx=-4.4,by=-6}
  -- Dead: it lies on its back, and its limbs bend together above it.
  local FLUNG=pose{x=-5,z=5.4,pitch=-.7,roll=1.5,bend=-.1,hp=-.8,ht=.5,jaw=1.4,ear=.3,eye=1.2,lx=3,ly=12,lz=19,lf=1,rx=2,ry=-10,rz=17,rf=1,lc=0,rc=0,ax=-10,ay=7,az=13,at=.8,bx=-11,by=-6,bz=8,bt=.8}
  local DEAD=pose{x=-3,z=-3.4,pitch=-.05,roll=3.05,bend=-.1,hp=.56,hy=.3,ht=2.85,jaw=.7,ear=.4,eye=0,lx=5,ly=1.6,lz=9.6,lf=1,rx=2.4,ry=-2.4,rz=10.6,rf=1,lc=1.4,rc=1.5,ax=-5,ay=2.4,az=8.6,at=.5,bx=-8,by=-1.6,bz=7.4,bt=.6}

  local function posture(q,s,p,w,h,f)
    local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
    local gait=p.pace*(1-fall)
    local slow=TAU*p.time*.25
    local anger=(p.anger or 0)*(1-fall)
    start(q)
    if anger>0 then
      to(q,READY,anger)
      -- The hands and the feet step to their new places.
      local a,b=sin(pi*ease(0,.6,anger)),sin(pi*ease(.4,1,anger))
      q.lz,q.bz,q.rz,q.az=q.lz+1.4*a,q.bz+1.2*a,q.rz+1.4*b,q.az+1.2*b
    end
    -- It breathes fast, and its head never rests.
    q.bend=q.bend+.04*sin(slow*4) q.z=q.z+.25*sin(slow*4-.6) q.hy=q.hy+.12*sin(slow)*(1-anger) q.jaw=q.jaw+.08*sin(slow*4-1)
    q.y=q.y+.7*anger*sin(slow*2) q.hp=q.hp+.03*sin(slow*2)
    if gait>0 then
      -- The body stays low and turns like that of a lizard. The head looks ahead.
      local a,run=TAU*p.step,p.run
      q.z=q.z+gait*(-1.8-.5*run+(.6+.9*run)*cos(2*a-.9)) q.pitch=q.pitch+gait*(.12+.06*run+(.05+.05*run)*sin(2*a-.4)) q.bend=q.bend-gait*.1*run
      q.yaw=q.yaw+gait*(.16+.06*run)*cos(a) q.twist=q.twist-gait*(.34+.12*run)*cos(a) q.hy=q.hy+gait*(.18+.06*run)*cos(a) q.roll=q.roll-gait*.09*sin(a) q.y=q.y+gait*.8*sin(a)
      q.stream=q.stream+gait*(.5+.5*run) q.ear=max(q.ear,gait*(.4+.6*run)) q.jaw=q.jaw+.15*gait*run
      q.lx,q.rx=q.lx+gait*(.4+run*1.6),q.rx+gait*(.6+run*1.6) q.ax,q.bx=q.ax+gait*run,q.bx+gait*run
    end
    local still=1-k
    if w+h+f>0 and still>0 then
      strike(to,q,acts.claw[1],w*still,acts.claw[2],h*still,acts.claw[3],f*still)
      q.rx,q.rz=q.rx+22*w*h*still,q.rz+10*w*h*still
    end
    if k>0 then
      local set=acts[act]
      if set then
        if w+h+f<=0 and at>=1 then w,h,f=swing(u) end
        local c=w*h*k
        if act=='leap' then
          -- The crouch comes first. The body leaves the ground after a third of the time.
          local v=at<1 and u/at or u/.45
          local low=(1-ease(.24,.5,v))*(h+f>0 and 0 or 1)
          strike(to,q,set[1],w*k,set[2],h*k,set[3],f*k) to(q,CROUCH,low*ease(0,.16,v)*k)
        else
          strike(to,q,set[1],w*k,set[2],h*k,set[3],f*k)
          if act=='heavy' then q.lx,q.rx,q.lz,q.rz=q.lx+30*c,q.rx+30*c,q.lz+20*c,q.rz+20*c end
          local tremble=sin(u*120)*w*k*.4
          q.lz,q.rz=q.lz+tremble,q.rz-tremble
        end
      elseif act=='roar' then
        -- A hiss: it rises, spreads its arms and shows all its teeth.
        local g,o=ease(0,.2,u),ease(.2,.34,u)
        if at<1 then g,o=ease(0,.5,u/at),ease(at-.06,at+.05,u) end
        local back=1-ease(.7,.97,u)
        to(q,CROUCH,k*g*(1-o)) to(q,HISS,k*o*back)
        local r=sin(u*110)*o*back*k
        q.jaw,q.lz,q.rz,q.ht=q.jaw+.12*r,q.lz+.6*r,q.rz-.6*r,q.ht+.18*sin(u*24)*o*back*k
      elseif act=='howl' then
        local a,b=ease(0,.2,u)*(1-ease(.84,1,u)),bump(.2,.34,.74,.88,u)
        to(q,HOWL,a*k) q.jaw=mix(q.jaw,.3,(a-b)*k) q.hp=q.hp+(.5*(a-b)-.1*b)*k
        local r=sin(u*80)*b*k
        q.jaw,q.hy,q.z=q.jaw+.1*r,q.hy+.2*sin(u*14)*b*k,q.z+.8*b*k
      elseif act=='cower' then
        -- The arms protect the head, and the body shakes. A timed movement ends slowly, and the pose that stays has u=1.
        if u<1 then k=k*(1-ease(.56,1,u)) end
        to(q,COWER,k) q.y=q.y+.35*sin(p.time*TAU*4)*k q.hy=q.hy+.08*sin(p.time*TAU*4+1)*k
      elseif act=='flinch' then to(q,HURT,k*bump(0,.2,.42,1,u))
      elseif act=='fade' then
        u,k=course(u,k)
        to(q,CROUCH,ease(0,.3,u)*k) q.sink=max(q.sink,ease(.14,.9,u)*k) q.puff=q.puff+bump(.1,.4,.7,1,u)*k
      elseif act=='rise' then
        -- The hands come out of the pool first and pull the body up.
        if u<.7 then k=1 end
        local a=ease(0,.18,u)
        to(q,CROUCH,(1-ease(.6,.9,u))*k) q.sink=max(q.sink,(1-ease(.24,.7,u))*k) q.hands=ease(0,.1,u) q.puff=q.puff+bump(0,.2,.5,.9,u)*k
        local up=a*(1-ease(.18,.3,u))
        q.lx,q.rx=mix(5,q.lx,ease(.16,.3,u)),mix(5,q.rx,ease(.16,.3,u)) q.ly,q.ry=mix(3,q.ly,ease(.1,.3,u)),mix(-3,q.ry,ease(.1,.3,u))
        q.lz,q.rz=q.lz+8*up,q.rz+8*bump(.06,.2,.24,.36,u) q.lf,q.rf=max(q.lf,up),max(q.rf,up)
        to(q,HISS,k*bump(.6,.78,.8,1,u)*.8)
      elseif act=='look' then
        -- The head turns in quick jerks, and the ears stand up.
        local a=bump(.02,.08,.26,.32,u)-bump(.3,.36,.54,.6,u)+.6*bump(.62,.68,.84,.94,u)
        q.hy,q.ht,q.ear,q.pitch=q.hy+.8*a*k,q.ht-.35*a*k,q.ear-.5*bump(0,.1,.9,1,u)*k,q.pitch-.22*bump(0,.1,.9,1,u)*k
      elseif act=='scratch' then
        -- The right hand scratches the head behind the ear.
        local a=bump(0,.2,.8,1,u)*k
        q.rx,q.ry,q.rz,q.rf,q.rc=mix(q.rx,5.4,a),mix(q.ry,-5,a),mix(q.rz,15.4,a),mix(q.rf,1,a),mix(q.rc,.9,a)
        local r=sin(u*70)*a
        q.rz,q.rx,q.ht,q.hy,q.eye=q.rz+1.1*r,q.rx+.5*r,q.ht+.5*a+.06*r,q.hy-.3*a,q.eye*(1-.7*a) q.y=q.y+1.1*a
      end
    end
    if fall>0 then
      -- The blow throws it up and around, and it lands on its back. The limbs shake and bend together.
      local a,b=ease(0,.18,fall),ease(.16,.5,fall)
      to(q,FLUNG,a*(1-b)) to(q,DEAD,b)
      -- The back is round, so the body goes up while it turns over. Then it bounces once.
      q.z=q.z+3.6*bump(.24,.38,.42,.54,fall)+3*bump(.5,.56,.56,.68,fall)
      local r=sin(fall*90)*bump(.5,.58,.7,.95,fall)
      q.lz,q.rz,q.az,q.bz=q.lz+1.2*r,q.rz-1.2*r,q.az-1.2*r,q.bz+1.2*r
      local open=bump(.46,.54,.62,.86,fall)
      q.ly,q.ry,q.lz,q.rz=q.ly+5*open,q.ry-5*open,q.lz+2*open,q.rz+2*open
    end
  end

  local q={}
  -- Set one hand or one foot. px,py is its place at rest, v its place in the stride, and gait the weight of the steps.
  local function foot(i,px,py,pz,p,gait,on,round)
    if gait<=0 then return px,py,pz,0 end
    local v=p.step+offs[i]
    local e=mix(curve(steps[0].x,v),curve(steps[1].x,v),p.run)
    local z=max(0,mix(curve(steps[0].z,v),curve(steps[1].z,v),p.run))
    return px+e*(on+round*py/WAY)*gait,py-round*e*px/WAY*gait,pz+z*gait,mix(curve(steps[0].p,v),curve(steps[1].p,v),p.run)*gait
  end
  local function move(s,p)
    posture(q,s,p,p.wind,p.hit,p.follow)
    local gait=p.pace*(1-p.fall)
    local slow=TAU*p.time*.25
    local sink=q.sink
    local full=1-ease(.5,.92,sink)
    joint(HIPS,ROOT,q.x-3.6,q.y,(8.8+q.z)*(1-sink)+1.2*sink,q.yaw,q.pitch,q.roll)
    joint(CHEST,HIPS,6.8,0,2.2,q.twist,q.bend,0)
    joint(HEAD,CHEST,5,0,1.2,q.hy,q.hp-(q.pitch+q.bend)*cos(q.roll),q.ht)
    spot(EYES,HEAD,0,0,0) Z[EYES]=q.eye
    joint(JAW,HEAD,-.6,0,-1.2,0,.04+.5*q.jaw,0)
    joint(MAW,HEAD,1.4,0,-1.7-.8*q.jaw,0,.24*q.jaw,0) stretch(MAW,1,1,.35+1.1*q.jaw)
    local on,round=1,0
    if gait>0 and (p.turn or 0)~=0 then on,round=cos(p.turn),sin(p.turn) end
    -- Arms. The elbows stand above the shoulders. A hand on the ground is flat, and a free hand follows the arm.
    for i=0,1 do
      local d=1-2*i
      local free=i==0 and q.lf or q.rf
      local x,y,z,a=foot(i,i==0 and q.lx or q.rx,i==0 and q.ly or q.ry,i==0 and q.lz or q.rz,p,gait*(1-free),on,round)
      local sx,sy,sz=place(CHEST,.4,d*3.6,.4)
      x,y,z=reach(UPPER+i,LOWER+i,sx,sy,sz,x,y,z+.9+1.2*(1-free),ARM,FORE,-.5+1.7*q.low,d*.9,mix(1,-.2,free)-1.3*q.low)
      local ex,ey,ez=place(LOWER+i,0,0,0)
      ex,ey,ez=x-ex,y-ey,z-ez
      local flat=1-free
      joint(HAND+i,ROOT,x,y,max(.9,z-1.2*flat),mix(atan2(ey,ex),d*.1,flat),mix(-atan2(ez,sqrt(ex*ex+ey*ey)),a*.8,flat),0)
      joint(CLAW+i,HAND+i,1.7,0,0,0,(i==0 and q.lc or q.rc)*mix(.25,1.5,free),0) above(CLAW+i,4.4,.4)
    end
    -- Legs. The knees stand beside the body.
    for i=0,1 do
      local d=1-2*i
      local x,y,z,a=foot(2+i,i==0 and q.ax or q.bx,i==0 and q.ay or q.by,i==0 and q.az or q.bz,p,gait,on,round)
      a=a+(i==0 and q.at or q.bt)
      -- The toes stay above the ground while the heel goes up.
      if a>0 then z=max(z,3.6*sin(a)) end
      joint(FOOT+i,ROOT,x,y,z+.8,d*.3,a,0)
      local fx,fy,fz=place(FOOT+i,-1,0,.6)
      local sx,sy,sz=place(HIPS,-.4,d*2.4,-.4)
      reach(THIGH+i,SHIN+i,sx,sy,sz,fx,fy,fz,LEG,CALF,1,d*.8,.7)
    end
    -- The shreds wave above the back and stay behind in motion.
    for i=0,STRANDS-1 do
      local g=slow*3-i*1.7+gait*TAU*p.step
      local x,y,z=place(CHEST,-2.4,(i-1)*1.9,2.8)
      local back=min(1,abs(q.stream))
      x,y,z=x-3.4-2*q.stream-.5*sin(g),y+(i-1)*1+.8*sin(g+1),z+(1.5-.9*back+.5*sin(g))*(1-sink)
      spot(WISP+2*i,ROOT,x,y,max(.6,z))
      spot(WISP+2*i+1,ROOT,x-3.4-3*q.stream-.6*sin(g-1.1),y+(i-1)*1+1.4*sin(g-.3),max(.4,z+(1.4-1.2*back+(i==1 and 1 or 0)+1.1*sin(g-1.2))*(1-sink)))
    end
    spot(POOL,ROOT,1,0,.2) Z[POOL]=bump(.2,.6,.9,1.06,sink)
    for i=0,2 do
      local v=p.time*.75+i*.37+(p.u or 0)*1.5
      v=v-floor(v)
      local size=q.puff>.02 and min(1,q.puff)*sin(pi*min(1,v*1.1))*(1.15-.4*v) or 0
      joint(PUFF+i,ROOT,1+cos(i*2.4+v)*(4+6*v),sin(i*2.4+v)*(4+6*v),.8+10*v,0,.35*sin(v*7+i),0) stretch(PUFF+i,1,1,max(.01,size)) Z[PUFF+i]=size
    end
    -- In the ground the body is small. Only the hands stay outside until it is gone.
    if full<1 then
      local small=full>.35 and full or 0
      Z[HIPS],Z[CHEST],Z[HEAD],Z[JAW],Z[MAW],Z[EYES]=full,full,full,full,full,q.eye*small
      for i=0,1 do
        Z[UPPER+i],Z[LOWER+i],Z[THIGH+i],Z[SHIN+i],Z[FOOT+i]=small,small,small,small,small
        Z[HAND+i]=p.act=='rise' and q.hands or small Z[CLAW+i]=Z[HAND+i]
      end
      for i=0,2*STRANDS-1 do Z[WISP+i]=small end
    end
    s.fire=Z[EYES]
  end
  M.gloamling={build=build,move=move,acts={'flinch','roar','heavy','leap','cower','howl','fade','rise','look','scratch'},idle={{'look',2.6},{'scratch',1.6}},joins={rise='fade'}}
  end
end

function P.motion(T)
  T.clocks.gloam,T.others.gloam=1.1,{44,1.6}
  T.clocks.seer,T.others.seer=1,{40,1.6}
  T.clocks.gloamling=.6
end

function P.cast(add)
  add('gloam_daemon','gloam',{c=0x3a2c56,plate=0x6d5a92,dark=0x251a46,claw=0xc4b4e4,glow=0xa060ff,smoke=0x584680,k=1.7},130,130)
  add('gloam_seer','seer',{c=0x4a3a6e,dark=0x2c2246,trim=0x6a58a0,skin=0x6f6292,claw=0xc4b4e4,eye=0xf4eed2,iris=0xa45cff,stone=0x6a6480,smoke=0x584680,k=1.25},110,110)
  add('gloamling','gloamling',{c=0x46366a,plate=0x7c68a4,dark=0x2c2244,claw=0xd0c2ec,smoke=0x5c4a88,k=.95},90,80)
end
return P
