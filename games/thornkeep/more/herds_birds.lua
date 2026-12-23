-- The birds of the pack herds. herds.lua loads this file once.
-- The plan fowl wraps the plan bird for a vulture, an owl, a rooster, a gull and a crow. It adds the parts that make each of them
-- easy to know, and movements such as the call of a rooster at sunrise. The plan heron puts the same body on long legs, with a neck
-- that bends like the letter S.
return function(M,kit,H)
local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
local limb,ball,egg,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.dot,Rig.bond
local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
local sin,cos,pi,max,min,abs,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor
local ease,hump,mix,at,copy,rise,above=H.ease,H.hump,H.mix,H.at,H.copy,H.rise,H.above
local ink=0x1a1026
-- The nodes of the plan bird. A pair holds the left side first.
local BODY,HEAD,JAW,ARM,PALM,PRONG,TAIL,KNEE,SHANK=1,2,3,8,10,12,26,28,30
-- NECK holds the links of a long neck, FISH the prey of a heron, and BASE the axes of the ground.
local NECK,FISH,BASE=40,44,190
local TALL=5.6

-- Tools -----------------------------------------------------------------------------------
-- Remove the rows of a list on the node n, or between two nodes.
local function drop(list,n,n2)
  for i=#list,1,-1 do
    local r=list[i]
    if n2 and r[9]==n and r[10]==n2 or not n2 and (r[9] or r[7])==n then table.remove(list,i) end
  end
end
-- The five long feathers of a wing: the angle from the side to the back, and the length
local feathers={{-.12,.94},{.14,1.03},{.4,1},{.68,.9},{1,.76}}
-- Place a wing of a bird on the ground. open is 0 for a closed wing. The arm rises by the angle lift and the hand by tip, sweep turns
-- the wing to the back, and puff bends its rear edge up.
local function wing(m,i,open,lift,tip,sweep,puff)
  local d,shut=1-2*i,1-open
  lift,tip,sweep=lift*open-.25*shut,tip*open-.2*shut,sweep*open
  local arm,hand=m.arm,m.hand
  local cs,ss,cl,sl=cos(sweep),sin(sweep),cos(lift)*d,sin(lift)
  local u,v=arm*(.45-.27*shut),-arm*(.18+.3*shut)
  spot(ARM+i,BODY,1.8+v*cs-u*ss,1.6*d+(u*cs+v*ss)*cl,1.3+(u*cs+v*ss)*sl)
  u,v=arm*(.96-.76*shut),arm*(.12+.08*shut)
  local x,y,z=1.8+v*cs-u*ss,1.6*d+(u*cs+v*ss)*cl,1.3+(u*cs+v*ss)*sl
  spot(PALM+i,BODY,x,y,z)
  local ct,st=cos(tip)*d,sin(tip)
  for j=1,5 do
    local f,l=feathers[j][1],feathers[j][2]*hand
    f=f+(1.62+.03*j-f)*shut+sweep*open
    u,v=l*cos(f),l*sin(f)
    spot(PRONG-1+i*5+j,BODY,x-v,y+u*ct,z+u*st+puff*v)
  end
  stretch(ARM+i,1-.5*shut,1,1)
end
-- Move a node on the axes of the ground.
local function shift(n,x,y,z)
  local a,b=N+n*12,N+BASE*12
  a[3],a[7],a[11]=a[3]+b[0]*x+b[1]*y+b[2]*z,a[7]+b[4]*x+b[5]*y+b[6]*z,a[11]+b[8]*x+b[9]*y+b[10]*z
end
-- Keep the wings above the ground. For a bird that falls out of the air, low is the lowest place at this moment.
local function dry(low)
  for i=0,1 do above(PALM+i,BASE,low+1.3) end
  for n=PRONG,PRONG+9 do above(n,BASE,low+.7) end
end
-- Keep the end of the beak out of the ground. It is x ahead of the middle of the head.
local function lifted(x)
  local _,_,z=at(HEAD,x,0,-.6,BASE)
  if z<0 then rise(HEAD,BASE,-z) rise(JAW,BASE,-z) end
