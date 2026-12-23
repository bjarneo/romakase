-- The stiff dead. He moves in hops with closed legs, his arms point forward, and his body never bends.
-- The whole body is one board that turns around the heels. Only the knees, the arms, the head and the cloth move on it.
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
return function(M,kit,H)
  local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
  local limb,egg,ball,dot,bond,tri,quad=Rig.limb,Rig.egg,Rig.ball,Rig.dot,Rig.bond,Rig.tri,Rig.quad
  local joint,spot,N,Z=Rig.joint,Rig.spot,Rig.N,Rig.Z
  local ease,bump,mix,ring,swing,tone,chance,point,reach=H.ease,H.bump,H.mix,H.ring,H.swing,H.tone,H.chance,H.point,H.reach
  local ink,bone=0x1a1026,0xf1e6c8
  -- Nodes. The left part of a pair comes first. BOARD stands on the heels, and TRUNK is the body above the knees.
  local BOARD,TRUNK,HEAD,JAW,EYES,HAT=1,2,3,4,5,6
  local ARM,FORE,HAND,DRAPE,BRAID,KNEE,FOOT,PUFF,BEARD,PLUME=8,10,12,14,18,22,24,28,34,37
  -- The coat is a net of points: the belt, the knees, the hem and the worn ends below it.
  local COLS=8
  local BELT,SKIRT,HEM,TIP=40,48,56,64
  local HIP,LEG,UPPER,LOWER=15.4,6.75,6.3,6
  -- The steps: the cycle of a walk and of a run, and the speeds for them. One cycle has two hops.
  local WALK,RUN=42,74
  local TREAD=22

  -- The options of a look: c the coat, trim its border, cuff the ends of the sleeves, skin the face, hand, nail, eye, hat and band
  -- the cap, hair, boot, badge the two colours of the cloth on the chest, beard, plume a feather on the cap, and k the size.
  local function build(s,o)
    local m=s.m
    local c,trim,skin,hand,nail=o.c,o.trim or 0xb09a5c,o.skin or 0x625f48,o.hand or o.skin or 0x7c795e,o.nail or 0xe6dfc0
    local strip,cuff,hat,hair,boot=o.strip or tone(trim,.6),o.cuff or 0xcfc8ae,o.hat or 0x23202c,o.hair or 0x241f2a,o.boot or 0x1f1c28
    m.size,m.tread,m.leg=o.k or 1,TREAD,RUN/13.6/1.26
    m.stride,m.first,m.falls,m.held={WALK,RUN,20,100,3},.17,1.5,.6
    m.mouth={HEAD,3,0,-1.6}
    m.ca,m.sa,m.tip={},{},{}
    for j=0,COLS-1 do local a=(j+.5)*TAU/COLS m.ca[j],m.sa[j],m.tip[j]=cos(a),sin(a),1.4+3.6*chance(j,o.seed or 6) end
    -- The coat. Each second fold is darker, and the worn ends hang from the hem.
    for r=0,1 do for j=0,COLS-1 do
      local a,b=BELT+r*8+j,BELT+r*8+(j+1)%COLS
      -- A long strip of the border cloth lies on the front, where the coat closes.
      quad(s,{0,0,0,a},{0,0,0,b},{0,0,0,b+8},{0,0,0,a+8},j==COLS-1 and tone(strip,1-.12*r) or tone(c,(j%2==0 and 1.04 or .84)-.08*r))
    end end
    for j=0,COLS-1 do tri(s,{0,0,0,HEM+j},{0,0,0,HEM+(j+1)%COLS},{0,0,0,TIP+j},tone(trim,j%2==0 and 1 or .78)) end
    -- The upper body: the chest, the shoulders, a collar, and an old cloth with a border on the chest.
    s.node=TRUNK
    egg(s,-.2,0,6.2,4,5.2,6.6,c)
    limb(s,-.3,-3.8,9.9,-.3,3.8,9.9,2.6,2.6,c)
    limb(s,.2,0,11.4,.5,0,12.9,2.3,1.9,trim)
    local badge=o.badge or {trim,0x7c2f34}
    quad(s,{3.6,2.5,9.4},{3.6,-2.5,9.4},{4.2,-2.5,4.4},{4.2,2.5,4.4},badge[1],1.2)
    tri(s,{3.9,-1.6,8.4},{3.9,1.6,8.4},{4.3,0,4.9},badge[2],1.7)
    -- The head: a dry skull with deep eyes.
    bond(s,TRUNK,.2,0,12,HEAD,-.2,0,-1.6,1.7,1.6,skin)
    s.node=HEAD
    egg(s,.1,0,.2,3.8,3.5,3.9,skin)
    limb(s,3.1,-1.6,1.5,3.1,1.6,1.5,1,1,skin)
    egg(s,2.3,0,-2.1,1.6,1.9,1.2,ink)
    limb(s,3.5,-1.1,-1.6,3.5,1.1,-1.6,.5,.5,bone)
    for d=-1,1,2 do dot(s,3.4,d*1.6,.35,ink,2,3,3) end
    s.node=JAW
    egg(s,1.7,0,-.6,2.1,2.1,1.3,tone(skin,.9))
    s.node=EYES
    for d=-1,1,2 do dot(s,3.5,d*1.6,.25,o.eye or 0xe8ffa0,3,2,2) end
    -- The cap: a flat round cap with a band, and a red knob that shows from each side.
    s.node=HAT
    egg(s,.1,0,-.1,4.5,4.3,1.3,o.band or hat)
    egg(s,0,0,1.2,4.4,4.2,1.35,hat)
    ball(s,0,0,3.3,1.55,0xff4a3a,true)
    if o.plume then
      -- The feather gets wide at its end, and a bright eye shows there.
      s.node=PLUME
      limb(s,0,0,0,-3.8,0,-.2,.5,.7,tone(o.plume,.8))
      egg(s,-6.8,0,-.4,3.6,1.1,1.9,o.plume) egg(s,-7.8,0,-.5,1.7,1.35,1.1,0xf0c850)
    end
    -- The braid hangs behind the back.
    bond(s,HEAD,-2.9,0,-1.6,BRAID,0,0,0,1.05,.95,hair)
    bond(s,BRAID,0,0,0,BRAID+1,0,0,0,.95,.85,tone(hair,.86))
    bond(s,BRAID+1,0,0,0,BRAID+2,0,0,0,.9,.3,hair)
    if o.beard then
      for d=-1,1,2 do bond(s,HEAD,2.6,d*1,-2.2,BEARD+(d>0 and 0 or 1),0,0,0,.6,.15,o.beard) end
      bond(s,JAW,2,0,-1.2,BEARD+2,0,0,0,1.1,.2,o.beard)
    end
    -- The legs and the boots with pale soles. The coat hides the thighs.
    for i=0,1 do
      local d=1-2*i
      bond(s,KNEE+i,0,0,0,FOOT+i,0,0,.8,1.8,1.4,o.legs or 0x2a2836)
      s.node=FOOT+i
      egg(s,1,0,0,2.9,1.45,1.35,boot) egg(s,1,0,-1,3,1.5,.6,o.sole or 0xd8d2c0)
      -- The arms with wide sleeves.
      s.node=ARM+i limb(s,0,0,0,6.3,0,0,2.3,2.4,c)
      s.node=FORE+i limb(s,0,0,0,5.4,0,-.2,2.4,2.9,tone(c,1.06))
      -- The sleeve hangs from the wrist as a round bag, so its outline stays when he looks at the viewer.
      tri(s,{.2,0,-.8,FORE+i},{6,0,-1.2,FORE+i},{0,0,0,DRAPE+i},tone(c,.86))
      bond(s,FORE+i,5,0,-1.2,DRAPE+i,0,0,0,2,1.1,tone(c,.92))
      egg(s,5.9,0,-.4,.75,3,3.2,cuff)
      s.node=HAND+i
      egg(s,1.2,0,0,1.8,1.5,.95,hand)
      for k=0,2 do local y=(k-1)*1.05 limb(s,2.1,y*.9,0,6.4-abs(k-1)*.8,y*1.5,-1.2,.6,.14,nail) end
    end
    -- The breath of a victim.
    for i=0,3 do s.node=PUFF+i ball(s,0,0,0,1.6,i%2==0 and 0xdff6ff or 0xa8dcf4,true) end
  end

  -- Key poses --------------------------------------------------------------------
  -- The board: its place, its turn, and the knees. The angles of an arm: up, outward, and 1 for a straight arm.
  local pose,to,rest=H.poses{x=0,z=0,yaw=0,pitch=0,roll=0,low=0,tip=0,hy=0,hp=.05,ht=0,jaw=.1,light=1,le=-.04,ls=-.07,lc=1,re=-.04,rs=-.07,rc=1,
    wrist=.5,flare=0,lift=0,trail=0,hat=0,breath=0,sink=0}
  local K={
    -- The light blow: he leans back, and both hands stab.
    draw=pose{x=-1,pitch=-.16,le=.42,re=.5,lc=.8,rc=.78,hp=-.1,jaw=.5,wrist=.1},
    stab=pose{x=3.4,pitch=.15,le=.02,re=.02,hp=.05,jaw=.9,wrist=.05,flare=.35,lift=.55},
    -- The heavy blow: both stiff arms go up and fall.
    high=pose{z=.9,tip=.4,pitch=-.15,le=1.5,re=1.5,ls=.05,rs=.05,hp=-.28,jaw=.5,wrist=-.25,lift=.1},
    slam=pose{x=2.4,low=3.8,pitch=.24,le=-.68,re=-.68,hp=.1,jaw=1,wrist=.1,flare=1,lift=1,hat=.6},
    -- The sweep: the whole body turns on its heels.
    aside=pose{yaw=-1.05,roll=.06,le=.1,re=.1,ls=-.2,rs=.12,hy=.85,jaw=.4,wrist=.2},
    across=pose{yaw=1,roll=-.08,low=1,le=-.02,re=-.02,ls=.12,rs=-.2,hy=-.55,jaw=1,wrist=.05,flare=.7,lift=.9},
    -- The grab: the arms open, and close around the hero.
    open=pose{x=-1,pitch=-.12,low=1.4,le=.16,re=.16,ls=.95,rs=.95,hp=-.12,jaw=.7,wrist=-.1},
    shut=pose{x=4.6,pitch=.1,low=1,le=.04,re=.04,ls=-.3,rs=-.3,lc=.9,rc=.9,jaw=1,wrist=.25,flare=.4,lift=.5},
    hold=pose{x=1.6,pitch=.07,low=.6,le=.1,re=.1,ls=-.3,rs=-.3,lc=.74,rc=.74,hp=.16,jaw=.9,wrist=.3},
    wide=pose{pitch=-.13,le=.8,re=.8,ls=.55,rs=.55,hp=-.36,jaw=1.35,wrist=-.35,flare=.4,lift=.45},
    hurt=pose{pitch=-.36,le=.6,re=.3,ls=.25,rs=.4,hp=-.25,hy=.4,ht=.2,jaw=.7,wrist=-.1,flare=.35,lift=.7,hat=.7},
    -- The sleeves hide the face.
    shy=pose{yaw=1.2,pitch=-.08,low=2.8,le=.98,re=.82,ls=-.8,rs=-.7,lc=.66,rc=.72,hy=.35,hp=.4,jaw=.3,wrist=.2},
    down=pose{low=7.6,pitch=.08,le=-.26,re=-.26,hp=-.12,jaw=.3,wrist=.2,flare=.15},
    fly=pose{tip=.75,pitch=.12,le=.24,re=.24,hp=-.1,jaw=.9,wrist=-.2,flare=-.2,trail=1},
    land=pose{low=5.6,pitch=.1,le=-.3,re=-.3,hp=.2,jaw=.7,wrist=.6,flare=1.1,lift=1,hat=1},
    -- He lies on his back with crossed arms.
    lie=pose{pitch=-pi/2,z=4.5,tip=.35,le=-.16,ls=-1,lc=.64,re=.08,rs=-1,rc=.7,hp=0,jaw=0,light=0,wrist=-.95,sink=1},
    limp=pose{le=-1.12,re=-1.18,ls=.06,rs=.06,hp=.5,ht=.18,jaw=.5,light=0,wrist=.1}
  }

  -- One hop. v goes from the landing at 0 over the ground until duty, and through the air until 1. deep is the crouch, high the jump.
  local function hop(q,v,duty,high,deep,w)
    if v<duty then
      local g=v/duty
      local shock,bow=ease(0,.1,g)*(1-ease(.14,.42,g)),ease(.4,.8,g)*(1-ease(.88,1,g))
      q.low=q.low+w*(3.4*shock+deep*bow)
      q.pitch=q.pitch+w*(.05*shock+.07*bow+.09*ease(.88,1,g))
      q.flare,q.lift=q.flare+w*(1-ease(.05,.55,g)+.2*bow),q.lift+w*(1-ease(.12,.6,g))
      local arms=w*(-.2*shock+.1*bump(.2,.35,.4,.55,g)-.16*bow)
      q.le,q.re=q.le+arms,q.re+arms
      q.hp,q.hat=q.hp+w*(.18*shock-.1*bow),q.hat+w*(1-ease(0,.25,g))
      q.wrist=q.wrist+w*.3*shock
    else
      local h=(v-duty)/(1-duty)
      q.z=q.z+w*4*high*h*(1-h)
      q.tip=q.tip+w*.75*bump(0,.12,.75,1,h)
      q.pitch=q.pitch+w*(.09-.09*ease(.2,.9,h))
      q.flare,q.lift=q.flare+w*(ease(.45,1,h)-.35*bump(0,.2,.4,.7,h)),q.lift+w*ease(.5,1,h)
      local arms=w*(-.1*bump(0,.2,.3,.6,h)+.16*bump(.4,.7,.85,1,h))
      q.le,q.re=q.le+arms,q.re+arms
      q.trail,q.hat=q.trail+w*(.6*bump(0,.2,.5,.9,h)),q.hat+w*ease(.6,1,h)
    end
  end

  -- The movements. k is the weight of the movement and u its progress.
  local moves={}
  function moves.heavy(q,k,u,p)
    local w,h,f=swing(p)
    to(q,K.high,k*w) to(q,K.slam,k*min(1,h+f*.9))
    -- The arms tremble at the top.
    local a=.05*sin(TAU*9*u)*w*w*k
    q.le,q.re=q.le+a,q.re-a
  end
  function moves.sweep(q,k,u,p)
    local w,h,f=swing(p)
    to(q,K.aside,k*w) to(q,K.across,k*min(1,h+f*.95))
    q.z=q.z+k*2.2*4*f*(1-f)
  end
  function moves.grab(q,k,u,p)
    local w,h,f=swing(p)
    to(q,K.open,k*w) to(q,K.shut,k*h) to(q,K.hold,k*f)
  end
  function moves.drain(q,k,u,p)
    -- He pulls the breath of the hero into his mouth. His body rocks with each draught. When he moves, he still hops.
    local z,low,tip,flare,lift=q.z,q.low,q.tip,q.flare,q.lift
    to(q,K.hold,k)
    q.z,q.low,q.tip,q.flare,q.lift=q.z+z*k,q.low+low*k,q.tip+tip*k,q.flare+flare*k,q.lift+lift*k
    local a=sin(TAU*p.time*.5)*k
    q.pitch,q.hp,q.jaw=q.pitch-.05*a,q.hp-.12*a,q.jaw+.25*a
    q.le,q.re,q.lc,q.rc=q.le+.03*a,q.re-.03*a,q.lc-.03*a,q.rc-.03*a
    q.breath=k
  end
  function moves.roar(q,k,u,p)
    local a,b=k*bump(0,.12,.16,.3,u),k*bump(.14,.26,.8,1,u)
    to(q,K.down,a*.55) to(q,K.wide,b)
    local s=sin(TAU*9*u)*b
    q.ht,q.le,q.re,q.jaw,q.roll=q.ht+.07*s,q.le+.06*s,q.re-.06*s,q.jaw+.12*s,q.roll+.02*s
  end
  function moves.flinch(q,k,u)
    -- The blow tips the board back on its heels, and it rocks until it stands.
    to(q,K.hurt,k*bump(0,.16,.3,.7,u))
    local a=ring(.42,1,2,u)*k
    q.pitch,q.roll,q.lift=q.pitch+.13*a,q.roll+.05*a,q.lift+.3*abs(a)
  end
  function moves.leap(q,k,u,p)
    -- The rules gather for .3 of the time until the landing, and then they carry him through the air.
    local at=(p.at or 1)<1 and p.at or .79
    local v=(u/at-.3)/.7
    local gone,back=ease(-.06,.05,v),ease(.97,1.03,v)
    to(q,K.down,k*ease(-.42,-.12,v)*(1-gone))
    to(q,K.fly,k*gone*(1-back))
    local f=k*gone*(1-back)
    q.lift,q.flare,q.hat=q.lift+f*ease(.6,1,v),q.flare+f*1.2*ease(.55,1,v),q.hat+f*ease(.6,1,v)
    q.pitch=q.pitch-.2*f*ease(.3,1,v)
    local e=(u-at)/(1-at)
    to(q,K.land,k*back*(1-ease(.12,.6,e)))
    -- The arms swing after the landing.
    local a=ring(.1,1,1.5,e)*k*back
    q.le,q.re=q.le+.25*a,q.re+.25*a
  end
  function moves.search(q,k,u)
    -- Only the head turns. It stops on each side, and the nose takes the smell in short draughts.
    local a,b=bump(.02,.2,.4,.52,u)*k,bump(.44,.62,.82,.98,u)*k
    q.hy,q.hp=q.hy+.95*a-.95*b,q.hp-.2*(a+b)
    local s=max(0,sin(TAU*10*u))*(bump(.2,.24,.38,.42,u)+bump(.62,.66,.8,.84,u))*k
    q.hp,q.jaw,q.hat=q.hp-.13*s,q.jaw+.3*s,q.hat+.15*s
  end
  function moves.shy(q,k,u)
    -- A small hop turns him away, and a second one turns him back.
    local w=k*bump(0,.16,.8,.97,u)
    to(q,K.shy,w)
    q.z=q.z+k*(3.4*bump(0,.07,.09,.16,u)+3.4*bump(.8,.87,.89,.96,u))
    local s=sin(TAU*14*u)*w
    q.roll,q.le,q.re,q.lift=q.roll+.025*s,q.le+.04*s,q.re-.04*s,q.lift+.2*bump(.1,.2,.3,.5,u)*k
  end
  function moves.rest(q,k,u,p)
    -- The board turns around his heels. It falls with gaining speed, and it leaves the ground slowly.
    local a,g=ease(0,1,k),1-k
    to(q,K.lie,a)
    q.pitch,q.z=q.pitch*(1-a)-pi/2*(H.leaves(p) and 1-g*g*(2-g) or k*k*(1.35-.35*k)),q.z*(1-a)+4.5*a
  end
  function moves.rise(q,k,u)
    local a=ease(.08,.62,u)
    a=a*a*(2-a)
    local arms,light=ease(.56,.66,u),ease(.4,.46,u)
    to(q,K.lie,k*(1-a))
    q.pitch=q.pitch*(1-k)+k*(-pi/2*(1-a)+.16*bump(.56,.66,.7,.86,u)-.05*bump(.74,.86,.88,1,u))
    for i=1,2 do
      local e,d,c=i==1 and 'le' or 're',i==1 and 'ls' or 'rs',i==1 and 'lc' or 'rc'
      q[e],q[d],q[c]=mix(K.lie[e],-.04+.35*bump(.6,.68,.7,.84,u),arms)*k+q[e]*(1-k),mix(K.lie[d],-.07,arms)*k+q[d]*(1-k),mix(K.lie[c],1,arms)*k+q[c]*(1-k)
    end
    q.light,q.lift,q.flare=light,q.lift+.8*bump(.55,.66,.7,.9,u)*k,q.flare+.45*bump(.5,.62,.66,.85,u)*k
    q.jaw=q.jaw+.6*bump(.6,.68,.74,.9,u)*k
  end
  function moves.dawn(q,k,u)
    -- He hears the rooster: the head turns up. Then he shakes, and at last all of him stops.
    local a,s,e=k*bump(0,.1,.2,.32,u),k*bump(.18,.3,.6,.72,u),k*ease(.62,.8,u)
    q.hy,q.hp,q.jaw=q.hy+.6*a,q.hp-.35*a,q.jaw+.5*a
    local x,y=sin(TAU*17*u)*s,sin(TAU*13*u+1)*s
    q.roll,q.yaw,q.pitch=q.roll+.045*x,q.yaw+.07*y,q.pitch-.08*s+.02*y
    q.le,q.re,q.ht,q.hy=q.le+.5*s+.16*x,q.re+.4*s-.16*y,q.ht+.22*x,q.hy+.2*y
    q.lift,q.flare,q.jaw,q.low=q.lift+(.45+.3*x)*s,q.flare+(.3+.15*y)*s,q.jaw+s,q.low+1.5*s
    to(q,K.limp,e)
    if u<.66 and floor(u*40)%3==0 and s>.3 then q.light=0 end
  end
  function moves.settle(q,k,u)
    -- One small hop on the spot.
    local v=.3+u*1.05
    hop(q,v%1,.6,4.5,4,k*(1-ease(.94,1,u)))
  end
  function moves.twitch(q,k,u)
    -- The head snaps to the shoulder, and one hand opens.
    local a=k*bump(.06,.1,.46,.52,u)
    local b=k*bump(.56,.6,.86,.96,u)
    q.ht,q.hy,q.jaw=q.ht+.5*a-.24*b,q.hy-.2*a+.3*b,q.jaw+.35*a
    q.re,q.wrist=q.re+.16*a,q.wrist-.5*a+.2*sin(TAU*8*u)*b
  end

  -- Cloth ------------------------------------------------------------------------
  -- Place the points of the coat on the board. zb is the belt, and lift the height of the heels. dx and dz point down to the ground.
  -- flare opens the coat at the hem, trail moves the hem back, knee is the way of the knees to the front, wave is the phase of the
  -- small waves and puff their size.
  local function coat(m,zb,lift,pitch,flare,trail,knee,wave,puff,squash)
    local ca,sa=m.ca,m.sa
    local sp,cp=sin(pitch),cos(pitch)
    local o=BOARD*12
    local a1,a2,a3,a4,b1,b2,b3,b4,c1,c2,c3,c4=N[o],N[o+1],N[o+2],N[o+3],N[o+4],N[o+5],N[o+6],N[o+7],N[o+8],N[o+9],N[o+10],N[o+11]
    -- The cloth that has no room below the belt goes outward.
    local over=max(0,17.2-zb)*.34
    local up=max(0,flare)
    for r=0,2 do
      local rx,ry,z
      if r==0 then rx,ry,z=3.5,4.7,zb
      elseif r==1 then rx,ry,z=4.5+1.9*flare+over*.8,5.2+1.9*flare+over*.6,zb-7.4+1.5*up
      else rx,ry,z=5.5+4.4*flare+over*1.5,5.9+4.4*flare+over*1.2,max(1,zb-13.4)+4.6*up end
      local back=trail*r*r*.9-knee*(r==1 and .8 or r==2 and .25 or 0)
      for j=0,COLS-1 do
        local w=r*puff*sin(wave+j*2.4-r)
        local x,y,h=ca[j]*(rx+w)-back,sa[j]*(ry+w),z+(r==2 and .5*sin(j*2.4)+.4*w or 0)
        -- No point goes below the ground, also when the board lies.
        local low=.5-(lift-sp*x+cp*h)
        if low>0 then x,h=x-sp*low,h+cp*low end
        local n=(BELT+r*8+j)*12
        N[n+3],N[n+7],N[n+11]=a1*x+a2*y+a3*h+a4,b1*x+b2*y+b3*h+b4,c1*x+c2*y+c3*h+c4
      end
    end
    -- The worn ends follow the direction of the cloth above them. They point a little to the inside, so each one shows its width
    -- from the side too.
    for j=0,COLS-1 do
      local n,e,f,g,h=(TIP+j)*12,(HEM+j)*12,(HEM+(j+1)%COLS)*12,(SKIRT+j)*12,(HEM+(j+4)%COLS)*12
      local l=m.tip[j]/7*squash
      for q=3,11,4 do local v=N[e+q] N[n+q]=(v+N[f+q])*.5+(v-N[g+q])*l+(N[h+q]-v)*.12 end
    end
  end

  local q=pose()
  local function move(s,p)
    local m=s.m
    local fall=p.fall
    local run,live,fell=p.run,1-fall,H.fell(p)
    local turn=p.turn or 0
    local t=TAU*p.time
    rest(q)
    -- He stands stiff and sways a little.
    local still=(1-p.pace)*live
    q.roll,q.pitch=.018*sin(t*.25)*still,.014*sin(t*.5)*still
    q.le,q.re=q.le+.02*sin(t*.5)*still,q.re+.02*sin(t*.5+.9)*still
    -- The hops. While he stands, his feet stay on their place on the ground, so the body moves back below the moving middle.
    local gait=H.gait(p)*live
    if gait>0 then
      local v=p.step*2
      local side=v<1 and 1 or -1
      v=v-floor(v)
      local duty=.58-.1*run
      hop(q,v,duty,7.5+4*run,6.4+run,gait)
      local far=duty*.25*(WALK+(RUN-WALK)*run)*gait*(v<duty and 1-2*v/duty or 2*(v-duty)/(1-duty)-1)
      q.x,q.yaw=q.x+far*cos(turn),q.yaw-far*sin(turn)/TREAD
      q.ht,q.roll=q.ht+.07*side*gait,q.roll+.025*side*gait*(v>duty and 1 or 0)
    end
    local k,u=p.k or 0,p.u or 0
    local act=p.act and moves[p.act]
    if act then act(q,k,u,p) end
    local w,h,f=H.blow(p)
    if w+h+f>0 then
      to(q,K.draw,w) to(q,K.stab,min(1,h+.85*f))
      -- A small hop takes him forward, and one takes him back.
      q.z=q.z+12*(h*(1-h)+f*(1-f)*.6)
    end
    -- When he dies while the board is still near the ground, he does not stand up either.
    if fall<=0 and q.pitch<-.7 then p.fell='rest' end
    if fall>0 then
      local a,bounce,down,light
      if fell=='rest' then
        -- He lies already. The light comes once more, both arms shoot up, and the board jumps on the ground.
        a,light=1,fall>.05 and fall<.36
        bounce,down=.1*sin(pi*max(0,min(1,(fall-.05)/.2))),.8*bump(.18,.25,.3,.6,fall)
        to(q,K.lie,1-ease(.04,.13,fall))
      else
        -- The light goes out. The board tips, gains speed, hits the ground and jumps up once. The arms still point up.
        a,light=min(1,max(0,(fall-.12)/.42))^2.3,fall<.1
        bounce=.13*sin(pi*max(0,min(1,(fall-.54)/.17)))+.045*sin(pi*max(0,min(1,(fall-.71)/.12)))
        down=bump(.5,.56,.6,.85,fall)
      end
      to(q,K.wide,.5*bump(0,.08,.12,.3,fall))
      q.x,q.yaw,q.roll=q.x*live,q.yaw*live,q.roll*live
      q.pitch,q.z=-pi/2*a+bounce-.06*(1-a)*bump(0,.08,.1,.2,fall),4.5*a+9*bounce
      q.light,q.jaw,q.tip=light and 1 or 0,.6,.35*a
      q.flare,q.lift,q.hat=q.flare+.7*down,q.lift+.9*down,0
      local sag=ease(.8,1,fall)
      q.le,q.re,q.ls,q.rs,q.wrist=q.le-.12*sag+.1*down,q.re-.34*sag+.1*down,q.ls+.1*sag,q.rs+.16*sag,q.wrist+.5*sag
      q.ht=q.ht+.35*sag
      q.sink=a
    end

    -- The board and the knees.
    local pitch,low=q.pitch,max(0,q.low)
    local lift=max(0,q.z)
    joint(BOARD,ROOT,q.x,0,lift,q.yaw,pitch,q.roll)
    local sp,cp=sin(pitch),cos(pitch)
    local hip=HIP-low
    joint(TRUNK,BOARD,-.12*low,0,hip+.14*sin(t*.5)*still,0,0,0)
    local half=(hip-1.9)*.5
    local bend=sqrt(max(0,LEG*LEG-half*half))
    for i=0,1 do
      local d=1-2*i
      point(KNEE+i,BOARD,bend,d*(1.45+.12*low),1.9+half)
      joint(FOOT+i,BOARD,-.6,d*1.55,1.6,d*.05,q.tip,0)
    end
    coat(m,hip+1.8,lift,pitch,q.flare,q.trail,bend,t*.5,.22*still+.3*gait+.12,1-.4*max(0,q.flare))

    -- The head and the cap.
    joint(HEAD,TRUNK,.5,0,16.4,q.hy,q.hp,q.ht)
    joint(JAW,HEAD,.4,0,-2.4-.6*q.jaw,0,.34*q.jaw,0)
    spot(EYES,HEAD,0,0,0)
    Z[EYES]=q.light>.5 and 1 or 0
    joint(HAT,HEAD,-.8,0,3.3+1.4*max(0,q.hat),0,-.2-.12*q.hat,0)
    -- The feather flies up when he lands. It never points into the ground, so it goes up when he lies.
    if s.o.plume then joint(PLUME,HAT,-2.6,0,1.4,.12*sin(t*.5)*still,-.14+.6*q.lift+.07*sin(t*.5+1)*still-min(0,pitch),0) end
    -- The braid swings behind the back. On a board that lies, it lies on the ground.
    local a=.12-pitch+1.9*q.lift+.5*q.trail+.05*sin(t*.5)*still
    local b=q.hy*.5
    local x,y,z=-3,0,hip+14.6
    for i=0,2 do
      local l=i==2 and 3.6 or 4.4
      x,y,z=x-l*sin(a),y+l*.25*sin(b+i),z-l*cos(a)
      -- It stays behind the coat and above the ground.
      if x>-4.3 then x=-4.3 end
      local g=.6-(lift-sp*x+cp*z)
      if g>0 then x,z=x-sp*g,z+cp*g end
      point(BRAID+i,BOARD,x,y,z)
      a=a+.12-.5*q.lift
    end
    if s.o.beard then
      local c=1.2*q.lift-pitch*.8+.1*sin(t*.5-1)*still
      for i=0,1 do local d=1-2*i point(BEARD+i,HEAD,3.4+3*sin(-c)+.4,d*(1.7+.8*q.lift),-2.2-4.6*cos(c)) end
      point(BEARD+2,JAW,2.6-3*sin(c),0,-1.2-5.6*cos(c))
    end

    -- The arms with their sleeves. The cloth hangs down to the ground and flies up beside the arm.
    for i=0,1 do
      local d=1-2*i
      local e,o,c=i==0 and q.le or q.re,i==0 and q.ls or q.rs,(UPPER+LOWER)*(i==0 and q.lc or q.rc)
      local sy,sz=d*4.4,hip+9.9
      local r=cos(e)*c
      local _,_,_,wx,wy,wz=reach(BOARD,ARM+i,FORE+i,0,sy,sz,r*cos(o),sy+d*r*sin(o),sz+c*sin(e),UPPER,LOWER,-.15,d*.75,-.65)
      joint(HAND+i,FORE+i,6,0,-.2,0,q.wrist,0)
      local fly=2.5*max(0,min(1.1,q.lift))
      local side,fall=sin(fly),cos(fly)
      local swing=.5*sin(t*.5+i*1.3)*still-1.6*q.trail
      local bx,by,bz=wx+sp*7*fall+swing,wy+d*7*side*.8,wz-cp*7*fall
      local low=1.2-(lift-sp*bx+cp*bz)
      if low>0 then bx,bz=bx-sp*low,bz+cp*low end
      point(DRAPE+i,BOARD,bx,by,bz)
    end
    -- The breath flows from the hero to the mouth.
    for i=0,3 do
      local g=0
      if q.breath>.3 then
        local v=(p.time*1.25+i*.25)%1
        g=q.breath*(.35+.65*sin(pi*v))*(1-.35*v)
        point(PUFF+i,HEAD,3.6+13*(1-v)*(1-v*.3),1.5*sin(v*5+i*2)*(1-v),-1.8+2.6*sin(pi*v)*(i%2==0 and 1 or .3))
      end
      Z[PUFF+i]=g
    end
    p.under=q.sink
  end
  M.jiangshi={build=build,move=move,
    acts={'flinch','roar','heavy','sweep','leap','grab','drain','search','shy','rest','rise','dawn','settle','twitch'},
    idle={{'search',3.2},{'settle',.9},{'twitch',1.6}},joins={rise='rest',drain='grab'}}
end
