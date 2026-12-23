-- The ridge lizard and its rider. herds.lua loads this file once.
-- The lizard has a low long body on two strong legs, a tail that balances it, a dome of bone on the head, and a tall fin like a leaf
-- on the back. The fin tells its mood: it lies flat in a run and in sleep, and it stands open in anger.
return function(M,kit,H)
local Rig,ROOT,TAU,bend=kit.Rig,kit.ROOT,kit.TAU,kit.bend
local limb,ball,egg,quad,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.quad,Rig.dot,Rig.bond
local joint,spot,N,Z=Rig.joint,Rig.spot,Rig.N,Rig.Z
local sin,cos,pi,max,min,abs,sqrt,atan2,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.atan2,math.floor
local ease,hump,mix,at,copy,above=H.ease,H.hump,H.mix,H.at,H.copy,H.above
local ink,bone=0x1a1026,0xe8d8b0

do
-- Nodes. A pair holds the left side first. BASE keeps the axes of the ground.
local TRUNK,RUMP,CHEST,NECK,SKULL,JAW,EYE,BASE,SEAT=1,2,3,4,5,6,7,8,9
local THIGH,SHANK,HOCK,FOOT,ARM,CLAW=10,12,14,16,18,20
local TAIL,RIB=24,34
local LINKS,RIBS=6,7
-- The bones of a leg, the height of a foot, and the two parts of the neck
local thigh,shank,cannon,sole,neck1,neck2=6.6,6.6,4.6,1.05,4.9,4.7
-- The ground of one cycle of a walk and of a run, and the part of the cycle in which a foot stands
local WALK,RUN,STAND,FLY=25,52,.6,.33
-- The hips stand behind the middle of the body, so the rider sits above it.
local HIPS=-4
-- The ribs of the fin: the place on the back, the length, and the angle of an open fin from the vertical line, ahead above 0.
local ribs={{3,7.6,.72},{1.9,12,.42},{.7,16,.14},{-.5,18,-.13},{-1.7,16.4,-.42},{-2.9,12.2,-.74},{-4,7.4,-1.08}}