end
-- Place the n links of a neck on a curve from the body to the head. ax and az are the way in which it leaves the body, and bx and bz
-- the way from the head back into it.
local function curve(n,x0,z0,ax,az,xh,zh,bx,bz)
  local x,y,z=at(BODY,x0,0,z0,BASE)
  local x1,y1,z1=at(BODY,x0+ax,0,z0+az,BASE)
  local x3,y3,z3=at(HEAD,xh,0,zh,BASE)
  local x2,y2,z2=at(HEAD,xh+bx,0,zh+bz,BASE)
  for i=1,n do
    local t=i/(n+1)
    local e=1-t
    local a,b,c,d=e*e*e,3*e*e*t,3*e*t*t,t*t*t
    spot(NECK+i-1,BASE,a*x+b*x1+c*x2+d*x3,a*y+b*y1+c*y2+d*y3,max(.8,a*z+b*z1+c*z2+d*z3))
  end
end

-- The controls that a movement changes after the plan bird:
--   x y z yaw pitch roll      the body. The feet stay on the ground.
--   hx hy hz look nod tilt    the head: its place, its turn to the left, its pitch and the left side up
--   jaw                       the mouth
--   open lift tip sweep puff  the wings, when open is above 0
--   tail fan                  the tail: its lift and its width
--   fx fz                     both feet: forward and up
--   lx lz                     the left foot alone
local c={}
local names={'x','y','z','yaw','pitch','roll','hx','hy','hz','look','nod','tilt','jaw','open','lift','tip','sweep','puff','tail','fan','fx','fz','lx','lz'}
local function clear() for i=1,#names do c[names[i]]=0 end end
local onHead={JAW}

-- Movements for all birds ---------------------------------------------------------------------
-- act is the movement of the plan bird below it.
local moves={}
-- The rooster beats its wings two times, stands on its toes and calls with a long neck.
moves.crow={body=function(k,u)
  local a,b,d,e=hump(0,.05,.24,.3,u)*k,hump(.2,.27,.29,.36,u)*k,hump(.3,.4,.84,.94,u)*k,hump(.86,.9,.95,1,u)*k
  local s=sin(u*TAU*8.5)
  c.open,c.lift,c.tip,c.sweep=.8*a+.24*d,mix(.35+.85*s,-.5,d),mix(.2+.9*sin(u*TAU*8.5-.8),-.3,d),-.1
  c.z,c.pitch=c.z+.9*a-.5*b+1*d,c.pitch-.12*a+.16*b-.3*d
  c.hx,c.hz,c.nod=c.hx-.4*a+.5*b-1.5*d,c.hz+.4*a-2*b+3.5*d,c.nod+.3*b-.95*d
  c.jaw=c.jaw+1.7*d*(1-.35*max(0,sin(u*TAU*3.2)))
  -- The voice shakes the neck and the tail.
  local t=sin(u*TAU*19)*d
  c.hz,c.nod,c.tail,c.fan=c.hz+.16*t,c.nod+.05*t,c.tail+.2*d+.04*t+.12*b,c.fan+.5*d+.4*a
  c.tilt,c.roll=c.tilt+.4*sin(u*TAU*12)*e,c.roll+.12*sin(u*TAU*12-.7)*e
end}
-- A vulture eats: it grips the meat with one foot, pulls with its whole body, and throws the piece into its throat.
moves.feed={body=function(k,u,p)
  local v=u<1 and u*3 or p.time
  local a=(u<1 and hump(0,.1,.92,1,u) or 1)*k
  local t=v%1
  local down,pull,gulp=1-hump(.62,.72,.86,.98,t),hump(.2,.36,.5,.62,t),hump(.62,.74,.84,.97,t)
  local jerk=sin(t*TAU*8)*pull
  c.pitch,c.z=c.pitch+(.55*down-.26*pull-.1*gulp)*a,c.z-(.8*down-.3*pull)*a
  c.x=c.x+(.6*down-1.7*pull)*a+.25*jerk*a
  c.hx,c.hz=c.hx+(3.2*down-3*pull-.6*gulp)*a,c.hz-(6.6*down-1.5*pull-2.2*gulp)*a
  c.nod,c.look=c.nod+(1*down-.55*pull-.75*gulp)*a,c.look+(.35*sin(v*TAU*.5)*down+.3*jerk)*a
  c.jaw=c.jaw+(hump(.04,.1,.12,.18,t)+.5*gulp*(.5+.5*sin(t*TAU*9)))*a
  c.open,c.lift,c.tip=(.24+.36*pull)*a,.5+.3*pull,.1
  c.lx,c.lz,c.tail,c.fan=c.lx+2.6*a,c.lz+.5*a,c.tail-.2*pull*a,c.fan+.5*pull*a
end}
-- It holds its open wings into the sun. The body stands up, so the wings hang like a cloak and show from all sides.
moves.sun={body=function(k,u,p)
  local a=(u<1 and hump(0,.2,.84,1,u) or ease(0,1,k))*k
  local s=sin(TAU*p.time*.5)
  c.open,c.lift,c.tip,c.sweep,c.puff=a,.16+.05*s,-.1+.06*s,-.05,-.75
  c.pitch,c.hx,c.hz,c.look,c.fan,c.z=c.pitch-.62*a,c.hx-1.2*a,c.hz+1.6*a,c.look+.7*s*a,c.fan+.8*a,c.z+1*a
  c.tail=c.tail+.3*a
end}
-- One hop with half open wings.
moves.hop={body=function(k,u)
  local a,f,b=hump(0,.2,.22,.32,u)*k,sin(pi*ease(.24,.76,u))*k,hump(.7,.78,.8,.98,u)*k
  c.z,c.pitch,c.fz=c.z-1*a+4.4*f-1.1*b,c.pitch+.16*a-.12*f+.12*b,c.fz+3.6*f
  c.open,c.lift,c.tip=.62*max(f,.5*a),.75-.5*sin(u*TAU*1.6),.3
  c.hz,c.fan,c.tail=c.hz-.6*a+.5*f,c.fan+.6*f,c.tail-.2*f
end}
-- A crow and a gull bow with each call.
moves.call={body=function(k,u)
  local t=u*3%1
  local a=hump(.06,.26,.62,.94,t)*k
  c.pitch,c.z=c.pitch+.34*a,c.z-.4*a
  c.hx,c.hz,c.nod,c.jaw=c.hx+1.7*a,c.hz-.5*a,c.nod-.3*a,c.jaw+1.1*hump(.16,.28,.56,.7,t)*k
  c.open,c.lift,c.tip,c.fan,c.tail=.16*a,.4,.1,c.fan+.8*a,c.tail+.12*a
end}
local own={crow=moves.crow,feed=moves.feed,sun=moves.sun,hop=moves.hop,call=moves.call}
if jit then for _,r in pairs(own) do jit.off(r.body) end end

