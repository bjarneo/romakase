-- The gryphon: a winged beast with four legs. The gryphon, the hippogriff and the winged tiger use this body plan.
local P={}
local sin,cos,pi,max,min,abs,sqrt,atan2=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.atan2

function P.models(M,kit)
  local Rig,ROOT,TAU,curve,paws,beats,bend=kit.Rig,kit.ROOT,kit.TAU,kit.curve,kit.paws,kit.beats,kit.bend
  local limb,egg,dot,bond=Rig.limb,Rig.egg,Rig.dot,Rig.bond
  local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
  local ink,gold,bone=0x1a1026,0xf0b93a,0xf1e6c8
  -- The steps of a walk and a trot are those of all beasts. In this gallop a paw that stands moves back exactly at the speed of the ground.
  local steps={[0]=paws[0],paws[1],{x=kit.keys{.443,.05,-.343,-.736,-.74,-.34,.14,.54,.84,.836},z=paws[2].z}}
  -- Nodes. The legs follow the order hind left, hind right, front left, front right, and a pair holds the left side first.
  local TRUNK,RUMP,CHEST,NECK,NAPE,SKULL,JAW,EAR,EYE,BASE=1,2,3,4,5,6,7,8,9,10
  local UPPER,LOWER,HOCK,PAW,TOES=11,15,19,23,27
  local TAIL,SEAT=31,37
  local WING,FORE,HAND=38,40,42
  -- The feathers of one wing: 7 long tips, 5 in the middle row and 2 beside the body. FAN holds the 5 feathers of a tail.
  local QUILL,TIPS,ROW,SHORT=44,7,5,2
  local PLUMES=TIPS+ROW+SHORT
  local FAN=QUILL+2*PLUMES
  local FRONT=FAN+5
  -- BIB carries the feathers of the chest or the white throat of a tiger. TUFT is the end of a tail with a tuft.
  local BIB,TUFT=FRONT+2,FRONT+3

  -- A thin disc that is a little larger than the body around it. Its rim shows as a band.
  local function band(s,x,cx,cz,rx,ry,rz,c,w,up)
    local u=sqrt(max(.05,1-((x-cx)/rx)^2))
    egg(s,x,0,cz+(up or 0),w or .5,ry*u+.22,rz*u+.22,c)
  end

  -- A spot on a hind leg. Only the top of the egg comes out of the leg, so the spot lies flat on the fur.
  local function patch(s,x,d,z,c)
    local y=.4+2.4*sqrt(max(.05,1-((x-.3)/3.7)^2-((z+2.3)/4.9)^2))
    egg(s,x,d*(y-1.35),z,2.2,1.6,2.5,c)
  end

  -- The options of a look. Only c is necessary, and the other colours follow from it.
  --   front         'eagle' has a beak and claws. 'tiger' has the head and the paws of a cat.
  --   rear          'lion', 'tiger' or 'horse'. A horse has hooves and a tail of hair.
  --   c, belly, coat                    The fur, the fur below the body, and the front with its feathers.
  --   hood, hood2, ruff, ruff2          The feathers of the head and of the neck. The second colour is for every other feather.
  --   arm, arm2, mid, mid2, tip, tip2   The three rows of feathers in a wing, from the shoulder to the tips.
  --   beak, hook, eye, brow, bib, nose  The parts of the head. hook is the end of the beak.
  --   claw, sock, paw                   The claws or the hooves, the lower part of a leg, and the paw.
  --   ears          Ears of feathers. mane and mane2 give a crest of feathers or bristles its colours.
  --   tailEnd       'tuft', 'hair' or 'fan', with the colours tuft and hair2.
  --   stripes       The colour of the stripes. dapple is the colour of the spots on the hind legs.
  --   saddle, cloth, strap, trim        The gear for a rider. With ridden, the reins go to his hands.
  --   young         A young one has a large head, a short beak and small wings. The number is the size of its head.
  --   k             The size. flap is the number of wing beats in one second.
  -- A look has at most 140 shapes. The saddle adds 13, the stripes 21, the spots 6, the ears 4 and the crest 4, so a look cannot have them all.
  local function build(s,o)
    local m=s.m
    local fur,belly=o.c,o.belly or o.c
    local coat=o.coat or fur
    local ruff,hood=o.ruff or coat,o.hood or coat
    local arm,mid,tip=o.arm or coat,o.mid or coat,o.tip or 0x4a2f22
    local claw,beak=o.claw or 0x2a2024,o.beak or gold
    local eagle,horse=o.front~='tiger',o.rear=='horse'
    local tail,sock,stripe=o.tailEnd or horse and 'hair' or 'tuft',o.sock or fur,o.stripes
    m.size,m.H,m.z,m.foot,m.flap,m.seat=o.k or 1,13,14.4,1.2,o.flap or 1.35,{SEAT,0,0,0}
    m.eagle,m.horse,m.tail=eagle,horse,tail
    -- The way from the middle of the body to a paw, and the time to lie down.
    m.tread,m.held=8.3,.45
    -- A hoof bends less than a paw. link is the length of one part of the tail.
    m.toe,m.link=horse and .6 or 1,(tail=='tuft' and not stripe) and 3.2 or 3.5
    -- The bones of a hind leg, the height of its lowest joint, and the two parts of the neck.
    if horse then m.thigh,m.shank,m.cannon,m.heel=5.6,5.4,4.6,2.6 else m.thigh,m.shank,m.cannon,m.heel=5.8,5.4,4.6,1.2 end
    if eagle then m.neck,m.nape=5.4,4.7 else m.neck,m.nape=3.8,3.4 end

    -- Body.
    bond(s,RUMP,0,0,0,CHEST,-1.5,0,0,3.7,4.2,fur)
    s.node=RUMP egg(s,-.4,0,.2,5,4.2,4.7,fur)
    s.node=TRUNK egg(s,-1,0,-1.5,7,3.3,3,belly)
    s.node=CHEST egg(s,.1,0,-.3,5.7,4.7,6,coat)
    if stripe then
      s.node=RUMP for x=-3,1,2 do band(s,x,-.4,.2,5,4.2,4.7,stripe,.55-.05*x,.25) end
      s.node=CHEST for x=-3,2,2.5 do band(s,x,.1,-.3,5.7,4.7,6,stripe,.5,.5) end
    end

    -- Hind legs.
    for i=0,1 do
      local d=1-2*i
      s.node=UPPER+i egg(s,.3,d*.4,-2.3,3.7,2.4,4.9,fur)
      if stripe then for z=-1,1 do egg(s,.2,d*.45,-2.6-z*2,3.7-abs(z)*.35,2.5-abs(z)*.2,.42,stripe) end end
      if o.dapple then patch(s,-1.7,d,.1,o.dapple) patch(s,1.6,d,-1.6,o.dapple) patch(s,-.9,d,-3.7,o.dapple) end
      bond(s,LOWER+i,0,0,.4,HOCK+i,0,0,0,horse and 1.9 or 2.1,1.1,fur)
      if horse then
        bond(s,HOCK+i,0,0,0,PAW+i,0,0,0,1.15,.95,sock)
        s.node=PAW+i
        limb(s,0,0,0,.7,0,-1.2,1,1.1,sock)
        egg(s,1.1,0,-1.75,1.6,1.4,.9,claw)
      else
        bond(s,HOCK+i,0,0,0,PAW+i,-.3,0,0,1.15,1,sock)
        s.node=PAW+i
        for j=-1,1,2 do egg(s,1.1,j*.75,-.1,2.6,1.05,1.15,o.paw or sock) end
        dot(s,3.6,0,-.6,claw,1.5,2,1)
      end
    end
    -- Front legs.
    for i=2,3 do
      local d=5-2*i
      s.node=UPPER+i egg(s,.2,0,-1.4,3,2.1,4.2,coat)
      if eagle then
        bond(s,UPPER+i,0,0,-2,LOWER+i,0,0,0,2.3,1.4,coat)
        s.node=LOWER+i limb(s,0,0,.9,-1.8,0,-2.2,1.5,.3,ruff)
        bond(s,LOWER+i,0,0,-.4,PAW+i,0,0,0,1.1,1,beak)
        s.node=TOES+i
        for j=-1,1 do
          limb(s,0,0,0,2.7-abs(j)*.4,j*1.7,-.3,1,.7,beak)
          limb(s,2.7-abs(j)*.4,j*1.7,-.1,3.9-abs(j)*.5,j*2.1,-.9,.6,.15,claw)
        end
        s.node=PAW+i limb(s,0,0,0,-2,0,-.4,.8,.5,beak)
      else
        if stripe then egg(s,.1,d*.1,-2,2.95,2.25,.45,stripe) end
        bond(s,UPPER+i,0,0,-2,LOWER+i,0,0,0,2.4,1.8,coat)
        bond(s,LOWER+i,0,0,-.2,PAW+i,-.2,0,0,1.8,1.45,sock)
        if stripe then s.node=LOWER+i egg(s,0,0,-1.8,1.95,1.9,.4,stripe) end
        s.node=TOES+i
        egg(s,1.1,0,-.05,2.7,2.1,1.35,o.paw or sock)
        for j=-1,1 do limb(s,3,j*1.15,-.3,4.1,j*1.3,-1,.42,.12,bone) end
      end
    end

    -- Tail.
    if tail=='fan' then
      bond(s,RUMP,-3.6,0,1.8,TAIL,0,0,0,2.4,1.9,fur)
      for j=0,4 do s.node=FAN+j local l=6.8-abs(j-2)*.4 egg(s,l,0,0,l,2,.4,j%2==0 and (o.tuft or tip) or o.tip2 or tip) if j%2==0 then egg(s,3,0,.2,3.8,2.3,.9,fur) end end
    elseif tail=='hair' then
      -- Strands of two colours with free ends. The middle one is the longest.
      local hair,light=o.tuft or tip,o.hair2 or o.tuft or tip
      bond(s,RUMP,-3.8,0,2.2,TAIL,0,0,0,1.1,1.5,hair)
      bond(s,TAIL,0,0,0,TAIL+3,0,0,-.2,1.5,1.6,hair) bond(s,TAIL+3,0,0,-.2,TAIL+5,0,0,-.4,1.6,.25,hair)
      bond(s,TAIL,0,0,.7,TAIL+3,0,.3,1.7,1.1,.25,light)
      for d=-1,1,2 do bond(s,TAIL,0,d*.6,.2,TAIL+4,0,d*(1.7+.4*d),.6-.4*d,1.4,.25,d<0 and light or hair) end
    else
      bond(s,RUMP,-4,0,1.6,TAIL,0,0,0,1.5,1.15,fur)
      for i=0,3 do bond(s,TAIL+i,0,0,0,TAIL+i+1,0,0,0,1.15-i*.06,1.1-i*.06,stripe and i%2==0 and stripe or fur) end
      -- A tuft swells and then ends in a point. The tail of a tiger has a round end.
      if stripe then bond(s,TAIL+4,0,0,0,TAIL+5,0,0,0,1,.7,o.tuft or tip)
      else bond(s,TAIL+4,0,0,0,TAIL+5,0,0,0,.95,1.85,o.tuft or tip) bond(s,TAIL+5,0,0,0,TUFT,0,0,0,1.85,.25,o.tuft or tip) end
    end

    -- Neck.
    if eagle then
      -- A row of pale feathers falls over the dark ones, and these fall over the chest.
      bond(s,CHEST,2.6,0,1.2,NAPE,0,0,0,4.3,3,coat)
      bond(s,NAPE,0,0,0,SKULL,-.3,0,-.4,3,2.7,hood)
      s.node=NAPE
      for j=0,4 do
        local a=j*TAU/5
        local x,y=cos(a),sin(a)
        limb(s,x*2,y*1.9,.9,x*4,y*3.7,-2.8,1.5,.3,j%2==0 and hood or o.hood2 or hood)
      end
      s.node=BIB
      for j=-2,2 do
        local a=j*.75
        local x,y=cos(a),sin(a)
        limb(s,x*3.2,y*3,2.6,x*5.6,y*5,-1.6,1.8,.35,j%2==0 and ruff or o.ruff2 or arm)
      end
    else
      bond(s,CHEST,2.4,0,1,NAPE,0,0,0,4.5,3.7,coat)
      bond(s,NAPE,0,0,0,SKULL,-.4,0,-.6,3.7,3.2,hood)
      s.node=BIB limb(s,3.2,0,2.6,3.9,0,-2.6,2.4,2.2,o.bib or belly)
      if stripe then s.node=NAPE egg(s,-.2,0,-.6,3.75,3.75,.5,stripe) end
    end
    -- A crest of feathers, or the bristles of a tiger, from the head to the back.
    if o.mane then
      for j=0,3 do
        s.node=j<2 and NAPE or NECK
        local z=j<2 and m.nape*(.8-.5*j) or m.neck*(.85-.5*(j-2))
        local r=2.6+j*.3
        limb(s,-r+.8,0,z,-r-3,0,z+2.3,1.7,.25,j%2==0 and o.mane or o.mane2 or o.mane)
      end
    end

    -- Head.
    local egg,limb,dot=egg,limb,dot
    local grow=o.young
    if grow then
      local a,b,c=egg,limb,dot
      egg=function(q,x,y,z,rx,ry,rz,col) return a(q,x*grow,y*grow,z*grow,rx*grow,ry*grow,rz*grow,col) end
      limb=function(q,x,y,z,u,v,w,r1,r2,col) return b(q,x*grow,y*grow,z*grow,u*grow,v*grow,w*grow,r1*grow,r2*grow,col) end
      dot=function(q,x,y,z,...) return c(q,x*grow,y*grow,z*grow,...) end
    end
    s.node=SKULL
    if eagle then
      egg(s,.4,0,.1,3.9,3.1,3.2,hood)
      if grow then limb(s,2.7,0,-.1,4.9,0,-.7,1.9,1.2,beak) limb(s,4.9,0,-.7,5.7,0,-2.4,1.1,.25,o.hook or beak)
      else limb(s,2.8,0,.1,6.2,0,-.7,2,1.35,beak) limb(s,6.2,0,-.8,7.3,0,-3.4,1.25,.25,o.hook or beak) end
      for d=-1,1,2 do
        s.node=SKULL
        limb(s,3.6,d*1.8,1.2,-.2,d*2.7,2,.8,.6,o.brow or ruff)
        s.node=EYE
        dot(s,2.8,d*2.3,.4,ink,2,3,3) dot(s,3,d*2.4,.5,o.eye or 0xffc02e,3,2,2)
        if o.ears then
          s.node=EAR
          limb(s,.4,d*1.7,-.6,-3,d*3.2,2.7,1.5,.2,hood) limb(s,-.8,d*1.6,-.8,-4.6,d*2.6,.9,1.2,.2,o.brow or ruff)
        end
      end
      s.node=JAW
      limb(s,1.6,0,0,grow and 4 or 5.2,0,-.6,1.2,.55,beak)
      limb(s,2,0,.7,grow and 3.5 or 4.6,0,.2,.6,.4,0xc23b34)
    else
      local white=o.bib or belly
      egg(s,0,0,0,3.9,3.7,3.5,hood)
      egg(s,3.2,0,-1.2,2.3,2.1,1.7,white)
      limb(s,1.6,0,1,4.7,0,-.2,1.7,.95,hood)
      limb(s,5,-.35,-.15,5,.35,-.15,.55,.55,o.nose or 0xb8545c)
      if stripe then band(s,-1.5,0,0,3.9,3.7,3.5,stripe,.4,.3) band(s,.5,0,0,3.9,3.7,3.5,stripe,.4,.5) end
      for d=-1,1,2 do
        s.node=SKULL
        limb(s,.4,d*3,-.7,-1.8,d*4.4,-2.6,1.7,.4,white)
        if stripe then limb(s,1.3,d*3.3,.3,-.6,d*4.3,-1.6,.5,.2,stripe) end
        limb(s,4.6,d*1,-1.7,4.9,d*1.05,-3.2,.5,.15,bone)
        limb(s,4,d*1.6,-1,3.4,d*4.6,-.6,.24,.12,bone)
        -- A closed eye is a line. The open eye covers it.
        limb(s,3.3,d*1.3,.75,2.5,d*2.5,.5,.35,.3,ink)
        s.node=EYE
        limb(s,2.4,d*1.6,1.6,1.5,d*2.3,2,.75,.5,white)
        dot(s,2.9,d*1.75,.9,ink,1.6,3,2) dot(s,3,d*1.8,.9,o.eye or 0xffc02e,2,2,2)
        s.node=EAR
        limb(s,.2,d*2.3,.1,-.3,d*2.9,1.9,1.35,.7,stripe or hood)
        limb(s,.85,d*2.45,.4,.35,d*2.85,1.5,.7,.35,0xe9bd92)
      end
      s.node=JAW
      limb(s,1.4,0,-.7,4.3,0,-1,1.5,1.05,white)
      limb(s,1.8,0,.3,4.4,0,0,.8,.6,0xc23b34)
    end

    if grow then grow=.66 end
    -- Wings. Small feathers cover the arm, longer ones hang from the middle row, and the long tips spread like fingers.
    for i=0,1 do
      local q=QUILL+i*PLUMES
      for j=0,TIPS-1 do
        s.node=q+j
        local l=14.8-abs(j-1.5)*.7
        egg(s,l*.5,0,0,l*.52,1.6,.32,j%2==0 and tip or o.tip2 or tip)
      end
      for j=0,ROW-1 do s.node=q+TIPS+j local l=12.6-j*.6 egg(s,l*.5,0,0,l*.52,1.95,.35,j%2==0 and mid or o.mid2 or mid) end
      for j=0,SHORT-1 do s.node=q+TIPS+ROW+j egg(s,4.6-j*.4,0,0,5.4-j*.5,2.2,.4,j==0 and o.mid2 or mid) end
      -- The small feathers are flat scales. They start in front of the arm and cover it, so no bare bone shows.
      for j=0,TIPS-2,2 do s.node=q+j egg(s,2.3-j*.15,0,.55,3.7-j*.2,1.55-j*.05,.6,j%4==0 and arm or o.arm2 or arm) end
      for j=0,ROW-1 do s.node=q+TIPS+j egg(s,1.7,0,.6,3.7,2.05,.65,j%2==0 and o.arm2 or arm) end
      for j=0,SHORT-1 do s.node=q+TIPS+ROW+j egg(s,1.7,0,.7,3.7,2.3,.75,j==0 and arm or o.arm2 or arm) end
      -- The front edge goes from the shoulder in a flat bow to the wrist.
      bond(s,WING+i,0,0,-.2,FRONT+i,0,0,-.2,1.75,1.45,arm)
      bond(s,FRONT+i,0,0,-.2,HAND+i,.1,0,-.1,1.45,.8,arm)
    end

    -- Saddle and reins. The legs of a rider hide the stirrups, and his hands hold the reins. Without a rider the reins hang on the saddle.
    if o.saddle then
      local strap=o.strap or 0x361e17
      s.node=TRUNK
      egg(s,2.9,0,1.1,3.2,4.95,4.75,o.cloth or o.saddle)
      egg(s,3,0,5.2,3.2,2.4,1.2,o.saddle)
      limb(s,6,-1,6.4,6,1,6.4,.9,.9,o.saddle)
      limb(s,.2,-1.7,6.6,.2,1.7,6.6,1,1,o.saddle)
      for d=-1,1,2 do
        bond(s,SKULL,3.4,d*1.9,-.9,NAPE,.8,d*3.5,.6,.34,.34,strap)
        if o.ridden then bond(s,NAPE,.8,d*3.5,.6,TRUNK,7.6,d*1.6,8.3,.34,.34,strap)
        else
          bond(s,NAPE,.8,d*3.5,.6,TRUNK,6,d*.9,7.2,.34,.34,strap)
          limb(s,3.4,d*4.7,2.5,3.7,d*5.1,-.6,.42,.42,strap)
          limb(s,2.9,d*5.2,-1,4.5,d*5.2,-1,.5,.5,o.trim or gold)
        end
      end
      s.node=SKULL
      egg(s,3.5,0,-.3,.4,2.2,2.2,strap)
    end
  end

  -- Key poses --------------------------------------------------------------------
  -- A pose is a list of numbers with names. A movement blends the present pose with one or more key poses.
  -- The body: its place, its turn, and the pitch of the chest and of the rump. Angles of the neck and the head start at the ground axes.
  local normal={x=0,y=0,z=0,yaw=0,pitch=0,roll=0,chest=0,rump=0,
    n1=.9,n2=.05,y1=0,y2=0,hy=0,hp=0,ht=0,jaw=0,ear=0,puff=0,lid=0,
    -- The wings: 0 is folded and 1 is spread. left opens the left wing more. slope tilts a folded wing.
    open=0,left=0,raise=.14,sweep=.1,twist=0,lag=0,slope=0,
    -- The front feet stand at f0, and f1 moves one ahead of the other. The weight fw takes both off the ground to a place below the shoulder.
    f0=0,f1=0,fw=0,fx=2,fy=0,fz=-7,fs=0,fl=0,fp=1,grip=0,
    -- The same for the right front foot alone.
    rw=0,rx=4,rz=-5,rp=0,rg=0,
    -- The hind feet.
    g0=0,g1=0,gw=0,gx=-7,gz=-6,gp=1,heel=.25,wide=0,
    -- The tail: its slope at the root, the bend of each part, the curl to the left and the sway.
    tl=-.8,tb=.3,tc=0,ts=1}
  local names={}
  for n in pairs(normal) do names[#names+1]=n end
  table.sort(names)
  local count=#names
  local function pose(t,base)
    local q={}
    for n,v in pairs(base or normal) do q[n]=v end
    for n,v in pairs(t) do assert(q[n],n) q[n]=v end
    return q
  end
  local function to(q,p,w)
    if w<=0 then return end
    for i=1,count do local n=names[i] local v=q[n] q[n]=v+(p[n]-v)*w end
  end
  -- Go from the pose p with the weight a to the pose r with the weight b. The normal pose gets only what both leave.
  local function cross(q,p,a,r,b) to(q,p,b<1 and min(1,a/(1-b)) or 0) to(q,r,b) end
  -- A soft step from 0 to 1 between a and b, and a step that goes back to 0 between c and d.
  local function ease(a,b,u) u=max(0,min(1,(u-a)/(b-a))) return u*u*(3-2*u) end
  local function bump(a,b,c,d,u) return ease(a,b,u)*(1-ease(c,d,u)) end
  local function mix(a,b,k) return a+(b-a)*k end

  local AIR=pose{pitch=-.04,n1=1.22,n2=.85,hp=.1,ear=.5,open=1,raise=.14,sweep=.12,fw=1,fx=1.5,fz=-6.6,fp=1.1,grip=.8,gw=1,gx=-14,gz=-4.4,gp=2.3,heel=-1.05,tl=-.12,tb=.06,ts=1.3}
  local CROUCH=pose{x=-1.2,z=-4.4,pitch=.05,n1=1.3,n2=.55,ear=.7,f0=.8,g0=1.6,heel=.7,tl=-.15,tb=.1}
  local GATHER=pose({z=-4.8,open=.85,raise=1.05,sweep=.3,lag=.2,jaw=.5},CROUCH)
  local LEAP=pose{x=5,z=1.5,pitch=-.14,n1=1.15,n2=.95,jaw=.9,ear=.8,open=.9,raise=.12,sweep=.5,fw=1,fx=8.8,fy=1.6,fz=-1.6,fs=.8,fl=.8,fp=-.5,grip=-.35,gw=1,gx=-12.8,gz=-6.6,gp=2.1,heel=-.8,tl=.1,tb=0}
  local TOUCH=pose{x=2,z=-3,pitch=.2,n1=1.2,n2=.5,f0=1.4,g0=2,heel=.6,open=.7,raise=.55,tl=.1}
  local UPRIGHT=pose{x=-2.6,z=4.2,pitch=-1,n1=.45,n2=.15,hp=.12,ear=.3,open=.92,raise=.85,sweep=-.05,fw=1,fx=5,fz=-4.5,fp=.8,grip=.3,gx=-1.5,gz=-10,gp=.9,heel=.35,g0=1,tl=-.7,tb=.22}
  local CLAWS=pose({x=-3,z=4.8,pitch=-1.08,n1=.55,n2=.5,hp=.2,jaw=.8,ear=1,open=1,raise=.95,sweep=0,lag=.15,fx=6.6,fy=2.6,fz=2.6,fs=.6,fl=.5,fp=-.6,grip=-.35},UPRIGHT)
  local SLAM=pose{x=4,z=-2.8,pitch=.24,n1=1.3,n2=.95,hp=.3,jaw=1,ear=1,open=.95,raise=-.3,lag=.35,sweep=.2,f0=5.5,g0=2.5,heel=.55,tl=.3,tb=.1}
  local DRAW=pose{x=-1,z=-1.4,pitch=.04,n1=.55,n2=-.3,hp=.4,ear=.4,open=.4,raise=.35}
  local SCREAM=pose{x=.4,z=-.6,pitch=-.2,n1=.75,n2=.75,hp=-.3,jaw=1,ear=1,puff=1,open=1,raise=.72,sweep=-.05,lag=.18,f0=.6,f1=.8,tl=.1,tb=.18}
  local HOVER=pose({z=1,pitch=-.62,n1=.75,n2=.8,hp=-.12,jaw=1,ear=1,puff=1,raise=.6,sweep=0,fx=5.5,fz=-5.2,fp=-.2,grip=-.3,gx=-1.5,gz=-10,gp=.9,heel=.6,tl=-.8,tb=.2},AIR)
  -- The wings stand up and the head stays low, so the body looks larger.
  local THREAT=pose{x=-1.2,z=-2.4,pitch=.12,n1=1.15,n2=.95,hp=-.08,jaw=.7,ear=1,puff=1,open=.86,raise=.92,sweep=-.05,lag=.24,f0=1.1,f1=.8,g0=.4,g1=-.5,wide=.4,tl=.2,tb=.2}
  -- The paws of this pose stand on the ground. In the air the numbers from fx to gp throw the legs in front of the body.
  local HURT=pose{x=-3.6,z=-2.6,pitch=-.16,roll=.12,n1=.4,n2=.1,y1=.6,y2=.9,hy=.8,hp=-.1,ht=.4,ear=1,lid=1,jaw=.7,open=.5,raise=.75,sweep=.2,lag=.2,f0=-1.4,f1=.8,fx=5,fz=-5.4,fs=1,fl=.9,fp=.1,grip=-.3,g0=-.6,gx=-2.5,gz=-9,gp=1,heel=.5,tl=-.2,tb=.35}
  local SIT=pose{z=-4.2,pitch=-.86,n1=.3,n2=.05,f0=-2.6,g0=8.4,heel=1.36,wide=1.1,slope=.42,tl=-.35,tb=.08,tc=.42,ts=.5}
  local KNEEL=pose{z=-6.8,pitch=.12,n1=.8,n2=.05,hy=.35,f0=3.4,g0=1.6,heel=.85,wide=.5,open=.07,raise=.5,tl=-.4,tb=.12,tc=.12,ts=.5}
  local SLEEP=pose{z=-8,pitch=.02,roll=-.05,n1=.98,y1=2.25,n2=1.66,y2=2.85,hy=2.95,hp=.36,ht=.1,puff=-1.3,lid=1,ear=.6,f0=3.6,g0=6.4,heel=1.36,wide=1.2,slope=.05,tl=-.6,tb=.14,tc=-.46,ts=.3}
  -- A cat lays its head on its paws, and a bird hides its beak in its feathers.
  local NAP=pose{z=-8.2,pitch=.05,n1=1.72,n2=1.62,hy=.25,hp=.16,ht=.12,lid=1,ear=.55,f0=4.4,f1=.6,g0=6.4,heel=1.36,wide=1.2,slope=.05,tl=-.6,tb=.14,tc=-.46,ts=.3}
  local PREEN=pose{pitch=.02,roll=.03,n1=.95,y1=1.9,n2=1.1,y2=2.6,hy=2.8,hp=.55,puff=-.7,left=.34,raise=.5,sweep=.3,ear=.3}
  local ITCH=pose{z=-1,pitch=.05,roll=.05,n1=1.02,y1=-.12,n2=1.5,y2=-.3,hy=-.1,hp=.5,ht=.55,lid=1,ear=.5,rw=1,rx=9.4,rz=3.4,rp=-1.3,rg=.3}
  local DIVE=pose({pitch=.72,n1=1.75,n2=1.5,hp=.62,ear=1,open=.55,raise=.25,sweep=.95,lag=-.15,fx=7.2,fz=-5.5,fs=.7,fp=.25,grip=-.2,gx=-13.6,gz=1.8,gp=2.7,heel=-1.6,tl=.45,tb=0},AIR)
  local STOOP=pose({x=2,pitch=-.3,n1=1.1,n2=.95,hp=.45,jaw=1,ear=1,raise=.85,sweep=.05,lag=.1,fx=8,fz=-6.4,fp=-.45,grip=-.35,gx=3.5,gz=-9.5,gp=-.2,heel=.4,tl=-.4,tb=.1},AIR)
  local FLARE=pose({z=1.5,pitch=-.62,n1=.8,n2=.6,hp=.15,raise=.62,sweep=-.18,fx=4.6,fz=-8,fp=-.1,grip=-.2,gx=2.4,gz=-11,gp=.1,heel=.3,tl=-.7,tb=.1},AIR)
  local SPRING=pose({z=3,pitch=-.42,n1=1,n2=.6,fx=3,fz=-8,fp=1.2,grip=.3,gx=-4,gz=-12,gp=1.2,heel=.5},AIR)
  local DEAD=pose{z=-8.7,pitch=.03,roll=.05,n1=1.5,y1=-.25,n2=1.72,y2=-.75,hy=-1,hp=.15,ht=.8,jaw=.6,ear=.6,lid=1,open=.92,left=-.3,raise=-.17,lag=-.05,sweep=.25,f0=5.6,f1=-1.2,g0=-4.5,g1=1.6,heel=1.2,wide=1.6,tl=-.5,tb=.1,tc=-.25,ts=0}

  -- The movements. k is the weight of the movement and u its progress. w, h and f are the rise, the blow and the way back.
  local moves={}
  -- A blow without a moment in the rules takes its time from the progress.
  local function swing(p)
    local w,h,f=p.wind,p.hit,p.follow
    if w+h+f>0 or (p.at or 1)<1 then return w,h,f end
    local u=p.u or 0
    local a,b,c=ease(0,.25,u),ease(.42,.5,u),ease(.56,.66,u)
    return a*(1-b),b*(1-c),c*(1-ease(.68,1,u))
  end
  function moves.flinch(q,k,u,air)
    local w=k*bump(0,.18,.4,1,u)
    to(q,HURT,w)
    -- In the air the body stops with its wings high.
    q.open,q.raise,q.pitch=q.open+.3*w*air,q.raise+.3*w*air,q.pitch-.3*w*air
  end
  function moves.roar(q,k,u,air)
    local a,b=k*bump(0,.12,.16,.3,u)*(1-air),k*bump(.14,.28,.8,1,u)
    to(q,DRAW,a) to(q,SCREAM,b*(1-air)) to(q,HOVER,b*air)
    local s=sin(TAU*8*u)*b
    q.hy,q.ht,q.raise,q.jaw=q.hy+.05*s,q.ht+.05*s,q.raise+(.05+.2*air)*sin(TAU*3*u)*b,q.jaw-.1*b+.1*s
  end
  -- A blow in the air: the body rises with high wings, and then both claws strike.
  local function strike(q,w,h,f)
    to(q,HOVER,w) q.raise,q.fz=q.raise+.4*w,q.fz+4*w
    to(q,STOOP,h+f*.7) q.raise=q.raise-1.15*(h+f*.5)
  end
  function moves.heavy(q,k,u,air,p)
    local w,h,f=swing(p)
    local a,b=k*(1-air),k*air
    cross(q,CLAWS,w*a,SLAM,min(1,h+f*.8)*a)
    if b>0 then strike(q,w*b,h*b,f*b) end
  end
  function moves.pounce(q,k,u,air,p)
    local w,h,f=swing(p)
    local a,b=k*(1-air),k*air
    -- The body stays stretched for a moment after the blow, and as long as the rules hold it above the ground.
    local j=max(h+min(1,8*h)*f,min(1,1.1*f)*ease(.3,.95,f),(p.hop or 0)*(1-f))
    if f<=0 then cross(q,GATHER,w*a,LEAP,j*a) else cross(q,TOUCH,min(1,2*f)*(1-j)*a,LEAP,j*a) end
    if b>0 then strike(q,w*b,h*b,f*b) end
  end
  function moves.rear(q,k,u)
    local w=k*bump(0,.28,.76,1,u)
    to(q,UPRIGHT,w)
    -- The claws beat the air in turn.
    local s=sin(TAU*3*u)*w
    q.fs,q.fl,q.raise,q.jaw=q.fs+1.2*s,q.fl+1.6*s,q.raise+.2*sin(TAU*2*u)*w,q.jaw+.7*bump(.2,.35,.5,.7,u)*w
  end
  function moves.threat(q,k,u,air,p)
    local w=ease(0,1,k)
    to(q,THREAT,w*(1-air))
    q.raise,q.jaw=q.raise+.05*sin(TAU*p.time)*w,q.jaw+.08*sin(TAU*p.time+1)*w
    if air>0 then
      -- In the air the wings beat on while the claws come forward.
      local open,raise,twist,lag=q.open,q.raise,q.twist,q.lag
      to(q,HOVER,w*air)
      q.open,q.raise,q.twist,q.lag=open,raise+.25*w*air,twist,lag
    end
    -- A blow out of this pose is a leap with the wings still up. In the air it is a blow with both claws.
    -- With a rider the blow is his own, so the mount keeps the pose.
    if not p.ride and p.wind+p.hit+p.follow>0 then moves.pounce(q,w,u,air,p) end
  end
  function moves.kneel(q,k) to(q,KNEEL,ease(0,1,k)) end
  function moves.sit(q,k) to(q,SIT,ease(0,1,k)) end
  function moves.sleep(q,k,u,air,p,eagle) to(q,eagle and SLEEP or NAP,ease(0,1,k)) end
  function moves.takeoff(q,k,u,air)
    to(q,GATHER,k*bump(0,.2,.3,.42,u))
    to(q,SPRING,k*bump(.3,.42,.55,.95,u))
    local w=k*bump(.05,.25,.7,1,u)
    -- One large beat lifts the body. The wing folds on its way up.
    local a=TAU*(u-.27)/.52
    q.open,q.raise=mix(q.open,1-.35*bump(.54,.64,.68,.8,u),w),mix(q.raise,.2+.88*cos(a),w)
    q.lag=mix(q.lag,.4*sin(a),w)
  end
  function moves.land(q,k,u,air)
    to(q,FLARE,k*bump(0,.2,.36,.6,u))
    to(q,TOUCH,k*bump(.36,.6,.66,.95,u))
    local w=k*bump(0,.15,.5,.9,u)
    q.open,q.raise=mix(q.open,1,w),mix(q.raise,.5+.35*sin(TAU*3*u),w)
  end
  function moves.dive(q,k,u,air,p)
    to(q,DIVE,k) to(q,STOOP,k*min(1,p.hit+.8*p.follow))
  end
  function moves.preen(q,k,u)
    local w=k*bump(0,.16,.84,1,u)
    to(q,PREEN,w)
    -- The beak goes through the feathers in short strokes, from the shoulder to the elbow.
    local a=sin(TAU*7*u)*w
    q.hp,q.jaw,q.y1,q.left=q.hp+.16*a,q.jaw+(.25+.25*sin(TAU*14*u))*w,q.y1+.18*sin(TAU*1.5*u)*w,q.left+.05*sin(TAU*1.5*u)*w
  end
  function moves.look(q,k,u)
    -- A bird turns its head fast and then holds it still.
    local a,b=bump(.02,.1,.42,.48,u)*k,bump(.42,.5,.86,.96,u)*k
    q.hy,q.y2,q.ht,q.ear=q.hy+.95*a-1*b,q.y2+.5*a-.5*b,q.ht+.42*bump(.2,.25,.42,.48,u)*k-.3*bump(.66,.7,.86,.94,u)*k,q.ear-.25*(a+b)
    q.n1,q.n2=q.n1-.12*(a+b),q.n2-.1*(a+b)
  end
  function moves.shake(q,k,u)
    local w=k*bump(0,.15,.7,1,u)
    local a,b=sin(TAU*6*u)*w,sin(TAU*6*u-1.1)*w
    q.ht,q.hy,q.roll,q.puff,q.z,q.ear=q.ht+.55*a,q.hy+.2*b,q.roll+.13*b,q.puff+w,q.z-.8*w,q.ear+.5*w
    q.open,q.raise,q.tc=q.open+(.16+.05*b)*w,q.raise+.3*w,q.tc+.25*b
  end
  function moves.scratch(q,k,u)
    -- The head bows to the side, and a claw goes through the feathers of the cheek.
    local w=k*bump(0,.18,.84,1,u)
    to(q,ITCH,w)
    local a=sin(TAU*9*u)*w*bump(.14,.2,.8,.86,u)
    q.rx,q.rz,q.ht=q.rx+.7*a,q.rz+1.1*a,q.ht+.08*a
  end
  -- A rider uses his own movements first. With the names scream and claw a ridden gryphon still shows its scream and its blow.
  moves.scream,moves.claw,moves.leap=moves.roar,moves.heavy,moves.pounce

  -- Parts -------------------------------------------------------------------------
  -- Turn a node to the axes of another node. Its place stays.
  local function level(n,axes,yaw,pitch,roll)
    local i=n*12
    local x,y,z=N[i+3],N[i+7],N[i+11]
    joint(n,axes,0,0,0,yaw,pitch,roll)
    N[i+3],N[i+7],N[i+11]=x,y,z
  end
  -- Place a row of feathers on a bone. The x axis of a feather points to its tip.
  -- The angles lie in the plane of the wing: 0 points outward and a quarter turn points forward.
  local function fan(n,count,bone,d,x0,y0,x1,y1,a0,a1,tilt,droop)
    for j=0,count-1 do
      local u=j/(count-1)
      joint(n+j,bone,x0+(x1-x0)*u,d*(y0+(y1-y0)*u),0,d*(pi/2-a0-(a1-a0)*u),droop,d*tilt)
    end
  end
  -- open is 0 for a folded wing and 1 for a spread one. raise lifts the wing, sweep moves it back, and lag bends the outer part up.
  -- The wrist of a folded wing stands above the shoulder, and the long feathers lie along the back.
  local function wing(i,open,raise,sweep,twist,lag,spread,slope)
    local d=1-2*i
    local shut=1-open
    local h,f,g=-1.62*shut-.2*open,1.9*shut+.38*open,-1.62*shut-.14*open
    -- A wing that opens lifts away from the body first.
    local down=shut*shut
    joint(WING+i,TRUNK,-1.8,d*(4.4-.5*open),3.9,d*(-sweep*open+.2*shut),slope*shut+twist*open,d*(-1.32*down+raise*(1-down)))
    joint(FORE+i,WING+i,8.5*sin(h),d*8.5*cos(h),0,0,0,d*lag*.5)
    local x,y=10.5*sin(f),10.5*cos(f)
    joint(HAND+i,FORE+i,x,d*y,0,0,0,d*lag)
    -- On a folded wing the front edge is short: the wrist lies close to the shoulder.
    local ex,ey=8.5*sin(h),8.5*cos(h)
    spot(FRONT+i,WING+i,ex+1.5*open+(x-ex)*.5*shut,d*(ey+(y-ey)*.5*shut),0)
    -- The feathers of a raised wing turn more on their long axis. The gaps between them stay dark lines when the lower side shows.
    local tilt=-.3-.15*open*max(0,raise)
    local q=QUILL+i*PLUMES
    fan(q,TIPS,HAND+i,d,5.2*sin(g),5.2*cos(g),0,0,g*open-1.5*shut-.1*spread,-1.25*open-1.72*shut,tilt,-.05*lag)
    fan(q+TIPS,ROW,FORE+i,d,x*.95,y*.95,x*.1,y*.1,-1.4*open-1.42*shut,-1.68*open-1.0*shut,tilt,0)
    fan(q+TIPS+ROW,SHORT,WING+i,d,6*sin(h),6*cos(h),2*sin(h),2*cos(h),-1.7*open-1.05*shut,-1.78*open-.8*shut,tilt,0)
  end

  local q=pose{}
  local function move(s,p)
    local m=s.m
    local t,time,fall,air=p.step,p.time,p.fall,p.air or 0
    local glide,bank=p.glide or 0,p.bank or 0
    local gait,run=p.pace*(1-fall),min(2,p.run)
    local wind,hit,follow=p.wind,p.hit,p.follow
    local g=run<1 and 0 or 1
    local v=run-g
    local slow,mid,fast=max(0,1-run),1-abs(run-1),max(0,run-1)
    local breath=sin(TAU*time)*(1-gait)*(1-fall)
    local leg=m.z-m.foot
    local wave=TAU*t
    to(q,normal,1)
    -- The gait. A walk and a trot rise twice in each stride. A gallop rises once.
    local arch=gait*fast*cos(wave-5.6)
    q.z=leg*gait*(slow*(-.05-.012*cos(2*wave-1))+mid*(-.05-.035*cos(2*wave-2.6))+fast*(-.07+.075*cos(wave-5.4)))+.18*breath
    q.pitch=gait*(slow*.012*sin(2*wave)+mid*.015*sin(2*wave+1)+fast*.135*sin(wave-1.1))
    q.yaw,q.roll=gait*slow*.03*sin(wave),gait*slow*.035*sin(wave+.6)
    q.n1=q.n1+gait*(.26*slow+.3*mid+.42*fast+slow*.04*sin(2*wave+2.6)-fast*.1*sin(wave-1.5))-.015*breath
    q.n2=q.n2+gait*(.3*slow+.3*mid+.62*fast)
    q.hp=gait*(.05*slow+.04*fast)
    q.ear=gait*(.1*slow+.35*mid+.8*fast)
    q.tl,q.ts=q.tl+gait*(.25*mid+.75*fast),1+gait*(1-.4*fast)
    q.open=gait*fast*(.1+.04*sin(wave-1))
    if fall>0 then
      -- The front legs give way first. The wings fly up and come down on the ground.
      to(q,DEAD,fall)
      q.pitch,q.raise=q.pitch+.3*sin(pi*min(1,fall)),q.raise+1.3*sin(pi*min(1,fall))
    end
    -- The beat of the wings. The outer part lags behind the arm, and the wing folds a little on its way up.
    if air>0 then
      to(q,AIR,air)
      local beat=air*(1-glide)
      local up,rise=sin(wave)*beat,cos(wave)*beat
      q.raise,q.open=q.raise+.6*up+(.05*sin(TAU*time)-.12)*air*glide,q.open-.38*max(0,rise)
      q.twist,q.lag,q.sweep=q.twist-.2*rise,q.lag-.34*cos(wave-.4)*beat+.14*air*glide,q.sweep+.16*max(0,up)
      q.z,q.pitch=q.z-1.6*sin(wave-.5)*beat,q.pitch-.12*beat
      q.n1,q.y1,q.hy=q.n1-.05*rise,q.y1-.3*bank*air,q.hy-.2*bank*air
      q.fz,q.gz=q.fz+.5*up,q.gz+.5*up
    end
    local act=p.act and moves[p.act]
    if act then
      act(q,p.k or 0,p.u or 0,air,p,m.eagle)
      -- In the air the legs hang, because no paw stands. Only a landing reaches for the ground before the body is there.
      if air>0 and p.act~='land' then q.fw,q.gw=max(q.fw,air),max(q.gw,air) end
    elseif wind+hit+follow>0 then
      -- The body draws back and one claw rises beside the head. Then the claw and the beak strike.
      local w,h,f=wind,hit,follow
      q.x,q.z,q.pitch=q.x-2.4*w+4.6*h+1.6*f,q.z+.4*w-1*h-.3*f,q.pitch-.3*w+.13*h+.03*f
      q.n1,q.n2,q.hp=q.n1-.5*w+.45*h+.15*f,q.n2-.35*w+.95*h+.25*f,q.hp+.25*w+.36*h+.1*f
      q.jaw,q.ear=q.jaw+.6*w+1*h+.1*f,q.ear+.6*(w+h)
      local o=(w+.8*h+.4*f)*(1-air)
      q.open,q.raise,q.sweep=mix(q.open,.4,o),mix(q.raise,.6,o),mix(q.sweep,.3,o)
      q.rw,q.rx,q.rz=min(1,w+h+f*.6),5.4*w+9.6*h+6*f,.8*w-5.4*h-10*f
      q.rp,q.rg=-.7*w-.1*h+.3*f,-.4*(w+h)
    end

    -- A turn on the spot: the paws walk on a circle around the middle of the body, and the head goes first.
    local turn=p.turn or 0
    local on,round=cos(turn),sin(turn)*gait
    q.y1,q.y2,q.hy,q.tc=q.y1+.2*round,q.y2+.35*round,q.hy+.5*round,q.tc+.3*round

    -- Body.
    joint(BASE,ROOT,0,0,m.z,0,0,.6*bank*air)
    spot(BASE,BASE,0,0,-m.z)
    local pitch=q.pitch
    local z=m.z+q.z
    joint(TRUNK,BASE,q.x,q.y,z,q.yaw,pitch,q.roll)
    joint(RUMP,TRUNK,-7+arch*.7,0,-abs(arch)*.35,-.12*round,q.rump-arch*.12,0)
    joint(CHEST,TRUNK,6.4-arch*.3,0,.2+.12*breath,.12*round,q.chest+arch*.1,0)
    -- Neck and head. The head stays level while the body moves.
    local n1,n2=q.n1,q.n2
    -- A tiger carries its head low and in front of the body.
    if not m.eagle then n1,n2,q.ht=n1*.5+.62,n2*.5+.85,q.ht*(1-.7*fall) end
    spot(NECK,CHEST,3,0,2.4) level(NECK,ROOT,q.y1,n1,0)
    -- The feathers of the chest and the white throat of a tiger stay in front when the neck turns back. They then lie on the chest.
    local back=.5-.5*cos(q.y1)
    spot(BIB,CHEST,3-(m.eagle and 2.1 or 1)*back,0,2.4-1.3*back) level(BIB,ROOT,q.y1*.2,n1+(.35+pitch-n1)*back,0)
    spot(NAPE,NECK,0,0,m.neck) level(NAPE,ROOT,q.y2,n2,0)
    spot(SKULL,NAPE,0,0,m.nape+.1*breath) level(SKULL,ROOT,q.hy,q.hp,q.ht+.25*bank*air)
    -- The feathers of the neck stand up when the beast is angry, and they lie flat when the neck bends far.
    local puff=1+.22*q.puff
    stretch(NECK,puff,puff,1) stretch(NAPE,puff,puff,1)
    if puff>1 then stretch(BIB,puff,puff,1) end
    joint(JAW,SKULL,0,0,-1.5,0,.6*q.jaw,0)
    joint(EAR,SKULL,-.8,0,2.2,0,-.75*q.ear,0)
    spot(EYE,SKULL,0,0,0)
    if q.lid>.5 then Z[EYE]=0 end
    -- Legs.
    local cp,sp=cos(pitch),sin(pitch)
    local a,b=steps[g],steps[min(2,g+1)]
    local ba,bb=beats[g],beats[min(2,g+1)]
    for l=0,3 do
      local i,d=l<2 and -1 or 1,l%2==0 and 1 or -1
      local w=t-ba[l+1]-(bb[l+1]-ba[l+1])*v
      local x=(curve(a.x,w)+(curve(b.x,w)-curve(a.x,w))*v)*leg*gait
      -- A hind paw rises less in a gallop, so that the leg does not fold up to the hip.
      local h=max(0,curve(a.z,w)+(curve(b.z,w)-curve(a.z,w))*v)*leg*gait*(i<0 and 1-.32*fast or 1)
      local lift=min(1,h/3)
      local rest=i*d*1.2*(1-gait)
      local sx=i<0 and -7.4 or 7
      local hx,hy=sx+(i<0 and arch*1.6 or -arch*.7),d*3
      -- The shoulder of a cat rises over the leg that carries it.
      local hz=z-hx*sp-.6+(i>0 and .7*gait*slow*cos(TAU*(w-.3)) or 0)
      hx=hx*cp+q.x
      h=(i<0 and m.heel or m.foot)+h
      local y=d*(3.5-gait*(.9*slow+.5*fast))
      -- The part of a step that goes to the side.
      local out=x*round*i*.92
      x,y=x*(on-d*round*.38),y+out
      if i<0 then
        x=sx-.4+(rest+x)+q.g0+d*q.g1
        x,h=x+(hx+q.gx-x)*q.gw,h+(hz+q.gz-h)*q.gw
        -- The heel of a hind leg rises before the paw leaves the ground.
        local e,tip=q.heel+.5*lift*(1-q.gw),lift*.8*(1-q.gw)+q.gp*q.gw*m.toe
        local side=q.wide
        y=y+d*side
        local kx,kz=x-m.cannon*sin(e),h+m.cannon*cos(e)
        local ux,uz,ax,az=bend(hx,hz,kx,kz,m.thigh,m.shank,1)
        -- The knee of a body that lies down stays on the ground.
        uz=max(uz,2-90*air)
        x,h=x+ax-kx,h+az-kz
        joint(UPPER+l,BASE,hx,hy,hz,0,atan2(hx-ux,hz-uz),0)
        joint(LOWER+l,BASE,ux,d*(3.4+side)+out*.5,uz,0,atan2(ux-ax,uz-az),0)
        spot(HOCK+l,BASE,ax,y,az)
        joint(PAW+l,BASE,x,y,h,d*side*.12,tip,0)
      else
        x=sx+.6+(rest+x)+q.f0+d*q.f1
        local c=q.fw
        x,h=x+(hx+q.fx+d*q.fs-x)*c,h+(hz+q.fz+d*q.fl-h)*c
        local tip,grip=lift*.9*(1-c)+q.fp*c,lift*.3*(1-c)+q.grip*c
        if d<0 and q.rw>0 then
          c=q.rw
          x,h,tip,grip=x+(hx+q.rx-x)*c,h+(hz+q.rz-h)*c,tip+(q.rp-tip)*c,grip+(q.rg-grip)*c
        end
        local kx,kz,ax,az=bend(hx,hz,x,h,6.4,7,-1)
        kz=max(kz,1.8-90*air)
        joint(UPPER+l,BASE,hx,hy,hz,0,atan2(hx-kx,hz-kz),0)
        y=y+d*q.fy*q.fw
        joint(LOWER+l,BASE,kx,d*(3.4+q.fy*q.fw*.6)+out*.5,kz,0,atan2(kx-ax,kz-az),0)
        joint(PAW+l,BASE,ax,y,az,0,tip,0)
        joint(TOES+l,PAW+l,0,0,0,0,grip,0)
      end
    end
    -- Tail. Each part turns a little more than the last one, and no part goes below the ground.
    local rx,rz=-7+arch*.7,q.rump-arch*.12
    local x,y,zt=q.x+rx*cp-4.4*cos(pitch+rz)+1.4*sin(pitch+rz),0,z-rx*sp+4.4*sin(pitch+rz)+1.4*cos(pitch+rz)
    local low=1.3-90*air
    if m.tail=='fan' then
      -- The feathers of the tail open in the air and close on the ground.
      joint(TAIL,BASE,x,y,zt,0,-q.tl*.7-.1,0)
      local open=.08+.2*min(1,q.open)
      for j=-2,2 do joint(FAN+j+2,TAIL,.6,j*.45,0,pi+j*open+q.tc*.4+.05*q.ts*sin(TAU*time*.5),0,-.12*j) end
    else
      -- The hair of a horse hangs down, and the tail of a cat ends in a bow.
      local tl,tb=q.tl,q.tb
      if m.tail=='hair' then tl,tb=tl*.75-.45,tb*.35-.1 end
      for i=0,5 do
        spot(TAIL+i,BASE,x,y,zt)
        local e,c=tl+tb*i,q.tc*(i+.5)+q.ts*(.1*sin(TAU*time*.5-i*.5)+.16*gait*sin(wave-i*.6))*(.4+.2*i)
        local l=m.link*cos(e)
        x,y,zt=x-l*cos(c),y+l*sin(c),max(low,zt+m.link*sin(e))
      end
      spot(TUFT,BASE,x,y,zt)
    end
    -- A rider leans with the whole roll of the body and with a part of its pitch. He sits more upright on a steep back.
    if p.ride then
      joint(SEAT,TRUNK,3.2,0,7,0,-pitch*min(.66,.5+.16*abs(pitch)),0)
      -- Rig.seat takes a mean of the root and the seat, so the root gets the same axes.
      local n=SEAT*12
      for j=0,8,4 do N[j],N[j+1],N[j+2]=N[n+j],N[n+j+1],N[n+j+2] end
    end
    -- In a turn the wings lean more than the body.
    local more=.28*bank*air
    wing(0,min(1,q.open+q.left),q.raise+more,q.sweep,q.twist,q.lag,air,q.slope)
    wing(1,q.open,q.raise-more,q.sweep,q.twist,q.lag,air,q.slope)
  end
  M.gryphon={build=build,move=move,held=.45,
    acts={'flinch','roar','threat','heavy','pounce','rear','kneel','sit','sleep','takeoff','land','dive','preen','look','shake','scratch','scream','claw','leap'},
    idle={{'look',2.6},{'preen',3.4},{'shake',1.1},{'look',2.2},{'scratch',2.4}}}
end

function P.cast(add,C)
  local function with(o,q) local t={} for k,v in pairs(o) do t[k]=v end for k,v in pairs(q) do t[k]=v end return t end
  local gryphon={model='gryphon',front='eagle',rear='lion',c=0xcb9450,belly=0xe2bd86,coat=0x8e5a2c,ruff=0x6e4322,hood=0xead0a0,hood2=0xd8b478,arm=0xb0763a,arm2=0xc48c48,mid=0x743f1e,mid2=0x854c26,tip=0x33201a,tip2=0x442a20,tuft=0x5a3520,beak=0xf0b22e,hook=0xd08a24,claw=0x2a2024,eye=0xffb01e,ears=true,k=1.3}
  local white=with(gryphon,{c=0xe9e7e2,belly=0xf6f4f0,coat=0xd9d8d6,ruff=0xb9bcc4,ruff2=0xf2f0ec,hood=0xf6f4ef,hood2=0xdcdde0,brow=0x74829a,arm=0xe4e3e0,arm2=0xf2f0ec,mid=0xb4bccb,mid2=0xc4cad6,tip=0x4a5d7e,tip2=0x5b7092,tuft=0x4a5d7e,beak=0xe0b85a,hook=0x8a7a5a,claw=0x2c3040,eye=0x5ad0ff,tailEnd='fan',k=1.34})
  local hippogriff={model='gryphon',front='eagle',rear='horse',c=0x74706d,belly=0x98948f,dapple=0xbdb9b2,sock=0x3e3a38,coat=0xa9a6a2,ruff=0x74716f,ruff2=0xc6c3be,hood=0xdfdcd6,hood2=0xbcb9b4,brow=0x57534f,mane=0x5a5654,mane2=0x7a7673,arm=0xb4b1ac,arm2=0xc9c6c0,mid=0x7a7775,mid2=0x8a8784,tip=0x33302f,tip2=0x423e3c,tuft=0x45403d,hair2=0x8d8781,beak=0xe6a83a,hook=0x6a5a48,claw=0x292426,eye=0xff8a2a,k=1.32}
  local tiger={model='gryphon',front='tiger',rear='tiger',c=0xdd8430,belly=0xf3ddb4,bib=0xf8ead0,hood=0xe08a34,stripes=0x2a1a1a,mane=0x2a1a1a,mane2=0x54281a,arm=0x9c2c22,arm2=0xb03c2a,mid=0x6e1c1c,mid2=0x7e2420,tip=0x2c0e14,tip2=0x3c1418,tuft=0x2a1a1a,claw=0x2a1a1a,eye=0x9cff5a,k=1.32}
  add('gryphon','gryphon',gryphon,120,100) add('gryphon_white','gryphon',white,120,100)
  add('hippogriff','gryphon',hippogriff,120,100) add('winged_tiger','gryphon',tiger,120,100)
  local gear={saddle=0x7b4127,cloth=0x2c5a84,trim=0xe0b040}
  local green={saddle=0x5e4630,cloth=0x2f6a52,trim=0xd8d2b4}
  add('gryphon_saddled','gryphon',with(gryphon,gear),120,100) add('hippogriff_saddled','gryphon',with(hippogriff,green),120,100)
  -- The hero rides these bodies. A mount gets its row in the data when its story part exists.
  C.mounts.gryphon=with(C.gryphon_saddled.o,{ridden=true}) C.mounts.hippogriff=with(C.hippogriff_saddled.o,{ridden=true})
  C.mounts.gryphon_white=with(white,{saddle=0x54443c,cloth=0x7a2f3c,ridden=true})
end

function P.motion(T) T.clocks.gryphon=.33 end
return P
