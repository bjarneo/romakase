-- The animals of the mire: the crocodile and the giant frog. herds.lua loads this file once.
-- Both wait under water. In the pose lurk the body goes down and its nodes get thin, and only the parts above the water stay.
return function(M,kit,H)
local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
local limb,ball,egg,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.dot,Rig.bond
local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
local sin,cos,pi,max,min,abs,sqrt,atan2,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.atan2,math.floor
local ease,hump,mix,at,copy,reach,above=H.ease,H.hump,H.mix,H.at,H.copy,H.reach,H.above
local ink,bone=0x1a1026,0xf1e6c8
-- Reset the pose table q to the numbers of normal.
local function resetter(normal)
  local keys={}
  for n in pairs(normal) do keys[#keys+1]=n end
  table.sort(keys)
  return function(q) for i=1,#keys do local n=keys[i] q[n]=normal[n] end end
end

-- The way under the water. sink goes from 0 to 1. The legs fold into the body and disappear first, below the trunk. The trunk gets
-- smaller last, when the parts of the surface are in their place. So no bare bones show on the way.
local function fold(first,last,body,sink)
  local e,v=ease(.05,.55,sink),1-ease(.28,.56,sink)
  local b=N+body*12
  for n=first,last do
    local a=N+n*12
    a[3],a[7],a[11]=mix(a[3],b[3],e),mix(a[7],b[7],e),mix(a[11],b[11],e)
    Z[n]=v
  end
end
local function trunk(sink) return 1-ease(.66,.9,sink) end
local function surface(sink) return ease(.46,.7,sink) end

-- The crocodile ---------------------------------------------------------------------------
do
-- Nodes. The legs follow the order hind left, hind right, front left, front right. The plates, the bumps of the eyes and the nose have
-- nodes of their own, because they stay above the water.
local TRUNK,RUMP,CHEST,NECK,SKULL,JAW,EYE=1,2,3,4,5,6,7
local UPPER,LOWER,FOOT,TAIL=8,12,16,20
local BONY,BONYRUMP,BONYCHEST,CREST,BUMP,NOSE,WASH,BASE=30,31,32,33,38,39,40,41
local LINKS=6
-- The nodes that go under the water
local wet={TRUNK,RUMP,CHEST,NECK,SKULL,JAW}
-- The ground of one cycle of the walk and of the run, and the part of it in which a foot stands
local WALK,RUN,STAND,FLY=16,27,.64,.47
local HIP=-5.5
-- The options of a look:
--   c back belly       The skin, the plates and the lower side
--   shin mouth eye     The feet, the inside of the mouth and the eyes
--   moss moss2         The colours of the moss on the back of an old one
--   scar               The colour of its scars. It has also lost teeth, and one eye is blind.
local function build(s,o)
  local m=s.m
  local c,back,belly=o.c,o.back or o.c,o.belly or o.c
  local old=o.scar
  m.size,m.tread,m.leg,m.held,m.falls=o.k or 1,9,WALK/(13.6*1.26),.55,1.2
  m.stride={WALK,RUN,16,62,5}
  -- One number for the whole trunk, so no ink divides it.
  s.node=TRUNK egg(s,0,0,0,7.6,4.8,2.95,c)
  local skin=s.eggs[#s.eggs].id
  local function smooth(l) l[#l].id=skin end
  s.node=CHEST egg(s,0,0,0,4.8,4.2,2.85,c) smooth(s.eggs)
  s.node=RUMP egg(s,0,0,0,5,4,2.8,c) smooth(s.eggs)
  bond(s,CHEST,1.5,0,0,NECK,0,0,0,3.5,3.1,c) smooth(s.limbs)
  s.node=TRUNK egg(s,0,0,-1,8.4,4.5,2.35,belly)
  s.node=NECK egg(s,.5,0,-1.1,4,3,2.1,belly)
  -- Tail
  local r={3.2,2.7,2.25,1.8,1.4,1,.45}
  bond(s,RUMP,-2,0,0,TAIL,0,0,0,r[1],r[2],c) smooth(s.limbs)
  for i=0,LINKS-2 do bond(s,TAIL+i,0,0,0,TAIL+i+1,0,0,0,r[i+2],r[i+3],i%2==0 and back or c) end
  -- Plates in three rows from the neck to the hips. The end of the tail has one row, as high as a comb.
  local function plate(x,y,z,k,col) limb(s,x+.7*k,y,z-.5,x-1*k,y*1.02,z+1.25*k,1.05*k,.2,col or back) end
  for i=-1,2 do
    s.node=BONY
    for y=-1,1 do plate(i*3.2-1.6,y*2.5,2.75-abs(y)*.75,y==0 and 1.05 or .9) end
  end
  for y=-1,1,2 do s.node=BONYCHEST plate(1,y*2,2.1,.9) plate(4,y*1.2,2.35,.75) s.node=BONYRUMP plate(-.6,y*1.8,2.15,.9) end
  for i=0,4 do s.node=CREST+i limb(s,.8,0,r[i+2]*.6,-1.4,0,r[i+2]+1.7-.2*i,1.15-.08*i,.2,back) end
  -- Legs: short, with three toes.
  for l=0,3 do
    local hind=l<2
    bond(s,UPPER+l,0,0,0,LOWER+l,0,0,0,hind and 2.05 or 1.75,1.35,c) bond(s,LOWER+l,0,0,0,FOOT+l,0,0,.1,1.3,1.05,o.shin or back)
    s.node=FOOT+l
    for j=-1,1 do limb(s,.2,j*.4,0,2.5-abs(j)*.4,j*1.35,-.35,.95,.35,o.shin or back) end
  end
  -- Head. The upper jaw is long and flat, and it ends in a broad nose.
  s.node=SKULL
  egg(s,.9,0,.1,3.7,3.05,1.85,c)
  limb(s,2.6,0,.2,9.4,0,-.05,1.75,1.3,c)
  egg(s,6.4,0,-.2,5.6,1.95,.95,c)
  s.node=NOSE egg(s,10.6,0,.25,1.55,1.6,1.1,c) for d=-1,1,2 do ball(s,10.9,d*.75,1.05,.52,back) end
  s.node=BUMP for d=-1,1,2 do egg(s,1.7,d*1.75,1.85,1.75,1.2,1.2,back) end
  s.node=EYE
  for d=-1,1,2 do
    local blind=old and d>0
    dot(s,2.5,d*2.35,1.95,ink,2,3,2) dot(s,2.7,d*2.4,2,blind and 0xe4e8ee or o.eye or 0xf4c22e,2.6,2,2)
  end
  s.node=SKULL
  for d=-1,1,2 do
    for i=0,3 do if not (old and i==1 and d>0) then limb(s,3.6+i*2.1,d*(1.75-.08*i),-.65,3.8+i*2.1,d*(1.9-.08*i),-1.95+(i%2)*.35,.42,.12,bone) end end
  end
  s.node=JAW
  limb(s,.2,0,-.6,10,0,-.5,1.75,1.15,belly) egg(s,5.6,0,-.35,5.6,1.9,.9,o.jawc or c)
  egg(s,5.4,0,.35,5.1,1.45,.5,o.mouth or 0xd8776e)
  for d=-1,1,2 do for i=0,2 do if not (old and i==2 and d<0) then limb(s,4.8+i*2.3,d*(1.65-.1*i),.2,4.9+i*2.3,d*(1.75-.1*i),1.45,.4,.12,bone) end end end
  if o.moss then
    -- Moss grows on the plates and hangs from the sides.
    s.node=BONY
    egg(s,2.6,1.4,2.2,2.6,1.7,1,o.moss) egg(s,-2.4,-1.6,2.1,2.8,1.8,1,o.moss) egg(s,-4.4,1.7,1.7,1.8,1.5,.9,o.moss2 or o.moss) egg(s,5.2,-1.2,1.8,1.7,1.4,.8,o.moss2 or o.moss)
    -- The strands hang from the trunk, so they are under water in the pose lurk.
    s.node=TRUNK
    for i=-1,1 do for d=-1,1,2 do limb(s,i*3+d*.8,d*4,.9,i*3+d*.6-.5,d*4.75,-1.5-(i%2)*.7,.95,.25,(i+d)%2==0 and o.moss or o.moss2 or o.moss) end end
    s.node=BUMP egg(s,-.6,.4,1.7,1.5,1.4,.7,o.moss)
    s.node=CREST+1 egg(s,-.3,.5,1.7,1.5,1,.8,o.moss2 or o.moss)
  end
  if old then
    s.node=SKULL limb(s,3.4,1.5,1.5,1.2,2.7,.5,.34,.24,old) limb(s,6.4,-.4,1.35,7.6,.9,1.05,.32,.22,old)
    s.node=TRUNK for i=0,2 do limb(s,1.8-i*1.5,4.1,1.6,.7-i*1.5,4.75,-.5,.36,.24,old) end
  end
  -- A strip of the back at the height of the water. It shows only in the pose lurk.
  s.node=WASH egg(s,0,0,0,8.4,2.9,.75,c) egg(s,13.2,0,-.1,2.6,1.7,.5,c)
  m.mouth={JAW,8,0,.6}
  m.idle=o.idle or {{'look',3},{'gape',4.5,.25,.79},{'swish',2.6},{'snap',1.1}}
end

-- x y z yaw pitch roll   the body, from the hips
-- bend                   the whole body in a bow to the left
-- hp hw ht hz            the head: its pitch, its turn to the left, the left side up, and its height
-- jaw lid                the mouth and closed eyes
-- tl tb tc ts            the tail: its lift, the bend up of each link, the curl to the left and the size of its sway
-- fx fz gx gz wide       the front and the hind feet: forward and up, and all feet to the outside
-- tuck                   1 lays the legs back along the body
-- sink                   1 is under water
local normal={x=0,y=0,z=0,yaw=0,pitch=0,roll=0,bend=0,hp=.04,hw=0,ht=0,hz=0,jaw=0,lid=0,tl=-.04,tb=0,tc=.03,ts=1,fx=0,fz=0,gx=0,gz=0,wide=0,tuck=0,sink=0}
local pose,to,three=H.poses(normal)
local reset=resetter(normal)
local HURT=pose{x=-2.2,z=1.4,pitch=-.16,bend=.3,hp=-.55,hw=.6,ht=.3,hz=1.4,jaw=.85,tl=.12,tc=-.16,fx=-.6}
local BELLOW=pose{z=1.4,pitch=-.2,hp=-.62,hz=2.2,jaw=.95,tl=.42,tb=.05,ts=2.4,fx=1,wide=.6}
local HUSH=pose{z=-.2,hp=.1,hz=-.6,jaw=.1,tl=.1}
-- The bite: the head goes up with a wide mouth, and the jaws close far in front.
local WIDE=pose{x=-3.6,z=1.8,pitch=-.2,bend=.14,hp=-.5,hw=.22,hz=1.6,jaw=1.25,tl=.06,tc=-.12,fx=.8,gx=2.2}
local SHUT=pose{x=6.4,z=1,pitch=-.02,hp=.1,hz=-.4,jaw=0,tl=.02,tc=.02,fx=4.2,gx=-2.2}
local HOLD=pose{x=3,z=.6,hp=.06,jaw=.08,tc=.05,fx=2.2,gx=-1}
-- The tail: the body bends like a bow, and then the tail cuts across.
local BOW=pose{x=.6,yaw=-.34,bend=.5,hw=.42,hp=-.12,jaw=.45,tl=.02,tc=-.34,ts=.2,z=.5,wide=.6}
local WHIP=pose{x=-.4,yaw=.4,bend=-.42,hw=-.3,hp=-.1,jaw=.7,tl=.03,tc=.36,ts=0,z=.9,wide=.8}
local PAST=pose{yaw=.26,bend=-.22,hw=-.1,jaw=.2,tc=.26,ts=.3,wide=.4}
local BASK=pose{z=-.35,hp=-.44,hz=.9,jaw=1.15,lid=1,tc=.07,ts=.3,wide=.9,fx=.6}
local UNDER=pose{z=-5.3,hp=0,jaw=0,tl=-.02,tc=0,ts=1.4,sink=1,tuck=1}
-- Out of the water: the tail pushes, and the body comes up with the mouth open.
local BREACH=pose{x=3,z=5.6,pitch=-.78,hp=-.62,hz=.8,jaw=1.3,tl=-.34,tb=.05,ts=0,fx=5.4,fz=9.5,gx=-1.4,wide=1.2}
local SLAM=pose{x=5.4,z=.2,pitch=.02,hp=.12,jaw=.04,tl=.16,fx=2.6,gx=-1,wide=1}
local TWIST=pose{x=0,z=2.6,hp=0,jaw=.3,tl=.02,tc=.12,ts=2.6,tuck=1}
local GONE=pose{z=.4,hp=.16,hw=.3,hz=-.2,jaw=.75,lid=1,tl=.02,tc=.1,ts=0,bend=.12,tuck=.25}
-- The rise, the blow and the way back of the movements that strike.
local bite,lash={WIDE,SHUT,HOLD},{BOW,WHIP,PAST}

local moves={}
function moves.flinch(q,k,u) to(q,HURT,k*hump(0,.14,.34,1,u)) end
-- The bellow: head and tail go up, and the whole body trembles so that water dances on the back.
function moves.roar(q,k,u)
  to(q,HUSH,k*hump(0,.1,.14,.26,u))
  local a=k*hump(.12,.28,.8,1,u)
  to(q,BELLOW,a)
  local s=sin(u*TAU*15)*a
  q.z,q.hp,q.jaw,q.roll=q.z+.28*s,q.hp+.04*s,q.jaw-.1*a+.1*s,q.roll+.02*s
end
function moves.heavy(q,k,u,w,h,f)
  three(q,bite,w*k,h*k,f*k)
  -- It shakes what it holds.
  local s=sin(u*TAU*6)*f*k
  q.hw,q.bend,q.ht=q.hw+.42*s,q.bend-.14*s,q.ht+.16*s
end
function moves.sweep(q,k,u,w,h,f) three(q,lash,w*k,h*k,f*k) end
function moves.gape(q,k,u,w,h,f,p)
  local a=u<1 and k*hump(0,.24,.8,1,u) or ease(0,1,k)
  to(q,BASK,a)
  q.jaw=q.jaw+.05*sin(TAU*p.time)*a
end
function moves.lurk(q,k,u,w,h,f,p)
  to(q,UNDER,ease(0,1,k))
  q.z=q.z+.3*sin(TAU*p.time*.5)*k
end
function moves.leap(q,k,u,w,h,f,p)
  -- In the water it starts from below, and the head rises a little before the jump. On land it presses its body flat first.
  local fly=min(1,h+w*ease(0,.35,p.hop or 0))
  if p.joined then
    local top=p.free and .5 or p.at or .5
    to(q,UNDER,(1-fly)*(1-ease(top-.04,top+.04,u))*k)
    q.z=q.z+.9*w*(1-fly)*k
  else q.z,q.gx,q.fx,q.wide,q.hp=q.z-.3*w*k,q.gx+2.4*w*k,q.fx-1.6*w*k,q.wide+1.4*w*k,q.hp-.14*w*k end
  to(q,BREACH,fly*k)
  to(q,SLAM,f*k)
end
-- It holds the prey and turns two times around its own axis.
function moves.roll(q,k,u,w,h,f,p)
  local a=u<1 and k*hump(0,.14,.86,1,u) or ease(0,1,k)
  to(q,TWIST,a)
  local s=u<1 and 2*ease(.08,.92,u) or p.time
  -- The angle is 0 after each whole turn. So a roll that stops too early goes on to the nearest whole turn.
  q.spin=TAU*(s-floor(s+.5))*min(1,k)
  q.tc=q.tc+.2*sin(q.spin)*a
end
function moves.look(q,k,u)
  local a,b=hump(.06,.24,.42,.5,u)*k,hump(.46,.64,.84,.97,u)*k
  q.hw,q.hp,q.hz,q.bend=q.hw+.62*a-.66*b,q.hp-.12*(a+b),q.hz+.5*(a+b),q.bend+.12*a-.14*b
end
function moves.swish(q,k,u)
  local a=k*hump(0,.14,.8,1,u)
  q.tc,q.ts=q.tc+.24*sin(u*TAU*1.5)*a,1+2*a
  q.hw=q.hw-.14*sin(u*TAU*1.5-.5)*a
end
-- A quick bite at a fly.
function moves.snap(q,k,u)
  local a,b=k*hump(0,.3,.42,.5,u),k*hump(.42,.5,.56,1,u)
  q.jaw,q.hp,q.x,q.hz=q.jaw+.7*a,q.hp-.34*a-.1*b,q.x+1.6*b,q.hz+1.2*a
end
local strike={heavy=true,sweep=true,leap=true}

local q={spin=0}
local function move(s,p)
  local m=s.m
  local t,time,fall=p.step,p.time,p.fall
  local pace,run=min(1,p.pace)*(1-fall),min(1,p.run)
  local act,k,u=p.act,p.k or 0,p.u or 0
  local w,h,f=p.wind,p.hit,p.follow
  local turn=p.turn or 0
  local on,round=cos(turn),sin(turn)
  if turn~=0 then run=run*max(0,on) end
  reset(q)
  q.spin=0
  copy(BASE,ROOT)
  local wave=TAU*t
  local breath=sin(TAU*time)*(1-pace)*(1-fall)
  -- In a walk the body goes up on its legs. A run is low, and the whole spine bends from side to side.
  local wag=pace*(.13+.09*run)
  q.z=pace*(1.7-.9*run+.22*cos(2*wave))+.12*breath
  q.roll,q.yaw=.05*pace*sin(wave),-.12*round*pace
  q.hp,q.jaw=q.hp-.06*pace*run,.16*pace*run
  q.hw=-.34*round*pace
  q.ts=q.ts+pace*(1.4+run)
  local row=act and moves[act]
  if row then
    if strike[act] then w,h,f=H.stroke(p,u) end
    row(q,k,u,w,h,f,p)
  elseif w+h+f>0 then
    -- A bite to the side.
    q.x,q.bend,q.hw=q.x-1.6*w+3.6*h+1.2*f,q.bend-.2*w+.1*h,q.hw-.4*w+.2*h
    q.hp,q.hz,q.jaw,q.z=q.hp-.24*w+.06*h,q.hz+.8*w,q.jaw+.95*w,q.z+.7*w+.4*h
    q.ht,q.tc=q.ht-.2*w+.14*h,q.tc+.1*w-.12*h
  end
  if fall>0 then
    -- It throws the head up, twists on its back, and the pale belly shows.
    local a,b=hump(0,.14,.24,.5,fall),ease(.2,.72,fall)
    to(q,HURT,a) to(q,GONE,b)
    q.spin=pi*b
    q.z=q.z+3.4*sin(pi*b)
    q.tc,q.ts=q.tc+.3*sin(fall*TAU*1.5)*(1-ease(.6,1,fall)),2*(1-fall)
  end
  local sink=max(0,min(1,q.sink))
  local z=3.1+q.z
  -- 1 while the body is on its side or on its back
  local over=min(1,3*abs(sin(q.spin*.5)))
  if q.spin~=0 then
    -- The turn goes around the axis of the body. Its axis stays above the ground.
    local high=3.1+q.z*(1-.4*over)
    joint(ROOT,ROOT,0,0,high,0,0,q.spin) spot(ROOT,ROOT,0,0,-z)
  end
  local ground=q.spin~=0 and ROOT or BASE
  -- The spine. Each part turns a little more than the part behind it.
  joint(RUMP,ROOT,HIP+q.x,q.y,z,q.yaw+wag*sin(wave),q.pitch,q.roll)
  joint(TRUNK,RUMP,5.4,0,.1,-wag*.6*sin(wave)+q.bend*.5,0,0)
  joint(CHEST,TRUNK,5.2,0,-.05+.1*breath,-wag*1.1*sin(wave-.4)+q.bend*.5,0,0)
  joint(NECK,CHEST,4.4,0,.2+q.hz*.35,q.bend*.4+q.hw*.4+wag*.5*sin(wave-.6),-q.pitch*.35,0)
  joint(SKULL,NECK,2.2,0,.2+q.hz*.65,q.hw*.6+wag*.4*sin(wave-.6),q.hp-q.pitch*.65,q.ht)
  joint(JAW,SKULL,-.2,0,-.85,0,.62*max(0,q.jaw),0)
  spot(BUMP,SKULL,0,0,0) spot(NOSE,SKULL,0,0,0) spot(EYE,SKULL,0,0,0)
  spot(BONY,TRUNK,0,0,0) spot(BONYRUMP,RUMP,0,0,0) spot(BONYCHEST,CHEST,0,0,0)
  if q.lid>.5 then Z[EYE]=0 end
  -- Tail. It lies on the ground, and a wave goes through it.
  local x,y,g=at(RUMP,-4.2,0,-.1,ground)
  local yaw=q.yaw+wag*sin(wave)*.6
  spot(TAIL,ground,x,y,g)
  for i=0,LINKS-2 do
    local e=q.tl+q.tb*i
    local a=yaw+q.tc*(i+1)*(1+.06*i)+q.ts*(.05*sin(TAU*time*.5-i*.7)*(1-pace)+.1*pace*sin(wave+1.2-i*.75))*(1+.3*i)
    local l=4.7-.15*i
    x,y,g=x-l*cos(e)*cos(a),y-l*cos(e)*sin(a),g+l*sin(e)
    if over<1 and sink==0 then g=mix(max(2.1-.33*i,g-1.4*(1-pace*.6)*(q.tl<.05 and 1 or 0)),g,over) end
    joint(TAIL+i+1,ground,x,y,g,a,0,0)
    if over>0 then above(TAIL+i+1,BASE,2.1-.33*i) end
    if i<5 then local c=N+(TAIL+i)*12 joint(CREST+i,ground,0,0,0,a,-e,0) local b=N+(CREST+i)*12 b[3],b[7],b[11]=c[3],c[7],c[11] end
  end
  -- Legs. The diagonal pairs go together.
  local duty=mix(STAND,FLY,run)
  local far=duty*.5*mix(WALK,RUN,run)*pace
  for l=0,3 do
    local hind,d=l<2,l%2==0 and 1 or -1
    local v=t+((l==0 or l==3) and 0 or .5)
    v=v-floor(v)
    local step,lift=0,0
    if pace>0 then
      if v<duty then step=1-2*v/duty
      else local e=(v-duty)/(1-duty) step=-1+2*e*e*(3-2*e) lift=sin(e*pi)*(1.7+.8*run)*pace end
    end
    local lx,ly=(hind and HIP+1 or 5.9),d*(6.5+q.wide)
    if hind then lx,lift=lx+q.gx+(d>0 and .8 or -.7)*(1-pace),lift+q.gz else lx,lift=lx+q.fx+(d>0 and -.7 or .8)*(1-pace),lift+q.fz end
    lx,ly=lx+step*far*(on+round*ly/9),ly-step*far*round*lx/9
    local lz=.95+lift
    local node=hind and RUMP or CHEST
    local sx,sy,sz=at(node,hind and .8 or -.4,d*3.1,-.4,ground)
    -- The legs lie along the body in the water and in a roll.
    if q.tuck>0 then
      local tx,ty,tz=at(node,hind and -6.4 or -6.6,d*(hind and 3.6 or 4.6),-.8,ground)
      lx,ly,lz=mix(lx,tx,q.tuck),mix(ly,ty,q.tuck),mix(lz,tz,q.tuck)
    end
    -- The legs of a dead one stand up to the sides.
    if fall>0 then
      local b=ease(.3,.85,fall)
      lx,ly,lz=mix(lx,sx+(hind and -1.6 or 1.8),b),mix(ly,sy+d*4.4,b),mix(lz,sz-3.4-d*.5,b)
    end
    local kx,ky,kz,ex,ey,ez=reach(sx,sy,sz,lx,ly,lz,4.1,4.2,hind and .4 or -.4,d,-.2)
    spot(UPPER+l,ground,sx,sy,sz) spot(LOWER+l,ground,kx,ky,kz)
    joint(FOOT+l,ground,ex,ey,ez,d*(hind and .5 or .35)*(1-q.tuck)+q.tuck*pi,lift>.4 and .35 or 0,0)
    if over>0 then above(LOWER+l,BASE,1.4) above(FOOT+l,BASE,1) end
  end
  -- Under water. The body goes down first, and then the parts below the surface get thin and disappear.
  if sink>0 then
    fold(UPPER,UPPER+1,RUMP,sink) fold(LOWER,LOWER+1,RUMP,sink) fold(FOOT,FOOT+1,RUMP,sink)
    fold(UPPER+2,UPPER+3,CHEST,sink) fold(LOWER+2,LOWER+3,CHEST,sink) fold(FOOT+2,FOOT+3,CHEST,sink)
    local v=trunk(sink)
    for i=1,#wet do Z[wet[i]]=v end
    -- The tail goes down from its end to its root, and only the comb at the root stays.
    for i=0,LINKS-1 do Z[TAIL+i]=1-ease(.5-.07*i,.86-.08*i,sink) end
    for i=0,4 do Z[CREST+i]=i<2 and 1-.2*sink or 1-ease(.5-.07*i,.86-.08*i,sink) end
    p.under=.8*sink
    local x,y=at(TRUNK,0,0,0,BASE)
    joint(WASH,BASE,x,y,.1+.3*sin(TAU*time*.5)*k,q.yaw,0,0)
    Z[WASH]=surface(sink)
  else Z[WASH]=0 end
  copy(ROOT,BASE)
end
if jit then jit.off(fold) for _,g in pairs(moves) do jit.off(g) end end
M.crocodile={build=build,move=move,acts={'flinch','roar','heavy','sweep','leap','lurk','roll','gape','look','swish','snap'},joins={leap='lurk'}}
end

-- The giant frog --------------------------------------------------------------------------
-- It sits still on the ground and then jumps. So the body stands in one place for a third of each stride, and it covers all of the
-- ground in the air. In a slow walk these are short hops.
do
-- Nodes. A pair holds the left side first.
local BODY,HEAD,JAW,SAC,BASE,WASH,BUMP,EYE=1,2,3,4,5,6,7,9
local THIGH,SHANK,HOCK,FOOT,ARM,FORE,HAND,BAR=11,13,15,17,19,21,23,28
local TONGUE,BEND,TIP=25,26,27
local wet={BODY,HEAD,JAW,SAC}
-- The bones of a hind leg and of a front leg, and the ground of one hop in a walk and in a run
local thigh,shank,cannon,upper,fore,sole=7.9,8.2,5.8,4.7,5,.85
local WALK,RUN,TREAD=15,44,8.6
-- The place of the feet at rest
local HX,HY,FX,FY=3.4,8.6,8.4,5.6
-- The options of a look:
--   c dark belly       The skin, its marks and the pale lower side
--   web eye            The skin between the toes and the eyes
--   tongue mouth       The tongue and the inside of the mouth
local function build(s,o)
  local m=s.m
  local c,dark,pale,web=o.c,o.dark or 0x1f2a22,o.belly or 0xf0e4b0,o.web or o.c
  m.size,m.tread,m.leg,m.held,m.falls,m.first=o.k or 1,TREAD,WALK/(13.6*1.26),.4,1,.36
  m.stride={WALK,RUN,16,84,4.5}
  -- Trunk: a broad body that is higher at the front.
  s.node=BODY
  egg(s,0,0,0,8,6.3,4.9,c) local skin=s.eggs[#s.eggs].id
  egg(s,.8,0,-1.5,7.6,5.9,3.9,pale)
  for d=-1,1,2 do
    limb(s,4.6,d*5.3,1.5,-4.8,d*5,.4,1.5,.8,dark)
    egg(s,-1.6,d*2.9,3.4,2.7,1.7,1.3,dark) egg(s,3.2,d*2.3,3.8,1.9,1.35,1.05,dark)
  end
  egg(s,-5.2,0,3,2.1,2.1,1.3,dark)
  -- Head: broad and flat, with a mouth from side to side.
  s.node=HEAD
  egg(s,1,0,.5,5.5,6,3.1,c) s.eggs[#s.eggs].id=skin
  egg(s,4.1,0,.2,3.6,4.6,2.15,c) s.eggs[#s.eggs].id=skin
  egg(s,1.4,0,3,2.4,1.5,.8,dark)
  for d=-1,1,2 do
    limb(s,6.6,d*2.7,.5,-.2,d*5.6,.8,.7,1.25,dark)
    dot(s,7.4,d*1.15,1.35,ink,1.8,2,1)
  end
  s.node=JAW
  egg(s,4.6,0,-.7,5.6,5.6,1.7,pale) egg(s,4.8,0,.35,5,5,.7,o.mouth or 0xb8405a)
  s.node=SAC egg(s,0,0,0,3.7,4.3,2.3,pale)
  -- Eyes: two high bumps, and each eye has a flat pupil.
  for i=0,1 do
    local d=1-2*i
    s.node=BUMP+i ball(s,0,0,0,2.35,c)
    s.node=EYE+i ball(s,.75,d*.95,.45,1.75,o.eye or 0xffb62e) dot(s,2.1,d*2.1,.6,ink,2.4,3,2)
  end
  -- Hind legs: they fold beside the body like a letter Z. Black bars cross them.
  for i=0,1 do
    local d=1-2*i
    bond(s,THIGH+i,0,0,0,SHANK+i,0,0,0,2.9,2.25,c) bond(s,SHANK+i,0,0,0,HOCK+i,0,0,0,2.2,1.35,c)
    s.node=BAR+i ball(s,0,d*.25,.35,2.5,dark) s.node=BAR+2+i ball(s,0,d*.25,.25,1.95,dark)
    bond(s,HOCK+i,0,0,0,FOOT+i,0,0,0,1.35,1.05,c)
    s.node=FOOT+i
    egg(s,2.7,0,-.25,3.1,2.8,.42,web)
    for j=-1,1 do limb(s,0,0,0,6-abs(j)*.8,j*2.5,-.2,.95,.55,c) ball(s,6-abs(j)*.8,j*2.5,-.1,.8,web) end
    -- Front legs: the fingers turn to the middle.
    bond(s,ARM+i,0,0,0,FORE+i,0,0,0,1.75,1.3,c) bond(s,FORE+i,0,0,0,HAND+i,0,0,0,1.35,1.05,dark)
    s.node=HAND+i
    for j=-1,1 do limb(s,0,0,0,3-abs(j)*.4,j*1.7,-.15,.85,.45,c) ball(s,3-abs(j)*.4,j*1.7,-.1,.7,web) end
  end
  -- The tongue is flat and soft, and it has two round ends.
  local red=o.tongue or 0xe8657f
  bond(s,TONGUE,0,0,0,BEND,0,0,0,1.45,1.15,red) bond(s,BEND,0,0,0,TIP,0,0,0,1.15,1.35,red)
  s.node=TIP for d=-1,1,2 do ball(s,.4,d*.95,0,1.75,0xf7a0ae) end
  -- What shows above the water: the top of the head, the nose and a part of the back.
  s.node=WASH
  egg(s,6.6,0,-.1,4.6,4.6,.95,c) egg(s,10.9,0,.05,1.5,1.9,.75,c) egg(s,-3.4,0,-.15,4.4,3.3,.8,c) egg(s,-3.6,0,.35,2,1.5,.5,dark) egg(s,6.3,0,.6,2,1.4,.4,dark)
  m.mouth={JAW,9,0,.8}
  m.idle=o.idle or {{'swell',2.8},{'look',2.4},{'wipe',1.7},{'swell',2.8}}
end

-- x y z yaw pitch roll    the body, from its place in a sitting frog
-- hx hz hp hw ht          the head: forward, up, its pitch, its turn to the left and the left side up
-- jaw sac eye lid         the mouth, the size of the throat, how far the eyes go into the head, and closed eyes
-- out                     the tongue, from 0 to 1
-- ax ay az bx by bz       the left and the right hand: forward, outward and up
-- gx gy gz heel           both hind feet: forward, outward, up, and the slope of the bone above the toes
-- sink                    1 is under water
local normal={x=0,y=0,z=0,yaw=0,pitch=0,roll=0,hx=0,hz=0,hp=0,hw=0,ht=0,jaw=0,sac=0,eye=0,lid=0,out=0,ax=0,ay=0,az=0,bx=0,by=0,bz=0,gx=0,gy=0,gz=0,heel=.12,sink=0}
local pose,to,three=H.poses(normal)
local reset=resetter(normal)
local HURT=pose{x=-3.4,z=1.6,pitch=-.42,roll=.16,hp=-.2,hw=.3,jaw=.7,eye=.9,ax=2,ay=2.4,az=4.6,bx=.6,by=.8,bz=.8,heel=.3}
local DRAWN=pose{z=-1.6,pitch=.1,hp=.16,sac=-.3,eye=.4}
local CROAK=pose{z=3.4,pitch=-.2,hp=-.26,jaw=.4,sac=1.2,ay=.8,by=.8}
-- The great bite: it stands up on its hind legs with open arms and a mouth as broad as the body, and falls on the foe.
local TOWER=pose{x=-3.6,z=7,pitch=-.66,hp=-.3,hz=.4,jaw=1.25,sac=.2,ax=-.6,ay=5.4,az=15,bx=-.6,by=5.4,bz=15,gx=-.8,heel=.5}
local GULP=pose{x=7,z=-1.8,pitch=.5,hp=.1,jaw=0,eye=.9,sac=.25,ax=5.4,ay=3.4,bx=5.4,by=3.4,gx=-1.4,heel=.95}
local CHEW=pose{x=4,z=-1,pitch=.26,jaw=.06,eye=.5,sac=.35,ax=3,ay=1.8,bx=3,by=1.8,gx=-.6,heel=.5}
-- The tongue: it takes aim, the head goes ahead with an open mouth, and the body leans back while the tongue comes home.
local AIM=pose{x=-2.4,z=.8,pitch=-.1,hp=.12,jaw=.22,sac=.15,ax=.4,bx=.4}
local FLICK=pose{x=3.6,z=.6,pitch=.02,hp=-.12,hx=1,jaw=.95,ax=1.2,ay=1,bx=1.2,by=1,heel=.34}
local HAUL=pose{x=-1.6,z=1.2,pitch=-.14,hp=-.02,jaw=.75,ax=1.6,ay=1,bx=1.6,by=1}
local GOBBLE=pose{z=1.4,pitch=-.12,hp=-.14,eye=1,lid=1,sac=.5}
local SQUAT=pose{x=-1.6,z=-2.4,pitch=.1,hp=-.1,eye=.3}
local FLIGHT=pose{x=1,z=3.4,pitch=-.3,hp=-.06,jaw=.35,ax=-5.4,ay=1.4,az=3,bx=-5.4,by=1.4,bz=3,gx=-19,gy=-2.6,gz=1.6,heel=2.5}
local LAND=pose{x=1.4,z=-3,pitch=.16,hp=-.1,jaw=.75,eye=.4,ax=2,ay=2.6,bx=2,by=2.6,gx=.6,gy=1}
local UNDER=pose{z=-11.4,pitch=.26,hp=-.02,sink=1,gx=-6,heel=1.2}
local GONE=pose{x=-1,z=0,pitch=.2,hp=-.3,jaw=.8,lid=1,sac=-.2}
-- The rise, the blow and the way back of the movements that strike.
local pounce,catch={TOWER,GULP,CHEW},{AIM,FLICK,HAUL}

local moves={}
function moves.flinch(q,k,u) to(q,HURT,k*hump(0,.14,.34,1,u)) end
-- The croak: the throat gets as large as the head, and the air shakes the whole body.
function moves.roar(q,k,u)
  to(q,DRAWN,k*hump(0,.1,.13,.24,u))
  local a=k*hump(.1,.26,.8,1,u)
  to(q,CROAK,a)
  local s=sin(u*TAU*13)*a
  q.sac,q.jaw,q.z,q.hp=q.sac+.16*s,q.jaw+.1*s,q.z+.24*s,q.hp+.03*s
end
function moves.heavy(q,k,u,w,h,f)
  three(q,pounce,w*k,h*k,f*k)
  -- It pushes the prey down with its eyes.
  q.eye=q.eye+.5*max(0,sin(u*TAU*5))*f*k
end
function moves.tongue(q,k,u,w,h,f)
  three(q,catch,w*k,h*k,f*k)
  q.out=(h+f)*k
  -- The mouth closes on what comes home.
  if f>0 then local e=ease(0,.25,f) q.jaw,q.eye=q.jaw*e,q.eye+.9*(1-e)*k end
end
function moves.swallow(q,k,u)
  local a,b=hump(.04,.18,.26,.42,u)*k,hump(.42,.56,.66,.86,u)*k
  to(q,GOBBLE,max(a,b))
  q.sac,q.pitch,q.z=q.sac+.5*hump(.2,.36,.5,.7,u)*k,q.pitch-.08*(a+b),q.z-.8*hump(.24,.34,.4,.5,u)*k
end
function moves.leap(q,k,u,w,h,f,p)
  local air=ease(0,.35,p.hop or 0)
  if p.joined then
    local top=p.free and .5 or p.at or .5
    to(q,UNDER,(1-w*air)*(1-ease(top-.12,top-.02,u))*(1-min(1,h+f))*k)
  else to(q,SQUAT,w*(1-air)*k) end
  to(q,FLIGHT,w*air*k) to(q,LAND,min(1,h+f)*k)
  if h>0 then q.jaw=q.jaw+.6*h*k end
end
-- It calls: the throat fills three times.
function moves.swell(q,k,u,w,h,f,p)
  local v=u<1 and u*3 or p.time*.75
  local a=u<1 and hump(0,.08,.92,1,u) or 1
  local g=max(0,sin(v*TAU-.6))
  q.sac,q.pitch,q.z=q.sac+1.1*g*g*a*k,q.pitch-.1*a*k,q.z+(.8+1.5*g*g)*a*k
  q.hp=q.hp-.06*g*a*k
end
function moves.lurk(q,k,u,w,h,f,p)
  to(q,UNDER,ease(0,1,k))
  q.z=q.z+.3*sin(TAU*p.time*.5)*k
  -- The eyes go under for a moment.
  q.eye=q.eye+.9*hump(3,3.25,3.25,3.6,p.time)*k
end
function moves.look(q,k,u)
  local a,b=hump(.04,.16,.4,.5,u)*k,hump(.5,.6,.84,.96,u)*k
  q.hw,q.yaw,q.ht,q.hp=q.hw+.3*a-.32*b,q.yaw+.16*a-.18*b,q.ht+.08*(a-b),q.hp-.06*(a+b)
  q.eye=q.eye+hump(.2,.25,.27,.33,u)*k+hump(.66,.71,.73,.79,u)*k
end
-- The right hand goes over the eye.
function moves.wipe(q,k,u)
  local a=hump(0,.2,.82,1,u)*k
  local s=.5-.5*cos(u*TAU*2)
  q.bx,q.by,q.bz=q.bx+(-2.2+2.6*s)*a,q.by-(.2+1.4*s)*a,q.bz+(14.4-4.4*s)*a
  q.ht,q.hp,q.lid,q.eye=q.ht+.16*a,q.hp+.1*a,s*a,.55*s*a
  q.roll,q.y=q.roll-.05*a,q.y+.5*a
end
local strike={heavy=true,tongue=true,leap=true}

-- The hop. The body rests at first, the legs push it off, and it flies to the end of the cycle. This is the part of the way that
-- the body, a hind foot and a front foot have behind them at the time t. Each one stands still on the ground when its number does.
local V=1.613
local function body(t)
  if t<.12 then local e=1-t/.12 return -.06*V*e*e end
  if t<.34 then return 0 end
  if t<.54 then return V*(t-.34)^2/.4 end
  return V*(t-.44)
end
local function hind(t)
  if t<.1 then return ease(.25,1,(t+.36)/.46)-1 end
  return t<.64 and 0 or ease(.25,1,(t-.64)/.46)
end
local function front(t) return t<.46 and 0 or ease(0,1,(t-.46)/.5) end

local q={}
-- The state of the hop: the time in it, its weight and speed, the part of the way ahead and around, the way of the body, the hind
-- feet and the front feet from their places at rest, the height, and the axes of the ground.
local g={t=0,pace=0,run=0,on=1,round=0,sb=0,sh=0,sf=0,rise=0,fall=0,ground=BASE}
local function gait(p)
  local t,pace,run=p.step,g.pace,g.run
  local L=mix(WALK,RUN,run)
  g.t,g.sb,g.sh,g.sf=t,L*(body(t)-t+.25)*pace,L*(hind(t)-t+.25)*pace,L*(front(t)-t+.25)*pace
  local fly=max(0,min(1,(t-.42)/.6))
  if t<.02 then fly=(t+.58)/.6 end
  g.rise=4*fly*(1-fly)*(2.6+9.6*run)*pace
  local land=hump(.74,.97,1,1.1,t)+(t<.12 and 1-ease(0,.12,t) or 0)
  q.z=q.z+g.rise-pace*(hump(0,.05,.08,.2,t)*(1+run)+hump(.18,.34,.36,.48,t)*(.9+1.3*run))
  q.pitch=pace*((-.05-.12*run)*hump(.36,.52,.62,.86,t)+(.06+.16*run)*land)
  q.eye=.35*run*pace*land
end
-- Turn a foot back by its part of the turn, and move it back by its part of the way.
local function planted(x,y,s)
  local a=-s*g.round/TREAD
  return x*cos(a)-y*sin(a)+s*g.on,x*sin(a)+y*cos(a)
end
local function back(i,d)
  local t,pace,run,fall,ground=g.t,g.pace,g.run,g.fall,g.ground
  -- In the air the toes hang behind.
  local away=t>=.64 and hump(.64,.74,.86,1.1,t) or t<.1 and 1-ease(.86,1.1,t+1) or 0
  local x,y=planted(HX+q.gx+(i==0 and .5 or -.4),d*(HY+q.gy-2.6*run*away*pace),g.sh)
  -- They come down on their place when the way is behind them.
  local v=t<.5 and t+1 or t
  local z=sole+q.gz+(g.rise*.9*ease(.64,.76,v)+(.9+.8*run)*hump(.66,.84,.98,1.1,v)*pace)*(1-ease(1.04,1.1,v))
  local heel=q.heel+pace*(.5+.5*run)*(hump(.4,.64,.8,1,t)+1.35*away*run)
  local out=d*(.42-.3*min(1,away*pace*run))
  local hx,hy,hz=at(BODY,-5.4,d*3.6,-1.4,ground)
  if fall>0 then
    -- The legs lie open on both sides.
    local b=ease(.3,.8,fall)
    x,y,z,heel,out=mix(x,hx-13,b),mix(y,d*(11+i*1.5),b),mix(z,hz+1.2,b),mix(heel,2.4,b),out*(1-b)-d*.35*b
  end
  local cx,cy,cz=x-cannon*cos(heel)*cos(out),y-cannon*cos(heel)*sin(out),z+cannon*sin(heel)
  local kx,ky,kz,ex,ey,ez=reach(hx,hy,hz,cx,cy,cz,thigh,shank,.5,d,fall>0 and .1 or .12)
  x,y,z=x+ex-cx,y+ey-cy,z+ez-cz
  if fall==0 then kz=max(2.7,kz) end
  spot(THIGH+i,ground,hx,hy,hz) spot(SHANK+i,ground,kx,ky,kz) spot(HOCK+i,ground,ex,ey,ez)
  spot(BAR+i,ground,hx*.45+kx*.55,hy*.45+ky*.55,hz*.45+kz*.55) spot(BAR+2+i,ground,(kx+ex)*.5,(ky+ey)*.5,(kz+ez)*.5)
  joint(FOOT+i,ground,x,y,fall>0 and z or max(.7,z),out,max(0,min(2.6,(heel-.35)*1.05))*min(1,max(0,z-sole)*.5+(fall>0 and 1 or 0)),0)
end
local function fronts(i,d,wipe)
  local t,fall,ground=g.t,g.fall,g.ground
  local px,py,pz
  if i==0 then px,py,pz=q.ax,q.ay,q.az else px,py,pz=q.bx,q.by,q.bz end
  local x,y=planted(FX+px+(i==0 and -.5 or .5),d*(FY+py),g.sf)
  local z=sole+pz
  if t>=.46 then z=z+g.rise*.85*(1-ease(.84,.96,t))+(.5+1.4*g.run)*hump(.46,.56,.86,.96,t)*g.pace end
  local sx,sy,sz=at(BODY,4.4,d*4.6,-1.8,ground)
  if fall>0 then local b=ease(.3,.8,fall) x,y,z=mix(x,sx+4,b),mix(y,sy+d*5.5,b),mix(z,sz-3+i*2,b) end
  local kx,ky,kz,ex,ey,ez=reach(sx,sy,sz,x,y,z,upper,fore,-.7,d*.8,.15)
  spot(ARM+i,ground,sx,sy,sz) spot(FORE+i,ground,kx,ky,kz)
  joint(HAND+i,ground,ex,ey,ez,-d*.45+(pz>6 and d*.3 or 0),pz>6 and not wipe and -.7 or min(1.2,max(0,ez-sole)*.22),0)
end
-- The tongue. It flies ahead to the place of the foe, which can be e.goal, and it holds its prey there while e.extra is 1.
local function lick(m,p,h,f)
  local out,fall=max(0,min(1,q.out)),g.fall
  if out>.02 then
    local x0,y0,z0=at(JAW,7.8,0,.9,BASE)
    local a,tile=p.goal,22.63/m.size
    local x1,y1=max(1.2,min(4.2,p.far or 4))*tile-3,0
    if a then x1,y1=a[1]*tile,a[2]*tile end
    x1=max(x1,x0+3)
    if p.extra==1 and f>0 then out=1 end
    local e=f>0 and out or 1-(1-out)*(1-out)
    local x,y,z=mix(x0,x1,e),mix(y0,y1,e),mix(z0,9,e)
    spot(TONGUE,BASE,x0,y0,z0)
    -- It flies in a straight line and comes back with a bend.
    spot(BEND,BASE,(x0+x)*.5,(y0+y)*.5,(z0+z)*.5+2.4*h*e-2.8*f*(1-f)*4*e)
    joint(TIP,BASE,x,y,z,atan2(y1-y0,x1-x0),0,0)
  elseif fall>.5 then
    -- A dead one lets it hang from the mouth.
    local b=ease(.5,.9,fall)
    local x,y,z=at(JAW,8,0,.6,ROOT)
    spot(TONGUE,ROOT,x,y,z) spot(BEND,ROOT,x+2.4*b,y+1.4*b,z+1.6*b) spot(TIP,ROOT,x+4.6*b,y+3.4*b,z+3.4*b)
  else Z[TONGUE],Z[BEND],Z[TIP]=0,0,0 end
end
local function move(s,p)
  local m=s.m
  local time,fall=p.time,p.fall
  local act,k,u=p.act,p.k or 0,p.u or 0
  local w,h,f=p.wind,p.hit,p.follow
  local turn=p.turn or 0
  g.on,g.round,g.fall,g.ground=cos(turn),sin(turn),fall,fall>0 and ROOT or BASE
  g.pace,g.run=min(1,p.pace)*(1-fall),min(1,p.run)*(turn~=0 and max(0,g.on) or 1)
  reset(q)
  copy(BASE,ROOT)
  gait(p)
  -- The throat of a frog never rests.
  local still=(1-g.pace)*(1-fall)
  q.sac,q.z=(.1+.12*sin(TAU*time*3))*still,q.z+.14*sin(TAU*time)*still
  local row=act and moves[act]
  if row then
    if strike[act] then w,h,f=H.stroke(p,u) end
    row(q,k,u,w,h,f,p)
  elseif w+h+f>0 then
    -- A bite: the whole body jerks ahead.
    q.x,q.z,q.pitch,q.hp=q.x-2.2*w+4.6*h+1.6*f,q.z+.6*w-.4*h,q.pitch-.2*w+.14*h,q.hp-.12*w
    q.jaw,q.eye=q.jaw+.95*w,q.eye+.7*h
  end
  if fall>0 then
    -- It jumps up from the blow and lands on its back.
    local b=ease(.2,.7,fall)
    to(q,HURT,hump(0,.16,.24,.5,fall)) to(q,GONE,b)
    -- The eyes sink into the head that lies on them.
    q.eye=max(q.eye,b)
    -- The axis of the turn goes through the middle of the body, and it goes up and down with the jump.
    joint(ROOT,ROOT,0,0,6.4-1.5*b+7*sin(pi*ease(.06,.9,fall)),0,0,pi*.96*b) spot(ROOT,ROOT,0,0,-6.4)
  end
  -- Body and head.
  joint(BODY,ROOT,-1.4+q.x+g.sb*g.on,q.y,6.5+q.z,q.yaw-g.sb*g.round/TREAD,-.36+q.pitch,q.roll)
  joint(HEAD,BODY,5.8+q.hx,0,1.2+q.hz,q.hw,.2+q.hp-.45*q.pitch,q.ht)
  joint(JAW,HEAD,-1.6,0,-1.1,0,.62*max(0,q.jaw),0)
  joint(SAC,JAW,3.6,0,-1.5-1.75*max(0,q.sac),0,0,0)
  local size=max(.4,.72+q.sac)
  stretch(SAC,size,size,size)
  for i=0,1 do
    local d=1-2*i
    -- Only the right eye closes when the hand goes over it.
    local open=act=='wipe' and i==0
    joint(BUMP+i,HEAD,1.9,d*3.7,2.8-(open and 0 or 1.9*max(0,min(1,q.eye))),0,0,0) spot(EYE+i,BUMP+i,0,0,0)
    if q.lid>.5 and not open then Z[EYE+i]=0 end
    back(i,d)
    fronts(i,d,act=='wipe')
    if fall>0 then
      -- The legs of a frog that turns over stay above the ground.
      above(SHANK+i,BASE,2.7) above(BAR+i,BASE,3) above(HOCK+i,BASE,2) above(BAR+2+i,BASE,2.2) above(FOOT+i,BASE,3)
      above(FORE+i,BASE,1.8) above(HAND+i,BASE,1.8)
    end
  end
  lick(m,p,h,f)
  local sink=max(0,min(1,q.sink))
  if sink>0 then
    fold(THIGH,HAND+1,BODY,sink) fold(BAR,BAR+3,BODY,sink)
    local v=trunk(sink)
    for i=1,#wet do Z[wet[i]]=v end
    p.under=.8*sink
    joint(WASH,BASE,-1,0,.1+.3*sin(TAU*time*.5)*k,q.yaw,0,0)
    Z[WASH]=surface(sink)
  else Z[WASH]=0 end
  copy(ROOT,BASE)
end
if jit then for _,l in pairs(moves) do jit.off(l) end for _,l in ipairs{gait,back,fronts,lick} do jit.off(l) end end
M.giant_frog={build=build,move=move,acts={'flinch','roar','heavy','tongue','swallow','leap','swell','lurk','look','wipe'},joins={leap='lurk'}}
end
end