-- The options of a look:
--   c back belly rust    The skin, the back, the belly and the bands
--   web web2 heart       The two colours of the fin, and the colour near the back that shows when it opens
--   dome domec           The bone of the head and its light top
--   claw eye             The claws, the beak and the eyes
--   saddle weave strap   A saddle of woven reeds with two colours, and its straps
local function build(s,o)
  local m=s.m
  local c,back,belly,rust=o.c,o.back or o.c,o.belly or o.c,o.rust or o.c
  local web,web2,heart=o.web or c,o.web2 or o.web or c,o.heart or rust
  local dome,claw=o.dome or bone,o.claw or 0x2c2228
  m.size,m.tread,m.leg,m.held,m.falls=o.k or 1,4.2,WALK/(13.6*1.26),.45,1.1
  m.stride={WALK,RUN,28,95,5}
  -- How a rider moves on this back in a run: he leans far to the front, stands low and moves his hands ahead. The back hardly rolls.
  m.ridden=o.saddle~=nil
  m.saddle={lean=.42,rise=1,post=.4,sway=.5,ahead=1.6}
  -- One number for the trunk: no line of ink divides its parts.
  s.node=RUMP egg(s,-.4,0,.1,5.3,4,4.4,c)
  local skin=s.eggs[#s.eggs].id
  local function smooth(list) list[#list].id=skin end
  bond(s,RUMP,0,0,.3,CHEST,0,0,.1,4,3.6,c) smooth(s.limbs)
  s.node=CHEST egg(s,.2,0,0,4.3,3.6,3.9,c) smooth(s.eggs)
  s.node=TRUNK egg(s,4,0,-1.8,7.4,2.95,2.7,belly)
  -- The dark back, and bands that go over it
  egg(s,3.4,0,2.3,8.6,2.5,2,back)
  for i=0,2 do local x=-1.6+i*4.6 egg(s,x,0,1.2-.25*i,1,3.95-.2*i,3.75-.3*i,rust) end
  -- Neck.
  bond(s,CHEST,1.6,0,.8,NECK,0,0,0,3.2,2.35,c) smooth(s.limbs)
  bond(s,NECK,0,0,0,SKULL,-.6,0,-.2,2.35,2.1,c)
  bond(s,CHEST,3,0,-1.4,NECK,.7,0,-.9,2.1,1.65,belly)
  bond(s,CHEST,1,0,3.1,NECK,-1.2,0,1.3,1.35,1.05,back)
  -- Head: a long snout with a beak below a high dome. Studs stand around the dome.
  s.node=SKULL
  egg(s,.4,0,.2,3,2.45,2.3,c)
  limb(s,1.8,0,-.3,5.2,0,-.9,1.75,1.1,c)
  limb(s,5,0,-.75,6.5,0,-1.9,1,.3,claw)
  egg(s,-.4,0,2,3.15,2.55,2.75,dome) egg(s,-.1,0,3.3,2.1,1.7,1.6,o.domec or 0xf4e8c8)
  for d=-1,1,2 do
    limb(s,2.6,d*1.35,1.05,.2,d*2.35,.95,.62,.55,rust)
    limb(s,-1.7,d*2,1.2,-3.4,d*2.9,1.5,.72,.15,dome) limb(s,-2.6,d*1,1.7,-4.6,d*1.3,2.7,.72,.15,dome)
    dot(s,4.9,d*.75,-.2,ink,1.6,1,1)
  end
  s.node=JAW limb(s,.2,0,0,4.6,0,-.35,1.3,.7,belly) limb(s,1,0,.55,4.3,0,.25,.75,.45,0xb83244)
  s.node=EYE
  for d=-1,1,2 do dot(s,1.9,d*1.95,.35,ink,1.8,3,2) dot(s,2.1,d*2,.4,o.eye or 0xffb02e,2.6,2,2) end
  -- Legs: a heavy thigh, a thin shank, and three toes with claws.
  for i=0,1 do
    local d=1-2*i
    s.node=THIGH+i egg(s,.2,d*.45,-2.7,3.2,2.15,4.7,c) egg(s,-.3,d*1.5,-1.3,1.9,1.3,2.4,back)
    bond(s,SHANK+i,0,0,.3,HOCK+i,0,0,0,1.95,1.1,c)
    bond(s,HOCK+i,0,0,0,FOOT+i,0,0,0,1.15,1,o.shin or back)
    s.node=FOOT+i
    for j=-1,1 do
      limb(s,0,0,0,3-abs(j)*.5,j*1.55,-.25,1.05,.72,o.shin or back)
      limb(s,3-abs(j)*.5,j*1.55,-.2,4.2-abs(j)*.6,j*1.9,-.6,.6,.12,claw)
    end
    -- Small arms with two claws
    bond(s,ARM+i,0,0,0,CLAW+i,0,0,0,1.05,.8,c) s.node=CLAW+i limb(s,0,0,0,1.7,0,-1,.75,.2,claw)
  end
  -- Tail.
  local r={3.4,2.75,2.2,1.7,1.25,.85,.25}
  bond(s,RUMP,-2.6,0,.4,TAIL,0,0,0,r[1],r[2],c) smooth(s.limbs)
  for i=0,LINKS-2 do bond(s,TAIL+i,0,0,0,TAIL+i+1,0,0,0,r[i+2],r[i+3],i%2==1 and rust or c) end
  for i=0,1 do bond(s,TAIL+i,0,0,r[i+2]*.75,TAIL+i+1,0,0,r[i+3]*.75,r[i+2]*.55,r[i+3]*.5,back) end
  -- The fin. Each rib is a node, and two rows of skin hang between two ribs. The ribs end in points above the skin.
  for i=0,RIBS-1 do
    local l=ribs[i+1][2]
    s.node=RIB+i limb(s,0,0,-.4,0,0,l,.72,.2,o.rib or rust)
    if i<RIBS-1 then
      local a,b,n=l,ribs[i+2][2],RIB+i
      quad(s,{0,0,0,n},{0,0,a*.46,n},{0,0,b*.46,n+1},{0,0,0,n+1},heart,0,Rig.SHEEN)
      quad(s,{0,0,a*.46,n},{0,0,a*.88,n},{0,0,b*.88,n+1},{0,0,b*.46,n+1},i%2==0 and web or web2,0,Rig.SHEEN)
    end
  end
  if o.saddle then
    -- A saddle of woven reeds: light reeds go along the back, and dark ones cross them.
    local straw,dark,strap=o.saddle,o.weave or 0x8a6430,o.strap or 0x5a3524
    s.node=TRUNK
    egg(s,5.6,0,.75,3,4.2,4.1,straw)
    for i=0,2 do egg(s,3.9+i*1.7,0,.8,.42,4.35-abs(i-1)*.12,4.28-abs(i-1)*.12,dark) end
    for d=-1,1,2 do
      limb(s,3.1,d*1.5,4.75,8.1,d*1.5,4.55,.55,.55,0xe6cf8c)
      limb(s,3.3,d*4.15,1.6,7.9,d*4.05,1.5,.5,.5,0xe6cf8c)
      limb(s,5.6,d*4.2,-1.6,5.8,d*4.7,-4.4,.5,.42,strap)
      -- Tassels at the back
      limb(s,3,d*3.7,1.2,1.5,d*4.4,-1.8,.6,.3,rust)
    end
    limb(s,2.9,-2,5.1,2.9,2,5.1,1.05,1.05,dark) limb(s,8.4,-1.3,4.9,8.4,1.3,4.9,.85,.85,dark)
    egg(s,5.7,0,-.6,.7,3.75,4.1,strap)
  end
  -- A rider sits in front of the fin.
  m.seat={SEAT,0,0,0}
  m.mouth={JAW,4.4,0,.4}
  m.idle=o.idle or {{'look',2.6},{'shake',1.2},{'fan',1.8},{'drink',3.6},{'look',2.2}}
end

-- Poses --------------------------------------------------------------------------------
-- x y z yaw pitch roll   the body, from its place above the feet
-- hx hy hz hw hp ht      the head: its shift, its turn to the left, its pitch and the left side up. The body does not move it.
-- jaw lid                the mouth, and closed eyes above .5
-- fin buzz               the fin: 0 lies on the back and 1 stands open. buzz makes it shiver.
-- tl tb tc ts            the tail: the slope at its root, the bend up of each link, the curl to the left and the size of its sway
-- lx ly lz lt rx ry rz rt    the left and the right foot: forward, outward, up and the turn of the toes
-- heel wide              the slope of the bone above the foot, and the knees to the outside
-- ax az                  the arms forward and up
local normal={x=0,y=0,z=0,yaw=0,pitch=0,roll=0,hx=0,hy=0,hz=0,hw=0,hp=.06,ht=0,jaw=0,lid=0,fin=.58,buzz=0,tl=.1,tb=.03,tc=0,ts=1,
  lx=0,ly=0,lz=0,lt=0,rx=0,ry=0,rz=0,rt=0,heel=.6,wide=0,ax=0,az=0}
local pose,to,three=H.poses(normal)
local HURT=pose{x=-2.4,z=-1.2,pitch=-.2,roll=.1,hx=-4.6,hy=1.6,hz=2.4,hw=.55,hp=-.3,ht=.3,jaw=.7,fin=.8,buzz=.6,tl=.3,lx=-1.5,rx=3.6,rz=3.4,rt=.5,ax=1.4,az=1.2}
local DRAWN=pose{x=-1.6,z=-1.8,pitch=.1,hx=-3.4,hz=-3.6,hp=.5,fin=.1,tl=-.05,tb=.05,lx=1,rx=-1}
local BELLOW=pose{x=.6,z=.8,pitch=-.32,hx=-1.6,hz=5.6,hp=-.42,jaw=1,fin=1.06,buzz=1,tl=-.1,tb=.02,lx=1.6,rx=-1.8,ly=.8,ry=.8,ax=1.8,az=1.6}
local OPEN=pose{x=-.6,z=-.8,pitch=-.08,hx=-1.4,hz=-.6,hp=.16,fin=1.06,tl=.2,ts=.4,ly=.6,ry=.6}
-- The stamp: one leg goes up high in front of the body, and the whole weight comes down on it.
local LIFT=pose{x=-3.4,y=1,z=1.9,pitch=-.52,roll=-.1,hx=-6.2,hz=6.8,hp=-.12,jaw=.45,fin=.95,buzz=.4,tl=-.3,tb=.06,lx=-2.2,rx=13,ry=.6,rz=12.4,rt=-.75,heel=.35,ax=1.6,az=1.4}
local STAMP=pose{x=2,z=-3.4,pitch=.14,hx=3,hz=-4.6,hp=.24,jaw=.8,fin=1.05,tl=.42,tb=-.03,lx=-2.2,rx=5.6,heel=.85}
local AFTER=pose{x=1.2,z=-2,pitch=.06,hx=1.4,hz=-2.6,hp=.2,jaw=.2,fin=.7,tl=.2,lx=-2,rx=5.2,heel=.7}
-- The ram: the neck draws back, the dome points at the foe, and the legs throw the body forward.
local COIL=pose{x=-4.8,z=-3,pitch=-.06,hx=-6.4,hz=-3.6,hp=1.02,fin=.02,tl=.26,tb=.05,lx=-3.4,rx=1.8,heel=.95,ax=-.4,az=1}
local BUTT=pose{x=7.4,z=-2.6,pitch=.16,hx=9.6,hz=-7.4,hp=1.2,fin=0,tl=.1,tb=0,lx=-4.6,lt=.8,lz=.8,rx=8.8,heel=.75,az=1}
local DAZED=pose{x=2.6,z=-1.4,pitch=0,hx=1.4,hz=-1.4,hp=.3,ht=.2,fin=.45,tl=.1,lx=-2,rx=6}
local LOW=pose{z=-2.2,pitch=.08,hx=3.6,hz=-6.6,hp=1.05,fin=0,tl=.1,tb=-.005,ts=.5,az=1.2}
local CROUCH=pose{x=-2.4,z=-4.6,pitch=.04,hx=-1.6,hz=-3.6,hp=.3,fin=.1,tl=.3,heel=1.02,lx=-.6,rx=.6}
local FLIGHT=pose{x=2.6,z=2.4,pitch=-.24,hx=2.6,hz=3.4,hp=-.05,jaw=.8,fin=.8,tl=.3,tb=.03,lx=-8.4,lz=3.4,lt=1.2,rx=-6,rz=2.2,rt=1.1,heel=.5,ax=2,az=1.6}
local STRIKE=pose{x=1.6,z=2.4,pitch=-.36,hx=.4,hz=3.4,hp=.24,jaw=1,fin=1,tl=-.05,tb=.05,lx=6.2,lz=5.2,lt=-.6,rx=8,rz=6.6,rt=-.7,heel=.1,ax=2,az=1.6}
local LAND=pose{x=.6,z=-4.4,pitch=.16,hx=1.4,hz=-3.6,hp=.24,jaw=.3,fin=.6,tl=.4,lx=2.4,rx=4.4,heel=1}
local CURLED=pose{z=-6.9,pitch=.02,roll=.03,hx=-7.8,hy=8.4,hz=-14.6,hw=2.55,hp=.12,ht=.08,lid=1,fin=0,tl=-.42,tb=.13,tc=.46,ts=.12,lx=3.4,rx=3.4,ly=1.2,ry=.4,heel=1.42,wide=1.5,ax=-1,az=-.6}
-- It lies on its folded legs with the head low and the fin shut, and it looks at the person who won.
local KNEEL=pose{z=-6.4,pitch=.08,hx=1.4,hz=-11.2,hp=.02,fin=0,tl=-.38,tb=.12,tc=.14,ts=.3,lx=3.4,rx=3.4,ly=1.2,ry=.6,heel=1.42,wide=1.4,az=-.4}
local SIP=pose{x=1.2,z=-3.6,pitch=.46,hx=2.6,hz=-13.2,hp=.66,fin=.16,tl=-.14,tb=.06,lx=1.4,rx=3.4,heel=.9}
local SWALLOW=pose{x=0,z=-.6,pitch=-.1,hx=-.6,hz=3.4,hp=-.72,jaw=.18,fin=.4,lx=1.2,rx=3}
local GONE=pose{z=-1.6,pitch=.04,hx=2.6,hy=-1.2,hz=-3.4,hp=.24,ht=-.5,jaw=.55,lid=1,fin=.55,tl=-.05,tb=.02,tc=.12,ts=0,lx=4.4,lz=4.2,lt=.6,rx=-1.8,rz=2.4,rt=.9,heel=.4,ax=1,az=-.6}

-- Movements ---------------------------------------------------------------------------
-- The rise, the blow and the way back of the movements that strike.
local stamp,butt={LIFT,STAMP,AFTER},{COIL,BUTT,DAZED}
local moves={}
function moves.flinch(q,k,u) to(q,HURT,k*hump(0,.14,.36,1,u)) end
function moves.roar(q,k,u)
  local a,b=k*hump(0,.12,.15,.3,u),k*hump(.13,.27,.8,1,u)
  to(q,DRAWN,a) to(q,BELLOW,b)
  local s=sin(u*TAU*11)*b
  q.hp,q.jaw,q.ht,q.z=q.hp+.05*s,q.jaw-.08*b+.08*s,q.ht+.04*s,q.z+.12*s
end
-- The fin opens with a jerk and shivers while the whole side turns to the foe.
function moves.fan(q,k,u,w,h,f,p)
  local a=k*(u<1 and ease(.02,.16,u)*(1-ease(.74,1,u)) or 1)
  to(q,OPEN,a)
  q.fin=q.fin+.12*(u<1 and hump(.1,.17,.18,.3,u) or 0)*k
  q.buzz=q.buzz+(u<1 and hump(.16,.24,.62,.76,u) or .5)*k
  q.yaw,q.hw=q.yaw+.2*a,q.hw+.12*sin((u<1 and u*2 or p.time)*TAU)*a
end
function moves.stomp(q,k,u,w,h,f) three(q,stamp,w*k,h*k,f*k) end
function moves.ram(q,k,u,w,h,f)
  three(q,butt,w*k,h*k,f*k)
  -- It shakes the blow out of its head.
  local s=sin(u*TAU*9)*f*(1-f)*4*k
  q.ht,q.hw=q.ht+.16*s,q.hw+.12*s
end
moves.heavy=moves.ram
function moves.charge(q,k,u,w,h,f,p)
  to(q,LOW,ease(0,1,k))
  if h+f>0 then to(q,BUTT,h*k) to(q,DAZED,f*k) end
end
function moves.leap(q,k,u,w,h,f,p)
  local air=p.hop or 0
  local a=k
  if w>0 then to(q,CROUCH,w*(1-air)*a) to(q,FLIGHT,w*air*a) end
  to(q,STRIKE,h*a) to(q,LAND,f*a*(1-air)) to(q,STRIKE,f*air*a)
end
function moves.sleep(q,k,u,w,h,f,p)
  to(q,CURLED,ease(0,1,k))
  q.z=q.z+.3*sin(TAU*p.time*.5)*k
end
function moves.kneel(q,k,u,w,h,f,p)
  to(q,KNEEL,ease(0,1,k))
  q.z=q.z+.25*sin(TAU*p.time*.7)*k
end
function moves.drink(q,k,u,w,h,f,p)
  -- Two draughts. After each one the head goes up and the water runs down the throat.
  local v=u<1 and u*2 or .3
  local t=v%1
  local a=u<1 and k*hump(0,.06,.94,1,u) or k
  local down=ease(.02,.24,t)*(1-ease(.56,.7,t))
  local up=u<1 and hump(.6,.74,.86,1,t) or 0
  to(q,SIP,down*a) to(q,SWALLOW,up*a)
  local s=sin((u<1 and u*14 or p.time)*TAU)*down*a
  q.hz,q.jaw=q.hz+.35*s,q.jaw+(.16+.14*s)*down*a
end
-- A lizard turns its head fast and then holds it still.
function moves.look(q,k,u)
  local a,b,c=hump(.04,.1,.36,.41,u)*k,hump(.36,.42,.7,.75,u)*k,hump(.7,.76,.9,.98,u)*k
  q.hw,q.hy,q.ht=q.hw+1.05*a-1.1*b+.3*c,q.hy+2.6*a-2.8*b,q.ht+.1*a-.14*b+.5*c
  q.hz,q.hx,q.pitch=q.hz+2.6*(a+b)+.6*c,q.hx-1.6*(a+b),q.pitch-.1*(a+b)
  q.fin=q.fin+.14*(a+b)
end
function moves.shake(q,k,u)
  local s=u*TAU*6
  local a,b,c=hump(0,.12,.4,.62,u)*k,hump(.12,.26,.56,.78,u)*k,hump(.28,.42,.74,1,u)*k
  q.ht,q.hw=q.ht+.42*sin(s)*a,q.hw+.2*sin(s-.7)*a
  q.roll,q.y,q.z=q.roll+.12*sin(s-1)*b,q.y+.5*sin(s-1)*b,q.z-1*b
  q.fin,q.buzz,q.tc=q.fin+.3*b,q.buzz+1.6*b,q.tc+.14*sin(s-2.4)*c
end

local q={}
local keys={}
for n in pairs(normal) do keys[#keys+1]=n end
table.sort(keys)
local function move(s,p)
  local m=s.m
  local t,time,fall=p.step,p.time,p.fall
  local pace,run=p.pace*(1-fall),min(1,p.run)
  local wind,hit,follow,act,k,u=p.wind,p.hit,p.follow,p.act,p.k or 0,p.u or 0
  for i=1,#keys do local n=keys[i] q[n]=normal[n] end
  -- A turn on the spot takes the steps of a walk.
  local turn=p.turn or 0
  local on,round=cos(turn),sin(turn)
  if turn~=0 then run=run*max(0,on) end
  copy(BASE,ROOT)
  -- The gait. In a walk the body is highest above the foot that stands, and in a run it is lowest there.
  local duty=mix(STAND,FLY,run)
  local far=duty*.5*mix(WALK,RUN,run)*min(1,pace)
  local wave=TAU*(t-duty*.5)
  local breath=sin(TAU*time)*(1-min(1,pace))*(1-fall)
  local beat=cos(2*wave)
  q.z=pace*(-.5-1.5*run+.45*beat*(1-run)-1.1*beat*run)+.16*breath
  q.y,q.roll=pace*(.75-.4*run)*cos(wave),-pace*(.05-.02*run)*cos(wave)
  q.yaw,q.pitch=pace*.05*sin(wave)-.14*round*min(1,pace),pace*(.03+.07*run)
  -- The head goes ahead in a run and keeps its height. In a walk it nods a little.
  q.hx,q.hz=pace*(.8+2.6*run+.45*(1-run)*sin(2*wave-.6)),-pace*(.4+3.2*run)+.2*breath
  q.hw=-.4*round*min(1,pace)
  q.fin=mix(normal.fin,.02,min(1,pace)*(.18+.82*run))
  q.tl,q.tb,q.tc=q.tl+.05*pace*run,q.tb-.02*pace*run,pace*(.06-.02*run)*cos(wave-1.2)+.16*round*min(1,pace)
  -- Movements.
  local row=act and moves[act]
  if row then
    local w,h,f=wind,hit,follow
    if act=='heavy' or act=='ram' or act=='stomp' or act=='leap' then w,h,f=H.stroke(p,u) end
    row(q,k,u,w,h,f,p)
  elseif wind+hit+follow>0 then
    -- A bite: the head draws back and goes ahead like the head of a bird.
    local w,h,f=wind,hit,follow
    q.x,q.z,q.pitch=q.x-1.8*w+2.8*h+1.2*f,q.z-.4*w-1*h,q.pitch-.12*w+.12*h+.03*f
    q.hx,q.hz,q.hp=q.hx-4*w+6.2*h+1.5*f,q.hz+1.8*w-4.4*h-1.4*f,q.hp-.16*w+.2*h+.1*f
    q.jaw,q.fin,q.tl=q.jaw+.95*w+.35*h*(1-h)*4,q.fin+.4*w+.2*h,q.tl-.1*w+.2*h
    q.rx,q.rz=q.rx+4*h+2.6*f,q.rz+2.4*h*(1-h)+1.4*w*(1-w)
  end
  if fall>0 then
    -- The legs give way with an open mouth, and then the body falls on its right side. The tail comes down last.
    local a,b=hump(0,.16,.3,.6,fall),ease(.28,.8,fall)
    q.jaw,q.hz,q.hp,q.fin,q.buzz=q.jaw+.8*a,q.hz+2.4*a,q.hp-.5*a,q.fin+.4*a,q.buzz+.6*a
    q.z,q.heel=q.z-5*ease(0,.36,fall)*(1-b),q.heel+.4*a
    to(q,GONE,b)
    local g=pi*.47*b*b
    joint(ROOT,ROOT,0,(m.high or 13)*sin(g)*.86,(4.2-13*cos(g))*b*b+1.4*sin(pi*b)*(1-b)+3*hump(.4,.66,.74,.92,fall),0,0,g)
  end
  -- In a swamp it wades: the water hides its feet, and the body, the head and the rider come down. p.extra from 0 to 1 is the depth.
  local deep=min(1,p.extra or 0)*(1-fall)
  if deep>0 then q.z,q.hz,q.pitch,q.hp,q.tl=q.z-5.6*deep,q.hz-3.4*deep,q.pitch-.05*deep,q.hp-.06*deep,q.tl+.16*deep end
  -- The ridden lizard keeps its fin behind the back of the rider.
  if p.ride then q.fin=min(.8,q.fin) end

  -- Body.
  local z=13+q.z
  joint(TRUNK,ROOT,HIPS+q.x,q.y,z,q.yaw,q.pitch,q.roll)
  joint(RUMP,TRUNK,0,0,0,-.1*round,0,0)
  joint(CHEST,TRUNK,8.4,0,-.4+.12*breath,.12*round+.12*q.hw*(1-fall),0,0)
  joint(SEAT,TRUNK,5.6,0,4.5,0,-.4*q.pitch,0)
  -- Head and neck. The place of the head is on the axes of the ground, so the body moves below it.
  local ground=fall>0 and ROOT or BASE
  local hx,hy,hz=HIPS+17.2+q.hx,q.hy+q.y*.4,max(q.lid>.5 and 2.2 or 1.6,17.6+q.hz)
  local ax,ay,az=at(CHEST,2.4,0,1.2,ground)
  -- The middle of the neck goes up and back, and to the side of a head that lies beside the body.
  local mx,my,mz,ex,ey,ez=H.reach(ax,ay,az,hx,hy,hz,neck1,neck2,-.5,q.hy*.12,1)
  spot(NECK,ground,mx,my,max(2.2,mz))
  joint(SKULL,ground,ex,ey,ez,q.hw,q.hp,q.ht)
  joint(JAW,SKULL,.6,0,-1.35,0,.12+.72*max(0,q.jaw),0)
  spot(EYE,SKULL,0,0,0)
  if q.lid>.5 then Z[EYE]=0 end
  -- Legs.
  for i=0,1 do
    local d=1-2*i
    local v=t+i*.5
    v=v-floor(v)
    local fx,fy,fz,toes
    if i==0 then fx,fy,fz,toes=q.lx,q.ly,q.lz,q.lt else fx,fy,fz,toes=q.rx,q.ry,q.rz,q.rt end
    local heel=q.heel
    local rest=HIPS+1.4+(i==0 and 1.7 or -1.5)*(1-min(1,pace))
    local step,lift=0,0
    if pace>0 then
      if v<duty then
        step=1-2*v/duty
        -- The heel rises before the foot leaves the ground.
        heel=heel+(.2+.35*run)*ease(.55,1,v/duty)*min(1,pace)
      else
        local e=(v-duty)/(1-duty)
        step=-1+2*e*e*(3-2*e)
        lift=sin(e*pi)
        toes=toes+(1.15*(1-e)*ease(0,.12,e)-.35*hump(.6,.85,.92,1,e))*min(1,pace)
        heel=heel+((.2+.35*run)*(1-ease(0,.5,e))+.2*lift)*min(1,pace)
      end
      lift=lift*(2.6+2.2*run)*min(1,pace)
    end
    -- In a turn on the spot the two feet go opposite ways.
    local way=turn==0 and 1 or on+d*round*.8
    local x,y,h=rest+fx+step*far*way,d*(3.7-.9*run*min(1,pace)+fy),sole+lift+fz
    local hipx,hipy,hipz=at(TRUNK,.4,d*3,-.6,ground)
    local ux,uz=x-cannon*sin(heel),h+cannon*cos(heel)
    local kx,kz,jx,jz=bend(hipx,hipz,ux,uz,thigh,shank,1)
    x,h=x+jx-ux,max(sole*.9,h+jz-uz)
    -- The knee stays below the hip, so no thigh rises above the back.
    -- Only a foot that goes up for a stamp takes the knee with it.
    local top=hipz-1.6+.42*max(0,fz-4)
    if kz>top and fall==0 then kx,kz=hipx+(kx>hipx and 6.4 or -6.4),top end
    local out=q.wide*d
    joint(THIGH+i,ground,hipx,hipy,hipz,0,atan2(hipx-kx,hipz-kz),-out*.18)
    spot(SHANK+i,ground,kx,mix(hipy,y,.4)+d*.4+out,max(3.2,kz))
    spot(HOCK+i,ground,jx,mix(hipy,y,.85)+out*.4,max(1.2,jz))
    joint(FOOT+i,ground,x,y,h,d*(.1+.1*q.wide),max(-1,min(toes,(h-sole*.7)/3)),0)
    if deep>0 then Z[HOCK+i],Z[FOOT+i]=1-deep,1-deep Z[SHANK+i]=1-.35*deep end
    if fall>0 then above(SHANK+i,BASE,3.6) above(HOCK+i,BASE,1.6) above(FOOT+i,BASE,1.6) end
    -- The arms swing against the legs.
    local g=(.9*step*pace*.6+.25*sin(TAU*time+i))
    joint(ARM+i,CHEST,2,d*2.9,-1.9,0,0,0)
    joint(CLAW+i,CHEST,4+q.ax-g*.5,d*(2.7-.2*q.az),-4+q.az+.25*abs(g),0,-.2*q.az,0)
  end
  -- Tail. It balances the body: it stays level while the body bends, and it goes to the other side in a turn.
  local x,y,h=at(RUMP,-6.4,0,.6,BASE)
  spot(TAIL,BASE,x,y,h)
  local limp=ease(.5,1,fall)
  for i=0,LINKS-2 do
    local e=q.tl+q.tb*i+.02*sin(TAU*time-i*.8)*(1-pace)
    local g=q.yaw+(q.tc+q.ts*(.05*sin(TAU*time*.5-i*.6)*(1-min(1,pace))))*(i+1)
    local l=4.7-.3*i
    x,y,h=x-l*cos(e)*cos(g),y-l*cos(e)*sin(g),h+l*sin(e)
    local low=2.3-.4*i
    h=max(low,h+(low-h)*limp)
    spot(TAIL+i+1,BASE,x,y,h)
  end
  -- The fin. A closed one lies on the back with all its ribs, and an open one spreads them like a leaf. Its ribs stand a little to
  -- both sides in turn, so it shows from the front too. The skin is thin, so its dark side is not black.
  local fin=max(0,q.fin)
  local ahead=(m.ridden or p.ride) and .3 or 1
  for i=0,RIBS-1 do
    local r=ribs[i+1]
    local open=r[3]>0 and r[3]*ahead or r[3]
    local a=mix(-1.5-.36*q.lid+.035*i,open,fin)+.05*q.buzz*sin(TAU*(u<1 and u*13 or time*2)+i*2.1)
    joint(RIB+i,TRUNK,r[1],0,3.5+.25*(1-abs(i-3)/3),0,a,(i%2==0 and 1 or -1)*(.085-.03*min(1,fin))+.12*q.roll)
  end
  copy(ROOT,BASE)
end
if jit then for _,f in pairs(moves) do jit.off(f) end end
M.ridge_lizard={build=build,move=move,acts={'flinch','roar','heavy','stomp','ram','charge','fan','leap','sleep','kneel','drink','look','shake'}}
end

-- The rider -----------------------------------------------------------------------------
-- A person of the reeds with a wide mask in the shape of a lizard. This is a stand-in until the reed people have a body of their own.
do
local HEAD,CHEST,HIP=4,3,1
local human=M.human
local function build(s,o)
  human.build(s,o)
  local k=o.head or 1
  local face,rim,mark=o.mask or 0x7f9a3e,o.maskRim or 0xb8582c,o.maskMark or 0xe8d090
  s.node=HEAD
  -- A wide flat snout with a row of teeth, two round eyes on top, and leaves that stand out at both sides.
  egg(s,.7*k,0,.9*k,3.3*k,3.7*k,2.7*k,face)
  egg(s,2.7*k,0,-.3*k,2.5*k,3.5*k,1.35*k,face) egg(s,2.9*k,0,-1.35*k,2.1*k,3.1*k,.75*k,0x3a2024)
  for i=-2,2 do limb(s,4.6*k-abs(i)*.45*k,i*1.15*k,-1*k,4.7*k-abs(i)*.45*k,i*1.2*k,-2*k,.42,.12,bone) end
  limb(s,1.6*k,0,2.9*k,4.4*k,0,.6*k,.8*k,.6*k,mark)
  for d=-1,1,2 do
    ball(s,1.7*k,d*1.75*k,2.7*k,1.3*k,mark) dot(s,2.7*k,d*1.95*k,2.8*k,ink,2.2,2,2)
    limb(s,-.4*k,d*2.8*k,1.2*k,-1.9*k,d*6.4*k,3.4*k,1.5*k,.3*k,rim)
    limb(s,-.4*k,d*2.9*k,-.2*k,-1.7*k,d*6.6*k,-.2*k,1.35*k,.3*k,o.maskLeaf or 0x5c7a34)
    limb(s,3.9*k,d*1.1*k,.4*k,2.4*k,d*3.2*k,.6*k,.5*k,.42*k,rim)
  end
  -- Feathers behind the mask, and reeds around the hips
  for i=-1,1 do limb(s,-1.4*k,i*1.2*k,2.6*k,-3.6*k,i*2.6*k,7.2*k-abs(i)*k,.8,.25,i==0 and rim or mark) end
  local w=s.m.w
  if o.collar then
    -- A collar of leaves lies on the shoulders, and a vest of reeds has dark cross lines.
    s.node=CHEST
    for i=0,6 do local a=(i-3)*.9 limb(s,cos(a)*1.6*w,sin(a)*2.6*w,2.2,cos(a)*4.3*w,sin(a)*5.9*w,-1.1+.3*abs(sin(a)),1.25,.35,i%2==0 and o.collar or rim) end
    for i=0,1 do egg(s,.1,0,-2.6-i*2.2,3.7*w,4.5*w,.45,0x8a6630) end
  end
  if o.reeds then
    s.node=HIP
    for i=0,6 do local a=(i-3)*.86 limb(s,cos(a)*2.7*s.m.w,sin(a)*3.5*s.m.w,.8,cos(a)*3.6*s.m.w,sin(a)*4.5*s.m.w,-4.6,1.15,.55,i%2==0 and o.reeds or o.reeds2 or o.reeds) end
  end
end
local function move(s,p)
  -- A person who shows the side turns the head to the camera, so the mask stays in view.
  local a=-N[0]/Rig.k
  local gaze=p.gaze
  if p.gaze==0 then p.gaze=.3*a*a*a end
  human.move(s,p)
  p.gaze=gaze
end
M.reedfolk={build=build,move=move,acts=human.acts,shared=human.shared,held=human.held,idle=human.idle,joins=human.joins}
end
end
