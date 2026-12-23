-- The great ram of a cyclops. Its fleece is a cloud that hangs down almost to the ground, its horns have two turns, and a bell hangs
-- from its collar. A person can hang below its belly, so the mount has its seat there.
local R={}
local sin,cos,pi,max,min,abs=math.sin,math.cos,math.pi,math.max,math.min,math.abs
local TAU=2*pi

function R.models(M,kit)
  local W=require('more.wildtales.body').open(M,kit)
  local Rig,ROOT=kit.Rig,kit.ROOT
  local limb,ball,egg=Rig.limb,Rig.ball,Rig.egg
  local joint,spot,N=Rig.joint,Rig.spot,Rig.N
  local T,B=M.beast.tools,M.beast.nodes
  local q,ahead,wide,high,ease,swell,tip,lift,step,parts,own=T.q,T.ahead,T.wide,T.high,T.ease,T.swell,T.tip,T.lift,T.step,T.parts,T.acts
  local put,where,GROUND=W.put,W.where,W.GROUND
  -- The fleece has five parts that follow the body a moment later. HALF and LOCK are the middles and the ends of the long locks, and
  -- SEAT carries the person.
  local TOP,LEFT,RIGHT,CHEST,STERN,LOCK,LOCKS,BELL,SEAT,HALF=29,30,31,32,33,34,16,50,51,52

  -- swing moves the bell and the locks, and flat spreads the fleece of a body that lies. ride tells that a person hangs below the
  -- belly. The person needs room, so the ram bends only a little then.
  local swing,flat,ride=0,0,false
  local function before(s,p) swing,flat,ride=0,0,p.ride end
  -- A calm walk. The head is low and nods with each step, and the heavy body rolls a little.
  local function stance(m,k,gait,p)
    q.neck,q.face=q.neck+.1*k,q.face+.16*k
    q.roll=q.roll+.035*sin(TAU*p.step+.6)*gait*k
    q.neck=q.neck+.06*sin(TAU*p.step*2+1)*gait*k
  end

  local acts={}
  function acts.flinch(m,k,u) own.flinch(m,k,u) swing=k end
  function acts.roar(m,k,u)
    own.roar(m,k,u)
    swing=k*swell(u,.16,.82)
  end
  -- It rises on its hind legs with the chin at the chest, and it falls on its foe with both horns.
  function acts.heavy(m,k,u,w,h,f)
    w,h,f=parts(u,w,h,f)
    w,h,f=w*k,h*k,f*k
    tip(m,-.74*w+.2*h+.08*f,-1)
    q.x=q.x+m.L*(-.12*w+.34*h+.14*f)
    q.z=q.z-m.leg4*(.03*w+.16*h+.08*f)
    q.neck,q.face=q.neck+.62*w+.42*h+.2*f,q.face+.62*w+.8*h+.34*f
    q.ear,q.curl=max(w,h),q.curl-.2*w+.4*h
    lift(3,w,.42,-.34) lift(4,w,.34,-.46)
    step(1,2,.1*w-.14*h,.06*w) step(3,4,.3*h+.12*f,.06*h)
    swing=max(w,h)
  end
  function acts.charge(m,k,u,w,h,f,hop,gait) own.charge(m,ride and k*.5 or k,u,w,h,f,hop,gait) swing=.6*k end
  function acts.shake(m,k,u) own.shake(m,k,u) swing=1.4*k*swell(u,.2,.8) end
  -- It tosses its head two times, so the bell rings.
  function acts.ring(m,k,u)
    local a=k*swell(u,.14,.82)
    local s=sin(u*TAU*2)
    q.neck,q.face,q.tilt=q.neck-.12*a-.16*s*a,q.face-.2*a-.3*s*a,q.tilt+.18*sin(u*TAU*4)*a
    q.ear=-.2*a
    swing=1.5*a
  end
  function acts.graze(m,k,u) own.graze(m,ride and k*.7 or k,u) end
  function acts.sniff(m,k,u) own.sniff(m,ride and k*.66 or k,u) end
  function acts.kneel(m,k,u) own.kneel(m,ride and k*.35 or k,u) end
  function acts.leap(m,k,u,w,h,f,air)
    own.pounce(m,ride and k*.3 or k,u,w,h,f,air)
    swing=.7*k
  end
  function acts.lie(m,k,u) own.lie(m,ride and k*.24 or k,u) flat=ride and 0 or ease(k) end
  -- The legs give way below the weight. The cloud meets the ground, springs once and rolls to its side.
  local function die(m,_,f)
    local a,b=ease(f/.34),ease((f-.4)/.36)
    local c=f>.34 and f<.62 and sin(pi*(f-.34)/.28) or 0
    T.rest(m,a,b)
    q.z=q.z+m.R*.16*c
    joint(ROOT,ROOT,0,m.R*.62*b,m.R*.6*b,0,0,.86*b)
    for l=1,4 do
      local d=l%2==0 and -1 or 1
      if d>0 then high[l],wide[l]=high[l]+.12*b,wide[l]+.2*b else high[l],wide[l]=high[l]+.2*b,wide[l]-.3*b end
      ahead[l]=ahead[l]+(l<3 and -.2 or .35)*b
    end
    q.neck,q.face=q.neck-.35*sin(pi*min(1,f*2.2)),q.face-.2*sin(pi*min(1,f*2.2))
    q.side,q.tilt=q.side-.2*b,q.tilt-.5*b
    q.jaw,q.ear=.4*sin(pi*min(1,f*1.5)),.5*a
    q.shut=f>.78 and 1 or 0
    swing,flat=1-f,a
  end

  local function build(s,o,m)
    local R,L,hr=m.R,m.L,m.hr
    m.held,m.hang=.7,o.hang
    m.mouth={B.skull,m.nose,0,m.drop}
    -- The cloud: balls of wool of many sizes, so no rows show. Its upper side is light, and its lower side is darker. The right side
    -- has the balls of the left side from the back to the front.
    s.node=TOP
    for i,c in ipairs{{-.56,.12,.3,.92},{-.24,-.16,.46,.94},{.06,.2,.4,1.04},{.36,-.14,.44,.9},{.58,.1,.28,.94}} do ball(s,c[1]*L,c[2]*R,c[3]*R,R*c[4],i%2==0 and o.wool3 or o.wool4) end
    for d=-1,1,2 do
      s.node=d>0 and LEFT or RIGHT
      for i,c in ipairs{{-.58,.66,.5,.74},{-.26,.8,.62,.54},{.03,.7,.44,.8},{.34,.82,.6,.56},{.6,.68,.48,.72}} do ball(s,d*c[1]*L,d*c[2]*R,c[3]*R,R*c[4],i%2==0 and o.wool3 or o.wool1) end
      for i,c in ipairs{{-.48,.92,-.12,.64},{-.14,.98,-.26,.5},{.18,.9,-.1,.7},{.5,.94,-.24,.54}} do ball(s,d*c[1]*L,d*c[2]*R,c[3]*R,R*c[4],i%2==0 and o.wool2 or o.wool1) end
    end
    s.node=CHEST
    ball(s,R*.66,0,R*.34,R*.78,o.wool1) ball(s,R*.62,R*.5,-R*.34,R*.6,o.wool2) ball(s,R*.7,-R*.44,-R*.24,R*.5,o.wool1)
    s.node=STERN
    ball(s,-R*.72,0,R*.34,R*.76,o.wool1) ball(s,-R*.66,R*.44,-R*.3,R*.52,o.wool1) ball(s,-R*.62,-R*.5,-R*.2,R*.64,o.wool2)
    -- The long locks: six on each side, two at the chest and two behind. A person below the belly shows below ten short ones.
    local size={.64,.46,.56,.7,.44,.6,.52,.62}
    m.lock={}
    for i=0,LOCKS-1 do
      local d=i%2==0 and 1 or -1
      local j=(i-i%2)/2
      local n,x,y,z,to=B.trunk,0,d*R*.86,-R*.42,o.hang and .34 or .16
      if j<6 then
        x=-L*.7+j*L*.28
        if o.hang and j>0 then to=.62 end
      elseif j==6 then n,x,y,z=B.front,R*.95,d*R*.42,-R*.5
      else n,x,y,z=B.rump,-R*1.05,d*R*.4,-R*.45 end
      local r=size[(d>0 and j or 7-j)+1]
      m.lock[i+1]={n,x,y,z,to,r}
      -- A long lock is two loose balls, so the fleece is a cloud down to its edge.
      if to>.5 then s.node=LOCK+i ball(s,0,0,0,R*r*.9,r>.54 and o.lock or o.wool2)
      else
        s.node=HALF+i ball(s,0,0,0,R*(1.12-r),r>.54 and o.wool1 or o.lock)
        s.node=LOCK+i ball(s,0,0,0,R*r,r>.54 and o.lock or o.wool2)
      end
    end
    -- Wool on the forehead and on the legs.
    s.node=B.skull
    ball(s,hr*.12,0,hr*.86,hr*.52,o.wool3) for d=-1,1,2 do ball(s,-hr*.16,d*hr*.4,hr*.66,hr*.44,o.wool1) end
    for l=0,3 do s.node=B.lower+l egg(s,0,0,-m.lower*.12,m.lr*1.7,m.lr*1.6,m.lower*.4,o.lock) end
    -- The horns: two full turns around the ear and away from the head.
    s.node=B.skull
    for d=-1,1,2 do
      local x1,y1,z1
      for j=0,13 do
        local g=1.1+j*.92
        local v=hr*(1.02-j*.043)
        local x2,y2,z2=-hr*.2+v*cos(g),d*hr*(.46+j*.115),hr*.2+v*sin(g)
        if j>0 then limb(s,x1,y1,z1,x2,y2,z2,hr*(.42-j*.026),hr*(.4-j*.026),j%2==0 and o.horn2 or o.horn1) end
        x1,y1,z1=x2,y2,z2
      end
    end
    -- The collar and the bell.
    s.node=B.neck
    egg(s,m.nx*.3,0,m.nz*.3-.2,.85,(o.nr or R*.62)*1.3,(o.nr or R*.62)*1.42,o.collar)
    s.node=BELL
    limb(s,0,0,.4,0,0,-.4,.4,.4,o.collar) egg(s,0,0,-1.5,1.25,1.25,1.5,o.bell) egg(s,0,0,-2.5,1.6,1.6,.5,o.bell2) ball(s,0,0,-3.05,.5,0x4a3220)
    -- A person hangs on the wool with the head to the front and the face to the belly.
    if o.hang then m.seat={SEAT,0,0,0} end
  end
  local function after(s,p)
    local m=s.m
    local R,L=m.R,m.L
    local gait=p.pace*(1-p.fall)
    local beat,t=TAU*p.step,TAU*p.time
    local shake=swing>0 and p.act and swing*sin(p.u*TAU*7) or 0
    -- Each part of the cloud springs a moment after the step.
    local b1,b2=sin(2*beat-.7)*.3*gait,sin(beat-.5)*.34*gait
    local breath=.12*sin(t)*(1-gait)
    spot(TOP,B.trunk,-.4*gait,-b2*.6+shake*.3,b1+breath-R*.22*flat)
    spot(LEFT,B.trunk,-.35*gait,-b2+shake*.3+R*.12*flat,b1*.8-breath*.5-R*.1*flat)
    spot(RIGHT,B.trunk,-.35*gait,-b2+shake*.3-R*.12*flat,b1*.8-breath*.5-R*.1*flat)
    spot(CHEST,B.front,-.2*gait,-b2*.5,b1*.7) spot(STERN,B.rump,-.3*gait,-b2*.7,b1*.7)
    -- The locks hang down and swing.
    for i=0,LOCKS-1 do
      local c=m.lock[i+1]
      local x,y,z=where(c[1],c[2],c[3],c[4])
      local d=i%2==0 and 1 or -1
      local j=(i-i%2)/2
      -- A lock keeps its length, also when the front of the body rises.
      local g=(c[5]>.5 and R*.5 or m.z-R*(c[5]>.3 and 1.3 or .84))+(c[1]==B.trunk and 0 or -.1*R)
      local w=sin(beat-.6-j*.5)*.7*gait+.22*sin(t*.5+j)*(1-gait)+shake*1.5
      -- A lock on the ground spreads to the outside.
      local low=max(R*(c[5]>.5 and .2 or c[6]*.9),z-g+(.68-c[6])*12)
      local out=max(0,1.6-z*.12)*.25+flat*1.6
      local ex,ey=x-.8*gait+(j==7 and -.8 or j==6 and .5 or 0)*(1+flat),y+(j<6 and d or d*.4)*(.3+out)+w
      put(LOCK+i,ex,ey,low)
      if c[5]<=.5 then put(HALF+i,x+(ex-x)*.5,y+(ey-y)*.4+d*.5*flat,z+(low-z)*(1.02-c[6]-.1*flat)) end
    end
    -- The bell hangs from the front of the neck.
    local x,y,z=where(B.neck,m.nx*.3+R*.62,0,m.nz*.3-R*.7)
    local a=sin(2*beat-.4)*.35*gait+.06*sin(t*.5)*(1-gait)+(swing>0 and p.act and .7*swing*sin(p.u*TAU*6) or 0)
    local r=sin(beat)*.25*gait+(swing>0 and p.act and .5*swing*sin(p.u*TAU*4.5) or 0)
    joint(BELL,GROUND,x,y,max(3.4,z),0,a,r)
    if m.seat[1]==SEAT then
      -- The back of the person is down. The head and the chest lie between the legs of the ram, where a player sees them.
      joint(SEAT,B.trunk,-L*.7,0,-R*.92-6.3,pi,-pi*.5,0)
      if p.fall>0 then
        -- He lets go and lies on his back beside the ram, on the side that the player sees. The face looks to this side too.
        local side,e=p.gaze<0 and 1 or -1,ease(p.fall*1.7)
        local x,y,z=where(SEAT,0,0,0)
        joint(SEAT,GROUND,x+(-L*.7-x)*e,y+((side>0 and R*2+1.5 or -R*1.5-2)-y)*e,z+(4.7-z)*e,pi,-pi*.5,0)
      end
      if p.ride then
        -- The seat turns the person fully only when the root has the same axes.
        local n=SEAT*12
        for j=0,8,4 do N[j],N[j+1],N[j+2]=N[n+j],N[n+j+1],N[n+j+2] end
      end
    end
  end
  M.greatram=W.plan{build=build,before=before,after=after,stance=stance,acts=acts,die=die,falls=1.4,
    names={'flinch','roar','heavy','charge','graze','look','ring','shake','kneel','lie','leap','stomp','sweep','sniff','scratch'}}
