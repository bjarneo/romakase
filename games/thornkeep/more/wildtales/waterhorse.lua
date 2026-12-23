-- The water horse. On land it is a beautiful grey horse with a mane that drips. Its true form is a lean green hunter with weed for
-- hair. In a lake only its head and its neck show. e.extra from 0 to 1 tells how deep it stands in the water, and 1 swims.
local H={}
local sin,cos,pi,max,min,abs,sqrt,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor
local TAU=2*pi

function H.models(M,kit)
  local W=require('more.wildtales.body').open(M,kit)
  local Rig,ROOT=kit.Rig,kit.ROOT
  local bond,limb,egg,dot=Rig.bond,Rig.limb,Rig.egg,Rig.dot
  local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
  local T,B=M.beast.tools,M.beast.nodes
  local q,ahead,wide,high,fold,ease,swell,tip,lift,step,parts,own=T.q,T.ahead,T.wide,T.high,T.fold,T.ease,T.swell,T.tip,T.lift,T.step,T.parts,T.acts
  local put,where,GROUND=W.put,W.where,W.GROUND
  local EYES,EAR=25,26
  -- Each lock of the mane has a node on the neck in CROWN, one at the side of the neck and one at its end. The tail has two each. DROP are the drops that fall,
  -- GLINT the lights on the wet coat, FOAM the ring on the water, RILL the water that runs down, and POOL the water below a dead one.
  local MANE,LOCKS,TAIL,HAIRS,DROP,DROPS,GLINT,FOAM,RING,RILL,RILLS,POOL,NAPE,CROWN=29,10,51,5,61,8,70,74,14,90,4,98,101,102

  -- NAPE is the neck for the mane, because the water cuts the neck itself.
  -- What the pose tells the loose parts. deep is 1 for a body that swims, and down lowers it more until it is out of sight.
  -- wind draws the mane back, spray lets drops fly, and splash opens the ring of foam.
  -- out is 1 when a swimmer rises out of the water. rear is 1 when its hind part goes up and its chest stays in the water.
  local deep,down,wind,spray,splash,shiver,out,rear=0,0,0,-1,0,0,0,0
  -- flight is 1 for a swimmer in the air. The foam stays below, so it does not show.
  local flight=0
  local base,ride,moment=0,false,nil
  -- An extra above 1 pulls a horse with its rider below the water. The water then hides both of them.
  local sunk=0
  local function before(s,p)
    deep,down,wind,spray,splash,shiver,out,rear=0,0,0,-1,0,0,0,0
    flight=0
    base=s.o.water and 1 or max(0,min(1,p.extra or 0))
    if p.joined and p.act then base=1 end
    ride,moment=p.ride,p.at
    sunk=ride and max(0,(p.extra or 0)-1) or 0
    deep=base
    -- A swimmer does not let its head hang after a big blow.
    if base>0 and p.act then p.at=1 end
  end
  -- A proud neck with the chin near the chest. The hunter holds its head low and to the front, and it looks from below.
  local function stance(m,k,gait,p)
    if m.wild then
      q.neck,q.face,q.long=q.neck+(.34-.3*base)*k,q.face+.02*k,q.long+.06*k
      q.tilt=q.tilt+.12*sin(TAU*p.time*.5)*(1-gait)*k
      q.z=q.z-m.leg4*.05*k
    else
      q.neck,q.face=q.neck-.1*k,q.face+(.2-.1*min(1,p.run)*gait)*k
    end
    if base>0 then
      -- A swimmer stretches its neck and holds its nose above the water.
      q.neck,q.face=q.neck+(m.lake and (m.wild and .06 or 0) or .24)*base*k,q.face-(m.lake and .1 or .3)*base*k
      q.neck=q.neck+.07*sin(TAU*p.step*2)*gait*base*k+.05*sin(TAU*p.time*.5)*(1-gait)*base*k
      q.side=q.side+.08*sin(TAU*p.time*.25)*(1-gait)*base*k
    end
  end

  local acts={}
  function acts.flinch(m,k,u) own.flinch(m,k,u) spray=u end
  function acts.roar(m,k,u)
    own.roar(m,k,u)
    local a=k*swell(u,.16,.82)
    if m.wild then q.side,q.tilt=q.side+.34*sin(u*TAU*1.5)*a,q.tilt+.24*sin(u*TAU*3)*a end
    shiver,splash=.6*a,.5*a
    spray=u
  end
  function acts.heavy(m,k,u,w,h,f)
    w,h,f=parts(u,w,h,f)
    if base>0 then
      -- In the water it rises until the front legs show, and then it strikes the surface.
      T.heavy.rise(m,.74*w*k,.6*h*k,0,u)
      out=w*k
      splash=max(h,f)*k
    else T.heavy.rise(m,w*k,h*k,f*k,u) end
    q.jaw=max(q.jaw,(m.wild and .9 or .3)*w*k)
    shiver=.5*w*k
    if u>.35 then spray=(u-.35)/.65 end
  end
  -- It goes down on one knee and looks back at the one who shall mount.
  function acts.offer(m,k,u)
    if u<1 then k=k*swell(u,.2,.84) else k=ease(k) end
    tip(m,m.bow*.92*k,-1)
    ahead[3],ahead[4]=ahead[3]+(m.bowx-.1)*k,ahead[4]+.86*k
    q.neck,q.side,q.turn,q.face,q.long=q.neck-.05*k,q.side+1.16*k,q.turn+.98*k,q.face+.18*k,q.long+.04*k
    q.ear=-.25*k
    if u<1 then q.face=q.face+.16*k*max(0,sin((u-.35)*TAU*1.8)) end
  end
  function acts.rear(m,k,u,w,h,f)
    own.rear(m,k,u,w,h,f)
    shiver=.5*k*swell(u,.24,.7)
    out=k*swell(u,.24,.7)*base
    spray=u
  end
  -- A wild gallop. The neck is long, the ears lie back, and all water flies behind it.
  function acts.bolt(m,k,u,_,_,_,_,gait)
    local a=ease(k)
    tip(m,.05*a,-1)
    q.neck,q.face,q.long=q.neck+(m.wild and .3 or .62)*a,q.face-.3*a,q.long+.12*a
    q.ear,q.jaw=a,max(q.jaw,(m.wild and .8 or .42)*a)
    q.z=q.z-m.leg4*.05*a*gait
    if gait<1 then
      -- Before the first step it trembles.
      local b=a*(1-gait)
      q.z,q.x=q.z-m.leg4*.12*b,q.x-m.L*.08*b
      step(1,2,-.12*b) step(3,4,.12*b)
    end
    wind,shiver=a,.5*a
  end
  -- It throws its croup into the air two times. The back is round, and the head goes down between the legs.
  function acts.buck(m,k,u)
    for i=0,1 do
      local v=max(0,min(1,(u-.04-i*.46)/.48))
      if v>0 and v<1 then
        local a,b=k*sin(pi*min(1,v/.62))^1.2,k*swell(max(0,min(1,(v-.24)/.7)),.36,.56)
        joint(ROOT,ROOT,0,0,m.leg4*.34*a*(1-base),0,0,(i*2-1)*.1*a)
        tip(m,-.2*a*(1-v)+.52*b,.6)
        q.curl=q.curl+.95*a*(1-b)-.4*b
        q.neck,q.face,q.ear=q.neck+.75*a+.12*b,q.face+.95*a-.1*b,max(a,b)
        q.side=q.side+(i*2-1)*.3*a
        q.tail=1.2*b
        lift(1,b,-1,.06) lift(2,b,-.92,-.12)
        lift(3,.7*a*(1-b),.1,-.72) lift(4,.7*a*(1-b),.16,-.66)
      end
    end
    shiver,spray=.8*k,u
    out,rear=k*swell(u,.12,.88)*base,1
    q.jaw=max(q.jaw,.4*k)
  end
  -- On land it takes the foe with its teeth and pulls it back to the water. In the water it dives and rolls, and it takes its
  -- rider with it.
  function acts.drag(m,k,u,w,h,f)
    if base>0 or ride then
      local a=k*swell(u,.14,.84)
      local s=sin(u*TAU*2.5)
      local g=a*(.62+.38*sin(u*TAU*2.5-1.2))
      down=.1*g*base
      tip(m,.3*g*(1-.5*base),-1)
      q.roll,q.yaw=q.roll+.42*s*a,q.yaw+.16*s*a
      q.neck,q.face=q.neck+(.5-.2*base)*g,q.face+(.42-.62*base)*g
      q.side,q.tilt,q.jaw,q.ear=q.side+(.4+.25*base)*s*a,q.tilt+.3*s*a,.8*a,a
      if base<1 then q.z=q.z-m.leg4*.2*g step(3,4,.3*a,.16*a) step(1,2,-.1*a,.12*a) end
      splash,shiver,spray=a,a,u
      return
    end
    w,h,f=parts(u,w,h,f)
    local a=k*swell(max(0,min(1,(u-.46)/.54)),.16,.74)
    local s=sin(u*TAU*6)
    w,h=w*k,h*k
    tip(m,-.1*w+.12*h-.2*a,-1)
    q.x=q.x+m.L*(-.16*w+.4*h-.5*a+.07*s*a)
    q.z=q.z-m.leg4*(.12*w+.12*h+.2*a)
    q.neck,q.face,q.long=q.neck-.3*w+.66*h+.66*a,q.face-.25*w+.1*h+.1*a,q.long+.16*h+.14*a
    q.jaw,q.ear=max(w,.9*h*(1-h)*4,.3*a),max(w,h,a)
    q.side,q.tilt=q.side+.42*s*a,q.tilt+.5*s*a
    step(1,2,.1*w-.12*h-.24*a,.08*a) step(3,4,.05*w+.16*h+.4*a,.12*a)
    shiver,spray=.6*a,u
  end
  -- It swims. The back and the neck are above the water.
  function acts.swim(m,k)
    k=ease(k)
    deep=max(base,k)
    if base<1 then
      local a=deep-base
      q.neck,q.face=q.neck+(m.wild and .3 or .2)*a,q.face-.24*a
    else q.neck,q.face=q.neck+.2*k,q.face-.2*k end
  end
  -- It goes below the water and comes up again. In a pose that stays, it is out of sight, and only bubbles show the place.
  function acts.sink(m,k,u)
    local v=u==1 and k or max(0,min(1,u<.5 and u/.44 or (1-u)/.44))*k
    if base<1 then deep=max(base,min(1,v*2)) v=max(0,v*2-1) end
    if ride then
      -- With a rider it only puts its head below the water and lies deeper, because the picture cannot hide the rider.
      local a=ease(v)
      down=.14*a
      tip(m,.12*a,-1)
      q.neck,q.face,q.ear=q.neck+1.25*a,q.face-1.35*a,a
      splash=.6*a
      return
    end
    down=ease(v)
    -- The neck stays upright and the nose is up, so the eyes and the ears are the last parts above the water.
    local a=min(1,down*3)
    q.neck,q.face,q.ear=q.neck-(m.lake and .16 or .4)*a,q.face-.46*a,-.2*a
    splash=.4*sin(pi*down)
  end
  function acts.shake(m,k,u) own.shake(m,k,u) spray,shiver=u,k*swell(u,.2,.8) end
  function acts.graze(m,k,u) own.graze(m,k,u) if m.wild then q.jaw=max(q.jaw,.3*k*swell(u,.2,.8)) end end
  function acts.look(m,k,u) own.look(m,k,u) end
  function acts.leap(m,k,u,w,h,f,air)
    if base>0 then
      -- It shoots out of the water in a high arch, as a large fish does, and it dives with its head first.
      local a,b=k*swell(u,.2,.62)*base,max(-1,min(1,(u-.42)/.2))
      tip(m,.42*b*a,0)
      q.z=q.z+m.leg4*.85*a*(1-b*b*.55)
      q.neck,q.face,q.long=q.neck+(.34+.2*b)*a,q.face-.2*a,q.long+.1*a
      q.jaw,q.ear,q.tail=max(q.jaw,.7*a),a,.9*a
      fold[3],fold[4]=fold[3]+.6*a,fold[4]+.7*a lift(1,a,-.95,.02) lift(2,a,-.86,-.14)
      out,rear=a,.5+.5*b
      flight=a*(air or 0)
    else own.pounce(m,k,u,w,h,f,air) end
    shiver=.5*k
    if u>.4 then spray=(u-.4)/.6 end
  end
  -- A swimmer has no ground for these movements. It charges with a long neck, and it rests with its chin near the water.
  local function float(m,k)
    acts.swim(m,k)
    k=ease(k)
    q.neck,q.face,q.ear=q.neck+(m.lake and .2 or .3)*k,q.face-(m.lake and .3 or .24)*k,.45*k
  end
  function acts.charge(m,k,u,w,h,f,air,gait)
    if base>0 then acts.bolt(m,k,u,w,h,f,air,gait) splash=.7*k else own.charge(m,k,u,w,h,f,air,gait) end
  end
  function acts.kneel(m,k,u) if base>0 then float(m,k) else own.kneel(m,k,u) end end
  function acts.lie(m,k,u) if base>0 then float(m,k) else own.lie(m,k,u) end end
  function acts.kick(m,k,u,w,h,f)
    own.kick(m,k,u,w,h,f)
    out,rear=k*swell(u,.3,.72)*base,1
    if u>.4 then spray=(u-.4)/.6 end
  end
  function acts.stomp(m,k,u,w,h,f)
    own.stomp(m,k,u,w,h,f)
    out=k*swell(u,.2,.7)*base
    if u>.4 then spray,splash=(u-.4)/.6,k*(1-u) end
  end
  -- The knees give way, it lies down on its side, and it melts: water runs out of the coat and spreads around it. In a lake the neck
  -- falls to the side and lies on the water.
  local function die(m,_,f)
    local a,b=ease(f/.36),ease((f-.24)/.42)
    shiver=.3*(1-f)
    if base>0 then
      local c=ease((f-.1)/.6)
      local d=sin(pi*min(1,f*2.4))
      q.neck,q.face,q.side,q.turn,q.tilt=q.neck-.3*d+(m.flat+.1)*c,q.face-.3*d-.1*c,q.side+.7*c,q.turn+.2*c,q.tilt+.7*c
      q.jaw,q.ear=.6*sin(pi*min(1,f*1.5))+.14*c,.5*a
      splash=sin(pi*f)
      q.shut=f>.7 and 1 or 0
      return
    end
    q.z=q.z-m.room*.42*sin(pi*min(1,f/.7))
    tip(m,m.bow*a*(1-b),-1)
    ahead[3],ahead[4]=ahead[3]+m.bowx*a*(1-b),ahead[4]+(m.bowx-.16)*a*(1-b)
    joint(ROOT,ROOT,0,m.z*.55*b,m.flank*b-.5*ease((f-.6)/.4),0,0,pi*.48*b)
    for l=1,4 do
      local d,i=l%2==0 and -1 or 1,l<3 and -1 or 1
      ahead[l]=ahead[l]+(i<0 and -.54+.12*d or .3-.2*d)*b
      high[l]=high[l]+(d>0 and .24 or .1)*b
      if d<0 then wide[l]=wide[l]-.18*b end
    end
    q.neck,q.face=q.neck-.4*sin(pi*min(1,f*2.2))+m.flat*b,q.face+.2*a
    q.side,q.turn=q.side-m.sag*b,q.turn+m.sag*b
    q.jaw,q.ear=.7*sin(pi*min(1,f*1.5))+.12*b,.6*a
    q.shut=f>.75 and 1 or 0
    spray=f>.4 and (f-.4)/.6 or -1
  end

  local function build(s,o,m)
    local R,L,hr,nx,nz,nr=m.R,m.L,m.hr,m.nx,m.nz,o.nr or m.R*.62
    s.fine=true
    m.held,m.wild,m.lake,m.nr=.5,o.wild,o.water,nr
    m.mouth={B.skull,m.nose,0,m.drop}
    m.reach=nz+hr*2+R m.wet=o.wet
    -- The mane: long wet locks on both sides with weed between them.
    for i=0,LOCKS-1 do
      local u,d=i/(LOCKS-1),i%2==0 and 1 or -1
      local c=i%3==1 and o.weed or i%3==2 and o.mane2 or o.crest
      local n=MANE+i*2
      local r=o.wild and i%3~=1 and 1.3 or 1.24
      bond(s,CROWN+i,0,0,0,n,0,0,0,r,r*1.04,c)
      bond(s,n,0,0,0,n+1,0,0,0,r*1.04,i%3==1 and .7 or .3,i%3==1 and o.weed2 or c)
    end
    s.node=B.skull
    limb(s,-hr*.1,0,hr*.86,hr*.95,hr*.14,hr*.46,hr*.34,hr*.1,o.crest) limb(s,hr*.1,-hr*.1,hr*.8,hr*1.1,-hr*.26,hr*.2,hr*.24,hr*.08,o.weed)
    -- The tail: long hair to the ground.
    m.tx,m.tz=-R*.95*(o.hind or 1),R*.5
    for i=0,HAIRS-1 do
      local n,c=TAIL+i*2,i==1 and o.weed or i%2==0 and o.crest or o.mane2
      bond(s,B.rump,m.tx+.4,0,m.tz,n,0,0,0,1.05,1.12,c) bond(s,n,0,0,0,n+1,0,0,0,1.1,i==1 and .66 or .26,i==1 and o.weed2 or c)
    end
    -- Hair above the hoofs.
    for l=0,3 do s.node=B.paw+l limb(s,-.2,0,.7,-1.5,0,-1.5,m.lr*.92,.3,l%3==0 and o.weed2 or o.crest) end
    if o.spots then
      for d=-1,1,2 do
        s.node=B.rump egg(s,-R*.3,d*R*.66,R*.34,R*.3,R*.4,R*.28,o.spots) egg(s,R*.5,d*R*.7,R*.08,R*.24,R*.3,R*.22,o.spots) if not o.ridden then egg(s,-R*.75,d*R*.52,-R*.12,R*.22,R*.4,R*.22,o.spots) end
        s.node=B.front egg(s,-R*.95,d*R*.62,R*.3,R*.24,R*.3,R*.22,o.spots)
      end
    end
    if o.ribs then
      -- The ribs stand out below a thin skin, and the spine shows between them.
      local w=R*(o.loin or .86)
      local function rib(n,x,y,z,h)
        s.node=n
        for d=-1,1,2 do
          limb(s,x,d*y*.5,h+z*.88,x+.35,d*y,h+z*.2,R*.13,R*.16,o.ribs) limb(s,x+.35,d*y,h+z*.2,x-.2,d*y*.82,h-z*.56,R*.16,R*.09,o.ribs)
        end
      end
      for i=0,2 do
        local x=-R*(1.02-i*.44)
        local u=sqrt(1-((x+.35)/(R*1.36))^2)
        rib(B.front,x,R*1*u,R*1.22*u,-R*.07)
      end
      rib(B.trunk,-L*.06,w*1.04,w*1.04,0)
      s.node=B.trunk
      for i=0,2 do egg(s,-L*.42+i*L*.3,0,w*1.02+(i%2)*.1,R*.26,R*.22,R*.32,o.ribs) end
      -- Long teeth on both jaws.
      local k,low=hr*.05,m.drop+hr*.2
      for d=-1,1,2 do
        for i=0,1 do
          local x=m.nose-hr*(.48+i*.5)
          s.node=B.skull limb(s,x,d*hr*(.3+.05*i),low-hr*.08+i*hr*.12,x+k*3,d*hr*(.34+.05*i),low-hr*.62+i*hr*.12,hr*.13,hr*.03,o.teeth)
          s.node=B.jaw limb(s,x-hr*.5,d*hr*(.26+.04*i),low-hr*.1+i*hr*.1,x-hr*.44,d*hr*(.3+.04*i),low+hr*.42+i*hr*.1,hr*.12,hr*.03,o.teeth)
        end
        -- The eyes give a pale light.
        s.node=EYES egg(s,hr*.86,d*hr*.6,hr*.3,hr*.2,hr*.2,hr*.16,o.eye,true)
      end
    else
      -- Large dark eyes with a small light.
      s.node=EYES
      for d=-1,1,2 do dot(s,hr*.94,d*hr*.6,hr*.28,0x16141f,2.6,3,3) dot(s,hr*1.02,d*hr*.56,hr*.42,0xe8f4ff,3.4,1,1) end
    end
    for i=0,DROPS-1 do s.node=DROP+i limb(s,0,0,-.35,0,0,1.15,.62,.16,o.dew,true) end
    if not o.wild then for i=0,3 do s.node=GLINT+i dot(s,0,0,0,o.shine2,2.2,3,1) if not o.ridden then dot(s,.7,.2,.1,o.shine2,2.2,1,2) end end end
    for i=0,RING-1 do s.node=FOAM+i egg(s,0,0,0,2-(i%3)*.36,2-(i%3)*.36,.42,i%2==1 and o.foam2 or o.foam) end
    if o.wild then for i=0,RILLS-1 do s.node=RILL+i limb(s,0,-.7,0,0,.9,0,.24,.42,o.dew,true) end end
    if not o.ridden then for i=0,2 do s.node=POOL+i egg(s,0,0,0,i==0 and L*1.25 or L*.6,i==0 and R*1.95 or R*1.1,.32,i==0 and o.pool or o.pool2) end end
  end
  -- Where the lights sit on the wet coat: the node and the place in parts of the girth.
  local glints={{B.rump,-.2,.42,1},{B.front,-.4,-.5,1.05},{B.rump,.55,-.5,.86},{NAPE,.9,.3,.9}}
  local place={{B.rump,.25,.2},{B.trunk,.1,.55},{B.front,.1,.1},{NAPE,.5,.7},{B.rump,-.5,.6}}

  local HEAD={B.skull,B.jaw,EAR,EAR+1}
  -- The length of each lock from the withers to the ears. The weed is shorter than the hair around it.
  local LONG={[0]=4.4,3.6,5.2,5.8,4.4,6.6,7.4,4.2,6.8,6}
  -- The lower side of a round part goes no deeper than one unit, so the ring of foam covers it.
  local function cut(n,c,r)
    local _,_,z=where(n,0,0,c)
    local t,b=z+r,z-r
    if b>=-1 then return end
    if t<=-.6 then Z[n]=0 return end
    local f=(t+1)/(2*r)
    local i=n*12
    local d=((t-1)*.5-z)+c*(1-f)
    N[i+3],N[i+7],N[i+11]=N[i+3]+N[GROUND*12+2]*d,N[i+7]+N[GROUND*12+6]*d,N[i+11]+N[GROUND*12+10]*d
    stretch(n,1,1,f)
  end
  -- Move the nodes from i to j by one way in the picture. This loop stays outside of the pose code, so the compiler can learn it.
  local function shift(i,j,a,b,c)
    for n=i*12,j*12,12 do N[n+3],N[n+7],N[n+11]=N[n+3]-a,N[n+7]-b,N[n+11]-c end
  end
  local function after(s,p)
    local m=s.m
    local o=s.o
    local R,L,nr=m.R,m.L,m.nr
    local fall=p.fall
    local gait,run=p.pace*(1-fall),min(2,p.run)
    local t=TAU*p.time
    local wet=deep>0 or down>0
    local flow=max(gait*(.12+.44*run),wind*(.35+.65*gait))*(1-.6*deep)
    -- Lower the whole body into the water. The nodes hold places in the picture, so all of them go down by the same way.
    local level=m.lake and -R*.3 or R*.34
    local depth=deep*(m.z-level-(R*.85-level)*out)+(down+sunk)*m.reach
    if wet then
      local g=GROUND*12
      shift(1,27,N[g+2]*depth,N[g+6]*depth,N[g+10]*depth)
    end
    for i=0,11 do N[NAPE*12+i]=N[B.neck*12+i] end
    local beat=TAU*p.step
    -- The mane hangs from the side of the neck. Its ends swing, and they lie on the ground or on the water when the head is low.
    local floor_=wet and .5 or .45
    for i=0,LOCKS-1 do
      local u,d=i/(LOCKS-1),i%2==0 and 1 or -1
      local n=MANE+i*2
      local x,y,z=where(NAPE,-2.8+(m.nx+.9)*u,d*nr*(1.16-.2*u),m.nz*u+nr*(.3-.2*u))
      local rx,ry,rz=where(NAPE,-2.2+(m.nx+.9)*u,d*.25,m.nz*u+nr*(1.2-.24*u))
      put(CROWN+i,rx,ry,rz)
      local l=o.wild and 5.4+(i*5%4)*.8-1.4*u or LONG[i]
      local w=sin(t*.5+i*1.3)*(.35+.3*(1-gait))+sin(2*beat+i)*.5*gait
      local s4=shiver*sin(p.u*TAU*9+i*1.7)
      local pull=min(1.25,flow*(.7+.35*(i*7%5)*.5))
      x,y,z=x-flow*1.6,y+w*.2+s4*1.4,max(floor_,z+flow*.8)
      put(n,x,y,z)
      local ex,ey,ez=x-pull*l-abs(s4)*.6,y+(d*.35+w)*(1-.4*pull)+s4*2.6,z-l*sqrt(max(.04,1-min(.96,pull*pull*.62)))+.8*abs(s4)
      if ez<floor_ then
        -- The rest of the lock lies on the ground beside the neck.
        local e=min(l,floor_-ez)*(m.lake and .5 or 1)
        ex,ey,ez=ex-e*.5,ey+d*e*.6,floor_
      end
      -- A long lock lies on the shoulder and never goes through the body.
      if fall==0 then
        local g=min(1,(m.z+R*.9-ez)/(R*.7),(L*.55+R*1.1-ex)/(R*.6))
        if g>0 then ey=d*max(d*ey,R*1.12*g) end
      end
      put(n+1,ex,ey,ez)
      if wet then
        local g=min(1,1+(rz-.8)/1.6)
        if g<.3 then g=0 end
        Z[CROWN+i],Z[n],Z[n+1]=g,g,g
      end
    end
    -- In a lake, the back shows only while the body rises.
    if wet and m.lake and out<1 then
      local g,d=GROUND*12,R*1.25*(1-out)
      shift(B.trunk,B.front,N[g+2]*d,N[g+6]*d,N[g+10]*d)
    end
    local bx,by,bz=where(B.rump,m.tx+.4,0,m.tz)
    local cx,cy=where(B.rump,m.tx-.6,0,m.tz)
    cx,cy=cx-bx,cy-by
    local h=1/max(.05,sqrt(cx*cx+cy*cy))
    cx,cy=cx*h,cy*h
    local up=max(-.2,min(1.2,q.tail+flow*1.1+.25))
    -- The water of a lake hides the tail until the body rises.
    local hairs=wet and m.lake and out<=0 and 0 or HAIRS
    for i=hairs,HAIRS-1 do Z[TAIL+i*2],Z[TAIL+i*2+1]=0,0 end
    for i=0,hairs-1 do
      local n,v=TAIL+i*2,(i-2)*.5
      local w=sin(t*.5+i*.9)*.5*(1-gait)+sin(beat+i*.7)*.7*gait+shiver*sin(p.u*TAU*9+i)*1.6+q.wag*2
      local a,l1,l2=1.05-up*.95+(i%2)*.1,4.2,(o.wild and 7.4 or 6.4)-(i%3)*.7
      local x,y,z=bx+cx*cos(a)*l1-cy*v*1.3,by+cy*cos(a)*l1+cx*v*1.3+w*.3,max(floor_,bz-sin(a)*l1)
      put(n,x,y,z)
      a=1.45-up*1.1+(i%2)*.12
      local ex,ey,ez=x+cx*cos(a)*l2-cy*v*1.5,y+cy*cos(a)*l2+cx*v*1.5+w,z-sin(a)*l2
      if ez<floor_ then local e=min(l2,floor_-ez) ex,ey,ez=ex+cx*e*.55,ey+cy*e*.55+v*e*.35,floor_ end
      put(n+1,ex,ey,ez)
      if wet then local g=min(1,1+(bz-.2)/1.4) if g<.4 then g=0 end Z[n],Z[n+1]=g,g end
    end
    if wet then
      -- The water hides a leg from the hoof up. A leg that strikes above the water stays in sight.
      for l=0,3 do
        local _,_,a=where(B.paw+l,0,0,0)
        local kx,ky,b=where(B.lower+l,0,0,0)
        local hx,hy,c=where(B.upper+l,0,0,0)
        if a<0 then local g=b/2.6 Z[B.paw+l],Z[B.lower+l]=0,g>.45 and min(1,g) or 0 end
        if b<.6 then
          local g=(c-1.6)/3
          Z[B.upper+l]=g>.2 and min(1,g) or 0
          -- The thigh ends at the water.
          if g>.2 then local v=(c-.5)/(c-b) put(B.lower+l,hx+(kx-hx)*v,hy+(ky-hy)*v,.5) end
        end
      end
      cut(B.rump,R*.07,R*1.08) cut(B.front,-R*.07,R*1.18) cut(B.trunk,-R*.1,R*1.02)
      -- The neck begins where it comes out of the water.
      local ax,ay,az=where(B.neck,-1,0,0)
      local sx,sy,sz=where(B.skull,0,0,0)
      if az<0 and sz>az then
        local v,g,i=min(1,-az/(sz-az)),GROUND*12,B.neck*12
        local x,y,z=(sx-ax)*v,(sy-ay)*v,(sz-az)*v
        N[i+3]=N[i+3]+N[g]*x+N[g+1]*y+N[g+2]*z N[i+7]=N[i+7]+N[g+4]*x+N[g+5]*y+N[g+6]*z N[i+11]=N[i+11]+N[g+8]*x+N[g+9]*y+N[g+10]*z
        if v==1 then Z[B.neck]=0 end
      end
      -- A neck that is below the water from end to end does not show.
      if az<=0 and sz<=0 then Z[B.neck]=max(0,1+sz/(m.hr*1.1)) end
      -- The head gets small while it goes down.
      if sz<0 then
        local g=max(0,1+sz/(m.hr*1.1))
        if g==0 and az>0 then
          local v=az/(az-sz)
          put(B.skull,ax+(sx-ax)*v,ay+(sy-ay)*v,0)
        end
        for _,n in ipairs(HEAD) do
          if n~=B.skull then local x,y,z=where(n,0,0,0) put(n,sx+(x-sx)*g,sy+(y-sy)*g,sz+(z-sz)*g) end
          Z[n]=g
          if g>0 then stretch(n,g,g,g) end
        end
      end
      if Z[B.skull]<.75 then Z[EYES]=0 end
    end
    if base>0 and p.act then p.at=moment end
    p.under=max(p.under or 0,down)
    -- Drops fall from the mane, the chin and the tail.
    for i=0,DROPS-1 do
      local n=DROP+i
      local size=0
      if spray>=0 and p.act and p.k>0 and i<DROPS then
        -- They fly out of the coat to all sides.
        local v=spray*1.5-(i%3)*.12
        if v>.12 and v<1 then
          local a=i*2.4
          local x,y,z=where(i%3==0 and NAPE or i%3==1 and B.front or B.rump,0,0,R)
          local r=(5+(i*3%5)*1.3)*v+2.5
          z=max(.3,z+(9+(i%4)*2)*v*(1-v)*1.9-z*v*v)
          spot(n,GROUND,x+cos(a)*r,y+sin(a)*r,z)
          size=(1.25-.5*v)*(z>-.2 and 1 or 0)
        end
      elseif fall==0 and (not ride or gait>0) then
        local v=(gait>0 and p.step*2 or p.time)+i*.37
        v=(v-floor(v))/.62
        if v<1 then
          local c=i<7 and MANE+(i*3%LOCKS)*2+1 or TAIL+(i-7)*4+1
          local x,y,z=where(c,0,0,0)
          if z>1.6 and Z[c]>.5 then
            spot(n,GROUND,x-flow*v*3,y,max(.3,z-.4-(z-.4)*v*v))
            size=min(1,.55+v)
          end
        end
      end
      Z[n]=size
    end
    -- The lights on the coat come and go, as on a wet stone.
    for i=0,3 do
      local g=glints[i+1]
      local on=not o.wild and fall<.6 and (floor(p.time*4)+i*2)%5<3 and Z[g[1]]>.7
      if on then spot(GLINT+i,g[1],g[1]==NAPE and m.nx*g[2]*.6 or g[2]*R,g[3]*(g[1]==NAPE and nr*1.5 or R),g[1]==NAPE and m.nz*g[2]*.6+nr*.9 or g[4]*R) end
      if on then local _,_,z=where(GLINT+i,0,0,0) on=z>.4 end
      Z[GLINT+i]=on and 1 or 0
    end
    -- Water runs down over the coat of the hunter.
    for i=0,RILLS-1 do
      local n,c=RILL+i,place[i+1]
      local g=0
      if o.wild and fall<.5 and Z[c[1]]>.7 then
        local v=(p.time*(i%2==0 and .75 or 1)+c[3]+i*.31)%1
        local d=i%2==0 and 1 or -1
        local a=.35+v*1.75
        local r=c[1]==NAPE and nr*1.12 or c[1]==B.trunk and R*.78 or R*1.02
        local ox,oz=c[1]==NAPE and m.nx*c[2] or c[2]*R,c[1]==NAPE and m.nz*c[2] or 0
        joint(n,c[1],ox,d*r*sin(a),oz+r*cos(a),0,0,-d*a+(d<0 and pi or 0))
        local _,_,z=where(n,0,0,0)
        g=z>.4 and sin(pi*v) or 0
        if g<.35 then g=0 end
      end
      Z[n]=g
    end
    -- The ring of foam on the water.
    local ring=(deep>.35 and min(1,(deep-.35)/.4) or 0)*max(0,1-flight*1.6)
    if ring>0 then
      local x,y=where(m.lake and NAPE or B.trunk,m.lake and -.6 or .5,0,0)
      local rx,ry=m.lake and nr*1.75 or L*.62+R*1.05,m.lake and nr*1.55 or R*1.22
      if out>0 then
        -- Only the part that does not rise is in the water.
        local a,b=where(B.rump,0,0,0)
        if rear>0 then local c,d=where(B.front,0,0,0) a,b=a+(c-a)*rear,b+(d-b)*rear end
        x,y,rx,ry=x+(a-x)*out,y+(b-y)*out,rx+(R*1.45-rx)*out,ry+(R*1.3-ry)*out
      end
      -- While the body goes down, the ring closes around the neck and then around the last bubbles.
      local down=max(down,min(1,sunk*.5))
      if down>0 then
        local nx,ny=where(NAPE,m.nx*down,0,0)
        local g=min(1,down*2.2)
        x,y,rx,ry=x+(nx-x)*g,y+(ny-y)*g,rx+(nr*1.7-rx)*g,ry+(nr*1.5-ry)*g
        if down>.6 then local e=(down-.6)/.4 rx,ry=rx*(1-.45*e),ry*(1-.45*e) end
      end
      rx,ry=rx*(1+.55*splash),ry*(1+.75*splash)
      local back=gait*(5+3*min(1.5,run))
      for i=0,RING-1 do
        local a=(i+.5*(i%2))/RING*TAU
        local w=1+.08*sin(t*(i%2==0 and 1 or .5)+i*2.1)
        local c,e=cos(a),sin(a)
        local v=max(0,.55-c)/1.55
        local far=i%2==1 and 1.3 or 1
        local px,py=x+c*rx*w*far-back*v*(i%2==1 and 1.7 or .9),y+e*ry*w*far*(1+.5*gait*v)
        spot(FOAM+i,GROUND,px,py,.12+(i%2)*.05)
        local g=ring*(1+.12*sin(t+i*1.7))*(i%2==1 and .8 or 1)*(1+.35*splash)
        if down>.6 then g=g*(1-(down-.6)/.4*(i%5==0 and .35 or 1)) end
        if m.lake then g=g*.92 end
        Z[FOAM+i]=g>.12 and g or 0
      end
    else for i=0,RING-1 do Z[FOAM+i]=0 end end
    -- The water below a dead horse.
    local g=base==0 and ease((fall-.42)/.58) or 0
    for i=0,2 do
      if g>0 then
        spot(POOL+i,GROUND,i==0 and 0 or i==1 and L*.95 or -L*.9,(i==0 and 1.4 or i==1 and -2.6 or 3)*1.2,-.12+.06*i)
        stretch(POOL+i,g,g,1)
      end
      Z[POOL+i]=g>.03 and 1 or 0
    end
  end
  M.waterhorse=W.plan{build=build,before=before,after=after,stance=stance,acts=acts,die=die,falls=1.6,joins={sink='swim',drag='swim'},
    names={'flinch','roar','heavy','offer','rear','bolt','buck','drag','swim','shake','graze','sink','look','scratch','leap','charge','stomp','kick','kneel','lie'}}
