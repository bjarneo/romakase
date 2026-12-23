-- The xiezhi: a strong animal like a ram and a lion that knows a liar. It has a blue fleece in curls, a mane, a beard, hoofs, clear
-- golden eyes and one long straight horn of gold. The horn lights up from its base to its tip when it judges a person.
local X={}
local sin,cos,pi,max,min,abs,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt
local TAU=2*pi

function X.models(M,kit)
  local W=require('more.wildtales.body').open(M,kit)
  local Rig,ROOT=kit.Rig,kit.ROOT
  local bond,limb,ball,egg,dot=Rig.bond,Rig.limb,Rig.ball,Rig.egg,Rig.dot
  local joint,spot,Z=Rig.joint,Rig.spot,Rig.Z
  local T,B=M.beast.tools,M.beast.nodes
  local q,ahead,wide,high,ease,swell,tip,lift,step,parts,own=T.q,T.ahead,T.wide,T.high,T.ease,T.swell,T.tip,T.lift,T.step,T.parts,T.acts
  -- HORN and the next nodes hold the light on each part of the horn, MANE the locks that swing, BEARD the beard and TAIL the tail.
  local HORN,PARTS,BEARD,TAIL=29,6,36,38
  local lit,calm,clock=0,0,0
  -- A statue does not breathe, so the slow clock stands still for it.
  local function before(s,p)
    lit,calm,clock=0,0,p.time
    if p.act=='guard' and p.k==1 and p.u==1 then p.time=0 end
  end
  -- It carries its head high, and its front legs step like the ones of a parade horse.
  local function stance(m,k,gait,p)
    q.neck,q.face=q.neck-.16*k,q.face+.04*k
    tip(m,-.05*k,-1)
    local v=TAU*p.step
    high[3]=high[3]+.16*max(0,sin(v+2.4))*gait*k
    high[4]=high[4]+.16*max(0,sin(v+2.4+pi))*gait*k
    q.neck=q.neck+.05*sin(2*v)*gait*k
    q.tail=q.tail+.5*k
  end

  local acts={}
  -- One hoof scrapes the ground, and the horn points at the guilty one.
  function acts.scrape(m,k,u)
    local a=k*swell(u,.14,.88)
    T.scrape(1.25*a,u*3.6)
    local beat=sin(u*3.6*TAU)
    tip(m,(.14+.03*beat)*a,-1)
    q.x=q.x-m.L*(.06+.03*beat)*a
    q.neck,q.face=q.neck+.62*a,q.face+.62*a
    q.ear,q.tail=.8*a,q.tail+.7*a
    lit=a*.35
  end
  function acts.charge(m,k,u,w,h,f,hop,gait)
    own.charge(m,k,u,w,h,f,hop,gait)
    q.tail=q.tail+.3*k
    lit=.35*k
  end
  -- The horn goes up in an arc.
  function acts.gore(m,k,u,w,h,f)
    w,h,f=parts(u,w,h,f)
    w,h,f=w*k,h*k,f*k
    tip(m,.2*w-.34*h-.08*f,-1)
    q.x=q.x+m.L*(-.2*w+.3*h+.12*f)
    q.z=q.z-m.leg4*(.16*w-.05*h)
    q.neck,q.face=q.neck+.85*w-.5*h-.16*f,q.face+.8*w-.85*h-.28*f
    q.side=q.side+.3*w-.14*h
    q.ear,q.tail=max(w,h),q.tail+.6*w+.8*h
    step(1,2,-.12*w-.16*h) step(3,4,.04*w+.1*h)
    lift(3,.8*h,.34,-.46) lift(4,.9*h,.42,-.36)
    lit=max(.35*w,h)
  end
  -- It lifts its head, looks at the person, and lowers the horn slowly. The light climbs until the word is said.
  function acts.judge(m,k,u,w,h,f)
    local at=.62
    local a=k*ease((u-.2)/.22)*(1-ease((u-.8)/.18))
    local b=k*swell(min(1,u/.3),.4,.6)
    tip(m,-.09*b+.05*a,-1)
    q.neck,q.face=q.neck-.2*b+.52*a,q.face-.1*b+.52*a
    q.ear=-.3*b+.2*a
    step(3,4,.14*a,.05*a)
    q.tail=q.tail+.4*(a+b)
    lit=k*max(0,min(1,(u-.24)/(at-.24)))*(1-ease((u-.84)/.14))
    if h>0 or f>0 then lit=max(lit,k*min(1,h+2*f)) end
    calm=a
  end
  function acts.nod(m,k,u)
    local a=k*swell(u,.12,.85)*(.5-.5*cos(u*TAU*2))
    q.neck,q.face=q.neck+.3*a,q.face+.42*a
    q.ear=-.2*a
  end
  -- It sits as a statue at a gate: straight legs, a high head, and no breath.
  function acts.guard(m,k,u)
    k=ease(k)
    if u<1 then k=k*swell(u,.16,.86) end
    T.acts.sit(m,k,1)
    q.neck,q.face=q.neck-.2*k,q.face+.1*k
    q.wag,q.limp=.5*k,.6*k
    q.ear=0
    wide[3],wide[4]=wide[3]-.03*k,wide[4]-.03*k
    calm=k
  end
  -- It rises and stamps with both front hoofs.
  function acts.heavy(m,k,u,w,h,f)
    w,h,f=parts(u,w,h,f)
    w,h,f=w*k,h*k,f*k
    tip(m,-.82*w+.16*h+.07*f,-1)
    q.x=q.x+m.L*(-.1*w+.16*h+.06*f)
    q.z=q.z-m.leg4*(.05*w+.2*h+.1*f)
    q.neck,q.face=q.neck+.42*w+.3*h+.14*f,q.face+.3*w+.4*h+.16*f
    q.ear,q.jaw,q.curl=max(w,h),.35*w,q.curl-.3*w+.5*h
    q.tail=q.tail+.5*w
    lift(3,w,.52,-.1,-.12) lift(4,w,.44,-.3,-.12)
    step(1,2,.1*w,.05*w) step(3,4,.26*h+.14*f,.08*h)
    lit=max(.5*w,h)
  end
  function acts.roar(m,k,u)
    own.roar(m,k,u)
    lit=.6*k*swell(u,.16,.82)
  end
  -- It goes down on its knees and lies down with the chin on the ground, as it would go to sleep. The light leaves the horn.
  local function die(m,_,f)
    local a,b=ease(f/.4),ease((f-.32)/.46)
    tip(m,m.bow*a*(1-b),-1)
    ahead[3],ahead[4]=ahead[3]+m.bowx*a*(1-b),ahead[4]+(m.bowx+.05)*a*(1-b)
    T.rest(m,b,1)
    joint(ROOT,ROOT,0,0,0,0,0,.16*ease((f-.7)/.3))
    q.neck=q.neck-.3*sin(pi*min(1,f*1.7))
    q.face,q.side,q.turn=q.face+.1*b,q.side+.32*ease((f-.55)/.4),q.turn+.12*b
    q.ear=.6*a
    q.jaw=.3*sin(pi*min(1,f*1.4))
    q.shut=f>.78 and 1 or 0
    lit=.8*max(0,1-f*1.5)
  end

  local function build(s,o,m)
    local R,hr=m.R,m.hr
    m.held=.5
    m.mouth={B.skull,m.nose,0,m.drop}
    -- The fleece: rows of curls. Each curl has a light centre on its upper side.
    local function curl(n,x,y,z,r,c)
      s.node=n
      ball(s,x,y,z,r,c)
    end
    for i=0,2 do for d=-1,1 do
      local x=-R*.75+i*R*.72
      curl(B.rump,x,d*R*.62,R*(.72-.3*abs(d))+(i%2)*.3,R*(.44-.03*i),(i+d)%2==0 and o.curl or o.curl2)
    end end
    for i=0,1 do for d=-1,1 do curl(B.front,-R*1.12+i*R*.8,d*R*.66,R*(.98-.34*abs(d))-(i%2)*.2,R*.46,(i+d)%2==0 and o.curl2 or o.curl) end end
    -- The mane: a collar of curls on the shoulders, and pointed locks around the head that stand away from it as the mane of a lion.
    for i=-3,3 do
      local a=i*.8
      curl(B.neck,-.9*cos(a)-.3,sin(a)*R*.9,cos(a)*R*.84-.1,R*(.44-.02*abs(i)),i%2==0 and o.mane3 or o.mane)
    end
    s.node=B.neck
    for i=-4,4 do
      local a=i*.66
      local sa,ca=sin(a),cos(a)
      local x,z=m.nx*.62,m.nz*.62
      local l=R*(.92-.05*abs(i))
      limb(s,x,sa*R*.56,z+ca*R*.56,x-l*(.75+.1*(i%2)),sa*(R*.56+l*.72),z+ca*(R*.56+l*.5)-l*.1,R*.36,R*.08,i%2==0 and o.mane or o.mane3)
    end
    -- The head: a broad nose, brows of gold and a beard in two locks.
    s.node=B.skull
    egg(s,hr*.62,0,-hr*.12,hr*.62,hr*.72,hr*.56,o.cheeks)
    egg(s,hr*1.24,0,-hr*.08,hr*.24,hr*.36,hr*.24,o.nose2)
    for d=-1,1,2 do
      limb(s,hr*.98,d*hr*.2,hr*.5,hr*.4,d*hr*.86,hr*.78,hr*.2,hr*.08,o.brow)
      dot(s,hr*1.02,d*hr*.5,hr*.24,o.eyes,3.2,3,2) dot(s,hr*1.1,d*hr*.46,hr*.22,0x2a1c14,3.8,1,2)
    end
    for i=0,1 do
      bond(s,B.jaw,hr*.62,(i*2-1)*hr*.2,-hr*.3,BEARD+i,0,0,0,hr*.34,hr*.1,i==0 and o.beard or o.beard2)
    end
    -- The horn: six parts from the forehead to the tip, and a light around each one.
    m.horn={}
    local x0,z0,dx,dz,l=hr*.7,hr*.62,.74,.67,hr*.62
    for j=0,PARTS-1 do
      local a,b=j*l,(j+1)*l
      local r1,r2=hr*(.27-.036*j),hr*(.25-.04*j)
      s.node=B.skull limb(s,x0+a*dx,0,z0+a*dz,x0+b*dx,0,z0+b*dz,r1,max(.12,r2),j%2==0 and o.gold or o.gold2)
      s.node=HORN+j limb(s,x0+a*dx,0,z0+a*dz,x0+b*dx,0,z0+b*dz,r1*1.16,max(.2,r2*1.2),o.gleam,true)
    end
    -- Hair above the hoofs, and a tail with a flame of curls.
    for l=0,3 do s.node=B.paw+l egg(s,-.35,0,.5,m.lr*1.15,m.lr*1.2,m.lr*.95,o.curl2) end
    bond(s,B.rump,-R*.9,0,R*.45,TAIL,0,0,0,R*.3,R*.24,o.c) bond(s,TAIL,0,0,0,TAIL+1,0,0,0,R*.24,R*.3,o.c)
    bond(s,TAIL+1,0,0,0,TAIL+2,0,0,0,R*.5,R*.1,o.mane)
    for i=0,3 do s.node=TAIL+3+i ball(s,0,0,0,R*(i%2==0 and .4 or .34),i%2==0 and o.mane3 or o.curl2) end
  end
  local function after(s,p)
    local m=s.m
    local R,hr=m.R,m.hr
    local gait=p.pace*(1-p.fall)
    local t=TAU*p.time
    for j=0,PARTS-1 do
      local g=max(0,min(1,lit*PARTS-j))
      spot(HORN+j,B.skull,0,0,0)
      Z[HORN+j]=g>.05 and .9+.1*g or 0
    end
    -- The beard hangs down from the chin and swings.
    local flow=gait*(.3+.5*min(2,p.run))
    for i=0,1 do
      local x,y,z=W.where(B.jaw,hr*.62,(i*2-1)*hr*.24,-hr*.3)
      W.put(BEARD+i,x-flow*.8+.25*sin(t*.5+i)*(1-calm),y+.2*sin(t*.5+i*2)*(1-calm),max(.4,z-hr*(1.05-.2*i)))
    end
    -- The tail stands up behind the back like a flame.
    local x,y,z=W.where(B.rump,-R*.9,0,R*.45)
    local cx,cy=W.where(B.rump,-R*1.9,0,R*.45)
    cx,cy=cx-x,cy-y
    local l=1/max(.01,sqrt(cx*cx+cy*cy))
    cx,cy=cx*l,cy*l
    local up=max(-.4,min(1.25,.62+.5*q.tail-.35*flow))*(1-p.fall)-.5*p.fall-.9*q.limp*.5
    local len,wag=R*.86,q.wag*.6+.16*sin(t*.5)*(1-calm)*(1-p.fall)+.14*sin(TAU*p.step)*gait
    for i=0,2 do
      local a=up+(i==1 and .5 or i==2 and .1 or 0)*(1-p.fall)
      local c=cos(a)*len
      local b=wag*(1+.4*i)
      x,y,z=x+(cx*cos(b)-cy*sin(b))*c,y+(cy*cos(b)+cx*sin(b))*c,max(R*(i==1 and .4 or .2),z+sin(a)*len)
      W.put(TAIL+i,x,y,z)
      -- Four curls lie around the root of the long lock.
      if i==1 then for j=0,3 do local a=j*pi/2+.5 W.put(TAIL+3+j,x+cos(a)*R*.42,y+sin(a)*R*.42,max(R*.3,z+R*(j%2==0 and .02 or .34))) end end
      len=R*(i==0 and .8 or 1.35)
    end
    p.time=clock
  end
  M.xiezhi=W.plan{build=build,before=before,after=after,stance=stance,acts=acts,die=die,falls=1.5,
    names={'flinch','roar','heavy','scrape','charge','gore','judge','nod','guard','leap','look','shake','kneel','lie','sweep'}}
