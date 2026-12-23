-- The large beetles of the pack herds. herds.lua loads this file once.
-- The plan wraps the plan spider, which gives the steps and the movements of a scorpion without a tail. A beetle is one low oval on six
-- short bent legs. It has a shield behind the head, two horns that close like tongs or one that throws a foe, and hard covers over
-- its wings.
return function(M,kit,H)
local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
local limb,ball,egg,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.dot,Rig.bond
local joint,spot,Z=Rig.joint,Rig.spot,Rig.Z
local sin,pi,max,min,sqrt=math.sin,math.pi,math.max,math.min,math.sqrt
local ease,hump,at,copy=H.ease,H.hump,H.at,H.copy
-- The nodes of the plan spider: the front body carries the legs, and the rear body hangs behind it. A leg has the nodes LEG, TOE and FOOT.
local BODY,REAR,LEG,TOE,CLAW,FOOT,ELBOW,THUMB=1,2,8,16,31,40,49,51
-- The parts of a beetle. A pair holds the left side first.
local HORN,COVER,WING,FEEL,HEAD,BASE,OLD=70,72,74,76,78,190,191
local TALL=4.8
local OVER=.76                 -- The part of the fall at which the beetle lies on its back and its legs still move.
-- For the front, the middle and the hind pair of legs: the hip on the body and the point of the foot on the ground
local pairs3={{2.2,3.6,-.7,8.8,9.6},{-2.9,4.1,-.8,-2.4,11.6},{-7,3.7,-.8,-13.4,10}}
-- The three parts of a leg. The last one lies on the ground.
local THIGH,SHANK,SOLE=4.6,5,2.7

