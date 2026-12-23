-- The draugr: a dead warrior who guards his grave, and his chief with a helm and a long axe.
-- He falls on his back with collapse, lies there with lie, blinks faster with blink, and gets up with rise. While he lies on
-- the ground, a flinch or a fire moves him there, and he dies there. Only rise brings him back to his feet.
-- The rules set e.hold='lie' together with the movement collapse and take it away when they start rise. So no picture between
-- two movements shows him on his feet.
return function(M,kit,K)
  local Rig=kit.Rig
  local limb,ball,egg,tri,quad,bond=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.bond
  local joint,spot,stretch,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.Z
  local sin,cos,pi,max,min,abs,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt
  local TAU=2*pi
  local ease,hump,stroke,where,strand=K.ease,K.hump,K.stroke,K.where,K.strand
  local HIP,GUT,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND,TOOL,WORLD=K.HIP,K.GUT,K.CHEST,K.HEAD,K.THIGH,K.SHIN,K.FOOT,K.ARM,K.FORE,K.HAND,K.TOOL,K.WORLD
  -- Nodes of his own.
  local JAW,MAW,EYE,SHIELD,HAIR,BEARD,HEM,CLOTH,WISP=5,27,28,29,30,42,48,64,80
  local ink,bone=0x1a1026,0xe8dcc0
  local STRANDS,HEMS,WISPS=5,5,4

  -- Movements ---------------------------------------------------------------------
  local function movements(m,o)
    local axe=o.axe
    local function move(name,f)
      -- Both hands hold the long axe, and the shaft slips forward, so its end stays away from the body.
      if axe and f.own then for i=1,3 do local q=f[i] if q and q.tool and not q.bed then q.slip,q.grip=q.slip or 6,q.grip or q.l==nil and 6 or nil end end end
      K.move(m,name,f)
    end
    local function edge(u,p) return p.wind,p.hit,p.follow end
    local function free(t) if not axe then return t end end
    -- The normal blow falls from the right shoulder.
    move('blow',{own=true,curve=edge,
      {hip=.6,fore=-1.4,lean=-.2,turn=-.45,yaw=-.2,nod=-.1,r={2.1,.88,-1.4,.7},l=free{-.4,.7,.9},tool={2.9,-.3},fl={2.2,.2},fr={-2.4,.2,.3}},
      {hip=-2.4,fore=2.6,lean=.46,turn=.4,yaw=.1,nod=-.2,r={-.35,.98,-.2},l=free{-1.7,.7,1.9},tool={-.45,.1},fl={3,.2},fr={-3,.2,.5}},
      {hip=-3,fore=2.6,lean=.56,turn=.65,yaw=.2,r={-1.05,.92,.5},l=free{-1.9,.7,2},tool={axe and -.6 or -.95,.4},fl={3,.2},fr={-3,.2,.6}}})
    move('heavy',{own=true,curve=stroke,fast=44,
      {hip=1.2,fore=-1.4,lean=-.32,turn=-.1,nod=-.2,r={2.15,.95,-.3,.8},tool={3.6,0},grip=axe and 6 or 2.6,fl={2.6,.3},fr={-2.6,.3,.5}},
      {hip=-3.6,fore=3,lean=.78,turn=.1,nod=-.3,r={-.42,.97,-.1},tool={axe and -.55 or -.72,0},grip=axe and 6 or 2.6,fl={3.6,.4},fr={-3.4,.3,.6}},
      {hip=-4.4,fore=3,lean=.9,turn=.1,nod=-.2,r={-.85,.95,-.1},tool={axe and -.3 or -.5,0},grip=axe and 6 or 2.6,fl={3.6,.4},fr={-3.4,.3,.6}},
      {hip=.8,lean=-.07}})
    move('sweep',{own=true,curve=stroke,fast=50,
      {hip=-1.6,lean=.12,turn=-1.25,yaw=-.65,nod=.1,r={-.45,.8,-1.2,.4},l=free{-.6,.7,.9},tool={-.05,-1,1.5},fl={3,0},fr={-2.6,.5,.3}},
      {hip=-2.8,lean=.26,r={-.4,.98,-.4},l=free{-1.2,.7,1.8},tool={-.12,0,1.5},fl={.5,.5},fr={.5,.5}},
      {hip=-2.4,lean=.18,turn=1.25,yaw=.65,r={-.55,.88,.5},l=free{-1.8,.7,2.2},tool={-.1,1,1.5},fl={-2.4,.5,.2},fr={3.4,0}}})
    -- The left hand shoots forward, closes and pulls the foe to his chest.
    move('grab',{own=true,curve=stroke,
      {hip=-1.6,fore=-2.4,lean=-.12,turn=.75,yaw=.3,nod=.1,r={-1.7,.8,-1.6},l={-2.5,.5,1.4,.4},tool={-1,-.5},fl={-2.4,.3},fr={2,.4}},
      {hip=-3.6,fore=5.4,lean=.62,turn=-.7,yaw=-.2,nod=-.4,r={-2.3,.75,-1.9},l={.3,1.04,.1},tool={-1.6,-.4},fl={7,.2},fr={-4,.3,.7}},
      {hip=-1.6,fore=.6,lean=-.05,turn=-.1,nod=-.1,r={-1.8,.8,-1.7},l={.25,.5,-.1,.5},tool={-1.2,-.4},fl={3.4,.3},fr={-3,.3,.4}}})
    move('roar',{curve=function(u) return hump(u,0,.14,.18,.3),ease((u-.16)/.14),0,u>.24 and sin(u*80)*ease((u-.24)/.1) or 0 end,
      {hip=-2.6,lean=.5,nod=.5,r={-1.2,.75,-1.2},l={-1.2,.75,1.2},tool={-.9,-.2},slip=axe and 7 or nil},
      {hip=-.8,fore=1.6,lean=-.26,nod=-.42,r={-.75,.92,-2.6,.2},l={-.75,.92,2.6,.2},tool={-.2,-.8},fl={2,1.6},fr={-2,1.6}},nil,
      {side=.04,lean=.02,cock=.08}})
    move('flinch',{curve=function(u) return 1.2-.35*u,ease((u-.35)/.4) end,
      {hip=-1.2,fore=-2,lean=-.34,turn=.4,side=.1,nod=.35,cock=.3,r={-1.9,.85,-2.2},l={-.2,.8,1.6,.4},fl={2,.4},fr={-3,.6}},
      {lean=.1,nod=-.2}})
    -- He strikes at the flames on his chest, on his arm and on his head, and he turns from side to side.
    move('burn',{curve=function(u) local a=hump(u,0,.12,.8,.97) local w=.5+.5*sin(u*34) return a*w,a*(1-w),0,a*sin(u*70) end,
      {hip=-2,fore=.6,lean=.36,turn=.5,yaw=.2,side=-.14,nod=.2,cock=.2,r={-.5,.62,.6,.5},l={.4,.7,-.3,.6},tool={-1.2,-.5},fl={1.6,.9},fr={-2.2,1}},
      {hip=-.6,fore=-1.2,lean=-.22,turn=-.6,yaw=-.25,side=.16,nod=-.35,cock=-.25,r={-1.4,.9,-2.4},l={1.5,.62,.1,.9},tool={-.4,-1},fl={-2,1},fr={2.4,1.2}},nil,
      {side=.03,lean=.04}})
    -- The way to the ground and back. The three key poses of collapse are a step back, the seat and the bed.
    -- In the bed the face looks straight up, so the player sees the eyes from each side.
    local bed={bed=true,hip=(4.6-m.hip)/m.leg,fore=2,lean=-1.5,nod=o.helm and -1.2 or -1.1,cock=.12,r={-.3,.93,-2.1},l=o.axe and {-.3,.93,2} or {-.16,.42,-.1},tool={.02,-.42,o.axe and 1.5 or 1.2},
      fl={16.5,.9,-1.1},fr={15,1.7,-.8}}
    local seat={bed=true,hip=(4.8-m.hip)/m.leg,fore=.4,lean=.24,nod=.32,r={-1.15,.96,-1.8},l={-.5,.7,1.2},tool={-.1,-.7},fl={15,.8,-1.1},fr={13.5,1.6,-.6}}
    move('collapse',{own=true,curve=function(u)
        local a,b,c=ease(u/.16),ease((u-.18)/.26),ease((u-.46)/.24)
        return a*(1-b),b*(1-c),c,c*K.ring((u-.68)/.32,3) end,
      {hip=-3,fore=-3,lean=-.3,turn=.3,side=.12,nod=.5,cock=.2,r={.2,.9,-2.2,.3},l={.6,.9,1.8,.5},tool={.6,-.7},fl={3,.6},fr={-4,1}},
      seat,bed,{hip=1.4,lean=.1,nod=.1}})
    move('lie',{own=true,curve=function() return 1 end,bed})
    -- A hit and a fire on the ground. He does not get up, but the body shows them.
    move('struck',{own=true,curve=function(u) return 1,0,0,sin(u*pi) end,bed,nil,nil,{lean=.2,nod=.3,side=.08,hip=.6,l={w=0,.35,0,.1},fl={0,0,-.2,1.6}}})
    move('writhe',{own=true,curve=function(u) local a=hump(u,0,.1,.86,1) return 1,0,a*(.5+.5*sin(u*46)),a*sin(u*27) end,bed,nil,
      {lean=.26,nod=.3,hip=.5,l={w=0,.6,0,.2},fr={-4,0,.3,2}},{side=.12,turn=.3,cock=.25,left=.6}})
    move('blink',{own=true,curve=function(u) return 1,hump(u,.3,.4,.9,1),0,sin(u*90)*hump(u,.3,.4,.9,1) end,bed,
      {nod=.18,r={w=0,.16,-.1,.2,.3},tool={w=0,.05,0}},nil,{side=.02,nod=.03}})
    -- He sits up like a board, pulls his feet below him and leans on his weapon. Then he stands.
    move('rise',{own=true,curve=function(u)
        local a,b,c=ease((u-.12)/.2),ease((u-.42)/.22),ease((u-.68)/.3)
        return 1-a,a*(1-b),b*(1-c),K.ring((u-.3)/.14,3)*(1-b) end,
      bed,seat,
      {bed=true,hip=(8.4-m.hip)/m.leg,fore=2.4,lean=.72,nod=.2,r={-.5,.86,-.5},l={-.9,.8,1},tool={axe and 1.2 or -1.05,-.1},fl={5.4,.6},fr={2.2,1.2,.25}},
      {lean=.08,nod=.12}})
    m.idle={{'jerk',1.1},{'hand',4,.24,.76},{'look',3.6}}
    -- The head hangs. It jerks up, as if he heard something.
    move('jerk',{curve=function(u) return hump(u,0,.09,.62,1),0,0,sin(u*60)*hump(u,.06,.1,.12,.4) end,
      {nod=-.62,lean=-.08,gaze=.3},nil,nil,{gaze=.12,cock=.1}})
    -- He looks at his left hand and turns it.
    move('hand',{curve=function(u) return hump(u,0,.22,.78,1),0,0,sin(u*22)*hump(u,.2,.3,.7,.8) end,
      {nod=.12,gaze=.5,cock=-.12,l={-.1,.72,.35,.2},lean=.04},nil,nil,{l={w=0,.05,.02,.1},nod=.04}})
    move('look',{curve=function(u) return hump(u,.04,.24,.36,.54),hump(u,.48,.68,.82,.98) end,
      {gaze=.85,turn=.16,nod=-.3,left=.4},{gaze=-.85,turn=-.16,nod=-.3,left=-.4}})
  end

  -- Shapes ---------------------------------------------------------------------
  local function build(s,o)
    local m=K.person(s,o,{hip=14.8,sh=25.6,shin=6.2,w=1.22,arm=6.3,long=20,
      r=o.axe and {x=4.6,y=-8.2,z=-9.4,dx=.1,dy=-.06,dz=1} or {x=3.4,y=-7.6,z=-12,dx=1,dy=.2,dz=-.52},l=o.axe and {x=2.4,y=8,z=-12} or {x=3.4,y=7.4,z=-10.6}})
    m.size=o.k or 1.1
    m.anger=true
    m.falls=1.3
    m.stride={22*m.leg,60*m.leg,62,96,2.2}
    m.mouth={HEAD,4,0,-2.6}
    -- The low points of the axe and of the sword, for K.ground.
    m.tips=o.axe and {18.4,0,-6.6,.4,16.2,0,-8.3,.4,8,0,-6.6,.4,15.4,0,0,1.6,13.4,0,3.4,.7} or {20.4,0,0,.8,16,0,0,1.6}
    local w=m.w
    local skin,mail,cloth=o.skin,o.mail,o.cloth
    -- Legs. The right one is the leg that he drags. Its boot is gone, and the bone of the shin shows.
    bond(s,THIGH,0,0,0,SHIN,0,0,0,3,2.4,cloth)
    bond(s,THIGH+1,0,0,0,SHIN+1,0,0,0,3,2.2,cloth)
    bond(s,SHIN,0,0,0,FOOT,0,0,0,2.3,2,o.wrap)
    s.node=FOOT
    egg(s,1.2,0,-.3,3.2,2,1.6,o.boots)
    bond(s,SHIN+1,0,0,0,FOOT+1,0,0,0,1.6,1.1,skin)
    bond(s,SHIN+1,1,.2,-1.2,FOOT+1,.8,.2,.8,.65,.55,bone)
    s.node=FOOT+1
    limb(s,0,0,-.5,2.6,.2,-1,1.3,.9,skin)
    -- Body.
    s.node=HIP
    egg(s,0,0,.6,3.7*w,4.1*w,3.2,cloth)
    bond(s,HIP,0,0,2,CHEST,-.3,0,-2,3.3*w,3.6*w,mail)
    s.node=GUT
    egg(s,2.4,0,-.2,4.5*w,4.7*w,4.9,mail)
    -- A dark row of rings on the belly.
    egg(s,2.4,0,-1.9,4.5*w,4.7*w,1.9,o.rings)
    s.node=HIP
    egg(s,.7,0,.4,4.1*w,4.5*w,1,o.belt)
    egg(s,5.8,0,-.1,.8,1.5,1.3,o.gold)
    s.node=CHEST
    egg(s,-.2,0,-1.6,3.7*w,5.3*w,4,mail)
    -- A hole in the mail with the ribs behind it.
    egg(s,2.6,-3.3,-3.7,2.9,3.1,3.4,ink)
    for i=0,2 do limb(s,3.3,-6.2+i*.1,-1.7-i*1.9,5.7,-1.6+i*.2,-2.5-i*1.9,.75,.65,bone) end
    -- The hem of the mail hangs in strips over the legs.
    for i=0,HEMS-1 do local a=(i-2)*.85 bond(s,HIP,cos(a)*3.4,sin(a)*4.1,.2,HEM+i,0,0,0,2,i%2==0 and .7 or 1.3,mail) end
    -- Arms: mail to the elbow, then bare skin with rings of gold.
    for i=0,1 do
      bond(s,ARM+i,0,0,0,FORE+i,0,0,0,2.5,2.1,mail)
      bond(s,FORE+i,0,0,0,HAND+i,0,0,0,1.8,1.5,skin)
      s.node=HAND+i ball(s,0,0,0,2,skin)
    end
    s.node=FORE+1 egg(s,3.2,0,0,.85,2.4,2.4,o.gold)
    s.node=ARM+1 egg(s,3.4,0,0,.85,3,3,o.gold)
    -- Head. The skin is tight, so the skull shows: an angry brow, dark holes around the eyes, cheeks and a row of teeth.
    s.node=HEAD
    egg(s,-.3,0,1,3.7,3.3,3.5,skin)
    egg(s,2.2,0,.35,1.6,2.8,o.helm and 1.6 or 1.35,ink)
    for d=-1,1,2 do
      limb(s,3.1,d*.25,1.25,2.2,d*2.7,2.5,.8,.75,skin)
      limb(s,1.9,d*2.5,-1,3.1,d*1.1,-1.35,.85,.65,skin)
    end
    egg(s,3.45,0,-.35,.5,.45,.75,ink)
    limb(s,2.9,-1.15,-2,2.9,1.15,-2,.55,.55,bone)
    s.node=MAW egg(s,0,0,0,2,1.8,1.2,ink)
    s.node=JAW
    egg(s,1.4,0,-2.7,2.1,2,1.1,skin)
    limb(s,3,-1,-2.2,3,1,-2.2,.5,.5,bone)
    s.node=EYE
    for d=-1,1,2 do ball(s,3.35,d*1.4,o.helm and .2 or .35,o.helm and .78 or .86,o.eye,true) end
    -- Hair and beard: strands of two parts. They leave the face free.
    s.node=HEAD
    if o.helm then
      -- A helm with an angry brow of gold, plates on the cheeks, and a crest that runs from the brow to the neck.
      egg(s,-.5,0,2.3,4,3.8,3.2,o.helm)
      limb(s,3.8,0,2.2,4.2,0,-1,.75,.6,o.gold)
      for d=-1,1,2 do
        limb(s,3.9,d*.4,1.7,2.7,d*3,2.9,.85,.8,o.gold)
        limb(s,2,d*2.9,.6,2.6,d*2.3,-3.2,1.2,.75,o.helm)
      end
      for i=0,4 do local a=.35+i*.52 egg(s,cos(a)*4-.6,0,sin(a)*3.6+2.8,1.5,.75,1.5,o.crest) end
    else egg(s,-1.6,0,2,3,3.3,2.9,o.hair) end
    for i=0,STRANDS-1 do
      local a=pi+(i-(STRANDS-1)/2)*.8
      bond(s,HEAD,cos(a)*2.8-.6,sin(a)*2.9,1.4,HAIR+i*2,0,0,0,1.5,1.2,o.hair)
      bond(s,HAIR+i*2,0,0,0,HAIR+i*2+1,0,0,0,1.2,.3,o.hair)
    end
    for i=0,2 do
      bond(s,JAW,2-abs(i-1)*.6,(i-1)*1.5,-3.3,BEARD+i*2,0,0,0,1.05,.9,o.hair)
      bond(s,BEARD+i*2,0,0,0,BEARD+i*2+1,0,0,0,.9,.25,o.hair)
    end
    if o.axe then
      -- A long axe with a broad blade.
      s.node=TOOL
      limb(s,-15,0,0,16.5,0,0,.95,.95,o.shaft)
      limb(s,-3,0,0,3,0,0,1.25,1.25,o.belt)
      limb(s,11.4,0,0,15.4,0,0,1.6,1.6,o.iron)
      local function edge(x,z) return {x,0,z} end
      quad(s,edge(11.8,-.6),edge(15,-.6),edge(18.4,-6.6),edge(8,-6.6),o.metal,.6)
      quad(s,edge(8,-6.6),edge(18.4,-6.6),edge(16.2,-8.3),edge(10.2,-8.3),0xe6eaea,.7,true)
      for d=-1,1,2 do limb(s,13.4-d*1.4,d*.5,-1.4,13.4-d*3.6,d*.35,-6.2,.7,.4,o.metal) end
      limb(s,13.4,0,1.4,13.4,0,3.4,1.1,.7,o.iron)
      K.streak(s,18)
      -- Fur on the shoulders, a ring of gold around the neck, and gold on the hem.
      s.node=CHEST
      for i=0,4 do local a=pi+(i-2)*.75 egg(s,cos(a)*3.4-.6,sin(a)*6.4,.9+(i%2)*.3,2.6,2.8,2.1,i%2==0 and o.fur or o.fur2) end
      egg(s,1.2,0,-.3,3.9,4.6,.8,o.gold)
      for i=0,HEMS-1 do s.node=HEM+i ball(s,.2,0,-.2,.95,o.gold) end
    else
      -- A wide old sword.
      s.node=TOOL
      limb(s,-2.4,0,0,2,0,0,.9,.9,o.belt)
      egg(s,-3.2,0,0,1,1.1,1.7,o.gold)
      limb(s,2.6,0,-2.6,2.6,0,2.6,.95,.95,o.gold)
      -- The blade is one wide piece, so no ink stands between its three capsules.
      local blade=#s.limbs
      for d=-1,1,2 do limb(s,3,0,d*.95,17.5,0,d*.45,1.35,1.05,o.metal) end
      limb(s,17,0,0,20.4,0,0,1.4,.25,o.metal)
      K.join(s,blade)
      -- Half of a round shield. One side is broken off.
      s.node=SHIELD
      local function rim(a,r) return {0,cos(a)*r,sin(a)*r} end
      for i=0,3 do local a=-1.75+i*.82 tri(s,{0,0,0},rim(a,7),rim(a+.82,7),i%2==0 and o.shield or o.plank) end
      tri(s,{0,0,0},rim(1.53,5.6),rim(2.1,3.6),o.shield)
      for i=0,2 do local a=-1.75+i*1.09 local p,q=rim(a,7),rim(a+1.09,7) limb(s,.2,p[2],p[3],.2,q[2],q[3],.85,.85,o.iron) end
      egg(s,.8,0,0,1.4,2.1,2.1,o.iron)
    end
    -- A torn cloak: two columns of cloth with four points of different length.
    local function c(i,j) return {0,0,0,CLOTH+j*4+i} end
    for i=0,1 do
      quad(s,c(i,0),c(i+1,0),c(i+1,1),c(i,1),i==0 and o.cloak or o.cloak2)
      quad(s,c(i,1),c(i+1,1),c(i+1,2),c(i,2),i==0 and o.cloak or o.cloak2)
      tri(s,c(i,2),c(i+1,2),{0,0,0,CLOTH+12+i},i==0 and o.cloak or o.cloak2)
    end
    -- The flames of a fire on his body. The breath of a roar takes the same shapes in another colour.
    m.wisp=#s.limbs
    for i=0,WISPS-1 do s.node=WISP+i limb(s,0,0,0,0,0,5,2.1,.4,0xff9a2a,true) end
    K.join(s,m.wisp)
    movements(m,o)
  end

  -- Movement ---------------------------------------------------------------------
  -- Return the movement of the skeleton for a picture. He stays on the ground from the end of a fall until he rises.
  -- p.lay keeps this between two pictures. p.lain is the last weight of the pose lie, and p.out tells that the rules let him go.
  local ground={blink='blink',flinch='struck',burn='writhe'}
  local function choose(s,p)
    local act,u,k=K.now(s,p,'collapse')
    if p.fall>0 then
      -- A death on the way to the ground goes on from that place, and a death on the way up goes back to the ground.
      local v,f=p.u1 or 0,p.fall
      if p.a1=='collapse' then return 'collapse',v+(1-v)*f,1 end
      if p.a1=='rise' then return 'rise',v*(1-ease(f/.7)),1 end
      if p.lay then return ground[p.a1] or 'lie',min(1,v+f*4),1 end
      return act,u,k
    end
    local was=p.lain or 0
    p.lain=0
    if act=='rise' then if u>.5 then p.lay=false end return act,u,1 end
    if act=='collapse' then
      -- He cannot fall again while he lies there.
      if p.lay and u<=.7 then return 'lie',1,1 end
      p.lay,p.out=u>.7,false
      return act,u,u>.3 and 1 or k
    end
    if act=='lie' then
      p.lain=k
      if k==1 then p.lay,p.out=true,false
      elseif p.lay then
        -- The weight falls slowly when nothing follows, and then he rises. It falls fast when another movement follows.
        if k<was then p.out=was-k<.07 elseif k>was then p.out=false end
        if p.out then return 'rise',1-k,1 end
      end
      if p.lay then return act,1,1 end
      return 'collapse',k*.99,min(1,k*5)
    end
    if act=='blink' then p.lay=true end
    if p.lay then
      if act then return ground[act] or 'lie',u,1 end
      -- One picture without a movement can come between blink and rise. It still shows him on the ground.
      if not p.out then p.out=true return 'lie',1,1 end
    end
    p.lay,p.out=false,false
    return act,u,k
  end
  -- The dragging walk. The left leg carries him for 62 parts of 100. The right one carries him for a short moment,
  -- and he pulls it behind him on its toes for the rest. t is the step, and g is the weight.
  local function limp(m,t,g)
    local L=m.leg
    local C=22*L
    -- A foot on the ground moves back with the speed of the ground. x and z are its place, and a is the pitch of the foot.
    local x,z,a=6.4*L-C*t,0,t>.5 and (t-.5)*4 or t<.06 and t*5-.3 or 0
    if t>=.62 then local v=(t-.62)/.38 x,z,a=(-7.24+13.64*ease(v))*L,3.4*sin(v*pi)*L,.48*(1-v)*(1-v)-.3*v end
    local fx,fy,fz=where(FOOT,0,0,0)
    K.leg(m,0,fx+(x-fx)*g,fy,fz+(1.8+z+(a>0 and 2.4*sin(a) or 0)-fz)*g,a*g,.1)
    local u=(t-.64)%1
    x,a=1.2*L-C*u,.1
    if u>=.33 then local v=(u-.33)/.67 x,a=1.2*L-C*.33*(1-v),.62*hump(v,0,.2,.85,1)+.1 end
    fx,fy,fz=where(FOOT+1,0,0,0)
    K.leg(m,1,fx+(x-fx)*g,fy-.9*g,fz+(1.8+2.2*sin(a)-fz)*g,a*g,-.55*g)
  end

  local function move(s,p)
    local m,o=s.m,s.o
    K.begin()
    local w=m.w
    local act,u,k=choose(s,p)
    local pace,wind,hit,follow=p.pace,p.wind,p.hit,p.follow
    local anger=p.anger or 0
    local down=act=='lie' or act=='blink' or act=='struck' or act=='writhe'
    -- He sinks to the side of the bad leg and pulls himself up again.
    local t=p.step
    local walk=pace*(1-p.run)*(k>0 and 1-k or 1)*(p.fall>0 and 0 or 1)
    if walk>0 then
      local v=t>.58 and sin(min(1,(t-.58)/.42)*pi)*walk or 0
      joint(0,0,-.6*v,-1.3*v,-1.1*v,0,.07*v,.13*v)
    end
    K.human(s,p,act,u,k)
    K.ground(m,TOOL,1,m.tips,o.axe and 15 or nil)
    if walk>0 then limp(m,t,min(1,walk)) end
    -- The head hangs until he sees a foe.
    local hang=(.36-.3*anger)*max(0,1-wind-hit-follow)*(k>0 and act~='flinch' and 1-k or 1)
    if hang>0 then joint(HEAD,HEAD,1.1*hang,0,-1.2*hang,0,hang,0) end
    local jaw=0
    if act=='roar' then jaw=ease((u-.14)/.14)*k elseif act=='heavy' or act=='grab' then jaw=(.35*wind+.6*hit+.3*follow)*k
    elseif down or p.fall>0 then jaw=.35 elseif act=='burn' then jaw=(.5+.3*sin(u*40))*k elseif act=='rise' then jaw=.35*(1-ease((u-.3)/.5)) end
    jaw=max(.05,jaw)
    -- The jaw drops far down, more than a living jaw can.
    joint(JAW,HEAD,.9*jaw,0,-2.4*jaw,0,.5*jaw,0)
    spot(MAW,HEAD,.8+.3*jaw,0,-1.6-1.5*jaw)
    stretch(MAW,1,1,1+1.5*jaw)
    -- On the ground the eyes stand out, so the brow does not hide them from a player at the side of the head.
    local g=down and 1 or act=='collapse' and p.fall==0 and ease((u-.7)/.25) or act=='rise' and 1-ease(u/.25) or 0
    spot(EYE,HEAD,(o.helm and .8 or .7)*g,0,.2*g)
    -- The eyes stay lit on the ground. They blink faster before he gets up, and they go out only when he is dead.
    local light=1-(o.helm and .2 or .05)*g
    if p.fall>0 then light=1-ease((p.fall-(p.lay and .2 or .74))/.2)
    elseif act=='blink' then light=sin(u*u*62)>-.35 and 1.1 or 0
    elseif down then light=light+.1*sin(TAU*p.time) end
    Z[EYE]=light
    -- The shield sits on the left forearm.
    if not o.axe then
      local x,y,z=where(FORE,3.4,0,0)
      K.like(SHIELD,WORLD,x,y,z,CHEST)
      -- It turns to the outside of the arm when the hand reaches for something.
      local f=(act=='grab' or act=='hand') and k or 0
      joint(SHIELD,SHIELD,1.7-2.6*f,2+1.6*f,-.6-.8*f,.5+1.1*f,-.1,.1)
    end
    -- What the loose parts lie on.
    K.clear()
    for d=-1,1,2 do K.ball(CHEST,-.4,d*1.5*w,-1.7,4.2*w) end
    K.ball(GUT,2.2,0,-.2,4.7*w)
    K.ball(HIP,.4,0,.4,4.4*w)
    -- Hair and beard hang down and follow the body late.
    local time=p.time
    local sway=sin(2*TAU*t-1.2)*pace
    local drag=-.4*pace-.8*hit+.5*follow
    for i=0,STRANDS-1 do
      local a=pi+(i-(STRANDS-1)/2)*.8
      local x,y,z=where(HEAD,cos(a)*3.8-.6,sin(a)*4,.4)
      strand(HAIR+i*2,2,x,y,z,5.7-abs(i-2)*.4,drag+.14*sway+.05*sin(TAU*time+i),.16*sin(TAU*t-1.4)*pace+.05*sin(TAU*time*.5+i*2),1)
    end
    for i=0,2 do
      local x,y,z=where(JAW,2.6-abs(i-1)*.6,(i-1)*1.6,-3.9)
      strand(BEARD+i*2,2,x,y,z,i==1 and 3.4 or 2.6,drag*.6+.2*sway+.06*sin(TAU*time+i),(i-1)*.12+.14*sin(TAU*t-1.4)*pace,.8)
    end
    -- The strips of the mail lie on the thighs.
    for i=0,HEMS-1 do
      local a=(i-2)*.85
      local x,y,z=where(HIP,cos(a)*4.7,sin(a)*5.5,-5.4+(i%2)*1.3)
      if cos(a)>0 then
        local l=y>0 and 0 or 1
        local kx,_,kz=where(SHIN+l,0,0,0)
        local hx,_,hz=where(THIGH+l,0,0,0)
        x,z=max(x,hx+(kx-hx)*.7+2.4),max(z,hz+(kz-hz)*.7+1.6)
      end
      spot(HEM+i,WORLD,x,y,max(1.2,z))
    end
    -- The cloak hangs from the shoulders. When he bends forward, it lies on his back, so it follows the chest there.
    -- lx and ly are the way of the cloth along the back.
    local flow=min(1,.3*pace+.35*(hit+follow))
    local x0,y0=where(CHEST,0,0,0)
    local lx,ly=where(CHEST,0,0,-1)
    local fx,fy=where(CHEST,1,0,0)
    lx,ly=lx-x0,ly-y0
    local bent=min(1,max(0,-4*(lx*(fx-x0)+ly*(fy-y0))))
    lx,ly=lx*bent,ly*bent
    for i=0,2 do
      local y=(i-1)*4.3*w
      local x,y,z=where(CHEST,-3.3*w+abs(i-1)*1.2,y,1.2)
      spot(CLOTH+i,WORLD,x,y,z)
      for j=1,2 do
        local wave=sin(2*TAU*t-1.5*j+i)*flow*.3+sin(TAU*time-j+i*1.3)*.06
        -- The lower part of the cloth lies on the hips, which bend less than the chest.
        local g=j==1 and 1 or .5
        local a,b=(-.16-flow*.9+wave)*(1-.7*bent)+lx*g*1.3,ly*g*1.3
        local d=(i==1 and 8.4 or 7.4)/sqrt(1+a*a+b*b)
        x,y,z=K.out(x+a*d,y+b*d+(i-1)*.5,z-d,1.8)
        spot(CLOTH+j*4+i,WORLD,x,y,z)
      end
      if i<2 then spot(CLOTH+12+i,WORLD,x-.4-flow*2.4,y+(i==0 and 1.6 or 3),max(.6,z-(i==1 and 2.4 or 4.6))) end
    end
    -- Flames, or the cold breath of a roar.
    local fire,cold=(act=='burn' or act=='writhe') and k or 0,act=='roar' and hump(u,.24,.34,.8,.98)*k or 0
    if fire+cold==0 then for i=0,WISPS-1 do Z[WISP+i]=0 end
    elseif fire>0 then
      K.paint(s,m.wisp,WISPS,255,150,40)
      for i=0,WISPS-1 do
        local v=(u*7+i*.37)%1
        local x,y,z=where(i==0 and HEAD or i==1 and FORE or i==2 and GUT or ARM+1,i==2 and 4 or 1,(i-2)*1.4,1)
        spot(WISP+i,WORLD,x+.6*sin(u*50+i*2),y,z+v*4)
        Z[WISP+i]=fire*(1.45-v)
      end
    else
      K.paint(s,m.wisp,WISPS,206,232,255)
      local v=max(0,u-.24)*3.6%1
      local x,y,z=where(HEAD,4,0,-2.6)
      K.cloud(WISP,WISPS,x+2+11*v,y,z-1-3*v,(1.7+1.5*v)*min(1,v*7,(1-v)*3.4)*cold,2.1)
    end
  end
  M.draugr={build=build,move=move,held=.8,joins={rise='lie',blink='lie',lie='collapse'},
    acts={'flinch','roar','heavy','sweep','grab','burn','collapse','lie','blink','rise','jerk','hand','look'}}
end