-- After the plan bird: put the feet back on the ground, and move the head, the wings and the tail.
local function finish(m,p,moved)
  local fall=p.fall
  if moved and fall==0 then
    for i=0,1 do
      local x,y,z=at(SHANK+i,0,0,0,ROOT)
      x,z=x+c.fx+(i==0 and c.lx or 0),z+c.fz+(i==0 and c.lz or 0)
      local hx,hy,hz=at(BODY,-.4,1.3*(1-2*i),-1.5,BASE)
      local kx,ky,kz,ex,ey,ez=H.reach(hx,hy,hz,x,y,max(.3,z),3.1,3.6,-1,0,.15)
      spot(KNEE+i,BASE,kx,ky,kz) joint(SHANK+i,BASE,ex,ey,ez,0,min(1.2,max(0,ez-.3)*.3),0)
    end
  end
  if c.hx~=0 or c.hy~=0 or c.hz~=0 then
    shift(HEAD,c.hx,c.hy,c.hz) shift(JAW,c.hx,c.hy,c.hz)
    local _,_,z=at(HEAD,0,0,0,BASE)
    if z<2 then shift(HEAD,0,0,2-z) shift(JAW,0,0,2-z) end
  end
  if c.look~=0 or c.nod~=0 or c.tilt~=0 then H.swing(HEAD,c.look,c.nod-c.pitch*.85,c.tilt,onHead) end
  if c.jaw~=0 then joint(JAW,JAW,0,0,0,0,.7*c.jaw,0) end
  if c.open>0 then for i=0,1 do wing(m,i,min(1,c.open),c.lift,c.tip,c.sweep,c.puff) end end
  if c.tail~=0 or c.fan~=0 then joint(TAIL,TAIL,0,0,0,0,c.tail,0) stretch(TAIL,1,1+c.fan,1) end
  local air=m.fly and 1 or p.air or 0
  if fall>0 or air==0 then
    dry(-12*air*(1-ease(0,.6,fall))) lifted(m.bare and 4.1 or 3.1)
    -- The tail of a bird that stands upright bends at the ground.
    local _,_,z=at(TAIL,-6,0,0,BASE)
    if fall==0 and z<.6 then joint(TAIL,TAIL,0,0,0,0,min(.9,(.6-z)/5.5),0) end
  end
end

