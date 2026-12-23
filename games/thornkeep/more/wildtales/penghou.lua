-- The penghou: a black dog from the inside of a very old tree. It has no tail, bark and twigs grow on its back, and its pale flat
-- face is the face of an old man. A cut end with rings takes the place of the tail, so it looks like a log when it lies still.
local P={}
local sin,cos,pi,max,min,abs=math.sin,math.cos,math.pi,math.max,math.min,math.abs
local TAU=2*pi

function P.models(M,kit)
  local W=require('more.wildtales.body').open(M,kit)
  local Rig,ROOT=kit.Rig,kit.ROOT
  local bond,limb,ball,egg,dot=Rig.bond,Rig.limb,Rig.ball,Rig.egg,Rig.dot
  local joint,spot,stretch,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.Z
  local T,B=M.beast.tools,M.beast.nodes
  local q,ahead,wide,high,fold,ease,swell,tip,lift,step,parts,own=T.q,T.ahead,T.wide,T.high,T.fold,T.ease,T.swell,T.tip,T.lift,T.step,T.parts,T.acts
  local where,GROUND=W.where,W.GROUND
  -- TWIG holds three twigs with leaves. DROP are the leaves that fall, CHIP the pieces of the trunk of a burst, and GIFT the gift.
  local EAR,TWIG,DROP,CHIP,GIFT,BEARD=26,29,32,40,49,50
  local TWIGS,DROPS,CHIPS=3,7,7

  -- What the pose tells the loose parts: how far the leaves have fallen, the pieces of a trunk, the place of the gift, the paws that
  -- lie flat, and a shake of the twigs.
  local leaves,chips,gift,flat,shiver=0,-1,0,0,0
  local function before() leaves,chips,gift,flat,shiver=0,-1,0,0,0 end
  -- The head hangs low between high shoulders, and the body creaks from side to side in the walk.
  local function stance(m,k,gait,p)
    q.neck,q.face=q.neck+.24*k,q.face-.04*k
    q.z=q.z-m.leg4*.04*k
    q.roll=q.roll+.07*sin(TAU*p.step)*gait*k
    q.tilt=q.tilt-.05*sin(TAU*p.step)*gait*k
  end

  local acts={}
  function acts.roar(m,k,u)
    own.roar(m,k,u)
    leaves,shiver=u,k*swell(u,.16,.82)
  end
  function acts.flinch(m,k,u) own.flinch(m,k,u) leaves,shiver=.1+.5*u,k end
  function acts.shake(m,k,u) own.shake(m,k,u) leaves,shiver=u,k end
  -- It rises on its hind legs like a man and falls on its prey with both paws.
  function acts.heavy(m,k,u,w,h,f)
    w,h,f=parts(u,w,h,f)
    T.heavy.rise(m,w*k,h*k,f*k,u)
    leaves,shiver=max(0,u-.4),h*k
  end
  -- A long bite. The jaws close, and the head pulls to both sides.
  function acts.bite(m,k,u,w,h,f)
    w,h,f=parts(u,w,h,f)
    T.blows.bite(m,w*k,h*k,f*k)
    -- It draws back with a wide mouth, and then its whole body follows the head.
    local v,g=w*k,h*k
    q.x,q.z=q.x+m.L*(.2*g-.16*v),q.z-m.leg4*(.14*v+.06*g)
    q.neck,q.face,q.long=q.neck-.22*v+.12*g,q.face-.12*v,q.long-.14*v+.3*g
    q.jaw=max(q.jaw,.95*v)
    step(1,2,.12*v-.16*g) step(3,4,.05*v+.2*g,.08*g)
    local a=k*ease(f*4)*f
    local s=sin(u*TAU*8)
    q.x,q.z=q.x-m.L*.1*a,q.z-m.leg4*.1*a
    q.side,q.tilt,q.yaw=q.side+.6*s*a,q.tilt+.4*s*a,q.yaw-.1*s*a
    q.neck,q.jaw=q.neck+.2*a,max(q.jaw,.16*a)
    shiver=a
  end
  -- The body breaks out of a trunk. The pieces of the trunk stand around it, and then they fly away.
  function acts.burst(m,k,u)
    local a,b=k*(1-ease((u-.1)/.08)),k*swell(max(0,min(1,(u-.12)/.42)),.2,.62)
    local c=k*ease((u-.5)/.08)*(1-ease((u-.66)/.3))
    tip(m,-1.25*a-.36*b+.16*c,-1)
    q.x=q.x+m.L*(-.5*a+.35*b+.12*c)
    q.z=q.z+m.leg4*(-.1*a+1.05*b*sin(pi*max(0,min(1,(u-.12)/.42)))-.4*c)
    q.neck,q.face=q.neck+1.1*a-.1*b+.2*c,q.face+.4*a-.2*b+.12*c
    q.jaw,q.ear,q.curl=max(.95*b,.5*c),max(a,b,c),1.1*a-.6*b
    local l=max(a,b)
    lift(3,l,.3*a+.72*b,-.42*a-.34*b) lift(4,l,.2*a+.66*b,-.5*a-.46*b)
    lift(1,b,-.72,-.5) lift(2,b,-.6,-.62)
    fold[1],fold[2]=fold[1]+.4*a,fold[2]+.4*a
    step(3,4,.2*c,.1*c)
    chips,leaves,shiver=u,max(0,(u-.1)*1.1),max(b,c)
  end
  function acts.leap(m,k,u,w,h,f,air)
    own.pounce(m,k,u,w,h,f,air)
    leaves,shiver=max(0,u-.35)*1.4,f*k
  end
  -- It lays its gift on the ground, steps back and bows its head.
  function acts.gift(m,k,u)
    local a=k*swell(min(1,u/.5),.4,.75)
    local b,c=k*swell(max(0,min(1,(u-.42)/.58)),.3,.72),k*swell(max(0,min(1,(u-.62)/.34)),.35,.6)
    tip(m,m.gp*a+.05*c,-1)
    q.long,q.neck,q.face=q.long+(m.gl-1)*a,q.neck+m.gn*a+.3*c,q.face+m.gf*a+.3*c
    q.jaw=.32*swell(max(0,min(1,(u-.12)/.3)),.3,.6)*k
    step(3,4,-.24*a,.06*a)
    -- Two steps, and one leg moves after the other.
    q.x=q.x-m.L*.62*b
    local v=max(0,min(1,(u-.42)/.2))
    for l=1,4 do
      local g=ease((v*1.8-(l%2==0 and 0 or .8)))
      ahead[l]=ahead[l]-m.L*.62/m.leg4*g*b
      high[l]=high[l]+.3*sin(pi*g)*k
    end
    q.ear=.3*c
    gift=k*ease((u-.04)/.08)
  end
  -- It lies like an old stump. The face is below the body, and only the twigs show that something lives.
  function acts.root(m,k)
    k=ease(k)
    T.rest(m,k,0)
    q.z=q.z-m.R*.3*k
    q.neck,q.face,q.long=q.neck+.6*k,q.face+2.05*k,q.long-.95*k
    q.ear,q.sink=.6*k,.6*k
    q.shut,flat=k,k
  end
  function acts.sit(m,k,u)
    own.sit(m,k,u)
    q.neck,q.face=q.neck+.12*k,q.face+.06*k
  end
  function acts.howl(m,k,u) own.howl(m,k,u) shiver=.6*k*swell(u,.24,.84) end
  -- It falls to the side like a tree, stiff and with straight legs.
  local function die(m,_,f)
    local a=min(1,f/.62)
    local b=a*a*a
    -- The log jumps one time when it meets the ground.
    local c=f>.62 and sin(pi*min(1,(f-.62)/.2))*.1 or 0
    joint(ROOT,ROOT,0,m.z*.8*b,m.flank*b+m.R*c,0,-.06*sin(pi*a),pi*.5*b-c)
    q.neck,q.face,q.jaw=q.neck+.24*(1-b)-.12*b,q.face-.1*b,.5*sin(pi*min(1,f*1.4))+.2*b
    q.side,q.turn=q.side-.1*b,q.turn+.06*b
    for l=1,4 do wide[l]=wide[l]+(l%2==0 and -.12 or .1)*b end
    step(1,2,-.16*b) step(3,4,.18*b)
    q.shut=f>.5 and 1 or 0
    leaves,shiver=max(0,f-.55)*1.6,c*8
  end

  local function build(s,o,m)
    local R,L,hr=m.R,m.L,m.hr
    m.held,m.mouth=.5,{B.skull,m.nose,0,m.drop}
    -- Plates of bark cover the back from the croup to the chest. Each row has two plates, and the gap between them moves.
    for i=-2,2 do
      local a=i*.66
      local sa,ca=sin(a),cos(a)
      local r1,r2,gap=R*1.02,R*1.1,L*(i%2==0 and .1 or -.12)
      s.node=B.rump limb(s,-R*(.78-.1*abs(i)),r1*.92*sa,r1*ca,L*.5+gap,r1*.96*sa,r1*ca,R*.27,R*.33,i%2==0 and o.bark or o.bark2)
      s.node=B.front limb(s,-L*.46+gap,r2*.96*sa,r2*1.02*ca-R*.1,R*(.62-.16*abs(i)),r2*.9*sa,r2*1.08*ca-R*.12,R*.34,R*.2,i%2==0 and o.bark2 or o.bark)
    end
    -- The cut end with its rings.
    s.node=B.rump
    egg(s,-R*1.02,0,0,R*.2,R*.74,R*.8,o.wood) egg(s,-R*1.1,0,0,R*.18,R*.5,R*.54,o.ring) egg(s,-R*1.18,0,0,R*.16,R*.28,R*.3,o.wood)
    -- Moss around the neck.
    s.node=B.neck
    for i=-2,2 do
      local a=i*.95
      ball(s,-.4+abs(i)*.24,sin(a)*R*.66,cos(a)*R*.66+.2,R*(.42-.03*abs(i)),i%2==0 and o.moss or o.moss2)
    end
    for i=0,2 do bond(s,B.neck,.6,(i-1)*R*.42,-R*.5,BEARD+i,0,0,0,R*.26,R*.08,i==1 and o.moss2 or o.moss) end
    -- The face: a pale mask, brows over deep eyes, a long nose, and a thin beard.
    s.node=B.skull
    egg(s,hr*.62,0,-hr*.02,hr*.5,hr*.8,hr*.98,o.mask)
    for d=-1,1,2 do
      egg(s,hr*.98,d*hr*.38,hr*.2,hr*.16,hr*.24,hr*.2,0x2a1d1c)
      limb(s,hr*1.06,d*hr*.12,hr*.42,hr*.86,d*hr*.78,hr*.56,hr*.15,hr*.1,o.brow)
      dot(s,hr*1.14,d*hr*.36,hr*.16,o.eye,1.6,2,2)
    end
    limb(s,hr*1.02,0,hr*.24,hr*1.3,0,-hr*.22,hr*.12,hr*.2,o.nose2)
    s.node=B.jaw
    for i=-1,1 do limb(s,hr*.52,i*hr*.3,-hr*.42,hr*.44,i*hr*.34,-hr*(1.3-.3*abs(i)),hr*.2,hr*.05,o.brow) end
    -- Three twigs with leaves.
    local place={{B.front,-R*.1,R*.36,R*1.05,-.1,.34},{B.front,-R*.9,-R*.4,R*.98,-.35,-.42},{B.rump,R*.1,R*.12,R*.98,-.5,.16}}
    m.twig=place
    for i=0,TWIGS-1 do
      s.node=TWIG+i
      local d=i%2==0 and 1 or -1
      limb(s,0,0,-.4,-.3,0,5.4-i*.6,.6,.36,o.bark2) limb(s,-.1,0,2,.7,d*2.5,4.4,.42,.28,o.bark2)
      -- A leaf is broad at its twig and ends in a point.
      for j,l in ipairs{{-.5,-d*.2,5.9-i*.6,-1.5,-d*.9,8.1-i*.6},{-.6,-d*.7,4.1,-1.9,-d*2.7,5.3},{.9,d*2.8,4.8,1.6,d*4.1,6.7},{1,d*1.5,3.8,2.7,d*1.4,5}} do
        limb(s,l[1],l[2],l[3],l[4],l[5],l[6],.92,.24,j==1 and i==1 and o.leaf3 or j%2==0 and o.leaf2 or o.leaf) end
    end
    for i=0,DROPS-1 do s.node=DROP+i limb(s,-.4,0,0,1.3,0,.1,.85,.2,i%3==0 and o.leaf3 or i%3==1 and o.leaf2 or o.leaf) end
    -- A piece of the trunk has two strips of bark, the pale wood on the inner side, and a splinter at the end that broke.
    for i=0,CHIPS-1 do
      s.node=CHIP+i
      local a,b,d=5+i%3*1.4,5.2+i%2*1.8,i%2==0 and 1 or -1
      limb(s,.5,-1.5*d,-a,.4,-1.1*d,b,1.75,.6,i%2==0 and o.bark or o.bark2) limb(s,.4,1.4*d,-a+1.2,.4,1.2*d,b-2.4,1.65,.7,i%2==0 and o.bark2 or o.bark)
      limb(s,-.7,0,-a+.6,-.6,-.2*d,b-1.6,1.7,.7,o.wood) limb(s,-.3,.4*d,b-4,0,1.2*d,b+.6,.9,.16,o.wood)
    end
    s.node=GIFT
    egg(s,0,0,1.5,1.5,1.3,1.6,o.gift,true) limb(s,0,0,2.7,-.2,0,3.3,.8,.5,o.bark)
  end
  local function after(s,p)
    local m=s.m
    local t=TAU*p.time
    if flat>0 then
      -- The legs lie flat, and then it pulls its paws under the bark. Only the trunk stays in sight.
      local g=1-ease((flat-.5)/.45)
      for l=0,3 do
        W.flat(m,l,flat,l<2 and -.6 or .5)
        if g<1 then
          local a,b=where(B.upper+l,0,0,0)
          for n=B.lower+l,B.paw+l,B.paw-B.lower do
            local x,y,z=where(n,0,0,0)
            W.put(n,a+(x-a)*g,b+(y-b)*g,z) Z[n]=g>.3 and g or 0
          end
        end
      end
    end
    local gait=p.pace*(1-p.fall)
    local sway=.05*sin(t*.5)*(1-gait)+.1*sin(TAU*p.step*2)*gait
    if shiver>0 then sway=sway+.22*shiver*sin(p.u*TAU*10) end
    -- The ears hang down beside the face.
    for i=0,1 do
      local d=1-2*i
      joint(EAR+i,B.skull,-m.hr*.12,d*m.hr*.74,m.hr*.5,d*.15,.12-.5*q.ear+.3*sway,-d*(2.75-.5*q.ear+sway))
    end
    for i,c in ipairs(m.twig) do joint(TWIG+i-1,c[1],c[2],c[3],c[4],0,c[5]*(1+.5*gait)+sway*(i==2 and -.8 or 1),-c[6]*(1-(i==2 and 1.9 or 0)*p.fall)+.5*sway) end
    -- The moss hangs down from the neck and swings.
    local x,y,z=where(B.neck,.6,0,-m.R*.5)
    for i=0,2 do
      local a,b,c=where(B.neck,.6,(i-1)*m.R*.46,-m.R*.5)
      W.put(BEARD+i,a-.5*gait+sway*3,b+.4*sin(t*.5+i),max(.6,c-m.R*(.62+.14*(i%2))))
    end
    -- A leaf swings from side to side while it falls, and then it lies on the ground.
    local top=m.z+m.R*1.6
    for i=0,DROPS-1 do
      local v=(leaves*1.5-i*.07)/.85
      if leaves<=0 or v<=0 or p.act and p.k<=0 then Z[DROP+i]=0
      else
        v=min(1,v)
        local a,r=i*2.4,m.L*(.35+.09*i)
        local h=max(.5,top*(1-v*v)+2*sin(pi*v))
        local w=sin(v*9+i*2)*(1-v)
        joint(DROP+i,GROUND,cos(a)*r*(.5+.9*v)+w*1.6,sin(a)*r*(.5+.9*v)+w*1.2,h,a+v*3,.7*w,.9*w)
        Z[DROP+i]=min(1,v*8,p.fall>0 and 1 or max(0,(1-(p.act and p.u or 0))*9))*(p.fall>0 and 1 or min(1,p.k*4))
      end
    end
    -- The pieces stand around the body as a trunk. They fly away in arcs, turn in the air and come to rest.
    for i=0,CHIPS-1 do
      if chips<0 then Z[CHIP+i]=0
      else
        local v=max(0,min(1,(chips-.1)/.45))
        local a=(i+.5)/CHIPS*TAU
        local r=m.R*1.45+v*(12+i%3*4)
        local h=max(.8,5.8+(18+i%4*6)*v*(1-v)*1.7-5*v)
        -- A piece turns one time and a quarter, so it lies flat at the end.
        joint(CHIP+i,GROUND,-m.L*.3+cos(a)*r,sin(a)*r,h,a+v*(i%3-1),(i%2==0 and 1 or -1)*v*pi*(i%3==0 and 1.5 or 2.5),0)
        local g=min(1,p.k*3)*(1-ease((chips-.8)/.18))
        stretch(CHIP+i,g,g,g) Z[CHIP+i]=g>.06 and g or 0
      end
    end
    Z[GIFT]=0
    if gift>0 then
      -- The gift hangs in the mouth until the head is down.
      local a,_,c=where(B.jaw,m.nose*.8,0,m.drop-.4)
      local v=ease((p.u-.2)/.05)
      local gx=m.L*.7+m.nx+m.nose*.7
      spot(GIFT,GROUND,a+(gx-a)*v,0,max(0,(c-2)*(1-v)))
      Z[GIFT]=gift>.4 and 1 or 0
    end
  end
  M.penghou=W.plan{build=build,before=before,after=after,stance=stance,acts=acts,die=die,falls=1.1,joins={burst='root'},
    names={'flinch','roar','heavy','burst','leap','bite','shake','gift','root','sit','howl','look','sniff','scratch','sweep'}}
end

function P.cast(add)
  add('penghou','penghou',{kind='wolf',k=1.3,c=0x3b3338,belly=0x4c4145,len=7.8,girth=3.5,leg=6.8,lr=1.2,legs=0x352d31,sock=0x55443a,claws=0xb9a88c,
    head=3.1,snout=1.12,snoot={.5,.42},muzzle=0xd9c6a2,jawc=0xc9b28c,neck=3.2,neckz=2.5,ears='flop',ear=1.15,earc=0x2e272b,tail='none',strike='bite',heavy='rise',
    idle={{'look',2.8},{'sniff',2.8},{'shake',1.3},{'scratch',1.6},{'sit',4.6}},
    bark=0x5c493c,bark2=0x786049,wood=0xd2a86e,ring=0x9a6a40,moss=0x7f9c3a,moss2=0x5d7a2c,mask=0xe4d3b0,brow=0xf4efe2,nose2=0xcfb48a,eye=0xffe9a0,
    leaf=0x8cb43c,leaf2=0x5f8f36,leaf3=0xb89a34,gift=0xffc24a},100,80)
end
function P.motion(T) T.clocks.penghou=.36 end
return P
