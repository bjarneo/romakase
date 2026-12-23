-- The animals of the plain: the hyena, the bison and the antelope. herds.lua loads this file once.
-- Each one wraps the plan of the beasts, see H.animal in herds_kit.lua: it keeps the gaits and the common movements, and it adds a
-- body and habits of its own.
return function(M,kit,H)
local Rig,TAU=kit.Rig,kit.TAU
local limb,egg,ball,bond,dot=Rig.limb,Rig.egg,Rig.ball,Rig.bond,Rig.dot
local joint,spot,N,Z=Rig.joint,Rig.spot,Rig.N,Rig.Z
local sin,cos,pi,max,min,abs,sqrt,atan2=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.atan2
local ease,hump,foot,c,at=H.ease,H.hump,H.foot,H.c,H.at
local TRUNK,RUMP,FRONT,NECK,SKULL,JAW,UPPER=1,2,3,4,5,7,8

-- The hyena ------------------------------------------------------------------------
-- High shoulders, a low croup, round ears and a wide jaw. It laughs, and it walks around a foe without a look away.
do
local CLOD=28
local moves={}
moves.flinch={act='flinch'}
moves.roar={act='roar',body=function(k,u)
  local a=k*hump(.1,.22,.82,1,u)
  c.pitch,c.tail=.1*a,.5*a
end}
-- The head comes up before a bite, so the whole mouth shows.
moves.heavy={act='heavy',blow=true,body=function(k,u,w,h) c.neck,c.face,c.jaw=-.3*w*k,-.42*w*k,.45*w*k end}
moves.leap={act='leap',blow=true}
-- The jaws close, and the head pulls to both sides.
moves.bite={blow=true,body=function(k,u,w,h,f)
  local s=sin(u*TAU*7)*f*k
  c.neck,c.face,c.jaw,c.x=(-.22*w-.1*h)*k,-.4*w*k,.6*w*k,-1.2*f*k
  c.side,c.turn,c.tilt=.45*s,.3*s,.25*s
  c.z=-.6*(w+f)*k
end}
-- The laugh: seven short calls. The head jumps with each one, the shoulders shake, and the body sinks at the front.
moves.laugh={body=function(k,u,w,h,f,p)
  local t=u<1 and u*7 or p.time*2
  local a=k*(u<1 and hump(0,.1,.88,1,u) or 1)
  local v=t%1
  local beat=ease(0,.22,v)*(1-ease(.3,.95,v))
  -- The calls climb up and down again.
  local high=u<1 and sin(pi*u) or .6
  c.pitch,c.z,c.y=(.1-.1*high-.05*beat)*a,(-.9+.7*beat)*a,.24*sin(t*TAU*2)*a
  c.neck,c.face=(-.3*high-.22*beat+.12)*a,(-.34*high-.4*beat)*a
  c.jaw=(.18+.82*beat)*a
  c.tilt,c.turn=.2*sin(t*pi)*a,.16*sin(t*pi*.5)*a
  c.tail=(.8+.35*beat)*a
  foot(2,.5*a,.7*a,0) foot(3,-.2*a,.7*a,0)
end}
-- A low walk around the foe. goal tells where the foe is, in tiles forward and to the left. Without it, which=2 puts the foe on the
-- right side, and all other numbers on the left side.
moves.circle={body=function(k,u,w,h,f,p)
  local a=ease(0,1,k)*(1-.7*min(1,w+h+f))
  local g=p.goal
  local way=g and atan2(g[2],g[1]) or p.which==2 and -1.4 or 1.4
  way=max(-1.75,min(1.75,way))
  c.z,c.pitch=(-1.7-.25*sin(TAU*p.time))*a,.13*a
  c.neck,c.face=.5*a,-.34*a
  -- The neck, the shoulders and the head share the turn.
  c.side,c.turn,c.yaw=.52*way*a,.5*way*a,.07*way*a
  c.tilt,c.jaw=-.06*way*a,.12*a
  c.tail,c.wag=-.35*a,-.25*way*a
end}
-- The whoop: the head starts near the ground and rises with the call.
moves.howl={body=function(k,u)
  local a=k*hump(0,.12,.86,1,u)
  local r=ease(.16,.52,u)
  local call=hump(.14,.24,.72,.84,u)
  c.neck,c.face=(.85-1.35*r)*a,(.1-.95*r)*a
  c.pitch,c.z=(.12-.12*r)*a,-.7*(1-r)*a
  c.jaw=(.62*call+.1*sin(u*TAU*9)*call)*k
  c.tail=.5*r*a
end}
-- Both front paws throw earth back between the wide hind legs.
moves.dig={body=function(k,u,w,h,f,p)
  local t=(u<1 and u*8 or p.time)*TAU
  local a=k*(u<1 and hump(0,.12,.86,1,u) or 1)
  local s=sin(t)
  c.pitch,c.z,c.x=(.34+.02*s)*a,-1.7*a,-1.2*a
  c.neck,c.face,c.side,c.roll=.5*a,.5*a,.1*s*a,.06*s*a
  c.tail=(.9+.15*s)*a
  for l=0,1 do
    local v=t+l*pi
    foot(2+l,(2.4+2.1*cos(v))*a,-.5*a,max(0,1.9*sin(v))*a,.5*max(0,sin(v))*a)
    foot(l,(l==0 and -.6 or .4)*a,.9*a,0)
  end
end}
moves.look={act='look'}
moves.sniff={act='sniff'}
moves.shake={act='shake'}
moves.sit={act='sit'}
moves.lie={act='lie'}
moves.kneel={act='kneel'}
moves.sweep={act='sweep',blow=true}
moves.scratch={act='scratch'}
local low={sit=true,lie=true,kneel=true}
H.animal('hyena',{
  acts={'flinch','roar','heavy','bite','leap','laugh','circle','howl','dig','sweep','look','sniff','shake','scratch','sit','lie','kneel'},
  moves=moves,
  look={kind='wolf',ears='round',ear=1.3,tail='bush',tailk=.62,claws=false,snoot={.68,.54},skull={1.02,.98,.92},gape=1.02,
    len=8.4,girth=3.95,leg=8.4,lr=1.3,front=1.12,hind=.82,hump=1.5,rump=-.9,neck=4.3,neckz=1.7,nr=2.75,head=3.45,snout=1.75,
    ridge=1.9,strike='bite',heavy='pull',idle={{'look',2.4},{'sniff',2.6},{'laugh',1.7},{'shake',1},{'dig',2.2}}},
  build=function(s,o,m)
    m.slope=o.slope or .17
    if o.spots then
      -- Dark spots on the shoulder, the flank, the haunch and the thigh. Those of the two sides differ.
      for d=-1,1,2 do
        H.dapple(s,FRONT,-.46,d,.5,1.5,1.3,o.spots) H.dapple(s,FRONT,.16,d,.2-.1*d,1.35,1.5,o.spots) H.dapple(s,FRONT,-.6,d,-.22,1.4,1.2,o.spots) H.dapple(s,FRONT,-.12,d,-.42-.06*d,1.2,1.1,o.spots)
        H.dapple(s,RUMP,.55,d,.3,1.4,1.2,o.spots) H.dapple(s,RUMP,-.3,d,.44+.08*d,1.35,1.2,o.spots)
        for l=0,2,2 do s.node=UPPER+l+(1-d)/2 egg(s,l==0 and .5 or -.3,d*(l==0 and 1.55 or 1.25),l==0 and -1.9 or -2.3,1.25,.8,1.4,o.spots) end
        s.node=NECK egg(s,1.6+.5*d,d*m.R*.62,.9,1.25,.7,1.1,o.spots)
      end
    end
    if o.scar then
      s.node=SKULL
      local r=m.hr
      -- A pale scar crosses the blind left eye.
      limb(s,r*1.02,r*.34,r*.72,r*.86,r*.66,-r*.2,.34,.22,0xe8c8b0) dot(s,r*1.02,r*.54,r*.24,0xe8ecf4,3.2,2,2)
      s.node=FRONT for i=0,1 do limb(s,1.9-i*1.5,3.9,1.6,.6-i*1.5,4.2,-1.4,.36,.22,0xe0b498) end
    end
    if o.teeth then
      -- A cord with teeth hangs around the neck of a matron.
      s.node=NECK
      for i=-1,1 do limb(s,2.7-abs(i)*.6,i*1.9,-1.5,3.1-abs(i)*.5,i*2.2,-3.4,.55,.14,o.teeth) end
    end
    -- Earth flies back from the paws while it digs.
    m.clods=true
    for i=0,2 do s.node=CLOD+i ball(s,0,0,0,.95-.15*i,i==1 and 0x7a5a3e or 0x5e4432) end
  end,
  always=function(p,m,w,h,f)
    local k=p.k
    local rest=low[m.now] and ease(0,1,k) or 0
    local fast=p.pace*min(1,p.run)
    local wave=TAU*p.step
    -- The slope of the back, and the head that hangs below the shoulders. A run rocks the body from the shoulders to the croup.
    c.pitch=c.pitch-m.slope*(1-rest)*(1-p.fall)+.05*fast*sin(wave-1.6)
    c.neck,c.face=c.neck+(.34+.1*fast+.07*fast*sin(wave-2.6))*(1-rest)*(1-p.fall),c.face+(-.12)*(1-rest)
    if p.fall>0 then
      -- The croup gives way first.
      local a=hump(0,.24,.4,.85,p.fall)
      c.pitch,c.neck,c.face,c.jaw=c.pitch-.3*a,c.neck-.5*a,c.face-.4*a,c.jaw+.5*a
    end
  end,
  after=function(s,p,m)
    local dig=m.now=='dig' and p.k or 0
    for i=0,2 do
      if dig>0 then
        local v=(p.u<1 and p.u*8 or p.time)+i*.37
        v=v-math.floor(v)
        spot(CLOD+i,H.BASE,m.hip-3-15*v,(i-1)*2.4*(.5+v),.8+13*v*(1-v)*(1-.2*i))
        Z[CLOD+i]=dig*hump(0,.12,.86,1,v)
      else Z[CLOD+i]=0 end
    end
  end})
