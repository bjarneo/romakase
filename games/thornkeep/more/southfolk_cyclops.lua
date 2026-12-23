-- The cyclops, a shepherd as high as a house. He has one large eye, bells on his belt and a club from an olive tree.
-- The state of his body is m.extra: 1 is a hurt eye that stays shut. He then stands, walks and strikes like a blind man.
-- Set it when hurt_eye starts, and take it away when clear starts, in which he wipes the eye and sees again.
-- Movements: blind is a pose that stays, in which he listens, and grope feels the ground around him. drink empties a jar,
-- sleep and sit are poses that stay, wake follows sleep, and count is the small movement of a shepherd.
local sin,cos,pi,max,min,abs,sqrt,atan2=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.atan2
local TAU=2*pi
local HIP,GUT,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND,TOOL=1,2,3,4,6,8,10,12,14,16,18
local FINGER,TUFT,BEARD,EYE,IRIS,LID,UNDER,LASH,BROW,EAR,MOUTH,JAW,FRINGE,BELL,BOULDER,JAR,CRUMB,SHARD=30,40,52,58,59,60,61,62,64,68,70,71,72,80,86,87,90,96
local HAIRS,BEARDS,FRINGES,BELLS,CRUMBS,SHARDS=11,5,8,5,5,4

return function(M,B)
  local W,ease,Rig=B.W,B.ease,B.kit.Rig
  local limb,ball,egg,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.dot,Rig.bond
  local joint,aim,spot,stretch,Z=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z
  local ink,bone=0x1a1026,0xf4e8cc
  -- The locks of the hair and of the beard: the root on the head, the end, and the size at both.
  local hair={{1.6,2,4.2,.2,5,7.2,2.2,1.2},{1.4,-1.8,4.4,-.8,-3.6,8.6,2.3,1.2},{-.8,.4,5,-4,1.4,9,2.5,1.2},{2.8,.2,4.8,4.8,1.8,7.2,1.6,.8},
    {-1.8,3.6,2.4,-4,7.4,3.4,2.4,1.2},{-1.8,-3.6,2.4,-4.4,-7,4.4,2.4,1.2},{-3.4,0,2,-8,-.8,3.4,2.8,1.3},
    {-2.4,3.4,-.8,-4.8,6.4,-3.4,2.5,1.2},{-2.4,-3.4,-.8,-5,-6.2,-2.8,2.5,1.2},{-3.4,1.4,-2,-6.4,2.6,-6,2.6,1.2},{-3.4,-1.6,-2,-6.6,-2,-5.6,2.6,1.2}}
  local beard={{3,0,-5.4,4.6,.3,-10.4,2.6,1.1},{2.6,2.2,-5,3.4,3.8,-9,2.3,1},{2.6,-2.2,-5,3.4,-3.6,-9.4,2.3,1},{1.2,3.7,-3.2,.8,5.8,-6.4,2,.9},{1.2,-3.7,-3.2,.8,-5.8,-6,2,.9}}
  local function draw(s,o,m)
    local w=m.w
    local skin,pale,rose=o.skin or 0xbf8a62,o.pale or 0xd6a57a,0xb0644a
    local mane,mane2=o.mane or 0x3f3430,o.mane2 or 0x62504a
    local bark,bark2,bark3=0x867d60,0x5f5742,0xa39a78
    local wool,wool2=0xefe4cc,0xcdbd9c
    -- Legs with thick bare feet.
    for i=0,1 do
      local d=1-2*i
      bond(s,THIGH+i,0,0,0,SHIN+i,0,0,0,3.5,2.8,skin)
      bond(s,SHIN+i,0,0,.2,FOOT+i,0,0,.6,2.9,2.1,skin)
      s.node=FOOT+i
      egg(s,1.5,0,-.4,3.7,2.35,1.45,skin)
      for j=-1,1 do ball(s,4.7-abs(j)*.4+(j==-d and .4 or 0),j*1.45,-.9,j==-d and 1.2 or .95,pale) end
    end
    -- The body and the belly.
    s.node=HIP egg(s,0,0,.6,5,6.2,3.6,wool2)
    bond(s,HIP,0,0,2.5,CHEST,-.4,0,-3,5.4,6.2,skin)
    s.node=GUT egg(s,2.2,0,.2,5.6,6.3,5.3,pale) dot(s,7.9,0,-.6,0x7a4632,1,2,2)
    s.node=CHEST
    egg(s,-.6,0,-2.6,5.4,8,4.8,skin)
    egg(s,3.4,-3.7,-3,2.7,3.4,2.5,pale) dot(s,6.1,-4.2,-3.6,rose,1,2,2)
    egg(s,-1,0,1.2,4,5,3,skin)
    -- The sheepskin goes over the left shoulder and down to the belt.
    for _,q in ipairs{{.4,6.6,1.4,4.4,3.7,3,0},{3.6,4.2,-2.2,2.7,3.5,3,1},{-4,4.4,-2,2.6,3.6,3.2,1},{-5,1.4,-6,2.6,3.8,3.2,0}} do
      egg(s,q[1],q[2],q[3],q[4],q[5],q[6],q[7]==0 and wool or wool2)
    end
    -- The part on the belly moves with its breath.
    s.node=GUT egg(s,6.1,2.3,2.4,2.4,3.3,2.7,wool) egg(s,6.5,-.8,-.9,2.3,3.4,2.3,wool2)
    for i=0,FRINGES-1 do s.node=FRINGE+i egg(s,0,0,0,2.5,2.6,2.9,i%2==0 and wool or wool2) end
    -- The rope with the bells.
    s.node=HIP egg(s,.3,0,3.3,5.9,7,.95,0x9a7440)
    for i=0,BELLS-1 do s.node=BELL+i limb(s,0,0,.8,0,0,-.5,.95,1.3,0xf0b93a) egg(s,0,0,-1.3,1.75,1.75,.6,0xb87c22) end
    -- Arms and hands. Each hand has three fingers and a thumb.
    for i=0,1 do
      local d=1-2*i
      s.node=ARM+i egg(s,.3,0,0,3.7,3.5,3.6,skin)
      bond(s,ARM+i,.5,0,0,FORE+i,0,0,0,3,2.5,skin)
      bond(s,FORE+i,0,0,0,FORE+i,m.arm*.45,0,0,2.4,3.1,skin)
      bond(s,FORE+i,m.arm*.45,0,0,HAND+i,0,0,0,3.1,2.1,skin)
      s.node=HAND+i ball(s,0,0,0,2.45,pale)
      for j=0,2 do bond(s,FORE+i,m.arm+.9,(j-1)*1.45,0,FINGER+i*4+j,0,0,0,1.05,.85,pale) end
      bond(s,FORE+i,m.arm-.2,-d*1.6,0,FINGER+i*4+3,0,0,0,1.1,.9,pale)
    end
    -- The head.
    s.node=HEAD
    egg(s,-.4,0,1.2,4.6,4.5,4.25,skin)
    egg(s,-1.2,0,2.1,4.7,5.05,4.7,mane)
    egg(s,1,0,-1.6,3.9,4.1,3.1,skin)
    egg(s,5.1,0,-2,1.9,1.9,1.5,rose)
    for i=0,1 do
      local d=1-2*i
      s.node=EAR+i
      limb(s,0,0,0,-.7,d*3.2,1.2,1.7,.8,skin) limb(s,.7,d*.7,.1,.2,d*2.5,.8,.9,.45,rose)
      s.node=HEAD limb(s,5,d*.8,-3.5,3.8,d*3.8,-4.9,1.35,.8,mane2)
    end
    s.node=JAW egg(s,2,0,-4.2,3.5,4.2,2.9,mane)
    s.node=MOUTH egg(s,0,0,0,1,1,1,0x4a1018)
    for d=-1,1,2 do limb(s,.5,d*.42,-.75,.55,d*.42,-.2,.24,.18,bone) end
    for i=1,BEARDS do local q=beard[i] bond(s,HEAD,q[1],q[2],q[3],BEARD+i-1,0,0,0,q[7],q[8],i%2==1 and mane2 or mane) end
    for i=1,HAIRS do local q=hair[i] bond(s,HEAD,q[1],q[2],q[3],TUFT+i-1,0,0,0,q[7],q[8],i%3==0 and mane2 or mane) end
    -- The eye: the ball, the iris, the pupil with its light, the lids and the brow.
    s.node=EYE ball(s,0,0,0,2.75,0xfff6e0)
    s.node=IRIS egg(s,2.05,0,0,.85,1.75,1.75,o.eye or 0x3aa0a8) egg(s,2.6,0,0,.6,.95,.95,ink) dot(s,3.1,.55,.8,0xffffff,2.5,2,2)
    s.node=LID egg(s,0,0,0,3.05,3.2,3.05,skin)
    s.node=UNDER egg(s,0,0,0,2.95,3.1,2.9,skin)
    s.node=LASH for d=-1,1,2 do limb(s,3.15,0,-.95,2.2,d*2.35,-.1,.42,.4,0x5a2430) end
    for d=0,1 do bond(s,BROW,0,0,0,BROW+1+d,0,0,0,1.5,.85,mane) end
    -- The club: the trunk of an olive tree with knots and a twig.
    s.node=TOOL
    limb(s,-3.6,0,0,4,0,0,1.05,1.15,bark2) limb(s,3.6,0,0,14,0,0,1.35,2.7,bark) limb(s,13,.2,0,16.6,0,.2,2.7,3,bark3)
    ball(s,9,1.5,.8,1.3,bark2) ball(s,14.4,-2.2,1,1.5,bark2) limb(s,11.6,.4,1.4,13,1,4.2,1,.65,bark)
    limb(s,16.4,-.4,2,19,-1,4.6,.6,.35,bark2)
    egg(s,19.4,-2.2,5.2,1.7,.8,.8,0x9ab068) egg(s,20,.2,5.4,1.6,.9,.7,0x7a9450) egg(s,18.2,.4,4.6,1.4,.8,.8,0xb4c484)
    -- What the hands lift: a rock, and a jar of wine.
    s.node=BOULDER egg(s,0,0,0,1.1,1.05,.95,0x8c8678) egg(s,.3,.25,.4,.72,.7,.62,0xaaa494) egg(s,-.35,-.3,-.25,.75,.72,.66,0x726c62)
    s.node=JAR egg(s,0,0,0,3.6,3.1,3.1,0xc8663a) egg(s,1,0,0,1,3.22,3.22,0x3a2430) limb(s,3,0,0,5.4,0,0,1.3,1.7,0xc8663a) egg(s,6.4,0,0,.8,1.35,1.35,0x6a1830)
    for i=0,CRUMBS-1 do s.node=CRUMB+i egg(s,0,0,0,1,1,.8,i%2==0 and 0x8a6444 or 0x6a4a34) end
    for i=0,SHARDS-1 do s.node=SHARD+i egg(s,0,0,0,1.6,1.2,.55,i%2==0 and 0xc8663a or 0xe08a56) end
  end
  -- Loose pieces jump up around a point of the ground. t is the part of the way, and low is the distance at its start.
  local function burst(first,count,t,cx,cy,low)
    for i=0,count-1 do
      local u=(t*1.4+i*.17)%1
      local a,r=i*TAU/count+.4,low+6*u
      spot(first+i,B.GROUND,cx+cos(a)*r,cy+sin(a)*r,max(.7,36*u*(1-u)))
      Z[first+i]=t>0 and t<1 and (1.2+.4*(i%3))*min(1,u*5)*(1-.5*u) or 0
    end
  end
  local function place(s,p,C,D)
    local m,w=s.m,s.m.w
    local G=B.GROUND
    local step,clock,gait=TAU*p.step,TAU*p.time,min(1,p.pace)*(1-p.fall)
    local shut=C[W.lid]
    B.shift(HEAD,CHEST,2.2,0,-1.4)
    -- A deep breath lifts the belly and the shoulders.
    local heave=C[W.heave]
    if heave~=0 then B.shift(GUT,CHEST,.7*heave,0,.4*heave) stretch(GUT,1+.1*heave,1+.07*heave,1+.07*heave) end
    -- The eye. Without a foe it follows the words ex and ey. With a foe it stays on him while the head turns.
    local a,c,e=B.along(HEAD,0)
    local b=B.along(HEAD,1)
    local u,v,q=B.along(HEAD,2)
    local ahead,aside,up=a-.22*e,b,u-.22*q
    local foe=p.anger or 0
    local ex=C[W.ex]*(1-foe)+max(-.7,min(.7,atan2(aside,ahead)))*foe
    local ey=C[W.ey]*(1-foe)-max(-.5,min(.5,up))*foe
    spot(EYE,HEAD,3.3,0,1.5)
    joint(IRIS,EYE,0,0,0,ex,ey,0)
    -- The upper lid comes down over the ball, and the lower lid comes up.
    shut=max(-.25,min(1,shut))
    spot(LID,EYE,-1.5+1.5*shut,0,1.75*(1-shut)+.35*shut) spot(UNDER,EYE,-1.4+1.2*shut,0,-1.7*(1-shut)-.35*shut)
    spot(LASH,EYE,.1,0,0) Z[LASH]=shut>.8 and 1 or 0
    if shut>.95 then Z[IRIS]=0 end
    local brow=C[W.brow]
    spot(BROW,HEAD,4.9,0,4.5-1.3*brow-.5*shut) spot(BROW+1,HEAD,3.1,3.9,4.8+.8*brow-.3*shut) spot(BROW+2,HEAD,3.1,-3.9,4.8+.8*brow-.3*shut)
    -- One ear turns to a sound.
    local ear=C[W.ear]
    for i=0,1 do local d=1-2*i joint(EAR+i,HEAD,-.4,d*4.1,.3,-d*(.15+.75*max(0,d*ear)),0,d*(.1+.12*abs(ear)-.25*C[W.lift])) end
    local jaw=max(0,C[W.jaw])
    joint(JAW,HEAD,0,0,0,0,.3*jaw,0)
    spot(MOUTH,HEAD,4.7,0,-4.6-.5*jaw) stretch(MOUTH,1.3,.7+1.5*min(1,jaw*1.5),.3+1.9*jaw) Z[MOUTH]=jaw>.03 and 1 or 0
    -- Hair and beard swing behind the head.
    local vx=max(-4,min(4,(D[W.lean]-C[W.lean]+D[W.nod]-C[W.nod]+C[W.pitch]*.3)*9+(D[W.fore]-C[W.fore])*.6))-gait*(1+.8*sin(step*2))
    local vy=max(-4,min(4,(D[W.turn]-C[W.turn]+D[W.gaze]-C[W.gaze])*7))-1.6*(D[W.roll]-C[W.roll])*10-gait*1.1*sin(step+.6)
    local vz=max(-2.5,min(2.5,(D[W.hip]-C[W.hip])*.7))+gait*.9*sin(step*2+1)
    for i=1,HAIRS do
      local q=hair[i]
      local u=.6+.4*sin(i*2.1)
      spot(TUFT+i-1,HEAD,q[4]+vx*u+.25*sin(clock+i*1.7),q[5]+vy*u,q[6]+vz*u)
      if p.fall>0 then B.above(TUFT+i-1,1.2) end
    end
    for i=1,BEARDS do
      local q=beard[i]
      spot(BEARD+i-1,HEAD,q[4]+vx*.8-.9*jaw,q[5]+vy*.9+.3*sin(clock+i),q[6]+vz*.6-1.6*jaw)
      -- The beard of a man with a low head lies over his belly.
      local x,y,z=B.where(BEARD+i-1,GUT)
      local e=1-(y/6.9)^2-((z-.2)/5.9)^2
      if e>0 then
        local far=2.4+6.2*sqrt(e)
        if x<far then spot(BEARD+i-1,GUT,far,y,z) Z[BEARD+i-1]=1 end
      end
    end
    -- The sheepskin lies on the thighs.
    local hx,hy,hz=B.where(HIP)
    local lx,_,lz=B.where(SHIN) local rx,_,rz=B.where(SHIN+1)
    for i=0,FRINGES-1 do
      local a=(i+.5)*TAU/FRINGES
      local c,e=cos(a),sin(a)
      local side=max(0,min(1,.5+e*.8))
      local kx,kz=rx+(lx-rx)*side-hx,rz+(lz-rz)*side-hz
      local push=max(-1.5,min(5,kx*.5*(c>0 and 1 or .4)))
      spot(FRINGE+i,0,hx+c*4.5+push,hy+e*5.6,max(2.6,hz-2.4+max(0,kz+7)*max(0,c)*.6+.5*sin(step*2+i)*gait))
    end
    -- The bells hang from the rope. They swing with each step.
    for i=0,BELLS-1 do
      local a=(i-2)*.62+.2
      local x,y=cos(a)*7.5,sin(a)*7.9
      local g=.7*sin(step*2-1+i)*gait+(D[W.yaw]-C[W.yaw]+D[W.turn]-C[W.turn])*2
      spot(BELL+i,HIP,x+.5+(D[W.lean]-C[W.lean])*4+.5*abs(g),y+g*1.5,.9-i%2*.8)
    end
    -- The fingers. fist and palm close the right and the left hand, and point stretches one finger of the left hand.
    for i=0,1 do
      local d=1-2*i
      local close=i==0 and .35+C[W.palm] or 1+C[W.fist]
      close=max(-.2,min(1,close))
      for j=0,2 do
        local k=close
        if i==0 and j==0 then k=k*(1-C[W.point]) elseif i==0 then k=k+(1-k)*C[W.point] end
        spot(FINGER+i*4+j,FORE+i,m.arm+4.9-2.6*k,(j-1)*(2.1-.7*k),-2.3*k)
      end
      spot(FINGER+i*4+3,FORE+i,m.arm+2.6-.3*close,-d*(3.8-2.2*close),-2.2*close)
      -- A hand that feels the ground lies on it.
      B.above(HAND+i,1.8) for j=0,3 do B.above(FINGER+i*4+j,.8) end
    end
    -- The club hangs on the back while he needs both hands. It gets small on the way, so it does not go through him.
    local stow=C[W.stow]
    if stow>0 then
      if stow>.5 then aim(TOOL,CHEST,-6.6,-3.4,3.6,-.1,.42,-.9) end
      local k=abs(2*min(1,stow)-1)
      stretch(TOOL,k,k,k) Z[TOOL]=k
    end
    -- The rock lies between the hands. It comes out of the ground, and it is gone when he throws it.
    local lx,ly,lz=B.where(HAND) local rx,ry,rz=B.where(HAND+1)
    local x,y,z=(lx+rx)*.5,(ly+ry)*.5,(lz+rz)*.5
    local rock=C[W.rock]
    if rock>.01 and not (p.act=='throw' and B.landed()) then
      local k=5.6*min(1,rock)
      local over=max(0,min(1,(C[W.ra]+C[W.la])*.5))
      spot(BOULDER,0,x+(1-over)*3.4,y,max(k*.75,z+k*(.75*over)+(1-over)*.5)) stretch(BOULDER,k,k,k)
    else Z[BOULDER]=0 end
    -- The jar stands in the hands. From 1 to 2, the word jar turns its neck to the mouth.
    -- At the end of a drink the right hand throws it.
    local jar=C[W.jar]
    local away=p.act=='drink' and p.u-.66 or 0
    if away>0 then
      local a=ease(away/.05)
      x,y,z=x+(rx-x)*a,y+(ry-y)*a,z+(rz+2.5-z)*a
      a=max(0,away-.06)/.12
      if a<1 then
        x,y,z=x+(-19-x)*a,y+(-10-y)*a,z+(1.5-z)*a+34*a*(1-a)
        a=a*9 aim(JAR,0,x,y,z,-sin(a),0,cos(a))
        jar=min(1,jar+a)
        stretch(JAR,jar,jar,jar)
      else Z[JAR]=0 end
    elseif jar>.01 then
      local k,tilt=min(1,jar),max(0,min(1,jar-1))
      local a,b,c=B.where(MOUTH)
      local u,v,q=a-x,b-y,c-z-1
      local l=1/max(1,sqrt(u*u+v*v+q*q))
      u,v,q=u*l*tilt,v*l*tilt,1-tilt+q*l*tilt
      l=1/max(.1,sqrt(u*u+v*v+q*q))
      u,v,q=u*l,v*l,q*l
      -- The neck touches the lips.
      x,y,z=x+(a-u*7-x)*tilt,y+(b-v*7-y)*tilt,z+(c-q*7-z)*tilt
      aim(JAR,0,x,y,z,u,v,q) stretch(JAR,k,k,k)
    else Z[JAR]=0 end
    -- The dead giant lets the club fall beside him.
    local fall=p.fall
    if fall>0 then
      local a=ease((fall-.2)/.4)
      local x,y,z=B.where(TOOL,G)
      local u,v,q=B.along(TOOL,0,G)
      local k=sqrt(u*u+v*v+q*q)
      if k>.3 then aim(TOOL,G,x+(-6-x)*a,y+(-17-y)*a,z+(3-z)*a+16*a*(1-a),u+(.8-u)*a,v+(-.6-v)*a,q*(1-a)+.05*a) end
    end
    -- Crumbs fall around a rock that comes out of the ground, and they jump where a foot or the club hits it.
    -- The red shards of the jar jump where it lands.
    local crumbs,cx,cy,low=C[W.puff],6,0,7
    if fall==0 and (p.act=='stomp' or p.act=='heavy') then
      local at=p.at or 1
      if at>=1 or p.free then at=.55 end
      crumbs,low=(p.u-at)/.2,2.5
      if p.act=='stomp' then cx,cy=B.where(FOOT+1,G) low=5
      else
        local x,y=B.where(TOOL,G) local u,v=B.along(TOOL,0,G)
        cx,cy=x+u*16,y+v*16
      end
    end
    burst(CRUMB,CRUMBS,crumbs,cx,cy,low) burst(SHARD,SHARDS,(away-.18)/.13,-19,-10,1)
  end
  local base={hip=-.6,lean=.13,nod=-.02,r={-.3,.56,-1.12,.1},tool={2.25,-.12,0},l={-1.32,.84,1.32,.15},fl={2.6,.5},fr={-2.4,.7},shield=nil}
  local function moves(o)
    -- The rolling walk: the whole body leans over the leg that carries it, and the head stays upright.
    local function roll(hip,side,arm) return {hip=hip,left=1.6*side,roll=-.075*side,side=-.05*side,cock=.1*side,turn=.1*arm,lean=.16,nod=-.03,l={-1.32+.55*arm,.84,1.3,.15},r={-.3,.56+.03*side,-1.12,.1}} end
    local sleepy={hip=-10.6,fore=-3.4,lean=.06,nod=.34,cock=.14,lid=1,stow=1,fist=-.5,r={-.95,.72,-.75,.2},l={-1,.7,.7,.2},fl={9.5,2.6,-.2},fr={9.5,2.4,-.2}}
    local function also(t,more) local q={} for k,v in pairs(t) do q[k]=v end for k,v in pairs(more) do q[k]=v end return q end
    local seated={hip=-10.6,fore=-3,lean=.12,nod=.06,stow=1,fist=-.4,r={-.62,.78,-1.15,.2},l={-.62,.78,1.15,.2},fl={9.5,2.4,-.2},fr={9,2.6,-.2}}
    local blind={hip=-1.6,lean=.26,nod=.1,cock=-.2,gaze=-.5,turn=.12,lid=1,brow=-.6,ear=1,stow=1,fist=-1.1,palm=.1,l={.4,.6,-.12,.8},r={-.12,.97,-1.3,.2},fl={3,1},fr={-2.6,1}}
    -- The head turns slowly to each sound, and the free hand looks for the wall that is not there.
    local listen={{0,blind},{1/4,also(blind,{gaze=0,cock=-.05,r={.1,1,-.9,.2},heave=.6})},{2/4,also(blind,{gaze=.45,cock=.16,turn=.22,r={-.05,.97,-.3,.2}})},{3/4,also(blind,{gaze=.05,cock=.05,r={.16,1,-.8,.2},heave=.6})}}
    local function feel(hip,side,arm) return also(blind,{hip=hip,left=1.4*side,roll=-.06*side,gaze=-.1+.35*side,r={-.05+.1*abs(arm),.98,-.8+.5*arm,.2}}) end
    return {
      rest={{0,{}},{.22,{hip=-1,heave=1,lean=.11}},{.36,{ex=.45,ey=.05}},{.5,{ex=.45,gaze=.06}},{.62,{hip=-1,heave=1,lean=.11,ex=-.3}},{.7,{lid=.05}},{.75,{lid=1}},{.8,{}},{.9,{ex=-.2,ey=.15}}},
      alert={{hip=-1.8,fore=.6,lean=.26,nod=-.12,brow=.9,lid=.12,palm=-.35,r={-.75,.72,-1.25,.35},tool={1.25,-.1,0},l={-.62,.8,1.35,.35},fl={3.6,1},fr={-3.2,1.2}}},
      walk={{0,roll(-1,0,-1)},{1/4,roll(.5,1,0)},{2/4,roll(-1,0,1)},{3/4,roll(.5,-1,0)}},
      run={{0,{lean=.36,nod=-.15,turn=-.18,hip=-1.4,r={-1.1,.7,-1.3,.4},tool={1.7,-.2},l={-.6,.8,1.3,.4}}},{1/4,{lean=.38,nod=-.15,roll=-.04,hip=.4,r={-1,.7,-1.3,.4},tool={1.8,-.2},l={-1.2,.8,1.3,.4}}},{2/4,{lean=.36,nod=-.15,turn=.18,hip=-1.4,r={-.8,.7,-1.3,.4},tool={1.9,-.2},l={-1.9,.8,1.4,.4}}},{3/4,{lean=.38,nod=-.15,roll=.04,hip=.4,r={-1,.7,-1.3,.4},tool={1.8,-.2},l={-1.2,.8,1.3,.4}}}},
      -- A small movement stops the clock of the rest, so the rest of a blind man moves only a little. His small movements do more.
      blindRest={loop=true,{0,blind},{1/4,also(blind,{hip=-1.9,heave=.9,gaze=-.44})},{2/4,also(blind,{gaze=-.4,cock=-.17})},{3/4,also(blind,{hip=-1.9,heave=.9,gaze=-.46})}},
      blindHear={{0,blind,0,0},{.24,also(blind,{gaze=.1,cock=0,heave=.8,r={.12,1,-.8,.2}})},{.42,also(blind,{gaze=.5,cock=.18,turn=.24,ear=-1,r={-.05,.97,-.2,.2}}),0,0},{.62,also(blind,{gaze=.5,cock=.18,turn=.24,ear=-1,r={-.02,.97,-.25,.2}}),0,0},{.8,also(blind,{gaze=0,cock=0,heave=.8,r={.1,1,-.8,.2}})},{1,blind,0,0}},
      blindWalk={loop=true,{0,feel(-2,0,-1)},{1/4,feel(-.8,1,0)},{2/4,feel(-2,0,1)},{3/4,feel(-.8,-1,0)}},
      blow={{
        {hip=.4,fore=-1.2,lean=-.06,turn=-.55,side=.1,nod=-.05,brow=1,r={1.7,.85,-1.3,.8},tool={2.5,-.35},l={-.5,.8,1.2,.3},fl={4.2,1},fr={-3.4,1.2}},
        {hip=-2.6,fore=2.6,lean=.46,turn=.45,nod=-.15,brow=1,jaw=.5,r={-.42,.96,-.4,.3},tool={-.25,.1},l={-1.8,.75,1.7,.3},fl={5.5,1},fr={-3.8,1.2,.4}},
        {hip=-2.4,fore=2,lean=.42,turn=.6,nod=-.1,brow=.8,r={-.8,.92,.3,.3},tool={-.35,.7},l={-1.8,.75,1.7,.3},fl={5.5,1},fr={-3.8,1.2,.3}}},{
        {hip=-.8,fore=-.6,lean=.1,turn=.85,yaw=.25,brow=1,r={-.35,.8,.75,.3},tool={.35,1.5},l={-1.4,.7,1.5,.3},fl={3,1},fr={-1.6,1.2}},
        {hip=-2.2,fore=1.6,lean=.3,turn=-.05,nod=-.1,brow=1,jaw=.5,r={-.25,1,-.7,.3},tool={-.05,-.1},l={-1.6,.75,1.7,.3},fl={3,1},fr={2,1.2}},
        {hip=-1.8,fore=1,lean=.2,turn=-.75,yaw=-.2,brow=.8,r={-.15,.95,-1.9,.3},tool={.1,-1.1},l={-1.2,.8,1.5,.3},fl={2,1},fr={3,1.2}}}},
      -- Both hands bring the club down from above the head.
      heavy={up={{.5,{hip=1.2,fore=-1.4,lean=-.28,nod=.02,brow=1,r={1.75,.95,-.45,.8},tool={2.6,0},grip=3.4,jaw=.2,fl={3.2,1.2},fr={-3,1.2}},0,0},{1,{hip=1.8,fore=-2,lean=-.38,nod=.05,brow=1,r={1.95,.98,-.4,.8},tool={3,0},grip=3.4,jaw=.35,fl={3.2,1.2,.3},fr={-3,1.2,.5}}}},
        hit={hip=-5,fore=3.6,lean=.92,nod=-.35,brow=1,jaw=.9,r={-.75,1,-.3,.2},tool={-.62,0},grip=3.4,fl={5.5,1.6},fr={-4.6,1.4,.7}},
        back={{0,{hip=-5.6,fore=3.6,lean=1,nod=-.35,brow=1,jaw=.7,r={-.8,1,-.3,.2},tool={-.66,0},grip=3.4,fl={5.5,1.6},fr={-4.6,1.4,.7}},0,0},{.14,{hip=-4.9,fore=3.4,lean=.9,nod=-.35,brow=1,jaw=.4,r={-.72,1,-.3,.2},tool={-.52,0},grip=3.4,fl={5.5,1.6},fr={-4.6,1.4,.6}}},{.4,{hip=-5,fore=3.2,lean=.9,nod=-.3,brow=.8,heave=1,r={-.78,1,-.3,.2},tool={-.6,0},grip=3.4,fl={5.5,1.6},fr={-4.6,1.4,.6}},0,0},{.75,{hip=-2,fore=.6,lean=.3,nod=-.1,r={-.7,.7,-1,.3},tool={.9,0},fl={3.6,1},fr={-3,1.1,.1}}}}},
      sweep={up={{.6,{hip=-2,lean=.18,turn=-1,yaw=-.5,brow=1,r={-.75,.88,-1.9,.35},tool={-.05,-1.15},l={-.7,.6,.3,.3},fl={4,1.4},fr={-3.4,1.4,.1}},0,0},{1,{hip=-2.6,lean=.22,turn=-1.2,yaw=-.6,brow=1,r={-.75,.92,-2,.35},tool={-.05,-1.35},l={-.75,.6,.2,.3},fl={4,1.4},fr={-3.4,1.4,.1}}}},
        hit={hip=-3.4,fore=1.6,lean=.36,nod=-.1,turn=.05,brow=1,jaw=.8,r={-.5,1,-.6,.3},tool={-.18,.05},l={-1.2,.85,1.8,.4},fl={4.5,1.4},fr={-3.6,1.4,.3}},
        back={{0,{hip=-3,fore=1.2,lean=.28,turn=1.15,yaw=.55,brow=1,jaw=.6,r={-.45,.95,.35,.3},tool={-.1,1.15},l={-1.5,.9,2.1,.4},fl={4.5,1.4},fr={-3.6,1.4,.5}},0,0},{.4,{hip=-2.4,fore=.8,lean=.24,turn=.7,yaw=.3,brow=.6,heave=.8,r={-.6,.8,-.3,.3},tool={.5,.6},l={-1.4,.85,1.7,.3},fl={4,1.2},fr={-3.4,1.2,.2}}}}},
      stomp={up={{.6,{hip=.4,left=2.4,lean=-.16,side=-.16,roll=-.05,brow=1,r={-.2,.75,-1.6,.5},tool={1.7,-.4},l={.3,.8,1.8,.5},fl={1,.8},fr={4.5,1,-.35,8.6}},0,0},{1,{hip=.9,left=2.8,lean=-.24,side=-.2,roll=-.06,brow=1,jaw=.3,r={-.1,.78,-1.7,.5},tool={1.7,-.45},l={.45,.8,1.9,.5},fl={1,.8},fr={4.5,1,-.4,10}}}},
        hit={hip=-4,fore=1.2,lean=.42,nod=-.2,brow=1,jaw=.9,r={-1.2,.85,-1.9,.4},tool={.9,-.5},l={-1.2,.9,2,.4},fl={-1.2,1.2},fr={5.4,1.4}},
        back={{0,{hip=-4.4,fore=1.2,lean=.46,nod=-.2,brow=1,jaw=.7,r={-1.2,.85,-1.9,.4},tool={.9,-.5},l={-1.2,.9,2,.4},fl={-1.2,1.2},fr={5.4,1.4}},0,0},{.16,{hip=-3.2,fore=1,lean=.36,nod=-.15,brow=1,jaw=.3,r={-1.1,.85,-1.8,.4},tool={1,-.5},l={-1.1,.9,1.9,.4},fl={-1.2,1.2},fr={5.4,1.4}}},{.34,{hip=-3.6,fore=1,lean=.38,brow=.7,heave=.8,r={-1.1,.8,-1.7,.4},tool={1.1,-.4},l={-1.15,.9,1.8,.4},fl={-1.2,1.2},fr={5.4,1.4}}}}},
      -- He digs a rock out of the ground, holds it above his head, and throws it with both hands.
      throw={up={{.12,{hip=-3,fore=.6,lean=.7,nod=-.1,stow=1,fist=-.9,palm=-.2,r={-1,.9,-.6,.2},l={-1,.9,.6,.2},fl={3.6,2},fr={-1.6,2}}},{.24,{hip=-5.6,fore=1.4,lean=1.06,nod=-.3,stow=1,fist=-.6,palm=.1,rock=.5,puff=.1,r={-1.22,.98,-.62,.2},l={-1.22,.98,.62,.2},fl={3.6,2},fr={-1.6,2}},0,0},{.34,{hip=-4.6,fore=.8,lean=.8,nod=-.2,stow=1,fist=-.6,palm=.1,rock=1,puff=.35,brow=.9,lid=.4,r={-1.05,.95,-.62,.2},l={-1.05,.95,.62,.2},fl={3.6,2},fr={-1.6,2}}},{.5,{hip=-2.2,fore=-.6,lean=.1,nod=0,stow=1,fist=-.6,palm=.1,rock=1,puff=.7,brow=1,lid=.35,r={.3,.7,-.62,.6},l={.3,.7,.62,.6},fl={3.6,2},fr={-1.6,2}}},{.62,{hip=.6,fore=-1.4,lean=-.16,nod=.12,stow=1,fist=-.8,palm=0,rock=1,puff=1,brow=1,r={1.5,.94,-.62,.8},l={1.5,.94,.62,.8},fl={4.6,1.4},fr={-3.4,1.6}},0,0},{.82,{hip=.2,left=.5,fore=-1.7,lean=-.2,side=.03,nod=.14,stow=1,fist=-.8,palm=0,rock=1,brow=1,r={1.55,.93,-.62,.8},l={1.55,.93,.62,.8},fl={4.6,1.4},fr={-3.4,1.6}}},{1,{hip=-.8,left=-.3,fore=-2.6,lean=-.36,nod=.16,stow=1,fist=-.8,palm=0,rock=1,brow=1,jaw=.3,r={1.9,.95,-.62,.8},l={1.9,.95,.62,.8},fl={5.4,1.4,-.2,1.5},fr={-3.4,1.6}}}},
        hit={hip=-2.8,fore=3,lean=.42,nod=-.15,stow=1,fist=-1.2,palm=-.5,rock=1,brow=1,jaw=.9,r={.55,1,-.6,.5},l={.55,1,.6,.5},fl={7,1.4},fr={-4.4,1.6,.7}},
        back={{0,{hip=-4,fore=3.4,lean=.8,nod=-.25,stow=1,fist=-1.2,palm=-.5,brow=.8,jaw=.6,r={-.6,.97,-.7,.3},l={-.6,.97,.7,.3},fl={7,1.4},fr={-4.4,1.6,.8}},0,0},{.4,{hip=-3,fore=1.6,lean=.5,nod=-.15,stow=1,fist=-.8,palm=-.2,r={-1,.85,-1.1,.2},l={-1,.85,1.1,.2},fl={5.4,1.2},fr={-3.4,1.4,.3}}},{.75,{hip=-1,lean=.16,stow=.1,r={-.4,.6,-1.15,.15},fl={3.4,.8},fr={-2.6,.9}}}}},
      roar={{.2,{hip=-3,lean=.44,nod=.4,brow=1,lid=.5,heave=1,r={-.7,.62,-1.1,.4},tool={1.4,-.1},l={-.8,.6,1,.4},fl={3.6,1.4},fr={-3,1.4}},0,0},{.36,{hip=.6,fore=.4,lean=-.26,nod=-.5,brow=.7,jaw=1,lid=-.2,palm=-.6,r={.35,.9,-1.9,.6},tool={1.6,-.5},l={.35,.9,1.9,.6},fl={3.6,1.8},fr={-3,1.8}},1.8,0},{.78,{hip=.2,fore=.9,lean=-.2,nod=-.42,brow=.8,jaw=1,lid=-.1,palm=-.6,r={.25,.92,-1.95,.6},tool={1.5,-.55},l={.25,.92,1.95,.6},fl={3.6,1.8},fr={-3,1.8}},0,0},
        more=function(C,u,g) local k=g*ease((u-.34)/.05)*ease((.86-u)/.1) C[W.side]=C[W.side]+.045*k*sin(u*95) C[W.cock]=C[W.cock]+.07*k*sin(u*95+1) C[W.jaw]=C[W.jaw]-.18*k*(1+sin(u*95)) end},
      flinch={{.16,{hip=-1.4,fore=-2.6,lean=-.26,turn=.3,side=.08,nod=-.25,brow=-.8,lid=.75,jaw=.6,palm=-.5,r={-.6,.75,-1.6,.4},tool={1.8,-.4},l={.3,.75,1.4,.6},fl={1,1,-.25,1},fr={-4.4,1.2}},0,0},{.6,{hip=-1.8,fore=-.8,lean=.24,nod=.2,brow=.8,lid=.4,l={-.8,.7,1.3,.3}}}},
      -- Both hands go to the eye. He bends, shakes his head and stamps with pain.
      hurt_eye={{.1,{hip=.4,fore=-2.6,lean=-.42,nod=-.5,brow=-1,lid=1,jaw=1,stow=.6,fist=-1.1,palm=-.5,r={.6,.7,-.9,.7},l={.6,.7,.9,.7},fl={1.6,1.2},fr={-4,1.2}},0,0},{.2,{hip=-1.6,fore=-1.8,lean=-.1,nod=-.1,brow=-1,lid=1,jaw=1,stow=1,fist=-.7,palm=.1,r={.62,.5,-.1,.7},l={.62,.5,.1,.7},fl={1.6,1.2},fr={-4,1.2}}},{.36,{hip=-4.6,fore=.6,lean=.62,nod=.3,turn=.2,brow=-1,lid=1,jaw=.7,stow=1,fist=-.7,palm=.1,r={.5,.48,-.1,.7},l={.5,.48,.1,.7},fl={2.6,1.4},fr={-3,1.6}}},{.5,{hip=-2.4,fore=-1,lean=.2,nod=-.2,turn=-.3,cock=.2,brow=-1,lid=1,jaw=1,stow=1,fist=-.7,palm=.1,r={.62,.5,-.1,.7},l={.62,.5,.1,.7},fl={2.6,1.4},fr={-1,1.8,-.2,4}}},{.62,{hip=-3.8,fore=.4,lean=.5,nod=.2,turn=.25,cock=-.2,brow=-1,lid=1,jaw=.8,stow=1,fist=-.7,palm=.1,r={.5,.48,-.1,.7},l={.5,.48,.1,.7},fl={2.6,1.4},fr={-1,1.8}}},{.8,also(blind,{hip=-2.4,lean=.36,jaw=.4,r={.3,.6,-.8,.5}})},{1,blind,0,0},
        more=function(C,u,g) local k=g*ease((u-.2)/.06)*ease((.78-u)/.1) C[W.gaze]=C[W.gaze]+.16*k*sin(u*60) C[W.cock]=C[W.cock]+.08*k*sin(u*60+1) end},
      blind={enter={{.5,also(blind,{hip=-1,lean=.16,r={-.2,.7,-1.2,.3},l={.3,.55,.4,.5}})},{1,blind}},
        stay=listen,
        go={{0,feel(-2,0,-1)},{1/4,feel(-.8,1,0)},{2/4,feel(-2,0,1)},{3/4,feel(-.8,-1,0)}}},
      -- He wipes the eye and blinks. Then he sees again, and he is angry.
      clear={{0,blind,0,0},{.16,{hip=-2,lean=.36,nod=.24,gaze=-.1,lid=1,brow=-.4,stow=1,fist=-.8,palm=.1,r={-.9,.85,-1.3,.2},l={.42,.56,.02,.8},fl={3,1},fr={-2.6,1}}},{.42,{hip=-2,lean=.36,nod=.24,gaze=-.1,lid=1,brow=-.4,stow=1,fist=-.8,palm=.1,r={-.9,.85,-1.3,.2},l={.42,.56,.02,.8},fl={3,1},fr={-2.6,1}}},{.52,{hip=-1,lean=.16,nod=0,lid=.45,brow=-.8,stow=1,fist=-.6,r={-1.1,.85,-1.3,.2},l={.1,.68,.7,.6}}},{.57,{hip=-1,lean=.14,nod=0,lid=1,brow=-.4,stow=1,fist=-.6,r={-1.1,.85,-1.3,.2},l={0,.7,.8,.6}}},{.63,{hip=-1,lean=.12,nod=-.05,lid=.2,brow=-.8,stow=1,fist=-.6,r={-1.1,.85,-1.3,.2},l={-.2,.72,.9,.5}}},{.68,{hip=-1,lean=.12,nod=-.05,lid=1,brow=-.4,stow=1,fist=-.5,r={-1.1,.85,-1.3,.2},l={-.3,.74,1,.4}}},{.76,{hip=.2,lean=0,nod=-.2,lid=-.2,brow=-1,jaw=.3,stow=.8,r={-.9,.8,-1.2,.2},l={-.5,.78,1.1,.4}},0,0},{.9,{hip=-1.4,lean=.24,nod=-.05,lid=.1,brow=1,stow=.1}},
        more=function(C,u,g) local k=g*ease((u-.12)/.05)*ease((.46-u)/.05)*sin(u*88) C[W.lq]=C[W.lq]+1.5*k C[W.cock]=C[W.cock]+.05*k end},
      -- The free arm sweeps over the ground, to the left and back to the right.
      grope={mark=.5,{0,blind,0,0},{.22,also(blind,{hip=-6,fore=.8,lean=.98,turn=-.6,nod=-.25,gaze=-.5,cock=-.1,r={-1.05,.98,-1.9,.2},l={.5,.52,.02,.5},fl={4.4,2},fr={-2.6,2}}),0,0},{.5,also(blind,{hip=-6.6,fore=1.6,lean=1.08,turn=.1,nod=-.3,gaze=0,cock=0,r={-1.12,1,-.6,.2},l={.5,.52,.02,.5},fl={4.4,2},fr={-2.6,2}})},{.66,also(blind,{hip=-6,fore=1.2,lean=1,turn=.62,nod=-.25,gaze=.45,cock=.1,r={-1.05,.98,.5,.2},l={.5,.52,.02,.5},fl={4.4,2},fr={-2.6,2}}),0,0},{.84,also(blind,{hip=-3.6,lean=.6,gaze=-.1,r={-.7,.9,-.9,.3},l={.5,.52,.02,.5}})},{1,blind,0,0}},
      -- He lifts the jar, empties it with four gulps, throws it over his shoulder and wipes his beard. The jar breaks behind him.
      drink={{.12,{hip=-1,lean=.2,nod=.1,stow=1,jar=1,fist=-.6,r={-.6,.74,-.4,.3},l={-.6,.74,.4,.3},fl={3.4,1.2},fr={-2.6,1.2}}},{.26,{hip=-.6,lean=-.04,nod=-.25,stow=1,jar=1.2,jaw=.5,lid=.4,fist=-.6,r={.12,.8,-.44,.5},l={.12,.8,.44,.5},fl={3.4,1.2},fr={-2.6,1.2}},0,0},{.4,{hip=-.2,fore=.6,lean=-.2,nod=-.5,stow=1,jar=2,jaw=.6,lid=.9,fist=-.6,r={.5,.86,-.44,.6},l={.5,.86,.44,.6},fl={3.4,1.2},fr={-2.6,1.2}}},{.6,{hip=.2,fore=1.2,lean=-.32,nod=-.68,stow=1,jar=2,jaw=.6,lid=1,fist=-.6,r={.8,.88,-.44,.6},l={.8,.88,.44,.6},fl={3.4,1.2},fr={-2.6,1.2}},0,0},{.67,{hip=-1,lean=.12,nod=.12,stow=1,jar=1,lid=.3,fist=-.6,r={-.45,.72,-.8,.4},l={-.7,.75,.9,.3},fl={3.4,1.2},fr={-2.6,1.2}},0,0},{.75,{hip=.2,fore=-.8,lean=-.14,turn=-.35,nod=-.05,stow=1,jar=1,lid=.1,fist=-1,r={2.1,.85,-1.3,.8},l={-.9,.75,1.2,.3},fl={3.4,1.2},fr={-3,1.3}},1.6,0},
        {.84,{hip=-1,lean=.14,nod=.12,cock=.1,stow=1,lid=.5,fist=-.8,palm=.5,r={-.9,.8,-1.7,.3},l={.1,.62,-.1,.6},fl={3.4,1.2},fr={-2.6,1.2}}},{.92,{hip=-1,turn=.2,lean=.12,nod=.05,cock=-.08,stow=1,lid=.4,palm=.5,r={-1,.8,-1.4,.2},l={.1,.7,.9,.6}}},
        more=function(C,u,g) local k=g*ease((u-.38)/.05)*ease((.64-u)/.05) C[W.heave]=C[W.heave]+k*(.8+.8*sin(u*74)) C[W.nod]=C[W.nod]+.04*k*sin(u*74) end},
      sleep={enter={{.35,{hip=-4,fore=-1.4,lean=.5,nod=.1,lid=.5,stow=1,fist=-.6,r={-1.1,.85,-1.1,.2},l={-1.1,.85,1.1,.2},fl={5,1.6},fr={3,1.6}}},{.75,{hip=-10.2,fore=-3,lean=.3,nod=.2,lid=.7,stow=1,fist=-.6,r={-1.25,.9,-1.5,.2},l={-1.25,.9,1.5,.2},fl={9.2,2.4,-.2},fr={9.2,2.4,-.2}}},{1,sleepy}},
        stay={{0,sleepy},{.4,also(sleepy,{heave=1.7,lean=-.04,nod=.16,cock=.1,jaw=.6,r={-.92,.74,-.75,.2},l={-.96,.72,.7,.2}}),0,0},{.52,also(sleepy,{heave=1.6,lean=-.03,nod=.2,jaw=.15}),0,0},{.9,also(sleepy,{heave=-.2,lean=.08,nod=.37})}}},
      wake={{0,sleepy,0,0},{.12,also(sleepy,{nod=.2,lid=.55,cock=-.1})},{.2,also(sleepy,{nod=.14,lid=1})},{.28,also(sleepy,{nod=0,lid=.15,cock=0,brow=-.4,lean=0})},{.46,also(sleepy,{lean=-.2,nod=-.35,lid=.95,jaw=1,heave=1.6,cock=0,fist=.2,palm=.6,r={1.3,.85,-1.5,.8},l={1.3,.85,1.5,.8}}),0,0},{.62,{hip=-8.6,fore=-1,lean=.5,nod=-.1,lid=.3,stow=1,fist=-.8,r={-1.3,.95,-1.3,.2},l={-1.2,.85,1.1,.2},fl={6.5,2},fr={6,2}}},{.8,{hip=-4,fore=0,lean=.5,nod=-.1,lid=.1,stow=.8,fist=-.4,r={-1,.8,-1.2,.2},l={-1.1,.85,1.2,.2},fl={3.6,1.4},fr={-1,1.4}}},{.93,{stow=.1,lean=.1}}},
      sit={enter={{.4,{hip=-4,fore=-1.4,lean=.5,nod=-.1,stow=1,fist=-.6,r={-1.1,.85,-1.1,.2},l={-1.1,.85,1.1,.2},fl={5,1.6},fr={3,1.6}}},{.8,{hip=-10.2,fore=-3,lean=.3,stow=1,fist=-.6,r={-1.2,.9,-1.5,.2},l={-1.2,.9,1.5,.2},fl={9.2,2.4,-.2},fr={9,2.5,-.2}}},{1,seated}},
        stay={{0,seated},{.22,also(seated,{heave=1,ex=.3})},{.4,also(seated,{gaze=.45,turn=.08,ex=.35})},{.55,also(seated,{gaze=.4,turn=.08,heave=1,ex=.3})},{.6,also(seated,{lid=1,gaze=.2})},{.66,also(seated,{gaze=0})},{.85,also(seated,{gaze=-.35,turn=-.08,heave=1,ex=-.3})}}},
      -- He counts his sheep: the finger and the eye go from one to the next.
      count={{.12,{gaze=.6,ex=.35,ey=.2,turn=.12,point=1,palm=.65,l={-.1,.88,1.7,.4},nod=.06},0,0},{.2,{gaze=.6,ex=.35,ey=.25,turn=.12,point=1,palm=.65,l={-.28,.9,1.7,.4},nod=.14,jaw=.3},0,0},{.32,{gaze=.3,ex=.2,ey=.2,turn=.06,point=1,palm=.65,l={-.1,.88,1.2,.4},nod=.06},0,0},{.4,{gaze=.3,ex=.2,ey=.25,turn=.06,point=1,palm=.65,l={-.28,.9,1.2,.4},nod=.14,jaw=.3},0,0},{.52,{gaze=0,ey=.2,point=1,palm=.65,l={-.1,.88,.7,.4},nod=.06},0,0},{.6,{gaze=0,ey=.25,point=1,palm=.65,l={-.28,.9,.7,.4},nod=.14,jaw=.3},0,0},{.72,{gaze=-.2,cock=.16,ey=-.2,brow=-.5,palm=.3,l={.55,.62,.5,.6},nod=-.1},0,0},{.84,{gaze=-.2,cock=.18,ey=-.25,brow=-.5,palm=.3,l={.6,.6,.45,.6},nod=-.1},0,0}},
      look={{.2,{gaze=.7,ex=.4,turn=.15,left=.8},0,0},{.42,{gaze=.75,ex=.5,turn=.16,left=.8},0,0},{.5,{gaze=.1,lid=1}},{.62,{gaze=-.7,ex=-.4,turn=-.15,left=-.8},0,0},{.85,{gaze=-.75,ex=-.5,turn=-.16,left=-.8},0,0}},
      -- He scratches his back with the club.
      scratch={{.2,{hip=-.8,lean=.02,side=.06,nod=-.12,cock=.16,lid=.5,brow=-.4,r={1.05,.66,-1,.9},tool={3.5,.1},l={-1.3,.8,1.4,.15}},0,0},{.82,{hip=-.8,lean=.02,side=.06,nod=-.12,cock=.16,lid=.5,brow=-.4,r={1.05,.66,-1,.9},tool={3.5,.1},l={-1.3,.8,1.4,.15}},0,0},
        more=function(C,u,g) local k=g*ease((u-.2)/.06)*ease((.82-u)/.06)*sin(u*46) C[W.ra]=C[W.ra]+.22*k C[W.tb]=C[W.tb]-.12*k C[W.hip]=C[W.hip]+.5*k C[W.side]=C[W.side]+.03*k C[W.lid]=C[W.lid]+.25*max(0,k) end},
      -- He sways, his arms look for a hold, and the ground shakes when he lands on his back.
      fall={{0,{}},{.1,{hip=.6,fore=-1,lean=-.3,nod=-.35,lid=-.25,brow=-1,jaw=1,palm=-.6,fist=-1,r={.6,.85,-1.7,.6},l={.8,.85,1.6,.6},fl={3,1.2},fr={-3.6,1.4}}},{.24,{hip=-1.4,left=1.2,lean=-.12,nod=.1,turn=.25,lid=-.25,brow=-1,jaw=.7,palm=-.6,fist=-1,pitch=-.08,r={1,.85,-1.7,.7},l={.2,.85,1.8,.6},fl={-1,1.6,-.2,2},fr={-5,1.8}}},{.36,{hip=-1,left=-.8,lean=-.2,nod=-.2,turn=-.2,lid=-.25,brow=-1,jaw=1,palm=-.6,fist=-1,pitch=-.24,px=-1.6,r={.9,.9,-1.8,.7},l={1.2,.9,1.6,.7},fl={-3,1.8},fr={-4,2}}},{.56,{lean=-.16,nod=-.15,lid=-.1,brow=-1,jaw=.8,palm=-.6,fist=-1,pitch=-1.6,px=2,pz=6.6,r={1.2,.95,-2.1,.7},l={1.2,.95,2.1,.7},fl={5,1.6,0,4},fr={2,1.8,0,2}},2.4,0},{.62,{lean=-.06,nod=-.3,lid=.2,brow=-1,jaw=.9,palm=-.5,fist=-1,pitch=-1.5,px=3,pz=7.6,r={1.3,.95,-2.3,.7},l={1.2,.95,2.3,.7},fl={6,1.6,0,4},fr={3,1.8,0,2}}},{.7,{lean=-.1,nod=-.1,lid=.4,brow=-.8,jaw=.6,palm=-.4,fist=-1,pitch=-1.57,px=3.4,pz=6.2,r={1.62,.97,-2.6,.5},l={1.55,.96,2.8,.5},fl={3,2.4,0,5},fr={-1.6,2,0,1}},0,0},{.86,{lean=-.1,nod=.02,cock=.25,gaze=-.2,lid=1,brow=0,jaw=.3,pitch=-1.57,px=3.4,pz=6,palm=-.1,fist=-.8,r={1.68,.97,-2.7,.5},l={1.62,.95,2.9,.5},fl={2.4,3,0,5},fr={-1.6,2,0,1}},0,0},{1,{lean=-.1,nod=.02,cock=.28,gaze=-.25,lid=1,brow=0,jaw=.25,pitch=-1.57,px=3.4,pz=5.8,palm=0,fist=-.7,r={1.7,.97,-2.7,.5},l={1.64,.95,2.9,.5},fl={2.2,3.2,0,4.8},fr={-1.6,2,0,1}},0,0}},
    }
  end
  local hurt={rest='blindRest',walk='blindWalk',run='blindWalk',lid=1,acts={count='blindHear',look='blindHear',scratch='blindHear'}}
  M.cyclops=B.plan{acts={'flinch','roar','heavy','sweep','stomp','throw','hurt_eye','blind','grope','clear','drink','sleep','wake','sit','count','look','scratch'},
    idle={{'count',3.6},{'look',3},{'scratch',2.4}},held=.9,joins={wake='sleep',grope='blind',clear='blind'},
    base=base,moves=moves,draw=draw,place=place,falls=2.1,anger=true,gait={36,56,1.9},fast=.65,face=.3,
    -- hurt_eye begins with an open eye, and clear begins with a shut one, whatever the rules say at that moment.
    state=function(p)
      if p.act=='clear' then return p.u<.45 and hurt or nil end
      return p.extra==1 and not (p.act=='hurt_eye' and p.u<.5) and hurt or nil
    end,
    measure=function(m,o) return {step=1.18,armed=true,long=20,hip=12.5,sh=24.5,shin=5.3,arm=6.9,w=1.5} end}
end
