-- The headless giant. His face is on his chest: the eyes at the breast and the mouth at the belly. He is proud, and he
-- fights a duel by the rules of a dance.
-- Movements: salute begins the duel. beat has three steps, and the axe hits the shield at the parts in the field beats of the
-- body plan. spin is the full turn on the fourth beat, open is the pose without breath after it, guard is the pose behind
-- the shield, and honour is the pose on one knee with the axe on the ground.
-- The rhythm: in a dance of T seconds the blows on the shield have the distance T/3, and the fourth beat comes T/6 after the
-- end of the dance. So G.act(m,'beat',2.4) and then G.act(m,'spin',1.4,.4) have one rhythm of .8 seconds.
local sin,cos,pi,max,min,abs,floor,sqrt,atan2=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt,math.atan2
local TAU=2*pi
local HIP,CHEST,THIGH,SHIN,FOOT,ARM,FORE,HAND,TOOL,GUARD=1,3,6,8,10,12,14,16,18,19
local SKIRT,EYE,IRIS,LID,UNDER,BROW,NOSE,UPPER,LOWER,MOUTH,TONGUE,TOOTH,FANG,FINGER,TASSEL,DUST,BREATH=30,40,42,44,46,48,52,54,60,66,67,70,76,80,90,100,110
local FOLDS,CLODS,PUFFS=10,6,5
local beats={1/6,3/6,5/6}

