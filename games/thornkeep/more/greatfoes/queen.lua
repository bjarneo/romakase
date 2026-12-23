-- The Drowned Queen: the queen of a city that the sea took. She does not walk. She glides in a pool of black water that goes with her,
-- and her hair and her gown move as if she were still below the sea.
-- Movements: sing is a pose that stays. sink is a pose that stays, in which only the pool is there, and rise leads out of it. raise
-- calls four hands of water out of the pool, and grab sends one of them to the front. In her fall the hands pull her under.
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
local TAU=2*pi
local HIP,CHEST,HEAD,ARM,FORE,HAND,TOOL=1,3,4,12,14,16,18
local GOWN,HAIR,SLEEVE,WEED,EYE,LIP,FINGER,TEAR,WATER,DROP,ORB,POOL,CROWN,BUTT=24,48,88,96,102,104,106,114,116,140,148,150,155,156
local COLS,LINKS,HANDS,DROPS=8,5,4,8

return function(M,B,K)
  local W,ease,Rig=B.W,B.ease,B.kit.Rig
  local limb,ball,egg,quad,dot,bond,cloth=Rig.limb,Rig.ball,Rig.egg,Rig.quad,Rig.dot,Rig.bond,Rig.cloth
  local joint,aim,spot,stretch,Z,V=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z,Rig.weave
  local also,keep=K.also,K.keep
  local prongs={{22,0},{20.4,4.6},{20.4,-4.6}}  -- The ends of the trident on its own axes.
  -- The locks of the hair: the root on the head, the way out, the length and the speed.
  local locks={{-.8,.3,2.9,-.3,.1,1.14,2},{-.2,1.8,2.3,-.05,.6,1,3},{-.2,-1.8,2.3,-.05,-.6,.96,2},{-1.5,2.4,.8,-.35,1,1,2},{-1.5,-2.4,.8,-.35,-1,1.06,3},{-2.4,1.1,1.1,-.9,.45,1.1,3},{-2.4,-1.1,.7,-.9,-.5,1.02,2},{-2.2,0,-.6,-1.15,-.05,.94,2}}
  -- The hands of water: the place around her and the size.
  local hands={{11,7,1},{10,-8,.92},{-6,11,.84},{-7,-10.5,.9}}
  -- The drops that cover her in the fall: the part of the body, the height above it, and the size.
  local flesh={{HIP,0,3.6},{HIP,4,3.2},{CHEST,-2.6,3.8},{CHEST,1.4,3},{HEAD,.4,3.4},{ARM,0,2.2},{ARM+1,0,2.2},{HIP,-5,4.4}}
  local function draw(s,o,m)
    local arm=m.arm
    m.stride={60,60,30,60,1.2}
    local skin,pale=o.skin or 0x8fbfa6,o.pale or 0xb9dfc3
    local gown,gown2,foam=o.gown or 0x1f5f6c,o.gown2 or 0x2d8482,o.trim or 0xa6e6d0
    local coral,coral2,pearl=o.coral or 0xe4553f,0xff9a72,0xf6f0e4
    local hair,hair2=o.hair or 0x1b2036,0x2c3a5c
    local gold,shine,rust,weed=0xc79a3e,0xf4d67c,0x4f8f7c,0x55883a
    local water,water2,ink=o.water or 0x3f9db0,0xb6f0ee,0x141828
    -- The pool: black water with a green edge and foam.
    s.node=POOL Rig.pool(s,0,0,0,18,18,0x0f303a)
    s.node=POOL+1 Rig.pool(s,0,0,.05,15.5,15.5,0x070d16)
    s.node=POOL+2 Rig.wave(s,0,0,.1,10.4,10.4,6,0x9fe6d8)
    -- The gown: three rings that get wider and lighter, and end in rags.
    local cols={gown,K.tone(gown,1.14)}
    for i=0,COLS-1 do
      local a,b=(i-.5)*TAU/COLS,(i+.5)*TAU/COLS
      local j=(i+1)%COLS
      local c=cols[i%2+1]
      local g=GOWN
      cloth(s,{cos(a)*2.9,sin(a)*3.6,2.8,HIP},{cos(b)*2.9,sin(b)*3.6,2.8,HIP},{0,0,0,g+j},{0,0,0,g+i},i==0 and gown2 or c,i==0 and V.leaf or V.fold1,i==0 and foam or c,0)
      cloth(s,{0,0,0,g+i},{0,0,0,g+j},{0,0,0,g+COLS+j},{0,0,0,g+COLS+i},i==0 and gown2 or c,i==0 and V.leaf or V.fold1,i==0 and foam or c,0)
      cloth(s,{0,0,0,g+COLS+i},{0,0,0,g+COLS+j},{0,0,0,g+COLS*2+j},{0,0,0,g+COLS*2+i},i%2==0 and gown2 or K.tone(gown2,1.12),V.fold2+V.torn+V.lined,foam,0)
    end
    -- The body: a narrow waist, a belt of pearls and a shell of gold.
    bond(s,HIP,0,0,2.4,CHEST,-.1,0,-4.4,2.7,2.6,gown)
    s.node=HIP egg(s,.1,0,3,3.1,3.8,.8,gold) for j=-2,2 do ball(s,3.1-abs(j)*.55,j*1.35,2.4-abs(j)*-.25,.75,pearl) end
    s.node=CHEST egg(s,-.2,0,-2.9,2.8,4,3.5,gown) for d=-1,1,2 do egg(s,1.6,d*1.65,-3,1.85,1.95,1.9,gown2) end
    egg(s,-.2,0,.1,2.5,3.7,1.1,skin) bond(s,CHEST,0,0,.6,HEAD,-.2,0,-2.4,1.3,1.2,skin)
    egg(s,2.6,0,-1.1,.9,1.5,1.3,shine) for d=-1,1,2 do ball(s,2.1,d*1.9,-.5,.75,pearl) ball(s,1.2,d*3,.4,.7,pearl) egg(s,-.4,d*3.9,.5,1.5,1.3,1,gold) end
    -- The arms, with sleeves of torn cloth that float behind them.
    for i=0,1 do
      local d=1-2*i
      s.node=ARM+i ball(s,.1,0,0,1.75,skin) bond(s,ARM+i,.3,0,0,FORE+i,0,0,0,1.55,1.3,skin) bond(s,FORE+i,0,0,0,HAND+i,-.6,0,0,1.35,1.05,pale)
      s.node=FORE+i limb(s,arm*.68,0,0,arm*.82,0,0,1.5,1.45,gold)
      for j=0,2 do bond(s,FORE+i,arm+.5,(j-1)*.7,0,FINGER+i*4+j,0,0,0,.65,.3,pale) end
      bond(s,FORE+i,arm+.1,-d*.8,0,FINGER+i*4+3,0,0,0,.65,.3,pale)
      local q=SLEEVE+i*4
      cloth(s,{arm*.55,0,-1,ARM+i},{arm*.55,0,1,FORE+i},{0,0,0,q+1},{0,0,0,q},gown2,V.fold1+V.lined,foam,0)
      cloth(s,{0,0,0,q},{0,0,0,q+1},{0,0,0,q+3},{0,0,0,q+2},gown2,V.fold1+V.torn+V.lined,foam,0)
    end
    -- The face.
    s.node=HEAD
    egg(s,0,0,.4,2.9,2.7,3.2,skin) egg(s,1,0,-1.5,1.8,1.75,1.7,skin) limb(s,2.7,0,.8,3.2,0,-.6,.45,.55,pale)
    for d=-1,1,2 do egg(s,1.7,d*1.4,-.8,1.2,1,1,pale) limb(s,2.9,d*.5,1.2,2,d*2.4,1.5,.4,.3,ink) end
    for i=0,1 do s.node=EYE+i egg(s,0,0,0,.6,.95,.62,0xd8fff4,true) end
    s.node=LIP egg(s,0,0,0,.6,1,1,0x1c2438) s.node=LIP+1 limb(s,0,-.55,0,0,.55,0,.42,.42,0x3c5a78)
    -- The hair floats up. All links of one lock share a number, so no ink divides them.
    s.node=HEAD egg(s,-1.1,0,1.2,3,3.05,3.1,hair)
    for i,q in ipairs(locks) do
      local n=HAIR+(i-1)*LINKS
      s.n=70+i*4
      local id,c=s.n,i%3==0 and hair2 or hair
      bond(s,HEAD,q[1],q[2],q[3],n,0,0,0,1.75,1.75,c)
      for j=0,LINKS-2 do s.n=id bond(s,n+j,0,0,0,n+j+1,0,0,0,1.75-j*.3,1.45-j*.32,c) end
    end
    s.n=110
    -- The crown of coral, with a pearl on the brow.
    s.node=CROWN
    egg(s,-.2,0,0,3.1,3.15,.8,coral)
    for j=0,4 do
      local a=(j-2)*.62
      local c,e,h=cos(a)*2.9,sin(a)*3,j==2 and 5.6 or j%2==1 and 4.2 or 3
      limb(s,c,e,.2,c*1.12,e*1.2,h*.62,.75,.6,coral) limb(s,c*1.12,e*1.2,h*.6,c*(j==2 and 1.02 or 1.1),e*1.45,h,.62,.32,coral2) limb(s,c*1.1,e*1.15,h*.45,c*1.3,e*1.1+(j<2 and -1 or 1)*.9,h*.8,.5,.28,coral2)
    end
    ball(s,3,0,.5,.95,pearl)
    -- Weed hangs from the crown and from the belt.
    for i=0,2 do local q=WEED+i*2 bond(s,i==2 and HIP or HEAD,i==2 and 1.6 or -1,(i==1 and -1 or 1)*(i==2 and 3.4 or 2.8),i==2 and 2.6 or 1.6,q,0,0,0,.7,.75,weed) bond(s,q,0,0,0,q+1,0,0,0,.75,.3,i==1 and 0x7cae4a or weed) end
    -- The trident.
    s.node=TOOL
    bond(s,TOOL,13.4,0,0,BUTT,0,0,0,.85,.85,rust) limb(s,-1.6,0,0,1.6,0,0,1.1,1.1,0x3a2c40) s.node=BUTT+1 ball(s,-.4,0,0,1.25,gold) s.node=TOOL
    limb(s,12.4,0,0,14.4,0,0,1.4,1.4,gold) limb(s,14.2,0,-4,14.2,0,4,.95,.95,gold) limb(s,14,0,0,22,0,0,1,.25,shine)
    for d=-1,1,2 do limb(s,14.2,0,d*4,20.4,0,d*4.4,.95,.25,shine) limb(s,18.4,0,d*4.3,17,0,d*2.9,.6,.2,shine) end
    egg(s,13.2,1,0,1.2,.7,1.2,pearl)
    -- The hands of water.
    for i=0,HANDS-1 do
      local q=WATER+i*6
      s.n=120+i*4 local id=s.n
      bond(s,q,0,0,0,q+1,0,0,0,2.6,1.5,water) s.n=id s.node=q+1 egg(s,0,0,1.6,1.3,2.1,2.3,water)
      for j=0,2 do s.n=id bond(s,q+1,0,(j-1)*1.4,3,q+2+j,0,0,0,.95,.5,j==1 and water2 or water) end
      s.n=id bond(s,q+1,0,-1.7,1,q+5,0,0,0,.95,.5,water)
    end
    s.n=140
    for i=0,DROPS-1 do s.node=DROP+i ball(s,0,0,0,1.1,i%3==0 and water2 or water,Rig.SHEEN) end
    for i=0,1 do s.node=TEAR+i ball(s,0,0,0,.55,water2,true) end
    s.m.lamps={{HEAD,4,0,0,30,{120,240,220}}}
    s.node=ORB ball(s,0,0,0,1,0x7ff0d8,true) ball(s,.4,.3,.5,.62,0xe8fff8,true)
  end
  local function place(s,p,C,D)
    local m=s.m
    local G=B.GROUND
    local arm,clock,step=m.arm,TAU*p.time,TAU*p.step
    local fall=p.fall
    local gait=min(1,p.pace)*(1-fall)
    s.tide=p.time
    -- The water: melt is how much of her is water. Then the pool is wide.
    local melt=keep(C[W.melt],0,1)
    local wide=1+.05*sin(clock*.5)+.35*melt+.2*max(0,C[W.lift])
    local hx,hy,hz=B.where(HIP)
    if fall>0 then wide=wide*(1-.12*ease((fall-.85)/.15)) end
    for i=0,2 do spot(POOL+i,G,-1.5*gait,0,.12+.04*i) stretch(POOL+i,wide,wide,1) end
    -- The gown moves slowly, like cloth below the sea. Each ring follows the one above it.
    local floor=.5
    local flow=1+.5*max(0,C[W.puff])
    for r=0,2 do
      local part=(r+1)/3
      local z=hz+2-(hz+1.4)*part
      local rx,ry=(3.8+2.4*r+.7*r*r)*flow,(4.6+2.4*r+.7*r*r)*flow
      for i=0,COLS-1 do
        local a=(i-.5)*TAU/COLS
        local u,v=cos(a),sin(a)
        local w=sin(clock*.5-r*1.15+i*1.35)*(.35+.65*r)
        local side=cos(clock*.5-r*1.1+i*.9)*(.3+.6*r)
        local back=gait*(1.6+2.6*r)*(.5+.5*r)+(D[W.fore]-C[W.fore])*.2*r
        local turn=(D[W.turn]-C[W.turn]+D[W.yaw]-C[W.yaw])*4*part
        local q=GOWN+r*COLS+i
        spot(q,0,hx*(1-.2*r)+u*(rx+w)-v*side-back-turn*v,hy+v*(ry+w)+u*side*.7+turn*u,max(floor,z+(r<2 and .5*w or .5+.5*sin(clock*.75+i*2))))
      end
    end
    -- The face.
    local lid,jaw,flare=keep(C[W.lid],0,1),max(0,C[W.jaw]),max(0,C[W.flare])
    -- Her eyes give a weak light, and it grows with her anger.
    s.fire=(.5+.5*min(1,flare))*(1-lid)*(1-ease((fall-.3)/.2))*(C[W.pz]<-20 and 0 or 1)
    for i=0,1 do
      spot(EYE+i,HEAD,2.6,(1-2*i)*1.25,.5) stretch(EYE+i,1+.3*flare,1+.3*flare,max(.12,1-lid)*(1+.7*flare)) Z[EYE+i]=lid>.85 and 0 or 1
    end
    spot(LIP,HEAD,2.65,0,-1.95-.35*jaw) stretch(LIP,1,.6+.35*jaw,.3+1.2*jaw) Z[LIP]=jaw>.06 and 1 or 0
    spot(LIP+1,HEAD,2.75,0,-1.8) Z[LIP+1]=jaw>.06 and 0 or 1
    joint(CROWN,HEAD,-.2,0,2.9,0,-.08,0)
    -- The fingers.
    for i=0,1 do
      local d=1-2*i
      local close=keep(i==0 and .4+C[W.palm] or 1+C[W.fist],-.3,1)
      for j=0,2 do spot(FINGER+i*4+j,FORE+i,arm+3.6-1.8*close,(j-1)*(1.4-.7*close),-1.8*close) end
      spot(FINGER+i*4+3,FORE+i,arm+2.1-.3*close,-d*(2.2-1.1*close),-1.4*close)
      -- The sleeve hangs from the elbow and floats after the arm.
      local q=SLEEVE+i*4
      local x,y,z=B.where(FORE+i)
      local a,b,c=B.along(FORE+i,0)
      local w=sin(clock*.5+i*2)*.9
      local slow=keep((D[W.ra+(i==0 and W.la-W.ra or 0)]-C[W.ra+(i==0 and W.la-W.ra or 0)])*4,-4,4)
      spot(q,0,x-a*2.4-1-2*gait,y-b*2.4+d*(.8+.4*w),z-c*2.4-3.4+slow*.5) spot(q+1,0,x+a*3-.6-1.6*gait,y+b*3+d*(1+.4*w),z+c*3-3.2+slow*.5)
      spot(q+2,0,x-a*3-2.6-4*gait+.5*w,y-b*3+d*(1.8+w),z-c*3-7+slow) spot(q+3,0,x+a*2.4-2-3.4*gait+.5*w,y+b*2.4+d*(2.2+w),z+c*2.4-7.4+slow)
      for j=0,3 do B.above(q+j,.7) end
    end
    -- The hair floats up and waves from the root to the end. lift spreads it, stare throws it back.
    local lift,back=C[W.lift],C[W.stare]
    local vx=keep((D[W.lean]-C[W.lean]+D[W.nod]-C[W.nod])*2+(D[W.fore]-C[W.fore])*.06,-.9,.9)-.55*gait
    local vy=keep((D[W.turn]-C[W.turn]+D[W.gaze]-C[W.gaze]+D[W.yaw]-C[W.yaw])*1.8,-.9,.9)
    local vz=keep((D[W.hip]-C[W.hip]+D[W.pz]-C[W.pz])*.08,-.8,.8)
    local ux,uy,uz=B.along(HEAD,0) local wx,wy=B.along(HEAD,1)
    local h=1/max(.3,sqrt(ux*ux+uy*uy))
    ux,uy=ux*h,uy*h
    for i,q in ipairs(locks) do
      local n=HAIR+(i-1)*LINKS
      local r,ph=clock*q[7]*.25,i*1.9
      local x,y,z=B.where(HEAD)
      do -- The root on the axes of the root of the body.
        joint(n,HEAD,q[1],q[2],q[3],0,0,0)
        x,y,z=B.where(n)
      end
      for j=0,LINKS-1 do
        local g=(j+1)/LINKS
        -- The wave goes along the lock, and it is larger at the end.
        local w1,w2=sin(r+ph-j*1.3)*(.35+.75*g),cos(r+ph*1.7-j*1.1)*(.2+.5*g)
        local out=(1-.55*g)*(1+.8*lift)
        local fx,fy=q[4]*out-.35*g-back*g+vx*g+w2*.8,q[5]*out+w1+vy*g
        local fz=(.45+.55*g)*(1-.5*max(0,back))+vz*g
        local l=3.2*q[6]*(1-.05*j)/max(.25,sqrt(fx*fx+fy*fy+fz*fz))
        x,y,z=x+(ux*fx-uy*fy)*l,y+(uy*fx+ux*fy)*l,z+fz*l
        spot(n+j,0,x,y,z)
      end
    end
    -- Weed.
    for i=0,2 do
      local q=WEED+i*2
      local x,y,z
      if i==2 then joint(q,HIP,1.6,3.4,2.6,0,0,0) else joint(q,HEAD,-1,(i==1 and -1 or 1)*2.8,1.6,0,0,0) end
      x,y,z=B.where(q)
      local d=i==1 and -1 or 1
      local w=sin(clock*.5+i*2.1)
      spot(q,0,x-.6-1.6*gait+.4*w,y+d*(1.3+.4*w),z-3.2) spot(q+1,0,x-1-3.4*gait+.9*w,y+d*(1.2+.9*w),z-7)
      B.above(q,.8) B.above(q+1,.7)
    end
    -- A light in the hand that casts, and a tear.
    local orb=C[W.jar]
    spot(ORB,FORE,arm+3.4,0,1.6) stretch(ORB,orb*2.4,orb*2.4,orb*2.4) Z[ORB]=orb>.1 and 1 or 0
    for i=0,1 do
      Z[TEAR+i]=0
      if p.act=='weep' and p.u>.3 and p.u<.86 then
        local t=((p.u-.3)*3.6+i*.5)%1
        local x,y,z=B.where(EYE+i)
        local low=z*(1-t*t)
        spot(TEAR+i,0,x+.4,y,max(.4,low)) Z[TEAR+i]=min(1,(1-t)*5)*min(1,t*8)
      end
    end
    if fall<=0 then
      B.raise(TOOL,prongs,.4-(p.act=='heavy' and B.landed() and 2*p.k or 0))
    end
    local stow=C[W.stow]
    if stow>0 and fall<=0 then
      -- The trident stands in the pool beside her.
      local k=ease(stow)
      local x,y,z=B.where(TOOL,G) local u,v,q=B.along(TOOL,0,G)
      aim(TOOL,G,x+(-1-x)*k,y+(-10.5-y)*k,z+(14.6-z)*k,u*(1-k)-.05*k,v*(1-k)-.06*k,q+(1-q)*k)
    end
    if fall>0 then
      -- The trident falls and stays on the water.
      local x,y,z=B.where(TOOL,G)
      local u,v,q=B.along(TOOL,0,G)
      local a=ease((fall-.2)/.2)
      aim(TOOL,G,x+(1-x)*a,y+(-10-y)*a,z+(1-z)*a+4*a*(1-a),u+(.94-u)*a,v+(.34-v)*a,q*(1-a)+.02) joint(TOOL,TOOL,0,0,0,0,0,1.5*a)
    end
    -- She goes down into the pool. Each part that comes to the water is gone.
    local deep=C[W.pz]<-.3 or melt>0
    if deep then
      local cz=B.height(HEAD,0,0,2.9)
      -- The sleeves and the weed stay above the ground, so they go with the arm and the head that hold them.
      for i=0,1 do local k=ease(B.height(FORE+i,0,0,0)/3) for j=0,3 do Z[SLEEVE+i*4+j]=k end end
      local k=ease((cz-2)/3)
      for j=0,3 do Z[WEED+j]=k end
      k=ease(B.height(HIP,0,0,0)/3) Z[WEED+4],Z[WEED+5]=k,k
      -- A long shape with both ends below the water would show its middle, so the trident gets short while it goes down.
      if fall<=0 then local z=B.height(TOOL,0,0,0) B.bury(TOOL,TOOL,3) if stow<=0 then Z[TOOL]=Z[TOOL]*ease((z-1)/5) end end
      B.bury(1,17,2.2) B.bury(GOWN,WEED+5,2.2) B.bury(EYE,FINGER+7,1.6)
      if fall>0 then
        -- The crown floats on the water where she was.
        local x,y=B.where(CROWN,G)
        local a=ease((1.2-cz)/3)
        if cz<4 then joint(CROWN,G,x+(5-x)*a,y+(3-y)*a,max(cz,1+.25*sin(TAU*fall*2.6)),.5*a,(C[W.lean]+C[W.nod])*(1-a)+.12*sin(TAU*fall*2.2)*a,.1*a) end
      else Z[CROWN]=ease((cz+1)/2) end
    end
    K.butt(BUTT,TOOL,13.4)
    -- The hands of water come out of the pool. rock is how high they are, point sends the first one to the front, and earth closes them.
    local rise,far,shut=keep(C[W.rock],0,1.3),C[W.point],keep(C[W.earth],0,1)
    for i=0,HANDS-1 do
      local q,h=WATER+i*6,hands[i+1]
      local high=rise
      if far>0 and i>0 then high=rise*(1-far) end
      if high<=.03 then for j=0,5 do Z[q+j]=0 end
      else
        local x,y=h[1],h[2]
        local w=sin(clock*.75+i*1.7)
        local size=h[3]*(1+.35*(i==0 and far or 0))
        if i==0 and far>0 then x,y=x+(17-x)*far,y+(0-y)*far end
        local z=(9.5+1.2*w)*high*size
        local tx,ty=x*(1-.18*shut)+.5*w,y*(1-.18*shut)+.6*w
        if i==0 and far>0 then tx=x+(2.6-3.6*shut)*far end
        if fall>0 then tx,ty=x*(1-.62*shut),y*(1-.62*shut) end
        spot(q,G,x,y,.2) stretch(q,high^.5,high^.5,1)
        -- The palm looks at her, and a hand that goes to the front looks at the foe.
        local face=math.atan2(-y,-x)
        if i==0 and far>0 then face=face+(0-face)*far end
        joint(q+1,G,tx,ty,z,face,.35+.5*shut,0) stretch(q+1,size*min(1,high*1.3),size*min(1,high*1.3),size*min(1,high*1.3))
        for j=0,2 do spot(q+2+j,q+1,.6+3.2*shut,(j-1)*(2.3-.9*shut),7.2-3.2*shut-.5*abs(j-1)+.4*sin(clock+j+i)) end
        spot(q+5,q+1,.5+2.4*shut,-3.4+1.2*shut,3.4-.6*shut)
      end
    end
    -- Drops: they jump where water breaks. The fall and the way out of the pool have the most.
    local t,start,big,x,y=0,3,1,0,0
    if fall>0 then t,start,big=(fall-.62)/.2,5,2
    elseif p.act=='rise' then t,start,big=(p.u-.12)/.4,4,1.5
    elseif p.act=='sink' then t,start,big=0,4,1.3
    elseif p.act=='heavy' or p.act=='grab' then t=K.after(p,p.act=='grab' and .5 or .55,.2) x,y=p.act=='grab' and 17 or 0,0
      if p.act=='heavy' then x,y=B.where(TOOL,G) local u,v=B.along(TOOL,0,G) x,y=x+u*18,y+v*18 end
    elseif p.act=='raise' then t,start,big=K.after(p,.5,.3),9,1.5 end
    K.burst(DROP,DROPS,t,x,y,start,big,8)
    -- In the fall her body turns into water, and then the water runs down into the pool.
    if fall>.33 and fall<.62 then
      local k=ease((fall-.33)/.12)
      for i=0,DROPS-1 do
        local q=flesh[i+1]
        local x,y,z=B.where(q[1],G)
        z=z+q[2]
        spot(DROP+i,G,x+.3*sin(i*2+TAU*fall*5),y+.3*cos(i*3+TAU*fall*5),max(.5,z)) Z[DROP+i]=k*q[3]*ease(z/4)
      end
    end
  end
  local base={hip=0,lean=-.05,nod=.03,cock=.05,r={-1,.76,-1.7,.35},tool={1.5,-.04,0},l={-.72,.72,1.4,.25},palm=-.1}
  local function moves(o)
    local under={pz=-46,lean=-.05,nod=-.1,r={.2,.9,-1.1,.5},l={.2,.9,1.1,.5},palm=-.6,lift=.4}
    local function glide(up,arm) return {hip=up,lean=.12,nod=-.08,stare=.15,turn=.05*arm,r={-.95+.04*arm,.78,-1.75,.35},tool={1.35,-.05},l={-.9-.05*arm,.85,1.7,.3},palm=-.5} end
    local function rush(up,arm) return {hip=up,fore=1,lean=.42,nod=-.3,stare=.5,brow=1,turn=.05*arm,r={-.5,.82,-1.6,.5},tool={.35,-.05},l={-.8-.06*arm,.92,1.9,.4},palm=-.7,fist=0} end
    local song={hip=.8,lean=-.14,nod=-.26,jaw=.85,lid=.3,flare=.3,lift=.8,puff=.5,palm=-.8,r={-.5,.9,-2.1,.45},tool={1.45,-.35},l={.1,.92,2,.5}}
    local empty={stow=1,fist=-1}
    return {
      rest={{0,{}},{.25,{hip=.5,lean=-.07,cock=0,l={-.68,.74,1.5,.25}}},{.5,{gaze=.16,cock=-.05,palm=-.3}},{.66,{lid=.2}},{.7,{lid=1}},{.75,{hip=.5,gaze=-.05}},{.9,{gaze=-.14,cock=.05}}},
      alert={{hip=.3,lean=.12,nod=-.1,flare=.35,lift=.35,r={-.55,.72,-1.6,.5},tool={.95,-.1},l={-.35,.85,1.6,.4},palm=-.8}},
      walk={{0,glide(0,1)},{1/2,glide(.7,-1)}},
      run={{0,rush(0,1)},{1/2,rush(.8,-1)}},
      blow={{
        {hip=.4,fore=-1.8,lean=-.1,turn=-.75,yaw=-.2,flare=.4,lift=.3,r={-.35,.42,-1.7,.7},tool={.05,-.05},l={-.1,.85,1,.4},palm=-.7},
        {hip=-.4,fore=3.4,lean=.36,turn=.5,yaw=.15,jaw=.5,stare=.5,flare=.6,r={-.12,1,-.25,.3},tool={-.08,0},l={-1.1,.8,2,.4},palm=-.5},
        {hip=-.2,fore=2.6,lean=.3,turn=.45,yaw=.12,stare=.3,r={-.2,.92,-.35,.3},tool={-.05,.05},l={-1.1,.8,2,.4},palm=-.4}},{
        {hip=.4,fore=-1,lean=-.08,turn=.6,yaw=.15,flare=.4,r={-.4,.72,.4,.4},tool={.3,1.3},l={-.6,.8,1.8,.4},palm=-.6},
        {hip=-.2,fore=2.2,lean=.26,turn=-.1,jaw=.5,flare=.6,r={-.3,1,-.7,.4},tool={-.05,-.1},l={-.9,.85,2,.4},palm=-.6},
        {hip=0,fore=1.6,lean=.2,turn=-.6,yaw=-.15,r={-.3,.95,-1.9,.4},tool={.05,-1.1},l={-.8,.85,1.8,.4},palm=-.5}}},
      heavy={up={{.6,{hip=2,fore=-1.6,lean=-.2,nod=-.05,flare=.5,lift=.7,r={1.5,.95,-.6,.8},tool={2.1,0},grip=4,puff=.3},0,0},{1,{hip=3,fore=-2.2,lean=-.3,nod=-.05,flare=.6,lift=.9,jaw=.3,r={1.8,.98,-.5,.8},tool={2.5,0},grip=4,puff=.4}}},
        hit={hip=-3,fore=3.6,lean=.7,nod=-.3,flare=.8,jaw=.9,lift=-.3,stare=.4,r={-.6,1,-.3,.3},tool={-.55,0},grip=4,puff=.5},
        back={{0,{hip=-3.4,fore=3.6,lean=.76,nod=-.3,jaw=.7,flare=.5,r={-.66,1,-.3,.3},tool={-.6,0},grip=4,puff=.6},0,0},{.4,{hip=-2.6,fore=2.8,lean=.62,nod=-.2,r={-.7,.96,-.4,.3},tool={-.5,0},grip=4,puff=.4}},{.76,{hip=-.6,fore=.6,lean=.12,r={-.8,.8,-1.4,.4},tool={.8,-.05},puff=.1}}}},
      -- She turns once around with the trident, and the gown opens like a flower.
      sweep={up={{.6,{hip=.4,lean=.04,turn=-1,yaw=-.5,flare=.4,r={-.5,.92,-2.1,.4},tool={.05,-1.1},l={-.5,.7,.6,.4},palm=-.5},0,0},{1,{hip=.6,lean=.06,turn=-1.2,yaw=-.65,flare=.5,r={-.5,.96,-2.2,.4},tool={.02,-1.3},l={-.5,.7,.5,.4},palm=-.5}}},
        hit={hip=-.4,fore=1,lean=.2,turn=0,yaw=.1,jaw=.8,flare=.7,puff=.7,r={-.35,1,-.7,.4},tool={-.1,0},l={-.7,.9,2.1,.5},palm=-.8},
        back={{0,{hip=0,fore=.8,lean=.12,turn=1.1,yaw=.6,jaw=.4,puff=.9,r={-.35,.96,.4,.4},tool={0,1.1},l={-.6,.9,2.4,.5},palm=-.8},0,0},{.45,{hip=.2,fore=.4,lean=.04,turn=.6,yaw=.3,puff=.4,r={-.6,.84,-.6,.4},tool={.6,.5},l={-.7,.85,2,.4},palm=-.5}}}},
      cast={mark=.55,{.22,{hip=.2,lean=-.04,turn=.35,flare=.3,lift=.3,jar=.35,palm=-.3,l={.05,.5,1.1,.7}}},{.42,{hip=.8,fore=-1,lean=-.16,turn=.6,nod=-.1,flare=.6,lift=.7,jar=1,palm=-.6,l={.8,.78,1.3,.9}},0,0},{.55,{hip=-.4,fore=2.4,lean=.24,turn=-.4,jaw=.7,flare=.8,jar=1.15,palm=-1,l={.05,1,.3,.4},stare=.4},2.4,0},{.72,{hip=-.2,fore=2,lean=.2,turn=-.35,jaw=.2,flare=.3,jar=.25,palm=-.9,l={0,.96,.3,.4},stare=.2}}},
      -- Four hands of water come out of the pool while her own hands go up.
      raise={mark=.5,{.2,{hip=-1.6,lean=.3,nod=.3,lid=.6,stow=1,fist=-.4,palm=.2,r={-.9,.85,-1.1,.3},l={-.9,.85,1.1,.3},rock=.05}},{.5,also(empty,{hip=2.4,lean=-.2,nod=-.3,jaw=.6,flare=.9,lift=1,palm=-1,rock=1.15,puff=.5,r={1,.94,-2.5,.8},l={1,.94,2.5,.8}}),1.7,0},{.8,also(empty,{hip=2,lean=-.16,nod=-.26,jaw=.4,flare=.7,lift=.9,palm=-1,rock=1,puff=.4,r={.9,.94,-2.6,.8},l={.9,.94,2.6,.8}}),0,0},{.92,also(empty,{hip=.6,lean=0,nod=0,lift=.3,palm=-.5,rock=.1,stow=.9,r={-.2,.85,-1.7,.5},l={-.2,.85,1.7,.5}})}},
      sing={enter={{.5,{hip=.6,lean=.06,nod=.1,lid=.6,palm=-.4,l={-.4,.6,.8,.4}}},{1,song}},stay={{0,song},{.25,also(song,{gaze=.3,cock=.08,hip=1.4})},{.5,also(song,{jaw=.5,lean=-.08,nod=-.16,l={-.1,.92,2.2,.5}})},{.75,also(song,{gaze=-.3,cock=-.08,hip=1.4,jaw=1})}}},
      -- One hand of water shoots out in front of her and closes. Her own left hand makes the same movement.
      grab={mark=.5,{.26,{hip=.4,fore=-1.4,lean=-.1,turn=.5,flare=.5,lift=.4,palm=-.9,l={-.3,.4,1.3,.7},rock=.15,point=1},0,0},{.4,{hip=.4,fore=-1.6,lean=-.12,turn=.55,flare=.6,lift=.5,palm=-1,l={-.3,.38,1.3,.7},rock=.35,point=1}},{.5,{hip=-.4,fore=2.6,lean=.28,turn=-.4,jaw=.6,flare=.8,palm=-1.1,l={-.05,1,.3,.4},rock=1.3,point=1},1.8,0},{.6,{hip=-.4,fore=2.4,lean=.26,turn=-.4,jaw=.4,flare=.7,palm=.7,l={-.05,.95,.3,.4},rock=1.25,point=1,earth=1}},{.76,{hip=.2,fore=-.6,lean=-.06,turn=.2,palm=.7,l={-.4,.5,.9,.5},rock=1,point=1,earth=1}},{.9,{palm=.3,l={-.6,.6,1.2,.3},rock=.05,point=1,earth=.6}}},
      sink={enter={{.3,{hip=1.4,lean=-.12,nod=-.2,lift=.6,palm=-.7,r={.2,.9,-1.6,.6},l={.2,.9,1.6,.6}},0,0},{.55,{pz=-12,lean=-.06,nod=-.1,lift=.5,palm=-.7,r={.5,.95,-1.4,.6},l={.5,.95,1.4,.6}}},{1,under}},stay={{0,under},{.5,under}}},
      rise={{0,under,0,0},{.3,also(under,{pz=-26,lift=1})},{.62,{hip=2.6,pz=2,lean=-.2,nod=-.4,lift=.9,jaw=.5,flare=.8,palm=-1,puff=.4,r={.3,.95,-2.1,.7},l={.3,.95,2.1,.7}},0,0},{.82,{hip=.2,lean=0,nod=-.05,flare=.3,lift=.3,palm=-.5,r={-.6,.82,-1.9,.45},l={-.5,.85,1.8,.4}}}},
      roar={{.2,{hip=-1,lean=.36,nod=.36,lid=.6,lift=-.3,r={-.8,.6,-1.3,.4},tool={1.5,0},l={-.7,.55,.8,.4},palm=.3},0,0},{.36,{hip=1.8,fore=.6,lean=-.2,nod=-.44,jaw=1.2,flare=1,lift=1.1,puff=.8,palm=-1.1,r={.1,.95,-2.3,.6},tool={1.5,-.35},l={.2,.95,2.4,.7}},1.8,0},{.8,{hip=1.4,fore=.8,lean=-.14,nod=-.38,jaw=1.1,flare=.8,lift=1,puff=.6,palm=-1.1,r={0,.95,-2.3,.6},tool={1.45,-.35},l={.1,.95,2.4,.7}},0,0},
        more=function(C,u,g) local k=g*ease((u-.34)/.05)*ease((.88-u)/.1) C[W.side]=C[W.side]+.03*k*sin(u*90) C[W.jaw]=C[W.jaw]-.14*k*(1+sin(u*90)) C[W.lift]=C[W.lift]+.2*k*sin(u*40) end},
      flinch={{.16,{hip=.2,fore=-2.6,lean=-.3,turn=.35,side=.1,nod=-.2,cock=.16,lid=1,jaw=.6,stare=-.6,r={-.5,.8,-2,.5},tool={1.6,-.4},l={.1,.75,1.6,.7},palm=-.7},0,0},{.55,{hip=-.4,fore=-1,lean=.12,nod=.1,flare=.4,l={-.6,.75,1.5,.35}}}},
      -- She hides her face in her hand, and two tears fall into the pool.
      weep={{.22,{hip=-.6,lean=.12,nod=.42,lid=.8,cock=.12,lift=-.3,palm=.1,l={.55,.44,.1,.75}},0,0},{.42,{hip=-1,lean=.18,nod=.52,lid=1,cock=.12,lift=-.4,palm=.1,l={.52,.42,.08,.75}}},{.62,{hip=-.8,lean=.14,nod=.46,lid=1,cock=.14,lift=-.35,palm=.1,l={.55,.44,.1,.75}}},{.8,{hip=-.2,lean=0,nod=.1,lid=.7,cock=.04,palm=0,l={.1,.6,.7,.5}}},
        more=function(C,u,g) local k=g*ease((u-.24)/.06)*ease((.7-u)/.08) C[W.side]=C[W.side]+.02*k*sin(u*84) C[W.nod]=C[W.nod]+.03*k*sin(u*84+1) end},
      look={{.2,{gaze=.6,turn=.1,cock=.06},0,0},{.42,{gaze=.64,turn=.1,cock=.06},0,0},{.62,{gaze=-.6,turn=-.1,cock=-.06},0,0},{.85,{gaze=-.64,turn=-.1,cock=-.06},0,0}},
      -- She lets the water of the pool run over her hand.
      touch={{.26,{hip=-3.4,lean=.62,side=-.1,nod=.1,turn=-.1,l={-1.1,.98,1.2,.3},palm=-.6},0,0},{.44,{hip=-3.4,lean=.62,side=-.1,nod=.1,turn=.15,l={-1.1,.98,2,.3},palm=-.4}},{.62,{hip=-3,lean=.5,nod=.1,l={-.7,.8,1.2,.4},palm=.2},0,0},{.8,{hip=-.4,lean=.04,nod=.14,l={-.2,.6,.8,.6},palm=.1}}},
      -- The hands of water that served her take hold of her and pull her down. The crown stays on the pool.
      fall={{0,{}},{.1,{hip=1,fore=-2,lean=-.32,nod=-.44,jaw=1,flare=.8,lift=.6,palm=-1,fist=-.8,r={.2,.9,-1.9,.6},l={.3,.9,1.9,.6}}},{.26,{hip=-1,lean=.24,nod=.3,jaw=.3,lid=.4,rock=.7,lift=.2,palm=-.4,fist=-1,r={-.9,.7,-1,.4},l={-.7,.7,1,.4}},0,0},{.42,{hip=.6,lean=-.2,nod=-.4,jaw=.8,flare=.6,rock=1.25,earth=.3,lift=.9,palm=-1.1,fist=-1,melt=.2,r={1.1,.96,-1.2,.8},l={1.2,.96,1.1,.8}},0,0},{.5,{pz=-4,lean=-.14,nod=-.4,jaw=.8,flare=.6,rock=1.1,earth=1,lift=.9,palm=-1.1,fist=-1,melt=.4,r={1.3,.98,-1.1,.8},l={1.4,.98,1,.8}}},{.7,{pz=-32,lean=-.05,nod=-.3,lid=.6,rock=.35,earth=1,lift=1,palm=-1.1,fist=-1,melt=1,r={1.4,1,-1,.8},l={1.5,1,.9,.8}}},{.78,{pz=-46,lid=1,rock=0,earth=1,melt=1,lift=1,r={1.4,1,-1,.8},l={1.5,1,.9,.8}},.6,0},{1,{pz=-46,lid=1,earth=1,melt=.9,lift=1,r={1.4,1,-1,.8},l={1.5,1,.9,.8}},0,0}}
    }
  end
  M.sea_queen=B.plan{acts={'flinch','roar','heavy','sweep','cast','raise','sing','grab','sink','rise','weep','look','touch'},
    idle={{'weep',4.4},{'look',3.4},{'touch',4}},held=.9,joins={rise='sink'},
    base=base,moves=moves,draw=draw,place=place,falls=3.2,anger=true,fine=true,gait={30,60,1.2},fast=1,face=.26,
    measure=function(m,o) return {step=0,armed=true,long=22,hip=16.4,sh=27.6,shin=7,arm=6.8,w=.76} end}
end