end

function X.cast(add)
  add('xiezhi','xiezhi',{kind='sheep',k=1.42,c=0x4473bd,belly=0x9ec3e8,len=8.2,girth=4,leg=7.4,lr=1.36,front=1.1,hind=.96,loin=.78,chest={1.16,.98,1.2,-.05},croup={1.1,.94,1.02,.02},
    legs=0x3a62a4,sock=0x8fb8e2,hoofs=0xd8a43a,hoof=1.6,haunches=true,bib=0xbcd8f0,head=3.4,snout=1.3,skull={1,.96,.98},snoot={.62,.5},drop=.34,gape=.9,face=0x4e80c8,muzzle=0xe9eef4,jawc=0xc8d6e6,
    neck=3.1,neckz=4.4,nr=2.5,ears='leaf',ear=.76,earc=0x3f69ae,inner=0xe0b4a0,tail='none',strike='butt',heavy='gore',nose=0x2a2430,
    idle={{'look',2.8},{'nod',2.2},{'shake',1.1},{'guard',6,.2,.82}},
    curl=0x4f83cf,curl2=0x7fb0ea,mane=0x2b4a92,mane3=0x5e94de,cheeks=0xe9eef4,nose2=0x3a2c3c,brow=0xf0c04a,eyes=0xffd640,beard=0xf6f0e0,beard2=0xdcd6cc,
    gold=0xf4c23e,gold2=0xc98a24,gleam=0xffe678},110,90)
end
function X.motion(T) T.clocks.xiezhi=.4 end
return X