-- The options of a look:
--   shell shell2 c rim     The covers, the shield behind the head, the body and its edges
--   leg tip mark eye       The legs, their points, the spots on the covers and the eyes. glow lets the spots and the eyes shine.
--   club                   The ends of the feelers, in the colour of the spots without it
--   horns                  'tongs' or 'spear'
--   wing                   The wings below the covers
local function build(s,o)
  local q={claws=true,shell=o.shell,c=o.c,rim=o.rim,tip=o.tip,mark=o.mark,eye=o.eye,leg=o.leg,k=o.k}
  M.spider.build(s,q)
  local m=s.m
  m.tongs=o.horns~='spear'
  m.idle={{'snap',1.3},{'shrug',1.8},{'clean',2.4}}
  m.z=TALL
  -- Take away the claws, the legs and the covers of the plan below.
  local gone={}
  for i=0,1 do for _,n in ipairs{ELBOW+i,CLAW+i,THUMB+i,3+i} do gone[n]=true end end
  for n=0,7 do gone[LEG+n],gone[TOE+n],gone[FOOT+n]=true,true,true end
  for _,l in ipairs{s.limbs,s.eggs,s.dots} do
    for i=#l,1,-1 do
      local r=l[i]
      if gone[r[9]] or gone[r[10]] or not r[9] and (gone[r[7]] or r[7]==REAR or r[7]==BODY) or r[9]==REAR and r[10]==REAR then table.remove(l,i) end
    end
  end
  local shell,plate,c,rim,mark,eye=o.shell,o.shell2 or o.shell,o.c,o.rim,o.mark,o.eye
  -- Legs: a thick thigh, a shank with a thorn, and a foot with two claws.
  for n=0,7 do if n%4>0 then
    local q,d=pairs3[n%4],n<4 and 1 or -1
    m.legs[n]={q[1],q[2]*d,q[3],q[4],q[5]*d,THIGH,SHANK,SOLE}
    local back=n%4==1 and 1 or -1
    bond(s,BODY,q[1],q[2]*d,q[3],LEG+n,0,0,0,1.75,1.5,c) bond(s,LEG+n,0,0,0,TOE+n,0,0,0,1.4,.95,rim)
    bond(s,TOE+n,0,0,0,FOOT+n,0,0,0,.85,.6,rim)
    s.node=TOE+n limb(s,0,0,.5,back*1.4,d*.6,-.7,.6,.15,o.tip)
    s.node=FOOT+n limb(s,0,0,0,back*1.3,d*.7,-.35,.55,.15,o.tip)
  end end
  -- Rear body: soft rings lie below the covers.
  s.node=REAR
  egg(s,-4.4,0,-.6,7.4,5,3,c)
  for i=0,2 do egg(s,-1.8-i*3.4,0,.5,1,4.9-i*.35,2.9-i*.2,rim) end
  for i=0,1 do
    local d=1-2*i
    s.node=COVER+i
    -- The cover is broad at its shoulder and goes down to the ground at the back.
    egg(s,-5.2,d*1.95,-1.8,8.2,4.2,4.5,shell) local id=s.eggs[#s.eggs].id
    egg(s,-1.8,d*2.5,-1.7,4.4,3.9,4.1,shell) s.eggs[#s.eggs].id=id
    limb(s,.6,d*5.9,-2.6,-8.6,d*5.5,-3.1,.95,.8,rim) limb(s,-8.6,d*5.5,-3.1,-13,d*2.2,-3.3,.8,.6,rim)
    for j=0,2 do egg(s,-1.6-j*3.9,d*(2.2+j%2*2),2.3-j%2*1.4-j*.2,1.5,1.3,.8,mark,o.glow) end
    -- A wing is a leaf of skin. It shows only when the covers stand open.
    s.node=WING+i
    local skin=o.wing or 0xe8c890
    egg(s,-9.5,d*1.2,0,9,3.4,.3,skin,Rig.SHEEN)
    limb(s,0,0,.2,-17,d*2.6,.2,.6,.25,rim) limb(s,-4,d*.4,.2,-14,-d*1,.2,.4,.2,rim)
  end
  -- Front body: a broad shield with a light edge. Its rear edge touches the covers.
  s.node=BODY
  egg(s,.6,0,-.7,5,4.6,2.4,c) egg(s,.6,0,1.1,5,6,3.3,plate)
  limb(s,-2.6,-4.4,2.4,-3,0,3.7,.55,.6,rim) limb(s,-3,0,3.7,-2.6,4.4,2.4,.6,.55,rim)
  for d=-1,1,2 do egg(s,1.6,d*2.8,3.6,1.3,1,.7,mark,o.glow) end
  -- Head
  s.node=HEAD
  egg(s,.6,0,0,2.8,2.7,1.9,rim)
  for d=-1,1,2 do ball(s,1.2,d*2.1,.7,1,eye,o.glow) dot(s,1.9,d*2.6,1,0x1a1026,1.4,1,1) end
  for i=0,1 do
    local d=1-2*i
    -- The feelers end in small clubs.
    bond(s,HEAD,1.8,d*1.6,.9,FEEL+i,0,0,0,.5,.45,rim) s.node=FEEL+i egg(s,.3,0,0,1.15,.75,.75,o.club or mark,o.glow)
    s.node=HORN+i
    if m.tongs then
      limb(s,0,0,0,4.6,d*2.7,.3,1.55,1.35,rim) limb(s,4.6,d*2.7,.3,9,d*2.1,.7,1.35,1,rim) limb(s,9,d*2.1,.7,12.2,-d*.5,1.1,1,.25,o.tip)
      limb(s,5.6,d*2.3,.3,6.6,-d*.2,.3,.95,.2,o.tip)
    else limb(s,0,0,0,3,-d*.8,.1,1.05,.3,o.tip) end
  end
  if not m.tongs then
    -- One long horn rises from the head, and a short one bends over it from the shield.
    s.node=HEAD
    limb(s,2,0,.8,6.6,0,2.8,1.7,1.35,rim) limb(s,6.6,0,2.8,9.6,0,7.2,1.35,.95,rim)
    for d=-1,1,2 do limb(s,9.6,0,7.2,10.8,d*1.9,9.6,.95,.2,o.tip) end
    s.node=BODY limb(s,3.6,0,3.8,7,0,7.4,1.5,1,plate) limb(s,7,0,7.4,9.4,0,7.6,1,.25,o.tip)
  end
end

-- The plan below places the feet. A leg goes from its hip over a low knee to the ankle, and the last part lies on the ground.
-- The legs of a dead one fold over its belly.
local function legs(m,fall)
  local b=ease(.55,1,fall)
  for n=0,7 do if n%4>0 then
    local q,d=m.legs[n],n<4 and 1 or -1
    local x,y,z=at(FOOT+n,0,0,0,BODY)
    if b>0 then x,y,z=x+(q[1]*1.3+1.4-x)*b,y+(3.4*d-y)*b,z+(-6.6-z)*b end
    local u,v=x-q[1],y-q[2]
    local l=SOLE/max(.5,sqrt(u*u+v*v))
    u,v=u*l,v*l
    local kx,ky,kz,ex,ey,ez=H.reach(q[1],q[2],q[3],x-u,y-v,z+.5,THIGH,SHANK,0,.35*d,1)
    spot(LEG+n,BODY,kx,ky,kz) spot(TOE+n,BODY,ex,ey,ez) spot(FOOT+n,BODY,ex+u,ey+v,ez-.3)
  end end
end

local function move(s,p)
  local m=s.m
  local act,k,u,fall=p.act,p.k or 0,p.u or 0,p.fall
  local wind,hit,follow,step,pace=p.wind,p.hit,p.follow,p.step,p.pace
  local dead=fall
  -- In the pose over it lies on its back and works with its legs. One that dies there stays there, and the rules set e.extra for this.
  if fall>0 and p.extra==1 then fall=max(fall,OVER) elseif act=='over' then fall=max(fall,OVER*k) step=(p.time*1.7)%1 end
  local still=(1-pace)*(1-fall)
  local slow=TAU*p.time
  local w,h,f=wind,hit,follow
  -- No blow moves a body that lies on its back.
  if fall>dead then w,h,f=0,0,0 end
  if act=='shrug' then p.act=nil end
  if fall>0 then
    -- The legs work in the air until it lies on its back.
    p.fall,p.act,p.step,p.pace=0,nil,act=='over' and step or (fall*2.4)%1,act=='over' and .9 or .7*(1-ease(.6,1,fall))
    p.wind,p.hit,p.follow=0,0,0
    local b=ease(.08,.72,fall)
    copy(BASE,ROOT)
    joint(ROOT,ROOT,0,0,TALL+6*sin(pi*b),.3*b,0,pi*(b+.06*sin(fall*TAU*2)*(1-ease(.7,1,fall))*ease(.5,.7,fall))) spot(ROOT,ROOT,0,0,-TALL)
  end
  M.spider.move(s,p)
  if fall>0 then copy(ROOT,BASE) end
  p.fall,p.act,p.step,p.pace,p.wind,p.hit,p.follow=dead,act,step,pace,wind,hit,follow
  -- open is the angle of the horns, lift their pitch, cover the wings and buzz their beat. fx, up and rear move the body ahead, up
  -- and turn its front down. The feet stay on the ground, but the front ones leave it when the body rears.
  local open,lift,cover,buzz,nod=.1+.07*sin(slow)*still,0,0,0,.05*sin(slow+1)*still
  local fx,up,rear=0,0,0
  local big=act=='heavy' or act=='spit' or act=='web' or act=='sweep' or act=='leap'
  if w+h+f>0 then
    local e=big and k or 1
    if act=='heavy' and m.tongs then
      -- Up on the hind legs with open horns, then down on the foe. The horns close, and the head lifts what they hold.
      local g=sin(u*TAU*9)
      fx,up,rear=(-3*w+2*h+1*f)*k,(4.6*w-.6*h)*k,(-.72*w+.2*h-.1*f+.02*g*w)*k
      open,nod=open+(1*w-.24*h-.24*f)*k,nod+(.16*w+.1*h-.55*f+.14*g*f)*k
    elseif act=='heavy' then
      -- The long horn goes down under the foe, and the whole body throws it up.
      fx,up,rear=(-3.4*w+3*h+1.4*f)*k,(-.7*w+3.4*h+1.2*f)*k,(.24*w-.62*h-.2*f)*k
      nod=nod+(.62*w-.6*h-.24*f)*k
    else
      open,lift,nod=open+(.75*w-.2*h-.1*f)*e,(big and -.5*f or -.15*f)*e,nod+(.34*w-.1*h-.5*f*(big and 1 or .4))*e
      rear,up=(-.2*w+.08*h)*e,(1*w-.4*h)*e
    end
  end
  if act=='roar' then
    local a=hump(.04,.2,.8,.98,u)*k
    open,nod,cover,buzz=open+(.7+.12*sin(u*TAU*7))*a,nod-.1*a,a,a
    fx,up,rear=-1.6*a,3.2*a,-.42*a
  elseif act=='leap' then
    cover=max(cover,ease(0,.3,w)*k) buzz=cover
  elseif act=='flinch' then open,cover,nod,rear,up=open+.5*k,.35*k,nod-.35*k,-.2*k,1.4*k
  elseif act=='snap' then open=open+(.75*max(0,sin(u*TAU*2.5))-.12)*k
  elseif act=='shrug' then local a=hump(.05,.2,.4,.55,u)*k cover,buzz,open=.4*a,a,open+.1*a+.4*hump(.6,.7,.72,.8,u)*k
  elseif act=='clean' then nod=nod+.3*k
  elseif act=='burrow' then up=-1.6*k end
  if fx~=0 or up~=0 or rear~=0 then
    copy(OLD,BODY)
    joint(BODY,BODY,fx,0,up,0,rear,0)
    H.carry(REAR,OLD,BODY)
    -- When the front goes up, the hind body bends at its joint, so it does not go into the ground.
    if rear<0 then joint(REAR,REAR,0,0,0,0,-.55*rear,0) end
  end
  if fall>0 then
    cover,open=.2*ease(.5,.9,fall),open+.35*fall
    -- On its back, the head bends to the belly, so a long horn lies on the ground.
    if not m.tongs then nod=nod+.75*ease(.25,.75,fall) end
  end
  joint(HEAD,BODY,5,0,.2,.05*sin(TAU*step)*pace,nod,0)
  legs(m,fall)
  for i=0,1 do
    local d=1-2*i
    if m.tongs then joint(HORN+i,HEAD,2.2,d*1.4,0,d*open,lift-.05,0) else joint(HORN+i,HEAD,2.6,d*1.5,-.7,d*open,0,0) end
    joint(COVER+i,REAR,.6,d*.5,3.1,-d*1.25*cover,.42*cover,d*.5*cover)
    -- The wings beat fast behind the covers.
    joint(WING+i,REAR,-.6,d*1.2,2.6,-d*(.1+.5*cover),.34*cover+.3*sin(TAU*(u<1 and u*14 or p.time*4)+i*.5)*buzz,d*.3*cover)
    Z[WING+i]=cover>.25 and 1 or 0
    -- One feeler after the other goes over the ground.
    local g=act=='clean' and k*max(0,d*sin(u*TAU*2)) or 0
    spot(FEEL+i,HEAD,6.4-1.6*g+.5*sin(slow*2+i*2)*still,d*(4.8-2.4*g+.7*sin(slow+i)*still),3.2-3.4*g+.6*sin(TAU*2*step+i*pi)*pace+.6*sin(slow*2+i)*still)
  end
end
if jit then jit.off(build) jit.off(legs) end
local acts={}
for i,n in ipairs(M.spider.acts) do acts[i]=n end
acts[#acts+1]='shrug' acts[#acts+1]='over'
M.beetle={build=build,move=move,acts=acts}
end