-- A vulture, an owl, a rooster, a gull and a crow -----------------------------------------------
do
-- More options than those of the plan bird:
--   bare      A bare neck in this colour, which hangs out of a collar of feathers. The bird holds its shoulders high.
--   disc      A round face with both eyes at the front. tuft gives it ears of feathers.
--   sickle sickle2   Long feathers that bend over the tail of a rooster
--   hackle    The feathers that fall from the neck of a rooster
--   hops      It hops on the ground in place of a walk.
--   small     The size of its head
--   flap      The beats of its wings in one second
local function build(s,o)
  M.bird.build(s,o)
  local m,head=s.m,o.head or o.c
  m.hops,m.bare=o.hops,o.bare
  if o.small then
    local e=H.find(s.eggs,HEAD)
    e[4],e[5],e[6]=e[4]*o.small,e[5]*o.small,e[6]*o.small
  end
  if o.bare then
    drop(s.limbs,BODY,HEAD)
    bond(s,BODY,2.6,0,1.2,NECK,0,0,0,1.6,1.2,o.bare) bond(s,NECK,0,0,0,NECK+1,0,0,0,1.2,1.1,o.bare) bond(s,NECK+1,0,0,0,HEAD,-.5,0,-.2,1.1,1.25,o.bare)
    -- The bald head has a heavy beak and no brows.
    drop(s.limbs,HEAD) drop(s.dots,HEAD)
    s.node=HEAD
    limb(s,1.2,0,-.1,3.2,0,-.2,1.05,.85,o.cere) limb(s,3.2,0,-.15,4.1,0,-1.9,.9,.2,o.beak) limb(s,1.8,0,.45,3.3,0,.3,.55,.6,o.beak)
    for d=-1,1,2 do dot(s,1.1,d*1.35,.35,ink,1.6,2,2) end
    -- The collar, and the high shoulders
    s.node=BODY
    egg(s,3.1,0,1.2,1.6,2.8,2.5,o.ruff)
    for i=-3,3 do local a=i*.62 limb(s,2.9,sin(a)*2.1,1+cos(a)*1.9,1.6,sin(a)*3.7,1.2+cos(a)*3.1,1.05,.3,i%2==0 and o.ruff or o.ruff2 or o.ruff) end
    for d=-1,1,2 do egg(s,.6,d*2,1.7,2.6,1.4,1.9,o.wing) end
  end
  if o.disc then
    -- A large round head. The beak is small and lies between the eyes, and a dark line runs around the face.
    drop(s.limbs,HEAD) drop(s.dots,HEAD) drop(s.eggs,HEAD) drop(s.limbs,JAW)
    s.node=HEAD
    egg(s,-.2,0,.2,2.7,2.9,2.7,o.head or o.c) egg(s,.9,0,0,1.7,2.95,2.75,o.tuft)
    for d=-1,1,2 do
      egg(s,1.5,d*1.2,-.1,1.4,1.75,2.35,o.disc)
      egg(s,2.35,d*1.25,.5,.75,.95,.95,o.eye) dot(s,3.1,d*1.25,.85,ink,1.6,1,1)
      limb(s,.2,d*1.9,1.7,-.7,d*3.4,3.5,1,.25,o.tuft)
    end
    limb(s,2.7,0,-.3,3.1,0,-1.5,.55,.2,o.beak) limb(s,2.2,0,.5,1.4,0,2.4,.5,.8,o.head or o.c)
  end
  if o.sickle then
    drop(s.limbs,TAIL)
    s.node=TAIL
    -- Each feather rises from the root and falls behind in a bow.
    for j=0,6 do
      local d=(j%2==0 and 1 or -1)*floor((j+1)/2)
      local l,col=1-.12*abs(d),j%2==0 and o.sickle or o.sickle2
      local x1,z1,x2,z2=-4.6*l-.4*abs(d),1.4*l,-8.8*l,.4-abs(d)*.8
      limb(s,-.2,d*.25,0,x1,d*.75,z1,.95,1.05,col) limb(s,x1,d*.75,z1,x2,d*1.15,z2,1.05,.85,col)
      if j<5 then limb(s,x2,d*1.15,z2,x2-1.5*l,d*1.4,z2-3.4*l,.85,.2,col) end
    end
  end
  if o.hackle then
    for i=-2,2 do local a=i*.8 bond(s,HEAD,-.4-.4*abs(i),sin(a)*1.3,-.9,BODY,3.5-1.5*abs(i),sin(a)*2.9,.1-.3*abs(i)+(abs(i)==2 and 1.2 or 0),1.05,.3,i%2==0 and o.hackle or o.hackle2 or o.hackle) end
  end
  m.idle,m.stride,m.flap=o.idle or m.idle,o.steps or m.stride,o.flap or m.flap