end

function R.cast(add,C)
  local ram={kind='sheep',k=1.5,c=0xcfc2aa,belly=0xb8a98e,len=9.2,girth=4.3,leg=9.2,lr=1.35,hoof=1.7,low=.4,legs=0x54463f,sock=0x463a36,hoofs=0x2a2220,head=3.1,snout=1.72,skull={1.04,.9,.98},snoot={.66,.5},
    face=0x5c4c46,muzzle=0x796559,jawc=0x6a584d,nose=0x2a2024,neck=3.4,neckz=2.6,nr=2.7,mane=0xe2d7c1,ears='flop',ear=.9,earc=0x6a5850,tail='none',strike='butt',heavy='gore',eye=0xffcf5a,
    wool1=0xe9dfca,wool2=0xd2c4a9,wool3=0xf5eddc,wool4=0xf1e8d5,lock=0xe0d3b9,horn1=0xe2c078,horn2=0xb58a4c,collar=0xa8402e,bell=0xf6c447,bell2=0xc98c2a,
    idle={{'graze',4.4},{'look',3},{'ring',1.6},{'graze',5.2},{'shake',1.3}}}
  add('great_ram','greatram',ram,120,100)
  local open={model='greatram',hang=true} for k,v in pairs(ram) do open[k]=v end open.leg,open.len=12.2,11
  C.mounts.great_ram=open
end
function R.motion(T) T.clocks.greatram=.33 end
return R
