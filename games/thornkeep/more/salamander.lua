-- The ember spirit: a salamander of coal and fire. Its crest, its frill and its tail burn, and each step leaves a flame on the ground.
-- twofolk.lua loads this file once. F is folk.lua, which has the curves and the key poses.
return function(M,kit,F)
local Rig,ROOT,TAU,bend=kit.Rig,kit.ROOT,kit.TAU,kit.bend
local limb,ball,egg,dot,bond,streak=Rig.limb,Rig.ball,Rig.egg,Rig.dot,Rig.bond,Rig.streak
local joint,aim,spot,Z=Rig.joint,Rig.aim,Rig.spot,Rig.Z
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
local ease,hump,stroke,to,three,pose=F.ease,F.hump,F.stroke,F.to,F.three,F.pose

-- Nodes. SPINE has the links of the body from the neck, link 0, to the end of the tail. The hind legs stand at link HIPS.
-- KNEE and FOOT hold the front left, the front right, the hind left and the hind right leg.
-- FLAME is the end of a flame of the crest, FRILL of the fan behind the head, and TAILFIRE of the end of the tail.
-- PRINT is the flame of a step, RINGFIRE one of the flames around the body after a heavy blow, and SPARK a spark that rises.
local HEAD,JAW,EYES,BREATH,FAN=1,2,3,4,5
local SPINE,KNEE,FOOT,FLAME,FRILL,TAILFIRE,PRINT,RINGFIRE,SPARK,SMOKE,CRACK=10,26,30,34,44,50,56,68,84,92,100
local LINKS,HIPS,STEP=13,5,2.75
local CREST,FANS,SPARKS,BURST=8,5,6,8
local thick={[0]=2.7,3.3,3.7,3.8,3.5,3,2.5,2.15,1.85,1.55,1.3,1.05,.85,.6}
-- The hip and the point of the foot of a front and of a hind leg, and the link that carries it.
local legs={{link=1,hip=2.3,x=9.6,y=8.8},{link=HIPS,hip=2.1,x=-5.4,y=9}}
local fire,yellow,white=0xff7a2a,0xffc93c,0xfff2c0