end
local function move(s,p)
  local m=s.m
  local act,k,u,pace=p.act,p.k or 0,p.u or 0,p.pace
  local air,fall=m.fly and 1 or p.air or 0,p.fall
  clear()
  local row=own[act]
  if row then
    row.body(k,u,p)
    p.act=nil
  end
  if m.bare and fall==0 then
    -- The head of a vulture hangs before its chest, and it rests between the shoulders in the air.
    -- It stretches its neck when it rises for a heavy blow, and it holds itself upright on a perch.
    local up=act=='heavy' and min(1,p.wind+p.hit+p.follow)*k*(1-air) or 0
    local low=act=='perch' and 1-k or 1
    c.pitch,c.hx,c.hz,c.nod=c.pitch-.16*(1-air)*low,c.hx+(2-1.4*air+1.6*up)*low,c.hz+(-2.2-.8*air+2.4*up)*low,c.nod+.12*low
  end
  if m.disc and act=='perch' and u==1 then
    -- An owl turns its head to its back.
    local g=floor(p.time*2)%8
    c.look=(g==2 and 1.5 or g==3 and 2.5 or g==4 and 2.5 or g==6 and -1.3 or 0)*k
    c.tilt=(g==1 and .4 or g==7 and -.35 or 0)*k
  end
  local hops=m.hops and pace>0 and air==0 and fall==0
  if hops then
    -- Both feet push and land at the same time. The wings open with each hop.
    local t,run=p.step,p.run or 0
    local g=m.stride[1]+(m.stride[2]-m.stride[1])*run
    local f=t<.48 and 1-2*t/.48 or -1+2*ease(0,1,(t-.48)/.52)
    local fly=t<.48 and 0 or sin((t-.48)/.52*pi)
    c.fx,c.fz=.48*.5*g*f*pace,(2.2+1.6*run)*fly*pace
    c.z=c.z+((2.6+2*run)*fly-.7*(1-fly))*pace
    c.pitch=c.pitch+(.14+.16*run-.1*fly)*pace
    c.open,c.lift,c.tip=max(c.open,(.3+.36*fly+.2*run)*pace),.35+.55*sin(TAU*t+.8),.3+.3*sin(TAU*t)
    c.fan,c.tail=c.fan+.5*fly,c.tail-.1
    p.pace=0
  end
  copy(BASE,ROOT)
  local moved=air==0 and (c.x~=0 or c.y~=0 or c.z~=0 or c.yaw~=0 or c.pitch~=0 or c.roll~=0 or c.fx~=0 or c.fz~=0 or c.lx~=0)
  if moved and fall==0 then H.tilt(TALL,c.x,c.y,c.z,c.yaw,c.pitch,c.roll) end
  M.bird.move(s,p)
  p.act,p.pace=act,pace
  finish(m,p,moved)
  if m.bare then
    curve(2,2.6,1.2,3.2-1.6*air,-.8+1.4*air,-.5,-.2,-2.2,-1.4)
  end
  copy(ROOT,BASE)
end
M.fowl={build=build,move=move,acts={'flinch','roar','heavy','dive','screech','perch','peck','preen','look','scratch','crow','feed','sun','hop','call'}}
end