end

-- The bison -------------------------------------------------------------------------
-- A mountain of a shoulder with a dark coat, a beard and short horns. The hind part is light. It rolls in the dust, and it falls on
-- its knees first.
do
-- The end of the beard
local BEARD=31
local moves={}
for _,n in ipairs{'flinch','roar','heavy','charge','kick','stomp','sweep','graze','look','shake','sniff','scratch','lie','sit'} do moves[n]={act=n} end
for _,n in ipairs{'heavy','kick','stomp','sweep'} do moves[n].blow=true end
-- The blow with the horns goes from below to the side, and the shoulder follows.
moves.heavy.body=function(k,u,w,h,f) c.yaw,c.roll,c.tilt=(-.14*w+.2*h+.06*f)*k,(.06*w-.12*h)*k,(.25*w-.4*h)*k end
moves.roar.body=function(k,u)
  -- The head goes down to the ground first. Then it comes up with an open mouth, and the bellow shakes the beard.
  local a,b=k*hump(.16,.32,.82,1,u),k*hump(0,.12,.15,.3,u)
  local s=sin(u*TAU*11)*a
  c.neck,c.face,c.jaw=.12*a+.75*b,-.5*a+.3*b+.05*s,.35*a+.06*s
  c.tilt,c.roll,c.x=.16*sin(u*TAU*2)*a,.02*s,.8*a-.8*b
