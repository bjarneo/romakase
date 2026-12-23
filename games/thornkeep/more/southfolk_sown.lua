-- The sown men. They grow from teeth in the earth, in bronze, with a white tooth on the shield.
-- Movements: sprout is the way out of the ground, wall is a pose that stays, quarrel is the fight with a neighbour,
-- and crumble is the fall, in which the man breaks into earth. All of them march in step.
local sin,cos,pi,max,min,abs,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor
local TAU=2*pi
local HIP,GUT,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND,TOOL,GUARD=1,2,3,4,6,8,10,12,14,16,18,19
local BLADE,BUTT,STRIP,CREST,CLOAK,HEAP,CRUMB=28,29,30,40,64,100,110
local STRIPS,HAIRS,CRUSTS,CRUMBS=10,9,6,6

return function(M,B)
  local W,ease,Rig=B.W,B.ease,B.kit.Rig
  local limb,ball,egg,tri,quad,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond
  local joint,aim,spot,stretch,Z=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z
  local bronze,shine,dark=0xcb8f3e,0xf2c468,0x8f5c2c
  local leather,strap,ink,bone=0x5a3626,0x7d4c2e,0x1a1026,0xfaf2dc
  local function draw(s,o,m)
    local w,skin=m.w,o.skin or 0x6b4836
    local crest,field=o.captain and 0xc8322c or 0xf0e6ce,o.field or 0x29304e
    -- Legs with greaves, and sandals.
    for i=0,1 do
      local d=1-2*i
      bond(s,THIGH+i,0,0,0,SHIN+i,0,0,0,2.35,1.75,skin)
      bond(s,SHIN+i,0,0,0,FOOT+i,0,0,.4,1.95,1.35,bronze)
      s.node=SHIN+i egg(s,.75,0,.35,1.6,1.7,1.7,shine)
      s.node=FOOT+i egg(s,1.2,0,-.5,2.7,1.55,1.3,strap)
    end
    -- The skirt of leather strips.
    s.node=HIP
    egg(s,0,0,.4,3.3*w,4.1*w,2.7,leather)
    for i=0,STRIPS-1 do
      local a=(i+.5)*TAU/STRIPS
      bond(s,HIP,cos(a)*3.5*w,sin(a)*4.3*w,.9,STRIP+i,0,0,0,1.15,1.05,i%2==0 and strap or leather)
    end
    egg(s,.1,0,2.3,3.75*w,4.75*w,.85,shine)
    -- The chest plate has the form of muscles.
    bond(s,HIP,0,0,3,CHEST,0,0,-2.6,3.35*w,4.1*w,bronze)
    s.node=CHEST
    egg(s,-.2,0,-2,3.7*w,5.2*w,3.6,bronze)
    for d=-1,1,2 do egg(s,2.3*w,d*2.05*w,-1.9,1.75,2.1*w,1.75,shine) end
    s.node=GUT
    for j=0,1 do for d=-1,1,2 do egg(s,2.75*w-j*.1,d*1.15,3.1-j*1.9,1,1.05,.95,j==0 and shine or bronze) end end
    s.node=CHEST
    egg(s,0,0,1.5,2.6,2.8,1.7,dark)
    if not o.captain then
      limb(s,-3.7*w,-2.6*w,-6.4,-3.4*w,3.3*w,.6,.7,.7,leather)
      for d=-1,1,2 do egg(s,-2.4*w,d*2.4*w,-1.5,1.6,2.2*w,2,shine) end
    end
    -- Arms.
    for i=0,1 do
      local d=1-2*i
      bond(s,ARM+i,0,0,0,FORE+i,0,0,0,1.75,1.45,skin)
      bond(s,ARM+i,.6,0,0,ARM+i,2.7,0,0,2.1,2.25,leather)
      s.node=ARM+i egg(s,0,0,0,2.5,2.35,2.35,bronze)
      bond(s,FORE+i,0,0,0,HAND+i,0,0,0,1.5,1.2,skin)
      s.node=FORE+i limb(s,.9,0,0,m.arm*.68,0,0,1.75,1.45,bronze)
      s.node=HAND+i ball(s,0,0,0,1.5,skin)
    end
    -- The helm covers the face. The dark slit has the form of a T.
    s.node=HEAD
    egg(s,-.45,0,1.1,3.7,3.3,3.45,bronze)
    egg(s,.7,0,-1.4,3.1,2.85,3,bronze)
    limb(s,-1.4,0,-2.8,-2.9,0,-3.6,2.4,1.5,dark)
    limb(s,3.45,-1.75,.1,3.45,1.75,.1,.95,.95,ink)
    limb(s,3.75,0,-.8,3.3,0,-3.6,.75,.75,ink)
    for d=-1,1,2 do
      limb(s,3.9,d*.3,1.5,2,d*3,1.2,.62,.55,shine)
      limb(s,3.6,d*1.35,-1.5,2.8,d*1.25,-4,.7,.8,bronze)
      dot(s,4.2,d*1.45,.15,o.eye or 0xfff0b8,3,2,2)
    end
    limb(s,4.2,0,1.4,4.45,0,-.8,.5,.45,shine)
    -- The crest. A captain wears it from ear to ear.
    -- m.hair holds the place of the end of each strand.
    m.hair={}
    for i=0,HAIRS-1 do
      local a=(i/(HAIRS-1)-.5)*(o.captain and 2.9 or 2.6)
      local u,v=sin(a),cos(a)
      if o.captain then
        m.hair[i]={-.5,u*7.6,v*7.2+1}
        bond(s,HEAD,-.5,u*3.2,v*3.4+1,CREST+i,0,0,0,1.15,1.5,crest)
      else
        a=a-.3 u,v=sin(a),cos(a)
        m.hair[i]={-.4+u*7.4,0,v*7+1}
        bond(s,HEAD,-.4+u*3.4,0,v*3.4+1,CREST+i,0,0,0,1,1.45,crest)
      end
    end
    -- The spear, with a leaf of bronze and a spike at its end.
    bond(s,BUTT,0,0,0,BLADE,-.3,0,0,.64,.64,0x8d6840)
    s.node=BUTT limb(s,.3,0,0,-2.4,0,0,.75,.2,shine)
    s.node=BLADE limb(s,-.6,0,0,2,0,0,.6,1.3,shine) limb(s,2,0,0,6.6,0,0,1.3,.15,shine)
    -- The round shield. Its sign is a tooth.
    s.node=GUARD
    egg(s,0,0,0,1.1,7.3,7.3,bronze)
    egg(s,.6,0,0,1.15,6.1,6.1,field)
    egg(s,-.55,0,0,.9,6.3,6.3,leather)
    egg(s,1.75,0,1.7,.7,3,1.9,bone)
    for d=-1,1,2 do egg(s,1.75,d*1.5,2.7,.7,1.6,1.3,bone) limb(s,2,d*1.6,.9,1.6,d*2.1,-3.6,1.25,.4,bone) end
    if o.captain then
      -- Four rows of points hold the cloak. The folds have two shades.
      for j=0,2 do for i=0,3 do
        local a=CLOAK+j*5+i
        quad(s,{0,0,0,a},{0,0,0,a+1},{0,0,0,a+6},{0,0,0,a+5},i%2==0 and 0xb42a2a or 0x8c2028)
      end end
    end
    -- Loose earth: a mound, the plates of the ground that breaks open, and the crumbs that fall.
    s.node=HEAP egg(s,0,0,0,1,1,1,0x5d4030)
    for i=1,CRUSTS do s.node=HEAP+i tri(s,{-.5,-2.6,-.4},{.2,2.9,-.4},{1.6,(i%3-1)*1.2,3.4},i%2==0 and 0x7d5a3e or 0x64452f,1) end
    for i=0,CRUMBS-1 do s.node=CRUMB+i egg(s,0,0,0,1,1,.8,i%3==0 and 0x8a6444 or 0x6a4a34) end
  end
  local function place(s,p,C,D)
    local m,w=s.m,s.m.w
    local step,gait=TAU*p.step,min(1,p.pace)*(1-p.fall)
    -- The shield follows the left hand and keeps its own direction.
    local x,y,z=B.where(HAND)
    joint(GUARD,0,x+1.2*cos(C[W.sa]),y+1.2*sin(C[W.sa]),z,C[W.sa],C[W.sb],C[W.sc])
    -- The strips of the skirt lie on the thighs.
    local lx,_,lz=B.where(SHIN)
    local rx,_,rz=B.where(SHIN+1)
    local hx,hy,hz=B.where(HIP)
    for i=0,STRIPS-1 do
      local a=(i+.5)*TAU/STRIPS
      local c,e=cos(a),sin(a)
      local side=max(0,min(1,.5+e*.75))
      local kx,kz=rx+(lx-rx)*side-hx,rz+(lz-rz)*side-hz
      -- The thigh pushes the strip in front of it.
      local push=max(-1.2,min(4.6,kx*.62*(c>0 and 1 or .45)))
      local up=max(0,kz+6.5)*max(0,c)*.6
      spot(STRIP+i,0,hx+c*4.4*w+push*(c>-.2 and 1 or .8),hy+e*5.1*w,max(.9,hz-5.4+up+.35*sin(step*2+i)*gait))
    end
    -- The crest swings behind the head.
    local vx=max(-3,min(3,(D[W.lean]-C[W.lean]+D[W.nod]-C[W.nod])*6+(D[W.fore]-C[W.fore])*.4))-gait*(.5+.5*sin(step*2))
    local vy=max(-3,min(3,(D[W.turn]-C[W.turn]+D[W.gaze]-C[W.gaze])*6))+gait*.6*sin(step)
    for i=0,HAIRS-1 do
      local q=m.hair[i]
      local u=s.o.captain and .5+.5*abs(i/(HAIRS-1)*2-1) or 1-.6*i/(HAIRS-1)
      spot(CREST+i,HEAD,q[1]+vx*u,q[2]+vy*u,q[3]-.15*abs(vx)*u)
    end
    local G=B.GROUND
    local fall,sink=p.fall,C[W.sink]
    if fall>0 then
      -- The man sinks into a heap of earth. The helm stays on top, and the shield and the spear fall beside it.
      local x,y,z=B.where(GUARD,G)
      local a=ease((fall-.18)/.45)
      joint(GUARD,G,x+(5.5-x)*a,y+(8-y)*a,z+(2.4-z)*a+12*a*(1-a),C[W.sa]+(.9-C[W.sa])*a,C[W.sb]+(-1.05-C[W.sb])*a+.12*sin(fall*40)*max(0,1-abs(fall-.7)*8),0)
      x,y,z=B.where(TOOL,G)
      local u,v,w=B.along(TOOL,0,G)
      a=ease((fall-.1)/.55)
      aim(TOOL,G,x+(3-x)*a,y+(-8.5-y)*a,z+(.9-z)*a,u+(.86-u)*a,v+(-.5-v)*a,w*(1-a)+.12*sin(fall*34)*max(0,1-abs(fall-.72)*7))
    end
    -- The spear. In the ground, only the part above it shows, so the point comes out first.
    -- A spear that stands on the ground slides through the hand while the man goes down.
    local slide=0
    if fall>0 or sink<=.01 then
      local _,_,up=B.along(TOOL,0,G)
      if up>.25 then slide=max(0,min(9,(-1.2-B.height(TOOL,-16.4,0,0))/up)) end
    end
    spot(BLADE,TOOL,16+slide,0,0) spot(BUTT,TOOL,-14+slide,0,0)
    Z[BLADE],Z[BUTT]=Z[TOOL],Z[TOOL]
    if s.o.captain then
      -- The cloak lies on the back down to the belt. From there it hangs down and streams out behind a runner.
      local flow=gait*(.22+.6*min(1,p.run))+max(0,min(.5,(C[W.fore]-D[W.fore])*.05+(C[W.lean]-D[W.lean])*.5))
      local back=B.where(HIP)-4.4*w-2.6
      local heel=min((B.where(FOOT)),(B.where(FOOT+1)))
      for i=0,4 do
        local v=i-2
        spot(CLOAK+i,CHEST,-3.3+.4*abs(v),v*2.6*w,1.9-.35*v*v)
        spot(CLOAK+5+i,CHEST,-5.2*w+.5*v*v,v*2.7*w,-6.5)
        local x,y,z=B.where(CLOAK+5+i)
        for j=1,2 do
          local wave=(sin(step*2-j*1.6+v*.9)*flow*1.6+.35*sin(TAU*p.time-j+v))
          x,y=x-(.5+5.2*flow)+wave*.6,y+v*.35+wave*.35-(D[W.turn]-C[W.turn])*2*j
          z=max(z-6.2+2.8*flow,1.1)
          -- The strips of the skirt and the foot behind him push the cloth out.
          x=min(x,back+.3*v*v)
          if j==2 then x=min(x,heel-2.8) end
          spot(CLOAK+5+j*5+i,0,x,y,z)
        end
      end
    end
    if sink>.01 then
      if fall>0 then for n=THIGH,FOOT+1 do Z[n]=Z[n]*(1-.95*sink) end end
      B.bury(1,17) B.bury(STRIP,STRIP+STRIPS-1) B.bury(CREST,CREST+HAIRS-1) B.bury(CLOAK,CLOAK+19)
      p.under=min(1,sink)
      if fall==0 then
        -- The shield lies flat when it breaks through the ground, and it turns up with the man.
        local _,_,z=B.where(GUARD,G)
        local x,y=B.where(GUARD)
        local flat=1.4*(1-ease((z+3)/12))
        joint(GUARD,0,x,y,max(z,.8+7.3*cos(flat))-C[W.pz],C[W.sa],C[W.sb]-flat,C[W.sc])
        Z[GUARD]=max(0,min(1,(z+4)/3))
        local x1,y1,z1=B.where(BUTT,G)
        local x2,y2,z2=B.where(BLADE,G)
        if z2<-6 then Z[BLADE],Z[BUTT]=0,0
        elseif z1<0 then
          local u=z2>z1 and min(.98,-z1/(z2-z1)) or 0
          spot(BUTT,G,x1+(x2-x1)*u,y1+(y2-y1)*u,0)
          Z[BUTT]=z2>0 and .85 or 0
          if z2<0 then Z[BLADE]=1+z2/6 end
        end
      end
    end
    -- The earth breaks open, and crumbs fall from the man.
    local earth,open=C[W.earth],1-fall
    spot(HEAP,G,fall>0 and 1 or 0,0,.1)
    stretch(HEAP,7.4*earth,7.8*earth,(1.5+2.6*fall)*earth)
    Z[HEAP]=earth>.02 and 1 or 0
    for i=1,CRUSTS do
      local a=i*TAU/CRUSTS+.3*sin(i*2.4)
      local big=(1+.3*sin(i*2.9))*min(1,earth*1.4)
      joint(HEAP+i,G,cos(a)*(4.6+1.4*earth),sin(a)*(5+1.4*earth),.3+1.6*fall,a,1.25-.75*earth*open+.2*sin(i*5),0)
      stretch(HEAP+i,big,big,big)
      Z[HEAP+i]=earth>.04 and 1 or 0
    end
    local crumbs=C[W.puff]
    for i=0,CRUMBS-1 do
      -- Each crumb falls again and again while the word puff runs from 0 to 1.
      local u=crumbs*3.2+i*.29
      local on=crumbs>0 and crumbs<1 and u>i*.29+.1 and u<3.1+i*.05
      u=u-floor(u)
      local a=i*2.4+floor(crumbs*3.2+i*.29)*1.3
      local r=4.5+3.5*u
      spot(CRUMB+i,G,cos(a)*r,sin(a)*r,max(.6,(24-10*sink-i%3*4)*(1-u*u)))
      Z[CRUMB+i]=on and (1.1+.4*(i%3))*(1-.4*u) or 0
    end
  end
  local base={hip=-.4,nod=.04,r={-1.2,.84,-1.45,.15},tool={1.5,-.03},l={-.78,.62,.85,.3},shield={.5,0,0},fl={3.8,.3},fr={-3.6,.6}}
  local function moves(o)
    -- The feet and the shield in the march. The spear stays up.
    local function march(hip,turn,t) return {hip=hip,lean=.06,turn=turn,l={-.68,.68,.62,.3},shield={.24,0,0},tool={t,-.03},r={-1.15,.84,-1.45,.15}} end
    local function crouch(hip,turn) return {hip=hip,lean=.42,nod=-.12,turn=turn,l={-.95,.74,.42,.3},shield={.08,-.1,0},r={-.25,.6,-1.25,.6},tool={.03,.12},slip=3} end
    return {
      rest={{0,{}},{1/4,{hip=-.75,nod=.09}},{2/4,{}},{3/4,{hip=-.75,nod=.09}}},
      alert={{hip=-1.8,lean=.16,turn=-.25,nod=-.05,r={-1.9,.6,-1.45,.35},tool={.1,.28},l={-.62,.68,.55,.3},shield={.16,.04,0},fl={5.2,.3},fr={-5,.8,.25}}},
      walk={{0,march(-.4,.05,1.36)},{1/4,march(.4,0,1.44)},{2/4,march(-.4,-.05,1.36)},{3/4,march(.4,0,1.44)}},
      run={{0,{lean=.2,r={-1.9,.6,-1.45,.35},tool={.1,.2},l={-.6,.68,.6,.3},shield={.2,.1,0}}},{2/4,{lean=.2,r={-1.9,.52,-1.45,.35},tool={.05,.2},l={-.6,.7,.6,.3},shield={.2,.1,0}}}},
      -- A thrust over the shield, and one from the hip.
      blow={{
        {hip=-1.2,fore=-1.4,lean=-.04,turn=-.55,r={2.5,.5,-1.55,.9},tool={-.1,.45},l={-.35,.75,.6,.3},shield={.1,.05,0},fl={4.6,.3},fr={-4.2,.8,.2}},
        {hip=-2.6,fore=3.4,lean=.32,turn=.5,nod=-.1,r={.2,1,-.7,.6},tool={-.2,-.32},l={-.9,.6,1.2,.3},shield={.6,0,0},fl={7,.3},fr={-4.8,.8,.6}},
        {hip=-2,fore=2,lean=.2,turn=.2,r={.1,.8,-1,.5},tool={-.1,0},l={-.8,.62,1,.3},shield={.4,0,0},fl={6,.3},fr={-4.6,.8,.4}}},{
        {hip=-2.2,fore=-1.8,lean=.1,turn=-.65,r={-2.4,.5,-1.5,.4},tool={.12,.55},l={-.4,.75,.55,.3},shield={.05,.05,0},fl={4.8,.3},fr={-4.4,.8,.2}},
        {hip=-3.4,fore=3.6,lean=.36,turn=.5,nod=-.1,r={-.35,1,-.7,.3},tool={.05,-.32},l={-.95,.6,1.25,.3},shield={.65,0,0},fl={7.4,.3},fr={-5,.8,.7}},
        {hip=-2.4,fore=2,lean=.22,turn=.2,r={-.6,.8,-1,.3},tool={.1,0},l={-.8,.62,1,.3},shield={.4,0,0},fl={6,.3},fr={-4.6,.8,.4}}}},
      heavy={up={{.55,{hip=-3,fore=-3,lean=.05,turn=-.85,yaw=-.3,r={-2.7,.5,-1.5,.5},tool={.04,.7},l={-.25,.8,.55,.3},shield={.05,0,0},fl={6,.2,-.25,1},fr={-5,.8,.1}},0,0},{1,{hip=-3.6,fore=-3.8,lean=.02,turn=-1,yaw=-.35,r={-2.7,.55,-1.5,.5},tool={.04,.8},l={-.2,.85,.5,.3},shield={0,0,0},fl={6,.2,-.3,1.4},fr={-5,.8,.1}}}},
        hit={hip=-5,fore=5.5,lean=.5,turn=.65,yaw=.2,nod=-.15,r={-.05,1,-.55,.4},tool={-.06,-.45},slip=6,l={-1.9,.7,1.7,.3},shield={1.2,0,0},fl={11,.3},fr={-6.5,.9,.9}},
        back={{0,{hip=-5.4,fore=5.8,lean=.56,turn=.7,yaw=.2,nod=-.15,r={-.1,1,-.55,.4},tool={-.1,-.45},slip=6,l={-1.9,.7,1.8,.3},shield={1.2,0,0},fl={11,.3},fr={-6.5,.9,.9}},0,0},{.35,{hip=-4.6,fore=4,lean=.4,turn=.3,nod=-.1,r={-.4,.8,-.8,.4},tool={.05,-.2},slip=3,l={-1.2,.65,1.3,.3},shield={.8,0,0},fl={10,.3},fr={-6,.9,.7}}},{.7,{hip=-1.6,fore=.5,lean=.12,r={-1,.7,-1.3,.3},tool={.9,0},l={-.8,.62,.9,.3},shield={.4,0,0},fl={5,.3},fr={-4,.7,.2}}}}},
      sweep={up={{.6,{hip=-2.4,lean=.12,turn=-1.05,yaw=-.5,r={-1.2,.85,-1.7,.4},tool={-.12,-.9,0},slip=3,l={-.5,.6,.2,.3},shield={-.2,0,0},fl={5,.4},fr={-4.5,.8,.2}},0,0},{1,{hip=-2.8,lean=.14,turn=-1.2,yaw=-.6,r={-1.2,.9,-1.8,.4},tool={-.12,-1.05,0},slip=3,l={-.5,.6,.2,.3},shield={-.3,0,0},fl={5,.4},fr={-4.5,.8,.2}}}},
        hit={hip=-3.6,fore=1.5,lean=.26,r={-.6,1,-.6,.3},tool={-.14,.1,0},slip=6,l={-1.4,.7,1.6,.3},shield={.9,0,0},fl={6,.5},fr={-4.8,.8,.4}},
        back={{0,{hip=-3.2,fore=1.5,lean=.2,turn=.95,yaw=.45,r={-.55,.9,.1,.3},tool={-.1,.95,0},slip=5,l={-1.9,.7,2,.3},shield={1.6,0,0},fl={6,.5},fr={-4.8,.8,.5}},0,0},{.4,{hip=-2.4,lean=.14,turn=.5,yaw=.2,r={-.8,.75,-.6,.3},tool={.2,.5,0},slip=2,l={-1.4,.66,1.5,.3},shield={1,0,0},fl={5,.4},fr={-4.4,.8,.3}}}}},
      -- The shoulder and the shield go into the foe.
      bash={up={{.6,{hip=-3.4,fore=-2.6,lean=.2,turn=.55,yaw=.2,r={-1.5,.7,-1.6,.3},tool={.5,-.4},l={-1.5,.45,.9,.4},shield={.5,-.1,0},fl={2,.4,-.2,1},fr={-5,.8,.1}},0,0},{1,{hip=-4,fore=-3.2,lean=.26,turn=.7,yaw=.3,r={-1.5,.7,-1.6,.3},tool={.45,-.45},l={-1.5,.4,.9,.4},shield={.6,-.1,0},fl={2,.4,-.3,1.4},fr={-5,.8,.1}}}},
        hit={hip=-2.6,fore=5,lean=.3,turn=-.55,yaw=-.25,nod=-.1,r={-1.9,.7,-1.8,.3},tool={.6,.5},l={-.22,.95,.25,.5},shield={-.05,-.25,0},fl={9.5,.3},fr={-6.5,.8,.8}},
        back={{0,{hip=-2.8,fore=5.2,lean=.36,turn=-.6,yaw=-.28,nod=-.1,r={-1.9,.7,-1.8,.3},tool={.6,.5},l={-.2,.97,.2,.5},shield={-.08,-.3,0},fl={9.5,.3},fr={-6.5,.8,.8}},0,0},{.45,{hip=-2.4,fore=2.4,lean=.16,turn=-.2,r={-1.6,.7,-1.5,.3},tool={.9,.1},l={-.5,.72,.5,.4},shield={.2,-.1,0},fl={7,.3},fr={-5,.8,.4}}}}},
      -- The spear leaves the hand at the blow. A new one is in the hand when the arm is back.
      throw={up={{.5,{hip=-1.2,fore=-2.6,lean=-.3,turn=-.85,yaw=-.35,r={2.7,.7,-1.6,.9},tool={.16,.75},l={.2,.92,.8,.3},shield={.3,.2,0},fl={7,.2,-.3,1.6},fr={-5,.7,.1}},0,0},{1,{hip=-1.6,fore=-3.2,lean=-.36,turn=-1,yaw=-.4,r={2.8,.75,-1.7,.9},tool={.2,.85},l={.25,.95,.75,.3},shield={.25,.2,0},fl={7,.2,-.35,2},fr={-5,.7,.1}}}},
        hit={hip=-2.4,fore=4,lean=.4,turn=.55,yaw=.1,nod=-.1,r={.5,1,-.7,.6},tool={.1,-.4},bare=1,l={-1.5,.7,1.6,.3},shield={1,0,0},fl={8.5,.3},fr={-6,.8,.9}},
        back={{0,{hip=-3,fore=4,lean=.55,turn=.75,yaw=.2,nod=-.1,r={-.9,.95,.3,.3},tool={-.3,0},bare=1,l={-1.7,.7,1.8,.3},shield={1.1,0,0},fl={8.5,.3},fr={-6,.8,1}},0,0},{.35,{hip=-2.2,fore=2,lean=.25,turn=0,r={-2.2,.7,-1.2,.4},tool={1.2,0},bare=1,l={-1,.65,1.2,.3},shield={.6,0,0},fl={6,.3},fr={-5,.8,.5}},0,0},{.6,{hip=-1,lean=.05,r={-1.2,.8,-1.45,.2},tool={1.5,0}}}}},
      -- The point of the spear comes first, then the crest, the shield and the man. Earth falls from him.
      sprout={whole=true,
        {0,{pz=-62,sink=1,r={1.25,.9,-.9,.6},tool={1.56,0},l={-.2,.62,.45,.4},shield={.25,0,0},fl={1,.3},fr={-1,.3}},0,0},
        {.12,{pz=-55,sink=1,earth=.6,r={1.25,.9,-.9,.6},tool={1.56,0},l={-.2,.62,.45,.4},shield={.25,0,0},fl={1,.3},fr={-1,.3}}},
        {.28,{pz=-41,sink=1,earth=.9,puff=.05,nod=.35,r={1.25,.9,-.9,.6},tool={1.5,.05},l={-.2,.62,.45,.4},shield={.25,0,0},fl={1,.3},fr={-1,.3}}},
        {.38,{pz=-36,sink=1,earth=1,puff=.2,nod=.3,r={1.1,.88,-1,.6},tool={1.62,-.05},l={-.2,.62,.45,.4},shield={.25,0,0},fl={1,.3},fr={-1,.3}}},
        {.6,{pz=-13,sink=.5,earth=1.05,puff=.5,nod=.2,lean=.1,r={.1,.85,-1.25,.5},tool={1.45,0},l={-.35,.62,.5,.4},shield={.2,-.1,0},fl={1,.3},fr={-1,.3}}},
        {.69,{pz=-12,sink=.45,earth=1.05,puff=.6,nod=.35,lean=.22,hip=-1,r={-.4,.8,-1.4,.4},tool={1.4,0},l={-.5,.62,.6,.4},shield={.25,-.1,0},fl={3,.4,0,2},fr={-1,.3}}},
        {.84,{pz=0,sink=0,earth=.7,puff=.8,hip=-2.6,nod=.15,lean=.2,l={-.6,.62,.7,.3},shield={.4,0,0},fl={5,.6},fr={-3,.8}}},
        {.93,{earth=.25,puff=.95,hip=.4,lean=-.1,nod=-.12,l={-.7,.66,1,.3},shield={.6,0,0}}},
        {1,{puff=1},0,0}},
      -- One knee goes down, the shield covers him, and the spear points over its rim.
      wall={enter={{.35,{hip=-1.4,lean=.1,fl={6,.3,-.1,2.5},l={-.4,.8,.6,.3},shield={.2,0,0},r={-.8,.7,-1.4,.4},tool={.9,.1}}},{.75,{hip=-5.4,fore=.6,lean=.36,nod=-.1,l={-.66,.82,.35,.4},shield={.06,-.08,0},r={-.2,.55,-1.25,.6},tool={.15,.1},slip=3,fl={7,.2},fr={-6.4,.4,1}}},{1,{hip=-6.1,fore=.8,lean=.4,nod=-.14,l={-.72,.82,.26,.4},shield={.05,-.1,0},r={-.25,.55,-1.2,.6},tool={.03,.1},slip=3,fl={7,.2},fr={-6.4,.4,1.35}}}},
        stay={{0,{hip=-6.1,fore=.8,lean=.4,nod=-.14,l={-.72,.82,.26,.4},shield={.05,-.1,0},r={-.25,.55,-1.2,.6},tool={.03,.1},slip=3,fl={7,.2},fr={-6.4,.4,1.35}}},{2/4,{hip=-6.1,fore=.8,lean=.43,nod=-.12,gaze=.08,l={-.72,.82,.26,.4},shield={.05,-.1,0},r={-.25,.52,-1.2,.6},tool={.05,.12},slip=3,fl={7,.2},fr={-6.4,.4,1.35}}}},
        go={{0,crouch(-2.6,.05)},{1/4,crouch(-1.4,0)},{2/4,crouch(-2.6,-.05)},{3/4,crouch(-1.4,0)}},
        blow={{hip=-5.6,fore=-.4,lean=.24,nod=-.1,turn=-.3,l={-.68,.82,.26,.4},shield={.05,-.1,0},r={1.9,.4,-1.35,.9},tool={.02,.3},slip=2,fl={7,.2},fr={-6.4,.4,1.35}},
          {hip=-5.4,fore=2.4,lean=.52,nod=-.2,turn=.4,l={-.82,.84,.34,.4},shield={.1,-.15,0},r={.12,1,-.75,.6},tool={-.1,-.25},slip=6,fl={7,.2},fr={-6.4,.4,1.35}},
          {hip=-5.8,fore=1.6,lean=.46,nod=-.16,turn=.1,l={-.76,.84,.3,.4},shield={.06,-.1,0},r={0,.75,-1,.6},tool={0,0},slip=4,fl={7,.2},fr={-6.4,.4,1.35}}}},
      -- He turns to his neighbour, pushes him two times and shouts at him.
      quarrel={again=.5,
        {.14,{spin=.75,gaze=.35,hip=-1.4,fore=-1.4,lean=-.1,turn=.3,r={-.9,.75,-1.8,.3},tool={1.3,-.4},l={-.9,.45,.8,.4},shield={.3,0,0},fl={3,.6},fr={-4,.8}}},
        {.24,{spin=1.05,gaze=.1,hip=-2.6,fore=3.4,lean=.3,turn=-.4,r={-1.2,.8,-2,.3},tool={1.1,-.4},l={-.15,.95,.4,.5},shield={0,-.15,0},fl={8,.4},fr={-5,.8,.5}},2,0},
        {.38,{spin=1.05,gaze=.1,hip=-1.6,fore=-.8,lean=-.12,turn=.35,r={-.9,.75,-1.8,.3},tool={1.35,-.4},l={-.9,.45,.8,.4},shield={.3,0,0},fl={6,.5},fr={-5,.8,.1}}},
        {.48,{spin=1.05,gaze=.1,hip=-2.8,fore=3.8,lean=.34,turn=-.45,r={-1.2,.8,-2,.3},tool={1.1,-.4},l={-.12,.97,.35,.5},shield={0,-.2,0},fl={8.5,.4},fr={-5,.8,.6}},2,0},
        {.62,{spin=1.05,hip=.2,fore=-1,lean=-.2,nod=-.3,cock=.12,r={1.1,.85,-1.6,.6},tool={1.6,-.3},l={-.7,.6,1.2,.4},shield={.7,0,0},fl={5,.6},fr={-4,.8}}},
        {.72,{spin=1.05,hip=-.6,fore=.4,lean=.05,nod=.2,cock=-.12,r={.8,.8,-1.6,.6},tool={1.4,-.3},l={-.7,.6,1.2,.4},shield={.7,0,0},fl={5,.6},fr={-4,.8}}},
        {.82,{spin=.9,hip=.2,fore=-1,lean=-.16,nod=-.25,cock=.1,r={1.1,.85,-1.6,.6},tool={1.6,-.3},l={-.7,.6,1.2,.4},shield={.7,0,0},fl={5,.6},fr={-4,.8}}}},
      -- The spear hits the shield three times, then it goes up.
      roar={
        {.08,{hip=-.6,lean=-.02,turn=-.2,r={-.1,.88,-1.4,.7},tool={1.15,-.7},l={-.62,.5,.62,.4},shield={.18,-.08,0},fl={4.6,.5},fr={-3.6,.8}},0,0},
        {.15,{hip=-2,lean=.14,turn=.12,r={-.38,.84,-.5,.5},tool={1.08,.95},l={-.62,.66,.62,.4},shield={.1,.06,0},fl={4.6,.5},fr={-3.6,.8}},2.6,0},
        {.25,{hip=-.6,lean=-.02,turn=-.24,r={-.05,.88,-1.45,.7},tool={1.1,-.75},l={-.62,.5,.62,.4},shield={.18,-.08,0},fl={4.6,.5},fr={-3.6,.8}},0,0},
        {.32,{hip=-2,lean=.14,turn=.12,r={-.38,.84,-.5,.5},tool={1.08,.95},l={-.62,.66,.62,.4},shield={.1,.06,0},fl={4.6,.5},fr={-3.6,.8}},2.6,0},
        {.44,{hip=-.2,lean=-.08,turn=-.36,r={.1,.9,-1.5,.7},tool={1,-.95},l={-.55,.55,.6,.4},shield={.22,-.12,0},fl={4.6,.5},fr={-3.6,.8}},0,0},
        {.51,{hip=-2.8,lean=.22,turn=.2,r={-.42,.86,-.45,.5},tool={1.02,1.05},l={-.64,.66,.62,.4},shield={.05,.1,0},fl={4.6,.5},fr={-3.6,.8}},2.8,0},
        {.68,{hip=.4,lean=-.22,nod=-.35,r={1.3,.98,-1.3,.7},tool={1.45,-.12},l={-.5,.75,1.5,.4},shield={.9,-.1,0},fl={4.6,.8},fr={-3.6,1}},0,0},
        {.87,{hip=.6,lean=-.25,nod=-.4,r={1.35,1,-1.3,.7},tool={1.5,-.1},l={-.45,.78,1.55,.4},shield={.95,-.1,0},fl={4.6,.8},fr={-3.6,1}},0,0}},
      flinch={{.16,{hip=-1.8,fore=-2.8,lean=-.42,turn=.3,side=.08,nod=-.3,r={-1.5,.8,-1.9,.3},tool={1.9,.3},l={.5,.6,.7,.5},shield={.9,-.3,.4},fl={2,.4,-.3,1},fr={-6,.6}},0,0},{.6,{hip=-1.8,fore=-1,lean=.12,nod=.35,l={-.4,.6,.6,.4},shield={.3,.1,.1}}}},
      -- The spear goes up, then the fist meets the chest.
      salute={
        {.26,{hip=.4,lean=-.08,nod=-.12,r={.5,.8,-1.35,.4},tool={1.55,0},l={-1.05,.66,1.1,.3},shield={.8,0,0},fl={2.2,0},fr={-1.8,0}},0,0},
        {.42,{hip=0,lean=.02,nod=.1,r={-.5,.52,-.15,.5},tool={1.5,.1},l={-1.1,.66,1.1,.3},shield={.8,0,0},fl={2.2,0},fr={-1.8,0}},2,0},
        {.55,{hip=-.4,lean=.14,nod=.4,r={-.5,.5,-.15,.5},tool={1.5,.1},l={-1.1,.66,1.1,.3},shield={.8,0,0},fl={2.2,0},fr={-1.8,0}}},
        {.8,{hip=-.4,lean=.14,nod=.4,r={-.5,.5,-.15,.5},tool={1.5,.1},l={-1.1,.66,1.1,.3},shield={.8,0,0},fl={2.2,0},fr={-1.8,0}},0,0}},
      -- The spear calls the others.
      raise={mark=.42,
        {.2,{hip=-1.6,lean=.12,turn=-.2,r={-1.6,.7,-1.5,.3},tool={1.3,-.2},fl={4.6,.4},fr={-3.8,.8}},0,0},
        {.42,{hip=.6,lean=-.2,nod=-.32,r={1.45,1,-1.25,.7},tool={1.45,-.05},l={-.5,.72,1.3,.4},shield={.8,-.1,0},fl={4.6,.5},fr={-3.8,.8}},1.8,0},
        {.62,{hip=.4,lean=-.18,nod=-.3,r={1.45,1,-1.25,.7},tool={1.55,-.05},l={-.5,.72,1.3,.4},shield={.8,-.1,0},fl={4.6,.5},fr={-3.8,.8}}},
        {.78,{hip=-1.8,fore=1,lean=.16,nod=-.05,r={.05,1,-.9,.5},tool={.05,0},l={-.6,.7,1,.4},shield={.6,0,0},fl={5.6,.4},fr={-4.2,.8,.2}},1.6,0},
        {.9,{hip=-1.8,fore=1,lean=.16,nod=-.05,r={.02,.98,-.9,.5},tool={.03,0},l={-.6,.7,1,.4},shield={.6,0,0},fl={5.6,.4},fr={-4.2,.8,.2}},0,0}},
      leap={mark=.7,
        {.22,{hip=-5,lean=.5,nod=-.3,r={-2,.7,-1.6,.4},tool={.3,.2},l={-1.4,.7,1,.3},shield={.3,.1,0}},0,0},
        {.45,{hip=.6,lean=-.1,r={2.2,.8,-1.2,.9},tool={-.3,.2},l={.1,.7,.8,.4},shield={.3,-.3,0},fl={3,.4,.6,6},fr={-3,.4,.9,4.5}}},
        {.7,{hip=-5.4,fore=2,lean=.6,nod=-.3,r={-.2,1,-.5,.5},tool={-.55,0},slip=2,l={-1,.7,1.4,.3},shield={.7,0,0},fl={7,.4},fr={-6,.6,1}},2.4,0},
        {.84,{hip=-4,fore=1,lean=.4,nod=-.1,r={-.6,.8,-.9,.4},tool={.1,0},l={-.9,.66,1,.3},shield={.5,0,0},fl={6,.4},fr={-5,.7,.5}}}},
      look={{.2,{gaze=.8,turn=.14,left=.4,l={-.7,.66,1,.3},shield={.7,0,0}},0,0},{.44,{gaze=.75,turn=.14,left=.4,l={-.7,.66,1,.3},shield={.7,0,0}},0,0},{.62,{gaze=-.75,turn=-.14,left=-.4,l={-.8,.64,.7,.3},shield={.3,0,0}},0,0},{.86,{gaze=-.7,turn=-.14,left=-.4,l={-.8,.64,.7,.3},shield={.3,0,0}},0,0}},
      -- He lifts the spear, and the end of the shaft hits the ground two times.
      tap={{.16,{hip=.2,r={-.62,.8,-1.4,.4},tool={1.46,-.03},side=.05,nod=-.04},0,0},{.25,{hip=-1.1,r={-1.24,.88,-1.45,.15},nod=.14},2.4,0},{.33,{hip=-.9,r={-1.18,.86,-1.45,.15},nod=.1}},
        {.48,{hip=.2,r={-.62,.8,-1.4,.4},tool={1.46,-.03},side=.05,nod=-.04},0,0},{.57,{hip=-1.1,r={-1.24,.88,-1.45,.15},nod=.14},2.4,0},{.74,{hip=-.6}}},
      -- He puts his weight on the left leg, lets the shield sink, and turns the stiff neck.
      shift={{.2,{hip=-1,left=1.9,side=-.12,turn=.16,cock=.16,nod=.08,l={-1.18,.74,1.25,.2},shield={.9,.14,.2},tool={1.44,.12},fr={-2.6,1.5,.5}},0,0},{.42,{hip=-1,left=1.9,side=-.12,turn=.16,cock=-.2,nod=-.06,l={-1.18,.74,1.25,.2},shield={.9,.14,.2},tool={1.44,.12},fr={-2.6,1.5,.5}},0,0},{.62,{hip=-1.2,left=1.9,side=-.13,turn=.16,cock=.12,nod=.1,l={-1.2,.75,1.25,.2},shield={.92,.16,.22},tool={1.44,.12},fr={-2.6,1.5,.5}},0,0},{.8,{hip=-1,left=1.7,side=-.1,turn=.12,l={-1.1,.7,1.15,.2},shield={.8,.1,.12},tool={1.46,.08},fr={-2.8,1.3,.4}}}},
      fall={
        {0,{}},
        {.1,{hip=-1,fore=-2,lean=-.35,turn=.25,nod=-.3,r={-.8,.9,-2,.4},tool={1.2,-.5},l={.2,.8,1.4,.4},shield={.9,-.2,0},earth=.2,puff=.05}},
        {.24,{hip=-5,lean=.2,nod=.3,pz=-2,sink=.1,earth=.6,puff=.2,r={-1.2,.8,-1.8,.3},tool={.9,-.6},l={-1,.7,1.4,.3},shield={.9,-.2,0},fl={2,.6},fr={-3,.8}}},
        {.55,{hip=-5,lean=.12,nod=.25,cock=.2,pz=-19,sink=.7,earth=1.15,puff=.6,r={-1.2,.8,-1.8,.3},l={-1,.7,1.4,.3},fl={2,.6},fr={-3,.8}}},
        {.66,{hip=-5,lean=.1,nod=.3,cock=.42,pz=-21.5,sink=.9,earth=1.25,puff=.75,r={-1.2,.8,-1.8,.3},l={-1,.7,1.4,.3},fl={2,.6},fr={-3,.8}},0,0},
        {1,{hip=-5,lean=.1,nod=.32,cock=.46,pz=-22,sink=.9,earth=1.2,puff=1,r={-1.2,.8,-1.8,.3},l={-1,.7,1.4,.3},fl={2,.6},fr={-3,.8}},0,0}},
    }
  end
  M.sown=B.plan{acts={'flinch','roar','heavy','sweep','bash','throw','raise','leap','sprout','wall','quarrel','salute','look','tap','shift'},
    idle={{'look',2.8},{'tap',1.8},{'shift',3.2,.2,.8}},held=.45,base=base,moves=moves,draw=draw,place=place,falls=1.1,anger=true,gait={62,100,2.3},
    measure=function(m,o) return {step=1.25,armed=true,long=23,first=.28} end}
end