-- The marsh heron -------------------------------------------------------------------------------
-- It has the body and the wings of the plan bird. The legs, the neck and the head are its own, and their places are on the axes
-- of the ground, so the feet and the head stay still while the body moves.
do
-- HOCK is the joint of a leg that bends to the back.
local HOCK=36
-- The bones of a leg, the way from the short legs of the plan bird up to the long ones, and the ground of a step in a walk and a run
local UP,LOW,LONG,STAND=5.9,7.6,8.1,.62
-- The options of a look, beside those of the plan bird:
--   neckc streak      The neck and the dark lines on its front
--   crest plume       The black line behind the eye, and the long thin feathers of the breast and the back
local function build(s,o)
  M.bird.build(s,o)
  local m=s.m
  drop(s.limbs,BODY,HEAD) drop(s.limbs,HEAD) drop(s.limbs,JAW) drop(s.eggs,HEAD) drop(s.dots,HEAD)
  local white,beak,leg,crest,plume=o.neckc,o.beak,o.leg,o.crest,o.plume
  m.stride,m.flap=o.steps or {16,34,16,75,3.4},o.flap or m.flap
  for i=0,1 do
    local d=1-2*i
    drop(s.limbs,BODY,KNEE+i) drop(s.limbs,KNEE+i,SHANK+i) drop(s.limbs,SHANK+i)
    bond(s,BODY,-.6,d*1.1,-1.3,HOCK+i,0,0,0,1.6,.7,o.thigh) bond(s,HOCK+i,0,0,0,SHANK+i,0,0,0,.75,.62,leg)
    s.node=HOCK+i ball(s,0,0,0,.95,leg)
    s.node=SHANK+i
    for q=-1,1 do limb(s,0,0,0,3.1-abs(q)*.4,q*1.5,-.1,.62,.4,leg) end
    limb(s,0,0,0,-1.8,0,-.1,.55,.35,leg)
  end
  -- The neck gets thinner to the head.
  bond(s,BODY,2.6,0,.7,NECK,0,0,0,2,1.35,white) bond(s,NECK,0,0,0,NECK+1,0,0,0,1.35,1.12,white) bond(s,NECK+1,0,0,0,NECK+2,0,0,0,1.12,1.02,white)
  bond(s,NECK+2,0,0,0,HEAD,-.8,0,-.1,1.02,1.1,white)
  for i=0,1 do bond(s,NECK+i,.75,0,-.35,NECK+1+i,.7,0,-.3,.62,.5,o.streak) end
  s.node=HEAD
  egg(s,.3,0,.1,2.2,1.4,1.45,o.head)
  limb(s,1.5,0,-.05,7.6,0,-.45,.95,.2,beak)
  for d=-1,1,2 do limb(s,1.1,d*.85,.85,-1.7,d*.75,1.05,.6,.62,crest) dot(s,1.35,d*1.25,.3,o.eye,1.6,2,2) dot(s,1.6,d*1.3,.35,ink,1.9,1,1) end
  limb(s,-1.4,0,.95,-6,0,-.4,.7,.14,crest)
  s.node=JAW limb(s,0,0,.1,5.6,0,.1,.65,.18,beak)
  -- Long feathers hang from the breast and lie on the back.
  s.node=BODY
  for q=-1,1 do limb(s,3.7,q*.8,-.3,4-abs(q)*.5,q*1.1,-3.7+abs(q)*.7,.85,.18,plume) limb(s,-1.6,q*1.4,2.1-abs(q)*.4,-6.6,q*1.7,.6-abs(q)*.5,.6,.15,plume) end
  -- A silver fish, across the beak
  s.node=FISH egg(s,0,0,0,2,.7,1.05,0xc8dcec) limb(s,1.6,0,0,3,0,.35,.3,1,0x7f9ab4) dot(s,-1.2,.6,.3,ink,1.4,1,1) dot(s,-1.2,-.6,.3,ink,1.4,1,1)
  m.idle=o.idle or {{'stand',9,.13,.87},{'fish',3.4},{'look',2.4},{'stand',7,.13,.87},{'preen',2.8}}
end

-- hx hy hz look nod tilt    the head: its place from the body and its turns
-- bow                       the size of the bow in the neck, 1 at rest
-- lx ly lz lp rx ry rz rp   the feet: forward, outward, up, and the pitch of the toes
local h={}
local hnames={'hx','hy','hz','look','nod','tilt','bow','jaw','lx','ly','lz','lp','rx','ry','rz','rp','fish'}
local function head(k,x,y,z,look,nod,bow)
  h.hx,h.hy,h.hz,h.look,h.nod=mix(h.hx,x,k),mix(h.hy,y,k),mix(h.hz,z,k),mix(h.look,look or 0,k),mix(h.nod,nod or 0,k)
  h.bow=mix(h.bow,bow or 1,k)
end
local hmoves={}
-- One leg rests in the feathers of the belly, and the head sinks between the shoulders.
function hmoves.stand(k,u,p)
  local a=(u<1 and hump(0,.12,.88,1,u) or ease(0,1,k))*k
  c.y,c.z=c.y-1.3*a,c.z+.4*a
  h.lx,h.ly,h.lz,h.lp=h.lx+2.2*a,h.ly-.5*a,h.lz+8.8*a,1.35*a
  h.ry=h.ry-.9*a
  head(a,3.4,-.4,5.8,0,.1,1.3)
  -- It looks to one side and to the other from time to time.
  local g=floor(p.time*3)%12
  h.look=h.look+(g==4 and .7 or g==5 and .7 or g==8 and -.6 or 0)*a