return function(M,B)
  local W,ease,Rig=B.W,B.ease,B.kit.Rig
  local limb,ball,egg,quad,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.quad,Rig.dot,Rig.bond
  local joint,aim,spot,stretch,Z=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z
  -- The front of the belly at the height z and the side y, on the axes of the chest.
  local function front(y,z)
    local a=1-(y/8.1)^2-((z+10.2)/6.6)^2
    local b=1-(y/8.8)^2-((z+6)/8.8)^2
    return max(a>0 and 1+6.7*sqrt(a) or 0,b>0 and -.4+6.5*sqrt(b) or 0)
  end
  local function draw(s,o,m)
    local w,arm=m.w,m.arm
    local skin,pale,deep=o.skin or 0x5f7fa0,o.pale or 0x84a5bc,o.deep or 0x466082
    local gold,shine,red,red2=0xd8963a,0xffd66a,0xb8303a,0x861f30
    local bronze,bronze2,patina=0xb98142,0x94622f,0x5f8f7c
    local ink,bone=0x1a1026,0xfaf2dc
    -- Bare feet with rings of gold. The cloth lies tight on the thigh and the knee, so they have its colour.
    for i=0,1 do
      local d=1-2*i
      bond(s,THIGH+i,0,0,0,SHIN+i,0,0,0,2.2,1.9,red)
      bond(s,SHIN+i,0,0,0,SHIN+i,-.2,0,-1.3,1.9,2.2,red) bond(s,SHIN+i,-.4,0,-2.4,FOOT+i,0,0,.8,2.4,2.2,skin)
      s.node=FOOT+i
      egg(s,0,0,2.2,2.75,2.75,.8,shine) egg(s,0,0,3.7,2.95,2.95,.7,gold)
      egg(s,1.4,0,-.3,3.7,2.5,1.5,skin)
      for j=-1,1 do ball(s,4.6-abs(j)*.4+(j==-d and .4 or 0),j*1.5,-.8,j==-d and 1.25 or 1,pale) end
    end
    -- The red cloth: a ring of folds under a belt of gold.
    s.node=HIP egg(s,-.6,0,0,3.4,6.4,3.6,red2)
    for i=0,FOLDS-1 do
      local a,b=(i-.5)*TAU/FOLDS,(i+.5)*TAU/FOLDS
      local j=(i+1)%FOLDS
      quad(s,{cos(a)*6.4,sin(a)*8,2.4,HIP},{cos(b)*6.4,sin(b)*8,2.4,HIP},{0,0,0,SKIRT+j},{0,0,0,SKIRT+i},i%2==0 and red or red2)
      bond(s,SKIRT+i,0,0,0,SKIRT+j,0,0,0,.75,.75,shine)
    end
    s.node=HIP egg(s,.2,0,3,6.7,8.1,1.7,gold)
    egg(s,6.2,0,2.8,1.1,2.7,2.4,shine) egg(s,7,0,2.8,.7,1.4,1.3,0xb8303a)
    for d=-1,1,2 do egg(s,4.7,d*4.9,3,1.4,1.3,1.4,shine) end
    -- The body without a head. An empty collar lies where the neck was.
    s.node=CHEST
    egg(s,-.4,0,-6,6.5,8.8,8.8,skin)
    egg(s,1,0,-10.2,6.7,8.1,6.6,pale)
    egg(s,-1.2,0,.8,5,8.4,3.6,skin)
    for d=-1,1,2 do egg(s,-3.8,d*3.8,-3.4,3.4,4.4,5.4,deep) end
    egg(s,-.8,0,3.7,3.9,4.5,1.5,gold) egg(s,-.8,0,4.5,3,3.5,1.1,shine) egg(s,-.8,0,4.7,2.5,3,1.2,deep)
    -- Huge arms with rings.
    for i=0,1 do
      local d=1-2*i
      s.node=ARM+i egg(s,.4,0,0,5,4.7,4.8,skin)
      bond(s,ARM+i,1,0,0,FORE+i,0,0,0,4,3,skin)
      s.node=ARM+i limb(s,arm*.56,0,0,arm*.66,0,0,4,3.9,gold)
      bond(s,FORE+i,-.2,0,0,FORE+i,arm*.45,0,0,3,3.7,skin)
      bond(s,FORE+i,arm*.45,0,0,HAND+i,0,0,0,3.6,2.4,skin)
      s.node=FORE+i limb(s,arm*.6,0,0,arm*.86,0,0,3.7,3.1,gold) limb(s,arm*.7,0,0,arm*.75,0,0,3.75,3.7,shine)
      s.node=HAND+i ball(s,0,0,0,2.7,pale)
      for j=0,2 do bond(s,FORE+i,arm+1,(j-1)*1.6,0,FINGER+i*4+j,0,0,0,1.15,.95,pale) end
      bond(s,FORE+i,arm-.2,-d*1.8,0,FINGER+i*4+3,0,0,0,1.2,1,pale)
    end
    -- The eyes at the breast.
    for i=0,1 do
      local d=1-2*i
      s.node=CHEST egg(s,4,d*4,-4,2.6,3.6,3.2,deep)
      s.node=EYE+i egg(s,0,0,0,2.5,2.6,2.3,0xfff6e0)
      s.node=IRIS+i egg(s,1.9,0,0,.8,1.45,1.5,o.eye or 0xe8a020) egg(s,2.4,0,0,.5,.75,.85,ink) dot(s,2.8,.5,.7,0xffffff,2.5,2,2)
      s.node=LID+i egg(s,0,0,0,2.8,3,2.5,deep)
      s.node=UNDER+i egg(s,0,0,0,2.7,2.9,2.3,skin)
      bond(s,BROW+i,0,0,0,BROW+2+i,0,0,0,1.5,1,0x2c2a3c)
    end
    s.node=NOSE limb(s,-1,0,2,.4,0,-.4,1.1,1.6,skin) for d=-1,1,2 do ball(s,.3,d*1.5,-.6,1.05,skin) dot(s,1,d*.8,-1.4,ink,1.5,2,1) end
    -- The mouth at the belly, with lips and teeth.
    s.node=MOUTH egg(s,0,0,0,1,1,1,0x4a1020)
    s.node=TONGUE egg(s,0,0,0,1.6,3,1.1,0xc0505a)
    for i=0,4 do s.node=TOOTH+i egg(s,0,0,0,.8,i%4==0 and .85 or 1.05,i%4==0 and 1.3 or 1.1,bone) end
    for i=0,3 do s.node=FANG+i egg(s,0,0,0,.8,.95,i%3==0 and 1.5 or .9,bone) end
    for i=0,3 do bond(s,UPPER+i,0,0,0,UPPER+i+1,0,0,0,i==0 and .7 or 1,i==3 and .7 or 1,deep) bond(s,LOWER+i,0,0,0,LOWER+i+1,0,0,0,i==0 and .7 or 1.1,i==3 and .7 or 1.1,deep) end
    -- The axe: a long shaft, and one wide blade that opens like a fan.
    s.node=TOOL
    limb(s,-13,0,0,14,0,0,1,1,0x6a3a2c) ball(s,-13.6,0,0,1.5,gold) limb(s,-3,0,0,2,0,0,1.3,1.3,red2)
    limb(s,8.6,0,0,14.6,0,0,1.7,1.7,gold) ball(s,15.6,0,0,1.6,shine)
    quad(s,{9,0,1},{11.6,0,1.2},{11.6,0,9},{4.8,0,7.6},bronze,.6) quad(s,{11.6,0,1.2},{14.2,0,1},{18.4,0,7.6},{11.6,0,9},bronze2,.6)
    limb(s,4.4,0,7.2,8,0,9,.6,.9,shine) limb(s,8,0,9,15.2,0,9,.9,.9,0xfff0b8) limb(s,15.2,0,9,18.8,0,7.2,.9,.6,shine)
    limb(s,11.6,0,-1.4,11.6,0,-3.6,1.1,.6,gold)
    bond(s,TOOL,8,0,0,TASSEL,0,0,0,.7,1.1,0xd83a40) bond(s,TASSEL,0,0,0,TASSEL+1,0,0,0,1.1,1.6,0xd83a40)
    -- The long shield of bronze. A ridge runs down its middle.
    s.node=GUARD
    local rows={{9.8,3.6},{5.2,5},{-5.4,5},{-10,2.6}}
    for i=1,3 do
      local a,b=rows[i],rows[i+1]
      for d=-1,1,2 do quad(s,{1.5,0,a[1]},{0,d*a[2],a[1]},{0,d*b[2],b[1]},{1.5,0,b[1]},d==1 and bronze or bronze2) limb(s,0,d*a[2],a[1],0,d*b[2],b[1],.85,.85,shine) end
    end
    limb(s,0,-3.6,9.8,0,3.6,9.8,.85,.85,shine) limb(s,0,-2.6,-10,0,2.6,-10,.85,.85,shine)
    egg(s,1.4,0,0,1.6,3.3,3.3,patina) egg(s,2.2,0,0,1.3,2.1,2.1,shine)
    for d=-1,1,2 do for e=-1,1,2 do egg(s,1.1,d*2.6,e*5.4,.7,.9,.9,shine) end end
    limb(s,-1.2,0,-3,-1.2,0,3,.8,.8,0x5a3626)
    for i=0,CLODS-1 do s.node=DUST+i egg(s,0,0,0,1,1,.8,i%2==0 and 0x9a7a58 or 0x7a5c42) end
    B.cloud(s,BREATH,PUFFS,0xd8e4ee)
  end
  -- The angle of the full turn: a small turn back, and then once around with the axe.
  local TURN,DONE=.34,.64
  local function whirl(p)
    if p.act~='spin' then return 0 end
    local u,at=p.u,p.at or 1
    if at<1 and not p.free then u=u<at and u/at*TURN or TURN+(u-at)/(1-at)*(1-TURN) end
    if u<TURN then return -.55*ease(u/TURN*1.3)*min(1,p.k) end
    if u>=DONE then return TAU end
    local v=(u-TURN)/(DONE-TURN)
    -- The turn starts fast and comes to rest.
    v=1-(1-v)*(1-v)*(1+.6*v)
    return -.55+(TAU+.55)*v
  end
  -- The parts of each movement at which a foot or the axe throws dust, and its size.
  local dust={beat={beats[1],.7,beats[2],.8,beats[3],1.3},stomp={.55,1.3},heavy={.55,1},honour={.2,.6}}
  -- The parts of a leg under the cloth: the node, a place on its axes forward and up, and the size.
  local parts={{SHIN,0,0,2.7},{THIGH,0,0,2.6},{SHIN,-.4,-2.4,2.9},{FOOT,0,3.2,3},{FOOT,1.6,-.4,2.2},{FOOT,-1.6,.4,1.7}}
  -- The hem: the place of each fold from the hip, and its place at the belt. The lists have the folds of each side in order.
  local HX,HY,HZ,BX,BY={},{},{},{},{}
  for i=0,FOLDS-1 do local a=(i-.5)*TAU/FOLDS HX[i],HY[i],HZ[i],BX[i],BY[i]=0,0,0,cos(a)*6.4,sin(a)*8 end
  local FRONT,BACK,LEFT,RIGHT={8,9,0,1,2,3},{8,7,6,5,4,3},{5,4,3,2,1},{6,7,8,9,0}
  local moved
  -- Push the hem out until a part of a leg is under the cloth. way is the direction on the axis P, q is the place on the
  -- other axis Q, z is the height, and r is the size of the part.
  local function under(list,P,Q,BP,BQ,way,p,q,z,r)
    local last=#list-1
    local a,b,fa,fb,qa,qb
    for j=1,last do
      a,b=list[j],list[j+1]
      fa,fb=(2.4-z)/(2.4-HZ[a]),(2.4-z)/(2.4-HZ[b])
      qa,qb=BQ[a]+(Q[a]-BQ[a])*min(1,fa),BQ[b]+(Q[b]-BQ[b])*min(1,fb)
      if q<=qb then break end
    end
    local wide=max(1,qb-qa)
    local t=max(0,min(1,(q-qa)/wide))
    local f=fa*(1-t)+fb*t
    -- The belt hides a part that is high, and a part below the hem is bare.
    local much=min(1,(f-.2)/.25,(1.35-f)/.2)
    if much<=0 then return end
    local pa,pb=BP[a]+(P[a]-BP[a])*min(1,fa),BP[b]+(P[b]-BP[b])*min(1,fb)
    local gq,gz=min(1,abs(pb-pa)/wide),min(1.2,abs((P[a]-BP[a])/(2.4-HZ[a])*(1-t)+(P[b]-BP[b])/(2.4-HZ[b])*t))
    local need=way*p+r*sqrt(1+gq*gq+gz*gz)-way*(pa*(1-t)+pb*t)
    if need<=0 then return end
    moved=true
    -- The folds beside it follow.
    need=way*need*much/max(.3,(1-t)*max(0,1-abs(Q[a]-q)/10)+t*max(0,1-abs(Q[b]-q)/10))/max(.5,min(1,f))
    for i=1,last+1 do local j=list[i] P[j]=max(-15,min(15,P[j]+need*max(0,1-abs(Q[j]-q)/10))) end
  end
  -- Move a fold by the part k toward its place on the ground.
  local function lie(k,i,x,y,z) HX[i],HY[i],HZ[i]=HX[i]+(x-HX[i])*k,HY[i]+(y-HY[i])*k,HZ[i]+(z-HZ[i])*k end
  -- The puffs of a breath: the place before the mouth, beside it and above it, the size, and the time at which the puff
  -- starts to get small.
  local cloud={{0,0,0,2.1,.5},{-.8,2.2,.5,1.8,.44},{-.6,-2.1,.9,1.7,.54},{.4,.9,1.9,1.6,.6},{-2.2,-.5,-1,1.3,.3}}
  -- The ends of the axe on its own axes.
  local blade={{18.8,7.8},{15.2,9.8},{8,9.8},{4.4,7.8},{15.6,-1.6},{11.6,-4.2}}
  local function place(s,p,C,D)
    local m,w=s.m,s.m.w
    local G=B.GROUND
    local arm=m.arm
    local step,gait=TAU*p.step,min(1,p.pace)*(1-p.fall)
    local act,u=p.act,p.u or 0
    local heave=C[W.heave]
    if heave~=0 then stretch(CHEST,1+.06*heave,1+.045*heave,1+.03*heave) end
    -- The eyes. With a foe they stay on him while the body turns.
    local a,b=B.along(CHEST,0) local e,f=B.along(CHEST,1) local g=B.along(CHEST,2)
    local foe=(p.anger or 0)*(1-min(1,p.fall*4))
    if act=='spin' then foe=0 end
    local ex=(C[W.ex]+C[W.gaze])*(1-foe)+max(-.6,min(.6,atan2(e,a-.12*g)))*foe
    local ey=C[W.ey]*(1-foe)-max(-.45,min(.45,g-.1))*foe
    local shut,jaw,smile,brow=max(-.2,min(1,C[W.lid])),max(0,C[W.jaw]),C[W.smile],C[W.brow]
    -- The open mouth pushes the nose and the lower lids up.
    local push=.9*max(0,jaw-.2)
    for i=0,1 do
      local d=1-2*i
      spot(EYE+i,CHEST,4.6,d*4,-4+.4*push)
      joint(IRIS+i,EYE+i,0,0,0,ex-d*.06,ey,0)
      spot(LID+i,EYE+i,-1.4+1.4*shut,0,1.65*(1-shut)+.3*shut) spot(UNDER+i,EYE+i,-1.3+1.1*shut,0,(-1.75+.5*push+.5*max(0,smile))*(1-shut)-.35*shut)
      if shut>.93 then Z[IRIS+i]=0 end
      local lift=1.5*C[W.lift]
      spot(BROW+i,CHEST,6.7,d*1.5,-1.1-1.3*brow-.3*shut+lift*.8) spot(BROW+2+i,CHEST,4.9,d*7,-1.2+.7*brow-.3*shut+lift)
    end
    spot(NOSE,CHEST,6.5+.3*push,0,-7.2+1.1*push) if jaw>.7 then stretch(NOSE,1,1,1-.25*(jaw-.7)/.3) end
    -- The mouth. top and low are the heights of the lips at the middle.
    local mid=-10.1-.5*jaw
    local top,low=mid+.75+3.5*jaw,mid-.75-3.9*jaw
    local wide=5.6+.7*max(0,smile)-.5*jaw
    local cy=mid+.3+1.5*smile
    spot(MOUTH,CHEST,front(0,mid)-2.7,0,(top+low)/2) stretch(MOUTH,3+.2*jaw,wide*.96,max(.5,(top-low)/2+.15))
    Z[TONGUE]=jaw>.35 and 1 or 0 spot(TONGUE,CHEST,front(0,low+1.4)-.9,0,low+1.7)
    for i=0,4 do
      local v=(i-2)/2
      local k=1-abs(v)^2.2
      local y=v*wide
      local z=cy+(top-cy)*k spot(UPPER+i,CHEST,front(y,z)+.1,y,z)
      z=cy+(low-cy)*k spot(LOWER+i,CHEST,front(y,z)+.1,y,z)
    end
    for i=0,4 do
      local y=(i-2)*1.95
      local k=1-abs(y/wide)^2.2
      local z=cy+(top-cy)*k-.75
      spot(TOOTH+i,CHEST,front(y,z)+.15,y,z)
    end
    for i=0,3 do
      local y=(i-1.5)*2.1
      local k=1-abs(y/wide)^2.2
      local z=cy+(low-cy)*k+.75
      spot(FANG+i,CHEST,front(y,z)+.05,y,z)
      if jaw<.22 then Z[FANG+i]=0 end
    end
    -- The fingers.
    for i=0,1 do
      local d=1-2*i
      local close=max(-.2,min(1,i==0 and 1+C[W.palm] or 1+C[W.fist]))
      for j=0,2 do spot(FINGER+i*4+j,FORE+i,arm+5-2.7*close,(j-1)*(2.2-.7*close),-2.4*close) end
      spot(FINGER+i*4+3,FORE+i,arm+2.7-.3*close,-d*(4-2.3*close),-2.3*close)
    end
    -- The red cloth lies on the thighs, and it flies out in a turn.
    local round=0
    if act=='spin' and u>.3 and u<.9 then round=ease((u-.32)/.1)*ease((.9-u)/.22)*p.k end
    local hx,hy,hz=B.where(HIP)
    local lx=B.where(SHIN) local rx=B.where(SHIN+1)
    local fx,fy,fz=B.where(FOOT) local gx,gy,gz=B.where(FOOT+1)
    -- It lies on the ground behind a man who kneels, and flat on the legs of a dead one.
    local kneel,flat=max(0,9.6-hz)*(1-p.fall),ease((p.fall-.56)/.2)
    -- The hem goes up on a foot that rises in front of the body.
    local lup,rup=max(0,min(7.4,(fz-2.4)*1.4))*ease((fx-hx+1)/3),max(0,min(7.4,(gz-2.4)*1.4))*ease((gx-hx+1)/3)
    for i=0,FOLDS-1 do
      local a=(i-.5)*TAU/FOLDS
      local c,e=cos(a),sin(a)
      local side=max(0,min(1,.5+e*.7))
      local kx=rx+(lx-rx)*side-hx
      -- The knee takes the fold with it.
      local push=max(-2.6,min(5,kx*(c>0 and .7 or .5)))
      if c<0 then push=push+1.5*c*kneel end
      local wave=.5*sin(step*2+i*1.9)*gait
      local y=e*(10.4+3.9*round)+wave
      local up=ease(c*1.4+.8)*max(lup*(1-ease((abs(y+hy-fy)-4)/8)),rup*(1-ease((abs(y+hy-gy)-4)/8)))
      HX[i],HY[i]=c*(8.2+4.7*round)+push*(1-round),y
      HZ[i]=max(1.4-hz,-7.6+up*(1-flat)+4.6*round+wave*.6+.5*sin(a*3)*round)
    end
    -- The knee of a leg that goes high gets thin, so it does not come through the cloth.
    for i=0,1 do
      local _,_,z=B.where(SHIN+i)
      Z[SHIN+i]=1-.8*ease((z-hz+4.8)/2)*(1-flat)
    end
    if flat==0 then
      -- The second pass is only for a hem that moved.
      moved=false
      for pass=1,2 do if pass==1 or moved then for i=0,1 do for j=1,#parts do
        local q=parts[j]
        local x,y,z=B.where(q[1]+i)
        local ax,ay,az=B.along(q[1]+i,0) local bx,by,bz=B.along(q[1]+i,2)
        -- The second part is the middle of the thigh.
        if j==2 then local a,b,c=B.where(SHIN+i) x,y,z=(x+a)/2,(y+b)/2,(z+c)/2 end
        x,y,z=x+ax*q[2]+bx*q[3]-hx,y+ay*q[2]+by*q[3]-hy,z+az*q[2]+bz*q[3]-hz
        -- A knee that goes up is above the cloth.
        local r=q[4]-3*round-(j<3 and max(0,z+3)*.7 or 0)
        if abs(x)+r>3.6 then if x>0 then under(FRONT,HX,HY,BX,BY,1,x,y,z,r) else under(BACK,HX,HY,BX,BY,-1,x,y,z,r) end end
        if abs(y)+r>6.2 then if y>0 then under(LEFT,HY,HX,BY,BX,1,y,x,z,r) else under(RIGHT,HY,HX,BY,BX,-1,y,x,z,r) end end
      end end end end
    end
    -- On a man who lies on his back, the hem lies over both legs and on the ground beside and between them.
    if flat>0 then
      local floor=1-B.height(HIP,0,0,0)
      for i=0,1 do
        local x,y,z=B.where(SHIN+i)
        x,y,z=x-hx,y-hy,max(-8.4,z-hz-1)
        local d=1-2*i
        lie(flat,1-i,floor+4.6,d*1.4,z+.6) lie(flat,2+i*7,x+3.3,y,z) lie(flat,3+i*5,floor,y+d*4.2,z+.4) lie(flat,4+i*3,floor,d*6,z+.8) lie(flat,5+i,floor,d*2.4,z+1)
      end
    end
    for i=0,FOLDS-1 do spot(SKIRT+i,0,hx+HX[i],hy+HY[i],hz+HZ[i]) end
    -- The shield keeps its own direction, and it does not go into the ground.
    local x,y,z=B.where(HAND)
    local sa,sb,sc=C[W.sa],C[W.sb],C[W.sc]
    local fall=p.fall
    local out=1.6
    x,y,z=x+out*cos(sa),y+out*sin(sa),z-C[W.sag]
    z=max(z,(10.6*abs(cos(sb))*abs(cos(sc))+4*abs(sin(sc))+1.4*abs(sin(sb)))*min(1,cos(C[W.pitch])+.001))
    joint(GUARD,0,x,y,z,sa,sb,sc)
    -- The axe on the ground in front of him.
    local stow=C[W.stow]
    if stow>0 then
      local x,y,z=B.where(TOOL,G)
      local u,v,q=B.along(TOOL,0,G)
      local k=ease(stow)
      aim(TOOL,G,x+(15-x)*k,y+(5-y)*k,z+(1.2-z)*k,u+(.1-u)*k,v+(-1-v)*k,q*(1-k))
      if k>.5 then joint(TOOL,TOOL,0,0,0,0,0,1.5*(k-.5)*2) end
    end
    -- The blade stays above the ground. A great blow drives it in.
    if fall==0 then B.raise(TOOL,blade,.4-(act=='heavy' and B.landed() and 2.9*p.k or 0)) end
    if fall>0 then
      -- The shield slides down beside him, and the axe comes to rest at his right hand.
      local x,y,z=B.where(GUARD,G)
      local a=ease((fall-.1)/.22)
      joint(GUARD,G,x+(1-x)*a,y+(18-y)*a,z+(1.4-z)*a,sa+(.5-sa)*a,sb+(-1.5-sb)*a,sc*(1-a))
      x,y,z=B.where(TOOL,G)
      local u,v,q=B.along(TOOL,0,G)
      a=ease((fall-.5)/.24)
      aim(TOOL,G,x+(-6-x)*a,y+(-18-y)*a,z+(1.2-z)*a+5*a*(1-a),u+(-.98-u)*a,v+(-.16-v)*a,q*(1-a)+.02) joint(TOOL,TOOL,0,0,0,0,0,1.5*a)
    end
    -- The tassel of the axe hangs down.
    do
      local x,y,z=B.where(TOOL)
      local a,b,c=B.along(TOOL,0)
      x,y,z=x+a*8,y+b*8,z+c*8
      local sx=max(-2.5,min(2.5,(D[W.tb]-C[W.tb])*3+(D[W.fore]-C[W.fore])*.4))+gait*.8*sin(step*2-1)
      local sy=max(-2.5,min(2.5,(D[W.te]-C[W.te]+D[W.turn]-C[W.turn])*3))+3*round
      spot(TASSEL,0,x+sx*.5,y+sy*.5,max(1.2,z-2.4)) spot(TASSEL+1,0,x+sx*1.3,y+sy*1.3,max(1,z-5.2+.35*(sx*sx+sy*sy)*.5))
    end
    -- Dust under a foot that stamps.
    local list,q,big=p.fall==0 and act and dust[act],0,1
    if list then
      local at=p.at or 1
      for i=1,#list,2 do
        local t=list[i]
        if act~='beat' and act~='honour' and at<1 and not p.free then t=at end
        if u>=t and u<t+.16 then q,big=(u-t)/.16+.02,list[i+1] end
      end
    end
    local fx,fy=B.where(FOOT,G)
    if act=='stomp' or act=='beat' and u>.4 and u<.72 then fx,fy=B.where(FOOT+1,G) elseif act=='heavy' then fx,fy=B.where(TOOL,G) local a,b=B.along(TOOL,0,G) fx,fy=fx+a*12,fy+b*12 end
    for i=0,CLODS-1 do
      local a=i*TAU/CLODS+.4
      local r=3+(8+i%3*2)*q*big
      spot(DUST+i,G,fx+1+cos(a)*r,fy+sin(a)*r,max(.8,(5+i%3*3)*4*q*(1-q)*.7*big))
      Z[DUST+i]=q>0 and p.k*big*(1+.4*(i%3))*min(1,q*6)*(1-.7*q) or 0
    end
    -- He has no breath left: with each breath a cloud comes out of the mouth. It gets wide, goes up and breaks into puffs.
    local x,y,z=B.where(MOUTH)
    local v=act=='open' and p.k>.8 and p.pace==0 and ((p.time-.2)%1)/.62 or 1
    local t=1-(1-v)^2
    for i=1,PUFFS do
      local c=cloud[i]
      local size=v<1 and c[4]*(.35+.65*min(1,v*4))*(1-ease((v-c[5])/.4)) or 0
      if size>.3 then
        spot(BREATH+i-1,0,x+3+(8.5+c[1])*t,y+c[2]*(.35+1.1*t),z+.3+4.5*v*v+c[3]*(.35+.9*t)) Z[BREATH+i-1]=size
      else Z[BREATH+i-1]=0 end
    end
  end
  local base={hip=-.5,lean=-.05,jaw=.08,r={-1.12,.9,-1.62,.35},tool={1.5,-.08,0},l={-1.2,.8,1.75,.35},shield={.72,.03,0},sag=3,fl={2.4,1.8},fr={-2,2.2}}
  local function moves(o)
    local function also(t,more) local q={} for k,v in pairs(t) do q[k]=v end for k,v in pairs(more) do q[k]=v end return q end
    -- He walks as he dances: the knees go high, and the body turns with each step.
    local function stride(hip,side,arm) return {hip=hip,left=1.5*side,roll=-.05*side,side=-.03*side,lean=.02,turn=.12*arm,brow=.3,r={-1+.1*arm,.88,-1.6,.35},tool={1.42+.06*arm,-.08,0},l={-1-.14*arm,.78,1.6,.35},shield={.62+.1*arm,.03,.03*side},sag=2} end
    -- He runs upright, so the face on his chest looks at the foe.
    local function rush(hip,side,arm) return {hip=hip,left=1.3*side,roll=-.05*side,side=-.03*side,lean=-.05,turn=.13*arm,brow=1,jaw=.4,lid=.1,r={-.35+.14*arm,.86,-1.85,.5},tool={1.3+.12*arm,-.3,0},l={-.85-.2*arm,.8,1.6,.4},shield={.66+.1*arm,.04,.05*side},sag=1.2} end
    local cover={hip=-3,fore=.4,lean=.1,brow=1,lid=.2,l={-.74,.98,.02,.4},shield={0,-.05,0},sag=3.6,r={-.7,.7,-1.6,.6},tool={1.9,-.45,0},fl={4.6,1.8},fr={-4,2.4}}
    -- Both arms hang down. The blade lies on the ground, the shield stands beside him, and nothing covers the face.
    local spent={hip=-3,fore=.8,lean=.3,brow=-.8,lift=.2,lid=.4,jaw=.45,heave=.4,l={-1.36,.97,1.9,.1},shield={1.35,.22,.1},sag=3.4,r={-1.3,.97,-1.75,.1},tool={-.62,-.55,.5},slip=1,fl={3.6,2.4},fr={-3,2.8}}
    local humble={hip=-7.6,fore=1.4,lean=.52,brow=-.35,lid=1,jaw=.04,stow=1,fist=-.7,r={-1.1,.72,-.75,.25},l={-1.2,.86,1.35,.2},shield={.75,.02,0},sag=2.6,fl={6.6,2},fr={-6,2,1.3}}
    local function wait(toes,eye) return {hip=-1.1,left=2.2,side=-.1,roll=.03,turn=.14,lean=-.1,heave=.6,ex=eye,brow=.5,lid=.12,r={-1,.82,-1.8,.4},tool={1.4,-.2,0},l={-1.24,.84,1.7,.3},shield={.8,.06,.06},fr={-1.6,3,toes}} end
    -- One beat of the dance: the axe is out at the right side, then its flat side hits the shield.
    local function out(side,big) return {hip=.4+.6*big,left=-1.4*side,roll=.07*side,lean=-.1*big,turn=-.34,brow=.3,lift=.5,jaw=.16+.2*big,smile=.4,r={.1+.2*big,.84,-1.62,.6},tool={1,-.66,0},l={-.72,.86,1.95,.5},shield={.85,-.03,-.08*side},sag=1,fl=side>0 and {4,1.6,-.3,6+3*big} or {1.4,1.6},fr=side<0 and {4,2,-.3,6+3*big} or {-1.4,2}} end
    local function hit(side,big) return {hip=-2.6-1.8*big,left=1.2*side,roll=-.05*side,lean=.1+.14*big,turn=.2,brow=.9,jaw=.3+.5*big,smile=.2,r={-.32,.86,-.72,.5},tool={-.42,1.12,0},slip=2,l={-.42,.77,.72,.45},shield={.12,.06,.06*side},sag=.2,fl=side>0 and {4.6,2} or {-1.6,1.8},fr=side<0 and {4.6,2.4} or {-2.4,2.4}} end
    return {
      rest={{0,{}},{.18,{hip=-.8,heave=.8}},{.36,{ex=.35}},{.5,{ex=.35,heave=.8,hip=-.8}},{.62,{ex=-.1}},{.68,{lid=.1}},{.72,{lid=1}},{.76,{lid=.05,ex=-.3}},{.88,{ex=-.3,heave=.4}}},
      -- With a foe, the shield stays low at his left side, so the foe sees both eyes over it.
      alert={{hip=-2.2,lean=.02,turn=-.1,brow=1,lid=.14,l={-.85,.86,1.5,.4},shield={.5,-.04,0},sag=2.6,r={-.3,.72,-1.72,.6},tool={1.32,-.46,0},fl={4.2,1.8},fr={-3.8,2.4}}},
      walk={{0,stride(-1.4,0,-1)},{1/4,stride(.8,1,0)},{2/4,stride(-1.4,0,1)},{3/4,stride(.8,-1,0)}},
      run={{0,rush(-1.8,0,-1)},{1/4,rush(.4,1,0)},{2/4,rush(-1.8,0,1)},{3/4,rush(.4,-1,0)}},
      -- A cut from above, and one with the edge of the shield.
      blow={{
        {hip=-.6,fore=-1.4,lean=-.12,turn=-.6,yaw=-.2,brow=1,r={1.5,.88,-1.3,.8},tool={2.3,-.4,0},l={-.6,.8,.7,.4},shield={.2,0,0},sag=.6,fl={4.4,1.8},fr={-3.8,2.4}},
        {hip=-3.6,fore=2.6,lean=.4,turn=.45,brow=1,jaw=.45,r={-.45,.98,-.55,.4},tool={-.35,.2,0},l={-1,.8,1.5,.4},shield={.9,0,0},sag=.6,fl={6.6,1.8},fr={-4.6,2.4,.4}},
        {hip=-3.2,fore=2,lean=.36,turn=.65,brow=1,jaw=.2,r={-.85,.92,.1,.4},tool={-.35,.6,0},l={-1.1,.8,1.6,.4},shield={1.1,0,0},sag=.6,fl={6.2,1.8},fr={-4.6,2.4,.3}}},{
        {hip=-1.6,fore=-1,lean=.02,turn=.75,brow=1,l={-.5,.55,1.3,.4},shield={1.25,0,0},sag=.4,r={-.5,.76,-1.7,.5},tool={1.4,-.3,0},fl={3,1.8},fr={-2.6,2.4}},
        {hip=-2.8,fore=2.2,lean=.2,turn=-.4,brow=1,jaw=.45,l={-.25,.98,.1,.5},shield={-.3,-.1,0},sag=.2,r={-.8,.8,-1.9,.5},tool={1.6,-.5,0},fl={6,1.8},fr={-4,2.4,.4}},
        {hip=-2.4,fore=1.4,lean=.14,turn=-.6,brow=1,jaw=.2,l={-.3,.9,-.15,.5},shield={-.6,-.06,0},sag=.4,r={-.8,.8,-1.9,.5},tool={1.6,-.5,0},fl={5.4,1.8},fr={-4,2.4,.3}}}},
      heavy={up={{.55,{hip=.4,fore=-1.8,lean=-.24,turn=-.4,brow=1,jaw=.2,r={1.8,.94,-1,.8},tool={2.5,-.1,0},l={-.35,.85,.8,.4},shield={.3,-.08,0},sag=.4,fl={4.6,1.8},fr={-4,2.4}},0,0},{1,{hip=1.2,fore=-2.6,lean=-.34,turn=-.5,brow=1,jaw=.4,r={2,.97,-.95,.8},tool={2.95,-.1,0},l={-.25,.88,.8,.4},shield={.3,-.12,0},sag=.4,fl={5,1.8,-.2,1.4},fr={-4,2.4,.4}}}},
        hit={hip=-5.4,fore=3.8,lean=.72,turn=.35,brow=1,jaw=.8,r={-.72,1,-.45,.3},tool={-.6,.05,0},slip=2,l={-1.1,.85,1.7,.4},shield={1.2,.1,0},sag=.8,fl={7.4,2},fr={-5.6,2.4,.7}},
        back={{0,{hip=-5.9,fore=3.8,lean=.8,turn=.38,brow=1,jaw=.6,r={-.78,1,-.45,.3},tool={-.66,.05,0},slip=2,l={-1.1,.85,1.7,.4},shield={1.2,.1,0},sag=.8,fl={7.4,2},fr={-5.6,2.4,.7}},0,0},{.14,{hip=-5.1,fore=3.6,lean=.7,turn=.35,brow=1,jaw=.35,r={-.72,1,-.45,.3},tool={-.56,.05,0},slip=2,l={-1.1,.85,1.7,.4},shield={1.2,.1,0},sag=.8,fl={7.4,2},fr={-5.6,2.4,.6}}},{.4,{hip=-5.2,fore=3.4,lean=.72,turn=.3,brow=.8,jaw=.3,heave=1,r={-.76,1,-.5,.3},tool={-.62,.05,0},slip=2,l={-1.1,.85,1.6,.4},shield={1.1,.1,0},sag=1,fl={7.4,2},fr={-5.6,2.4,.6}},0,0},{.76,{hip=-2,fore=.8,lean=.18,r={-.6,.8,-1.4,.4},tool={.9,-.1,0},l={-.9,.8,1.1,.4},shield={.6,0,0},sag=1.4,fl={4,1.8},fr={-3.4,2.4,.1}}}}},
      -- The whole weight goes behind the shield.
      bash={up={{.6,{hip=-3.2,fore=-2.4,lean=.1,turn=.5,yaw=.2,brow=1,l={-.9,.42,.7,.5},shield={.35,-.06,0},sag=.8,r={-.7,.75,-1.8,.5},tool={1.5,-.5,0},fl={2.4,1.8,-.2,1.6},fr={-5,2.4,.1}},0,0},{1,{hip=-3.8,fore=-3.2,lean=.14,turn=.65,yaw=.28,brow=1,jaw=.2,l={-.9,.36,.7,.5},shield={.4,-.06,0},sag=.8,r={-.7,.75,-1.8,.5},tool={1.5,-.55,0},fl={2.4,1.8,-.3,2.4},fr={-5,2.4,.1}}}},
        hit={hip=-3,fore=4.6,lean=.28,turn=-.42,yaw=-.2,brow=1,jaw=.7,l={-.3,.98,.3,.5},shield={0,-.18,0},sag=1,r={-1,.8,-1.9,.5},tool={1.7,-.6,0},fl={9.4,1.8},fr={-6,2.4,.8}},
        back={{0,{hip=-3.2,fore=4.8,lean=.32,turn=-.46,yaw=-.22,brow=1,jaw=.5,l={-.28,1,.25,.5},shield={-.04,-.22,0},sag=1,r={-1,.8,-1.9,.5},tool={1.7,-.6,0},fl={9.4,1.8},fr={-6,2.4,.8}},0,0},{.45,{hip=-2.6,fore=2.2,lean=.16,turn=-.15,brow=.8,heave=.6,l={-.6,.8,.6,.4},shield={.2,-.08,0},sag=1.4,r={-.9,.8,-1.7,.4},tool={1.5,-.3,0},fl={6.6,1.8},fr={-4.8,2.4,.4}}}}},
      sweep={up={{.6,{hip=-2.6,lean=.06,turn=-.95,yaw=-.45,brow=1,r={-.55,.88,-2,.4},tool={-.02,-1.1,1.5},l={-.6,.7,.4,.4},shield={-.1,0,0},sag=.8,fl={4.6,2},fr={-4,2.6,.1}},0,0},{1,{hip=-3.2,lean=.08,turn=-1.15,yaw=-.55,brow=1,jaw=.2,r={-.55,.92,-2.1,.4},tool={-.02,-1.3,1.5},l={-.6,.7,.3,.4},shield={-.2,0,0},sag=.8,fl={4.6,2},fr={-4,2.6,.1}}}},
        hit={hip=-4,fore=1.6,lean=.2,turn=.05,brow=1,jaw=.7,r={-.42,1,-.6,.3},tool={-.12,.05,1.5},l={-1,.8,1.6,.4},shield={1,0,0},sag=.8,fl={5,2},fr={-4.4,2.6,.4}},
        back={{0,{hip=-3.6,fore=1.2,lean=.14,turn=1.1,yaw=.5,brow=1,jaw=.4,r={-.4,.95,.3,.3},tool={-.06,1.1,1.5},l={-1,.8,1.9,.4},shield={1.4,0,0},sag=.8,fl={5,2},fr={-4.4,2.6,.5}},0,0},{.42,{hip=-2.6,fore=.6,lean=.06,turn=.6,yaw=.25,brow=.7,heave=.8,r={-.6,.8,-.6,.3},tool={.5,.5,.8},l={-1,.8,1.6,.4},shield={1,0,0},sag=1.4,fl={4.4,1.8},fr={-4,2.4,.2}}}}},
      stomp={up={{.6,{hip=.4,left=2.6,lean=-.12,side=-.14,roll=-.05,brow=1,r={-.3,.85,-1.9,.5},tool={1.5,-.4,0},l={-.3,.8,1.5,.5},shield={.7,-.05,.1},sag=1,fl={1,2},fr={5.6,2.8,-.3,7.4}},0,0},{1,{hip=1,left=3,lean=-.18,side=-.18,roll=-.06,brow=1,jaw=.3,r={-.2,.88,-2,.5},tool={1.5,-.5,0},l={-.2,.82,1.6,.5},shield={.75,-.08,.14},sag=1,fl={1,2},fr={6.4,3,-.35,9}}}},
        hit={hip=-4.6,fore=1.4,lean=.34,brow=1,jaw=.85,r={-1.1,.9,-2,.4},tool={1.6,-.5,0},l={-1,.88,1.8,.4},shield={.9,.1,0},sag=2,fl={-1.4,2.2},fr={6,2.4}},
        back={{0,{hip=-5,fore=1.4,lean=.4,brow=1,jaw=.6,r={-1.1,.9,-2,.4},tool={1.6,-.5,0},l={-1,.88,1.8,.4},shield={.9,.1,0},sag=2,fl={-1.4,2.2},fr={6,2.4}},0,0},{.16,{hip=-3.6,fore=1.2,lean=.3,brow=1,jaw=.3,r={-1.05,.9,-1.9,.4},tool={1.55,-.45,0},l={-1,.86,1.7,.4},shield={.85,.08,0},sag=2,fl={-1.4,2.2},fr={6,2.4}}},{.36,{hip=-4,fore=1.2,lean=.3,brow=.7,jaw=.2,heave=.8,r={-1.05,.9,-1.8,.4},tool={1.5,-.4,0},l={-1.05,.84,1.6,.4},shield={.8,.05,0},sag=2.2,fl={-1.4,2.2},fr={6,2.4}}}}},
      -- The duel begins. The axe goes to the chest, and he bends to his foe.
      salute={{.2,{hip=.2,lean=-.12,brow=-.3,lift=.4,r={-.1,.92,-1.6,.5},tool={1.56,0,0},l={-1.2,.8,1.4,.3},fl={1.6,1.4},fr={-1.2,1.6}},0,0},{.36,{hip=0,lean=-.04,brow=-.2,r={-.7,.76,-.3,.5},tool={1.72,.1,0},l={-1.2,.8,1.4,.3},fl={1.6,1.4},fr={-1.2,1.6}},1.8,0},{.46,{hip=0,lean=-.02,brow=-.2,smile=.4,r={-.7,.76,-.3,.5},tool={1.72,.1,0},l={-1.2,.8,1.4,.3},fl={1.6,1.4},fr={-1.2,1.6}}},{.62,{hip=-1,fore=-.8,lean=.56,brow=-.2,lid=1,smile=.4,r={-.7,.76,-.3,.5},tool={1.86,.1,0},l={-1.2,.8,1.4,.3},fl={1.6,1.4},fr={-1.2,1.6}},0,0},{.76,{hip=-1,fore=-.8,lean=.56,brow=-.2,lid=1,smile=.4,r={-.7,.76,-.3,.5},tool={1.86,.1,0},l={-1.2,.8,1.4,.3},fl={1.6,1.4},fr={-1.2,1.6}},0,0},{.9,{hip=-.4,lean=-.02,brow=.4,smile=.4}}},
      -- The dance. The feet and the blows on the shield have one rhythm, and the third step is the largest.
      beat={{.09,out(1,0)},{beats[1],hit(1,0),2.6,0},{.2,also(hit(1,0),{hip=-1.8,lean=.02})},{.36,out(-1,.35),0,0},{.42,out(-1,.35),0,0},{beats[2],hit(-1,.35),2.6,0},{.54,also(hit(-1,.35),{hip=-2.2,lean=.06})},{.68,out(1,1),0,0},{.76,also(out(1,1),{hip=2,lean=-.2,r={.55,.84,-1.6,.6},tool={1.25,-.72,0}}),0,0},{beats[3],hit(1,1),2.8,0},{.88,also(hit(1,1),{hip=-4,lean=.24})},{.95,{hip=-2,lean=.06,turn=-.2,brow=1}}},
      -- Once around on the fourth beat. The axe and the shield fly out at the ends of the arms.
      spin={mark=TURN,{.16,{hip=-3.4,lean=.1,turn=-.7,brow=1,r={-.7,.86,-1.7,.4},tool={.1,-1.2,1.5},l={-.5,.6,.5,.4},shield={.1,0,0},sag=.6,fl={4,2},fr={-3.6,2.4}},0,0},{.31,{hip=-4,lean=.12,turn=-.85,brow=1,jaw=.3,r={-.7,.88,-1.8,.4},tool={.05,-1.3,1.5},l={-.45,.6,.4,.4},shield={0,0,0},sag=.6,fl={4,2},fr={-3.6,2.4}},0,0},{.38,{hip=-2.6,lean=.08,turn=-.15,brow=1,jaw=.8,r={-.2,1,-1.5,.3},tool={-.06,-.95,1.5},l={-.12,.95,1.6,.3},shield={1.3,0,0},sag=0,fl={2,2},fr={-1,2.4,.5,2}}},{.56,{hip=-1.6,lean=.04,turn=0,brow=1,jaw=.8,r={-.1,1,-1.5,.3},tool={0,-.95,1.5},l={-.05,.97,1.65,.3},shield={1.3,0,0},sag=0,fl={1,2,.4,1.4},fr={0,2.4,.7,3.4}}},{.68,{hip=-4,fore=1,lean=.24,turn=.35,brow=1,jaw=.5,r={-.45,.96,-.6,.3},tool={-.2,.1,1.5},l={-.8,.85,1.6,.4},shield={1.1,0,0},sag=.8,fl={5,2.2},fr={-4.4,2.6,.5}}},{.8,{hip=-3.4,fore=1,lean=.3,turn=.3,brow=.4,jaw=.35,heave=.6,r={-.8,.9,-.6,.3},tool={-.3,0,1},l={-1.1,.88,1.5,.3},shield={.9,.1,0},sag=1.6,fl={4.6,2.2},fr={-4,2.6,.3}}}},
      guard={enter={{.5,also(cover,{hip=-1.8,l={-.7,.86,.6,.4},shield={.25,-.03,0}})},{1,cover}},
        stay={{0,cover},{1/4,also(cover,{ex=.3,hip=-3.3})},{2/4,cover},{3/4,also(cover,{ex=-.3,hip=-3.3})}},
        go={{0,also(cover,{hip=-3.2,left=0})},{1/4,also(cover,{hip=-1.8,left=1.2,roll=-.03})},{2/4,also(cover,{hip=-3.2,left=0})},{3/4,also(cover,{hip=-1.8,left=-1.2,roll=.03})}},
        blow={{hip=-2.6,fore=-1,lean=.02,turn=-.35,brow=1,l={-.75,.8,.35,.4},shield={.06,-.05,0},sag=1.4,r={1.4,.86,-1.4,.8},tool={2.3,-.4,0},fl={4.6,1.8},fr={-4,2.4}},{hip=-4,fore=2,lean=.34,turn=.3,brow=1,jaw=.4,l={-.8,.8,.7,.4},shield={.3,0,0},sag=1.4,r={-.4,.98,-.7,.4},tool={-.3,.1,0},fl={6,1.8},fr={-4.6,2.4,.4}},{hip=-3.6,fore=1.4,lean=.26,turn=.2,brow=1,l={-.8,.8,.55,.4},shield={.2,0,0},sag=1.4,r={-.7,.9,-.8,.4},tool={.1,.1,0},fl={5.6,1.8},fr={-4.4,2.4,.3}}}},
      open={enter={{.3,{hip=-1,lean=.1,jaw=.6,brow=-.4,lid=.2,l={-1,.95,1.5,.2},shield={.8,.2,.1},sag=2}},{1,spent}},
        stay={{0,spent},{.12,also(spent,{heave=2.2,lean=.16,hip=-2.2,jaw=.6,lid=.3})},{.25,spent},{.37,also(spent,{heave=2.2,lean=.16,hip=-2.2,jaw=.6,lid=.3})},{.5,spent},{.62,also(spent,{heave=2.4,lean=.14,hip=-2.2,jaw=.64,lid=1})},{.75,spent},{.87,also(spent,{heave=2.2,lean=.16,hip=-2.2,jaw=.6,lid=.3})}}},
      -- The mouth opens over the whole belly.
      roar={{.2,{hip=-3.4,lean=.32,brow=1,lid=.6,jaw=.02,heave=1.4,r={-.9,.78,-1.6,.4},tool={1.4,-.1,0},l={-.9,.7,1.1,.4},shield={.4,.05,0},sag=2,fl={3.8,2},fr={-3.4,2.4}},0,0},{.36,{hip=.4,fore=1.2,lean=-.3,brow=1,lid=-.1,jaw=1.08,heave=1.6,r={.3,.95,-1.9,.6},tool={1.3,-.6,0},l={-.35,.95,2.6,.6},shield={1.2,-.1,-.12},sag=1.4,fl={3.8,2.4},fr={-3.4,2.8}},1.8,0},{.8,{hip=0,fore=1.6,lean=-.26,brow=1,lid=0,jaw=1.04,heave=1.4,r={.25,.96,-1.95,.6},tool={1.25,-.65,0},l={-.4,.97,2.65,.6},shield={1.25,-.1,-.12},sag=1.4,fl={3.8,2.4},fr={-3.4,2.8}},0,0},
        more=function(C,u,g) local k=g*ease((u-.34)/.05)*ease((.88-u)/.1) C[W.side]=C[W.side]+.035*k*sin(u*95) C[W.jaw]=C[W.jaw]-.09*k*(1+sin(u*95)) C[W.lift]=C[W.lift]+.2*k*sin(u*95+1) end},
      -- He laughs from the belly. There is no anger in it.
      laugh={{.12,{hip=.2,lean=-.16,brow=-.5,lift=.8,lid=.1,smile=1,jaw=.3,r={-1,.86,-1.8,.4},l={-1,.74,1.6,.5},shield={.7,0,0}}},{.24,{hip=-.2,fore=.6,lean=-.26,brow=-.4,lift=.7,lid=1,smile=1.2,jaw=.62,r={-1,.86,-1.8,.4},l={-1,.74,1.6,.5},shield={.75,0,0}}},{.6,{hip=-1,fore=0,lean=.12,brow=-.4,lift=.7,lid=1,smile=1.2,jaw=.55,r={-1,.84,-1.7,.4},l={-1.05,.74,1.5,.5},shield={.7,0,0}}},{.78,{hip=0,fore=.5,lean=-.2,brow=-.4,lift=.7,lid=1,smile=1.2,jaw=.6,r={-1,.86,-1.8,.4},l={-1,.74,1.6,.5},shield={.75,0,0}}},{.9,{lean=-.06,brow=-.2,lift=.4,smile=.8,jaw=.2}},
        more=function(C,u,g) local k=g*ease((u-.12)/.06)*ease((.88-u)/.06) local q=abs(sin(u*34)) C[W.hip]=C[W.hip]+(.9*q-.4)*k C[W.heave]=C[W.heave]+1.3*q*k C[W.jaw]=C[W.jaw]+.16*q*k C[W.ra]=C[W.ra]+.06*q*k C[W.la]=C[W.la]+.06*q*k end},
      flinch={{.16,{hip=-1.6,fore=-2.4,lean=-.22,turn=.28,side=.07,brow=-1,lid=1,jaw=.5,smile=-1,r={-.8,.8,-1.9,.4},tool={1.8,-.4,0},l={-.2,.7,1,.6},shield={.6,-.15,.2},sag=1,fl={1,2,-.25,1.4},fr={-5,2.2}},0,0},{.55,{hip=-2,fore=-.6,lean=.14,brow=1,lid=.3,l={-.7,.74,.7,.4},shield={.3,0,0},sag=1.6}}},
      -- He kneels, lays the axe on the ground before his foe, and bows with closed eyes.
      honour={enter={{.3,{hip=-1.6,lean=.24,brow=-.2,r={-.6,.86,-1.2,.4},tool={1,.2,0},l={-1.2,.82,1.4,.3},shield={.6,.02,0},sag=2.4,fl={4.4,2},fr={-2.6,2}}},{.6,{hip=-7.4,fore=2,lean=.66,brow=-.3,lid=.5,r={-1,.95,-.8,.2},tool={.06,1.3,.6},l={-1.2,.86,1.4,.2},shield={.7,.02,0},sag=2.6,fl={6.6,2},fr={-6,2,1.3}}},{.74,also(humble,{lean=.78,fore=2.4,r={-1.05,1,-.8,.2}})},{1,humble}},
        stay={{0,humble},{2/4,also(humble,{heave=.9,lean=.48})}}},
      look={{.14,{ex=.46,turn=.16,brow=-.2,lift=.3},0,0},{.4,{ex=.48,turn=.18,brow=-.2,lift=.3},0,0},{.5,{lid=1}},{.6,{ex=-.46,turn=-.16,brow=.5},0,0},{.86,{ex=-.48,turn=-.18,brow=.5},0,0}},
      -- He knocks a slow rhythm on the ground with the end of the shaft, and he smiles.
      tap={{.1,{smile=.8,lift=.5,lid=.25,r={-.86,.8,-1.62,.4},tool={1.5,-.08,0}},0,0},{.2,{hip=-1,smile=.8,lift=.1,lid=.4,side=.03,r={-1.2,.95,-1.62,.3},tool={1.54,-.08,0},fr={-1.4,2.3,-.3,.4}},2.4,0},{.27,{hip=-.9,smile=.8,lift=.15,lid=.35,side=.03,r={-1.18,.94,-1.62,.3},tool={1.54,-.08,0},fr={-1.6,2.3}}},
        {.38,{smile=.9,lift=.5,lid=.25,ex=.3,left=.5,r={-.84,.8,-1.62,.4},tool={1.5,-.08,0}},0,0},{.48,{hip=-1,smile=.9,lift=.1,lid=.4,ex=.3,left=.5,side=-.03,r={-1.2,.95,-1.62,.3},tool={1.54,-.08,0},fl={2.8,1.9,-.3,.4}},2.4,0},{.55,{hip=-.9,smile=.9,lift=.15,lid=.35,ex=.3,left=.5,side=-.03,r={-1.18,.94,-1.62,.3},tool={1.54,-.08,0}}},
        {.68,{hip=.3,smile=1.1,lift=.8,lid=0,lean=-.1,r={-.7,.78,-1.62,.4},tool={1.46,-.08,0}},0,0},{.78,{hip=-1.8,smile=1.2,lift=.2,lid=1,lean=.02,r={-1.24,.97,-1.62,.3},tool={1.55,-.08,0},fr={-1.4,2.3,-.35,.5}},2.6,0},{.88,{hip=-1.4,smile=1,lift=.2,lid=.7,r={-1.2,.95,-1.62,.3},tool={1.54,-.08,0}}}},
      -- He waits for a rival: he leans on the left leg, and the toes of the right foot beat the time.
      shift={{.2,wait(-.5,.2),0,0},{.3,wait(-.55,.3),0,0},{.36,wait(.02,.3),2,0},{.46,wait(-.55,.3),0,0},{.52,wait(.02,.3),2,0},{.62,wait(-.55,-.25),0,0},{.68,wait(.02,-.3),2,0},{.84,wait(0,-.3),0,0}},
      -- The axe carries him down to his knee. He closes his eyes, and then he lies down on his back.
      fall={{0,{}},{.08,{hip=-1,fore=-1.6,lean=-.2,turn=.15,brow=-1,lid=-.1,jaw=.6,smile=-.6,r={-.7,.86,-1.7,.4},tool={1.6,-.2,0},l={-.7,.8,1.7,.4},shield={.9,.1,.2},fl={1.6,2},fr={-4.4,2.2}}},{.2,{hip=-4,fore=1,lean=.3,brow=-1,lid=.3,jaw=.4,smile=-.4,r={-.75,.84,-1,.4},tool={1.56,0,0},l={-1.1,.86,1.4,.2},fl={5,2},fr={-5,2,.7}}},{.3,{hip=-7.8,fore=1.4,lean=.36,brow=-.8,lid=.4,jaw=.35,smile=-.2,r={-.42,.74,-.9,.4},tool={1.57,0,0},l={-1.25,.88,1.3,.2},fl={6.6,2},fr={-6,2,1.3}},2,0},{.42,{hip=-7.6,fore=1.4,lean=.24,brow=-.5,lid=.55,jaw=.3,heave=1.6,r={-.4,.74,-.9,.4},tool={1.57,0,0},l={-1.25,.88,1.3,.2},fl={6.6,2},fr={-6,2,1.3}}},{.54,{hip=-7.8,fore=1.2,lean=.3,brow=-.3,lid=1,jaw=.1,smile=.3,r={-.44,.74,-.9,.4},tool={1.57,0,0},l={-1.25,.88,1.3,.2},fl={6.6,2},fr={-6,2,1.3}},0,0},{.76,{hip=.4,lean=-.06,pitch=-1.57,px=8.4,pz=6.2,brow=-.3,lid=1,jaw=.16,smile=.3,r={-.6,.95,-2.1,.3},tool={0,-.4,0},l={-.5,.9,2,.4},fl={1.6,2.6,0,2.4},fr={-1.4,2.2,0,1}},2,0},{.81,{hip=.8,lean=-.02,pitch=-1.52,px=8.8,pz=6.9,brow=-.3,lid=1,jaw=.22,smile=.3,r={-1,.95,-2.2,.2},tool={0,-.4,0},l={-.9,.92,2.2,.2},fl={-.6,2.6,0,1.6},fr={-2.4,2.2,0,.6}}},{.88,{hip=1,lean=-.06,pitch=-1.57,px=9,pz=6.1,brow=-.2,lid=1,jaw=.1,smile=.4,r={-1.42,.96,-2.2,.1},tool={0,-.4,0},l={-1.4,.95,2.3,.1},fl={-2.4,2.8,-.1,.6},fr={-3.2,2.4,0,0}},0,0},{1,{hip=1,lean=-.06,pitch=-1.57,px=9,pz=6,brow=-.2,lid=1,jaw=.06,smile=.4,r={-1.48,.96,-2.2,.1},tool={0,-.4,0},l={-1.46,.95,2.3,.1},fl={-2.6,3,-.1,.5},fr={-3.2,2.6,0,0}},0,0}},
    }
  end
  M.headless=B.plan{acts={'flinch','roar','heavy','bash','sweep','stomp','salute','beat','spin','guard','open','laugh','honour','look','tap','shift'},
    idle={{'look',3},{'tap',3.2},{'shift',3},{'laugh',2.2}},held=.5,
    base=base,moves=moves,draw=draw,place=place,whirl=whirl,falls=2.8,anger=true,fine=true,gait={36,58,1.8},fast=.5,face=.26,
    measure=function(m,o) return {step=1.16,armed=true,long=16,hip=13.6,sh=30,shin=5.8,arm=7.5,w=1.72} end}
  M.headless.beats=beats
end
