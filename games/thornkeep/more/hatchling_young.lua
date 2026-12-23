-- The body plan of the young dragon of the hero, from the first day to the size of a dog.
-- A movement is a table of tracks. A track holds times and values, and the pose reads a smooth curve through them.
local sin,cos,pi,max,min,abs,sqrt,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor
return function(M,kit)
  local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
  local limb,ball,egg,tri,dot,bond,N,Z=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.dot,Rig.bond,Rig.N,Rig.Z
  local spot,joint,stretch=Rig.spot,Rig.joint,Rig.stretch
  local ink,white=0x1a1026,0xffffff
  local function dim(c,k) return min(255,floor(floor(c/65536)*k))*65536+min(255,floor(floor(c/256)%256*k))*256+min(255,floor(c%256*k)) end

  -- Nodes. A pair holds the left side first. The legs follow the order hind left, hind right, front left, front right.
  local TRUNK,HIPS,CHEST,NAPE,SKULL,JAW,TONGUE,CHEEKS=1,2,3,4,5,6,7,8
  local EYE,PUPIL,LID,SHUT,EAR=10,12,14,16,18
  local THIGH,KNEE,PAW=20,24,28
  local TAIL=32                              -- 6 nodes.
  local WING=40                              -- 8 nodes for each side: the shoulder, the wrist and 3 tips.
  local FLAME,PUFF,FLY,FOOD,CAP=56,60,63,64,65

  -- Frames ------------------------------------------------------------------------
  -- A frame in root coordinates has nine numbers for its axes and three for its place.
  local function frame() return {1,0,0,0,1,0,0,0,1,0,0,0} end
  -- Move the frame p by x,y,z along its axes, turn it, and write the result to f.
  local function turn(f,p,x,y,z,yaw,pitch,roll)
    local cw,sw,cp,sp,cr,sr=cos(yaw),sin(yaw),cos(pitch),sin(pitch),cos(roll),sin(roll)
    local r1,r2,r3=cw*cp,cw*sp*sr-sw*cr,cw*sp*cr+sw*sr
    local r4,r5,r6=sw*cp,sw*sp*sr+cw*cr,sw*sp*cr-cw*sr
    local r7,r8,r9=-sp,cp*sr,cp*cr
    local a,b,c,d=p[1],p[2],p[3],p[10]
    f[1],f[2],f[3],f[10]=a*r1+b*r4+c*r7,a*r2+b*r5+c*r8,a*r3+b*r6+c*r9,a*x+b*y+c*z+d
    a,b,c,d=p[4],p[5],p[6],p[11]
    f[4],f[5],f[6],f[11]=a*r1+b*r4+c*r7,a*r2+b*r5+c*r8,a*r3+b*r6+c*r9,a*x+b*y+c*z+d
    a,b,c,d=p[7],p[8],p[9],p[12]
    f[7],f[8],f[9],f[12]=a*r1+b*r4+c*r7,a*r2+b*r5+c*r8,a*r3+b*r6+c*r9,a*x+b*y+c*z+d
  end
  local function at(f,x,y,z) return f[1]*x+f[2]*y+f[3]*z+f[10],f[4]*x+f[5]*y+f[6]*z+f[11],f[7]*x+f[8]*y+f[9]*z+f[12] end
  -- Give a node the axes and the place of a frame.
  local function set(n,f)
    local m=N+n*12
    for i=0,8,4 do
      local a,b,c=N[i],N[i+1],N[i+2]
      m[i],m[i+1],m[i+2],m[i+3]=a*f[1]+b*f[4]+c*f[7],a*f[2]+b*f[5]+c*f[8],a*f[3]+b*f[6]+c*f[9],a*f[10]+b*f[11]+c*f[12]+N[i+3]
    end
  end
  -- A frame that points its x axis along f and keeps its z axis close to u.
  local function basis(q,fx,fy,fz,ux,uy,uz,x,y,z)
    local l=1/sqrt(fx*fx+fy*fy+fz*fz+1e-9)
    fx,fy,fz=fx*l,fy*l,fz*l
    local sx,sy,sz=uy*fz-uz*fy,uz*fx-ux*fz,ux*fy-uy*fx
    l=1/sqrt(sx*sx+sy*sy+sz*sz+1e-9)
    sx,sy,sz=sx*l,sy*l,sz*l
    q[1],q[4],q[7]=fx,fy,fz
    q[2],q[5],q[8]=sx,sy,sz
    q[3],q[6],q[9]=fy*sz-fz*sy,fz*sx-fx*sz,fx*sy-fy*sx
    q[10],q[11],q[12]=x,y,z
  end

  -- Tracks ------------------------------------------------------------------------
  -- Return a curve through pairs of a time and a value. It stands still at each turning point and never goes past a value.
  local function track(t)
    local n=#t/2
    local q={n=n}
    local function slope(i) return (t[i*2+2]-t[i*2])/(t[i*2+1]-t[i*2-1]) end
    for i=1,n do
      local k=0
      if i>1 and i<n then
        local a,b=slope(i-1),slope(i)
        if a*b>0 then
          local h,g=t[i*2-1]-t[i*2-3],t[i*2+1]-t[i*2-1]
          k=3*(h+g)/((2*g+h)/a+(g+2*h)/b)
        end
      end
      q[i*3-2],q[i*3-1],q[i*3]=t[i*2-1],t[i*2],k
    end
    return q
  end
  local function read(q,u)
    local n=q.n
    if u<=q[1] then return q[2] end
    if u>=q[n*3-2] then return q[n*3-1] end
    local i=1
    while u>=q[i*3+1] do i=i+1 end
    local a,b=q[i*3-2],q[i*3+1]
    local h=b-a
    local t=(u-a)/h
    local e=t*t*(3-2*t)
    return q[i*3-1]*(1-e)+q[i*3+2]*e+h*(q[i*3]*t*(1-t)*(1-t)-q[i*3+3]*t*t*(1-t))
  end
  local function ease(a,b,u) u=(u-a)/(b-a) return u<=0 and 0 or u>=1 and 1 or u*u*(3-2*u) end
  -- Rise from a to b, stay, and fall from c to d.
  local function bump(a,b,c,d,u) return ease(a,b,u)*(1-ease(c,d,u)) end

  -- The sign on the forehead. x and z are its place on the skull, and h is its size.
  local signs={}
  function signs.flame(s,x,z,h,c) limb(s,x+.7*h,0,z-.6*h,x-1.5*h,0,z+1.1*h,1*h,.12*h,c,true) end
  function signs.star(s,x,z,h,c)
    limb(s,x+1.3*h,0,z-1.5*h,x-1.8*h,0,z+1.1*h,.48*h,.4*h,c,true) s.n=s.n-1 limb(s,x,-1.7*h,z-.1*h,x,1.7*h,z-.1*h,.46*h,.46*h,c,true)
  end
  function signs.bolt(s,x,z,h,c)
    limb(s,x-1.4*h,-.8*h,z+1.05*h,x+.1*h,.55*h,z,.4*h,.42*h,c,true) s.n=s.n-1
    limb(s,x-.3*h,-.6*h,z+.15*h,x+1.2*h,.6*h,z-1.2*h,.42*h,.2*h,c,true)
  end
  function signs.clover(s,x,z,h,c)
    for i=-1,1 do ball(s,x+(i==0 and -.85 or .3)*h,i*1.05*h,z+(i==0 and .6 or -.3)*h,.72*h,c,true) end
  end

  -- The leaf at the end of a tail, which two sizes have. h is its size. Its three round parts share a number, so no ink divides them.
  local function leaf(s,h,c)
    limb(s,-1.2*h,0,0,-5.8*h,0,0,1.45*h,.12,c)
    for e=-1,1,2 do s.n=s.n-1 limb(s,-1.9*h,e*.6*h,0,.3*h,e*2.7*h,0,h,.14,c) end
  end

  -- Shapes ------------------------------------------------------------------------
  -- The neck and the head of each age. d returns a number between those of the smallest and of the middle size.
  -- The neck begins at the place x,z of the node from.
  local function head(s,o,m,d,from,x,z)
    local c,belly,arm,horn=o.c,o.belly,o.arm or dim(o.c,.86),o.bone
    m.nape,m.neck,m.up=d(1.1,3.2),d(1.1,3.2),d(1,1.05)
    m.eyeX,m.eyeY,m.eyeZ=d(3.35,3.2),d(2.4,2.25),d(1.75,1.7)
    m.snout=2.4+d(1.5,3.4)
    m.mouth={SKULL,m.snout+1.2,0,-.4}
    bond(s,from,x,0,z,NAPE,0,0,0,d(2.5,2.8),d(2.2,2.4),c)
    bond(s,NAPE,0,0,0,SKULL,0,0,0,d(2.2,2.4),d(2,2.1),c)
    local rx,ry,rz=d(3.9,3.9),d(4.45,3.8),d(3.9,3.5)
    m.rx,m.ry,m.rz=rx,ry,rz
    m.hornX,m.hornY,m.hornZ=-1.1-d(1.2,3.4),d(2.5,3),4.9+d(1.3,2.7)
    s.node=SKULL
    egg(s,.6,0,2,rx,ry,rz,c)
    limb(s,2.4,0,.55,m.snout,0,.2,d(2.3,2.2),d(1.9,1.65),c)
    for e=-1,1,2 do
      s.node=SKULL
      dot(s,m.snout+1.6,e*.75-.25,1,dim(c,.4),2,1,1)
      -- Horns, and a fin at each ear.
      limb(s,-1.1,e*1.8,4.9,m.hornX,e*m.hornY,m.hornZ,.95,.2,horn)
      s.node=EAR+(e>0 and 0 or 1)
      limb(s,0,0,0,-3.7,e*.4,1.5,.5,.14,arm)
      tri(s,{.5,0,-1},{-3.7,e*.4,1.5},{-2.6,e*.4,-1.7},o.frill or o.wing)
      if o.age==1 then limb(s,0,0,-.8,-3.1,e*.5,-2,.42,.14,arm) end
      s.node=CHEEKS
      egg(s,0,e*2,0,2.2,2,1.8,c)
    end
    s.node=SKULL
    signs[o.mark or 'flame'](s,d(2.7,2.7),d(5,4.65),d(1,1.05),o.sign or horn)
    s.node=JAW
    egg(s,2.2+d(1.5,3.4)*.35,0,-.85,2.2+d(1.5,3.4)*.5,2,1.1,belly)
    egg(s,2.2+d(1.5,3.4)*.3,0,0,1.9+d(1.5,3.4)*.4,1.5,.7,0x7a1c30)
    s.node=TONGUE limb(s,0,0,0,m.snout-.6,0,0,.9,.75,0xf07a8a)
    for e=0,1 do
      s.node=EYE+e egg(s,0,0,0,1,1.35,1.75,o.eye,true)
      s.node=PUPIL+e egg(s,.45,0,-.1,.8,.95,1.3,ink) dot(s,1.3,-.6,.9,white,2.5,1,2)
      s.node=LID+e egg(s,0,0,0,1.35,1.7,1.5,dim(c,.92))
      s.node=SHUT+e limb(s,.5,-1.15,0,.5,1.15,0,.36,.36,ink)
    end
  end

  -- age is 0 on the first day and 1 for the size of a dog. The numbers between the two grow with it.
  local function build(s,o)
    local m,age=s.m,o.age or 0
    local function d(h,y) return h+(y-h)*age end
    m.size,m.age=o.k or 1,age
    s.fine=true
    -- The half length of the trunk, its two thick parts, the height of a hip, and the height of the trunk and of a paw.
    m.half,m.rc,m.rh,m.leg0=d(1.7,3.6),d(2.8,3.6),d(3.2,3.3),d(3.2,7.6)
    m.z,m.foot,m.g=m.leg0+d(1,1),d(.8,.95),d(1,1.9)
    m.toe=d(1.4,2.1)
    m.tail,m.leaf=d(1.7,3.7),d(3.7,5.8)
    m.arm,m.tip=d(3.3,6.4),d(4.8,10.6)
    m.thigh,m.shank=d(1.8,3.9),d(1.8,3.9)
    m.stride={d(9.5,16.5),d(27,46),50,64,5}
    -- The way of the paws in one step cycle of a turn on the spot. motion.lua takes it from the length of the leg.
    m.round=d(7.5,11)
    m.leg=m.round/(13.6*1.26)
    m.tread,m.held,m.falls,m.flap=d(3.3,5.2),.7,1.5,d(4.4,2.6)
    m.wait,m.rate={3,5.5},30
    local c,belly,arm,wing,horn,back=o.c,o.belly,o.arm or dim(o.c,.86),o.wing,o.bone,o.back
    local belly2,skin,sock=dim(belly,.9),dim(wing,.88),o.sock or belly
    -- Trunk.
    bond(s,HIPS,0,0,0,CHEST,0,0,0,m.rh,m.rc,c)
    s.node=TRUNK egg(s,-.1,0,-1.2,m.half+d(1.9,1.7),m.rc*d(.98,.7),m.rc*d(.93,.84),belly)
    s.node=CHEST egg(s,1.15,0,-.75,m.rc*.86,m.rc*.76,m.rc*.88,belly2)
    head(s,o,m,d,CHEST,m.rc*.3,m.rc*.3)
    -- Legs.
    for i=0,3 do
      local hind=i<2
      bond(s,THIGH+i,0,0,0,KNEE+i,0,0,0,hind and d(2.1,2.5) or d(1.7,2),d(1.4,1.6),c)
      bond(s,KNEE+i,0,0,0,PAW+i,-.2,0,.3,d(1.4,1.5),d(1.15,1.15),c)
      s.node=PAW+i
      egg(s,.6,0,-.1,d(1.8,2.15),d(1.5,1.65),d(.95,1.1),sock)
      if age<.5 then if not hind then for j=-1,1,2 do dot(s,2,j*.7-.25,-.3,horn,2,1,1) end end
      else for j=-1,1 do limb(s,1.9,j*.95,0,3.1,j*1.35,-.5,.55,.16,horn) end end
    end
    -- Tail.
    local r={2.3,1.85,1.4,1,.7,.3}
    m.tr=r
    bond(s,HIPS,-1,0,.2,TAIL,0,0,0,d(2.7,2.8),r[1],c)
    for i=0,4 do bond(s,TAIL+i,0,0,0,TAIL+i+1,0,0,0,r[i+1],r[i+2],c) end
    -- The end of the tail is a drop. With the years it becomes the leaf of the grown dragon.
    s.node=TAIL+5
    if age<.5 then limb(s,-.8,0,0,-3.7,0,0,1.3,.12,wing) else leaf(s,1,wing) end
    -- Crest.
    s.node=NAPE limb(s,-.6,0,1.6,-1.5,0,2.9,.7,.14,back)
    s.node=CHEST limb(s,.4,0,m.rc-.4,-.7,0,m.rc+1.2,.8,.14,back)
    s.node=HIPS limb(s,.6,0,m.rh-.4,-.5,0,m.rh+1.1,.8,.14,back)
    s.node=TAIL+1 limb(s,-.2,0,1.4,-1.2,0,2.5,.65,.14,back)
    if age>.5 then
      -- The second size shows what the grown dragon has: plates at the throat, more spikes, and a claw at each wing.
      s.node=NAPE egg(s,.5,0,-1.1,1.6,1.7,1.5,belly) egg(s,-1.5,0,-2,1.5,1.9,1.5,belly2)
      s.node=SKULL limb(s,-2.4,0,4.4,-4.2,0,5.2,.75,.14,back)
      s.node=TRUNK limb(s,.6,0,m.rc-.5,-.6,0,m.rc+1.2,.8,.14,back)
      s.node=TAIL limb(s,-.2,0,2,-1.4,0,3.3,.75,.14,back)
      s.node=TAIL+2 limb(s,-.2,0,1,-1.2,0,2.1,.6,.14,back) s.node=TAIL+3 limb(s,-.2,0,.7,-1.1,0,1.6,.5,.14,back)
      for i=0,1 do s.node=WING+i*8+1 limb(s,0,0,.3,1.2,(1-i*2)*.4,1.5,.6,.14,horn) end
    end
    -- Wings.
    for i=0,1 do
      local n=WING+i*8
      bond(s,n,0,0,0,n+1,0,0,0,.95,.7,arm)
      for j=0,2 do bond(s,n+1,0,0,0,n+2+j,0,0,0,.6,.16,arm) end
      for j=0,1 do tri(s,{0,0,0,n+1},{0,0,0,n+2+j},{0,0,0,n+3+j},j==0 and wing or skin,-.3) end
      tri(s,{0,0,0,n+1},{0,0,0,n+4},{0,0,0,n},wing,-.3)
    end
    -- The flame of a sneeze, smoke, a fly and a piece of meat.
    s.node=FLAME limb(s,0,0,.3,3.4,0,.3,.45,1.1,o.core or 0xffeb9a,true) s.node=FLAME+1 limb(s,-1.6,0,0,2.4,0,0,.7,1.55,o.fire,true) s.node=FLAME+2 limb(s,0,0,0,4.4,0,.5,1.35,.12,dim(o.fire,.9),true)
    s.node=PUFF ball(s,0,0,0,1.3,o.smoke or 0xccc6d0,true) s.n=s.n-1 s.node=PUFF+1 ball(s,0,0,0,1.3,o.smoke or 0xccc6d0,true)
    s.node=FLY dot(s,0,0,0,ink,3,2,2) dot(s,0,0,1,0xdfe8f4,3,1,1)
    -- A piece of the shell lies on the head on the first day.
    if age==0 and o.shell then
      s.node=CAP
      -- The dark inner side shows below the rim.
      egg(s,0,0,-.7,3.35,3.35,1.5,o.gap or ink)
      for i=0,5 do local a=(i+.5)*TAU/6 limb(s,cos(a)*1.05,sin(a)*1.05,2.2,cos(a)*2.5,sin(a)*2.5,0,1.25,1.3,i%2==0 and o.shell or o.shell2) end
    end
    s.node=FOOD egg(s,0,0,0,1.5,1.25,1.1,0xb4553a) limb(s,.8,0,.2,2.6,.3,.5,.45,.6,0xf1e6c8)
  end

  -- Pose --------------------------------------------------------------------------
  -- Every number of the pose is 0 for a hatchling that stands still. Lengths are pixels of the smallest size.
  local names={
    'x','y','z','yaw','pitch','roll',      -- The trunk.
    'pivot',                               -- 1 turns the pitch around the hips and -1 around the shoulders.
    'spin','go','hop',                     -- The whole figure turns, moves ahead or jumps, together with its feet.
    'bend','arch','twist','fat',           -- The spine bends to the left, rises in the middle or twists. The belly swells.
    'nyaw','nlift','nlong',                -- The neck.
    'look','nod','tilt','loose',           -- The head. It stays level, and loose=1 lets it follow the trunk.
    'jaw','tongue','shut','lid','brow','wide','gx','gz','puffy',
    'ear','ears',                          -- Both ears rise, and the left one rises more than the right one.
    'open','rise','late',                  -- The wings open, the arm rises and the tips rise.
    'tu','ts','tc',                        -- The tail rises, turns to the left and rolls up to the left.
    'bx','by','bz','bw','fx','fy','fz','fw', -- The back and the front paws. The last number holds them at the body and not on the ground.
    'flame','food','itch'}         -- itch=1 puts one back paw on its ear.
  local q={}
  -- These numbers change their sign when a movement goes to the other side.
  local odd={y=true,yaw=true,roll=true,spin=true,bend=true,twist=true,nyaw=true,look=true,tilt=true,gx=true,ts=true,tc=true}
  -- side is 1, or -1 for a movement that shows its right side to the camera.
  local side=1
  local function add(T,u,k)
    for i=1,#T,2 do
      local n=T[i]
      local v=read(T[i+1],u)
      -- A movement that ends in a spin comes back the short way.
      if n=='spin' then v=(v+pi)%TAU-pi end
      q[n]=q[n]+(odd[n] and v*side or v)*k
    end
  end
  -- Turn a table of rows into a list of names and curves.
  local function film(t)
    local T={}
    for n,v in pairs(t) do if type(v)=='table' then T[#T+1]=n T[#T+1]=track(v) end end
    T.also,T.stays,T.sided=t.also,t.stays,t.sided
    return T
  end

  local world,B,C,H,V,K,F=frame(),frame(),frame(),frame(),frame(),frame(),frame()
  -- The places of the paws: relative to their stand on the ground, and relative to the trunk. pawW is the weight of the second one.
  local pawX,pawY,pawZ,pawT,offX,offY,offZ,pawW={},{},{},{},{},{},{},{}
  local flyX,flyY,flyZ,flyOn=0,0,0,false
  -- The paw that scratches, and its place in the circle around the ear.
  local itches,itchX,itchZ=0,0,0
  -- The age of a cloud that the flame left in the air, and of the breath of a sleeper, from 0 to 1.
  local cloud,breath=0,0

  local moves={}

  -- One paw in a step. v is the position in the stride, s the part on the ground, r the reach and h the height of the lift.
  local function pace(v,s,r,h)
    v=v-floor(v)
    if v<s then return r*(1-2*v/s),0,0 end
    local w=(v-s)/(1-s)
    local e=w*w*(3-2*w)
    return r*(-1+2*e),h*sin(pi*w),sin(TAU*w)
  end
  local walks,runs={[0]=0,.5,.25,.75},{[0]=0,.08,.46,.55}

  local function gait(m,p,g)
    local run=min(1,p.run)
    -- A turn on the spot takes the steps of a walk.
    if p.turn~=0 then run=run*max(0,cos(p.turn)) end
    local t,G=p.step,m.g
    local a=TAU*t
    local w,r=g*(1-run),g*run
    -- The walk waddles: the whole body sways over the paws that stand, and the head and the tail sway back.
    q.roll=q.roll+w*.15*sin(a+.5)
    q.y=q.y+w*.55*sin(a+.5)
    q.z=q.z+w*(-.15+.22*cos(2*a-.4))
    q.yaw=q.yaw+w*.1*cos(a+.2)
    q.bend=q.bend+w*.16*cos(a+.2)
    q.tilt=q.tilt-w*.11*sin(a-.2)
    q.look=q.look-w*.1*cos(a+.2)
    q.nod=q.nod+w*.07*cos(2*a-1.4)
    q.ts=q.ts+w*.42*sin(a+1.2)
    q.tu=q.tu+w*.35
    q.ear=q.ear+w*(.1+.22*cos(2*a-2))
    -- The run is the gallop of a puppy: the body folds, and the back paws land in front of the front paws.
    q.hop=q.hop+r*(1.1+1.5*cos(2*a-3.3))
    q.pitch=q.pitch+r*.2*sin(a-1.1)
    q.arch=q.arch+r*(.12+.62*cos(a-.35))
    q.yaw=q.yaw+r*.16 q.look=q.look-r*.14
    q.nod=q.nod-r*.17*sin(a-1.5)
    q.nlift=q.nlift+r*.1
    q.ear=q.ear+r*(-.75+.5*sin(a-2.6))
    q.open=q.open+r*(.55+.15*sin(a-1)) q.rise=q.rise+r*(.3+.35*cos(a-1.9)) q.late=q.late+r*.35*cos(a-2.7)
    q.tu=q.tu+r*(.75+.4*sin(a-2)) q.ts=q.ts+r*.2*sin(a)
    q.jaw=q.jaw+r*.3 q.tongue=q.tongue+r*.6
    local on,round=cos(p.turn),sin(p.turn)
    local sw,sr=abs(round)>.99 and m.round or m.stride[1],m.stride[2]
    for i=0,3 do
      local x1,z1,t1=pace(t-walks[i],.6,sw*.3,1.25*G)
      local s=i<2 and .24 or .22
      local x2,z2,t2=pace(t-runs[i],s,sr*s*.5,2.3*G)
      x2=x2+(i<2 and 1.5 or -.1)*G
      local dx=x1*w+x2*r
      local px,py=pawX[i],pawY[i]
      pawX[i],pawY[i]=px+dx*on-(round~=0 and dx*round*-py/m.tread or 0),py+(round~=0 and -dx*round*px/m.tread or 0)
      if i<2 then pawY[i]=pawY[i]+r*(1-2*i)*.5 end
      pawZ[i]=pawZ[i]+z1*w+z2*r
      pawT[i]=pawT[i]+(t1*w+t2*r)*.8
    end
  end

  local function rest(m,p,calm)
    local t=p.time
    local b=TAU*t
    q.fat=q.fat+calm*(.02+.03*sin(b))
    q.z=q.z+calm*.12*sin(b)
    q.nod=q.nod+calm*.03*sin(b-.7)
    q.look=q.look+calm*.1*sin(b/4)
    q.tilt=q.tilt+calm*.05*sin(b/2+1)
    q.ts=q.ts+calm*(.28*sin(b/2)+.1*sin(b*1.5))
    q.tu=q.tu+calm*.12*sin(b/2+.8)
    q.rise=q.rise+calm*.06*sin(b)
    q.ears=q.ears+calm*.7*(bump(2.36,2.42,2.44,2.5,t)+bump(2.54,2.6,2.62,2.68,t))
    q.shut=q.shut+calm*(bump(1.28,1.34,1.36,1.44,t)+bump(3.2,3.26,3.28,3.35,t)+bump(3.42,3.48,3.5,3.57,t))
  end

  -- Its flight is hard work. The body hangs below wings that are too small, and the paws swim.
  local function flight(m,p,air)
    local a,b=TAU*p.step,TAU*p.time
    local soar,bank=p.glide or 0,p.bank or 0
    local beat=1-soar
    q.pitch=q.pitch+air*((-.62+.34*m.age)*beat+.06*soar+.05*sin(a+.6)*beat)
    q.z=q.z+air*(-1.2+.75*sin(a-.4)*beat+.3*sin(b))
    q.roll=q.roll+air*(.1*sin(b)*beat+.5*bank) q.yaw=q.yaw+air*.07*sin(b*.5)*beat
    q.open=q.open+air q.rise=q.rise+air*((.12+.95*sin(a))*beat-.13*soar) q.late=q.late+air*((.05+.9*sin(a-1.1))*beat-.2*soar)
    q.bw,q.fw=q.bw+air,q.fw+air
    for i=0,3 do
      local v=b*2+((i==1 or i==2) and pi or 0)
      local h=i<2
      offX[i]=offX[i]+air*(1*cos(v)*beat+(h and -2.2 or 2.6)*soar) offZ[i]=offZ[i]+air*(.55*sin(v)*beat+(h and .9 or 1.7)*soar)
    end
    q.nod=q.nod+air*(-.1*beat+.05*sin(a-1)*beat) q.nlift=q.nlift+air*(.1-.3*soar) q.look=q.look-air*(.35*bank)
    q.ear=q.ear+air*(-.35*soar+.35*sin(a-1.8)*beat) q.jaw=q.jaw+air*.28 q.tongue=q.tongue+air*.6
    q.tu=q.tu+air*(-.55*beat+.12*soar+.15*sin(a-2)*beat) q.ts=q.ts+air*(.3*sin(b*1.5)*beat-.35*bank)
  end

  -- The blow of a kitten: the back wiggles, then it jumps ahead and bites.
  local function bite(p,k)
    local w,h,f=p.wind*k,p.hit*k,p.follow*k
    local e=sin(p.wind*TAU*1.6)*w
    q.x,q.go,q.z=q.x-1.5*w+.9*h,q.go+2.3*h+1.3*f,q.z-1*w-.3*h
    q.pitch,q.pivot=q.pitch+.2*w-.08*h,q.pivot+.6*w
    q.bend,q.yaw,q.ts,q.tu=q.bend+.28*e,q.yaw-.12*e,q.ts-.8*e,q.tu+.9*w-.2*h+.5*f
    q.nlift,q.nlong,q.nod=q.nlift-.3*w-.45*h-.2*f,q.nlong-.2*w+.75*h+.1*f,q.nod-.25*w+.12*h
    q.jaw=q.jaw+.95*w+.12*h+.1*f
    q.ear=q.ear+.4*w-1*h-.2*f
    q.open,q.rise=q.open+.3*w+.75*h+.2*f,q.rise+.7*w-.2*h
    -- It shakes what it caught.
    q.look,q.tilt=q.look+.42*f*sin(f*TAU*2.2),q.tilt+.3*f*sin(f*TAU*2.2+1)
    q.fx,q.fz=q.fx+.6*h,q.fz+.5*h
  end

  -- The end of its strength. It sways, sits down and falls to its side. The head, the upper wing and the tail come last.
  local dies=film{
    z={0,0,.12,-.5,.2,.1,.34,-1.2,.5,-1.3,.62,-1.1,1,-1.1},pitch={0,0,.2,-.1,.34,-.45,.5,-.12,.6,0,1,0},pivot={0,1,1,1},
    roll={0,0,.1,.12,.2,-.14,.3,.06,.44,-.35,.6,-1.42,.66,-1.3,.72,-1.38,1,-1.38},loose={.36,0,.6,.8,1,.8},
    nlift={0,0,.12,.25,.3,-.2,.42,.15,.6,-.75,.72,-.95,1,-.95},nod={0,0,.12,-.45,.3,.35,.42,-.1,.62,.2,.72,.1,1,.1},look={0,0,.14,.25,.28,-.25,.5,0,1,0},tilt={0,0,.16,.2,.3,-.25,.5,0,.66,-.2,1,-.2},
    lid={0,0,.12,.5,.24,.3,.4,.7,.58,.95,1,.95},shut={.56,0,.62,1,1,1},brow={0,.3,1,.3},jaw={0,0,.1,.7,.2,.2,.42,.35,.7,.3,1,.12},tongue={.6,0,.75,.7,1,.7},
    ear={0,0,.12,-.4,.4,-.8,1,-1},open={.3,0,.45,.5,.62,.35,.88,0},rise={.3,0,.45,.5,.6,.3,.9,-2},
    tu={0,0,.2,.4,.4,-.2,.72,.9,.9,-.3,1,-.3},ts={0,0,.3,.4,.6,-.3,1,-.45},
    bw={.4,0,.6,1,1,1},fw={.4,0,.6,1,1,1},by={.3,0,.5,.4,.6,0,1,0}}

  -- The egg also calls this, so no smoke of another figure stays.
  local function clear() for i=1,#names do q[names[i]]=0 end side,cloud,breath=1,0,0 end
  local function pose(s,p)
    local m=s.m
    clear()
    for i=0,3 do pawX[i],pawY[i],pawZ[i],pawT[i],offX[i],offY[i],offZ[i],pawW[i]=0,0,0,0,0,0,0,0 end
    flyOn=false
    local fall,air=p.fall,p.air
    local up=1-min(1,fall*5)
    local act,k,u=p.act,p.k*up,p.u
    for i=0,3 do
      local hind,e=i<2,1-i%2*2
      pawX[i],pawY[i]=hind and -m.half-.6*m.g or m.half+.8,e*(m.age*.1+2.4)
    end
    if p.pace>0 and air<1 then gait(m,p,p.pace*(1-air)*up) end
    if air>0 then flight(m,p,air*up) end
    -- A young dragon that sleeps keeps its tail still, and it still does so in the first part of wake.
    local deep=act=='sleep' and k or act=='wake' and k*(1-ease(.2,.42,u)) or 0
    rest(m,p,(1-p.pace)*(1-air)*up*(1-.9*deep))
    local T=act and moves[act]
    if T and k>0 then
      side=T.sided and N[9]<-1e-3 and -1 or 1
      -- A pose that stays has its weight as its progress. The same pose can also come and go in a movement with an end.
      if T.stays then u,k=u<1 and bump(0,.16,.84,1,u) or ease(0,1,k),1 end
      add(T,u,k)
      if T.also then T.also(m,p,u,k) end
    end
    if p.wind+p.hit+p.follow>0 and act~='heavy' then bite(p,(1-k)*up) end
    if fall>0 then side=N[9]>1e-3 and -1 or 1 add(dies,fall,1) end
  end

  local closed={-.5,.42,.72,-.93,.3,.18,-.8,.22,-.35,-.42,.1,-.62}
  local wide={.08,.88,.46,.12,.98,.14,-.55,.82,-.12,-.9,.38,-.3}

  -- The trunk. A pitch around the hips or the shoulders moves its middle.
  local function trunk(m,p)
    local g=m.g
    local px=-m.half*q.pivot
    local cs,sn=cos(q.spin),sin(q.spin)
    local x,y,z=q.x*g+px*(1-cos(q.pitch))+q.go*g,q.y*g,m.z+(q.z+q.hop)*g+px*sin(q.pitch)
    turn(B,world,x*cs-y*sn,x*sn+y*cs,z,q.yaw+q.spin,q.pitch,q.roll)
    turn(C,B,m.half,0,-abs(q.arch)*.3*g,q.bend*.5,q.arch*.5,q.twist*.5)
    turn(H,B,-m.half,0,-.1-abs(q.arch)*.3*g,-q.bend*.5,-q.arch*.5,-q.twist*.5)
    -- The ground presses the round belly flat by one pixel and then pushes the body up.
    local _,_,c=at(C,1.15,0,-.75)
    local low=1+min(C[12]-m.rc,H[12]-m.rh,c-m.rc*.87)
    if low<0 and p.air==0 then B[12],C[12],H[12]=B[12]-low,C[12]-low,H[12]-low end
    set(TRUNK,B) set(CHEST,C) set(HIPS,H)
    Z[TRUNK],Z[CHEST],Z[HIPS]=1+q.fat,1+q.fat*.8,1+q.fat*.6
  end

  -- The neck and the head. The head does not follow the pitch and the roll of the trunk, except with loose.
  local function neck(m,p)
    local ax,ay,az=at(C,1.4,0,m.rc*.5)
    turn(V,world,ax,ay,az,q.yaw+q.spin+q.bend*.5,(q.pitch+q.arch*.5)*q.loose,(q.roll+q.twist*.5)*q.loose)
    local e,w,l=m.up+q.nlift,q.nyaw,1+q.nlong
    local bx,by,bz=at(V,cos(e)*cos(w*.5)*m.nape*l,cos(e)*sin(w*.5)*m.nape*l,sin(e)*m.nape*l)
    local cx,cy,cz=cos(e)*(cos(w*.5)*m.nape+cos(w)*m.neck)*l,cos(e)*(sin(w*.5)*m.nape+sin(w)*m.neck)*l,sin(e)*(m.nape+m.neck)*l
    turn(K,V,cx,cy,cz,w+q.look,q.nod-.05,q.tilt)
    -- No part of the head goes below the ground.
    local _,_,hz=at(K,.6,0,2)
    local low=hz-sqrt((K[7]*m.rx)^2+(K[8]*m.ry)^2+(K[9]*m.rz)^2)
    _,_,hz=at(K,m.snout,0,.2) low=min(low,hz-1.9)
    _,_,hz=at(K,2.5,0,-1.4) low=min(low,hz-1.1)
    -- On its back it lies on its horns.
    for e=-1,1,2 do _,_,hz=at(K,m.hornX,e*m.hornY,m.hornZ) low=min(low,hz-.2) end
    if low<0 and p.air==0 then K[12],bz=K[12]-low,bz-low*.5 end
    set(SKULL,K)
    spot(NAPE,ROOT,bx,by,max(bz,1.6))
  end

  -- Lift a node when the point x,y,z on it lies below the ground.
  local function above(n,x,y,z)
    local o=N+n*12
    local a,b,c=o[0]*x+o[1]*y+o[2]*z+o[3]-N[3],o[4]*x+o[5]*y+o[6]*z+o[7]-N[7],o[8]*x+o[9]*y+o[10]*z+o[11]-N[11]
    local h=.3-(a*N[2]+b*N[6]+c*N[10])/(N[2]*N[2]+N[6]*N[6]+N[10]*N[10])
    if h>0 then o[3],o[7],o[11]=o[3]+N[2]*h,o[7]+N[6]*h,o[11]+N[10]*h end
  end
  -- The parts of the head.
  local function face(m,p)
    joint(JAW,SKULL,0,0,0,0,.04+.62*q.jaw,0)
    spot(CHEEKS,SKULL,1.2,0,.15) Z[CHEEKS]=1+.26*q.puffy
    local out=q.tongue
    joint(TONGUE,JAW,.6,0,.35,.1*sin(TAU*p.time),.12*out,0) stretch(TONGUE,.55+.55*out,1,1) Z[TONGUE]=out>.05 and 1 or 0
    -- A closed eye is a line, and a lid comes down over an open one. A positive brow is a soft face, and a negative one shows effort or pain.
    local shut=q.shut
    for i=0,1 do
      local e=1-2*i
      joint(EYE+i,SKULL,m.eyeX,e*m.eyeY,m.eyeZ,e*.42,-.05,0)
      local open=shut<.6
      local k=1+.22*q.wide
      stretch(EYE+i,1,k,k*(1-.7*shut)) Z[EYE+i]=open and 1 or 0
      spot(PUPIL+i,EYE+i,0,q.gx*.5,q.gz*.5) Z[PUPIL+i]=open and 1-.2*max(0,q.wide-.6) or 0
      joint(SHUT+i,SKULL,m.eyeX,e*m.eyeY,m.eyeZ-.35,e*.42,0,-e*q.brow) Z[SHUT+i]=open and 0 or 1
      joint(LID+i,SKULL,m.eyeX-.1,e*m.eyeY,m.eyeZ+2.1-1.7*min(1,q.lid),e*.42,-.05,-e*q.brow) Z[LID+i]=q.lid>.05 and open and 1 or 0
      local a=q.ear+(i==0 and q.ears or 0)
      joint(EAR+i,SKULL,-1,e*3.5,2.6,-e*(.75+.25*a),-.1+.65*a,e*.25*a)
      if p.air==0 then above(EAR+i,-3.7,e*.4,1.5) end
    end
    -- The flame of the breath. Each part turns to another side.
    local f=q.flame
    if f>.05 then
      local a=p.u*150
      local v,w=.22*sin(a),.3*sin(a*1.4+1)
      f=f*(.6+.4*m.g)
      joint(FLAME,SKULL,m.snout+.8,0,-.7,v,0,0)
      joint(FLAME+1,FLAME,2.4*f,0,0,w-v,.12*sin(a*1.2),0)
      joint(FLAME+2,FLAME+1,1.8*f,0,0,-w*1.3,.15*sin(a*1.7+2),0)
      for i=0,2 do local r=f*(1+.14*sin(a*1.9+i*2)) stretch(FLAME+i,r,r,r) Z[FLAME+i]=r end
    else for i=0,2 do Z[FLAME+i]=0 end end
    -- The piece of shell. A shake of the rules throws it off, and it lands behind the hatchling.
    if p.extra and p.extra>=1 and m.age==0 then
      local f=p.act=='shake' and p.free and p.k>.5 and min(1,max(0,(p.u-.28)/.3)) or 0
      if f>0 then
        local a,b,c=at(K,-1.2,0,5)
        joint(CAP,ROOT,a-9*f,b+7*f,c+(1-c)*f*f+16*f*(1-f),f*2,-f*5,.4*f)
      else
        joint(CAP,SKULL,-1.2,.8,5.5,0,-.3,-.22)
        -- On its back, the ground pushes the shell to the head.
        above(CAP,0,0,2.6)
      end
    else Z[CAP]=0 end
    -- Smoke comes out of the nose and rises. After a sneeze, the cloud stays where the flame was.
    for i=0,1 do
      if cloud>0 then
        local t,g=cloud,.45+.55*m.g
        spot(PUFF+i,ROOT,m.half+m.nape+m.neck+m.snout+3.6*g-i*g,(i*2.6-1.3)*g,(2+i*.7+t*(5.5+1.5*i))*g) Z[PUFF+i]=g*(1.1-.3*i+.3*t)*min(1,(1-t)*2.2)
      else
        -- A sleeper breathes out one puff, and a smaller one follows it.
        local t,g=breath*1.25-i*.25,.7+.3*m.g
        if t>0 and t<1 then
          local a,b,c=at(K,m.snout+1.8+t*3*g,-side*(1+t*6*g),.2)
          spot(PUFF+i,ROOT,a,b,c+t*2*g) Z[PUFF+i]=(.5+.45*t-.15*i)*min(1,t*5)*min(1,(1-t)*3)
        else Z[PUFF+i]=0 end
      end
    end
  end

  -- The legs. A paw stands on the ground or keeps its place at the trunk.
  local function legs(m,p)
    local g,yaw=m.g,q.yaw+q.spin
    local cs,sn=cos(q.spin),sin(q.spin)
    for i=0,3 do
      local hind,e=i<2,1-i%2*2
      local Q=hind and H or C
      local hx,hy,hz=at(Q,hind and -.4 or .5,e*(hind and 2 or 1.7+.2*m.age),-.9)
      local x,y=pawX[i]+(hind and q.bx or q.fx)*g+q.go*g,pawY[i]+e*(hind and q.by or q.fy)*g
      x,y=x*cs-y*sn,x*sn+y*cs
      local z=m.foot+pawZ[i]+(hind and q.bz or q.fz)*g+q.hop*g
      local w=min(1,pawW[i]+(hind and q.bw or q.fw))
      local tip=pawT[i]+min(.7,.25*q.hop)
      local gx,gy,gz=cos(yaw+e*.12)*cos(tip),sin(yaw+e*.12)*cos(tip),-sin(tip)
      local ux,uy,uz=0,0,1
      if w>0 then
        local a,b,c=at(Q,(hind and -.6 or 1.2)*g+offX[i]*g,e*2.1+offY[i]*g*e,-m.leg0*.72+offZ[i]*g)
        x,y,z=x+(a-x)*w,y+(b-y)*w,z+(c-z)*w
        -- The toes of a paw in the air hang down.
        gx,gy,gz=gx+(Q[1]*.8-Q[3]*.6-gx)*w,gy+(Q[4]*.8-Q[6]*.6-gy)*w,gz+(Q[7]*.8-Q[9]*.6-gz)*w
        ux,uy,uz=ux+(Q[3]-ux)*w,uy+(Q[6]-uy)*w,uz+(Q[9]-uz)*w
      end
      local most=w>0 and 2 or 1.4
      if q.itch>0 and i==itches then
        -- The paw goes to the ear, and its toes point along the head.
        local a,b,c=at(K,-.5+itchX,e*(m.ry+.55),1.5+itchZ)
        w,most=q.itch,2.2
        x,y,z=x+(a-x)*w,y+(b-y)*w,z+(c-z)*w
        gx,gy,gz=gx+(K[3]*.9+K[1]*.4-gx)*w,gy+(K[6]*.9+K[4]*.4-gy)*w,gz+(K[9]*.9+K[7]*.4-gz)*w
        ux,uy,uz=ux+(K[2]*e-ux)*w,uy+(K[5]*e-uy)*w,uz+(K[8]*e-uz)*w
      end
      -- A paw that points to the ground stands on its toes.
      if p.air==0 then z=max(z,m.foot-.3-.6*gz+sqrt((m.toe*gz)^2+.09)) end
      local a=m.thigh
      local dx,dy,dz=x-hx,y-hy,z+.3-hz
      local l=sqrt(dx*dx+dy*dy+dz*dz)
      most=most*(a+m.shank)
      if l>most then local k=most/l dx,dy,dz=dx*k,dy*k,dz*k x,y,z,l=hx+dx,hy+dy,hz+dz-.3,most end
      local h=sqrt(max(0,a*a-l*l*.25))
      -- The knee of a back leg points ahead and an elbow points back. Both also point to the outside.
      local sgn=hind and 1 or -1
      local ox,oy,oz=Q[1]*sgn+Q[2]*e*.35,Q[4]*sgn+Q[5]*e*.35,Q[7]*sgn+Q[8]*e*.35
      local dot=(ox*dx+oy*dy+oz*dz)/(l*l+1e-6)
      ox,oy,oz=ox-dot*dx,oy-dot*dy,oz-dot*dz
      local k=h/sqrt(ox*ox+oy*oy+oz*oz+1e-6)
      spot(THIGH+i,ROOT,hx,hy,hz)
      spot(KNEE+i,ROOT,hx+dx*.5+ox*k,hy+dy*.5+oy*k,max(1,hz+dz*.5+oz*k))
      basis(F,gx,gy,gz,ux,uy,uz,x,y,z) set(PAW+i,F)
    end
  end

  -- The tail. No link goes below the ground.
  local function tail(m,p)
    local x,y,z=at(H,-m.rh*.75,0,.2)
    spot(TAIL,ROOT,x,y,z)
    local v=q.yaw+q.spin-q.bend*.5
    local floorz=p.air>0 and -99 or 0
    for i=1,5 do
      local e=(i==1 and -.25 or i==2 and -.35 or i==3 and -.1 or i==4 and .25 or .5)+q.tu*(.5+.12*i)
      local w=v-q.ts*(.35+.17*i)-q.tc*(.3+.34*i)
      local l=m.tail
      local up=max(sin(e)*l,floorz+m.tr[i+1]*.8-z)
      local c=sqrt(max(.05,l*l-up*up))
      x,y,z=x-cos(w)*c,y-sin(w)*c,z+up
      -- The end of the tail lies flat on the ground and not in it.
      local a=math.atan2(up,c)
      if i==5 and floorz==0 and z<m.leaf then a=max(a,math.asin((.4-z)/m.leaf)) end
      joint(TAIL+i,ROOT,x,y,z,w,a,i==5 and .45 or 0)
    end
  end

  local function wings(m,p)
    local open=max(0,min(1,q.open))
    -- An open wing is thin when the figure looks at the camera. So the sail then hangs down in front of the player, and in a glide its end rises.
    local a,b=N[8]*cos(q.spin)+N[9]*sin(q.spin),N[9]*cos(q.spin)-N[8]*sin(q.spin)
    local front=ease(-.1,.8,a/sqrt(a*a+b*b+1e-9))
    local sail=front*open*(1-min(1,q.loose))*(1.15-1.8*(p.air*(p.glide or 0))+q.pitch+q.arch*.5)
    local cf,sf=cos(sail),sin(sail)
    for i=0,1 do
      local n,e=WING+i*8,1-2*i
      local x,y,z=at(C,-.8,e*1.9,m.rc*.62)
      spot(n,ROOT,x,y,z)
      local ex,ey,ez=x,y,z
      for j=0,3 do
        local a,b,c=closed[j*3+1]+(wide[j*3+1]-closed[j*3+1])*open,closed[j*3+2]+(wide[j*3+2]-closed[j*3+2])*open,closed[j*3+3]+(wide[j*3+3]-closed[j*3+3])*open
        if j>0 then a,c=a*cf-c*sf,a*sf+c*cf end
        local r=j==0 and q.rise or q.late+q.rise*.6
        local cr,sr=cos(r),sin(r)
        b,c=b*cr-c*sr,b*sr+c*cr
        local l=(j==0 and m.arm or m.tip*(1-.07*j))/sqrt(a*a+b*b+c*c)
        a,b,c=a*l,b*l*e,c*l
        x,y,z=ex+C[1]*a+C[2]*b+C[3]*c,ey+C[4]*a+C[5]*b+C[6]*c,ez+C[7]*a+C[8]*b+C[9]*c
        if p.air==0 then z=max(.3,z) end
        spot(n+1+j,ROOT,x,y,z)
        if j==0 then ex,ey,ez=x,y,z end
      end
    end
  end

  local function move(s,p)
    local m=s.m
    -- A simple pose has no numbers for the air, for a turn and for a movement.
    p.air,p.turn,p.hop,p.u,p.k=p.air or 0,p.turn or 0,p.hop or 0,p.u or 0,p.k or 0
    pose(s,p)
    trunk(m,p) neck(m,p) face(m,p) legs(m,p) tail(m,p) wings(m,p)
    if flyOn then spot(FLY,ROOT,flyX,flyY,flyZ) else Z[FLY]=0 end
    if q.food>0 then joint(FOOD,ROOT,m.half+m.nape+m.neck+4.2+m.snout*.55,0,.9,.5,0,0) Z[FOOD]=q.food else Z[FOOD]=0 end
  end

  -- Movements ---------------------------------------------------------------------
  -- Small quick steps on the spot, n of them in one movement.
  local function shuffle(u,n,k)
    for i=0,3 do pawZ[i]=pawZ[i]+1.1*k*max(0,sin(TAU*(u*n+walks[i]))) end
    q.roll=q.roll+.09*k*sin(TAU*u*n)
  end
  -- Paws in the air that swim.
  local function paddle(a,k)
    for i=0,3 do
      local v=a+walks[i]*TAU
      offX[i],offZ[i]=offX[i]+1.1*k*cos(v),offZ[i]+.6*k*sin(v)
    end
  end
  local function flap(a,k) q.rise,q.late=q.rise+k*.75*sin(a),q.late+k*.7*sin(a-1.1) end

  -- A noise. The ears go up, and the head turns to it and leans to one side, then to the other one.
  moves.look=film{sided=true,
    look={0,0,.05,0,.12,.8,.4,.8,.48,-.5,.8,-.5,.92,0},
    tilt={0,0,.17,0,.25,.45,.4,.45,.48,-.1,.55,-.45,.8,-.45,.92,0},
    ear={0,0,.05,.9,.85,.9,1,0},nlift={0,0,.08,.25,.85,.25,1,0},nlong={0,0,.08,.25,.85,.2,1,0},
    yaw={0,0,.05,0,.14,.18,.4,.18,.5,-.18,.8,-.18,.92,0},shut={.3,0,.33,1,.35,1,.38,0,.66,0,.69,1,.71,1,.74,0},
    ts={0,0,.1,-.5,.4,-.5,.5,.5,.8,.5,1,0}}

  -- A fly. The eyes follow it, the back wiggles, and then it jumps.
  local fly={x=track{0,15,.12,10,.24,9,.36,10.5,.5,10,.6,9.4},y=track{0,-11,.12,-4,.24,4.5,.36,-2.5,.5,.8,.6,0},z=track{0,13,.12,12,.24,14.5,.36,12.5,.5,14,.6,15}}
  moves.leap=film{
    look={0,0,.05,-.55,.12,-.35,.24,.5,.36,-.25,.5,.08,.56,0,1,0},nod={0,0,.06,-.3,.5,-.42,.58,-.75,.62,-.1,.7,.25,.78,0,1,0},
    ear={0,0,.05,1,.5,1,.6,-.6,.72,.3,.95,.3,1,0},
    z={0,0,.16,0,.3,-1.2,.48,-1.2,.52,-1.7,.56,.2,.64,0,.7,-1.5,.77,0,1,0},pitch={.16,0,.3,.17,.5,.2,.57,-.55,.64,-.1,.7,.22,.78,0},
    go={0,0,.53,0,.63,3.2,.8,3.2,.97,0},hop={.53,0,.585,4.6,.6,4.8,.69,0},
    fw={.53,0,.56,1,.64,1,.69,0},bw={.545,0,.58,.9,.65,.7,.7,0},
    jaw={.4,0,.5,.12,.57,1,.6,1,.612,0,.74,0,.765,.3,.79,0,.815,.3,.84,0,.865,.25,.89,0},
    shut={.71,0,.73,1,.92,1,.94,0},brow={.71,.4,.94,.4},tu={.2,0,.3,.8,.5,.9,.58,-.3,.72,.5,.95,.4,1,0},
    open={.48,0,.55,1,.62,1,.72,0},rise={.48,0,.53,.9,.58,-.7,.63,.3,.72,0},puffy={.7,0,.74,.5,.9,.5,.94,0},
    also=function(m,p,u,k)
      local w=bump(.3,.34,.48,.51,u)*k
      q.bend=q.bend+.3*w*sin(u*TAU*19) q.ts=q.ts-.8*w*sin(u*TAU*19) q.yaw=q.yaw-.1*w*sin(u*TAU*19)
      if u<.605 then
        flyOn=true
        flyX,flyY,flyZ=read(fly.x,u)*(1+.28*m.age)+.4*sin(u*190),read(fly.y,u)+.5*sin(u*230),read(fly.z,u)*(1+.55*m.age)+.5*sin(u*170)
      end
      -- A jump of the rules takes the place of its own one.
      local a=1-min(1,p.hop*4)
      q.hop,q.go=q.hop*a,q.go*a
      a=bump(.54,.57,.62,.66,u)*k
      for i=2,3 do offX[i],offZ[i]=offX[i]+1.6*a,offZ[i]+1.8*a end
      for i=0,1 do offX[i]=offX[i]-1.6*a end
      shuffle(u,22,bump(.8,.83,.94,.97,u)*k)
    end}

  -- It sees its own tail, runs after it, and becomes dizzy.
  moves.play=film{
    nyaw={0,0,.05,.7,.13,.75,.2,.8,.6,.8,.68,0},look={0,0,.05,.6,.13,.7,.6,.6,.68,0},nod={0,0,.06,.1,.6,.12,.68,0},
    ear={0,0,.05,1,.6,.7,.67,-.5,.9,-.5,.97,0},
    bend={0,0,.12,.3,.2,.95,.6,.95,.68,0},ts={.06,0,.2,.75,.6,.8,.68,0},tc={.12,0,.2,.4,.6,.4,.68,0},tu={0,0,.1,.5,.6,.5,.7,0},
    spin={.17,0,.26,1.6,.58,11.8,.645,12.95,.69,TAU*2,1,TAU*2},
    z={.12,0,.18,-.7,.58,-.5,.66,-.9,.8,-.5,.92,0},hop={.2,0,.24,.5,.3,.3,.36,.6,.42,.3,.48,.6,.54,.3,.6,0},
    jaw={.2,0,.27,.8,.31,.1,.36,.8,.4,.1,.45,.8,.49,.1,.54,.8,.58,.1,.64,.3,.86,.3,.92,0},
    lid={.64,0,.68,.45,.88,.45,.94,0},tongue={.64,0,.68,.8,.86,.8,.9,0},by={.64,0,.68,.7,.88,.7,.95,0},fy={.64,0,.68,.8,.88,.8,.95,0},
    also=function(m,p,u,k)
      shuffle(u,18,bump(.17,.22,.6,.66,u)*k*1.6)
      local w=bump(.64,.7,.84,.93,u)*k
      local a=u*TAU*7
      q.roll=q.roll+.16*w*sin(a) q.x=q.x+.5*w*cos(a) q.y=q.y+.6*w*sin(a)
      q.tilt,q.nod=q.tilt+.42*w*sin(a-.9),q.nod+.2*w*cos(a-.9)
      q.gx,q.gz=q.gx+1.1*w*sin(a*1.5),q.gz+1.1*w*cos(a*1.5)
      -- The end of the tail twitches and calls the eyes.
      q.ts=q.ts+.35*bump(0,.03,.1,.14,u)*sin(u*TAU*24)*k
    end}

  -- It falls on its back, shows its belly and rubs its back on the ground.
  moves.roll=film{
    roll={0,0,.05,-.1,.12,1.2,.2,pi+.25,.25,pi,.78,pi,.83,pi+.2,.9,.7,.95,-.08,1,0},loose={0,0,.05,1,.93,1,1,0},
    y={.05,0,.2,-4,.8,-4,.93,0},z={0,0,.06,-.8,.12,-.7,.2,-1.1,.8,-1.1,.88,-.5,.94,-.8,1,0},
    bw={.05,0,.1,1,.88,1,.93,0},fw={.05,0,.1,1,.88,1,.93,0},
    nlift={.06,0,.2,-.95,.8,-.95,.92,0},nod={.06,0,.2,-.15,.8,-.15,.92,0},
    jaw={.2,0,.26,.5,.76,.5,.82,0},tongue={.2,0,.26,1,.76,1,.82,0},ear={0,0,.05,.6,.2,-.4,.8,-.4,.95,.5,1,0},
    shut={.27,0,.29,1,.5,1,.52,0,.6,0,.62,1,.78,1,.8,0},brow={.27,.35,.8,.35},open={.1,0,.22,.75,.78,.75,.9,0},
    tu={.1,0,.25,.4,.75,.4,.9,0},
    also=function(m,p,u,k)
      local w=bump(.24,.32,.72,.8,u)*k
      local a=u*TAU*7
      q.roll,q.bend=q.roll+.32*w*sin(a),q.bend+.55*w*cos(a)
      q.look=q.look-.25*w*sin(a) q.ts=q.ts+.8*w*sin(a*1.5) q.yaw=q.yaw+.14*w*cos(a)
      paddle(a*2,w)
      -- The paws stretch into the air, and the back paws lie open.
      w=bump(.14,.22,.78,.88,u)*k
      for i=0,3 do local h=i<2 offY[i],offZ[i],offX[i]=(h and 1.5 or .5)*w,offZ[i]-(h and 1.5 or 1.3)*w,offX[i]+(h and -.6 or .4)*w end
    end}

  -- The nose itches. A small flame comes out, throws it on its bottom, and it is afraid of itself.
  moves.sneeze=film{sided=true,
    nod={0,0,.07,-.22,.11,-.1,.17,-.4,.21,-.26,.31,-.72,.34,-.72,.372,.6,.42,.35,.5,-.1,.84,.05,1,0},
    nlift={0,0,.07,.1,.17,.2,.31,.4,.34,.4,.372,-.5,.45,-.2,.52,.1,.85,.1,1,0},nlong={0,0,.31,.3,.36,.4,.42,-.1,.52,0},
    x={0,0,.31,-1,.35,-1,.372,1.2,.41,0},z={0,0,.07,.2,.11,.1,.17,.45,.21,.25,.31,.95,.34,.95,.37,-.7,.42,.3,.48,-1.25,.82,-1.25,.92,0},
    go={.36,0,.47,-2.8,.86,-2.8,.98,0},hop={.375,0,.42,1.8,.47,0},
    pitch={.3,0,.34,-.16,.372,.22,.42,-.3,.48,-.72,.82,-.62,.92,0},pivot={.4,0,.43,1,.9,1,.95,0},
    bx={.42,0,.48,2.1,.82,2.1,.92,0},by={.42,0,.48,.7,.82,.7,.92,0},fx={.42,0,.48,-.6,.82,-.6,.92,0},
    jaw={0,0,.07,.2,.11,.1,.17,.4,.21,.25,.31,.75,.34,.75,.365,1,.43,.7,.5,.15,.8,.1,.9,0},
    lid={0,0,.07,.4,.11,.2,.17,.6,.21,.4,.25,.8,.3,.8,.36,0},shut={.26,0,.29,1,.43,1,.45,0,.64,0,.65,1,.67,1,.68,0},
    wide={.44,0,.46,1.2,.62,1.2,.82,.6,.92,0},ear={0,0,.17,-.3,.31,-.9,.42,-1.2,.62,-1.2,.72,.9,.88,.9,1,0},
    look={.5,0,.54,.95,.61,.95,.64,-.8,.71,-.8,.76,0},tilt={.72,0,.78,.3,.85,.3,.92,0},
    ts={.42,0,.5,1,.72,1,.85,0},tu={0,0,.3,.7,.36,1.5,.46,-.2,.8,0},
    open={.33,0,.37,.9,.44,.6,.52,.1,.8,0},rise={.33,0,.37,.8,.45,.2,.55,0},
    flame={.358,0,.368,.7,.39,1.15,.42,.9,.455,0},
    also=function(m,p,u,k)
      if k>.5 then cloud=max(0,min(.999,(u-.42)/.3))%.999 end
      shuffle(u,20,bump(.88,.9,.96,.98,u)*k)
    end}

  -- It sits up and looks at the hero. The front paws ask.
  moves.beg=film{stays=true,
    pitch={0,0,1,-1.12},pivot={0,1,1,1},z={0,0,1,-1.05},bx={0,0,1,1.9},by={0,0,1,.75},fw={0,0,.35,.3,1,1},
    nod={0,0,1,-.3},nlong={0,0,1,.12},ear={0,0,1,.85},wide={0,0,1,.7},tu={0,0,1,-.1},open={0,0,1,.12},x={0,0,1,-.8},
    also=function(m,p,w)
      local b=TAU*p.time
      for i=2,3 do local e=5-2*i offX[i],offY[i],offZ[i]=(-1.1+.35*sin(b*2+i*pi))*w,-.55*w,(.35+.5*sin(b*2+i*pi))*w end
      q.tilt=q.tilt+.34*w*(bump(.4,.6,1.5,1.7,p.time)-bump(2.3,2.5,3.4,3.6,p.time))
      q.ts=q.ts+.65*w*sin(b*2) q.rise=q.rise+.2*w*sin(b*2)
    end}

  moves.sit=film{stays=true,
    pitch={0,0,1,-.62},pivot={0,1,1,1},z={0,0,1,-1.15},bx={0,0,1,1.7},by={0,0,1,.55},fx={0,0,1,-1},fy={0,0,1,-.35},
    ts={0,0,1,.75},tc={0,0,1,.55},tu={0,0,1,-.55},ear={0,0,1,.3},x={0,0,1,-.4},
    also=function(m,p,w)
      local b=TAU*p.time
      q.look=q.look+w*(.5*bump(.5,.62,1.7,1.82,p.time)-.45*bump(2.2,2.32,3.2,3.32,p.time))
      q.tilt=q.tilt+w*.22*bump(2.4,2.55,3.1,3.25,p.time)
      q.tc=q.tc+w*.14*sin(b*1.5)
    end}

  -- It turns until the player sees its face, lies down in a ring, and the end of the tail covers the nose.
  moves.sleep=film{stays=true,sided=true,
    z={0,0,.5,-1.45,1,-1.45},bend={0,0,.25,.3,1,1.25},nyaw={0,0,.3,.2,1,1.05},look={0,0,.3,.1,1,.85},nlift={0,0,.4,-.2,1,-1.25},nod={0,0,.5,.1,1,-.12},tilt={0,0,1,.04},
    ts={0,0,1,-.1},tc={0,0,.3,.15,1,.7},tu={0,0,1,.24},lid={0,0,.4,.5,.75,.95},shut={.74,0,.8,1},brow={0,.3,1,.3},ear={0,0,1,-.7},
    bx={0,0,1,.9},by={0,0,1,.3},fx={0,0,1,.4},fy={0,0,1,-.2},roll={0,0,1,-.1},
    rise={0,0,1,-2.1},late={0,0,1,-.2},
    also=function(m,p,w)
      local a=abs(math.atan2(-N[0],N[1]))
      q.spin=q.spin+side*(a-2.25)*ease(0,.8,w)
      for i=0,3 do pawZ[i]=pawZ[i]+m.g*max(0,sin(TAU*(w*2.5+walks[i])))*bump(0,.1,.6,.8,w) end
      local b=TAU*p.time/2
      q.fat,q.z=q.fat+w*.055*sin(b),q.z+w*.15*sin(b)
      q.ears=q.ears+w*.8*bump(2.3,2.36,2.4,2.46,p.time)
      breath=w>.9 and max(0,p.time%2-1) or 0
    end}

  -- One eye opens, then the head comes up for a yawn. The body stretches to the front, then the back legs stretch.
  moves.wake=film{sided=true,
    lid={0,.95,.07,.95,.1,.5,.16,.5,.19,.95,.24,.95,.28,.45,.34,.6,.4,.3,.62,.2,.7,0},shut={0,1,.07,1,.08,.3,.17,.3,.18,1,.25,1,.26,0,.4,0,.42,1,.54,1,.56,0,.63,0,.64,1,.74,1,.76,0},brow={0,.3,.74,.3,.8,0},
    nlift={.24,0,.36,.3,.5,.45,.56,-.2,.62,.2,.74,.15,.8,0},nod={.24,0,.34,.1,.44,-.62,.5,-.62,.56,.1,.62,-.35,.72,-.3,.8,0},
    jaw={.38,0,.45,1,.51,1,.55,0},tongue={.42,0,.46,.9,.51,.9,.55,0},
    x={.52,0,.6,-1.6,.7,-1.6,.76,.9,.84,.9,.92,0},z={.5,0,.6,-.3,.7,-.3,.78,.1,1,0},pitch={.5,0,.6,.42,.7,.42,.77,-.05,.84,-.05,.92,0},fx={.5,0,.6,1.7,.7,1.7,.78,0},fz={.5,0,.6,0},
    bx={.76,0,.8,-1.6,.85,-1.6,.92,0},tu={.3,0,.6,1.3,.7,1.3,.8,.3,1,0},
    open={.5,0,.6,.85,.71,.85,.8,0},rise={.5,0,.6,.75,.71,.75,.8,0},late={.5,0,.6,.5,.71,.5,.8,0},ear={.24,0,.34,.3,.45,-.7,.54,-.3,.62,.4,.75,.4,.86,.8,1,0},
    also=function(m,p,u,k)
      local w=(1-ease(.2,.42,u))*k
      if w>0 then add(moves.sleep,w,1) moves.sleep.also(m,p,w) end
      local a=bump(.57,.61,.68,.72,u)*k
      q.late=q.late+.16*a*sin(u*190) q.tu=q.tu+.12*a*sin(u*160)
      a=bump(.84,.87,.93,.97,u)*k
      q.tilt=q.tilt+.4*a*sin(u*TAU*18) q.ear=q.ear-.6*a*cos(u*TAU*18)
    end}

  -- It wants to fly. It takes a run, comes off the ground, hangs in the air for a moment, and lands on its nose.
  moves.flutter=film{
    nod={0,0,.05,-.45,.12,-.4,.17,0,.4,-.3,.56,-.45,.6,.15,.7,-.25,.78,-.1,.9,0},ear={0,0,.05,1,.3,.6,.58,.9,.61,-1,.72,-1,.86,-.4,.95,.4,1,0},
    go={.04,0,.14,-3.6,.18,-3.7,.36,.4,.56,2.2,.7,3,.86,3,.98,0},
    z={.12,0,.17,-1,.21,.2,.25,-.7,.29,.2,.33,-.8,.36,0,.7,0,.76,-1.7,.87,-1.7,.94,0},
    hop={.19,0,.23,1.2,.26,.05,.31,2,.345,.1,.44,5.4,.5,4.8,.57,7,.605,6.9,.68,0},
    pitch={.12,0,.17,.12,.21,-.25,.34,-.2,.4,-.5,.56,-.55,.62,.35,.68,1.12,.74,1.05,.79,.05,.86,0},loose={.58,0,.66,.75,.74,.75,.8,0},
    bw={.35,0,.4,1,.74,1,.79,0},fw={.35,0,.4,1,.66,1,.71,0},fx={.66,0,.7,1.2,.88,1.2,.94,0},fy={.68,0,.74,1,.87,1,.94,0},by={.74,0,.79,1.1,.87,1.1,.94,0},
    open={.1,0,.17,1,.59,1,.62,.75,.7,.5,.8,.3,.9,0},wide={.4,0,.46,.6,.57,.6,.6,1.3,.68,1.3,.7,0},shut={.685,0,.695,1,.76,1,.77,0,.9,0,.91,1,.925,1,.93,0},
    jaw={.38,0,.44,.55,.57,.55,.6,.1,.65,.7,.69,0},tongue={.4,0,.46,.8,.56,.8,.6,0},lid={.76,0,.78,.5,.88,.45,.91,0},
    tu={.1,0,.2,.6,.4,-.3,.6,-.2,.69,.7,.75,.6,.8,0},ts={.6,0,.7,.4,.8,0},look={.92,0,.95,.35,.98,-.2,1,0},
    also=function(m,p,u,k)
      -- The beats become faster, and then the wings give up.
      local w=bump(.15,.18,.585,.61,u)*k
      flap(u*TAU*(15+6*u),w*1.2)
      local h=bump(.61,.63,.64,.66,u)*k q.rise,q.late=q.rise+.9*h,q.late+1*h
      paddle(u*TAU*11,bump(.38,.42,.6,.66,u)*k)
      shuffle(u,26,(bump(.03,.05,.13,.15,u)+1.3*bump(.17,.19,.34,.37,u)+bump(.87,.89,.96,.98,u))*k)
      w=bump(.38,.44,.55,.6,u)*k
      q.roll,q.yaw=q.roll+.16*w*sin(u*TAU*8),q.yaw+.14*w*sin(u*TAU*5)
      w=bump(.77,.79,.85,.9,u)*k
      q.tilt,q.gx,q.gz=q.tilt+.3*w*sin(u*TAU*12),q.gx+w*sin(u*TAU*12),q.gz+w*cos(u*TAU*12)
      for i=0,1 do local a=bump(.67,.69,.74,.78,u)*k offZ[i]=offZ[i]-1.1*a+.7*a*sin(u*150+i*2) end
    end}

  -- A squeak with the whole body. It stands on its toes, and two small jumps come out too.
  moves.roar=film{
    z={0,0,.13,-1.1,.2,-1.2,.27,.1,.7,.1,.8,-.3,.9,0},pitch={0,0,.15,.1,.27,-.5,.7,-.5,.82,.05,.9,0},pivot={0,0,.2,0,.26,1,.75,1,.85,0},fx={.2,0,.27,-.5,.7,-.5,.8,0},
    nlift={0,0,.17,-.2,.27,.45,.7,.45,.82,0},nlong={0,0,.17,-.15,.27,.45,.7,.45,.82,0},nod={0,0,.17,.3,.27,-.58,.7,-.58,.82,-.12,.93,-.12,1,0},
    jaw={.19,0,.26,1,.68,1,.74,0},tongue={.2,0,.27,.8,.68,.8,.73,0},shut={.05,0,.09,1,.72,1,.74,0,.84,0,.86,1,.95,1,.97,0},brow={0,-.4,.5,-.4,.8,.4,1,.4},
    ear={0,0,.15,-.9,.27,-.7,.7,-.7,.8,.7,.95,.5,1,0},open={0,0,.17,.1,.27,1,.7,.95,.82,0},rise={.19,0,.27,.75,.7,.65,.82,0},late={.19,0,.27,.6,.7,.5,.82,0},
    tu={0,0,.17,-.2,.27,1.6,.7,1.5,.82,0},hop={.33,0,.37,1.5,.42,0,.47,0,.51,1.5,.56,0},fat={0,0,.18,.14,.3,-.04,.7,-.06,.82,0},
    also=function(m,p,u,k)
      -- The front legs of the older one are too long for the full rise of the chest.
      q.pitch=q.pitch*(1-.55*m.age)
      local w=bump(.24,.28,.68,.74,u)*k
      q.roll,q.late,q.ts=q.roll+.05*w*sin(u*130),q.late+.15*w*sin(u*150),q.ts+.3*w*sin(u*110)
      q.tilt=q.tilt+.07*w*sin(u*120+1)
    end}

  -- A deep breath, then a small cone of fire. The breath pushes it back, and it is surprised by its own strength.
  moves.heavy=film{also=function(m,p,u,k)
      local w,h,f=p.wind*k,p.hit*k,p.follow*k
      if w+h+f==0 and p.free then
        -- The rules gave no moment for the blow, so the breath comes in the middle.
        w,h,f=bump(0,.38,.44,.5,u)*k,bump(.44,.5,.6,.72,u)*k,bump(.6,.72,.85,1,u)*k
      end
      local e=min(1,h+f)
      q.fat,q.puffy=q.fat+.24*w-.05*h,q.puffy+w
      q.x,q.z,q.go=q.x-1.4*w+1*h,q.z+.7*w-.5*e,q.go-1.9*f-.6*h
      q.pitch=q.pitch-.2*w-.12*h-.05*f
      q.nlift,q.nlong,q.nod=q.nlift+.3*w-.45*e,q.nlong+.25*w+.25*e,q.nod-.42*w+.06*e
      q.jaw=q.jaw+.1*w+1*h+.75*f
      q.lid,q.wide=q.lid+.5*w,q.wide+.9*f
      q.ear=q.ear-.5*w-1.1*e
      q.open,q.rise,q.late=q.open+.4*w+.9*e,q.rise+.7*w+.1*e,q.late+.6*w+.2*e
      q.tu,q.ts=q.tu+.5*w+1.2*e,q.ts+.25*e*sin(u*90)
      q.fx,q.by=q.fx+.9*e,q.by+.4*e
      q.flame=q.flame+(h>0 and 1.35*h or 0)+1.1*max(0,f-.35)
      q.tilt=q.tilt+.05*h*sin(u*200)
    end}

  moves.flinch=film{also=function(m,p,u,k)
      q.x,q.z,q.pitch=q.x-1.9*k,q.z-.9*k,q.pitch-.16*k
      q.nlift,q.nod,q.look,q.tilt=q.nlift-.35*k,q.nod+.2*k,q.look+.45*k,q.tilt-.3*k
      q.shut,q.brow,q.ear=q.shut+(k>.35 and 1 or 0),q.brow-.45*k,q.ear-1.3*k
      q.jaw,q.tu,q.ts,q.open,q.rise=q.jaw+.35*k,q.tu-.5*k,q.ts+.6*k,q.open+.45*k,q.rise+.5*k
    end}

  -- Three jumps for joy. The second one turns once around.
  moves.cheer=film{
    z={0,0,.08,-1.2,.13,.3,.22,.2,.29,-1.3,.35,.4,.48,.2,.56,-1.3,.62,.3,.72,.2,.78,-1,.86,0},hop={.09,0,.17,4,.27,0,.31,0,.42,6,.54,0,.58,0,.66,4.2,.76,0},
    spin={.33,0,.52,TAU,1,TAU},pitch={0,0,.08,.1,.15,-.3,.24,.05,.32,.1,.42,-.35,.52,.05,.58,.1,.66,-.3,.76,.08,.84,0},
    nod={0,0,.1,.1,.17,-.35,.28,0,.42,-.4,.55,0,.66,-.35,.78,0,.85,-.2,.96,-.2,1,0},tilt={.05,0,.17,.25,.28,0,.6,0,.66,-.25,.78,0},
    jaw={0,0,.1,.6,.8,.6,.88,.35,.96,.35,1,0},tongue={.05,0,.12,.8,.94,.8,.98,0},shut={.1,0,.12,1,.27,1,.29,0,.56,0,.58,1,.96,1,.98,0},brow={0,.4,1,.4},
    ear={0,0,.08,-.5,.17,1,.27,-.6,.42,1,.55,-.6,.66,1,.77,-.4,.86,.7,1,0},open={0,0,.08,.6,.14,1,.76,1,.86,0},tu={0,0,.1,1,.9,1,1,0},
    fw={.1,0,.14,.8,.22,.8,.26,0,.34,0,.38,.8,.48,.8,.53,0,.6,0,.63,.8,.71,.8,.75,0},bw={.11,0,.16,.5,.22,.5,.26,0,.35,0,.39,.6,.48,.6,.53,0,.61,0,.65,.5,.7,.5,.75,0},
    also=function(m,p,u,k)
      flap(u*TAU*13,bump(.08,.12,.74,.8,u)*k)
      q.ts=q.ts+.7*bump(.05,.1,.92,1,u)*k*sin(u*TAU*8)
    end}

  -- It sits down and scratches its ear with a back paw. The paw stops in the air, because it forgot what it did.
  moves.scratch=film{sided=true,
    pitch={0,0,.13,-.6,.84,-.6,.95,0},pivot={0,1,.95,1},z={0,0,.13,-1.15,.84,-1.15,.95,0},x={0,0,.13,-.3,.84,-.3,.95,0},
    fx={0,0,.13,-1,.84,-1,.95,0},fy={0,0,.13,.1,.84,.1,.95,0},yaw={0,0,.14,-.2,.84,-.2,.95,0},bend={.05,0,.16,.36,.66,.36,.72,.2,.84,.2,.94,0},roll={.05,0,.16,.14,.66,.14,.84,.08,.94,0},
    tilt={.05,0,.17,-.62,.66,-.62,.7,0,.84,0},nyaw={.05,0,.17,.15,.66,.15,.7,0},look={.05,0,.17,-.12,.66,-.12,.7,-.1,.76,.35,.84,.3,.92,0},nod={.05,0,.17,-.18,.66,-.18,.7,-.12,.84,-.1,.94,0},nlift={.05,0,.17,-.25,.66,-.25,.72,.1,.9,0},
    shut={.17,0,.19,1,.665,1,.675,0,.77,0,.78,1,.8,1,.81,0},brow={0,.35,1,.35},wide={.66,0,.69,.8,.82,.8,.9,0},jaw={.15,0,.2,.35,.64,.35,.68,0},tongue={.17,0,.2,.8,.64,.8,.68,0},
    ear={.05,0,.18,-.3,.66,-.3,.7,1,.86,.9,1,0},ts={0,0,.13,-.5,.9,-.4,1,0},tu={.1,0,.2,.2,.66,.2,.8,0},
    bx={0,0,.13,1.5,.84,1.5,.95,0},by={0,0,.13,.5,.84,.5,.95,0},
    also=function(m,p,u,k)
      -- The back paw at the side of the camera goes to the ear.
      local w=bump(.13,.18,.8,.87,u)*k
      local a=bump(.18,.21,.64,.67,u)
      itches,q.itch=side>0 and 0 or 1,w
      itchX,itchZ=(1.1*a*sin(u*TAU*17)+1.5*ease(.66,.7,u))*m.g,(1.1*a*cos(u*TAU*17)-2.2*ease(.66,.7,u))*m.g
      q.tilt,q.ear=q.tilt+side*.07*a*k*sin(u*TAU*17),q.ear+.3*a*k*sin(u*TAU*17)
    end}

  -- It shakes itself. The turn begins at the head and runs to the end of the tail.
  moves.shake=film{
    shut={.05,0,.1,1,.84,1,.88,0},brow={0,-.3,1,-.3},by={0,0,.12,.5,.85,.5,1,0},fy={0,0,.12,.6,.85,.6,1,0},z={0,0,.12,-.5,.85,-.4,1,0},nod={0,0,.12,.25,.7,.2,.9,-.1,1,0},
    also=function(m,p,u,k)
      local a=u*TAU*6.5
      local h,b,t=bump(.05,.18,.6,.74,u)*k,bump(.14,.28,.68,.82,u)*k,bump(.24,.38,.76,.94,u)*k
      q.tilt,q.look=q.tilt+.62*h*sin(a),q.look+.3*h*sin(a+.8)
      q.ears,q.ear=q.ears+.9*h*cos(a),q.ear-.2*h-.6*h*cos(a)
      q.roll,q.twist=q.roll+.2*b*sin(a-.9),q.twist+.5*b*sin(a-.5)
      q.open,q.rise,q.late=q.open+.5*b,q.rise+.4*b*sin(a*2-1),q.late+.5*b*sin(a*2-2)
      q.ts,q.tu=q.ts+1*t*sin(a-1.9),q.tu+.4*t
    end}

  -- It rubs its head on the leg of the hero, first one side and then the other one, and then it looks up.
  moves.greet=film{sided=true,
    x={0,0,.12,1.6,.72,1.6,.85,0},yaw={.05,0,.16,.2,.36,.25,.46,.05,.66,0,.76,0},
    -- It pushes the head up along the leg, two times. The cheek at the side of the camera stays in the picture.
    tilt={0,0,.08,-.15,.16,.1,.34,.5,.42,-.1,.5,-.4,.66,.3,.74,.1,.84,.25,.95,.25,1,0},look={.05,0,.16,.45,.34,.6,.46,.3,.66,.55,.76,.1,.9,0},
    nlift={0,0,.1,-.55,.16,-.45,.34,.3,.44,-.5,.5,-.4,.66,.3,.76,.1,1,0},nod={0,0,.1,.2,.18,-.2,.34,-.5,.44,-.05,.5,-.15,.66,-.5,.76,-.32,.95,-.32,1,0},
    shut={.1,0,.13,1,.7,1,.73,0,.86,0,.88,1,.9,1,.92,0},brow={0,.4,1,.4},wide={.72,0,.78,.7,.94,.7,1,0},ear={0,0,.1,-.5,.7,-.5,.78,.9,.94,.9,1,0},
    tu={0,0,.14,1.5,.9,1.4,1,0},z={0,0,.12,-.5,.34,.6,.44,-.5,.64,.6,.78,0},pitch={.1,0,.34,-.14,.46,0,.66,-.14,.8,0},
    also=function(m,p,u,k)
      local w=bump(.08,.16,.9,1,u)*k
      q.ts=q.ts+.5*w*sin(u*TAU*6) q.bend=q.bend+.3*bump(.1,.2,.65,.78,u)*k*sin(u*TAU*2)
      shuffle(u,9,.5*bump(.1,.2,.7,.8,u)*k)
    end}

  -- It holds the meat with a paw, tears it and swallows it. The tail tells how good it is.
  moves.eat=film{stays=true,
    pitch={0,0,1,.34},z={0,0,1,-.75},x={0,0,1,-.5},nlift={0,0,1,-1.25},nod={0,0,1,.42},nlong={0,0,1,.2},tu={0,0,1,1.1},ear={0,0,1,-.3},fx={0,0,1,.7},fy={0,0,1,.35},
    also=function(m,p,w,_)
      local stay=p.u==1
      local t=stay and p.time*2 or p.u*5.5
      local a=TAU*t
      local tear=bump(.5,.62,.8,.95,t%1)*w
      q.jaw=q.jaw+w*(.32+.32*sin(a))
      q.nod,q.tilt,q.look=q.nod-.35*tear,q.tilt+.34*tear*sin(a*3),q.look+.16*tear*sin(a*3)
      q.ts=q.ts+.7*w*sin(stay and TAU*p.time*1.5 or a)
      q.shut=q.shut+((t%2>1.1 and t%2<1.9) and 1 or 0)*w q.brow=.35
      q.food=(stay and 1 or 1-.36*ease(.24,.3,p.u)-.3*ease(.44,.5,p.u)-.34*ease(.62,.68,p.u))*min(1,w*4)
      if q.food<.05 then q.food=0 end
    end}

  -- A crouch with a wiggle and the wings up, then the legs and the wings push at once.
  moves.takeoff=film{
    z={0,0,.3,-1.7,.4,-1.8,.52,.6,.7,0,1,0},pitch={0,0,.3,.16,.4,.18,.52,-.5,.75,-.2,1,0},nod={0,0,.3,-.35,.5,-.4,.75,-.1,1,0},
    open={0,0,.25,1,.8,1,1,0},rise={0,0,.3,.95,.42,1,.52,-.7,.6,.6,.68,-.5,.76,.4,.86,0},late={0,0,.32,.8,.44,.95,.55,-.6,.63,.6,.71,-.4,.8,.3,.9,0},
    ear={0,0,.3,.7,.42,.6,.52,-1,.75,-.4,1,0},jaw={.4,0,.52,.6,.8,.5,1,0},wide={.4,0,.5,.6,.8,.5,1,0},hop={.42,0,.56,4,.8,1.5,1,0},
    bw={.44,0,.54,1,.85,1,1,0},fw={.42,0,.52,1,.85,1,1,0},tu={0,0,.35,.8,.55,-.6,1,0},
    also=function(m,p,u,k)
      local w=bump(.12,.18,.36,.4,u)*k
      q.bend,q.ts=q.bend+.28*w*sin(u*TAU*12),q.ts-.8*w*sin(u*TAU*12)
      for i=0,1 do offX[i]=offX[i]-1.8*k*bump(.44,.54,.7,.9,u) end
    end}
  -- The wings brake and the paws reach for the ground. It bounces once and sits down harder than it wanted.
  moves.land=film{
    pitch={0,0,.2,-.4,.45,-.5,.56,.12,.66,-.1,.74,-.5,.84,-.5,.95,0},pivot={.62,0,.72,1,.95,1,1,0},z={0,0,.4,.4,.53,-1.9,.62,0,.74,-1.3,.84,-1.25,.95,0},hop={.54,0,.62,1.9,.7,0},
    open={0,0,.15,1,.66,1,.8,.15,.92,0},rise={0,0,.4,.6,.5,.8,.58,-.2,.66,.5,.8,0},late={0,0,.4,.5,.5,.8,.6,-.1,.8,0},nod={0,0,.3,.25,.5,.1,.56,.35,.66,-.2,.78,.12,.9,0},
    wide={0,0,.25,1,.64,1,.84,.7,.94,0},ear={0,0,.3,.5,.52,1,.58,-1,.68,.8,.76,-.6,.88,.7,1,0},jaw={0,0,.3,.4,.54,.5,.57,.05,.66,.5,.76,.2,.9,0},
    bx={.62,0,.74,2,.84,2,.95,0},by={.5,0,.56,.8,.84,.7,.95,0},fy={.5,0,.56,.9,.68,.5,.8,0},fx={.62,0,.74,-.4,.84,-.4,.95,0},tu={0,0,.3,.5,.56,.9,.66,-.4,.76,.8,.9,0},
    also=function(m,p,u,k)
      local w=bump(0,.12,.48,.55,u)*k
      flap(u*TAU*9,w*.8)
      for i=0,3 do offX[i],offZ[i]=offX[i]+w*(i<2 and 1.2 or 1.6),offZ[i]-.7*w end
      q.brow=.3
      q.shut=q.shut+k*bump(.545,.56,.6,.62,u)
    end}

  -- A light for the light map of the scene: red, green, blue and the size in pixels. A figure keeps its table for all frames.
  local function lamp(a,c,size)
    if size<2 then return end
    local l=a.light or {}
    a.light=l
    l[1],l[2],l[3],l[4]=floor(c/65536),floor(c/256)%256,c%256,size
    return l
  end
  -- The flame of a sneeze lights the ground for a moment. The cone of heavy has the light of its mark.
  local function light(e)
    local a=e.figure
    local p=a and a.pose
    if p and p.act=='sneeze' and not e.body then return lamp(a,a.look.o.fire,60*p.k*bump(.355,.38,.42,.52,p.u)) end
  end

  M.hatchling={build=build,move=move,light=light,held=.7,
    acts={'flinch','roar','heavy','leap','play','roll','sneeze','beg','eat','sit','sleep','wake','flutter','takeoff','land','cheer','look','scratch','shake','greet'},
    idle={{'look',2.6},{'play',3.6},{'sneeze',2.6},{'leap',2.8},{'sit',4.5},{'roll',3.8},{'scratch',2.6},{'flutter',3.2},{'shake',1.1},{'beg',3.4}},joins={wake='sleep'}}
  -- models.lua keeps the compiler away from the long code of a pose. The parts of this pose need the same.
  if jit then for _,f in ipairs{gait,rest,flight,bite,pose,trunk,neck,face,legs,tail,wings} do jit.off(f) end end
  -- The egg shows the same head, and the grown dragon has the same sign and the same leaf.
  return {signs=signs,leaf=leaf,lamp=lamp,dim=dim,head=head,face=face,clear=clear,pose=q,skull=K,world=world,turn=turn,at=at,set=set,track=track,read=read,film=film,add=add,ease=ease,bump=bump}
end