end
-- It lies down on its side and rolls to and fro on its back.
moves.wallow={act='lie',body=function(k,u,w,h,f,p)
  local a=u<1 and k*hump(0,.24,.8,1,u) or ease(0,1,k)
  local r=u<1 and k*hump(.22,.36,.7,.84,u) or ease(.5,1,k)
  local s=sin((u<1 and u*4 or p.time*.5)*TAU)
  c.roll=(1.3+.34*s)*r c.z=1.2*r*a c.y=(-2.4+.6*s)*r
  c.neck,c.face=-.5*r,.2*r
  -- The legs beat the air.
  for l=0,3 do foot(l,0,(2+1.4*sin((u<1 and u*8 or p.time)*TAU+l*1.7))*r,(6.5+1.5*s)*r,.6*r) end
end}
H.animal('bison',{
  acts={'flinch','roar','heavy','charge','kick','stomp','sweep','wallow','graze','look','shake','sniff','scratch','lie','sit'},
  moves=moves,
  look={kind='ox',len=10.4,girth=5.4,leg=6.8,lr=1.7,front=1.2,hind=.88,hump=4.2,rump=-.4,neck=2.6,neckz=-.9,nr=3.7,head=4.1,snout=1.32,
    skull={1,1,1.06},tail='cow',tailk=.8,ears='flop',ear=.8,strike='butt',heavy='gore',idle={{'graze',4.4},{'look',3},{'graze',5.4},{'shake',1.3},{'wallow',5},{'scratch',1.7}}},
  build=function(s,o,m)
    local dark,mid=o.coat or 0x3a2824,o.coat2 or 0x54382c
    local R,r=m.R,m.hr
    local e=H.find(s.eggs,FRONT)
    -- The dark coat of the front hangs down in long tufts, over the shoulders and between the front legs.
    s.node=FRONT
    egg(s,e[1]+.9,0,e[3]+.4,e[4]*.94,e[5]*1.06,e[6]*1.02,dark)
    for d=-1,1,2 do
      for i=0,3 do
        local x=2.6-i*2.3
        limb(s,x,d*e[5]*(.86-.04*i),-.6+i*.5,x-1,d*e[5]*(.98-.06*i),-R*(.98-.12*i),1.7,.35,i%2==0 and dark or mid)
      end
      -- Hair like trousers on the front legs
      s.node=UPPER+2+(1-d)/2 limb(s,0,0,-1.4,-.2,0,-4.6,2.3,1.5,mid)
      s.node=FRONT
    end
    for i=0,2 do limb(s,3.8-i*2,0,-R*.7,3-i*2.2,(i%2-.5)*.8,-R*1.28,1.6,.3,i%2==0 and mid or dark) end
    -- A cape of light hair lies over the hump. Its edge breaks into tufts.
    if o.cape then
      egg(s,-1.4,0,m.hump+R*.34,R*.98,R*.68,R*.62,o.cape)
      for d=-1,1,2 do for i=0,2 do limb(s,.8-i*2,d*R*.5,m.hump+.8-i*.3,-.6-i*2,d*R*(.86-.05*i),m.hump-2.4-i*.4,1.35,.3,i%2==0 and o.cape or o.cape2 or o.cape) end end
    end
    -- The wool between the horns, and the beard
    s.node=SKULL
    local wool,tuft=o.curl or dark,o.curl2 or mid
    ball(s,r*.22,0,r*.72,r*.62,wool) ball(s,r*.66,0,r*.5,r*.42,tuft)
    for d=-1,1,2 do limb(s,-r*.1,d*r*.56,-r*.1,-r*.3,d*r*.72,-r*1.1,r*.42,r*.12,wool) end
    -- The beard hangs from the chin, in front of the coat. Its end swings on a node of its own.
    m.beard=r*1.7
    bond(s,JAW,r*.8,0,-r*.05,BEARD,0,0,0,r*.44,.25,wool)
    for d=-1,1,2 do bond(s,JAW,r*.75,d*r*.2,-r*.05,BEARD,-r*.12,d*r*.34,r*.5,r*.34,.2,d<0 and tuft or wool) end
    -- The horns are short and curve up.
    s.node=SKULL
    for d=-1,1,2 do
      limb(s,r*.1,d*r*.66,r*.5,r*.18,d*r*1.34,r*.62,r*.27,r*.22,o.hornc or 0x4a4048)
      limb(s,r*.18,d*r*1.34,r*.62,r*.34,d*r*1.44,r*1.42,r*.22,.12,o.horn2 or 0xd8ccb8)
    end
  end,
  always=function(p,m,w,h,f)
    local wave=TAU*p.step
    local fast=p.pace*min(1,p.run)
    -- The heavy front swings from side to side in a walk, and the head nods low in a run.
    c.roll=c.roll+.035*sin(wave)*p.pace*(1-fast)*(1-p.fall)
    c.neck=c.neck+(.12+.05*sin(wave-1))*fast*(1-p.fall)
    if p.fall>0 then
      -- The knees of the front legs touch the ground, and then the hump pulls the body over.
      local a=hump(0,.3,.46,.9,p.fall)
      c.pitch,c.z,c.neck,c.face,c.jaw=c.pitch+.3*a,c.z-1.6*a,c.neck-.35*a,c.face-.2*a,c.jaw+.5*a
    end
  end,
  -- The beard hangs down in each pose of the head. A step swings it, a run pulls it back, and it folds below the chin when the head
  -- is on the ground.
  after=function(s,p,m)
    local r,l=m.hr,m.beard
    local x,y,z=at(JAW,r*.8,0,-r*.05,H.BASE)
    local a,b=at(JAW,r*1.8,0,-r*.05,H.BASE)
    a,b=a-x,b-y
    local k=max(.01,sqrt(a*a+b*b))
    a,b=a/k,b/k
    local pace=p.pace*(1-p.fall)
    local fast=pace*min(1,p.run)
    local wave=TAU*p.step
    local back=.08*sin(TAU*p.time*.5)*(1-pace)+.16*sin(2*wave-.8)*pace+.55*fast+.5*(p.wind-p.hit)*(1-p.fall)
    local side=.14*sin(wave-.5)*pace+(p.act=='shake' and .7*sin((p.u or 0)*TAU*6-.9)*(p.k or 0) or 0)
    local down=l*cos(back)*cos(side)
    local ahead=-l*sin(back)
    if z-down<1 then
      down=max(0,z-1)
      ahead=min(ahead,-min(.6*l,sqrt(max(0,l*l-down*down))))
    end
    local out=l*sin(side)
    joint(BEARD,H.BASE,x+a*ahead-b*out,y+b*ahead+a*out,z-down,atan2(b,a),0,0)
  end})
