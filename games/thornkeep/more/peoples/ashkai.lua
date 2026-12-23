-- The Ashkai, the people of the reed land. They walk upright and without a sound on the front of the foot, like a heron in the shallows.
-- They paint lines of white, ochre and blue on their skin, and a mask or a crown tells the role of its owner.
-- These options of a look belong to this plan:
--   paint     1 to 4, the pattern on the skin: rings, waves, dots or a ladder
--   woman     the build of the body. age is 1 to 3 for a child.
--   drum      a drum at the left hip        turtle   a small shield from the shell of a turtle, with its colour
--   mask      true for a look whose helm hides the face
--   net basket  a net over the shoulder and a creel at the hip
return function(M,K)
  local B,W,Rig,Clothes,Arms=K.B,K.W,K.Rig,K.Clothes,K.Arms
  local Z=Rig.Z
  local limb,ball,egg,tri,quad,dot,bond,box=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond,Rig.box
  local joint,spot,aim,stretch=Rig.joint,Rig.spot,Rig.aim,Rig.stretch
  local sin,cos,pi,max,min,abs,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor
  local TAU=2*pi
  local ease,hump,with,loop,on=K.ease,K.hump,K.with,K.loop,K.on
  local HIP,CHEST,HEAD,SHIN,ARM,FORE,HAND,TOOL,GUARD=K.HIP,K.CHEST,K.HEAD,K.SHIN,K.ARM,K.FORE,K.HAND,K.TOOL,K.GUARD
  local LIP,CHEEK=28,29
  local DRUM,CARVED,GIFT,LOOP,LINE,GRASP=144,145,146,148,157,158
  local ink=K.ink
  local white,ochre,blue=K.paint[1],K.paint[2],K.paint[3]

  local ages={{.76,.78,.82},{.85,.87,.89},{.94,.95,.96}}
  local function measure(m,o)
    K.measure(m,o,{hip=15.9,shin=6.9,sh=27.2,arm=6.6,w=o.woman and .84 or .92,up=.35,ahead=0,age=o.age and ages[o.age]})
  end

  -- Shapes ---------------------------------------------------------------------------
  local function face(s,o,m)
    local hr=2.78*(o.head or 1)
    m.hr=hr
    s.node=HEAD
    egg(s,0,0,.1,hr*.96,hr*.93,hr*1.04,o.skin)
    if o.mask then return end
    limb(s,.4,0,-.9,1.3,0,-2.1,hr*.76,1.15,o.skin)
    for d=-1,1,2 do
      dot(s,hr*.84,d*hr*.44,.5,0xf8f0e4,1.6,2,2) dot(s,hr*.86,d*hr*.4,.5,ink,2,1,2)
      egg(s,-.1,d*hr*.95,-.1,.6,.45,.95,o.skin)
      -- White dots below the eyes. The other marks follow the pattern of the skin.
      dot(s,hr*.84,d*hr*.5,-.55,o.paint==2 and blue or white,2,1,2)
    end
    if o.paint then dot(s,hr*.94,0,1.6,o.paint==3 and ochre or white,1,2,2) dot(s,hr*.8,0,-2.1,o.paint==1 and ochre or blue,2,2,2) end
    s.node=LIP egg(s,0,0,0,.6,.85,1.05,0x5a1a24)
    s.node=CHEEK for d=-1,1,2 do ball(s,0,d*1.5,0,1.15,o.skin) end
  end
  -- Paint on bare skin.
  local function paint(s,o,m,t)
    local q=o.paint
    if not q then return end
    local L,ar=m.arm,1.5*(o.arm or 1)
    for i=0,1 do
      s.node=ARM+i
      if q==1 or q==4 then for j=0,1 do egg(s,L*(.45+.24*j),0,0,.36,ar*1.14,ar*1.14,j==0 and white or blue) end
      elseif q==2 then limb(s,L*.3,ar*.8,.4,L*.55,ar*.8,-.4,.42,.42,white) limb(s,L*.55,ar*.8,-.4,L*.8,ar*.8,.4,.42,.42,white)
      else for j=0,2 do dot(s,L*(.35+.2*j),(1-2*i)*ar*.9,.5,j==1 and ochre or white,2,2,2) end end
      s.node=FORE+i
      egg(s,L*.3,0,0,.36,ar*1.02,ar*1.02,q==2 and blue or ochre) if q==4 then egg(s,L*.5,0,0,.36,ar,ar,white) end
      if not o.wraps then s.node=SHIN+i egg(s,0,0,-1.8,1.75,1.75,.36,q==3 and ochre or white) egg(s,0,0,-2.9,1.6,1.6,.36,blue) end
    end
    if o.armor=='grasswrap' then
      -- A sun or a wave on the open side of the chest.
      s.node=CHEST
      local w=m.w
      if q==2 then for j=0,1 do limb(s,3.6*w,-2.4*w,-.4-j*1.5,3.1*w,-4*w,-1-j*1.5,.36,.36,j==0 and white or blue) end
      else dot(s,3.4*w,-3.1*w,-.6,q==3 and white or ochre,3,3,2) dot(s,3.55*w,-3.1*w,-.6,blue,1,1,3) end
    end
  end
  local function shapes(s,o,m,t)
    local f=o.woman
    K.body(s,o,t,{thigh=2.3,knee=1.6,ankle=1.15,foot=1.15,arms=f and 1.35 or 1.52,neck=1.35,hips=f and 4.3 or 3.9,waist=f and 2.75 or 3.1,chest=f and 4.85 or 5.2})
    face(s,o,m) paint(s,o,m,t)
    local w=m.w
    Clothes.wear(s,o,t)
    if o.beads then s.node=CHEST for i=-1,1 do egg(s,3*w-abs(i)*.4,i*1.9*w,.4-(1-abs(i))*.9,.5,.8,.7,i==0 and (o.beads==true and blue or o.beads) or white) end end
    if o.quiver then s.node=CHEST Arms.quiver(s,o,m.sh-m.hip) end
    if o.weapon then
      Arms.arm(s,o)
      if o.weapon=='bow' then
        K.bow(s,o,{mid={2.9,6.4},tip={-.6,10.6},r=1,feather=blue},function(d) limb(s,-.2,0,-d*.3,1.6,0,d*1.7,.65,.3,white) end)
      elseif o.weapon~='knife' and not o.few then K.streak(s,m.held.tip,m.held.streak or 0xf4eedc,true) end
    end
    if o.turtle then
      local c=o.turtle
      s.node=GUARD
      egg(s,.4,0,0,1.6,4.3,4.8,Clothes.mix(c,ink,.3)) egg(s,1,0,0,1.6,3.5,4,c)
      egg(s,2,0,0,.9,1.4,1.5,white) for i=0,4 do local a=i*TAU/5+.3 dot(s,2.1,cos(a)*2.4,sin(a)*2.8,i%2==0 and ochre or white,2,2,1) end
    end
    if o.drum then
      s.node=DRUM
      limb(s,0,0,-4.6,0,0,1.4,2.5,3.6,0xa85a30) egg(s,0,0,2.4,3.9,3.9,.9,0xfff4d8) egg(s,0,0,1.3,4,4,.6,blue)
      for i=0,5 do local a=i*TAU/6+.3 limb(s,cos(a)*3.8,sin(a)*3.8,.8,cos(a+.5)*2.9,sin(a+.5)*2.9,-4,.42,.42,white) end
      s.node=CHEST limb(s,2.4*w,-3*w,1.2,3.9*w,2*w,-5.8,.75,.75,0x5a3424) limb(s,-2.4*w,-3*w,1.2,-3.6*w,3*w,-5.8,.75,.75,0x5a3424)
    end
    if o.net then
      s.node=CHEST
      for x=-1,1,2 do limb(s,x*2.4*w,-3.4*w,1.4,x*4*w,2.6*w,-6,1.2,1.5,0xb8b088) end
      for i=0,2 do ball(s,4.4*w-i*.3,(-1.4+i*1.6)*w,-1.6-i*1.7,.7,i%2==0 and 0xd87a3a or white) end
    end
    if o.creel then
      s.node=HIP egg(s,-.6,4.9*w,-1.4,2.2,1.7,2.6,0xb8864a) egg(s,-.6,4.9*w,.8,2.3,1.8,.6,0x8a5a34) limb(s,.6,5.2*w,1.2,1.8,5.8*w,3,.6,.25,0x9ab8c8)
    end
    if o.carver then
      -- The mask that the carver makes. It lies on the knee.
      s.node=CARVED egg(s,0,0,0,1.6,3,3.9,0xecd8a4)
      for d=-1,1,2 do dot(s,1.5,d*1.2,1.1,ink,3,2,1) limb(s,.6,d*1.6,3,-.4,d*3.4,5.6,.75,.25,0xd8b878) limb(s,1.1,d*1.9,-.5,1.1,d*1,-1.9,.45,.45,blue) end
      limb(s,1.3,0,2.2,1.7,0,-.9,.5,.65,ochre)
    end
    if not o.age then s.node=GIFT egg(s,0,0,0,1.7,2.2,1.3,0x6a9a4a) limb(s,0,-2,.4,0,2,.4,.4,.4,white) ball(s,0,0,1.3,.7,blue) end
    if o.shape=='throw_rope' then
      for i=0,7 do bond(s,LOOP+i,0,0,0,LOOP+(i+1)%8,0,0,0,.6,.6,0xe0c078) end
      bond(s,GRASP,0,0,0,LINE,0,0,0,.55,.55,0xe0c078) bond(s,LINE,0,0,0,LOOP,0,0,0,.55,.55,0xe0c078)
    end
  end

  -- Movements ----------------------------------------------------------------------------
  local hang={r={-1.44,.93,-1.2,.12},l={-1.44,.93,1.2,.12}}
  -- The weight lies on the front of the foot, and one foot stands a little before the other one.
  local toe={fl={1.7,-.1,.3},fr={-1.5,-.1,.42}}
  local carry={
    spear={r={-.6,.74,-1.3,.3},l={-1.44,.93,1.2,.12},tool={1.5,.02,0}},
    bow={r={-1.44,.93,-1.2,.12},l={-1.2,.82,1.45,.15},tool={.3,.3,.1}},
    pipe={r={-.72,.7,-1.15,.3},l={-1.44,.93,1.2,.12},tool={1.42,.08,0}},
    staff={r={-.6,.76,-1.3,.25},l={-1.44,.93,1.2,.12},tool={1.53,.02,0}},
    rope={r={-1.3,.9,-1.3,.2},l={-1.44,.93,1.2,.12},tool={-.6,0,0}},
    tool={r={-1.1,.72,-1.2,.3},l={-1.44,.93,1.2,.12},tool={.7,.1,0}},
  }
  local function stance(o)
    local kind=o.shape=='blowpipe' and 'pipe' or o.weapon=='spear' and 'spear' or o.weapon=='bow' and 'bow' or o.shape=='throw_rope' and 'rope' or o.shape=='heron_staff' and 'staff' or o.weapon and 'tool'
    local t=kind and carry[kind] or hang
    if o.drum then t={r={-.96,.9,-.5,.35},l={-1,.88,.75,.35}} end
    if o.turtle then t=with(t,{l={-1,.66,.98,.2},shield={.6,.05,0}}) end
    return t,kind
  end
  local function base(o) return with(with(toe,stance(o)),{hip=-.5,fore=.3,lean=-.02,nod=o.age and -.05 or 0}) end
  local line=1
  local function shot(t) return with({hip=-1.6,fore=.5,lean=-.02,turn=-line,yaw=-.6,gaze=.28,cock=-.06,nod=.03,l={.12,.52,3.5,.2},r={2.2,.36,-.26,.85},tool={.02,line,.12},fl={4.8,-.4,.1},fr={-4.2,-.3,.3}},t) end
  local function moves(o,m)
    local hold,kind=stance(o)
    local bow,spear,pipe,rope=kind=='bow',kind=='spear',kind=='pipe',kind=='rope'
    local long=spear or pipe or kind=='staff'
    local armed=kind~=nil and kind~='tool'
    local low=(m.thigh+1.9-m.hip)/m.leg
    local T={}
    -- At rest the body is still, and the head turns in short steps, as the head of a heron does.
    T.rest={{0,{}},{.1,{},0,0},{.13,{gaze=.4},0,0},{.34,{gaze=.4,cock=.04},0,0},{.38,{gaze=.12,nod=-.08},0,0},{.56,{gaze=.12,nod=-.08},0,0},{.6,{gaze=-.42},0,0},{.84,{gaze=-.42,cock=-.04},0,0},{.9,{},0,0}}
    -- Each foot goes up high and comes down with its front. The shoulders and the head stay level.
    T.walk=loop(8,function(s,c,u)
      local t={hip=-1.1,lean=.07,nod=-.05,turn=.05*c,fl={0,-.3,.34},fr={0,-.3,.34}}
      if not kind and not o.drum then t.r,t.l={-1.5+.28*c,.92,-1.15,.14},{-1.5-.28*c,.92,1.15,.14}
      elseif not o.turtle and not o.drum then t.l={-1.5-.28*c,.92,1.15,.14} end
      if spear or pipe then t.r,t.tool={-.9+.08*c,.74,-1.3,.3},{.62+.05*c,.12,0} elseif kind=='staff' then t.r,t.tool={-.6+.1*c,.76,-1.3,.25},{1.5+.14*c,.02,0} elseif bow then t.l,t.tool={-1.3-.1*c,.84,1.4,.15},{-.3,.24,.12} end
      return t
    end)
    -- The run is low, with a flat back. A spear lies level beside the hip.
    T.run=loop(8,function(s,c,u)
      local t={hip=-1.2+.5*cos(2*TAU*u),lean=.46,nod=-.32,turn=.1*c,r={-2+.6*c,.8,-1.2,.15},l={-2-.6*c,.8,1.2,.15},fl={0,-.2,.2},fr={0,-.2,.2}}
      if spear or pipe or kind=='staff' then t.r,t.tool={-1.75+.12*c,.84,-1.35,.2},{-.1+.04*c,.05,0} elseif bow then t.l,t.tool={-1.6-.12*c,.8,1.5,.2},{-.7,.2,.3} elseif rope then t.r={-1.5+.3*c,.84,-1.4,.2} end
      if o.turtle then t.l={-1.05-.12*c,.66,1.05,.2} end
      return t
    end)
    if armed then
      T.alert=bow and {{hip=-2.4,turn=-.4,yaw=-.25,gaze=.1,l={-.5,.7,2.1,.2},r={-.62,.6,.1,.3},tool={.2,.5,.3},rock=1,fl={3.4,0,.1},fr={-3,0,.4}}}
        or rope and {{hip=-2.8,lean=.16,r={-.5,.7,-1.4,.4},l={-.6,.66,1,.3},tool={-.3,0,0},fl={3.2,.2,.1},fr={-2.8,.2,.4}}}
        or {{hip=-3,lean=.16,turn=-.45,yaw=-.28,gaze=.1,r={-.75,.5,-1.05,.5},l=o.turtle and {-.36,.74,.8,.2} or {-.55,.74,.3,.25},tool={.12,.24,0},shield={.3,.05,0},fl={4,0,.1},fr={-3.4,0,.4}}}
    end
    local guard=o.turtle and {-.45,.7,.9,.2} or nil
    if bow then
      T.blow={{shot{pull=1,rock=1},shot{hip=-1.4,fore=.9,l={.13,.53,3.5,.2},r={2.3,.44,-.7,.85}},shot{hip=-1,fore=.4,turn=-1.15,yaw=-.66,lean=-.06,l={.05,.44,3.4,.2},r={2.7,.7,-1.8,.6},tool={-.5,line,.1}}}}
    elseif spear or kind=='staff' then
      -- A straight thrust from the hip, and then one from above.
      T.blow={
        {{hip=-2.6,fore=-1.4,lean=-.04,turn=-.85,yaw=-.5,gaze=.2,r={-1.7,.5,-1.5,.6},l=guard or {-.3,.7,.1,.3},tool={.06,.3,0},slip=1,fl={4,0,.1},fr={-3.6,0,.3}},
         {hip=-3.4,fore=3.6,lean=.4,turn=.45,yaw=.2,r={-.12,.98,-.2,.2},l=guard or {-1.6,.8,1.7,.3},tool={.02,.02,0},slip=1,fl={5.6,0,.2},fr={-3.6,0,.8}},
         {hip=-3.2,fore=2.8,lean=.32,turn=.4,yaw=.2,r={-.4,.86,-.3,.2},l=guard or {-1.5,.8,1.5,.3},tool={.05,.05,0},slip=1,fl={5.6,0,.2},fr={-3.6,0,.8}}},
        {{hip=-1,fore=-.6,lean=-.16,turn=-.6,yaw=-.35,r={1.7,.72,-1.2,.85},l=guard or {.1,.86,.7,.3},tool={-.12,.2,0},slip=1,fl={3,0,.1},fr={-2.6,0,.6}},
         {hip=-3,fore=3,lean=.46,turn=.4,yaw=.15,r={.12,.98,-.3,.4},l=guard or {-1.7,.8,1.7,.3},tool={-.5,.02,0},slip=1,fl={5,0,.2},fr={-3,0,.8}},
         {hip=-3.2,fore=2.6,lean=.46,turn=.45,yaw=.15,r={-.4,.9,-.2,.3},l=guard or {-1.7,.8,1.7,.3},tool={-.6,.05,0},slip=1,fl={5,0,.2},fr={-3,0,.8}}}}
    else
      -- A push with the open hand or with the tool.
      T.blow={{{hip=-1.4,lean=-.1,turn=-.5,yaw=-.25,r={.6,.5,-1.2,.8},l={-.4,.6,.6,.4},tool=kind and {1.6,0,0},fl={2.8,0,.1},fr={-2.6,0,.4}},
        {hip=-2.6,fore=2.6,lean=.28,turn=.45,yaw=.15,r={0,.97,-.3,.2},l={-1.4,.8,1.4,.3},tool=kind and {-.1,0,0},fl={4.4,0,.2},fr={-3,0,.8}},{hip=-2.4,fore=2,lean=.2,turn=.45,yaw=.15,r={-.4,.86,-.1,.2},l={-1.4,.8,1.4,.3},tool=kind and {-.4,0,0},fl={4.4,0,.2},fr={-3,0,.8}}}}
    end
    -- The knees give in, the hands reach for the ground, and the body lies down on its face and side.
    -- A mask with a beak or with branches lies on its side.
    local up=o.mask and -.55 or -.12
    T.fall={{0,{}},{.18,{hip=-2,lean=.3,nod=.3,r={-.7,.5,.3,.4},l={-.7,.5,-.2,.4},tool=armed and {.5,-.6,0} or nil}},{.42,{hip=low,fore=1.5,lean=.4,nod=.2,r={-.9,.8,-.6,.2},l={-.8,.8,.5,.2},tool={0,-.9,0},fl={-5,0,1.35},fr={-5.6,0,1.35}},.6,1.6},
      {.76,{hip=low,fore=2,pitch=1.36,px=3.4,pz=3.2,lean=.02,nod=up,gaze=.5,r={1.9,.86,-1.8,.3},l={-2.2,.9,1.6,.2},tool={1.5,-1.1,0},shield={.2,-1.2,0},fl={-7,.3,1.3},fr={-9.4,.4,1.35}},1.8,0},
      {.84,{hip=low,fore=2,pitch=1.3,px=3.4,pz=3.5,lean=.02,nod=up-.08,gaze=.5,r={1.9,.86,-1.8,.3},l={-2.2,.9,1.6,.2},tool={1.5,-1.1,0},shield={.2,-1.2,0},fl={-7,.3,1.3},fr={-9.4,.4,1.35}}},
      {1,{hip=low,fore=2,pitch=1.39,px=3.4,pz=3,lean=.02,nod=up,gaze=.6,r={1.9,.86,-1.8,.3},l={-2.2,.9,1.6,.2},tool={1.5,-1.1,0},shield={.2,-1.2,0},fl={-7,.3,1.3},fr={-9.4,.4,1.35}},0,0}}
    T.flinch={{.2,{hip=-2.6,fore=-2.2,lean=-.2,turn=-.4,side=-.08,nod=.2,r=not long and {.3,.5,-.5,.6} or nil,l={.2,.5,.6,.6},jaw=.4,fl={-3,0,.2},fr={0,0,-.1,.6}}},{.5,{hip=-3,fore=-.6,lean=.14,turn=-.2,nod=.1,l={-.4,.5,.5,.5},fl={-3,0,.3},fr={0,0,.2}}}}
    -- A long call: the body opens from the knees up, and the arms spread like wings.
    T.roar={{.16,{hip=-3.6,lean=.4,nod=.34,r=not long and {-1.2,.6,-.4,.3} or nil,l={-1.2,.6,.4,.3}}},{.36,{hip=.6,lean=-.2,nod=-.42,jaw=1,puff=.2,r=long and {.9,.9,-1.6,.4} or {.5,.96,-2.4,.3},l={.5,.96,2.4,.3},tool=long and {1.4,-.2,0} or nil,fl={2,.2,.5},fr={-1.8,.2,.5}}},
      {.7,{hip=.7,lean=-.22,nod=-.44,jaw=.9,r=long and {.95,.9,-1.6,.4} or {.6,.96,-2.4,.3},l={.6,.96,2.4,.3},tool=long and {1.4,-.2,0} or nil,fl={2,.2,.5},fr={-1.8,.2,.5}}}}
    T.roar.more=function(C,u,g) local q=.09*sin(u*50)*hump(u,.34,.42,.68,.82)*g C[W.la],C[W.ra]=C[W.la]+q,C[W.ra]+(long and 0 or q) end
    local kneeling={hip=low,fl={5.6,0,.05},fr={-5.8,0,1.35}}
    if bow then
      local down=with(kneeling,{fore=.6,turn=-line,yaw=-.4,gaze=.28,cock=-.06,l={.3,.52,3.5,.2},r={2.1,.36,-.3,.85},tool={.16,line,.35},rock=1})
      T.heavy={up={{.34,with(down,{l={-.3,.5,2.6,.2},r={-.35,.6,1.5,.3},tool={-.3,.8,.5}})},{.62,with(down,{pull=.45,r={1.2,.36,.7,.7}})},{1,with(down,{pull=1})}},hit=with(down,{pull=0,rock=0,r={2.4,.5,-1,.85}}),back={{0,with(down,{rock=0,r={2.6,.8,-2,.7},tool={-.3,line,.4},lean=-.1})},{.4,with(down,{rock=0,r={2.7,.7,-1.9,.6},tool={-.5,line,.5}})}}}
      -- She draws in a turn, and the arrow leaves at its end.
      T.sweep={up={{.5,{hip=-3,turn=.8,yaw=.4,lean=.1,l={-.9,.6,1.4,.3},r={-.7,.55,.6,.3},tool={-.4,.6,.8},rock=1}},{1,shot{hip=-2.8,pull=1,rock=1,lean=.04}}},hit=shot{hip=-2.6,r={2.4,.46,-.9,.8},tool={.02,line,.5}},back={{0,shot{hip=-2.2,r={2.7,.75,-1.9,.6},tool={-.3,line,.6}}},{.4,shot{hip=-1.8,r={2.4,.7,-1.8,.5},tool={-.6,line,.4}}}}}
    elseif rope then
      -- The rope cracks like a whip.
      T.heavy={up={{.5,{hip=-2.6,lean=.1,turn=-.5,r={-1.9,.8,-1.7,.3},l={-.4,.7,1,.3},tool={-1.2,0,0}}},{1,{hip=0,lean=-.24,turn=-.6,yaw=-.3,r={2.1,.95,-1.1,.8},l={.1,.9,1,.2},tool={2.4,0,0},fl={3.4,0,.1},fr={-3,0,.5}}}},hit={hip=-4,fore=3,lean=.5,turn=.4,r={-.2,.98,-.3,.2},l={-1.7,.8,1.7,.3},tool={-.3,0,0},rope=.8,fl={5,0,.2},fr={-3.4,0,.9}},back={{0,{hip=-4,fore=2.6,lean=.5,turn=.5,r={-.8,.95,.1,.2},l={-1.7,.8,1.7,.3},rope=.6,fl={5,0,.2},fr={-3.4,0,.9}}},{.4,{hip=-3,fore=1.6,lean=.3,r={-1,.86,-.4,.2},rope=.1,fl={5,0,.2},fr={-3.4,0,.6}}}}}
      T.sweep={up={{1,{hip=-2.4,turn=-1,yaw=-.5,r={-.1,.95,-2.2,.3},l={-.4,.7,1,.4},rope=.4}}},hit={hip=-2.6,lean=.08,r={0,.98,-1.4,.3},l={-.4,.8,1.8,.4},rope=.8},back={{0,{hip=-2.4,turn=.8,yaw=.4,r={-.1,.95,-.2,.3},l={-.6,.8,1.8,.4},rope=.6}},{.4,{hip=-1.6,turn=.5,r={-.6,.9,-.6,.3},rope=.1}}}}
    else
      T.heavy=long and {up={{.45,{hip=-4,lean=.3,turn=-.3,r={-1.6,.8,-1.4,.3},l=guard or {-1,.7,.7,.3},tool={.5,.1,0}}},{1,{hip=1.4,lean=-.28,nod=-.2,turn=-.5,yaw=-.3,r={1.9,.92,-.9,.85},l=guard or {1.1,.9,.5,.6},tool={-.35,.1,0},slip=3,fl={3,0,.3,2.4},fr={-2.4,0,.9}}}},
        hit={hip=-5,fore=4.6,lean=.74,nod=-.4,turn=.3,jaw=.7,r={-.1,.97,-.3,.3},l=guard or {-1.7,.85,1.9},tool={-.72,0,0},slip=3,fl={6.4,0,.2},fr={-5,0,1}},back={{0,{hip=-5.4,fore=4.4,lean=.8,nod=-.35,turn=.35,r={-.5,.95,-.2,.3},l=guard or {-1.8,.85,2},tool={-.7,0,0},slip=2,fl={6.4,0,.2},fr={-5,0,1}}},{.45,{hip=-4,fore=3,lean=.5,turn=.2,r={-.8,.9,-.5,.3},l=guard or {-1.5,.85,1.6},tool={-.4,.04,0},fl={6.4,0,.2},fr={-5,0,1}}}}}
        or {up={{1,{hip=1,lean=-.24,nod=-.2,r={1.75,.95,-.7,.8},l={1.75,.95,.7,.8},tool=kind and {2,0,0},fl={.8,0,.7},fr={-.8,0,.7}}}},hit={hip=-4,fore=3,lean=.6,r={-.4,.96,-.4,.2},l={-.4,.96,.4,.2},tool=kind and {-.5,0,0},fl={5,0,.2},fr={-3.6,0,.9}},back={{0,{hip=-4.4,fore=3,lean=.7,r={-.9,.95,-.4,.2},l={-.9,.95,.4,.2},tool=kind and {-.7,0,0},fl={5,0,.2},fr={-3.6,0,.9}}},{.4,{hip=-3,fore=2,lean=.4,r={-1,.9,-.6,.2},l={-1,.9,.6,.2},tool=kind and {-.3,0,0},fl={5,0,.2},fr={-3.6,0,.7}}}}}
      -- The spear goes low around the whole body.
      local round={hip=-4.4,lean=.24,r={-.4,.97,-1.6,.3},l=guard or {-.2,.9,2.1,.3},tool=kind and {-.1,-.4,1.4},slip=long and 3 or 0,fl={3.4,1,.2},fr={-3.2,1,.4}}
      T.sweep={up={{.6,with(round,{turn=-1,yaw=-.5})},{1,with(round,{turn=-1.15,yaw=-.6,r={-.3,.93,-2,.3}})}},hit=with(round,{turn=.2}),back={{0,with(round,{turn=.9,yaw=.4,r={-.4,.95,-.6,.3},tool=kind and {0,.6,1.4}})},{.4,with(round,{turn=.6,yaw=.3,hip=-3,r={-.6,.86,-.7,.3},tool=kind and {.3,.6,1}})}}}
    end
    -- A throw with the whole body. The left hand shows the way, the back bends like a bow, and the right foot follows the spear.
    if rope then
      T.rope={up={{.2,{hip=-2.4,lean=-.04,r={1.2,.86,-1.1,.6},l={-.6,.7,1,.3},rope=.5}},{1,{hip=-2,lean=-.12,nod=-.1,turn=-.3,yaw=-.15,r={1.45,.96,-1,.6},l={.1,.86,1,.2},rope=1,fl={3.6,.2,.1},fr={-3.2,.2,.5}}}},
        hit={hip=-3.4,fore=3.4,lean=.36,turn=.4,yaw=.1,r={.16,.99,-.3,.3},l={-1.2,.8,1.6,.3},rope=1,fl={5.4,.2,.2},fr={-3.2,.2,.9}},
        back={{0,{hip=-3.4,fore=2.6,lean=.3,turn=.3,r={0,.98,-.2,.3},l={-.6,.8,.8,.3},rope=1,heave=1,fl={5.4,.2,.2},fr={-3.2,.2,.6}}},{.3,{hip=-4.4,fore=-2.4,lean=-.3,turn=-.2,r={-.4,.5,-.7,.4},l={-.2,.86,.2,.2},rope=1,heave=.8,fl={5.6,.2},fr={-4,.2,.3}}},{.6,{hip=-3.8,fore=-1.4,lean=-.16,r={-.5,.6,-.6,.4},l={-.4,.5,.4,.4},rope=.7,heave=.3,fl={5.6,.2},fr={-4,.2,.3}}}}}
      T.throw=T.rope
    else
      -- The fingers of the right hand let the spear go at the blow.
      T.throw={up={{.4,{hip=-1.4,fore=-1,lean=-.06,turn=-.7,yaw=-.4,r={2.4,.6,-1.6,.8},l=guard or {.1,.92,1.6,.2},tool=kind and {.3,.5,0},fl={2.4,0,.1},fr={-3,0,.3}}},{1,{hip=-2.6,fore=-2.6,lean=-.4,nod=.1,turn=-1.05,yaw=-.6,gaze=.3,r={2.75,.9,-1.8,.8},l=guard or {.42,.98,1.7,.2},tool=kind and {.5,.85,0},fl={5,0,-.4,2.6},fr={-3.6,0,.2}}}},
        hit={hip=-2.6,fore=4,lean=.5,turn=.5,yaw=.3,nod=-.3,jaw=.7,r={.5,1,-.3,.5},l=guard or {-1.6,.85,1.9,.2},tool=kind and {.05,0,0},stow=1,fl={6,0,.1},fr={-4.4,0,1}},
        back={{0,{hip=-3.2,fore=4.4,lean=.72,turn=.85,yaw=.4,nod=-.36,r={-.7,.96,.4,.2},l=guard or {-1.8,.85,2,.2},stow=1,fl={5.4,0,.1},fr={-2,0,1.1,3}}},{.36,{hip=-3,fore=3,lean=.5,turn=.6,yaw=.3,nod=-.25,r={-1.1,.9,.4,.2},l=guard or {-1.6,.85,1.6,.2},stow=1,fl={3,0,.1},fr={1.6,0,.3}}},{.7,{hip=-1.4,lean=.1,stow=1,r={-1.6,.8,-1.4,.3}}}}}
      T.rope=T.throw
    end
    -- The pipe goes to the mouth, the cheeks fill, and one short breath sends the dart.
    local aimed={hip=-2.4,lean=.05,turn=-.5,yaw=-.34,gaze=.16,nod=.02,r={.5,.44,-.12,.8},l={.24,.74,.75,.5},prop=1,fl={4.2,0,.1},fr={-3.4,0,.4}}
    T.pipe={up={{.36,with(aimed,{prop=1})},{.6,with(aimed,{prop=1,heave=1,lean=-.06})},{1,with(aimed,{puff=1,lean=-.04,heave=.4})}},hit=with(aimed,{puff=0,lean=.14,nod=-.03,rock=1}),back={{0,with(aimed,{lean=.12})},{.4,with(aimed,{lean=.05,nod=-.06})}}}
    -- A strike like a heron: the knees go to the chest, and the spear points straight down.
    local fly={hip=1,lean=.34,nod=.2,r=long and {.5,.8,-.9,.6} or {.4,.96,-2.4,.2},l=long and {.6,.86,.8,.6} or {.4,.96,2.4,.2},tool=long and {-1.2,.05,0} or nil,fl={3.4,-.2,.6,7.4},fr={2,-.2,.7,6}}
    T.leap={up={{.34,{hip=-6,lean=.6,nod=-.3,r={-2.1,.9,-1.6,.2},l={-2.1,.9,1.6,.2},tool=long and {.4,.1,0} or nil}},{.56,{hip=2,lean=-.1,nod=-.2,r=long and {1.4,.95,-1,.5} or {.9,.97,-2.2,.3},l=long and {1.2,.95,1,.5} or {.9,.97,2.2,.3},tool=long and {.2,.05,0} or nil,fl={-1,0,1,1},fr={-2,0,1,1}}},{1,fly}},
      hit={hip=-6.4,fore=1,lean=.7,nod=-.3,r=long and {-.6,.9,-.5,.4} or {-.7,.95,-1.6,.2},l=long and {-.5,.86,.6,.4} or {-.7,.95,1.6,.2},tool=long and {-1.25,.02,0} or nil,fl={3,.6,.2},fr={-3,.6,.6}},
      back={{0,{hip=-6.8,fore=1,lean=.76,nod=-.3,r=long and {-.7,.86,-.5,.4} or {-1,.95,-1.6,.2},l=long and {-.6,.84,.6,.4} or {-1,.95,1.6,.2},tool=long and {-1.25,.02,0} or nil,fl={3,.6,.2},fr={-3,.6,.6}}},{.5,{hip=-3,lean=.2,fl={3,.4,.2},fr={-3,.4,.5}}}}}
    -- Low between the reeds. Only the legs move.
    local creep={hip=-5.6,lean=.62,nod=-.46,r=long and {-1.1,.8,-1.25,.3} or bow and nil or {-.9,.7,-.9,.3},l=bow and {-.9,.8,1.5,.3} or guard or {-.8,.74,.8,.3},tool=long and {-.12,.1,0} or bow and {-.3,.3,.5} or nil,fl={.6,.1,.2},fr={-.6,.1,.3}}
    T.sneak={enter={{1,creep}},stay={{0,creep},{.3,with(creep,{gaze=.34,hip=-5.2})},{.5,with(creep,{gaze=.3})},{.7,with(creep,{gaze=-.36,hip=-5.2})}},quick=16}
    -- Songs, the drum and the three dances. A dance and the drum have 4 beats in one cycle of the clock --------------------
    local up={r=long and {-.5,.8,-1.4,.3} or {.75,.95,-1.6,.3},l=guard or {.75,.95,1.6,.3}}
    T.sing={enter={{1,with(up,{lean=-.1,nod=-.2})}},stay={},quick=40,rate=.5}
    for i=0,7 do local a=TAU*i/8
      T.sing.stay[i+1]={i/8,{hip=-.4+.4*sin(2*a),left=1*sin(a),side=.07*sin(a),lean=-.12,nod=-.26+.12*cos(2*a),cock=.1*sin(a),jaw=({1,.5,.9,.3,1,.4,.8,.6})[i+1],r=long and {-.5+.1*sin(2*a),.8,-1.4,.3} or o.drum and {-.6+.3*cos(2*a),.88,-.4,.4} or {.7+.2*sin(a),.95,-1.7,.3},l=guard or o.drum and {.7+.2*sin(a),.95,1.6,.3} or {.7-.2*sin(a),.95,1.7,.3}}}
    end
    -- The hands meet the skin of the drum in turn, and the right one is strong on the first beat.
    T.drum={enter={{1,{hip=-1.6,lean=.12,nod=.12,r={-.4,.86,-.3,.4},l={-.5,.84,.8,.4}}}},stay={},quick=56,rate=1}
    for i=0,15 do
      local b=i%4
      local strong=i%8==0 and 1 or .7
      local R=b==0 and 0 or b==1 and .3 or b==3 and 1 or .7
      local L=b==2 and 0 or b==3 and .3 or b==1 and 1 or .7
      T.drum.stay[i+1]={i/16,{hip=-1.6-(b==0 and .8*strong or 0),lean=.12+(b==0 and .06 or 0),nod=.14+(b==0 and .12*strong or 0),cock=.08*sin(TAU*i/16),jaw=.2,r={-.86+1.05*R*strong,.88,-.35,.4},l={-.88+.85*L,.86,.75,.4}}}
    end
    -- The heron: one leg goes up, the arms beat like wings, and the neck goes out and back.
    T.dance1={enter={{1,{hip=-1.6,lean=.2,r={.2,.96,-2.4,.2},l={.2,.96,2.4,.2}}}},stay={},quick=56,rate=1}
    -- The lizard: wide knees, flat hands near the ground, and a body that goes from side to side.
    T.dance2={enter={{1,{hip=-6,lean=.6,nod=-.5,r={-.6,.7,-2,.8},l={-.6,.7,2,.8},fl={1,2.6},fr={-1,2.6}}}},stay={},quick=56,rate=1}
    -- The reeds: the feet stay together, the arms are high, and the wind goes through the whole body.
    T.dance3={enter={{1,{hip=-.4,lean=-.06,r={1.5,.97,-.7,.3},l={1.5,.97,.7,.3}}}},stay={},quick=56,rate=1}
    for i=0,15 do
      local a,b=TAU*i/16,i%4
      local side=i%8<4 and 1 or -1
      local high=b==1 and .7 or b==2 and 1 or b==3 and .6 or 0
      local beat=b==0 and -1.2 or .3
      local wing=.5-.75*cos(TAU*i/4)
      local step,rest={3.4*high,.2,.2+.6*high,8.4*high},{-.2,.1,.2}
      T.dance1.stay[i+1]={i/16,{hip=-1.4+beat,lean=.16+.14*high,nod=-.2+.24*high,gaze=side*.24*high,turn=side*.1,side=-side*.08*high,left=-side*.8*high,jaw=b==2 and .6 or 0,r={wing,.97,-2.5,.2},l={wing,.97,2.5,.2},tool=kind and {.1,-1.3,0},fl=side>0 and step or rest,fr=side>0 and rest or step}}
      local slap=b==0 and 1 or 0
      T.dance2.stay[i+1]={i/16,{hip=-6.4+1.6*(1-slap)*(b==2 and 1.3 or .8),left=3.4*sin(a),side=.24*sin(a),lean=.66-.1*(1-slap),nod=-.52,gaze=.6*cos(a),turn=.42*cos(a),jaw=slap,r={-.95+.75*(1-slap),.78,-1.9,.9},l={-.95+.75*(1-slap),.78,1.9,.9},tool=kind and {.1,-.2,0},fl={1+1.6*sin(a),2.8,.1,b==2 and side>0 and 2 or 0},fr={-1-1.6*sin(a),2.8,.1,b==2 and side<0 and 2 or 0}}}
      local c=TAU*((i-2)%16)/16
      T.dance3.stay[i+1]={i/16,{hip=-.2+(b==0 and -.7 or .5),left=1.6*sin(a),side=.17*sin(a),lean=-.05+.08*cos(2*a),nod=-.18,cock=.18*sin(c),gaze=.2*cos(a),r={1.52+.1*cos(a),.98,-.7-1.1*sin(c),.3},l={1.52-.1*cos(a),.98,.7-1.1*sin(c),.3},tool=kind and {1.45,-.5*sin(c),0},fl={.5,-.4,b%2==0 and .2 or .7},fr={-.5,-.4,b%2==0 and .2 or .7}}}
    end
    -- Both palms open to the front, and the head bows.
    T.greet={{.24,{hip=-.8,lean=.04,r={-.9,.5,-.7,.3},l={-.9,.5,.7,.3},stow=0}},{.42,{hip=-1,lean=.14,nod=.26,r={-.28,.8,-.9,.15},l={-.28,.8,.9,.15},tool=kind and {1.4,.3,0}}},{.66,{hip=-.8,lean=.06,nod=.04,r={-.2,.84,-1.25,.15},l={-.2,.84,1.25,.15},tool=kind and {1.4,.3,0}}},{.82,{hip=-.6,r={-.4,.84,-1.4,.15},l={-.4,.84,1.4,.15},tool=kind and {1.4,.2,0}}}}
    -- The head finds the place first. Then the whole arm shows the way.
    T.point={{.16,{gaze=.3}},{.32,{hip=-1.6,fore=.8,lean=.1,turn=-.5,yaw=-.1,gaze=.3,l={.16,.99,1.9,.1},fl={3,0,.1},fr={-2.6,0,.5}}},{.62,{hip=-1.6,fore=1,lean=.12,turn=-.5,yaw=-.1,gaze=.24,l={.18,.99,1.9,.1},fl={3,0,.1},fr={-2.6,0,.5}}},{.76,{gaze=-.3,turn=-.4,l={.16,.99,1.9,.1},fl={3,0,.1},fr={-2.6,0,.5}}},{.86,{gaze=0,turn=-.2,l={-.3,.9,1.6,.1}}}}
    local seat={hip=(3.6-m.hip)/m.leg,fore=-1.2,lean=.06,nod=.04,r={-.98,.7,-1.05,.3},l={-.98,.7,1.05,.3},fl={4,-2.6,1.2,.5},fr={4.6,-2.8,1.2,.4}}
    T.sit={enter={{.6,with(seat,{hip=(8-m.hip)/m.leg,lean=.4,fl={2,-1,.6},fr={2,-1.4,.6}})},{1,seat}},stay={{0,seat},{.28,with(seat,{gaze=.36})},{.5,with(seat,{gaze=.3,nod=-.06})},{.74,with(seat,{gaze=-.3})}},quick=16}
    -- The carver sits with a mask on the knee. The blade takes thin chips from it.
    local work=with(seat,{lean=.3,nod=.4,l={-.72,.6,.42,.3},r={-.35,.52,-.35,.7},tool={-.4,.5,0},prop=1})
    local cut=with(work,{r={-.6,.62,-.05,.6},tool={-.75,.6,0},lean=.34})
    T.carve={enter={{.6,with(seat,{hip=(8-m.hip)/m.leg,lean=.4})},{1,work}},stay={{0,work},{.08,cut,1.4,0},{.18,work},{.26,cut,1.4,0},{.36,work},{.44,cut,1.4,0},{.56,with(work,{l={-.42,.66,.5,.3},r={-.8,.6,-.8,.4},nod=.16,cock=.14,lean=.12})},{.84,with(work,{l={-.42,.66,.5,.3},r={-.8,.6,-.8,.4},nod=.16,cock=-.12,lean=.12,smile=1})}},quick=48,rate=.5}
    local shout={hip=.4,lean=-.16,nod=-.34,jaw=1,r=long and {1.3,.97,-1.2,.5} or {1.35,.97,-1.3,.4},l={1.35,.97,1.3,.4},tool=kind and {1.5,.05,0} or nil,fl={.6,.1,.6,2},fr={-.6,.1,.6,2}}
    T.cheer={{.1,{hip=-4,lean=.24,nod=.1}},{.28,with(shout,{pz=3.4})},{.46,with(shout,{hip=-3,r={.8,.86,-1.6,.4},l={.8,.86,1.6,.4},fl={2,.1,.2},fr={-2,.1,.4}})},{.64,with(shout,{pz=3.4})},{.84,{hip=-2,nod=-.1,jaw=.3}}}
    -- Both hands bring a gift that lies in a leaf.
    T.give={{.18,{r={-1.1,.5,-.5,.3},l={-1.1,.5,.5,.3},prop=.3}},{.4,{hip=-1.8,fore=1,lean=.24,nod=.2,r={-.42,.84,-.32,.15},l={-.42,.84,.32,.15},prop=1,fl={3,0,.1},fr={-2.4,0,.4}}},{.72,{hip=-2,fore=1.2,lean=.28,nod=.1,r={-.36,.9,-.32,.15},l={-.36,.9,.32,.15},prop=1,fl={3,0,.1},fr={-2.4,0,.4}}},{.86,{hip=-.8,lean=.04,r={-.8,.8,-.8,.15},l={-.8,.8,.8,.15},prop=0}}}
    -- One knee on the ground. The fingers touch the track, and the eyes follow it.
    local track=with(kneeling,{lean=.56,nod=.16,r=bow and {-1,.97,-.1,.2} or long and hold.r or {-1,.97,-.1,.2},l=bow and {-.9,.7,1.4,.2} or long and {-1,.97,.3,.2} or {-.95,.7,.9,.2},tool=long and {1.45,.1,0} or nil})
    T.kneel={enter={{1,track}},stay={{0,track},{.2,with(track,{nod=.24,lean=.62})},{.36,with(track,{lean=.44,nod=-.3,gaze=.2})},{.62,with(track,{lean=.44,nod=-.3,gaze=-.3})},{.78,with(track,{lean=.5,nod=.05})}},quick=16}
    T.look={{.12,{gaze=.7,l={.66,.5,.55,.85},nod=-.04}},{.4,{gaze=.75,turn=.34,l={.66,.5,.55,.85},nod=-.08}},{.48,{gaze=-.5,turn=.1,l={.66,.5,.55,.85}}},{.8,{gaze=-.62,turn=-.34,l={.66,.5,.55,.85},nod=-.06}}}
    if guard then for i,q in ipairs(T.look) do q[2].l=nil end end
    T.shift={{.24,{left=1,side=-.05,hip=-.8,fr={-.4,-.1,.8}},0,0},{.76,{left=1,side=-.05,hip=-.8,fr={-.4,-.1,.8}},0,0}}
    T.raise={up={{1,{hip=.4,lean=-.14,nod=-.3,r=long and {.9,.92,-1.2,.4} or {1.4,.97,-1,.4},l=guard or {1.4,.97,1,.4},tool=kind and {1.5,.02,0}}}},hit={hip=.6,lean=-.18,nod=-.36,jaw=.8,r=long and {1,.96,-1.2,.4} or {1.5,.99,-1,.4},l=guard or {1.5,.99,1,.4},tool=kind and {1.5,.02,0}},back={{0,{r=long and {.8,.92,-1.2,.4} or {1.2,.95,-1.2,.4},l=guard or {1.2,.95,1.2,.4},tool=kind and {1.5,.02,0},nod=-.2}}}}
    T.laugh={{.16,{lean=-.14,nod=-.24,jaw=1,r=not long and {-.8,.5,-.3,.5} or nil,l={-.8,.5,.3,.5}}},{.36,{lean=.16,nod=.08,jaw=.8,hip=-1.6,l={-.9,.5,.3,.5}}},{.56,{lean=-.16,nod=-.28,jaw=1,l={-.8,.5,.3,.5}}},{.78,{lean=.1,jaw=.6,hip=-1.2,l={-.9,.6,.4,.5}}},more=function(C,u,g) C[W.hip]=C[W.hip]+.35*sin(u*56)*hump(u,.06,.16,.8,.95)*g end}
    if o.age then
      T.hop={{.14,{hip=-3.6,lean=.3,nod=-.1,r={-2.2,.85,-1.3},l={-2.2,.85,1.3}}},{.32,{hip=1,pz=5,nod=-.3,jaw=.8,r={.7,.96,-2.2,.3},l={.7,.96,2.2,.3},fl={1,.2,.7,3},fr={-1,.2,.7,1.4}}},{.48,{hip=-3,lean=.2,r={-1,.9,-1.6},l={-1,.9,1.6}},1.4,1},{.66,{hip=1,pz=5,nod=-.3,jaw=.8,r={.7,.96,-2.2,.3},l={.7,.96,2.2,.3},fl={1,.2,.7,1.4},fr={-1,.2,.7,3}}},{.84,{hip=-2.6,lean=.2}}}
      local shy={hip=-6,lean=.5,nod=-.1,r={.5,.36,-.36,.6},l={.5,.36,.36,.6},fl={2,.2,.2},fr={-2,.2,.9}}
      T.hide={enter={{1,shy}},stay={{0,shy},{.3,with(shy,{hip=-4.6,gaze=.4,nod=-.26,r={.2,.4,-.8,.5}})},{.46,with(shy,{hip=-4.6,gaze=-.4,nod=-.26,r={.2,.4,-.8,.5}})},{.6,shy}},quick=24}
    end
    return T
  end

  local function show(n,k) Z[n]=k>.03 and min(1,k*1.4) or 0 end
  -- The movements in which a weapon is away.
  local away={drum=true,dance1=true,dance2=true,dance3=true,sit=true,give=true,greet=true,cheer=false}
  local function place(s,p,C,D)
    local m,o=s.m,s.o
    local hr=m.hr
    local act,k=p.act,p.k or 0
    if not o.mask then
      local jaw,puff=C[W.jaw],C[W.puff]
      spot(LIP,HEAD,hr*.84,0,-1.4-.4*jaw) stretch(LIP,1,1,max(.1,jaw)) Z[LIP]=jaw>.12 and 1 or 0
      -- Full cheeks before a dart flies.
      spot(CHEEK,HEAD,hr*.55,0,-1.2) show(CHEEK,puff*.8)
    end
    if o.weapon then
      Z[TOOL]=1
      if away[act] and act~='greet' or act=='greet' and not (o.weapon=='spear' or o.weapon=='staff') then Z[TOOL]=max(0,1-k*1.4) end
      local gone=C[W.stow]
      -- A spear that flies is no longer in the hand. The next one comes from behind the back.
      if act=='throw' and gone>0 then Z[TOOL]=max(0,min(Z[TOOL],1-gone*1.5)) end
      if Z[TOOL]<.05 then Z[TOOL]=0 end
    end
    if m.bow then K.draw(s,p,C) if away[act] then Z[K.NOCK],Z[K.ARROW]=0,0 end end
    if act=='blow' and k>.2 and o.shape=='blowpipe' then
      -- The end of the pipe is at the lips, and both hands hold it.
      local g=ease(C[W.prop]*1.2)*k
      local x,y,z=B.where(TOOL)
      local u,v,w=B.along(TOOL,0)
      local a,b,c=B.where(HEAD)
      local hx,hy,hz=B.along(HEAD,0)
      local vx,vy,vz=B.along(HEAD,2)
      local ax,ay,az=a+hx*(hr+7.2)-vx*1.2,b+hy*(hr+7.2)-vy*1.2,c+hz*(hr+7.2)-vz*1.2
      aim(TOOL,0,x+(ax-x)*g,y+(ay-y)*g,z+(az-z)*g,u+(hx-u)*g,v+(hy-v)*g,w+(hz-w)*g)
    end
    if o.turtle then
      if away[act] and act~='greet' then Z[GUARD]=max(0,1-k*1.4) end
      local x,y,z=B.where(HAND)
      local a=C[W.sa]
      joint(GUARD,0,x+1.2*cos(a),y+1.2*sin(a),z,a,C[W.sb],C[W.sc])
    end
    if o.drum then
      local swing=sin(TAU*p.step)*p.pace*(1-p.fall)
      joint(DRUM,HIP,6.9*m.w+.4*swing,1.2,1.3,0,.3+.08*swing,-.1)
      -- On a seat and in a fall the drum stands on the ground.
      B.above(DRUM,6.6)
    end
    if o.carver then
      local c=act=='carve' and C[W.prop]*k or 0
      if c>.03 then local x,y,z=B.where(HAND) joint(CARVED,0,x+1.8,y-2.4,z+3,pi*.12,-.9,-.2) end show(CARVED,c)
    end
    if not o.age then
      local g=act=='give' and C[W.prop]*k or 0
      if g>.03 then local x,y,z=B.where(HAND) local a,b,c=B.where(HAND+1) spot(GIFT,0,(x+a)*.5+.6,(y+b)*.5,(z+c)*.5+1.4) end show(GIFT,g)
    end
  end
  local LOOPS=8
  -- The rope goes around over the head in a wide circle. Then the loop flies, closes and comes back.
  local function last(s,p,C)
    -- No streak follows a spear that left the hand.
    if C[W.stow]>.05 then for n=110,127 do Z[n]=0 end end
    if s.o.shape~='throw_rope' then return end
    local r=C[W.rope]*(p.act and p.k or 0)
    if r<.06 or p.fall>0 then for i=0,LOOPS-1 do Z[LOOP+i]=0 end Z[LINE],Z[GRASP]=0,0 return end
    Z[TOOL]=max(0,1-r*1.6)
    local at=p.at or .55
    if at>=1 then at=.55 end
    local x,y,z=B.where(HAND+1)
    local turn=TAU*3.5*p.u/max(.02,at)
    local flies=(p.act=='rope' or p.act=='throw') and p.u>=at
    local whip=p.act=='heavy' or p.act=='sweep'
    local cx,cy,cz,wide
    if flies then
      local h=max(C[W.heave],p.hit*(1-p.wind))
      cx,cy,cz,wide=x+30*h+2,y*.4,max(2,z-9*h),5*(.35+.65*p.follow)
    elseif whip then
      -- For a blow the rope is a long lash from the hand.
      local u,v,w=B.along(HAND+1,0)
      cx,cy,cz,wide=x+u*22*r,y+v*22*r,max(1.4,z+w*22*r),1.6
    else
      -- One side of the circle is above the hand.
      cx,cy,cz,wide=x+cos(turn)*5*r-2,y+sin(turn)*5*r,z+4.5*r,8.5*r
    end
    for i=0,LOOPS-1 do
      local a=turn+TAU*i/LOOPS
      spot(LOOP+i,0,cx-cos(a)*wide,cy-sin(a)*wide,max(.7,cz+(flies and 0 or sin(a*2+turn)*.7*r))) Z[LOOP+i]=1
    end
    local a,b,c=B.where(LOOP)
    spot(LINE,0,(x+a)*.5,(y+b)*.5,max(.7,(z+c)*.5-(flies and 2.4*max(0,1-p.follow) or 0))) spot(GRASP,HAND+1,0,0,0) Z[LINE],Z[GRASP]=1,1
  end
  local function whirl(s,p)
    if p.act=='sweep' and not s.m.bow then local at=p.at or 1 return TAU*ease((p.u-(at<1 and at-.2 or .4))/.46),p.k or 0 end
    return 0,0
  end
  M.ashkai=K.plan{
    acts={'flinch','roar','heavy','sweep','throw','leap','blow','rope','sneak','sing','drum','dance1','dance2','dance3','greet','point','carve','sit','cheer','give','kneel','look','shift','raise','laugh','hop','hide'},
    alias={blow='pipe'},beats={sing=true,drum=true,dance1=true,dance2=true,dance3=true},
    measure=measure,draw=shapes,base=base,moves=moves,place=place,last=last,whirl=whirl,falls=.95,gait={1,25,118,3.5},
    idle=function(o)
      if o.age then return {{'look',2.4},{'hop',1.3},{'laugh',1.8}} end
      if o.carver then return {{'look',3},{'shift',3,.24,.76}} end
      return {{'look',3.2},{'shift',3.2,.24,.76},{'kneel',3.4}}
    end}
end
