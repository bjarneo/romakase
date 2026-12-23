-- The pirates of Pearl Cay. They stand with bent knees and wide feet, as on a deck, and they roll from side to side when they walk.
-- These options of a look belong to this plan:
--   man, woman   the build of the body. age is 1 to 3 for a child.
--   peg          the right leg below the knee is of wood          hook   the left hand is a hook, with the colour of its cup
--   patch        a patch over the left eye                        ring   a ring of gold in each ear
--   ink          the colour of the tattoos on bare arms           grin   the teeth show at all times
--   bird, wing   the colours of a parrot on the left shoulder     pistol a small hand cannon in the sash. The left hand draws it.
--   load         what this pirate carries in the movement carry: keg, chest or sack
--   haul         what the hands hold all the time: crate, keg, sack, mug or empty. The rules of the island set it.
--   ladle        the spoon of a cook in the right hand
return function(M,K)
  local B,W,Rig,Clothes,Arms=K.B,K.W,K.Rig,K.Clothes,K.Arms
  local Z=Rig.Z
  local limb,ball,egg,tri,quad,dot,bond,box=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond,Rig.box
  local joint,spot,aim,stretch=Rig.joint,Rig.spot,Rig.aim,Rig.stretch
  local sin,cos,pi,max,min,abs,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor
  local TAU=2*pi
  local ease,hump,with,loop,on=K.ease,K.hump,K.with,K.loop,K.on
  local HIP,CHEST,HEAD,SHIN,FOOT,ARM,FORE,HAND,TOOL=K.HIP,K.CHEST,K.HEAD,K.SHIN,K.FOOT,K.ARM,K.FORE,K.HAND,K.TOOL
  local PEG,LIP=22,28
  local BIRD,GUN,GLASS,MUG,ROPE,DIE,LOAD,OAR,SMOKE,CHAIN,ROD=144,148,149,150,151,153,155,156,157,160,166
  local ink,wood,oak,iron,gold=K.ink,0x9a6236,0x6a4024,0x4a4a5a,0xf0b93a

  local ages={{.76,.78,.82},{.84,.86,.88},{.93,.94,.95}}
  local function measure(m,o)
    K.measure(m,o,{hip=15.4,shin=6.5,sh=26.6,arm=6.5,w=o.woman and .87 or .95,up=.2,ahead=.35,age=o.age and ages[o.age]})
  end

  -- Shapes ---------------------------------------------------------------------------
  local function face(s,o,m)
    local hr=2.78*(o.head or 1)
    local skin=o.skin
    local deep=floor(skin/65536)<0xa0
    s.node=HEAD
    egg(s,0,0,0,hr,hr*.95,hr*1.04,skin)
    limb(s,.5,0,-1,1.3,0,-2.1,hr*.76,o.woman and 1.1 or 1.4,skin)
    -- A nose that the sun knows well.
    ball(s,hr*1,0,-.35,o.woman and .55 or .75,o.nose or skin)
    for d=-1,1,2 do
      if d<0 or not o.patch then
        -- Dark skin needs the white of the eye.
        if deep then dot(s,hr*.86,d*hr*.42,.45,0xf8f0e4,1.6,2,2) end
        dot(s,hr*.88,d*hr*.4,.45,ink,2,deep and 1 or 2,2)
        if not o.woman then dot(s,hr*.86,d*hr*.42,1.25,o.brow or o.hair or 0x3a2420,2.4,1,2) end
      end
      if o.ring then dot(s,-.1,d*hr*.98,-1.4,gold,2,2,2) end
    end
    if o.patch then
      dot(s,hr*.86,hr*.42,.5,ink,3,3,3) limb(s,hr*.86,hr*.46,1.2,.2,-hr*.92,2.1,.36,.36,ink) limb(s,hr*.86,hr*.5,.9,-.4,hr*.98,.9,.36,.36,ink)
    end
    if o.grin then dot(s,hr*.92,0,-1.6,o.lips or 0xb03838,2.6,2,3) dot(s,hr*.94,0,-1.4,0xfff8e8,3,1,2) elseif o.lips then dot(s,hr*.92,0,-1.5,o.lips,1.8,1,1) end
    s.node=LIP egg(s,0,0,0,.6,1,1.15,0x5a1a24)
    m.hr=hr
  end
  -- A parrot. body, tip, head and tail are the nodes of its body, of the tips of its wings, of its head and of its tail.
  function K.parrot(s,o,n)
    local a,b,c=o.bird,o.wing or 0x2f8ad0,o.tail or 0xf0c33a
    s.node=n
    limb(s,0,0,.9,.5,0,3.6,1.55,1.35,a) egg(s,.7,0,1.6,1.1,1.2,1.5,c)
    limb(s,-.6,0,.4,-2.2,0,-3.4,1,.4,b) limb(s,-.7,.3,0,-1.9,.2,-5,.6,.2,a)
    for d=0,1 do local y=1-2*d bond(s,n,0,y*1.2,3.2,n+1+d,0,0,0,1.05,.45,b) end
    s.node=n+3
    ball(s,0,0,.2,1.6,a) limb(s,1.1,0,.4,2.4,0,-.7,.95,.2,0x2a2430)
    for y=-1,1,2 do dot(s,.9,y*1.1,.7,0xffffff,2,2,2) dot(s,1.1,y*1.2,.7,ink,1,1,3) end
  end
  local function parrot(s,p,n,up,run,sing)
    -- up opens the wings. sing moves the head with a song.
    -- A dead bird does not look around.
    local t=p.fall>0 and 0 or p.time
    local beat=sin(TAU*((t*8)%1))
    local z=up*(3+3.4*beat)
    for d=0,1 do local y=1-2*d spot(n+1+d,n,-1.4-1.4*up*(1-.4*beat),y*(1.5+up*4),-.2+z) end
    joint(n+3,n,.7,0,5.2,.8*sin(TAU*t*.5)*(1-up),.12*sin(TAU*t*2)-.1*up+sing*.3*sin(TAU*t*4),.3*sin(TAU*t)*(1-up)+sing*.3*sin(TAU*t*2))
  end
  K.perch=parrot

  local load={}
  function load.keg(s,_)
    limb(s,0,-3,0,0,3,0,3,3,wood) limb(s,0,-1.2,0,0,1.2,0,3.35,3.35,0xb07844)
    for d=-1,1,2 do egg(s,0,d*2.1,0,3.45,.5,3.45,iron) egg(s,0,d*4.9,0,2.3,.7,2.3,0xc89458) end
  end
  function load.crate(s,_)
    box(s,0,0,0,6,8,5.6,0xa9713c)
    for d=-1,1,2 do limb(s,3.1,d*3.7,-2.6,3.1,d*3.7,2.6,.55,.55,oak) limb(s,3.1,-3.7,d*2.6,3.1,3.7,d*2.6,.55,.55,oak) end limb(s,3.2,-3.4,-2.3,3.2,3.4,2.3,.45,.45,0x8a5630)
  end
  load.chest=function(s)
    box(s,0,0,-1,5.6,8,4.2,0x8a5630) limb(s,0,-3.4,1.2,0,3.4,1.2,2.7,2.7,0x9a6236)
    for d=-1,1,2 do limb(s,2.9,d*2.8,-2.8,2.9,d*2.8,1.2,.55,.55,gold) end
    limb(s,2.9,-3.8,1,2.9,3.8,1,.5,.5,gold) egg(s,3.2,0,.6,.5,1,1.2,gold)
  end
  function load.sack(s) egg(s,0,0,-.6,3.2,3.9,3.6,0xc9a878) limb(s,-.3,0,2.8,-.6,0,4.6,1.5,.95,0xc9a878) egg(s,-.4,0,3.3,1.5,1.5,.5,0x7a4a2c) end

  local function shapes(s,o,m,t)
    local f=o.woman
    K.body(s,o,t,{thigh=2.5,knee=1.75,ankle=1.35,foot=1.4,arms=(f and 1.45 or 1.72),neck=1.5,hips=f and 4.4 or 4.1,waist=f and 2.9 or 3.4,chest=f and 5 or 5.4})
    face(s,o,m)
    local w=m.w
    if o.belly then bond(s,HIP,1.9*w,0,3.4,CHEST,2*w,0,-4.6,3.6*w,3.2*w,t.shirt or o.shirt or o.skin) end
    Clothes.wear(s,o,t)
    if o.ink then
      -- Simple lines on the bare arms: a ring, and a wave.
      local ar=1.72*(o.arm or 1)
      for i=0,1 do
        if (t.sleeve or o.sleeve or t.shirt or o.shirt or o.skin)==o.skin then s.node=ARM+i for j=0,1 do egg(s,m.arm*(.42+.2*j),0,0,.28,ar*1.16,ar*1.16,o.ink) end end
        s.node=FORE+i for j=0,1 do limb(s,m.arm*(.2+.2*j),ar*.75,-.5,m.arm*(.4+.2*j),ar*.75,.5,.5,.5,o.ink) end
      end
    end
    if o.peg then
      s.node=SHIN+1 egg(s,0,0,-.9,2.1,2.1,1.5,0x5a3a26) limb(s,0,0,-2,0,0,-3.2,1.3,1.1,0xb98a58)
      bond(s,SHIN+1,0,0,-2,PEG,0,0,0,1.25,1,0xb98a58) bond(s,PEG,0,0,.3,PEG,0,0,-.6,1.35,1.35,iron)
    end
    if o.hook then
      s.node=HAND limb(s,-1.6,0,0,.4,0,0,1.7,1.9,o.hook==true and 0x5a3a26 or o.hook) egg(s,.7,0,0,.5,1.9,1.9,gold)
      limb(s,.8,0,0,3,0,0,.65,.65,0xd4dcea) limb(s,3,0,0,4.6,0,1.5,.65,.6,0xd4dcea) limb(s,4.6,0,1.5,3.8,0,3.4,.6,.5,0xd4dcea) limb(s,3.8,0,3.4,2.2,0,3.4,.5,.1,0xf4f8ff)
    end
    if o.weapon then
      Arms.arm(s,o)
      if o.weapon~='cross' and o.weapon~='mace' then K.streak(s,m.held.tip,m.held.streak or 0xf0f8ff,o.plume) end
    elseif o.ladle then s.node=TOOL limb(s,-2,0,0,10,0,0,.55,.55,0x8a5630) egg(s,11,0,-.9,1.9,1.7,1.4,0x8a92a4) m.armed=true end
    if o.pistol then
      s.node=GUN
      limb(s,-2.2,0,-1.4,.2,0,.2,1.05,1,0x7a4a2c) limb(s,.2,0,.4,7.4,0,.5,1.25,1.05,o.pistol==true and 0x78829a or o.pistol) limb(s,7.2,0,.5,8.6,0,.5,1.05,1.75,gold) dot(s,9.2,0,.5,ink,2,2,2) egg(s,1.6,0,.5,.5,1.5,1.5,gold)
    end
    if o.bird then K.parrot(s,o,BIRD) end
    -- Things that show in a movement only.
    if not o.age then
      s.node=MUG limb(s,0,0,-1.7,0,0,1.7,1.6,1.75,wood) egg(s,0,0,2.1,1.7,1.7,.8,0xfff4dc)
      local what=o.haul or o.load
      if load[what] then s.node=LOAD load[what](s) end
      if not o.plume then s.node=OAR limb(s,-6,0,0,22,0,0,.75,.65,0xb98a58) limb(s,21,0,0,29,0,0,1.6,1.9,0xd0a468) end
    end
    s.node=GLASS limb(s,0,0,0,3.4,0,0,.95,1.1,oak) limb(s,3.4,0,0,8,0,0,1.25,1.45,gold)
    bond(s,ROPE,0,0,-3,ROPE+1,0,0,0,.6,.6,0xd8b878) s.node=ROPE ball(s,0,0,-4,1.05,0xc09a5a)
    if not o.plume then for i=0,1 do s.node=DIE+i box(s,0,0,0,1.9,1.9,1.9,0xfff8e8) end end
    if o.weapon=='mace' then for i=0,5 do s.node=CHAIN+i egg(s,0,0,0,1.5,i%2==0 and .5 or 1,i%2==0 and 1 or .5,0x8a92a4) end end
    if o.weapon=='cross' then s.node=ROD limb(s,-12,0,0,3,0,0,.55,.55,0xd0a468) end
    if o.weapon=='cross' or o.pistol then
      -- The fire of a shot, and two clouds of smoke.
      s.node=SMOKE limb(s,0,0,0,6.4,0,0,2.6,.3,0xffb040,true) ball(s,1,0,0,2.4,0xfff4b0,true)
      for i=1,2 do s.node=SMOKE+i ball(s,0,0,0,2,0xe4e0e8,true) ball(s,-1.8,1,1.2,1.6,0xc4c0cc,true) end
    end
  end

  -- Movements ----------------------------------------------------------------------------
  local wide={fl={2.2,1.5},fr={-1.8,1.5}}
  local free={r={-1.24,.84,-1.7,.45},l={-1.24,.84,1.7,.45}}
  -- How a pirate holds a weapon at rest: a blade lies on the shoulder.
  local carry={
    blade={r={-.62,.5,-1.12,.55},l={-1.12,.66,1.35,.8},tool={2.15,-.06,0}},
    cannon={r={-.86,.5,-.9,.5},l={-.62,.6,.1,.3},tool={2.36,-.12,0}},
    chain={r={-1.18,.84,-1.75,.4},l={-1.12,.66,1.35,.8},tool={-1.2,-.1,0}},
    ladle={r={-.8,.62,-1.3,.4},l={-1.12,.66,1.35,.8},tool={1.1,.1,0}},
  }
  local held={r={-.72,.78,-.95,.2},l={-.72,.78,.95,.2}}
  local function stance(o)
    if o.haul=='mug' then return {r={-1.24,.84,-1.7,.45},l={-.62,.6,1.05,.35}},nil end
    if o.haul and o.haul~='empty' then return held,'load' end
    local kind=o.ladle and 'ladle' or o.weapon=='cross' and 'cannon' or o.weapon=='mace' and 'chain' or o.weapon and 'blade'
    return kind and carry[kind] or free,kind
  end
  local function base(o) return with(with(wide,stance(o)),{hip=-1.7,fore=.3,lean=.07,nod=-.05,cock=o.grin and .08 or 0}) end
  -- A hand cannon at the hip. Both hands hold it.
  local function level(t) return with({hip=-3.2,fore=.6,lean=.14,nod=-.02,turn=.12,r={-1.0,.46,-1.05,.55},l={-.5,.8,-.55,.25},tool={.02,.03,0},fl={4.4,.6},fr={-3.8,1}},t) end
  -- A pistol in the left hand. The left shoulder goes first.
  local function point(t) return with({hip=-2.4,fore=-.4,lean=-.02,turn=-.75,yaw=-.35,gaze=.2,cock=.05,l={.06,.94,2.35,.1},r={-1.3,.8,-1.9,.5},prop=1,fl={4.2,.4},fr={-3.4,1}},t) end
  local function moves(o,m)
    local _,kind=stance(o)
    local blade,cannon,chain=kind=='blade',kind=='cannon',kind=='chain'
    local loaded=kind=='load'
    local armed=blade or cannon or chain
    local T={}
    -- The deck moves below the feet, and the knees go with it.
    local function deck(s,c,t) t.left,t.side,t.hip,t.roll=.9*s,-.06*s,-1.7+.45*c,.02*s return t end
    T.rest=loop(8,function(s,c,u) return deck(s,cos(2*TAU*u),{gaze=.3*sin(TAU*u+1),cock=(o.grin and .08 or 0)+.05*c}) end)
    -- The walk rolls: each step takes the whole body to the side of its foot.
    T.walk=loop(8,function(s,c,u)
      local t={hip=-1.3+.7*cos(2*TAU*u),left=-1.5*s,side=.11*s,roll=-.05*s,turn=.14*c,lean=.08,gaze=-.1*c,cock=-.06*s}
      if not kind and not o.haul then t.r,t.l={-1.36+.5*c,.86,-1.75,.4},{-1.36-.5*c,.86,1.75,.4}
      elseif blade or kind=='ladle' then t.l={-1.36-.5*c,.86,1.75,.4}
      elseif chain then t.r,t.l,t.tool={-1.3+.35*c,.86,-1.75,.4},{-1.36-.5*c,.86,1.75,.4},{-1.2+.3*c,-.1,0} end
      return t
    end)
    -- The run is low and loud. The blade waves over the head.
    T.run=loop(8,function(s,c,u)
      local t={hip=-1.6+.8*cos(2*TAU*u),left=-1.2*s,side=.08*s,lean=.3,nod=-.2,turn=.2*c,r={-1.9+.75*c,.74,-1.5,.35},l={-1.9-.75*c,.74,1.5,.35}}
      if blade then t.r,t.tool={1.02+.1*c,.82,-1.2,.6},{1.35+.3*s,.1,0}
      elseif cannon then t.r,t.l,t.tool={-.95+.06*c,.5,-.95,.5},{-.5,.7,-.2,.3},{.75+.08*c,.5,0}
      elseif chain then t.r,t.tool={-1.2+.3*c,.8,-1.7,.4},{-2.3+.3*c,-.1,0}
      elseif kind=='ladle' then t.r,t.tool={1.02+.1*c,.82,-1.2,.6},{1.35+.3*s,.1,0}
      elseif loaded then t.r,t.l=nil,nil end
      return t
    end)
    if armed then
      T.alert=cannon and {level{hip=-2.4,tool={.3,.12,0},r={-1.05,.44,-.95,.55},l={-.42,.72,-.35,.25}}}
        or chain and {{hip=-3,lean=.18,turn=-.2,r={-.7,.7,-1.6,.5},l={-.8,.6,1.2,.6},tool={-.9,-.2,0},fl={3.8,.7},fr={-3.2,1}}}
        or {{hip=-3,lean=.18,turn=-.3,yaw=-.15,nod=-.04,r={-.42,.62,-1.45,.55},l={-.3,.7,1.8,.5},tool={.75,.35,0},fl={4,.6},fr={-3.4,1}}}
    end
    if blade then
      T.blow={
        {{hip=-1,lean=-.16,turn=-.6,yaw=-.3,r={1.7,.86,-1.1,.8},l={.1,.7,1.3,.4},tool={2.5,.05,0},fl={3.4},fr={-3,.6,.3}},
         {hip=-3.8,fore=3,lean=.36,turn=.35,yaw=.15,jaw=.6,r={-.3,.97,-.3,.1},l={-1.8,.8,1.9,.3},tool={-.45,.05,0},fl={-3,.4,.5},fr={5.4,.4}},
         {hip=-4.2,fore=2.8,lean=.44,turn=.7,yaw=.3,r={-.95,.92,.6},l={-1.9,.8,2,.3},tool={-1,.4,-.4},fl={-3,.4,.5},fr={5.4,.4}}},
        {{hip=-2.4,turn=.8,yaw=.35,lean=.02,r={-.3,.55,.9,.5},l={-1.3,.7,1.8,.4},tool={.3,2,-1.4},fl={-2.4,.4},fr={3}},
         {hip=-3,fore=1.8,turn=-.2,r={-.1,.97,-.9,.3},l={-1.7,.8,1.9,.4},tool={.02,-.1,-1.4},fl={-2.8,.4,.4},fr={4.4}},
         {hip=-2.4,fore=1,turn=-.9,yaw=-.4,lean=-.04,r={.15,.86,-2.2,.4},l={-1.1,.7,1.6,.5},tool={.3,-1.1,-1.3},fl={-2.8,.4,.4},fr={4.4}}}}
    elseif cannon then
      -- Close up, the stock is a club.
      T.blow={{{hip=-2,turn=-.7,yaw=-.35,lean=-.06,r={-.2,.5,-1.4,.6},l={-.3,.62,.2,.4},tool={1.5,.6,0},fl={3.6},fr={-3}},
        {hip=-3.2,fore=2.6,lean=.24,turn=.7,yaw=.2,r={-.1,.86,.5,.3},l={-.5,.6,1.3,.4},tool={1.9,1.1,.4},fl={-2.4,.4,.4},fr={4.6}},{hip=-2.8,fore=2,lean=.16,turn=.9,yaw=.3,r={-.2,.8,.8,.3},l={-.6,.6,1.5,.4},tool={1.7,1.2,.4},fl={-2.4,.4,.4},fr={4.6}}}}
    elseif chain then
      T.blow={{{hip=-1.4,lean=-.2,turn=-.7,yaw=-.3,r={2,.9,-1.2,.8},l={.2,.7,1.4,.4},tool={2.7,.1,0},fl={3.6},fr={-3.2,.6,.3}},
        {hip=-4,fore=3.2,lean=.46,turn=.4,yaw=.15,jaw=.7,r={-.25,.98,-.4},l={-1.8,.8,1.9,.3},tool={-.35,.05,0},fl={-3,.4,.5},fr={5.2,.6}},{hip=-4.2,fore=2.8,lean=.5,turn=.6,yaw=.2,r={-.9,.9,.3},l={-1.8,.8,1.9,.3},tool={-1.1,.2,0},fl={-3,.4,.5},fr={5.2,.6}}}}
    else
      -- A fist, and then the other one.
      local jab={{hip=-2.6,lean=.1,turn=-.5,yaw=-.25,r={-.7,.4,-1.1,.6},l={-.2,.5,.5,.4},tool=kind and {.8,0,0},fl={3.4},fr={-3}},
        {hip=-3,fore=2.4,lean=.24,turn=.5,yaw=.2,r={.12,.97,-.2,.2},l={-.6,.42,.8,.5},tool=kind and {.3,.1,0},fl={3.4},fr={-3,1,.5}},{hip=-2.8,fore=2,lean=.2,turn=.6,yaw=.2,r={-.05,.8,0,.3},l={-.6,.42,.8,.5},tool=kind and {.2,.1,0},fl={3.4},fr={-3,1,.5}}}
      T.blow=kind and {jab} or {jab,{K.mirror(jab[1]),K.mirror(jab[2]),K.mirror(jab[3])}}
    end
    -- The arms fly up, the body turns half around and falls on its back. Then the feet follow.
    -- The back is on the ground, and a wide trunk is thick.
    local flat=(3.9*m.w+(o.age and .4 or .2))/m.leg
    T.fall={{0,{}},{.18,{hip=-.6,fore=-1.6,lean=-.34,nod=-.4,turn=.4,jaw=.8,r={1.1,.9,-1.7,.4},l={.9,.9,1.8,.4},tool={1.6,-.4,0},fl={3,.4,-.3,1.4},fr={-2.6,1}}},
      {.36,{hip=-3,fore=-3,lean=-.5,nod=-.3,turn=.7,spin=.4,jaw=.8,r={.7,.95,-2,.3},l={.6,.95,2,.3},tool={.8,-.8,0},fl={5,.8,-.5,3},fr={-1,1}},1,1.4},
      {.62,{pz=flat+1.2,px=6,pitch=-1.42,hip=0,fore=-1,lean=-.12,nod=.2,turn=.2,spin=.6,r={.9,.98,-2.2,.2},l={.8,.98,2.2,.2},tool={-.2,-1.5,0},fl={7.4,1.4,-.6,3.4},fr={6,1.6,-.6,2}},1.6,.4},
      {.76,{pz=flat+.9,px=6,pitch=-1.44,hip=0,fore=-1,lean=-.1,nod=.1,turn=.2,spin=.6,r={1.2,.98,-2.6,.2},l={1.3,.98,2.8,.2},tool={1.3,-1.1,0},fl={3,1.6,-.5,1.6},fr={2,1.8,-.4}}},
      {.88,{pz=flat,px=6,pitch=-1.5,hip=0,fore=-1,lean=-.06,nod=0,cock=.3,turn=.2,spin=.6,r={1.62,.98,-2.7,.1},l={1.62,.98,3,.1},tool={1.62,-1,0},fl={.6,1.6},fr={0,1.9}}},
      {1,{pz=flat,px=6,pitch=-1.5,hip=0,fore=-1,lean=-.06,nod=0,cock=.4,turn=.2,spin=.6,r={1.62,.98,-2.7,.1},l={1.62,.98,3,.1},tool={1.62,-1,0},fl={.6,1.6},fr={0,1.9}},0,0}}
    T.flinch={{.22,{hip=-2.8,fore=-2.6,lean=-.34,side=.1,nod=-.2,jaw=.8,turn=.4,r={-1.7,.8,-2,.4},l={.4,.5,.6,.6},fl={-3.4,.8},fr={0,1.2,-.3,.6}}},{.5,{hip=-3.2,fore=-1,lean=.16,nod=.24,turn=.2,r={-1.4,.8,-1.8,.4},l={-.3,.5,.4,.5},fl={-3.4,.8},fr={0,1.2}}}}
    T.roar={{.16,{hip=-3.4,lean=.3,nod=.2,r=not cannon and {-1.2,.7,-1.6,.5} or nil,l=not cannon and {-1.2,.7,1.6,.5} or nil,tool=blade and {.6,.2,0} or nil}},
      {.34,{hip=-.8,lean=-.26,nod=-.36,jaw=1,r=cannon and {.5,.7,-1.1,.5} or {1.2,.95,-1.5,.5},l=cannon and {.7,.8,-.4,.5} or {-.1,.8,2,.5},tool=cannon and {1.5,.05,0} or armed and {1.5,-.1,0} or nil,fl={2.6,.8},fr={-2.4,1}}},
      {.68,{hip=-1.2,lean=-.22,nod=-.34,jaw=.9,r=cannon and {.45,.7,-1.1,.5} or {1.15,.92,-1.5,.5},l=cannon and {.65,.8,-.4,.5} or {-.2,.8,2,.5},tool=cannon and {1.45,.05,0} or armed and {1.6,-.1,0} or nil,fl={2.6,.8},fr={-2.4,1}}}}
    T.roar.more=function(C,u,g) C[W.gaze]=C[W.gaze]+.16*sin(u*44)*hump(u,.3,.38,.66,.8)*g C[W.tb]=C[W.tb]+.2*sin(u*40)*hump(u,.3,.38,.66,.8)*g end
    -- The strong blow comes with a jump, and both hands bring it down.
    local both=blade or chain
    T.heavy=cannon and {up={{.5,{hip=-2.4,turn=-1,yaw=-.5,lean=-.1,r={-.1,.5,-1.6,.6},l={-.2,.6,-.2,.4},tool={1.7,.9,0},fl={3.8},fr={-3.4}}},{1,{hip=-1,turn=-1.2,yaw=-.6,lean=-.18,r={.8,.6,-1.6,.8},l={.8,.62,-.4,.6},tool={1.9,1.1,0},fl={3.8},fr={-3.4,1,.3}}}},
        hit={hip=-4.4,fore=3.8,lean=.5,turn=.6,yaw=.2,jaw=.6,r={-.35,.92,.3,.2},l={-.6,.8,.9,.3},tool={2.6,.3,0},fl={-3.4,.4,.6},fr={6,.4}},back={{0,{hip=-4.6,fore=3.4,lean=.5,turn=.8,yaw=.3,r={-.7,.85,.6,.2},l={-.8,.8,1.1,.3},tool={2.3,.4,0},fl={-3.4,.4,.6},fr={6,.4}}},{.4,{hip=-3.6,fore=2.4,lean=.3,turn=.5,r={-.8,.7,-.2,.3},l={-.6,.7,.4,.3},tool={1.7,.3,0},fl={-3.4,.4,.6},fr={6,.4}}}}}
      or {up={{.45,{hip=-4.6,lean=.36,nod=-.2,turn=-.2,r={-1.4,.8,-1.3},l=both and {-1.2,.8,-.5} or {-1.4,.8,1.5},tool=kind and {-.8,.2,0},fl={2.4,.6},fr={-2,.6}}},
          {1,{hip=.8,lean=-.3,nod=-.16,jaw=.5,turn=-.1,r={1.85,.94,-.5,.8},l=both and {1.75,.92,.1,.8} or {1.6,.9,1.2,.8},tool=kind and {2.3,.04,0},fl={2.6,.4,.7,1.6},fr={-2.4,.4,.7,1.6}}}},
        hit={hip=-5.4,fore=4.4,lean=.7,nod=-.3,jaw=1,r={-.45,.96,-.2,.2},l=both and {-.5,.94,.2,.2} or {-.5,.94,.6,.2},tool=kind and {-.6,.02,0},fl={5.6,.7},fr={-5.2,.9,.9}},
        back={{0,{hip=-6,fore=4.4,lean=.8,nod=-.25,r={-.95,.95,-.1,.2},l=both and {-1,.93,.3,.2} or {-1.2,.9,1.4},tool=kind and {-.62,.04,0},fl={5.6,.7},fr={-5.2,.9,.9}}},{.45,{hip=-4.6,fore=3,lean=.5,r={-1,.9,-.6,.2},l=both and {-1.1,.86,.6,.3} or {-1.3,.9,1.6},tool=kind and {-.6,.04,0},fl={5.6,.7},fr={-5.2,.9,.9}}}}}
    -- The wide blow goes once around. The bosun lets out the chain.
    local round={hip=-3.4,lean=.12,nod=-.05,r={-.05,.98,-1.8,.3},l={-.1,.9,2.1,.4},tool=kind and {-.03,-.45,1.5},fl={3.2,1.2},fr={-3,1.2,.2}}
    T.sweep={up={{.6,with(round,{turn=-1,yaw=-.5,r={-.4,.86,-2,.3}})},{1,with(round,{turn=-1.15,yaw=-.6,r={-.25,.9,-2.1,.3}})}},hit=with(round,{turn=.2,jaw=.8}),back={{0,with(round,{turn=1,yaw=.45,r={-.15,.95,-.5,.3},tool=kind and {0,.7,1.4}})},{.4,with(round,{turn=.7,yaw=.3,hip=-2.6,r={-.4,.86,-.6,.3},tool=kind and {.2,.7,1}})}}}
    -- Shots ---------------------------------------------------------------------------
    if cannon then
      -- The gunner leans into the shot. The kick throws him back, and the barrel jumps up.
      T.shoot={up={{.4,level{hip=-3.6,lean=.2}},{1,level{hip=-3.8,lean=.22,nod=.06}}},hit=level{hip=-3.6,lean=.14,jaw=.5,rock=1},
        back={{0,level{hip=-2.2,fore=-4.2,lean=-.36,nod=.14,turn=-.1,jaw=.8,tool={.95,.05,0},r={-.8,.4,-1.2,.6},l={.25,.74,-.4,.4},fl={3,1,-.4,2.4},fr={-5.6,1.3,.2}}},{.22,level{hip=-4.4,fore=-4.6,lean=-.18,nod=.2,tool={.6,.05,0},fl={2.4,1},fr={-7,1.3,.3}}},{.6,level{hip=-3,fore=-2,lean=.02,tool={.3,.05,0},fl={2.4,1},fr={-5,1.3}}}}}
      T.throw=T.shoot
    elseif o.pistol then
      T.shoot={up={{.45,point{l={-1.1,.42,1.2,.6},turn=-.2,yaw=-.1}},{.75,point{l={.4,.86,2,.2}}},{1,point{}}},hit=point{rock=1,jaw=.3},back={{0,point{lean=-.2,fore=-2,l={.95,.8,2.1,.3},hip=-1.8,turn=-.9,fl={4.2,.4,-.2,1}}},{.25,point{lean=-.1,fore=-1.4,l={.5,.86,2.1,.3}}},{.6,point{l={-.3,.6,1.6,.5},turn=-.4}}}}
      T.throw=T.shoot
    else
      -- A bottle or a knife flies from the free hand.
      T.shoot={up={{.5,{turn=.5,yaw=.2,l={-.5,.6,1.5,.5}}},{1,{hip=-1.4,turn=.8,yaw=.35,lean=-.2,l={2.1,.8,1.6,.8},fl={-3,.6,.2},fr={3.4,.6}}}},hit={hip=-3,fore=2,lean=.28,turn=-.35,yaw=-.1,l={.25,.98,.4,.3},fl={-3,.6,.5},fr={3.4,.6}},back={{0,{hip=-3,fore=2,lean=.3,turn=-.6,yaw=-.2,l={-.6,.95,-.3,.2},fl={-3,.6,.5},fr={3.4,.6}}},{.4,{hip=-2.4,fore=1,turn=-.3,l={-1,.8,.8,.3}}}}}
      T.throw=T.shoot
    end
    -- The ball goes into the barrel, and the rod pushes it down three times.
    if cannon then
      local up={hip=-2.6,lean=.24,nod=.34,turn=.1,r={.2,.44,-.4,.9},l={-1.15,.8,.35,.3},tool={1.45,0,0},prop=1,fl={3,.9},fr={-2.4,1.1}}
      T.load={{.14,with(up,{prop=0})}}
      for i=0,2 do T.load[#T.load+1]={.24+i*.2,with(up,{r={.62,.6,-.35,.9}})} T.load[#T.load+1]={.34+i*.2,with(up,{hip=-3,r={-.05,.4,-.3,.8}}),1.4,0} end
      T.load[#T.load+1]={.86,with(up,{prop=0,nod=.1,tool={.8,0,0},r={-.7,.46,-.8,.5}})}
    end
    -- The hook goes around over the head and flies. Then both hands pull the chain in.
    T.hook={up={{.3,{hip=-2.4,lean=-.1,turn=-.3,nod=-.1,r={1.3,.9,-1.2,.7},l={-.3,.8,1.4,.3},tool=kind and {1.4,0,0},fl={3.4,.8},fr={-3.2,1.2}}},{1,{hip=-2,lean=-.2,turn=-.45,yaw=-.2,nod=-.1,r={1.5,.97,-1.1,.7},l={-.2,.86,1.3,.3},tool=kind and {1.5,0,0},fl={3.4,.8},fr={-3.2,1.2,.3}}}},
      hit={hip=-4.4,fore=3.6,lean=.46,turn=.45,yaw=.15,jaw=.9,r={.04,1,-.4,.2},l={-1.4,.8,1.8,.3},tool=kind and {.02,0,0},fl={-3.2,.6,.6},fr={5.4,.8}},
      back={{0,{hip=-4.2,fore=2.6,lean=.36,turn=.3,r={-.1,.98,-.3,.2},l={-.3,.9,.2,.2},tool=kind and {0,0,0},heave=1,fl={5.4,.8},fr={-3.2,.6,.3}}},{.2,{hip=-4.6,fore=-2.6,lean=-.36,turn=-.25,jaw=.8,r={-.3,.4,-.7,.4},l={-.16,.94,.3,.2},tool=kind and {.05,0,0},heave=.9,fl={5.4,.8,-.2},fr={-4,.8}}},
        {.38,{hip=-4,fore=-.4,lean=-.06,turn=.25,r={-.12,.94,-.2,.2},l={-.3,.42,.6,.4},tool=kind and {.05,0,0},heave=.6,fl={5.4,.8,-.2},fr={-4,.8}}},{.56,{hip=-4.4,fore=-2.6,lean=-.32,turn=-.25,jaw=.5,r={-.3,.42,-.7,.4},l={-.2,.9,.3,.2},tool=kind and {.05,0,0},heave=.25,fl={5.4,.8,-.2},fr={-4,.8}}},{.8,{hip=-2.6,lean=0}}}}
    if chain then T.throw=T.hook end
    -- On a rope through the air: the knees go up, and the blade points ahead. The feet land wide.
    local air={hip=0,lean=-.24,nod=-.1,jaw=.6,smile=1,roll=.08,l={1.62,.97,.5,.4},r=armed and not cannon and {.1,.92,-1.4,.2} or {-.6,.7,-1.4,.4},tool=blade and {.2,-.1,0} or cannon and {1.4,0,0} or nil,fl={5.6,.4,-.3,6.4},fr={2,.4,.4,4.6},rope=1}
    T.swing={up={{.18,with(air,{hip=-3.4,lean=.1,fl={2.4,.6},fr={-2.4,.8},l={1.3,.9,.6,.4}})},{.45,with(air,{pitch=.2,fr={-2.4,.4,.6,4}})},{.8,with(air,{pitch=-.34})},{1,with(air,{pitch=-.2,rope=1})}},
      hit={hip=-5.4,fore=1.6,lean=.42,nod=-.2,jaw=1,l={-.4,.9,2,.3},r=armed and not cannon and {-.5,.96,-.5,.2} or {-.9,.7,-1.2,.4},tool=blade and {-.6,.1,0} or cannon and {.6,.2,0} or nil,rope=0,fl={4.6,1.2},fr={-3.6,1.6}},
      back={{0,{hip=-6,fore=1.6,lean=.5,nod=-.2,l={-1,.9,2.1,.3},r=armed and not cannon and {-.9,.95,.1,.2} or nil,tool=blade and {-1,.3,0} or nil,fl={4.6,1.2},fr={-3.6,1.6}}},{.5,{hip=-3,lean=.16,fl={4,1.2},fr={-3,1.6}}}}}
    T.leap=T.swing
    -- At sea and on land ----------------------------------------------------------------
    local bench={hip=(6.6-m.hip)/m.leg,fl={7.6,.5,-.2},fr={7,.5,-.2},prop=1}
    local ahead,back=with(bench,{lean=.62,fore=.5,nod=-.34,r={-.35,.97,-.8,.1},l={-.35,.97,.8,.1},heave=0}),with(bench,{lean=-.34,fore=-.4,nod=.1,r={-.5,.44,-.85,.4},l={-.5,.44,.85,.4},heave=1})
    T.row={enter={{1,ahead}},stay={{0,ahead},{.14,with(ahead,{pull=1})},{.44,with(back,{pull=1}),.6,.4},{.56,with(back,{pull=0,hip=bench.hip+.2})},{.9,ahead,.5,0}},quick=48,rate=1}
    local kneeling={hip=(m.thigh+1.9-m.hip)/m.leg,fl={5,1},fr={-5,1.2,1.35}}
    -- The dice rattle beside the ear, and then they roll over the ground.
    local rattle=with(kneeling,{lean=.12,cock=-.14,nod=.04,r={.62,.6,-.8,.7},l={-1,.72,1.1,.4},palm=1})
    T.dice={enter={{1,rattle}},stay={{0,rattle},{.34,rattle},{.44,with(kneeling,{lean=.44,nod=.2,r={-.55,.95,-.3},l={-1,.72,1.1,.4},palm=.9}),1,1},{.5,with(kneeling,{lean=.5,nod=.28,r={-.6,.97,.1},l={-1,.72,1.1,.4},palm=.5})},{.7,with(kneeling,{lean=.42,nod=.36,r={-.8,.7,-.6,.3},l={-1,.72,1.1,.4},palm=.4,jaw=.4,smile=1})},{.86,with(kneeling,{lean=.2,nod=0,jaw=.6,smile=1,r={-.7,.95,.1,.2},l={-1,.72,1.1,.4},palm=0})}},quick=48,rate=1,
      more=function(C,u,g) C[W.ra]=C[W.ra]+.14*sin(u*TAU*9)*hump(u,-.1,0,.28,.36)*g end}
    -- A deep drink with the head far back. Then the arm wipes the mouth.
    T.drink={{.2,{l={-.2,.5,.7,.4},prop=1}},{.34,{lean=-.16,nod=-.5,l={.52,.42,.05,.75},prop=1}},{.62,{lean=-.26,nod=-.7,hip=-2.2,l={.66,.44,.03,.85},prop=1}},{.74,{nod=.02,l={-.4,.6,1,.4},prop=1,jaw=.6}},{.86,{nod=.06,cock=.1,l={.26,.42,.1,.8},prop=0}}}
    if o.haul=='mug' then for _,q in ipairs(T.drink) do q[2].prop=1 end end
    -- A song with one arm around a neighbour, who can also be nobody. The mug beats the time.
    T.sing={enter={{1,{r=not armed and {.05,.8,-2.3,.4} or nil,l={-.2,.6,1.1,.4},prop=1}}},stay={},quick=48,rate=.75}
    for i=0,15 do local a=TAU*i/16
      T.sing.stay[i+1]={i/16,{hip=-1.9+.5*cos(2*a),left=1.7*sin(a),side=.16*sin(a),roll=.05*sin(a),cock=-.16*sin(a),lean=-.06,nod=-.2+.08*cos(2*a),jaw=({1,.4,.9,.3,1,.6,.2,.7})[i%8+1],smile=1,prop=1,
        r=not armed and {.08,.84,-2.3,.4} or nil,l={.25+.28*cos(2*a),.62,1.25,.5}}}
    end
    -- A dance of the sea: the arms are folded, and the feet kick in turn.
    local fold={r={-.38,.46,.35,.7},l={-.5,.5,-.3,.7}}
    T.dance={enter={{1,with(fold,{hip=-2.6})}},stay={},quick=56,rate=.75}
    for i=0,15 do
      local a=TAU*i/16
      local beat=i%4
      local side=i%8<4 and 1 or -1
      local kick=beat==2 and 1 or beat==1 and .5 or 0
      local t=with(i<8 and fold or {r={-.95,.5,-1.9,.8},l={-.95,.5,1.9,.8}},{hip=-2.4+(beat==2 and 1 or beat==0 and -1.4 or 0),pz=beat==2 and 1.6 or 0,left=-side*.9,side=side*.08,cock=side*.1,nod=-.08,smile=1,jaw=beat==2 and .5 or .1,turn=side*.14})
      local step,rest={2+5*kick,1.2,-.6*kick,1+4.4*kick},{-1,.8,.2}
      if side>0 then t.fl,t.fr=step,rest else t.fr,t.fl=step,rest end
      T.dance.stay[i+1]={i/16,t}
    end
    -- A barrel on the shoulder, or a chest in both arms.
    local lift=o.load=='chest' and {hip=-2.4,lean=-.12,nod=-.06,prop=1,r={-.72,.78,-.95,.2},l={-.72,.78,.95,.2}} or {hip=-2.4,lean=.05,left=.7,side=-.12,cock=.2,prop=1,r={1.02,.56,-.95,.9},l={-1.05,.6,1.5,.8}}
    T.carry={enter={{.5,with(lift,{hip=-5,lean=.5,r={-1.2,.9,-.8},l={-1.2,.9,.8},prop=.3})},{1,lift}},stay={{0,lift},{.5,with(lift,{hip=-2.7})}},quick=12}
    local shout={hip=.2,lean=-.2,nod=-.34,jaw=1,smile=1,r=cannon and {.6,.7,-1.1,.5} or {1.4,.97,-1.2,.5},l=cannon and {.7,.8,-.4,.5} or {1.4,.97,1.2,.5},tool=cannon and {1.5,.05,0} or kind and {1.5,.05,0} or nil,fl={.6,.6,.5,2.2},fr={-.6,.6,.5,2.2}}
    if loaded then shout.r,shout.l=nil,nil end
    T.cheer={{.1,{hip=-4,lean=.2,nod=.1}},{.26,with(shout,{pz=3})},{.46,with(shout,{hip=-3.4,fl={2,1},fr={-2,1},r=not cannon and {.9,.8,-1.4,.5} or nil})},{.64,with(shout,{pz=3})},{.84,{hip=-3,nod=-.1,jaw=.4,smile=1}}}
    -- Asleep on the ground, with the legs out and the chin on the breast.
    local asleep={hip=(3.8-m.hip)/m.leg,fore=-3.4,lean=-.12,nod=.5,cock=.2,side=.08,lid=1,r={-1.35,.86,-1.3},l={-.95,.62,.25,.2},fl={8.4,1.2,-.7,.4},fr={7.6,2,-.6}}
    T.sleep={enter={{.6,with(asleep,{hip=(8-m.hip)/m.leg,fore=-2,lean=.3,lid=0,nod=.1})},{1,asleep}},stay={{0,asleep},{.4,with(asleep,{lean=-.2,nod=.36,jaw=.5})},{.8,with(asleep,{nod=.54,jaw=0})}},quick=20}
    local seat={hip=(3.8-m.hip)/m.leg,fore=-1.4,lean=.14,nod=-.02,r={-1.1,.8,-1.4,.3},l={-.62,.72,1,.4},fl={6.4,2,-.2},fr={4,2.6,.9}}
    T.sit={enter={{.6,with(seat,{hip=(8-m.hip)/m.leg,lean=.4})},{1,seat}},stay={{0,seat},{.3,with(seat,{gaze=.3,nod=-.1})},{.6,with(seat,{gaze=-.25,cock=.1})}},quick=16}
    -- The hands are up, and the weapon lies before the feet.
    local up={hip=-3.6,lean=-.06,nod=.1,r={1.05,.78,-1.7,.7},l={1.05,.78,1.7,.7},stow=1,fl={.8,.4},fr={-.6,.4}}
    T.yield={enter={{.4,{hip=-4.4,lean=.4,r={-.9,.95,-.6},stow=0}},{1,up}},stay={{0,up},{.3,with(up,{gaze=.24,hip=-3.9})},{.6,with(up,{gaze=-.24,nod=.02})}},quick=24}
    local bowed=with(kneeling,{lean=.16,nod=.3,r={-.7,.66,-.9,.3},l={-.8,.8,.5,.2},tool=kind and {-1.3,.1,0}})
    T.kneel={enter={{1,bowed}},stay={{0,bowed},{.5,with(bowed,{hip=kneeling.hip+.2})}},quick=8}
    -- The spyglass goes to the eye and finds the coast.
    local spy={hip=-2,lean=-.04,l={.3,.5,.38,.7},prop=1,cock=.05}
    T.look=o.glass==false and {{.2,{hip=-1.4,nod=-.06,l={.62,.46,.42,.85},gaze=.3}},{.5,{hip=-1.4,nod=-.06,l={.62,.46,.42,.85},gaze=.35,turn=.35}},{.8,{hip=-1.4,nod=-.06,l={.62,.46,.42,.85},gaze=-.35,turn=-.35}}}
      or {{.16,with(spy,{l={-.7,.6,1,.5},nod=.1})},{.3,spy},{.46,with(spy,{turn=.45,yaw=.1})},{.72,with(spy,{turn=-.45,yaw=-.1,nod=-.1})},{.84,with(spy,{turn=-.3,nod=-.05})}}
    T.whistle={{.24,{nod=-.1,lean=-.08,l={.42,.46,.06,.75}}},{.36,{nod=-.26,lean=-.2,hip=-1,jaw=.2,l={.44,.46,.05,.8}}},{.7,{nod=-.28,lean=-.2,hip=-1,jaw=.2,l={.44,.46,.05,.8}}}}
    T.scratch={{.24,{cock=.2,nod=.14,l={.92,.5,.8,.8}}},{.8,{cock=.2,nod=.1,l={.92,.5,.8,.8}}},more=function(C,u,g) C[W.la]=C[W.la]+.12*sin(u*70)*hump(u,.2,.28,.74,.84)*g end}
    T.fold=armed and {{.2,{hip=-1.2,lean=-.08,nod=.02,l={-.95,.5,1.9,.8}}},{.8,{hip=-1.2,lean=-.08,nod=-.06,gaze=.3,l={-.95,.5,1.9,.8}}}} or {{.2,with(fold,{lean=-.06})},{.5,with(fold,{lean=-.08,gaze=.3})},{.82,with(fold,{lean=-.06,gaze=-.2})}}
    T.shift={{.24,{left=2,side=-.1,hip=-2.4,cock=.08,fr={0,1,.3}},0,0},{.74,{left=2,side=-.1,hip=-2.4,cock=.08,fr={0,1,.3}},0,0}}
    T.stomp={{.3,{hip=-1.4,lean=-.1,left=1,fr={2.4,.8,.2,5},r={-1.1,.8,-2,.5},l={-1,.8,2,.5}}},{.44,{hip=-3.6,lean=.2,jaw=.7,fr={2.8,.8},r={-1.6,.84,-2,.4},l={-1.6,.84,2,.4}},2,0},{.7,{hip=-3,lean=.16,fr={2.8,.8}}}}
    T.raise={up={{1,{hip=-1,lean=-.16,nod=-.24,r=cannon and {.6,.7,-1.1,.5} or {1.45,.97,-1.1,.5},l=cannon and {.7,.8,-.4,.5} or nil,tool=kind and {1.5,.05,0},jaw=.5}}},hit={hip=-.6,lean=-.2,nod=-.3,jaw=1,r=cannon and {.7,.75,-1.1,.5} or {1.5,.99,-1.1,.5},l=cannon and {.8,.85,-.4,.5} or nil,tool=kind and {1.5,.05,0}},back={{0,{hip=-1.4,r=cannon and {.6,.7,-1.1,.5} or {1.3,.94,-1.2,.5},l=cannon and {.7,.8,-.4,.5} or nil,tool=kind and {1.5,.05,0}}}}}
    T.laugh={{.16,{lean=-.2,nod=-.3,jaw=1,smile=1,l={-.7,.46,.4,.6}}},{.34,{lean=.2,nod=.1,jaw=.8,smile=1,hip=-3,l={-.9,.5,.3,.6}}},{.52,{lean=-.24,nod=-.34,jaw=1,smile=1,l={-.7,.46,.4,.6}}},{.74,{lean=.12,nod=0,jaw=.7,smile=1,hip=-2.6,l={-1,.5,.4,.6}}},more=function(C,u,g) C[W.hip]=C[W.hip]+.5*sin(u*58)*hump(u,.06,.16,.8,.95)*g end}
    if o.age then
      T.hop={{.14,{hip=-4,lean=.3,nod=-.1}},{.32,{hip=.4,pz=4.6,nod=-.3,jaw=.8,smile=1,r={1.2,.9,-1.4,.5},l={1.2,.9,1.4,.5},fl={2,1.4,.3,3},fr={-2,1.4,.3,3}}},{.48,{hip=-3.4,lean=.2}},{.66,{hip=.4,pz=4.6,nod=-.3,jaw=.8,smile=1,r={1.2,.9,-1.4,.5},l={1.2,.9,1.4,.5},fl={2,1.4,.3,3},fr={-2,1.4,.3,3}}},{.84,{hip=-3.2,lean=.2}}}
      local low={hip=-6.4,lean=.5,nod=-.1,r={.3,.36,-.6,.6},l={.3,.36,.6,.6},fl={2,.6},fr={-2,.6,.6}}
      T.hide={enter={{1,low}},stay={{0,low},{.3,with(low,{hip=-4.4,gaze=.4,nod=-.3})},{.5,with(low,{hip=-4.4,gaze=-.4,nod=-.3})},{.64,low}},quick=24}
    end
    return T
  end

  local function show(n,k) Z[n]=k>.03 and min(1,k*1.4) or 0 end
  -- The movements in which the weapon is away.
  local away={dice=true,row=true,sleep=true,carry=true,dance=true,sit=true,kneel=false}
  local function place(s,p,C,D)
    local m,o=s.m,s.o
    local hr=m.hr
    local act,k=p.act,p.k or 0
    local jaw,prop=C[W.jaw],C[W.prop]
    spot(LIP,HEAD,hr*.9,0,-1.5-.45*jaw) stretch(LIP,1,1,max(.1,jaw)) Z[LIP]=jaw>.12 and 1 or 0
    if o.peg then spot(PEG,FOOT+1,.2,0,.1) Z[FOOT+1]=0 end
    -- The weapon: it is away in quiet movements, and it lies on the ground when the hands are up.
    if m.armed then
      Z[TOOL]=1
      if away[act] then Z[TOOL]=max(0,1-k*1.3) if Z[TOOL]<.05 then Z[TOOL]=0 end end
      local down=act=='yield' and C[W.stow] or 0
      if down>.02 then
        local x,y,z=B.where(TOOL)
        joint(TOOL,0,x+(9-x)*down,y+(-5-y)*down,z+(1-z)*down,1.1*down,0,1.5*down)
      end
    end
    if act=='hook' or act=='throw' and o.weapon=='mace' then
      -- The chain circles over the head three times. Then the hook flies, and the hands pull it back.
      local at=p.at or .55
      if at>=1 then at=.55 end
      if p.u<at then
        local g=ease(p.u/(at*.3))*k
        local a=-TAU*3*(p.u/max(.02,at))^1.3
        local lean=(1-g)
        aim(TOOL,HAND+1,0,0,.6,lean*.5+g*cos(a),g*sin(a),lean*.85+g*.16)
      elseif act=='throw' then
        -- The rules draw the chain and the hook of this throw.
        Z[TOOL]=0
      end
    end
    local gun=0
    if o.pistol then
      gun=(act=='throw' or act=='shoot') and prop*k or 0
      if gun>.3 then
        -- The barrel looks at the target, and after the shot it jumps up.
        local x,y,z=B.where(HAND)
        local g=ease((gun-.3)/.6)
        local u,v,w=B.along(HAND,0)
        aim(GUN,0,x,y,z,u+(1-u)*g,v*(1-g),w*(1-g)+1.2*p.follow*p.follow*p.follow)
      else joint(GUN,HIP,3.4*m.w,1.4*m.w,3.6,-.9,1.05,0) end
    end
    if o.weapon=='cross' then
      -- The rod goes into the barrel along its line.
      local k=act=='load' and prop*k or 0
      if k>.3 then
        local x=B.where(HAND+1,TOOL)
        spot(ROD,TOOL,max(14,x),0,0)
      end
      show(ROD,k>.3 and k or 0)
    end
    if o.weapon=='cross' or o.pistol then
      local shot=(act=='throw' or act=='shoot') and k or 0
      local t=p.follow
      local n,x=o.weapon=='cross' and TOOL or GUN,o.weapon=='cross' and 13 or 10
      if shot>0 and p.hit>.3 and t==0 then spot(SMOKE,n,x,0,0) Z[SMOKE]=1 else Z[SMOKE]=0 end
      for i=1,2 do
        if shot>0 and t>0 and t<.98 then
          local g=1-t
          -- The smoke stays in front of the place where the barrel ended at the shot. A pistol fires from the height of the shoulder, and a cannon from the hip.
          spot(SMOKE+i,0,(o.pistol and 25 or 19)*m.leg+i*2.6+7*g*i,(i==1 and -1 or 1.6)*(1+g*2)+(o.pistol and 0 or -3),(o.pistol and 24 or 17)*m.leg+g*(4+3*i)) Z[SMOKE+i]=max(.1,(.8+1.7*g)*min(1,t*3))
        else Z[SMOKE+i]=0 end
      end
    end
    if o.bird then
      local gait=p.pace*(1-p.fall)
      local up=min(1,gait*min(1,p.run)*1.1+p.hit+.5*p.wind+(act and act~='sit' and .5*k or 0))
      if p.fall>0 then up=1 end
      joint(BIRD,CHEST,-.4,5.3*m.w,1.9+up*1.1+p.fall*6,-.1,-.05-C[W.lean],-C[W.side])
      parrot(s,p,BIRD,up,0,on(p,'sing'))
    end
    if not o.age then
      local mug=o.haul=='mug' and 1 or (act=='drink' or act=='sing') and prop*k or 0
      show(MUG,mug)
      if mug>.03 then
        -- The mug stays level until the hand tips it to the mouth.
        local x,y,z=B.where(HAND)
        joint(MUG,0,x+1.2,y-.4,z+.8,0,act=='drink' and -1.5*ease((-C[W.nod]-.2)*3) or 0,0)
      end
      if load[o.haul] then joint(LOAD,CHEST,6.6,0,-5.4,0,-.05,0)
      elseif load[o.load] then
        local c=act=='carry' and prop*k or 0
        show(LOAD,c)
        if o.load=='chest' then joint(LOAD,CHEST,6.8,0,-4.8,0,-.05,0) else joint(LOAD,CHEST,-1.4,-3.6*m.w,5.4,pi/2,0,.12) end
      end
      if act=='row' and k>.3 then
        local x,y,z=B.where(HAND) local a,b,c=B.where(HAND+1)
        local g=C[W.heave]
        aim(OAR,0,(x+a)*.5,(y+b)*.5,(z+c)*.5,.28-.75*g,-1,-.16-.22*C[W.pull]) show(OAR,k)
      else Z[OAR]=0 end
    end
    if act=='look' and prop>.3 and o.glass~=false then joint(GLASS,HEAD,hr*.9,hr*.42,.5,0,-.02,0) show(GLASS,prop*k) else Z[GLASS]=0 end
    local r=C[W.rope]
    -- A state of 1 tells that the ship has a rope there.
    if r>.05 and p.extra~=1 then spot(ROPE,HAND,0,0,0) local x,y,z=B.where(HAND) spot(ROPE+1,0,x-4,y*.4,z+min(46,46*r)) Z[ROPE],Z[ROPE+1]=1,1 else Z[ROPE],Z[ROPE+1]=0,0 end
    -- The dice lie in the fist, and then they jump over the ground and stop.
    if act=='dice' and k>.5 then
      local g=C[W.palm]
      for i=0,1 do
        if g>.92 or g<.05 then Z[DIE+i]=0
        else
          local t=ease((.9-g)/.45)
          joint(DIE+i,0,10+t*(5+i*2.4),-1-i*2.6+t*(i*5-1.5),1+abs(sin(t*pi*2.5))*2.4*(1-t),t*4+i,t*pi*2,0) Z[DIE+i]=1
        end
      end
    elseif act=='throw' and o.haul=='empty' and p.follow>0 then
      for i=0,1 do local t=1-p.follow joint(DIE+i,0,9+t*(5+i*2),-1.5+i*3,1+abs(sin(t*pi*2.5))*2*(1-t),t*4+i,t*pi*2,0) Z[DIE+i]=1 end
    else Z[DIE],Z[DIE+1]=0,0 end
  end
  -- The hook flies far from the hand, and links of a chain hold it.
  local function last(s,p,C)
    if s.o.weapon~='mace' then return end
    local h=0
    if p.act=='hook' and p.k>.3 then h=max(C[W.heave],p.hit*(1-p.wind)) end
    if h<=.05 then for i=0,5 do Z[CHAIN+i]=0 end return end
    local d=34*h
    spot(TOOL,HAND+1,d,0,-1-5*h*(1-h)) K.clear(TOOL,0,s.m.front,s.m.rear,max(-s.m.deep,s.m.high),0,0)
    for i=0,5 do local u=(i+.5)/6 spot(CHAIN+i,HAND+1,d*u-1,0,-.6-(4*u*(1-u)*(1.2-h)*4)) Z[CHAIN+i]=min(1,h*2) end
  end
  local function whirl(s,p)
    if p.act=='sweep' then
      local at=p.at or 1
      return TAU*ease((p.u-(at<1 and at-.2 or .4))/.46),p.k or 0
    end
    return 0,0
  end
  local plan=K.plan{
    acts={'flinch','roar','heavy','sweep','throw','leap','shoot','load','hook','swing','row','dice','drink','sing','dance','carry','cheer','sleep','yield','look','sit','kneel','whistle','scratch','fold','shift','stomp','raise','laugh','hop','hide'},
    beats={sing=true,dance=true,row=true},
    measure=measure,draw=shapes,base=base,moves=moves,place=place,last=last,whirl=whirl,falls=1.05,gait={.94,26,120,3.6},
    idle=function(o)
      if o.age then return {{'look',2.6},{'hop',1.3},{'laugh',1.8}} end
      if o.haul=='mug' then return {{'drink',1.8},{'laugh',1.8},{'shift',3}} end
      return {{'look',3.4},{'scratch',1.8},{'shift',3,.24,.74}}
    end}
  M.pirate=plan

  -- The parrot as a creature of its own. It sits, it hops, and it flies when the look has fly or when the body is in the air.
  local bird={acts={'flinch','roar','fly','look','sing'},held=.25}
  function bird.build(s,o)
    s.m.size=o.k or 1.15
    s.m.stride={9,16,20,60,4}
    K.parrot(s,o,BIRD)
    s.node=BIRD for d=-1,1,2 do limb(s,.2,d*.7,-.2,.6,d*.8,-1.4,.35,.35,0x6a5a4a) end
    s.quick={fly=24,sing=16}
  end
  function bird.move(s,p)
    local up=max(s.o.fly and 1 or 0,min(1,(p.hop or 0)*1.5),on(p,'fly'),min(1,p.run))
    local hop=abs(sin(TAU*p.step))*p.pace*(1-up)
    local beat=sin(TAU*((p.time*8)%1))
    local fall=p.fall
    if fall>0 then up=0 end
    local low=hump(p.act=='look' and p.u or 0,.1,.3,.7,.9)*(p.k or 0)
    joint(BIRD,0,0,0,2+1.6*hop+up*(13-.8*beat)-.8*fall,0,-.15+.75*up*min(1,.4+p.run)+1.5*fall-.25*low,1.2*fall)
    parrot(s,p,BIRD,max(up,on(p,'flinch')*(1-(p.u or 0)),p.act=='roar' and .8*p.k*hump(p.u,.05,.25,.7,.95) or 0,.5*hop),0,on(p,'sing'))
    if fall>0 then for d=0,1 do spot(BIRD+1+d,BIRD,-1,(1-2*d)*4,1.4) end end
  end
  if jit then jit.off(bird.move) end
  M.parrot=bird
end