end
-- It aims with a neck like a spring, strikes into the water, and throws the fish into its throat.
function hmoves.fish(k,u)
  local aim,hit,up,gulp=hump(.02,.24,.36,.4,u)*k,hump(.36,.4,.46,.55,u)*k,hump(.46,.56,.66,.72,u)*k,hump(.64,.72,.88,.98,u)*k
  c.pitch,c.z,c.x=c.pitch+.3*aim+.66*hit+.1*up-.12*gulp,c.z-2.4*aim-4.6*hit,c.x+.4*aim+2*hit
  h.lx,h.rx=h.lx+2.6*(aim+hit)+1.4*up,h.rx-1*(aim+hit)
  head(aim,5.2,0,1.6,0,.42,1.5) head(hit,11.2,0,-6.8,0,1,.35) head(up,7.6,0,5.6,0,-.1,.8) head(gulp,4.4,0,11,0,-.95-.12*sin(u*TAU*9),.7)
  h.jaw=h.jaw+.28*hump(.33,.38,.4,.44,u)*k+(.16*up+.42*gulp*hump(.66,.74,.8,.88,u))
  h.fish=k>.5 and u>.41 and (u<.72 and 1 or max(0,1-(u-.72)/.1)) or 0
  h.tilt=h.tilt+.5*sin(u*TAU*12)*up*.3
end
function hmoves.call(k,u)
  local a=hump(.05,.25,.78,.95,u)*k
  c.pitch,c.z=c.pitch-.16*a,c.z+.7*a
  head(a,3,0,13.2,0,-.7,.45)
  h.jaw=h.jaw+.75*a*(.55+.45*sin(u*TAU*5))
  c.fan=.5*a
end
function hmoves.peck(k,u)
  local a,b=hump(0,.2,.8,1,u)*k,max(0,sin(u*TAU*2.5))
  c.pitch,c.z=c.pitch+.5*a,c.z-3.8*a
  head(a,8.6,0,-6.4-1.4*b,.3*sin(u*TAU),.9+.15*b,.5)
  h.jaw=h.jaw+.4*b*a
end
function hmoves.preen(k,u)
  local a=hump(0,.18,.84,1,u)*k
  c.z=c.z+.2*a
  head(a,.2,2.6,3.6+.5*sin(u*TAU*6),2.35,.75+.2*sin(u*TAU*6),1.5)
  c.open,c.lift,c.tip=.16*a,.3,.1
end
function hmoves.look(k,u)
  local a,b=hump(.04,.18,.42,.52,u)*k,hump(.5,.62,.84,.96,u)*k
  head(max(a,b),4,0,12.4,.95*a-1.05*b,-.06,.6)
end
function hmoves.scratch(k,u)
  local a=hump(0,.2,.82,1,u)*k
  local g=sin(u*TAU*8)
  c.y,c.roll=c.y-1.2*a,c.roll-.06*a
  h.lx,h.lz,h.lp,h.ry=h.lx+(5.6+.8*g)*a,h.lz+(11+1.2*g)*a,.5*a,h.ry-.8*a
  head(a,6.4,1.6,1.2,.3,.6,1.3)
  h.tilt=h.tilt+.3*a
end
if jit then for _,f in pairs(hmoves) do jit.off(f) end end