end

-- The antelope ------------------------------------------------------------------------
-- A slender body with two long straight horns. In a run it flies with each stride, and a stott shows a hunter that it is strong.
do
local moves={}
for _,n in ipairs{'flinch','roar','heavy','leap','kick','sweep','graze','look','shake','sniff','scratch','lie','sit'} do moves[n]={act=n} end
for _,n in ipairs{'heavy','leap','kick','sweep'} do moves[n].blow=true end
-- It rests with a high head, because it must see a hunter.
moves.lie.body=function(k,u,w,h,f,p)
  local a=ease(.3,1,k)*(u<1 and hump(.1,.3,.8,1,u) or 1)
  c.neck,c.face,c.turn=-.95*a,.75*a,.5*sin(TAU*p.time*.5)*a
end
-- Three jumps on the spot with four straight legs and a bent back.
moves.stott={body=function(k,u,w,h,f,p)
  local v=(u<1 and u*3 or p.time)%1
  local a=k*(u<1 and hump(0,.05,.95,1,u) or 1)
  local fly=max(0,sin((v-.2)/.7*pi)) if v<.2 or v>.9 then fly=0 end
  local bow=(1-ease(.1,.24,v))+ease(.86,1,v)
  c.z=(9*fly-1.6*bow)*a
  c.pitch=(-.16*ease(.18,.3,v)*(1-ease(.4,.7,v))+.12*hump(.6,.76,.86,.96,v))*a
  c.neck,c.face=-.22*fly*a,.3*fly*a
  c.tail=1.4*a
  for l=0,3 do foot(l,(l<2 and 2.2 or -1.6)*fly*a,-.5*fly*a,8.4*fly*a,.5*fly*a) end
end}
-- It stands still with a high head, and one front hoof stamps two times.
moves.alarm={body=function(k,u)
  local a=k*(u<1 and hump(0,.08,.9,1,u) or 1)
  local v=u<1 and max(0,sin((u-.3)*TAU*2.6)) or 0
  if u<.3 or u>.86 then v=0 end
  c.neck,c.face,c.tail=-.3*a,.1*a,1.1*a
  c.z,c.turn=.3*a,.22*sin(u*TAU)*a
  foot(3,1.2*v*a,0,3.6*v*a,.7*v*a)
end}
H.animal('antelope',{
  acts={'flinch','roar','heavy','leap','kick','sweep','stott','alarm','graze','look','shake','sniff','scratch','lie','sit'},
  moves=moves,
  look={kind='deer',len=7.6,girth=3.05,leg=9.6,lr=.86,neck=2.8,neckz=6,nr=1.55,head=2.35,snout=1.85,tail='tuft',strike='butt',heavy='gore',
    idle={{'graze',3.2},{'look',2},{'graze',4.2},{'alarm',2},{'shake',.9},{'stott',1.5}}},
  build=function(s,o,m)
    local r=m.hr
    -- A straight horn in four parts. The rings are light and dark.
    s.node=SKULL
    local hk=o.hornk or 1
    for d=-1,1,2 do
      for j=0,3 do
        local a,b=j*3*hk,(j+1)*3*hk
        limb(s,r*.05-a*.34,d*(r*.3+a*.1),r*.7+a,r*.05-b*.34,d*(r*.3+b*.1),r*.7+b,.72-j*.15,.6-j*.15,j%2==0 and o.hornc or o.horn2)
      end
      -- Dark lines from the eye to the nose
      if o.line then limb(s,r*.9,d*r*.5,r*.1,r*1.55,d*r*.34,-r*.42,r*.17,r*.13,o.line) end
    end
    if o.flank then
      -- A dark band divides the back from the white belly.
      for d=-1,1,2 do bond(s,RUMP,1.4,d*m.R*.72,-m.R*.14,FRONT,-1.2,d*m.R*.78,-m.R*.2,.72,.85,o.flank) end
    end
  end,
  always=function(p,m,w,h,f)
    -- In a gallop the body rises high while no hoof touches the ground, and the legs fold.
    local fast=p.pace*max(0,p.run-1)*(1-p.fall)
    if fast>0 then
      -- No hoof is on the ground from .73 of a stride to its end.
      local v=(p.step-.73)%1/.28
      local fly=v<1 and sin(v*pi)*fast or 0
      c.z=c.z+8.5*fly
      c.pitch=c.pitch+(-.13*cos(min(1,v)*pi))*fly
      c.neck,c.face,c.tail=c.neck-.14*fly,c.face+.2*fly,c.tail+.9*fast
      for l=0,3 do foot(l,(l<2 and -1 or 1)*1.4*fly,0,7*fly) end
    end
  end})
end
end
