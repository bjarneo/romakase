-- The Ash Priest: a thin daemon with burnt wings and a long robe of ash that loses its flakes. He carries a burner on a chain and wears a
-- mask without a mouth. Nothing on him is a sign of a belief.
local P={}
local sin,cos,pi,max,min,abs,sqrt,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor
local TAU=2*pi
function P.models(M,kit)
  local Rig,Wings,Poses,ROOT=kit.Rig,require 'wings',require 'poses',kit.ROOT
  local ease,bump,mix,place,reach,strike,swing=Poses.ease,Poses.bump,Poses.mix,Poses.place,Poses.reach,Poses.strike,Poses.swing
  local limb,ball,egg,tri,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.dot,Rig.bond
  local joint,spot,aim,stretch,N,Z=Rig.joint,Rig.spot,Rig.aim,Rig.stretch,Rig.N,Rig.Z
  local dim=Wings.dim

  -- The nodes. The left part of a pair comes first.
  local HIPS,CHEST,HEAD,EYES,UPPER,LOWER,HAND,FINGER=1,2,3,4,5,7,9,11
  local CHAIN,POT,COAL,HEM,TIPS,FLAKE,SMOKE,ORB,FOG,STOLE,WING=13,17,18,19,27,35,41,46,47,50,52
  local PANELS,FLAKES,PUFFS,LINKS,FOGS=8,6,5,4,3
  local ARM,FORE=6.8,6.6                         -- The bones of an arm.
  local HIGH=16.6                                -- The height of the hips.
  local LINK=2.5                                 -- The length of one link of the chain.
  -- The options of a look:
  --   c, plate, dark      The robe, its light upper part, and its burnt end.
  --   skin, mask, horn    The hands, the mask, and the broken horns.
  --   iron, fire, hot     The burner, the fire in the eyes, and the coal in the burner.
  --   ember               The burnt ends of the robe.
  --   wings, wingBone     What is left of the wings.
  --   smoke, flake        The smoke of the burner and the flakes of ash.
  --   k                   The size.
  local function build(s,o)
    local m=s.m
    local c,plate,dark,skin,mask,horn,iron,fire,hot=o.c,o.plate,o.dark,o.skin,o.mask,o.horn,o.iron,o.fire,o.hot
    m.size,m.anger,m.falls,m.held,m.rate=o.k or 1,true,2.6,.8,30
    m.lamps={{COAL,0,0,0,30},{ORB,0,0,0,30,sized=true}}
    s.fine=true
    local fine=.4/(o.k or 1)
    -- The robe: panels from the hips to the ground. Their ends are burnt.
    for i=0,PANELS-1 do
      local a,b=i*TAU/PANELS,(i+1)*TAU/PANELS
      local col=i%2==0 and c or dim(c,.8)
      local p,q={2.7*cos(a),3.4*sin(a),1.6,HIPS},{2.7*cos(b),3.4*sin(b),1.6,HIPS}
      local n,e=HEM+i,HEM+(i+1)%PANELS
      tri(s,p,q,{0,0,0,e},col) s.n=s.n-1 tri(s,p,{0,0,0,e},{0,0,0,n},col)
      tri(s,{0,0,0,n},{0,0,0,e},{0,0,0,TIPS+i},i%2==0 and dark or o.ember)
    end
    s.node=HIPS egg(s,0,0,1,2.9,3.6,2.2,c) egg(s,0,0,2.4,3,3.7,.9,dark)
    bond(s,HIPS,0,0,2,CHEST,0,0,0,2.8,3,c)
    s.node=CHEST egg(s,-.2,0,.6,3,4,3.6,c) limb(s,-.4,-4,2.8,-.4,4,2.8,2.1,2.1,plate) limb(s,.6,-1.6,3.9,.6,1.6,3.9,1.6,1.6,dark)
    -- Two bands of dark cloth hang from the neck to the knees.
    for i=0,1 do local d=1-2*i bond(s,CHEST,2.6,d*1.3,3,STOLE+i,0,0,0,.95,1.15,dark) end
    -- The head: a hood of ash, a smooth mask with two long eyes, and two horns that broke.
    s.node=HEAD
    egg(s,-.9,0,.6,3,2.8,3.5,plate) egg(s,.9,0,-.1,2.3,2.35,3.5,mask) limb(s,2.9,0,1.6,3.1,0,-.6,.4,.55,mask)
    limb(s,-1.4,0,3,-4.8,0,2.2,1.9,.3,c)
    for d=-1,1,2 do
      limb(s,-.4,d*1.9,2.6,-.8,d*3.8,5,1.05,.85,horn) if d>0 then limb(s,-.8,d*3.8,5,.4,d*4.4,8.4,.85,fine,horn) else limb(s,-.8,d*3.8,5,-.7,d*4,5.7,.6,.3,fire,true) end
    end
    for d=-1,1,2 do s.node=HEAD limb(s,2.85,d*.75,.6,1.9,d*2,1.5,.72,.5,dark) s.node=EYES limb(s,3.2,d*.85,.72,2.4,d*1.8,1.35,.42,.3,fire,true) end
    -- The sleeves are wide at the hands.
    for i=0,1 do
      local d=1-2*i
      s.node=UPPER+i limb(s,0,0,0,ARM,0,0,1.7,1.5,c)
      s.node=LOWER+i limb(s,0,0,0,FORE-1.4,0,0,1.5,2.5,plate) limb(s,FORE-2,0,0,FORE-.6,0,0,2.1,2.35,dark)
      s.node=HAND+i egg(s,.8,0,0,1.5,1.2,.8,skin) limb(s,.6,-d*.8,0,2,-d*1.9,-.6,.5,fine,skin)
      s.node=FINGER+i for j=-1,1 do limb(s,0,j*.75,0,3.2,j*1.1,-.5,.52,fine,skin) end
    end
    -- The burner: a pot of iron with a lid, and a coal that glows in the gap between them.
    for i=0,LINKS-1 do s.node=CHAIN+i limb(s,0,0,0,LINK,0,0,.48,.48,i%2==0 and iron or dim(iron,1.35)) end
    s.node=POT limb(s,0,0,.4,0,0,-1.2,1,1.5,iron) egg(s,0,0,-3.7,2.6,2.6,1.7,iron) egg(s,0,0,-1.5,2.2,2.2,.9,dim(iron,1.25))
    for j=0,2 do limb(s,2*cos(j*TAU/3),2*sin(j*TAU/3),-4.4,2.6*cos(j*TAU/3),2.6*sin(j*TAU/3),-6.2,.6,.4,iron) end
    s.node=COAL egg(s,0,0,0,2.25,2.25,1.1,hot,true)
    for i=0,PUFFS-1 do s.node=SMOKE+i Rig.mist(s,0,0,0,1,1,o.smoke) end
    for i=0,FLAKES-1 do s.node=FLAKE+i dot(s,0,0,0,i%3==2 and fire or o.flake,1,i%2==0 and 4 or 3,i%2==0 and 3 or 2) end
    s.node=ORB ball(s,0,0,0,2.1,fire,true) ball(s,0,0,1.2,1.6,hot,true)
    Poses.mist(s,FOG,FOGS,o.smoke)
    -- The burnt wings: bones with rags of skin.
    local w=Wings.frame(s,o,{n=WING,fingers=3,at=CHEST,x=-2.2,y=1.6,z=2,hip=HIPS,hx=-2,hy=1.4,hz=2,k=.92})
    for i=0,1 do
      local d,n=1-2*i,w.n+i*w.step
      local function at(j) return {0,0,0,n+j} end
      bond(s,CHEST,w.x,d*w.y,w.z,n,0,0,0,1.1,.85,o.wingBone) bond(s,n,0,0,0,n+1,0,0,0,.85,.7,o.wingBone)
      for j=1,3 do
        bond(s,n+1,0,0,0,n+1+j,0,0,0,.62,.52,o.wingBone) if j~=2+i then bond(s,n+1+j,0,0,0,n+4+j,0,0,0,.52,fine,j==1 and fire or o.wingBone,j==1) end
      end
      tri(s,at(3-i),at(1),at(8+i),o.wings,0,Rig.SHEEN) tri(s,at(4),at(0),at(1),dim(o.wings,.8),0,Rig.SHEEN) tri(s,at(2),at(1),at(8),dim(o.wings,1.25),0,Rig.SHEEN)
    end
  end

  -- Key poses. The hands are places from the shoulder, in axes that turn with the chest but do not lean with it.
  local normal={x=0,y=0,z=0,yaw=0,pitch=.03,roll=0,bend=.12,twist=0,np=.1,ny=0,hp=-.1,hy=0,ht=0,eye=1,coal=1,
    -- The right hand holds the chain. ca swings the chain ahead and up in the plane of the body, and cb to the left.
    rx=5.6,ry=-2,rz=-5,re=.6,ca=0,cb=0,
    lx=3,ly=2,lz=-10.4,le=.6,palm=.2,curl=.5,
    -- whirl lets the burner turn around him, and put lays it on the ground.
    whirl=0,put=0,
    -- The robe: its width on the ground, and how far it blows back. ash is the number of flakes, and up lets them rise.
    wide=1,stream=0,ash=.6,up=0,orb=0,
    wo=.1,wr=0,wl=0,wa=0}
  local pose,to,start=Poses.poser(normal)
  local READY=pose{x=.4,z=-.6,pitch=.1,bend=.22,np=.24,rx=5,ry=-6,rz=-1,re=.8,ca=.1,cb=-.15,lx=8.4,ly=3,lz=-1.6,le=.6,palm=-.5,curl=.25,wo=.55,wr=.35,wl=.25,ash=1,coal=1.2}
  local acts={
    -- The burner flies in a circle over his head and falls in front of him.
    heavy={
      pose{x=-1.8,z=.6,pitch=-.12,bend=0,twist=-.4,np=.1,ny=.35,rx=-1,ry=-3,rz=9,re=.8,ca=3.9,cb=-.2,lx=8,ly=3,lz=0,palm=-.4,curl=.1,wo=.8,wr=.6,wl=.45,ash=1.2,coal=1.5},
      pose{x=2.6,z=-3,pitch=.3,bend=.44,twist=.4,np=.4,ny=-.3,rx=9.6,ry=1.6,rz=-3,re=.6,ca=1.1,cb=.05,lx=-3,ly=6,lz=-3,palm=-.2,curl=.3,wide=1.15,wo=.9,wr=.2,wl=.3,wa=-.3,ash=1.6,coal=2},
      pose{x=1.8,z=-2.2,pitch=.22,bend=.36,twist=.3,np=.34,ny=-.2,rx=8.4,ry=1,rz=-4,re=.6,ca=.5,cb=.05,lx=-1,ly=5,lz=-6,curl=.4,wide=1.1,wo=.6,wr=.25,wl=.2,ash=1.2,coal=1.4}},
    -- A light burns in his left hand and flies away at the blow.
    cast={
      pose{x=-1.6,z=.2,pitch=-.06,bend=.04,twist=.6,np=.1,ny=-.5,rx=4,ry=-5,rz=-2,ca=-.2,cb=-.1,lx=-2,ly=6.6,lz=5.4,le=.8,palm=-.9,curl=.1,orb=1,wo=.7,wr=.5,wl=.3,wa=.1,ash=1},
      pose{x=2.6,z=-1.2,pitch=.16,bend=.24,twist=-.4,np=.26,ny=.3,rx=-1,ry=-6,rz=-3,ca=-.5,cb=-.2,lx=13,ly=-.6,lz=.6,le=.3,palm=-1.1,curl=-.1,orb=1.1,wo=.75,wr=.25,wl=.3,wa=-.2,ash=1.6,stream=.2},
      pose{x=1.6,z=-.8,pitch=.1,bend=.2,twist=-.25,np=.22,ny=.2,rx=1,ry=-5,rz=-4,ca=.1,cb=-.1,lx=10,ly=0,lz=-1,le=.4,palm=-.8,curl=.1,wo=.5,wr=.25,wl=.2,ash=1.2}},
    -- He bends low. Then both arms pull the fallen ones up from the ground.
    raise={
      pose{x=.6,z=-4.4,pitch=.28,bend=.5,np=.5,hp=.2,rx=8,ry=-5.6,rz=-9,re=.9,ca=.2,cb=0,lx=9,ly=5.6,lz=-11,le=.9,palm=-1.2,curl=.7,orb=.6,wide=1.25,wo=.35,wr=-.1,wl=-.1,wa=.4,ash=1.2,up=1,coal=1.4},
      pose{x=-.6,z=1.8,pitch=-.14,bend=-.14,np=-.2,hp=-.2,rx=2.6,ry=-8.4,rz=8.6,re=.4,ca=.2,cb=-.35,lx=2.6,ly=8.4,lz=9.4,le=.4,palm=-.9,curl=0,orb=1.3,wide=.92,wo=1,wr=.6,wl=.45,ash=2,up=1,coal=2.2,eye=1.4},
      pose{x=-.4,z=1.4,pitch=-.1,bend=-.08,np=-.1,hp=-.15,rx=3,ry=-8,rz=6,re=.4,ca=.1,cb=-.2,lx=3,ly=8,lz=7,le=.4,palm=-.8,curl=.1,orb=.6,wo=.8,wr=.5,wl=.3,ash=1.6,up=1,coal=1.6,eye=1.2}}}
  local SWING=pose{x=-.4,z=.2,pitch=.02,bend=.1,np=.18,rx=3.4,ry=-3.4,rz=8.4,re=.5,whirl=1,lx=7,ly=5.4,lz=-3,le=.7,palm=-.6,curl=.2,wo=.5,wr=.4,wl=.3,ash=1.2,coal=1.6}
  local MEND=pose{x=1,z=-1.8,pitch=.16,bend=.3,np=.4,hp=.15,rx=8.4,ry=2.6,rz=-3,re=.9,ca=0,cb=0,lx=10.6,ly=-1,lz=-3.4,le=.7,palm=-.4,curl=.1,orb=1,wo=.4,wr=.2,wa=.35,ash=.8,up=1,coal=1.7}
  local KNEEL=pose{x=-1,z=-8.6,pitch=.08,bend=.34,np=.7,hp=.45,eye=.45,rx=6.4,ry=4,rz=-2.4,re=1,put=1,lx=6.4,ly=-3.4,lz=-2.4,le=1,palm=-.8,curl=.1,wide=1.45,wo=.06,ash=.5,up=1,coal=.9}
  -- He holds the robe with one hand and the burner behind him, and looks back.
  local FLEE=pose{x=2,z=-1.4,pitch=.34,bend=.3,twist=-.3,np=.1,ny=1.1,hy=.5,rx=-6,ry=-5,rz=-4,ca=-.9,cb=-.2,lx=5.4,ly=1.4,lz=-9,le=.5,curl=1.1,stream=1,wo=.7,wr=.5,wl=.5,wa=-.3,ash=2,coal=1.3}
  local GATHER=pose{x=-.6,z=-3,pitch=.16,bend=.46,np=.6,hp=.4,rx=6,ry=3.4,rz=-5,re=1.1,lx=6.4,ly=-3,lz=-4,le=1.1,curl=.9,wo=.2,wa=.5,ash=.6,coal=.7,eye=.7}
  -- He has no mouth, so he spreads his arms, and the coal burns up.
  local PROUD=pose{x=.4,z=1.8,pitch=-.16,bend=-.2,np=-.3,hp=-.35,rx=1,ry=-11,rz=3.4,re=.3,ca=0,cb=-.5,lx=1,ly=11.4,lz=4,le=.3,palm=-.6,curl=0,wide=1.1,wo=1,wr=.6,wl=.4,ash=2.4,up=.6,coal=2.6,eye=1.6}
  local HURT=pose{x=-2,z=-.8,yaw=.15,pitch=-.14,roll=-.06,bend=.04,twist=.3,np=.05,ny=.3,ht=.3,rx=3,ry=-6,rz=-3,ca=.6,cb=-.4,lx=6.4,ly=-1,lz=2,le=1,curl=.2,palm=-.6,wo=.5,wr=.4,ash=2.2,coal=.7,eye=.6}
  local LIFT=pose{rx=7,ry=-1,rz=-.6,re=.8,np=.34,hp=.25,lx=4,ly=3,lz=-8,coal=1.4,eye=1.1}
  -- Dead: the robe is a heap of ash with the mask on it.
  local HEAP=pose{x=1,z=-15.4,pitch=.5,bend=.9,np=1.2,hp=.1,eye=0,coal=0,rx=6,ry=-6,rz=0,re=.4,put=1,lx=6,ly=6,lz=0,le=.4,curl=1,wide=1.7,wo=.5,wr=-.5,wl=-.9,wa=.2,ash=1.4}

  local function posture(q,s,p,w,h,f)
    local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
    local gait=p.pace*(1-fall)
    local slow,a=TAU*p.time*.25,TAU*p.step
    local anger=(p.anger or 0)*(1-fall)
    start(q)
    to(q,READY,anger)
    q.z=q.z+.3*sin(slow*2) q.bend=q.bend-.025*sin(slow*2) q.rz=q.rz+.3*sin(slow*2-.8) q.lz=q.lz+.3*sin(slow*2-1) q.hp=q.hp+.03*sin(slow*2-1.2)
    q.ca,q.cb=q.ca+.07*sin(slow*2-.5),q.cb+.06*sin(slow+.4) q.wl=q.wl+.04*sin(slow*2-1) q.coal=q.coal+.12*sin(slow*4)
    if gait>0 then
      q.x=q.x+1.2*gait q.pitch=q.pitch+gait*(.08+.2*p.run) q.stream=q.stream+gait*(.55+.5*p.run) q.z=q.z-gait*(.3+.6*cos(2*a-.7)) q.y=q.y+.5*gait*sin(a)
      q.twist=q.twist+.12*gait*cos(a) q.roll=q.roll-.03*gait*sin(a) q.np=q.np-.05*gait
      -- The burner swings with the steps.
      q.ca,q.cb=q.ca+gait*(.5*cos(a+.9)-.12-.3*p.run),q.cb+.1*gait*sin(a) q.rx=q.rx+gait*.8*cos(a+.3) q.lx=q.lx-gait*2.4*cos(a) q.wo=q.wo+.12*gait*(1+p.run) q.ash=q.ash+.6*gait
    end
    local still=1-k
    if w+h+f>0 and still>0 then
      strike(to,q,acts.heavy[1],w*still,acts.heavy[2],h*still,acts.heavy[3],f*still)
      q.rx,q.rz=q.rx+10*w*h*still,q.rz+6*w*h*still
    end
    if k>0 then
      local set=acts[act]
      if set then
        if w+h+f<=0 and at>=1 then w,h,f=swing(u) end
        local hold=at<1 and ease(.3,.95,u/at) or 1
        w=w*(.86+.14*hold)
        strike(to,q,set[1],w*k,set[2],h*k,set[3],f*k)
        local c=w*h*k
        if act=='heavy' then q.rx,q.rz=q.rx+12*c,q.rz+8*c
        elseif act=='cast' then q.lz=q.lz+8*c if at<1 and u>=at then q.orb=max(0,1-(u-at)*30) end
        elseif act=='raise' then
          -- The arms tremble under the weight.
          local tremble=sin(u*110)*(w*.5+f*.3)*k q.rz,q.lz=q.rz+.35*tremble,q.lz-.35*tremble
        end
      elseif act=='swing' then
        if u<1 then k=k*ease(0,.2,u)*(1-ease(.78,1,u)) end
        to(q,SWING,k)
        -- The hips move against the burner.
        local g=u<1 and TAU*u*3 or slow*4
        q.x,q.y,q.roll,q.pitch=q.x-.7*cos(g)*k,q.y-.7*sin(g)*k,q.roll-.05*sin(g)*k,q.pitch-.05*cos(g)*k q.rx,q.ry=q.rx+1.2*cos(g+.5)*k,q.ry+1.2*sin(g+.5)*k
      elseif act=='mend' then
        local b=ease(0,.24,u)*(1-ease(.78,1,u))*k
        to(q,MEND,b) q.orb=q.orb*(1+.2*sin(u*40)) q.lz=q.lz+.8*sin(u*TAU*2)*b q.ly=q.ly+1.2*cos(u*TAU*2)*b
      elseif act=='kneel' then
        if u<1 then k=k*ease(0,.22,u)*(1-ease(.76,1,u)) end
        to(q,KNEEL,k) q.bend=q.bend+.07*sin(slow)*k
      elseif act=='flee' then
        if u<1 then k=k*ease(0,.14,u)*(1-ease(.8,1,u)) end
        to(q,FLEE,k) q.wr=q.wr+.4*sin(slow*8)*k q.wl=q.wl+.4*sin(slow*8-.9)*k q.lz=q.lz+.5*sin(slow*8)*k
      elseif act=='roar' then
        local g,o=ease(0,.24,u),ease(.24,.4,u)
        if at<1 then g,o=ease(0,.5,u/at),ease(at-.06,at+.05,u) end
        local back=1-ease(.68,.97,u)
        to(q,GATHER,k*g*(1-o)) to(q,PROUD,k*o*back)
        local tremble=sin(u*95)*o*back*k
        q.rz,q.lz,q.ht,q.wl=q.rz+.4*tremble,q.lz-.4*tremble,q.ht+.05*tremble,q.wl+.05*tremble
      elseif act=='flinch' then to(q,HURT,k*bump(0,.2,.42,1,u))
      elseif act=='look' then
        local b=bump(0,.2,.4,.6,u)-bump(.46,.66,.8,1,u)
        q.ny,q.hy,q.ht=q.ny+.45*b*k,q.hy+.3*b*k,q.ht+.12*b*k
      elseif act=='stir' then
        -- He lifts the burner to his face and lets it swing.
        local b=bump(0,.25,.7,1,u)*k
        to(q,LIFT,b) q.ca=q.ca+.55*sin(u*TAU*3)*b
      end
    end
    if fall>0 then
      -- He looks up, the glow goes out, and the robe falls together. The mask lies on the heap.
      local b,c=ease(0,.18,fall),ease(.24,.62,fall)
      to(q,PROUD,b*(1-c)*.7) to(q,HEAP,c)
      q.ash=q.ash+1.6*bump(.2,.45,.7,1,fall) q.coal=q.coal*(1-ease(.6,1,fall)) q.eye=q.eye*(1-ease(.1,.4,fall))
    end
  end
  local q={}
  local function arm(i,x,y,z,e,cw,sw)
    local d=1-2*i
    local sx,sy,sz=place(CHEST,-.4,d*4.2,2.6)
    e=d*e
    reach(UPPER+i,LOWER+i,sx,sy,sz,sx+cw*x-sw*y,sy+sw*x+cw*y,max(1.2,sz+z),ARM,FORE,-.7*cw-e*sw,-.7*sw+e*cw,-.6)
    joint(HAND+i,LOWER+i,FORE,0,0,0,i==0 and q.palm or .1,0) joint(FINGER+i,HAND+i,1.8,0,0,0,1.5*(i==0 and q.curl or 1.05),0)
  end
  local function move(s,p)
    posture(q,s,p,p.wind,p.hit,p.follow)
    N[11]=N[11]-6*Rig.k
    local fall,u=p.fall,p.u or 0
    local gait=p.pace*(1-fall)
    local slow,step=TAU*p.time*.25,TAU*p.step
    -- In the death the arms and the hood sink into the heap.
    local left=1-ease(.5,.72,fall)
    joint(HIPS,ROOT,q.x,q.y,HIGH+q.z,q.yaw,q.pitch,q.roll)
    joint(CHEST,HIPS,.2,0,7,q.twist,q.bend,0)
    joint(HEAD,CHEST,.4,0,7.4,q.ny+q.hy,q.np-q.pitch-q.bend+q.hp,q.ht)
    if fall>.3 then
      -- The mask comes to rest on the ash and looks at the sky.
      local x,y,z=place(HEAD,0,0,0)
      local b=ease(.3,.8,fall)
      joint(HEAD,ROOT,mix(x,q.x+4,b),mix(y,-.6,b),max(3.2,z),.3*b,mix(q.np+q.hp,-.7,b),.2*b)
    end
    spot(EYES,HEAD,0,0,0) Z[EYES]=max(0,q.eye)
    local yaw=q.yaw+q.twist
    local cw,sw=cos(yaw),sin(yaw)
    arm(0,q.lx,q.ly,q.lz,q.le,cw,sw) arm(1,q.rx,q.ry,q.rz,q.re,cw,sw)
    if left<1 then for i=0,1 do Z[UPPER+i],Z[LOWER+i],Z[HAND+i],Z[FINGER+i]=left,left,left,left end Z[CHEST]=.55+.45*left end
    -- The robe. Its end stays behind in motion, and its last part lies on the ground.
    local hx,hy=q.x*.5-1.6*q.stream,q.y*.3
    local low=max(.6,2.4+.5*gait-.8*max(0,q.wide-1))
    for i=0,PANELS-1 do
      local a=i*TAU/PANELS
      local g=slow*2-i*1.3
      local r=(5.6+.25*sin(g)+.5*gait*sin(step*2-i*1.5))*q.wide
      local ox,oy=cos(a),sin(a)
      spot(HEM+i,ROOT,hx+ox*r*(1+.1*q.stream)-(1-ox)*1.3*q.stream+(i==0 and 1.6*gait*abs(sin(step)) or 0),hy+oy*r+.5*gait*sin(step-i),low+(i%2)*.4)
      a=a+TAU/PANELS*.5
      ox,oy=cos(a),sin(a)
      r=(7.4+(i%2)*1.2-1.6*min(0,ox)+.4*sin(g-1))*q.wide
      spot(TIPS+i,ROOT,hx+ox*r-(1-ox)*(2.6+i%3)*q.stream,hy+oy*r+.7*sin(g-1)*(.4+gait),.4+(i%3)*.25+max(0,q.stream)*.6*(i%2))
    end
    -- The bands of cloth hang from the neck and swing.
    for i=0,1 do
      local d=1-2*i
      local x,y,z=place(HIPS,3.8,d*1.7,-5.4)
      spot(STOLE+i,ROOT,x+.5*sin(slow*2+i)-q.stream*.8+gait*.8*sin(step+i*pi),y+d*.3,max(1.4,z))
    end
    -- The burner.
    local x,y,z=place(HAND+1,1.6,0,0)
    local long=LINK*LINKS+.4
    local dx,dy,dz=sin(q.ca)*cos(q.cb),sin(q.cb),-cos(q.ca)*cos(q.cb)
    dx,dy=dx*cw-dy*sw,dx*sw+dy*cw
    local ring=(u<1 and p.act=='swing') and TAU*u*3 or slow*4
    if q.whirl>0 then dx,dy,dz=mix(dx,cos(ring),q.whirl),mix(dy,sin(ring),q.whirl),mix(dz,-.12,q.whirl) end
    local l=long/max(.2,sqrt(dx*dx+dy*dy+dz*dz))
    local bx,by,bz=x+dx*l,y+dy*l,z+dz*l
    if q.put>0 then bx,by,bz=mix(bx,q.x+9,q.put),mix(by,-3.6,q.put),mix(bz,6.2,q.put) end
    bz=max(6.2,bz)
    -- A chain that is longer than its way hangs between the hand and the burner.
    local way=sqrt((bx-x)^2+(by-y)^2+(bz-z)^2)
    local sag=way<long and .5*sqrt(max(0,long*long-way*way)) or 0
    local ax,ay,az=x,y,z
    for i=1,LINKS do
      local v=i/LINKS
      local cx,cy,cz=mix(x,bx,v),mix(y,by,v),max(.8,mix(z,bz,v)-sag*sin(pi*v))
      local ex,ey,ez=cx-ax,cy-ay,cz-az
      local g=max(.05,sqrt(ex*ex+ey*ey+ez*ez))
      aim(CHAIN+i-1,ROOT,ax,ay,az,ex/g,ey/g,ez/g) stretch(CHAIN+i-1,g/LINK,1,1)
      ax,ay,az=cx,cy,cz
    end
    -- The pot hangs in the line of the chain.
    local ex,ey=(bx-x)/long,(by-y)/long
    local lean=(1-q.put)*(bz>6.3 and 1 or 0)
    joint(POT,ROOT,bx,by,bz,0,-max(-1.3,min(1.3,1.25*ex))*lean,max(-1.3,min(1.3,1.25*ey))*lean)
    if fall>.5 then local b=ease(.5,.7,fall) joint(POT,ROOT,bx+2*b,by-1.6*b,mix(bz,2.7,b),0,1.35*b,.3*b) end
    spot(COAL,POT,0,0,-2.4) Z[COAL]=q.coal>.05 and min(1.3,.7+.3*q.coal) or 0
    s.fire=min(1.5,max(.4*q.coal,q.orb>.05 and q.orb or 0))
    for i=0,PUFFS-1 do
      local v=p.time*.5+u*.7+i*.2
      v=v-floor(v)
      local sx,sy,sz=place(POT,0,0,-2)
      -- While the burner turns, its smoke stays on the ring behind it.
      if q.whirl>0 then
        local a=ring-v*3.4
        sx,sy,sz=mix(sx,x+long*cos(a),q.whirl),mix(sy,y+long*sin(a),q.whirl),mix(sz,z-2,q.whirl)
      end
      spot(SMOKE+i,ROOT,sx-(1+9*q.stream)*v+.9*sin(v*6+i*2),sy+1.1*sin(v*5+i),sz+(13-9*q.whirl)*v)
      local r=(1.5+3.6*v)*Rig.k
      Poses.puff(SMOKE+i,r*.85,0,r,(.45+.3*q.coal)*sin(pi*min(1,v*1.15+.06))*(1-ease(.8,1,fall)*.6))
    end
    -- The light in the left hand.
    do local a,b,c=place(HAND,2.4,0,0) spot(ORB,ROOT,a,b,c+2) Z[ORB]=q.orb>.05 and q.orb or 0 end
    -- Flakes of ash fall from the sleeves and the robe, or rise from the ground.
    for i=0,FLAKES-1 do
      local v=p.time*.5+u*1.2+i*.37
      v=v-floor(v)
      local a=i*2.4
      local ox,oy,oz=place(i%2==0 and CHEST or HIPS,-1+2.2*cos(a),(i%2==0 and 6 or 5)*sin(a),0)
      local fx,fy,fz=ox-(3+9*q.stream)*v+1.4*sin(v*8+i),oy+1.8*sin(v*6+i*2),oz*(1-v)+.5
      if q.up>0 then fx,fy,fz=mix(fx,q.x+3+(9-3*v)*cos(a+v*2),q.up),mix(fy,(9-3*v)*sin(a+v*2),q.up),mix(fz,.6+26*v,q.up) end
      spot(FLAKE+i,ROOT,fx,fy,fz) Z[FLAKE+i]=i<q.ash*4 and v>.04 and v<.96 and 1 or 0
    end
    Poses.drift(FOG,FOGS,hx,hy,8*q.wide,3*gait,.4,p.time)
    for i=0,1 do Wings.place(s.m.wing,i,q.wo,min(.7,q.wr),q.wl+(i==1 and -.1 or 0),q.wa+(1-2*i)*.6*q.twist*q.wo,.1,true,.06+.6*(q.pitch+q.bend)) end
  end
  M.ash_priest={build=build,move=move,acts={'flinch','roar','swing','raise','cast','mend','kneel','heavy','flee','look','stir'},idle={{'look',3.2},{'stir',3}}}
end
-- The times of the movements, as in surtar.lua:
--   raise 2@.9     The hand lifts a flame from the ground. The fallen daemon gets up at the blow.
--   heavy 1.5@.7   The burner strikes 1.8 tiles ahead.
--   cast 1.3@.6, roar 1.6@.6, mend 2, flee 1, flinch .5
-- The holds are swing, with the burner around the head, and kneel. A death takes 2.6 seconds, and the mask lies on the ash.
function P.motion(T) T.clocks.ash_priest,T.others.ash_priest=1,{30,1.8} end
function P.cast(add)
  add('ash_priest','ash_priest',{c=0x847a76,plate=0xa89c94,dark=0x4a4042,skin=0x4c3c3e,mask=0xe4d8c4,horn=0x57484a,iron=0x5c4a42,fire=0xff7a2c,hot=0xffd070,ember=0xa63a1c,
    wings=0x5a2e28,wingBone=0x3a2c2e,smoke=0xa49a96,flake=0xc8beb6,k=1.3},120,130)
end
return P
