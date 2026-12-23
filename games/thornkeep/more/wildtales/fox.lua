-- The fox with nine tails. Her tails wave like grass in water, each one with its own time. e.extra from 0 to 9 is the number of
-- tails with a light at the tip.
local F={}
local sin,cos,pi,max,min,abs,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt
local TAU=2*pi

function F.models(M,kit)
  local W=require('more.wildtales.body').open(M,kit)
  local Rig,ROOT=kit.Rig,kit.ROOT
  local bond,limb,egg,dot=Rig.bond,Rig.limb,Rig.egg,Rig.dot
  local joint,spot,stretch,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.Z
  local T,B=M.beast.tools,M.beast.nodes
  local q,ahead,high,ease,swell,tip,lift,step,parts,own=T.q,T.ahead,T.high,T.ease,T.swell,T.tip,T.lift,T.step,T.parts,T.acts
  local put,where,GROUND=W.put,W.where,W.GROUND
  -- Each tail has three parts. Its nodes are the ends of these parts. FLAME holds the lights and MIST the ring of a change.
  local TAIL,FLAME,MIST,PUFFS=29,56,65,12

  -- The ways of the tails. A way holds a direction for each part of each tail: back, to the left and up.
  -- The tails go from the right side of the fan to the left side, and the light goes the same way. Neighbours have different heights,
  -- so nine tails show from the front and from the side.
  local lean={92,72,52,32,8,25,45,65,85}
  local round={-45,-50,-55,-60,0,60,55,50,45}
  local ways={}
  local function way(name,f)
    local t={}
    for i=1,9 do
      local a,b=math.rad(lean[i]),math.rad(round[i])
      for j=1,3 do
        local x,y,z=f(i-5,j,sin(a)*cos(b),sin(a)*sin(b),cos(a),a)
        local l=1/sqrt(x*x+y*y+z*z)
        t[#t+1],t[#t+2],t[#t+3]=x*l,y*l,z*l
      end
    end
    ways[#ways+1]=t
    return #ways
  end
  -- At rest the tails rise like the arms of a candlestick.
  local REST=way('rest',function(i,j,b,s,u)
    if j==1 then return .55+b*.8,s*.95,.25+u*.75 elseif j==2 then return b*.95-.08,s*.95,.45+u*.55 end
    return b*.62-.2,s*.5,.95
  end)
  local FAN=way('fan',function(i,j,b,s,u,a)
    if j==1 then return b*.9+.3,s*1.1,u+.1 elseif j==2 then return b*.8,s*1.15,u end
    return b*.8,s*1.2,u-.05*abs(i)
  end)
  -- A run draws them out behind the body.
  local STREAM=way('stream',function(i,j,b,s,u) return 1,s*(j==1 and .5 or j==2 and .55 or .42),(u-.25)*(j==1 and .5 or j==2 and .55 or .45)+(j==1 and .2 or .06) end)
  -- They lie around a body that sits, and their ends turn to the front.
  local AROUND=way('around',function(i,j)
    local d=i<0 and -1 or i==0 and .5 or 1
    local a=math.rad(j==1 and i*20 or j==2 and i*32+d*22 or i*44+d*62)
    return cos(a),sin(a),-.3
  end)
  -- They hang down and lie on the ground behind the body.
  local LOW=way('low',function(i,j) local a=math.rad(i*(j==1 and 12 or j==2 and 15 or 9)) return cos(a)*(j==1 and .8 or j==2 and .5 or 1),sin(a),j==1 and -.35 or j==2 and -1 or -.5 end)
  -- They lie as a nest around a body that sleeps. The left ones end at the nose, and the right ones end at the paws.
  local COVER=way('cover',function(i,j)
    local n=i<0 and -i or i
    local a=math.rad(j==1 and 22+n*15 or j==2 and 88+n*13 or 156+n*8)*(i<0 and -1 or 1)
    return cos(a),sin(a),-.6
  end)
  -- One bundle: high above the back, and over the head to the ground.
  local HIGH=way('high',function(i,j,b,s) if j==1 then return .85,s*.3,.8 elseif j==2 then return .4,s*.1,1 end return .05,s*-.16,1 end)
  local OVER=way('over',function(i,j,b,s) if j==1 then return -.3,s*.3,1 elseif j==2 then return -1,s*.34,.2 end return -1,s*.42,-.75 end)
  local FLAT=way('flat',function(i,j,b,s) return 1,s*(j==3 and .3 or .5),(i%2==0 and .06 or -.14) end)
  local WAYS=#ways
  -- The weight of each way in the present pose. The other numbers are the length of the tails, the strength of their waves, a fast
  -- tremble, how much later the ends follow, and the turn of the ends to the left.
  local mix={}
  local long,wave,tremble,late,bent=1,1,0,0,0
  -- small is the size of a body that changes, and mist the strength of the mist around it.
  local small,mist,fired=1,0,-1
  -- flat is the weight of the front paws that lie on the ground.
  local flat=0
  local function clear()
    for i=1,WAYS do mix[i]=0 end
    long,wave,tremble,late,bent,small,mist,fired,flat=1,1,0,0,0,1,0,-1,0
  end

  -- Turn the whole body on the spot. A full turn has the same end as no turn, so the pose fades the short way.
  local function turn(a,k)
    a=(a+pi)%TAU-pi
    joint(ROOT,ROOT,0,0,0,k<1 and a*k or a,0,0)
  end

  local acts={}
  function acts.flinch(m,k,u)
    own.flinch(m,k,u)
    mix[FAN]=.7*k*swell(u,.2,.4) tremble=k*(1-u)
  end
  function acts.roar(m,k,u)
    own.roar(m,k,u)
    local a=k*swell(u,.16,.82)
    q.curl,q.tail=q.curl+.5*a,0
    mix[FAN],long,tremble=.75*a,1+.06*a,a
  end
  -- The tails open one after the other from the middle to the sides. The head is low.
  function acts.fan(m,k,u)
    if u<1 then k=k*swell(u,.3,.86) end
    local a=ease(k)
    tip(m,.2*a,-1)
    q.x,q.z=q.x-m.L*.08*a,q.z-m.leg4*.1*a
    q.neck,q.face,q.long=q.neck+.62*a,q.face+.04*a,q.long+.1*a
    q.ear,q.jaw=.45*a,.22*a
    step(3,4,.26*a,.16*a) step(1,2,-.12*a,.1*a)
    mix[FAN],long,late,wave=k,1+.2*a,1,1-.45*a
  end
  -- The tails gather their lights above the back. At the blow they whip over the head, and one ball after the other leaves its tip.
  function acts.cast(m,k,u,w,h,f)
    w,h,f=parts(u,w,h,f)
    local a=max(h,min(1,f*1.6))*k
    w=w*k
    tip(m,.12*w-.1*a,-1)
    q.x=q.x+m.L*(-.14*w+.16*a)
    q.z=q.z-m.leg4*(.16*w+.06*a)
    q.neck,q.face=q.neck+.42*w-.2*a,q.face+.2*w-.12*a
    q.jaw,q.ear=max(.2*w,.85*a),max(w,a)
    step(3,4,.06*w+.2*a,.1*(w+a)) step(1,2,-.05*w-.14*a)
    mix[HIGH],mix[FAN],mix[OVER]=.7*w,.5*w,.85*a
    long,tremble=1+.06*w+.1*a,.6*w
    if k>0 then fired=u end
  end
  function acts.leap(m,k,u,w,h,f,air)
    own.pounce(m,k,u,w,h,f,air)
    w,h,f=parts(u,w,h,f)
    mix[FAN],mix[STREAM],mix[HIGH]=.6*w*k*(1-air),(w+h)*air*k,.8*h*(1-air)*k+.3*f*k
  end
  -- She turns once in a ring of mist and becomes small. The second half brings her back, so a new shape can also begin with it.
  function acts.change(m,k,u)
    local half=u<.5 and u*2 or 2-u*2
    if u==1 then half=k end
    local a=ease(half)
    small,mist=1-.78*ease((half-.2)/.62)*k,min(1,half*2.6,u<1 and 9 or 1)*k
    turn((u<.5 and a or -a)*TAU,k)
    stretch(ROOT,small,small,small)
    q.z=q.z-m.leg4*.1*sin(pi*half)*k
    q.neck,q.face,q.side,q.ear=q.neck+.35*a*k,q.face+.2*a*k,q.side+.5*sin(pi*half)*k,.4*a*k
    mix[AROUND],mix[FLAT],bent=.6*a*k,.8*sin(pi*half)*k,-1.1*sin(pi*half)*k*(u<.5 and 1 or -1)
  end
  -- The cry of a child. She sits down halfway, and the head goes up.
  function acts.cry(m,k,u)
    own.howl(m,k,u)
    local a=k*swell(u,.24,.84)
    q.side,q.jaw=q.side+.12*sin(u*TAU*2)*a,max(0,q.jaw+.18*sin(u*TAU*6)*a)
    mix[LOW],wave,tremble=.8*a,1-.4*a,.25*a
  end
  function acts.bow(m,k,u)
    local a=k*(u<1 and swell(u,.34,.66) or 1)
    tip(m,m.bow*1.25*a,-1)
    q.neck,q.face,q.long=q.neck+.62*a,q.face+.62*a,q.long+.08*a
    q.ear=.3*a
    ahead[3],ahead[4]=ahead[3]+.5*a,ahead[4]-.3*a
    mix[LOW],late=a,.6
  end
  function acts.sit(m,k,u)
    own.sit(m,k,u)
    k=ease(k)*(u<1 and swell(u,.16,.86) or 1)
    q.wag,q.limp=0,0
    mix[AROUND],wave=k,1-.55*k
  end
  -- She lies in a ring with the head on her flank, and the tails cover her nose.
  function acts.sleep(m,k,u)
    k=ease(k)
    T.rest(m,k,1)
    q.shut=k
    q.side,q.turn=q.side+1.35*k,q.turn+.75*k
    q.neck,q.long=q.neck+.12*k,q.long-.1*k
    q.wag,q.limp=0,0
    mix[COVER],wave,long,flat=k,1-.8*k,1-.12*k,k
  end
  -- The hips go up, and all tails strike over the head.
  function acts.heavy(m,k,u,w,h,f)
    w,h,f=parts(u,w,h,f)
    w,h,f=w*k,h*k,f*k
    tip(m,.1*w+.44*h+.2*f,1)
    q.x=q.x+m.L*(-.24*w+.24*h+.08*f)
    q.z=q.z-m.leg4*(.36*w+.1*h+.14*f)
    q.neck,q.face=q.neck+.4*w+.62*h+.4*f,q.face+.1*w+.3*h+.2*f
    q.jaw,q.ear=max(.4*w,.8*h),max(w,h,f)
    q.curl=q.curl+.5*w-.2*h
    step(1,2,.1*w-.1*h) step(3,4,.2*w+.24*h+.2*f,.12*max(w,h,f))
    mix[HIGH],mix[OVER]=w,h+ease(f*1.5)
    long,tremble,late=1+.24*w+.75*h+.6*f,.35*w,.4*h
  end
  -- She turns on her front paws, and the tails whip around her close to the ground.
  function acts.sweep(m,k,u,w,h,f,air)
    local at=.45
    if w+h+f>0 then at=h>0 and u or at end
    local way=u>.24 and ease((u-.24)/.46) or 0
    w,h,f=parts(u,w,h,f)
    local spin=sin(pi*min(1,max(0,(u-.24)/.46)))*k
    turn(TAU*way-.5*ease(u/.22)*(1-way),k)
    q.z=q.z-m.leg4*(.2*w*k-.1*spin)
    q.pitch=q.pitch-.05*spin
    q.neck,q.face,q.jaw,q.ear=q.neck+.4*spin+.2*w*k,q.face+.15*spin,.7*spin,max(w*k,spin)
    q.side,q.roll=q.side+.5*spin,q.roll+.12*spin
    lift(3,.8*spin,.2,-.74) lift(4,.8*spin,.1,-.68) lift(1,.8*spin,-.1,-.7) lift(2,.8*spin,-.2,-.66)
    mix[HIGH],mix[FLAT]=.5*w*k,min(1,1.7*spin)
    long,bent=1+.16*spin,-.95*spin
  end
  -- She washes her face with a paw.
  function acts.preen(m,k,u)
    local a=k*swell(u,.18,.84)
    local s=sin(u*TAU*4)
    tip(m,-.05*a,-1)
    q.z=q.z-m.leg4*.05*a
    q.neck,q.face,q.side,q.turn,q.tilt=q.neck+.34*a,q.face+(.45+.12*s)*a,q.side-.3*a,q.turn-.15*a,q.tilt+.2*a
    q.jaw=max(0,.14*s*a)
    lift(4,a,.44+.05*s,-.3+.09*s,.12)
    ahead[3]=ahead[3]-.06*a
  end
  -- She sinks on her front legs and lies down on her side. The tails come down one after the other, and their lights go out.
  local function die(m,_,f)
    local a,b=ease(f/.4),ease((f-.3)/.5)
    q.z=q.z-m.room*.5*sin(pi*min(1,f/.85))
    tip(m,m.bow*a*(1-b),-1)
    ahead[3],ahead[4]=ahead[3]+(m.bowx+.1)*a*(1-b),ahead[4]+(m.bowx-.1)*a*(1-b)
    joint(ROOT,ROOT,0,m.z*.55*b,m.flank*b,0,0,pi*.46*b)
    ahead[1],ahead[2],ahead[3],ahead[4]=ahead[1]-.4*b,ahead[2]-.2*b,ahead[3]+.35*b,ahead[4]+.1*b
    high[1],high[3]=high[1]+.2*b,high[3]+.16*b
    q.neck,q.face,q.side,q.ear=q.neck+.3*a*(1-b)-.35*sin(pi*min(1,f*2.6))+(m.flat+.35)*b,q.face+.4*a,q.side-m.sag*b,.5*a
    q.jaw=.35*sin(pi*min(1,f*1.6))
    q.shut=f>.7 and 1 or 0
    mix[LOW],wave,late=f*1.6,1-f,1.4
  end

  local function build(s,o,m)
    local pale,tone,ends,fire,core=o.tails or o.c,o.tails2 or o.c,o.ends,o.fire,o.core
    m.held,s.fine=.5,true
    m.mouth={B.skull,m.nose,0,m.drop}
    m.tailx,m.tailz=-m.R*.8,m.R*.35
    for i=0,8 do
      local n=TAIL+i*3
      local c=i%2==0 and pale or tone
      bond(s,B.rump,m.tailx,0,m.tailz,n,0,0,0,1,1.85,c)
      bond(s,n,0,0,0,n+1,0,0,0,1.85,2.3,c)
      bond(s,n+1,0,0,0,n+2,0,0,0,2.2,.3,ends)
    end
    for i=0,8 do
      s.node=FLAME+i
      limb(s,0,0,-.4,-.2,0,3.4,1.75,.2,fire,true)
      dot(s,0,0,.5,core,5,3,3)
    end
    for i=0,PUFFS-1 do s.node=MIST+i egg(s,0,0,0,3.5-i%3*.5,3.5-i%3*.5,2.7-i%3*.3,i%2==0 and o.mist or o.mist2,true) end
    -- A sign on the forehead, and lines behind the eyes.
    local hr=m.hr
    s.node=B.skull
    limb(s,hr*.72,0,hr*.62,hr*.2,0,hr*.94,hr*.12,hr*.2,ends)
    for d=-1,1,2 do limb(s,hr*.86,d*hr*.6,hr*.42,hr*.3,d*hr*.74,hr*.62,hr*.13,hr*.05,ends) end
    -- Her eyes show at the size of the game: a light in a dark rim. A sleeper hides this node.
    s.node=25
    for d=-1,1,2 do dot(s,hr*1.02,d*hr*.56,hr*.24,o.rim,3,4,3) dot(s,hr*1.08,d*hr*.56,hr*.28,o.eye,3.8,2,2) end
    -- The soft hair on the chest.
    local R=m.R
    s.node=B.front
    limb(s,R*.95,0,R*.5,R*1.25,0,-R*.75,R*.72,R*.16,o.belly)
    for d=-1,1,2 do limb(s,R*.7,d*R*.45,R*.4,R*.8,d*R*.62,-R*.8,R*.5,R*.12,o.belly) end
  end
  local size={6.1,7.1,8}
  local thick={1.7,2,.6}
  local time={4,5,3,6,4,5,3,6,5}
  local function after(s,p)
    local m=s.m
    local fall,pace,run=p.fall,p.pace*(1-p.fall),min(2,p.run)
    if flat>0 then for l=0,3 do W.flat(m,l,flat,.6) end end
    -- The tails flow back when she runs, and the ways of a movement take the place of the normal one.
    local act=0
    for i=1,WAYS do act=act+mix[i] end
    local flow=pace*min(1,.3+.5*run)*max(0,1-act)
    mix[STREAM]=mix[STREAM]+flow
    mix[REST]=max(0,1-act-flow)
    local bx,by,bz=where(B.rump,m.tailx,0,m.tailz)
    local fx,fy,fz=where(B.rump,m.tailx+1,0,m.tailz)
    fx,fy,fz=fx-bx,fy-by,fz-bz
    local l=1/max(.01,sqrt(fx*fx+fy*fy))
    local cy,sy=fx*l,fy*l
    local pitch=fall>0 and 0 or max(-.6,min(.6,-fz))*.6
    local cp,sp=cos(pitch),sin(pitch)
    local t=TAU*p.time*.25
    local beat=TAU*p.step
    local lit=p.extra or 0
    local quick=s.o.quick or 1
    for i=0,8 do
      local x,y,z=bx,by,bz
      local n=time[i+1]
      -- A way that comes later to the sides of the fan opens the tails one after the other.
      local after4=late*abs(i-4)*.16
      for j=1,3 do
        local dx,dy,dz=0,0,0
        local o=i*9+j*3-2
        for w=1,WAYS do
          local g=mix[w]
          if g>0 then
            if late>0 and w~=REST then g=ease((g*(1+.64*late)-after4)) end
            local v=ways[w]
            dx,dy,dz=dx-v[o]*g,dy+v[o+1]*g,dz+v[o+2]*g
          end
        end
        -- The wave runs from the root to the end of a tail.
        local a,b=t*n+i*1.9-j*1.1,t*4+i*.55-j*1.1
        local g=wave*(.05+.085*j)*(1-.5*flow)
        dy=dy+g*(sin(a)+1.1*sin(b)) dx=dx+g*(.7*cos(a+i)-.8*cos(b)) dz=dz+g*.3*sin(a+1.3+i)
        if flow>0 then
          local b=beat*(run>1.5 and 1 or 2)-j*1.1+i*.5
          dz,dy=dz+flow*(.1+.1*j)*sin(b),dy+flow*.07*j*sin(b+i*1.3)
        end
        if tremble>0 then local b=p.u*TAU*11+i*2.2-j dy,dz=dy+tremble*.1*j*sin(b),dz+tremble*.06*j*cos(b*1.1) end
        if bent~=0 then
          local b=bent*(j-.6)*.5
          local c,e=cos(b),sin(b)
          dx,dy=dx*c-dy*e,dx*e+dy*c
        end
        -- The tails follow a part of the pitch and the turn of the body.
        dx,dz=dx*cp+dz*sp,dz*cp-dx*sp
        dx,dy=dx*cy-dy*sy,dx*sy+dy*cy
        local l=size[j]*long*small*quick/max(.05,sqrt(dx*dx+dy*dy+dz*dz))
        dx,dy,dz=dx*l,dy*l,dz*l
        -- On the ground a tail keeps its length.
        local low=thick[j]*small+(j==3 and 0 or (i%3)*.35)
        if z+dz<low then
          local e,r=low-z,size[j]*long*small*quick
          local h=sqrt(dx*dx+dy*dy)
          h=h>.05 and sqrt(max(0,r*r-e*e))/h or 1
          dx,dy,dz=dx*h,dy*h,e
        end
        x,y,z=x+dx,y+dy,z+dz
        put(TAIL+i*3+j-1,x,y,z)
      end
      -- The light at the tip.
      local g=0
      if i<lit then
        g=(1+.16*sin(t*8+i*2.4))*(1-min(1,max(0,fall*2.4-.2-i*.1)))
        if small<1 then g=g*small end
        if fired>=0 then
          -- Each ball leaves its tip a moment after the last one, and new lights grow at the end.
          local at=(p.at or 1)<1 and p.at or .45
          local v=(fired-at+.03-.2*i/max(1,lit))/.16
          if v>1 then g=g*ease((fired-.86)/.12)
          elseif v>0 then
            local r=v*v*34+v*8
            x,y,z=x+r*cy,y+r*sy,max(3,z-r*.22)
            g=g*(1.35-.85*max(0,v*2-1))
          else g=g*(1+.45*mix[HIGH]) end
        end
      end
      -- A light goes out before it is smaller than its core.
      if g<.45 then g=0 end
      Z[FLAME+i]=g
      if g>0 then spot(FLAME+i,GROUND,x,y,z+.6) end
    end
    if mist>0 then
      for i=0,PUFFS-1 do
        -- The ring becomes a cloud as high as a person.
        local v,g=i/PUFFS,(1-small)/.78
        local a=v*TAU*2+p.u*TAU*1.5
        local r=(12-6*g)*(.75+.25*mist)
        spot(MIST+i,GROUND,cos(a)*r,sin(a)*r,2.5+g*(v*18+2.8)+1.2*sin(a*2+i))
        Z[MIST+i]=mist*(1+.7*g)
      end
    else for i=0,PUFFS-1 do Z[MIST+i]=0 end end
    if small<1 then Rig.k=Rig.k*small end
  end
  local function before(s,p) clear() end
  local plan=W.plan{build=build,before=before,after=after,acts=acts,die=die,falls=1.5,
    names={'flinch','roar','heavy','fan','cast','leap','change','cry','bow','sit','sleep','sweep','preen','look','shake','sniff'}}
  M.fox=plan
end

function F.cast(add)
  local function with(o,q) local t={} for k,v in pairs(o) do t[k]=v end for k,v in pairs(q) do t[k]=v end return t end
  local idle={{'look',2.6},{'preen',3},{'sniff',2.6},{'shake',1},{'sit',4.6}}
  local white={kind='wolf',k=1.42,hind=1.12,front=1.06,c=0xf4eee4,belly=0xffffff,len=6.9,girth=2.6,leg=7.4,lr=.74,legs=0x7a3e24,sock=0x33201f,haunch=0xf0e6d8,
    head=2.35,snout=2.05,neck=3.1,neckz=3.6,nr=1.6,snoot={.46,.26},ear=1.6,earc=0xc4682c,inner=0x4a2422,face=0xf6f0e6,muzzle=0xffffff,bridge=0xd07a38,
    cheek=0xffffff,fur=.5,eye=0xffb52e,tail='none',strike='bite',heavy='pull',idle=idle,
    tails=0xfaf4ea,tails2=0xeee0cc,ends=0xc25f26,rim=0x4a1c14,fire=0xffa02c,core=0xfff6d0,mist=0xbdb4d6,mist2=0xa598c8}
  add('fox_nine','fox',white,150,120)
  add('fox_nine_dark','fox',with(white,{c=0x3a3550,belly=0x4e476a,legs=0x26213a,sock=0x1c182a,haunch=0x353049,earc=0x322d46,inner=0x9a5ae0,face=0x3c3752,muzzle=0x4a4466,
    bridge=0x7a48c0,cheek=0x4e476a,crest=0x2a2540,eye=0xffd0ff,tails=0x443e5c,tails2=0x36314a,ends=0x8e4ad8,rim=0x1a1428,fire=0xb45aff,core=0xf6e4ff,mist=0x8a6cc0,mist2=0x6a4ea6}),150,120)
end
function F.motion(T) T.clocks.fox=.7 end
return F