-- Movements -----------------------------------------------------------------------
--   x z yaw       the hips: forward and up from the normal place, and the turn of the whole body
--   rear curl     the front of the body: up, and to the left
--   tail whip     the tail: up, and to the left
--   neck look     the head: down, and to the left     jaw   the open mouth
--   fire frill    the size of the flames, and how far the fan behind the head opens
--   up ux uy uz   the front feet in the air, and their place
--   flat jump     1 for a body on the ground, and 1 for legs that stretch in a jump
--   breath burst  the fire from the mouth, and the ring of flames around the body
local normal={x=0,z=0,yaw=0,rear=.04,curl=0,tail=.25,whip=0,neck=.02,look=0,jaw=0,fire=1,frill=.5,up=0,ux=14,uy=7,uz=14,flat=0,jump=0,breath=0,burst=0}
local names={}
for k in pairs(normal) do names[#names+1]=k end
table.sort(names)
local count=#names
local function both(t) return {pose(t[1]),pose(t[2]),pose(t[3])} end
local GUARD=pose{x=-.8,z=-.4,rear=.2,neck=-.05,fire=1.2,frill=.85,tail=.5}
-- It bites from the left and from the right, and the third blow is a claw.
local blows={both{{x=-2.6,z=-.4,rear=.34,curl=.16,neck=-.3,look=-.5,jaw=1,fire=1.25,frill=.9},{x=6.4,z=-.5,rear=.02,curl=-.08,neck=.24,look=.3,jaw=.1,fire=1.35,frill=.6},{x=4.4,z=-.3,rear=.06,curl=-.1,neck=.1,look=.4,jaw=.3}},
  both{{x=-2.6,z=-.4,rear=.34,curl=-.16,neck=-.3,look=.5,jaw=1,fire=1.25,frill=.9},{x=6.4,z=-.5,rear=.02,curl=.08,neck=.24,look=-.3,jaw=.1,fire=1.35,frill=.6},{x=4.4,z=-.3,rear=.06,curl=.1,neck=.1,look=-.4,jaw=.3}},
  both{{x=-2,z=-.4,rear=.6,curl=.06,neck=.1,jaw=.7,fire=1.3,frill=1,up=1,ux=11,uy=7,uz=19},{x=5,z=-.6,rear=.1,neck=.12,jaw=.5,fire=1.4,frill=.8,up=1,ux=20,uy=3.6,uz=1.5},{x=3.6,z=-.4,rear=.08,neck=.08,jaw=.3,up=.6,ux=18,uy=3,uz=.6}}}
local HEAVY=both{{x=-2,z=.4,rear=1.02,neck=.34,jaw=.8,fire=1.5,frill=1.25,tail=.1,up=1,ux=9,uy=8.4,uz=25},{x=3.4,z=-1.6,rear=-.06,neck=.02,jaw=1,fire=2,frill=1.4,tail=.9,burst=1},{x=2.6,z=-1.6,rear=-.04,neck=.06,jaw=.5,fire=1.5,frill=1,tail=.5,burst=.7}}
-- The tail draws a full circle around the body, and yaw of these poses is only the part that comes before it.
local SWEEP=both{{x=1,z=-.4,yaw=-.7,curl=-.1,whip=-.2,rear=.14,look=.7,fire=1.3,tail=.3},{x=0,z=-.5,curl=.12,whip=-.1,rear=.1,look=.5,fire=1.9,tail=.1},{x=0,z=-.3,curl=.06,whip=-.05,rear=.06,look=.3,fire=1.4,tail=.2}}
local SPIT=both{{x=-3,z=-.2,rear=.62,neck=-.35,jaw=.35,fire=1.5,frill=1.3,tail=.6},{x=3.4,z=-.4,rear=.16,neck=.02,jaw=1.2,fire=1.7,frill=1.4,breath=1},{x=2.4,z=-.3,rear=.14,neck=.02,jaw=1,fire=1.3,frill=1.1,breath=.62}}
local CROUCH,FLY,LAND=pose{x=-3,z=-1.8,rear=-.05,neck=-.1,fire=.8,frill=.3,tail=.7},pose{x=1,rear=.24,neck=-.05,jaw=.8,fire=1.6,frill=.8,tail=.5,jump=1},pose{x=4,z=-1.9,rear=-.08,neck=.1,jaw=1,fire=1.8,frill=1.3,tail=.9,burst=.9}
local ROAR={pose{x=-1,z=-1.4,rear=-.02,neck=.3,fire=.7,frill=.3},pose{x=-.6,z=1,rear=.46,neck=-.5,jaw=1.3,fire=2,frill=1.6,tail=1}}
local FLINCH=pose{x=-4.4,z=.2,rear=.4,curl=.2,neck=-.5,look=.6,jaw=.9,fire=.4,frill=.2,tail=.6,up=.4,ux=8,uy=9,uz=6}
local EMBERS=pose{x=0,z=-3.4,rear=0,curl=.12,neck=.06,look=.4,fire=.1,frill=.05,tail=0,whip=.16,flat=1}
local DIE=pose{x=-3,z=2.4,rear=.8,curl=-.2,neck=-.6,jaw=1.2,fire=1.7,frill=1.4,tail=.9,up=1,ux=8,uy=9,uz=17}
local DEAD=pose{x=0,z=-3.4,rear=0,curl=-.15,neck=.05,look=-.5,jaw=.7,frill=0,tail=0,whip=.12,flat=1}

local moves={}
function moves.flinch(q,w,u) to(q,FLINCH,w*hump(0,.16,.42,1,u)) end
function moves.roar(q,w,u)
  local b=hump(.14,.28,.8,1,u)*w
  to(q,ROAR[1],hump(0,.12,.15,.3,u)*w) to(q,ROAR[2],b)
  q.look,q.curl,q.fire=q.look+.3*sin(u*TAU*3)*b,q.curl+.04*sin(u*TAU*3)*b,q.fire+.25*sin(u*TAU*9)*b
end
function moves.heavy(q,w,u,p) local a,h,f=stroke(p,u) three(q,HEAVY,a*w,h*w,f*w) q.up=q.up*(1-min(1,h+f)) end
function moves.sweep(q,w,u,p)
  local a,h,f=stroke(p,u)
  three(q,SWEEP,a*w,h*w,f*w)
  local at=p.free and .56 or max(.05,p.at or 1)
  local e=ease(at-.12,min(.96,at+.28),u)
  if e<1 then q.yaw=q.yaw+TAU*e*w end
end
function moves.spit(q,w,u,p) local a,h,f=stroke(p,u) three(q,SPIT,a*w,h*w,f*w) end
function moves.leap(q,w,u,p)
  local a,h,f=stroke(p,u)
  -- The rules lift the body in the last seven tenths of the time until the blow, which is the landing.
  local v=u/(p.free and .58 or max(.05,p.at or 1))
  local up=hump(.24,.44,.84,1,v)
  to(q,CROUCH,a*(1-up)*w) to(q,LAND,(h+f*.8)*w) to(q,FLY,up*w)
end
function moves.smoulder(q,w) to(q,EMBERS,ease(0,1,w)) end
function moves.wake(q,w,u)
  -- The fire comes back from the head to the tail, and it stands up in one move.
  to(q,EMBERS,(1-ease(.3,.62,u))*w)
  q.fire=q.fire+(.3*hump(.05,.2,.24,.34,u)+.9*hump(.46,.6,.74,1,u))*w
  to(q,ROAR[2],.6*hump(.4,.58,.74,1,u)*w)
end
function moves.look(q,w,u)
  local a,b=hump(.04,.18,.38,.5,u)*w,hump(.5,.64,.82,.96,u)*w
  q.look,q.curl,q.neck,q.rear=q.look+.8*a-.8*b,q.curl+.05*a-.05*b,q.neck-.2*(a+b),q.rear+.12*(a+b)
end
function moves.shake(q,w,u)
  -- A shake runs through the body, and sparks fly from the crest.
  local a=hump(0,.1,.6,1,u)*w
  local t=sin(u*TAU*5)
  q.curl,q.whip,q.look,q.fire,q.frill=q.curl+.1*t*a,q.whip-.09*sin(u*TAU*5-1.4)*a,q.look+.35*t*a,q.fire+.6*a,q.frill+.4*a
end

-- The pose of the present picture, and the places of the links.
local q={}
local X,Y,H,A,B={},{},{},{},{}
-- A flame goes from a point of a node to a point above it. It leans back in a move, and its end never stands still.
local function flame(n,x,y,z,high,back,side,t,i)
  local w=.16*sin(t*3+i*1.9)+.1*sin(t*2-i*2.7)
  spot(n,ROOT,x-back*high+1.1*sin(t*2+i*2.3),y+side*high+1.1*sin(t*3+i*1.3),max(.8,z+high*(1+w)))
end

-- Place the fire after the body: the frill, the crest, the tail, the cracks, the sparks, the ring of a blow, the breath and the smoke.
-- cold goes from 0 to 1 in the fall.
local function burn(p,a,slow,pace,run,cold)
  -- A flame that the cold reaches goes out, from the head to the tail.
  local flow=pace*(.35+.5*run)+.5*q.jump
  local size=max(0,q.fire)
  local function alive(v) return size*(1-ease(v,v+.35,cold*1.35)) end
  for i=0,FANS-1 do
    local e=(i-2)*.72*(.55+.55*q.frill)
    local l=(3.4+5.4*q.frill)*min(1.3,alive(0))*(1-.13*abs(i-2))
    local x,y,z=F.at(HEAD,-1.6-1.2*q.frill-(1.6+2*flow)*l*.2,sin(e)*(2.6+l),.6+cos(e)*(1.6+l))
    spot(FRILL+i,ROOT,x+.7*sin(slow*3+i*2),y+.7*sin(slow*2+i*1.7),max(1,z+.8*sin(slow*3+i*1.4)))
  end
  local fan=alive(0)
  spot(FAN,HEAD,0,0,0) Z[FAN]=fan>.05 and min(1.1,.3+.8*fan) or 0
  for i=0,CREST-1 do
    local v=alive(.12+i*.07)
    local n=CRACK+4+i
    joint(n,SPINE+i,0,0,0,0,0,0)
    Z[n]=v>.04 and min(1.3,.5+.5*v) or 0
    local x,y,z=F.at(SPINE+i,0,0,thick[i]*.6)
    flame(FLAME+i,x,y,z,(i==1 and 7.4 or i<5 and 6.4 or 4.6)*v,.34+flow,.12*sin(a-i*.5)*pace,slow,i)
    if v>.04 and v<.3 then Z[n]=v*2 end
  end
  local v=alive(.8)
  for i=0,2 do
    local x,y,z=X[LINKS]+(i==0 and 0 or .8),Y[LINKS]+(i==0 and 0 or (i*2-3)*.9),H[LINKS]+.3
    spot(TAILFIRE+3+i,ROOT,x,y,z) Z[TAILFIRE+3+i]=v>.04 and min(1.35,.35+.65*v) or 0
    flame(TAILFIRE+i,x,y,z,(i==0 and 9.4 or 6.2)*v,.3+flow,(i==0 and 0 or (i*2-3)*.35),slow,i+7)
  end
  for i=0,3 do spot(CRACK+i,SPINE+i+1,0,0,0) aim(CRACK+i,SPINE+i+1,0,0,0,1,0,0) Z[CRACK+i]=max(0,min(1.25,(.55+.45*min(1.6,size))*(1+.12*sin(slow*2-i)))*(1-ease(i*.12,.3+i*.12,cold))) end
  -- Sparks rise from the back.
  for i=0,SPARKS-1 do
    local v=(p.time+i*.371)%1
    local g=i%5
    spot(SPARK+i,ROOT,X[g]-2-(6+9*flow)*v+1.6*sin(slow+i),Y[g]+(i%3-1)*3*v*max(1,size)+sin(slow*2+i),H[g]+5+(16+4*size)*v)
    local w=(1-v)*min(1,v*8)*min(1.5,size)*(1-cold)
    Z[SPARK+i]=w>.08 and w or 0
  end
  -- The ring of flames after a heavy blow.
  local ring=q.burst*(1-cold)
  for i=0,BURST-1 do
    if ring<=.05 then Z[RINGFIRE+i]=0
    else
      local g=(i+.5)*TAU/BURST
      local r=10+9*(p.hit>0 and ring or 1.5-.5*ring)
      local x,y=X[2]*.7+cos(g)*r,Y[2]+sin(g)*r*.95
      spot(RINGFIRE+i,ROOT,x,y,.8) Z[RINGFIRE+i]=min(1,.3+ring)
      flame(RINGFIRE+BURST+i,x,y,.8,(i%2==0 and 13 or 9)*ring,-.25*cos(g),.25*sin(g),slow+(p.u or 0)*30,i)
    end
  end
  Z[BREATH]=0
  if q.breath>.05 then
    -- The jet grows out of the mouth in its length and in its width.
    local w=min(1,q.breath)*(1+.08*sin((p.u or 0)*150))
    joint(BREATH,HEAD,7,0,-1,0,-.04,0) Rig.stretch(BREATH,w,w,w)
    Z[BREATH]=w
  end
  for i=0,1 do
    local n,w=SMOKE+i*3,hump(.5,.66,.9,1,p.fall)
    Z[n]=w>.05 and 1 or 0
    if w>.05 then
      local x,y,z=X[2+i*5],Y[2+i*5],H[2+i*5]+2
      local h=(12+i*4)*ease(.5,1,p.fall)
      spot(n,ROOT,x,y,z) spot(n+1,ROOT,x-2-2*sin(p.fall*9+i),y+2.4,z+h) spot(n+2,ROOT,x-3-2*sin(p.fall*9+i),y-1.6,z+h*1.2)
    end
  end
end

-- The colours: c c2 for the coal, claw for the feet, and eye.
M.emberspirit={build=function(s,o)
  local m=s.m
  local c,c2=o.c,o.c2
  m.size,m.z=o.k or 1,5
  m.stride,m.turn,m.anger,m.falls,m.held={15,23,30,74,5.5},9.5,true,1.5,.6
  m.idle={{'look',2.6},{'shake',1.2}}
  m.mouth={HEAD,7.4,0,-.8}
  m.seat={SPINE+3,0,0,3}
  s.fine=true
  for i=0,LINKS-1 do bond(s,SPINE+i,0,0,0,SPINE+i+1,0,0,0,thick[i],thick[i+1],i%2==0 and c or c2) end
  -- The fire inside shows through cracks on the back.
  for i=0,3 do
    local r=thick[i+1]
    s.node=CRACK+i
    limb(s,1.1,-r*.8,r*.62,-.7,0,r*1.04,.55,.6,i%2==0 and fire or yellow,true) limb(s,-.7,0,r*1.04,1.1,r*.8,r*.62,.6,.55,i%2==0 and fire or yellow,true)
  end
  for n=0,3 do
    local g=legs[floor(n/2)+1]
    local d=n%2==0 and 1 or -1
    bond(s,SPINE+g.link,0,g.hip*d,-.6,KNEE+n,0,0,0,2,1.5,c2) bond(s,KNEE+n,0,0,0,FOOT+n,0,0,.5,1.5,1.05,c)
    s.node=FOOT+n
    egg(s,.6,0,.5,2.1,1.7,.95,c2) for j=-1,1,2 do limb(s,1.4,j*.8,.5,3.4,j*1.7,.35,.6,.2,o.claw) end
  end
  s.node=HEAD
  egg(s,1.2,0,.3,4.3,3.7,2.6,c) limb(s,3.4,0,-.1,7,0,-.5,2.3,1.5,c)
  for d=-1,1,2 do limb(s,-.6,d*2.5,1.9,4.2,d*1.7,1.5,1.1,.5,c2) dot(s,8.2,d*.8,.2,fire,1.4,1,1) end
  egg(s,3.6,0,-1.2,3.7,2.2,.85,yellow,true)
  s.node=JAW egg(s,3.4,0,-1.7,4,2.5,1.1,c2)
  s.node=EYES for d=-1,1,2 do dot(s,3.2,d*2.5,1,o.eye,2.2,3,2) end
  -- The fan of fire behind the head, the crest on the back, and the torch at the end of the tail.
  for i=0,FANS-1 do local a=(i-2)*.72 bond(s,FAN,-1.6,sin(a)*2.6,.6+cos(a)*1.6,FRILL+i,0,0,0,1.9,.2,i%2==0 and fire or yellow,true) end
  for i=0,CREST-1 do bond(s,CRACK+4+i,0,0,thick[i]*.6,FLAME+i,0,0,0,(i<5 and 2.1 or 1.7)-(i>5 and .3 or 0),.2,i%2==0 and yellow or fire,true) end
  for i=0,2 do bond(s,TAILFIRE+3+i,0,0,0,TAILFIRE+i,0,0,0,i==0 and 2.6 or 1.9,.2,i==0 and yellow or fire,true) end
  for n=0,3 do s.node=PRINT+n egg(s,0,0,0,2.7,2.3,.45,fire,true) bond(s,PRINT+n,0,0,.4,PRINT+4+n,0,0,0,1.25,.15,yellow,true) end
  for i=0,BURST-1 do bond(s,RINGFIRE+i,0,0,0,RINGFIRE+BURST+i,0,0,0,1.8,.15,i%2==0 and fire or yellow,true) end
  for i=0,SPARKS-1 do s.node=SPARK+i ball(s,0,0,0,.75-i%3*.12,i%2==0 and yellow or white,true) end
  -- The breath: tongues around a white core. They grow wide, and each one ends in a point.
  s.node=BREATH
  limb(s,0,0,0,11,0,-.6,.8,2.2,white,true)
  for i=-1,1 do
    local far,side,rise=i==0 and 19 or 15,i*4.6,abs(i)*1.8-1.4
    local c=i==0 and yellow or fire
    limb(s,1,0,0,far,side,rise,.9,3.1,c,true) limb(s,far,side,rise,far+(i==0 and 12 or 9),side*1.7,rise+2.6,3.1,.2,c,true)
  end
  -- Smoke rises from the dead coal.
  for i=0,1 do local n=SMOKE+i*3 streak(s,{0,0,0,n,7},{0,0,0,n+1,2},{0,0,0,n+2,0},0x9a9098) end
end,move=function(s,p)
  local m=s.m
  local act,u,k=p.act,p.u or 0,p.k or 0
  local fall,pace,run,turn=p.fall,p.pace,min(1,p.run or 0),p.turn or 0
  local a,slow=TAU*p.step,TAU*p.time
  local live=1-min(1,fall*5)
  pace=pace*live
  local still=(1-pace)*live
  for i=1,count do local n=names[i] q[n]=normal[n] end
  to(q,GUARD,(p.anger or 0)*(1-.6*pace*run))
  q.z,q.rear=q.z+.25*sin(slow*.5)*still-.5*run*pace,q.rear+.02*sin(slow*.5)*still-.05*run*pace
  q.neck,q.look=q.neck+.03*sin(slow*.5-.8)*still-.05*run*pace,q.look+.35*turn
  q.fire,q.tail=q.fire+.12*run*pace,q.tail+.1*sin(slow*.5-1)*still
  if act then moves[act](q,k,u,p) end
  local j=1-(act and k or 0)
  local wind,hit,follow=p.wind*j,p.hit*j,p.follow*j
  if wind+hit+follow>0 then three(q,blows[(p.blows or 1)%#blows+1],wind,hit,follow) end
  local cold=0
  if fall>0 then
    local g=ease(.2,.52,fall)
    to(q,DIE,hump(0,.13,.2,.48,fall)) to(q,DEAD,g)
    cold=ease(.24,.86,fall)
    -- The dying body beats the ground two times.
    q.curl=q.curl+.16*sin(fall*32)*hump(.3,.4,.5,.72,fall)
    q.whip=q.whip+.2*sin(fall*32-1)*hump(.3,.42,.56,.8,fall)
  end

  -- The spine goes from the hips to the neck and to the end of the tail. A wave runs through it in a walk.
  local cy,sy=cos(q.yaw),sin(q.yaw)
  local shift=0
  for i=0,LINKS-1 do
    local front=i<HIPS
    local w=pace*(front and .2 or .2+.045*(i-HIPS))*sin(a-i*.52+.9)+still*(front and .015 or .02*(i-HIPS))*sin(slow*.5-i*.55)
    A[i]=q.yaw+w-.085*turn*(i-1)+(front and q.curl*(HIPS-1-i) or -q.whip*(i-HIPS+1))
    B[i]=front and q.rear*(1.14-.07*i) or -q.tail*.13*(i-HIPS+1)
    if front then shift=shift+STEP*sin(A[i]-q.yaw)*.5 end
  end
  local hz=max(1.6,m.z+q.z)
  X[HIPS],Y[HIPS],H[HIPS]=-5+q.x*cy+shift*sy,q.x*sy-shift*cy,hz
  for i=HIPS-1,0,-1 do
    local c=cos(B[i])*STEP
    X[i],Y[i],H[i]=X[i+1]+c*cos(A[i]),Y[i+1]+c*sin(A[i]),max(thick[i]*.8,H[i+1]+STEP*sin(B[i]))
  end
  for i=HIPS,LINKS-1 do
    local c=cos(B[i])*STEP
    -- The tail sinks to the ground behind the hips, and then it rises to its torch.
    local low=thick[i+1]*.9
    X[i+1],Y[i+1],H[i+1]=X[i]-c*cos(A[i]),Y[i]-c*sin(A[i]),max(low,H[i]-STEP*sin(B[i])-.5*(1-q.jump)*max(0,1-(i-HIPS)*.3))
  end
  for i=0,LINKS do
    local a,b=max(0,i-1),min(LINKS,i+1)
    aim(SPINE+i,ROOT,X[i],Y[i],H[i],X[a]-X[b],Y[a]-Y[b],H[a]-H[b])
  end
  -- The head stays level while the body waves.
  local yaw=q.yaw+(A[0]-q.yaw)*.45+q.look
  local cp=cos(q.rear*.5)
  joint(HEAD,ROOT,X[0]+2.6*cp*cos(A[0]),Y[0]+2.6*cp*sin(A[0]),max(2.4,H[0]+.9+2.2*sin(q.rear*.6)),yaw,q.neck+.03*sin(2*a)*pace,-.12*turn)
  joint(JAW,HEAD,0,0,0,0,.36*q.jaw,0)
  spot(EYES,HEAD,0,0,0)
  -- It closes its eyes when it lies like dead coal.
  Z[EYES]=(act=='smoulder' and k>.6 or act=='wake' and u<.16 or fall>.4) and 0 or 1

  -- The legs. A foot moves back at the speed of the ground.
  local duty=.62-.12*run
  local way=m.stride
  local cycle=way[1]+(way[2]-way[1])*run
  local far=duty*.5*cycle*pace
  local go,round,high=far*(1-abs(turn)),-turn*far/m.turn,(2.6+1.2*run)*pace
  for n=0,3 do
    local d=n%2==0 and 1 or -1
    local front=n<2
    local g=legs[front and 1 or 2]
    local v=p.step+((n==0 or n==3) and 0 or .5)+(front and 0 or -.06)
    v=v-floor(v)
    local f,h=1-2*v/duty,0
    if v>duty then local e=(v-duty)/(1-duty) f,h=-1+2*e*e*(3-2*e),sin(e*pi)*high end
    local c,e=cos(round*f),sin(round*f)
    local fx,fy=g.x+(front and 2.4 or -1.4)*q.flat+(front and .5*q.x or 0),(g.y+2*q.flat)*d
    fx,fy=fx*c-fy*e+go*f,fx*e+fy*c
    -- The feet follow a turn of the body in a step.
    if q.yaw~=0 then fx,fy=fx*cy-fy*sy,fx*sy+fy*cy end
    if front and q.up>0 then
      local w=q.up
      local bx,by=q.ux+q.x*.5,(q.uy)*d
      fx,fy,h=fx+(bx*cy-by*sy-fx)*w,fy+(bx*sy+by*cy-fy)*w,h+(q.uz-h)*w
    end
    -- In a jump the front legs reach forward and the hind legs back.
    if q.jump>0 then
      local w=q.jump
      local bx,by=front and 16 or -14,(front and 6.5 or 5.4)*d
      fx,fy,h=fx+(bx*cy-by*sy-fx)*w,fy+(bx*sy+by*cy-fy)*w,h+((front and 3 or 1.5)-h)*w
    end
    local sx,sy2,sz=F.at(SPINE+g.link,0,g.hip*d,-.6)
    local dx,dy=fx-sx,fy-sy2
    local r=max(.5,sqrt(dx*dx+dy*dy))
    dx,dy=dx/r,dy/r
    local kr,kz,er,ez=bend(0,sz,r,h+.4,5.2,5.6,1)
    spot(KNEE+n,ROOT,sx+dx*kr,sy2+dy*kr,max(1.4,kz))
    joint(FOOT+n,ROOT,sx+dx*er,sy2+dy*er,max(0,ez-.4),q.yaw+d*(front and .3 or .55)-.2*d*pace,-.4*min(1,h/3)*(1-q.up),0)
    -- The flame of the last step stays on the ground while the body moves on, and it goes out behind the body.
    local w=v>duty and v-duty or v+1-duty
    local size=(1-w)*min(1,w*9)*pace*(1-abs(turn))*(act=='leap' and 0 or 1)
    if size>.06 then
      local x,y=g.x-far-2*far/duty*w,g.y*d
      spot(PRINT+n,ROOT,x,y,.7)
      flame(PRINT+4+n,x,y,.7,6.6*size+.6,.16,0,slow,n)
      Z[PRINT+n]=min(1.1,.3+size)
    else Z[PRINT+n]=0 end
  end

  burn(p,a,slow,pace,run,cold)
end,acts={'flinch','roar','heavy','sweep','leap','spit','smoulder','wake','look','shake'},joins={wake='smoulder'}}
end
