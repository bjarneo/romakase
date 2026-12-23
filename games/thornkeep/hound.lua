-- The Cinder Hound: a lean black hound with cracks of fire. more/daemons.lua loads this file.
-- Its body uses the plan beast, and this file adds the parts that burn.
local Rig,Poses=require 'rig',require 'poses'
local P={}
local sin,cos,pi,max,min,floor=math.sin,math.cos,math.pi,math.max,math.min,math.floor
local TAU=2*pi
local limb,tri,dot=Rig.limb,Rig.tri,Rig.dot
local spot,N,Z=Rig.spot,Rig.N,Rig.Z
-- The nodes of the plan beast. A leg adds its number: hind left, hind right, front left and front right.
local FRONT,RUMP,NECK,SKULL,JAW,UPPER,TAIL,EYES=3,2,4,5,7,8,20,25
-- The numbers from 28 are free for the parts of this file.
local FLAME,CRACK,SPARK,SMOKE=28,40,48,50
local LINKS=5                                    -- The links of the tail.
local WISPS=3                                    -- The wisps of smoke from the mouth.
local red,orange,yellow=0xe8481a,0xff8420,0xffdc68
-- The body: its girth, and the size and the height of the chest and of the croup in parts of the girth.
local R=3.4
local chest,croup={1.42,.86,1.36,-.16},{1,.78,.94,.06}

-- The flames: a node, a place on it, the length, the width, and how far the flame leans back.
local flames={{SKULL,-1.4,0,2.2,4,1.3,1.3},{NECK,3.2,0,4,5.4,1.6,.9},{NECK,1.6,.3,3.2,6.6,1.8,.8},{NECK,-.4,-.3,2.6,7,1.9,.9},{FRONT,1.4,.3,4.2,7.2,2,1},{FRONT,-1,-.3,4.2,6.2,1.8,1.2},{FRONT,-3.4,.2,3.2,4.8,1.5,1.5},{RUMP,.6,0,3.4,3.8,1.2,1.6},{TAIL+LINKS-1,0,0,0,3.6,1.1,.8}}
local COUNT=#flames

-- A crack on the side of an egg. A point has the angle up from the belly at -1.5 to the back at 1.5, the angle from the croup
-- to the front, and the radius.
local function crack(s,n,part,x,d,list)
  local function at(q)
    local ca=cos(q[1])
    return x+R*part[1]*ca*sin(q[2]),d*R*part[2]*ca*cos(q[2]),R*part[4]+R*part[3]*sin(q[1])
  end
  s.node=n
  for i=1,#list-1 do
    local x1,y1,z1=at(list[i])
    local x2,y2,z2=at(list[i+1])
    limb(s,x1,y1,z1,x2,y2,z2,list[i][3],list[i+1][3],i%2==0 and yellow or orange,true)
  end
end
-- The shapes. The plan beast calls this function after its own shapes.
local function more(s,m)
  s.fine=true                                    -- Flames need twice as many pictures.
  m.mouth={SKULL,6.4,0,-1.4}
  for i=0,1 do
    local d=1-2*i
    -- Fire shows between the ribs, on the haunch and on the shoulder.
    crack(s,CRACK,chest,-.35,d,{{.95,-.3,.14},{.25,-.62,.46},{-.6,-.45,.16}})
    crack(s,CRACK,chest,-.35,d,{{.8,-.75,.12},{.2,-1.02,.4},{-.5,-.95,.14}})
    s.node=CRACK+1+i limb(s,-.6,d*1.55,.6,.9,d*1.7,-1.4,.14,.44,orange,true) limb(s,.9,d*1.7,-1.4,.7,d*1.2,-3.6,.44,.12,yellow,true)
    s.node=CRACK+3+i limb(s,.8,d*1.1,1,-.5,d*1.35,-.8,.14,.42,orange,true) limb(s,-.5,d*1.35,-.8,.3,d*1.1,-2.8,.42,.12,yellow,true)
    -- The eyes glow below a low brow.
    s.node=EYES limb(s,3.3,d*1.3,.9,1.8,d*2.3,1.65,.64,.3,yellow,true)
    -- Long fangs hang over the lower jaw.
    s.node=SKULL limb(s,6.2,d*.95,-1.9,6.5,d*1.05,-3.7,.44,.1,0xf0e2c0)
  end
  for i=0,COUNT-1 do
    s.node=FLAME+i
    limb(s,0,0,0,1,0,0,1,.05,i%2==0 and red or orange,true)
    -- Both parts share a number, so there is no ink between them.
    s.n=s.n-1 tri(s,{-.02,-.6,.2},{-.02,.6,.2},{.64,0,.2},i%2==0 and orange or yellow,1.7,true)
  end
  -- Embers rise from the mane.
  for i=0,1 do s.node=SPARK+i dot(s,0,0,0,i==1 and yellow or orange,1,2,2) end
  -- Smoke from the mouth.
  for i=0,WISPS-1 do s.node=SMOKE+i Rig.mist(s,0,0,0,1,1,0xb0a6b2) end
