-- The body plan of a dragon egg in its nest of straw.
-- extra is its state: 0 closed, 1 warm with light between the scales, 2 with the first cracks, and 3 open.
-- In its last .15 seconds, hatch takes the head back into the shell. This is the moment for the hatchling: it begins at the place of the egg
-- with extra=1, and it jumps out with e.hop. The cap is then on its head, so an open shell has no cap.
-- The shell has no front, so the egg turns its best side to the camera from every direction.
-- The night darkens the whole picture, so an egg shines there only with a lamp. The rules add it in the moment scene:
--   G.on('scene',function(_,draw) local l=Models.dragon_egg.light(e) if l then draw.lamp(e.x,e.y,e.z+6,l) end end)
local sin,cos,max,min,sqrt,atan2=math.sin,math.cos,math.max,math.min,math.sqrt,math.atan2
return function(M,kit,Y)
  local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
  local limb,egg,dot,N,Z=Rig.limb,Rig.egg,Rig.dot,Rig.N,Rig.Z
  local spot,joint,stretch=Rig.spot,Rig.joint,Rig.stretch
  local dim,ease,bump,track,read,film,add,q,K=Y.dim,Y.ease,Y.bump,Y.track,Y.read,Y.film,Y.add,Y.pose,Y.skull
  -- Nodes. The head keeps the numbers up to 19 and those of its breath.
  local SKULL,NAPE=5,4
  local ROCK,HULL,GLOW,CAP,PIT,NOSE,NEST,NECK=40,41,42,43,44,45,46,47
  local PAW,CRACK=48,50                      -- 2 paws, and the left and the right part of the crack.
  local LOW,BAND,CROWN,STRAW=66,74,84,90     -- The three rows of scales and 4 loose straws.
  local BANDS=8
  -- The height of the widest part, the half width there, and the half height of the upper part.
  local MID,WIDE,TALL=5.6,4.6,8.3
  local RIM,TOP=8,10.6                       -- The middle of the row that breaks off, and the place of the cap.
  local function radius(z) return WIDE*sqrt(max(0,1-((z-MID)/TALL)^2)) end
  -- The rise of the skin above the horizon. The lower end of each scale stands away from the shell.
  local function slope(z) return -atan2((z-MID)/TALL^2,radius(z)/WIDE^2)-.2 end
  -- These scales of the middle row stay on the shell when it is open, and the other ones lie in the straw.
  local stays={[3]=true,[4]=true,[5]=true}

  -- Shapes ------------------------------------------------------------------------
  local function build(s,o)
    local m=s.m
    m.size,m.leg,m.held,m.g,m.rate=o.k or 1,.4,.4,1,30
    local shell,shell2=o.shell,o.shell2 or dim(o.shell,.8)
    local gap,dark=o.gap or dim(o.shell,.4),0x1f1420
    -- The nest: a flat heap, a ring of straw and four loose straws.
    local straw={0xd8b060,0xb4883e,0xecd084}
    s.node=NEST
    egg(s,0,0,.4,7.2,7.2,1.4,0x7c5a2c)
    for i=0,9 do
      local a,b=i*TAU/10+.1,(i+1.4)*TAU/10+.1
      local r,h=6.2+.6*(i%2),1.4+.5*(i%3)
      limb(s,cos(a)*r,sin(a)*r,h,cos(b)*(r+.7),sin(b)*(r+.7),h-.4,1.15,.7,straw[i%3+1])
    end
    for i=0,3 do s.node=STRAW+i limb(s,0,0,0,3.6,0,1.2,.42,.2,straw[(i+2)%3+1]) end
    -- The dark skin below the scales, and the light that shines through it.
    s.node=HULL egg(s,0,0,0,WIDE-.3,WIDE-.3,TALL-.3,gap)
    s.node=GLOW egg(s,0,0,0,WIDE+.15,WIDE+.15,TALL-1.2,o.glow or 0xffe27a,true)
    s.node=PIT egg(s,0,0,0,WIDE-.5,WIDE-.5,.6,dark)
    local function scale(n,i,w,h) s.node=n egg(s,0,0,0,.9,w,h,i%2==0 and shell or shell2) end
    for i=0,5 do scale(LOW+i,i,1.7,2.25) end
    for i=0,BANDS-1 do scale(BAND+i,i,1.72,2.15) end
    s.node=CAP egg(s,0,0,-1.6,3.3,3.3,4.2,gap) limb(s,0,0,1.2,0,0,3,1.9,.55,shell)
    for i=0,5 do scale(CROWN+i,i+1,1.5,1.9) end
    -- The first cracks run to both sides.
    for e=0,1 do
      local x,y,z
      s.node=CRACK+e
      for i,t in ipairs(e==0 and {{0,9.7},{.33,8.5},{.6,9.9},{.98,8.7}} or {{0,9.7},{-.3,10.6},{-.52,9},{-.95,9.9}}) do
        local r=radius(t[2])+.8
        local a,b,c=cos(t[1])*r,sin(t[1])*r,t[2]
        if i>1 then limb(s,x,y,z,a,b,c,.4,.34,dark) end
        x,y,z=a,b,c
      end
    end
    -- The young dragon: first only its nose, then the head and two paws.
    if o.eye then
      s.node=NOSE
      limb(s,-3,0,.3,0,0,.25,1.8,1.55,o.c) egg(s,-.5,0,-1,2,1.45,.85,o.belly)
      for e=-1,1,2 do dot(s,1.35,e*.7-.25,.9,dim(o.c,.35),2,1,1) end
      Y.head(s,o,m,function(h) return h end,NECK,0,0)
      for e=0,1 do
        s.node=PAW+e egg(s,0,0,0,1.4,1.5,1.1,o.belly)
        for j=-1,1,2 do dot(s,1.3,j*.7-.25,-.2,o.bone,2,1,1) end
      end
      -- The cap covers the sign, so it sits on the back of the head.
      m.young=true
    end
  end

  -- Pose --------------------------------------------------------------------------
  -- A blow from inside at the time t: a fast start, and then it rings out. It lasts about len.
  local function jolt(u,t,len) if u<=t then return 0 end local v=(u-t)/len return v>=1 and 0 or min(1,v*8)*(1-v)*(1-v) end
  local knocks={[0]=.08,.24,.56,.68}
  -- How bright the light between the scales is, from 0 to 1. It bursts out when the shell opens.
  -- The heart of the young one beats once in each turn of the slow clock, and the light follows it.
  local function shine(state,act,k,u,time)
    if act=='hatch' and k>0 then return u<=.553 and 1 or 2.6*(1-ease(.57,.62,u)) end
    if state<1 or state>=3 then return 0 end
    local beat=.5+.5*sin(TAU*time)
    local v=state>=2 and .75+.25*beat or .35+.65*beat
    if act=='shake' then v=max(v,k*bump(0,.12,.35,1,u))
    elseif act=='knock' then
      local e=0 for i=0,3 do e=e+jolt(u,knocks[i],.22) end
      v=max(v,min(1,1.6*e))
    end
    return v
  end
  -- The way of each part of the shell, from its place at 0 to the straw at 1.
  local fly={}
  -- A scale at the angle a and the height z. push moves it away from the shell.
  local function scale(n,parent,a,z,base,push) local r=radius(z)-.15+(push or 0) joint(n,parent,cos(a)*r,sin(a)*r,z-base,a,slope(z),0) end

  -- The head comes out of the shell. The times are parts of the whole movement.
  local out=film{
    z={.55,-5,.6,1.6,.635,-.5,.67,.3,.7,0,.885,0,.9,-.9,.915,.9,.95,.7,.97,0},
    look={.55,.35,.7,.35,.735,.95,.79,.95,.825,-.65,.875,-.65,.9,.2,1,.3},tilt={.73,0,.765,.4,.79,.4,.83,-.35,.875,-.35,.9,0,.96,0,.985,.32,1,.32},
    nod={.55,-.4,.6,-.3,.635,.3,.67,-.1,.885,0,.9,.25,.915,-.5,.95,-.5,.97,-.1,1,-.14},
    shut={.64,1,.645,0,.665,0,.67,1,.68,1,.685,0,.705,0,.71,1,.715,1,.72,0,.8,0,.805,1,.81,1,.815,0,.895,0,.9,1,.955,1,.96,0},brow={.55,-.3,.7,-.3,.75,.35,1,.35},
    wide={.64,0,.69,1.1,.77,1.1,.8,.4,1,.5},ear={.55,-1.3,.67,-1.2,.7,1,.79,.8,.83,.2,.87,.9,.91,-.5,.95,-.5,.98,.7,1,.7},
    jaw={.55,.4,.62,.5,.66,0,.895,0,.915,1,.945,1,.96,.15,1,.1},tongue={.9,0,.915,.8,.945,.8,.96,0}}
  local nose=track{.365,0,.395,1,.46,1,.49,0}
  local paws=track{.63,0,.69,1.15,.71,1}

  local function move(s,p)
    local m=s.m
    local act,k,u=p.act,p.k or 0,p.u or 0
    local state=max(0,min(3,p.extra or 0))
    local b=TAU*p.time
    local hatch=act=='hatch' and k>0 and u or nil
    -- The rules can open the egg at any moment of the hatch. Its first half shows the cracks, and its second half the open shell.
    if hatch then state=hatch<.5 and min(2,state) or 3 end
    local open=state>=3 and 1 or 0
    if p.fall>0 then open=max(open,p.fall) end
    local light=shine(state,act,k,u,p.time)
    local lift,lean=state>=2 and .7 or 0,state>=2 and .07 or 0
    local roll,pitch,hop,stir=0,0,0,0
    for i=0,BANDS-1 do fly[i]=stays[i] and 0 or open end
    local bulge,side=0,0
    if state>=2 and state<3 then
      -- It does not sit still any more.
      local w=bump(1.5,1.6,1.9,2.1,p.time)
      roll=roll+.03*w*sin(b*7) lift=lift+.12*w
    end

    -- An open shell is empty, so nothing moves it.
    if state>=3 then act=nil end
    if act=='shake' then
      local w=k*bump(0,.12,.35,1,u)*(state<1 and .55 or 1)
      roll,pitch,stir=roll+.2*w*sin(u*TAU*4.5),pitch+.07*w*sin(u*TAU*4.5+1.2),w
    elseif act=='knock' then
      local e=0
      for i=0,3 do
        local v=jolt(u,knocks[i],.22)*(state<1 and .6 or 1)
        e=e+v roll,pitch=roll+(i%2*2-1)*.11*v,pitch-.09*v
        if v>0 then bulge,side=.9*v,i==0 and 0 or i==1 and 7 or i==2 and 1 or 0 end
      end
      hop,stir,lift=.9*e,e,lift+(state>=1 and .55*e or .2*e)
    end

    local head,snout,paw=0,0,0
    if hatch then
      u=hatch
      -- It shakes, and three blows from inside open the shell. The front scale breaks off.
      local w=bump(.02,.05,.12,.17,u)
      roll,pitch,stir=.19*w*sin(u*TAU*21),.07*w*sin(u*TAU*21+1.2),w
      for i=0,2 do
        local v=jolt(u,.19+i*.05,.06)
        roll,pitch,hop,stir=roll+(i%2*2-1)*.12*v,pitch-.1*v,hop+1*v,stir+v
        lift=max(state==2 and .7 or 0,lift+(u>.19+i*.05 and .3 or 0))+.5*v
        if v>0 then bulge,side=1*v,i==0 and 7 or i==1 and 1 or 0 end
      end
      fly[0]=ease(.295,.38,u)
      snout=read(nose,u)
      -- It rests for a moment. Then the shell trembles, and the head comes through the top.
      w=ease(.5,.55,u)*(u<.56 and 1 or 0)
      roll,lift=roll+.05*w*sin(u*TAU*45),lift+.35*w
      open=u>.57 and 1 or 0
      for i=1,BANDS-1 do fly[i]=stays[i] and 0 or ease(.556+.004*i,.68+.006*i,u) end
      hop,stir=hop+1.4*jolt(u,.556,.08),stir+jolt(u,.556,.12)
      -- An egg without a kind is empty.
      if u>.553 and m.young then head,paw=min(1,k*1.6),read(paws,u) end
    end

    -- The front of the figure looks at the camera.
    joint(ROCK,ROOT,0,0,1+hop,atan2(N[9],N[8]),pitch,roll)
    joint(NEST,ROOT,0,0,0,atan2(N[9],N[8]),0,0)
    -- Below the ground is no room, so an open shell keeps only its lower half.
    spot(HULL,ROCK,0,0,MID-1-2.7*open) stretch(HULL,1,1,1-.52*open)
    spot(GLOW,ROCK,0,0,MID-1) Z[GLOW]=light>.02 and open<.5 and .93+.08*light or 0
    spot(PIT,ROCK,0,0,5.7) Z[PIT]=open>.5 and 1 or 0
    for e=0,1 do spot(CRACK+e,ROCK,0,0,-1) Z[CRACK+e]=state>=2 and open<.5 and 1 or 0 end
    for i=0,5 do scale(LOW+i,ROCK,(i-2.5)*TAU/8,4.5,1) end
    for i=0,BANDS-1 do
      local a,f=i*TAU/8,fly[i]
      if i==side and bulge>0 then f=0 end
      if f<=0 then
        -- The rim of an open shell leans to the outside.
        local r=radius(RIM)-.15+(i==side and bulge or 0)+(stays[i] and .35*open or 0)
        joint(BAND+i,ROCK,cos(a)*r,sin(a)*r,RIM-1+(i==side and .3*bulge or 0),a,slope(RIM)+(stays[i] and .3*open or 0),0)
      else
        -- The scale flies in an arc, turns over and lies flat in the straw.
        local to,far=a+.32*sin(i*2.3),8.6+1.5*sin(i*1.7+1)
        local r=radius(RIM)+(far-radius(RIM))*(1-(1-f)*(1-f))
        local w=a+(to-a)*f
        joint(BAND+i,NEST,cos(w)*r,sin(w)*r,RIM+(1.1-RIM)*f*f+15*f*(1-f),w+f*(i%3-1),slope(RIM)-(1.35+slope(RIM)*.5)*f-TAU*f*(1-f)*1.4,.25*f*sin(i))
      end
    end

    -- The head.
    local cy=atan2(N[9],N[8])
    if m.young then
      if head>0 then
        Y.clear()
        add(out,min(u,.999),1)
        if u>=1 then
          -- It stays in the shell and looks around until the rules fetch it.
          local t=p.time
          local l,r=bump(.5,.62,1.7,1.82,t),bump(2.2,2.32,3.2,3.32,t)
          q.look,q.tilt=q.look+.65*l-.95*r,q.tilt*(1-l-r)-.3*l+.3*r
          q.shut=bump(1.1,1.16,1.18,1.25,t)+bump(3.5,3.56,3.58,3.65,t)
          q.z,q.ears=.25*sin(b),.7*(bump(1.9,1.96,1.98,2.04,t)+bump(2.7,2.76,2.78,2.84,t))
        end
        -- The head turns with the figure, and the neck follows half of the way.
        local z=10.1+hop+q.z-7*(1-head)
        Y.turn(K,Y.world,0,0,z,cy+q.look,q.nod,q.tilt)
        K[10],K[11]=cos(cy)*.2-.8*cos(cy+q.look),sin(cy)*.2-.8*sin(cy+q.look)
        Y.set(SKULL,K)
        spot(NAPE,ROOT,-.7*cos(cy),-.7*sin(cy),z-2.2) spot(NECK,ROCK,-.6,0,5.6)
        Y.face(m,p)
      else for i=NAPE,19 do Z[i]=0 end Z[NECK]=0 end
      joint(NOSE,ROCK,2.2+5*snout+.7*snout*sin(u*TAU*30)*bump(.4,.41,.445,.46,u),0,RIM-1+.5*snout,0,-.34*snout+.18*sin(u*TAU*15)*snout,0) Z[NOSE]=snout>.02 and head==0 and 1 or 0
      for e=0,1 do
        local d=1-2*e
        joint(PAW+e,ROCK,3.7,d*2.7,3.6+3.1*paw,d*.4,-.1+.35*paw,0) Z[PAW+e]=paw>.05 and head>0 and 1 or 0
      end
    end

    -- The cap: on the shell, on the head or in the straw. The young dragon takes it along.
    if head>0 then joint(CAP,SKULL,-1.5,.9,5.2+.9*jolt(u,.6,.05)+1*jolt(u,.915,.05),0,-.32+.2*jolt(u,.6,.08),-.2)
    elseif open>0 and not (hatch and u<.6) then
      local f=open
      joint(CAP,NEST,1.5*f,-9.2*f,TOP+(2.4-TOP)*f*f+9*f*(1-f),-.5*f,1.2*f,.35*f)
    else joint(CAP,ROCK,-.3*lift,.2*lift,TOP-1+lift,0,lean-.1*lift,lean+.06*lift) end
    local r=head>0 and -.75 or -.35
    local gone=m.young and state>=3 and not hatch and p.fall==0
    Z[CAP]=gone and 0 or head>0 and .86 or 1
    for i=0,5 do scale(CROWN+i,CAP,i*TAU/6,11.1,TOP,r) Z[CROWN+i]=gone and 0 or 1 end

    -- Loose straws tremble with the egg.
    for i=0,3 do
      local a=.7+i*1.75
      joint(STRAW+i,NEST,cos(a)*6.6,sin(a)*6.6,1.9,a+(i%2*2-1)*.7,-.1+.25*stir*sin(u*170+i*2),0)
    end
  end
  if jit then jit.off(move) end

  -- The light that the egg gives to the ground around it, for the moment scene of the rules, or nil.
  local function light(e)
    local a=e.figure
    if not a or e.body then return end
    local p=a.pose
    return Y.lamp(a,a.look.o.glow,26*sqrt(shine(e.extra or 0,p.act,p.k,p.u,a.time)))
  end

  M.dragon_egg={build=build,move=move,light=light,held=.4,acts={'shake','knock','hatch'},idle={{'shake',.9},{'knock',1.5}}}
end