end

function H.cast(add,C)
  local function with(o,q) local t={} for k,v in pairs(o) do t[k]=v end for k,v in pairs(q) do t[k]=v end return t end
  local grey={kind='horse',hair=false,tail='none',c=0x8c9cad,back=0xa9b8c6,belly=0x6a7b8f,legs=0x6e7e92,sock=0x45556a,hoofs=0x27303e,len=10.6,girth=4.1,leg=13.2,lr=1.12,
    head=2.95,snout=2.1,face=0x94a4b4,muzzle=0x5d6d82,bridge=0x9cabba,nose=0x3a4658,neck=4.3,neckz=7.8,nr=2.2,earc=0x7e8ea0,inner=0x3a4658,k=1.32,
    crest=0x1f3346,mane2=0x2f6480,weed=0x487d4b,weed2=0x649c52,spots=0xb4c2cf,dew=0x8ed2ee,shine2=0xf4fbff,foam=0xc4e4ec,foam2=0x8fbfd2,pool=0x3f6480,pool2=0x5f8ba6,
    idle={{'graze',4.2},{'look',2.8},{'shake',1.2},{'graze',5},{'scratch',1.6}}}
  add('water_horse','waterhorse',grey,110,100)
  local wild={wild=true,ribs=0x6d9470,teeth=0xf2f0da,eye=0xd8ffd0,c=0x2f4d40,back=0x3c604c,belly=0x223830,legs=0x2a443a,sock=0x1c2c2a,hoofs=0x121a1c,face=0x35564a,muzzle=0x2a443c,
    bridge=0x4a6e58,nose=0x16221f,earc=0x2a443a,inner=0x6a2c34,crest=0x4f7a34,mane2=0x365f34,weed=0x86a83e,weed2=0xa8c454,dew=0x9adce4,shine2=0xe0fff0,pool=0x24483f,pool2=0x3a6a56,
    loin=.66,girth=3.9,neck=5.2,neckz=6.6,nr=2,head=3.15,snout=2.3,gape=.95,leg=13.6,spots=false,
    idle={{'look',2.8},{'shake',1.2},{'scratch',1.6},{'graze',4}}}
  add('water_horse_true','waterhorse',with(grey,wild),110,100)
  -- The forms for a lake. Their body is always in the water.
  local lake={water=true,neck=3.6,neckz=10.6,nr=2.25,k=1.42,idle={{'look',3},{'shake',1.2},{'look',2.6},{'sink',3.6}}}
  add('water_horse_lake','waterhorse',with(grey,with(lake,{c=0x6d7f92,back=false,belly=0x6d7f92,face=0x7a8c9e,muzzle=0x4a5a6e,bridge=0x8696a6,spots=false})),110,100)
  add('water_horse_true_lake','waterhorse',with(with(grey,wild),with(lake,{back=false})),110,100)
  -- The rider and his heaviest clothes need shapes too. So a horse with a rider has fewer spots and lights, and no water below a dead body.
  -- wet cuts the figure at the water, also the feet of the rider.
  C.mounts.water_horse=with(grey,{ridden=true,wet=true,model='waterhorse'})
  grey.model='waterhorse'
end
function H.motion(T) T.clocks.waterhorse=.5 end
return H