local function move(s,p)
  local m=s.m
  local act,k,u,pace=p.act,p.k or 0,p.u or 0,p.pace
  local air,fall=p.air or 0,p.fall
  local run=p.run or 0
  local down=(1-air)*(1-fall)
  local wind,hit,follow=p.wind,p.hit,p.follow
  clear()
  for i=1,#hnames do h[hnames[i]]=0 end
  h.hx,h.hz,h.bow=5.2,9.6,1.25
  local walk=pace*down
  local wave=TAU*p.step
  if walk>0 then
    -- The head goes ahead with a jerk two times in each stride. A run opens the wings and stretches the neck.
    local v=2*p.step-floor(2*p.step)
    h.hx=h.hx+((v<.6 and 1-v/.3 or -1+(v-.6)/.2)*1.3*(1-run)+3*run)*walk
    h.hz,h.bow,h.nod=h.hz-3.4*run*walk,1-.4*run*walk,.08*walk
    c.z,c.pitch,c.roll,c.yaw=(.35*cos(2*wave)-.7-1.5*run)*walk,(.06+.2*run)*walk,.05*cos(wave)*walk,.05*sin(wave)*walk
    if run>.15 then c.open,c.lift,c.tip=(run-.15)*walk,.5+.45*sin(2*wave),.2+.5*sin(2*wave-.7) end
  end
  local row=hmoves[act]
  if row and down>.5 then
    row(k,u,p) p.act=nil p.wind,p.hit,p.follow=0,0,0
    wind,hit,follow=0,0,0
  end
  if wind+hit+follow>0 then
    -- The stab: the neck folds, then the whole beak flies ahead.
    head(wind,1.8,0,7.6,0,.1,1.8) head(hit,14.6,0,2,0,.3,.2) head(follow,10,0,4,0,.16,.6)
    h.jaw=h.jaw+.3*wind+.2*follow
  end
  if act=='flinch' then head(k,1.6,0,8.4,.3,-.4,1.3) h.jaw=h.jaw+.6*k
  elseif act=='roar' or act=='screech' then head(k*down,3.8,0,10.4,0,-.6,.5) h.jaw=h.jaw+.8*k end
  if air>0 then
    -- In the air it folds the neck on its shoulders.
    head(air*(1-fall),6.4,0,2.8,0,.05,1.5)
  end
  copy(BASE,ROOT)
  joint(ROOT,ROOT,c.x,c.y,TALL+LONG*down+c.z,c.yaw,c.pitch,c.roll) spot(ROOT,ROOT,0,0,-TALL)
  p.pace=0
  M.bird.move(s,p)
  p.act,p.pace=act,pace
  if row and down>.5 then p.wind,p.hit,p.follow=0,0,0 end
  -- The head stays level. In a fall the neck lies on the ground.
  local bx,by,bz=at(BODY,0,0,0,BASE)
  local f=ease(.35,.95,fall)
  local x,y,z=mix(bx+h.hx,11.5,f),mix(by+h.hy,-5,f),mix(bz+h.hz,1.3,f)
  joint(HEAD,BASE,x,y,max(z,h.fish>0 and 1 or .8),mix(h.look,-.7,f),mix(h.nod,.05,f),h.tilt+1.3*f)
  joint(JAW,HEAD,1.5,0,-.5,0,.03+.6*max(0,h.jaw)+.3*f,0)
  -- Only the strike for a fish goes below the ground, because the fish is under water.
  if act~='fish' and air==0 then lifted(7.4) end
  curve(3,2.6,.7,mix(4.4*h.bow,3,f),mix(2.6*h.bow,-1,f),-.8,-.1,-5.2*h.bow,-1.2*h.bow)
  if c.open>0 then for i=0,1 do wing(m,i,min(1,c.open),c.lift,c.tip,c.sweep,c.puff) end end
  if c.fan>0 then stretch(TAIL,1,1+c.fan,1) end
  joint(FISH,HEAD,4.8-2.6*(1-h.fish),0,-.45,pi/2,0,.2) Z[FISH]=h.fish
  -- Legs. A foot rises high and folds its toes, and comes down far ahead.
  local g=m.stride[1]+(m.stride[2]-m.stride[1])*run
  for i=0,1 do
    local d=1-2*i
    local v=p.step+i*.5
    v=v-floor(v)
    local duty=mix(STAND,.42,run)
    local far=duty*.5*g*walk
    local fx,fz,toes=0,0,0
    if walk>0 then
      if v<duty then fx=far*(1-2*v/duty)
      else
        local e=(v-duty)/(1-duty)
        fx,fz,toes=far*(-1+2*ease(.1,1,e)),sin(e*pi)*(4.6+.6*run)*walk,1.35*hump(0,.3,.55,.95,e)*walk
      end
    end
    local lx,ly,lz,lp
    if i==0 then lx,ly,lz,lp=h.lx,h.ly,h.lz,h.lp else lx,ly,lz,lp=h.rx,h.ry,h.rz,h.rp end
    x,y,z=.7+(i==0 and .6 or -.6)*(1-walk)+fx+lx,d*(1.5+ly),.4+fz+lz
    -- In the air both legs lie straight behind the tail. A dead bird has them on the ground.
    local w=max(air,fall)
    if w>0 then
      local tx,ty,tz=at(BODY,-13+i*1.4*f,d*(.8+1.4*f),-1.6+.8*f,BASE)
      x,y,z=mix(x,tx,w),mix(y,ty,w),mix(z,max(.6,tz),w)
      toes=mix(toes,2.7,w)
    end
    local hx,hy,hz=at(BODY,-.6,d*1.1,-1.6,BASE)
    local kx,ky,kz,ex,ey,ez=H.reach(hx,hy,hz,x,y,z,UP,LOW,-1,0,.12*(1-w)+.3*w)
    spot(HOCK+i,BASE,kx,ky,max(.7,kz)) joint(SHANK+i,BASE,ex,ey,ez,0,toes+lp,0)
  end
  if fall>0 or air==0 then dry(0) end
  copy(ROOT,BASE)
end
M.heron={build=build,move=move,acts={'flinch','roar','heavy','dive','screech','perch','peck','preen','look','scratch','stand','fish','call'}}
end
end