end
-- These movements make the fire larger.
local hot={roar=.5,howl=.45,pounce=.35,leap=.35,breath=.6,heavy=.25}
-- Place the parts for a pose. q holds the controls of the body.
local function moves(s,p,q)
  local gait,fall,k=p.pace*(1-p.fall),p.fall,p.k or 0
  local slow,u=TAU*p.time*.25,(p.u or 0)*TAU
  -- The fire goes out while the hound falls.
  local heat=(1+.15*max(0,q.jaw)+(hot[p.act] or 0)*k)*(1-min(1,fall*1.4))
  local size=heat*(1-.5*max(0,q.shut))
  for i=0,COUNT-1 do
    local e=flames[i+1]
    local w=e[6]*min(1.25,size)
    Poses.flame(FLAME+i,e[1],e[2],e[3],e[4],e[5]*size,w,-e[7]-1.3*gait,.3*(i%2*2-1),1.1,slow*(9+i%3)+i*1.9+u*(3+i%2))
    Z[FLAME+i]=size>.05 and w or 0
  end
  local live=heat*(.92+.12*sin(slow*4))
  spot(CRACK,FRONT,0,0,0) Z[CRACK]=live
  for i=0,1 do spot(CRACK+1+i,UPPER+i,0,0,0) spot(CRACK+3+i,UPPER+2+i,0,0,0) Z[CRACK+1+i],Z[CRACK+3+i]=live,live end
  Z[EYES]=Z[EYES]*(1-min(1,fall*1.4))
  local r=Rig.k
  for i=0,1 do
    local v=p.time*.75+i*.47+(p.u or 0)
    v=v-floor(v)
    spot(SPARK+i,FRONT,1-3*i,0,4)
    -- The way back is in the axes of the root, and the way up in the picture.
    local n,back=(SPARK+i)*12,2+3*v+14*gait*v
    N[n+3],N[n+7]=N[n+3]-N[0]*back+2.4*r*sin(v*9+i*2),N[n+7]-N[4]*back-(4+12*v)*r
    Z[SPARK+i]=size>.3 and v<.9 and 1 or 0
  end
  -- Each wisp of smoke leaves the mouth, goes up and stays behind in motion. It lies along its way.
  local go=1+5*gait
  for i=0,WISPS-1 do
    local v=p.time*.75+i/WISPS+(p.u or 0)
    v=v-floor(v)
    spot(SMOKE+i,JAW,4.8,0,.2)
    local n=(SMOKE+i)*12
    -- The lower and the upper end.
    local a,b=max(0,v-.2),v+.3
    local x1,y1=sin(a*6+i*2)*a*r-N[0]*go*a,-9*a*r-N[4]*go*a
    local x2,y2=sin(b*6+i*2)*b*r-N[0]*go*b,-9*b*r-N[4]*go*b
    N[n+3],N[n+7]=N[n+3]+(x1+x2)*.5,N[n+7]+(y1+y2)*.5
    Poses.puff(SMOKE+i,(x2-x1)*.5,(y2-y1)*.5,(1.1+2.4*v)*r,.8*sin(pi*v)*(1-min(1,fall*1.4)))
  end
end

function P.cast(add)
  add('cinder_hound','beast',{kind='wolf',c=0x352c38,belly=0x5a2018,legs=0x2a2230,sock=0x201924,len=10,girth=R,leg=9.6,lr=.94,chest=chest,croup=croup,loin=.5,hump=1.3,rump=.5,
    head=3.1,snout=2.25,neck=4.6,neckz=3.2,nr=1.8,crest=0x1c1620,muzzle=0x4a3e4a,ear=1.3,earc=0x201824,inner=0xb83a1c,eye=yellow,tail='long',tailk=.86,flame=true,beat=1.1,k=1.18,more=more,moves=moves},74,60)
end
return P
