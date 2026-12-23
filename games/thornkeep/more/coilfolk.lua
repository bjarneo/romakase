-- The snake people: the trunk of a person on the long body of a snake. Low bodies in soft curves.
-- twofolk.lua loads this file once. F is folk.lua, which places the trunk, the arms and the weapons.
return function(M,kit,F)
local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
local limb,ball,egg,tri,quad,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond
local joint,aim,spot,stretch,Z=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
local ease,hump,stroke,to,three,pose,cut=F.ease,F.hump,F.stroke,F.to,F.three,F.pose,F.cut
local HIP,CHEST,HEAD,ARM,FORE,HAND,RIGHT,LEFT,ORB,JAW=F.HIP,F.CHEST,F.HEAD,F.ARM,F.FORE,F.HAND,F.RIGHT,F.LEFT,F.ORB,F.JAW
local ink,white,gold=0x1a1026,0xf4f6ff,0xf0b93a

-- Nodes. The links of the body go from the waist, link 0, to the tip of the tail. The z axis of a link points to the belly.
-- VEIL holds the two free rows of a mantle, VENOM the poison in the air, STONE the light of a staff, and MOTE one light of a spell
-- that heals. The EYES go out in the death.
local LINK,HOOD,TONGUE,VENOM,STONE,VEIL,MOTE,EYES=24,56,57,58,59,60,80,90
local FOLDS,MOTES=5,6
local STEP,WAVE=2.35,25                      -- The length of a link and of one wave of the body.
local COIL,OUT=3.6,5.2                       -- The radius of the inner end of the coil, and how much it grows in one turn.
-- The radius of each of n links: a slim waist, a strong middle and a thin tail.
local function girth(n)
  local t={}
  for i=0,n do
    local u=i/n
    t[i]=u<.3 and 2.75+.85*sin(u/.3*pi/2) or .4+3.2*(1-((u-.3)/.7)^1.55)
  end
  return t
end

-- Shapes ---------------------------------------------------------------------------
local build={}
-- A guard: scale armour, a long spear and a small shield.
function build.spear(s,o)
  local metal=o.metal
  s.node=CHEST
  for d=-1,1,2 do egg(s,.2,d*4.9,-.4,2.7,2.3,1.9,metal) end
  -- Three rows of scales on the chest.
  for j=0,2 do egg(s,.35,0,-.6-j*1.8,3.5-j*.25,4.5-j*.45,1.15,j%2==0 and metal or o.metal2) end
  s.node=RIGHT
  limb(s,-13,0,0,17,0,0,.72,.72,o.wood) limb(s,16.6,0,0,19.4,0,0,.9,1.75,o.steel) limb(s,19.4,0,0,25,0,0,1.75,.1,o.steel)
  limb(s,15.6,0,0,13.4,0,-1.6,1.2,.3,o.cloth2)
  -- The band is a little wider than the point, so it also shows behind a thrust.
  F.streaks(s,{{RIGHT,20.5,0,4,19,0,0},{RIGHT,20.5,0,-4,19,0,0}},0xfff6dc)
  s.node=LEFT
  egg(s,1.5,0,0,1.1,4.3,4.3,metal) egg(s,1.9,0,0,1.1,3.2,3.2,o.c) egg(s,2.8,0,0,.8,1.3,1.3,metal)
end
-- A seer: a mantle over the shoulders, and a staff with a stone that shines.
function build.seer(s,o)
  local a,b=o.robe,o.robe2
  s.node=CHEST
  egg(s,-.2,0,.3,3.6,4.9,1.9,a)
  egg(s,2.9,0,-.4,1,1.2,1.2,gold)
  local function fold(i,row)
    if row>0 then return {0,0,0,VEIL+(row-1)*(FOLDS+1)+i} end
    local g=(i/FOLDS-.5)*4.9
    return {-cos(g)*3.3,sin(g)*4.6,.6,CHEST}
  end
  for i=0,FOLDS-1 do
    quad(s,fold(i,0),fold(i+1,0),fold(i+1,1),fold(i,1),i%2==0 and a or b)
    quad(s,fold(i,1),fold(i+1,1),fold(i+1,2),fold(i,2),i%2==0 and a or b)
    if i%2==0 then bond(s,VEIL+FOLDS+1+i,0,0,0,VEIL+FOLDS+2+i,0,0,0,.6,.6,gold) end
  end
  s.node=RIGHT
  limb(s,-14,0,0,17,0,0,.75,.85,o.wood)
  -- Two snakes of gold hold the stone.
  for d=-1,1,2 do limb(s,16.6,0,0,19,0,d*2.7,.8,.75,gold) limb(s,19,0,d*2.7,23,0,d*1.7,.75,.15,gold) end
  s.node=STONE ball(s,0,0,0,2,o.stone,true)
  F.streaks(s,{{RIGHT,22,0,0,11,0,0}},o.glow)
end
-- A mother of the people: a wide hood with marks, a crown with spikes, four gold rings on the body, and long nails.
function build.mother(s,o)
  local metal,blue,h=o.metal,o.hood,o.hoodSize or 1
  s.node=HOOD
  egg(s,-1.5,0,-1.5,.9,6.3*h,6.9*h,blue)
  for d=-1,1,2 do for j=-1,1 do limb(s,.7,d*2.1*h,-1.2+j*2*h,.2,d*3.8*h,-.7+j*2.3*h,.7,.4,blue) end end
  s.node=CHEST
  egg(s,1,0,-1.3,2.9,4.2,1.9,metal) egg(s,.2,0,.9,3,3.8,1.2,metal)
  for i=-1,1 do limb(s,3.3,i*2,-2.4+abs(i)*.5,3.5,i*1.5,-5+abs(i),1,.25,metal) end
  dot(s,3.6,0,-1.2,o.stone,2.4,3,3)
  for d=-1,1,2 do egg(s,-.1,d*4.7,-.3,2.2,2,1.6,metal) end
  s.node=HEAD
  for i=-3,3 do
    local a,b=i*.52,abs(i)
    limb(s,.9-b*.75,sin(a)*2.5,2.2,.8-b*1.1,sin(a)*(4.4-b*.15),9.4-b*1.7,1,.15,metal)
  end
  egg(s,.2,0,2.1,3.1,2.9,.9,metal) dot(s,3.2,0,2.4,o.stone,2,3,3)
  for i=0,3 do local n=4+i*5 s.node=LINK+n local r=s.m.thick[n]+.6 egg(s,0,0,0,1,r,r,metal) end
  for i=0,1 do
    s.node=HAND+i
    for j=-1,1 do limb(s,.6,j*.8,-.2,3.8-abs(j)*.4,j*1.6,-1.4,.5,.1,o.nail) end
  end
  F.streaks(s,{{HAND+1,6,0,-2.2,-6,0,1},{HAND,6,0,-2.2,-6,0,1}},0xe6f6ff)
  -- Wide sleeves of thin cloth hang from her arms.
  for i=0,1 do
    tri(s,{0,0,-.6,ARM+i},{0,0,-.6,HAND+i},{0,0,0,VEIL+i},o.veil,0) tri(s,{0,0,0,VEIL+i},{0,0,-.6,HAND+i},{0,0,0,VEIL+2+i},o.veil2,0)
    bond(s,VEIL+i,0,0,0,VEIL+2+i,0,0,0,.6,.5,o.belly)
  end
end

-- Movements --------------------------------------------------------------------------
-- The numbers of the lower body, beside those of the trunk in folk.lua:
--   x y z yaw     the waist: forward, to the left and up from its normal height, and its turn
--   coil          1 for a body in a coil, and 0 for a long one
--   rise long     the number of links that carry the waist, and the stretch of the links
--   amp           the size of the wave in the long body
--   spin          the turn of the coil around the waist
--   open          the hood: 0 is closed and 1 is wide
--   ta tb tc      the weights of the three shapes of the tail in a movement
--   spit heal     the size of the poison in the air and of the lights that heal
-- No number has the name of a number of the trunk.
local normal={}
for k,v in pairs(F.normal) do normal[k]=v end
for k,v in pairs{x=2.6,y=0,z=0,yaw=0,coil=1,rise=5,long=1.06,amp=1,spin=0,open=.42,ta=0,tb=0,tc=0,spit=0,heal=0} do assert(not normal[k],k) normal[k]=v end
local names={}
for k in pairs(normal) do names[#names+1]=k end
table.sort(names)
local count=#names
local function both(t) return {pose(t[1]),pose(t[2]),pose(t[3])} end

-- A shape of the tail is a curve through some points: forward, to the left and up. The N links lie on it at equal distances.
local function curve(N,points)
  local n=#points
  local dense,way={},{0}
  local function at(i) return points[max(1,min(n,i))] end
  for i=1,n-1 do for j=0,11 do
    local u=j/12
    local a,b,c,d=at(i-1),at(i),at(i+1),at(i+2)
    local q={}
    for k=1,3 do q[k]=.5*(2*b[k]+(c[k]-a[k])*u+(2*a[k]-5*b[k]+4*c[k]-d[k])*u*u+(3*b[k]-3*c[k]+d[k]-a[k])*u*u*u) end
    dense[#dense+1]=q
  end end
  dense[#dense+1]=points[n]
  for i=2,#dense do
    local a,b=dense[i-1],dense[i]
    way[i]=way[i-1]+sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)
  end
  local t,i={},1
  for l=0,N do
    local far=way[#way]*l/N
    while i<#way-1 and way[i+1]<far do i=i+1 end
    local a,b,u=dense[i],dense[i+1],min(1,(far-way[i])/max(1e-6,way[i+1]-way[i]))
    t[l]={a[1]+(b[1]-a[1])*u,a[2]+(b[2]-a[2])*u,a[3]+(b[3]-a[3])*u}
  end
  return t
end
local tails={
  -- The tail draws back on the left side, sweeps over the ground in front of the body and ends on the right side.
  sweep={{{2,0,11},{0,0,4},{-5,-3,3.4},{-11,1,3.2},{-14,9,3},{-9,17,3},{0,21,4}},
    {{2,0,11},{0,1,4},{-4,6,3.4},{0,13,3.2},{8,15,3},{17,10,2.6},{25,0,2.6}},
    {{2,0,11},{0,1,4},{-3,6,3.4},{3,11,3.2},{11,10,3},{17,2,2.4},{18,-8,2},{13,-16,1.6}}},
  -- The tail rises behind the right shoulder and strikes forward over the side.
  lash={{{2,0,11},{0,0,5},{-7,-2,3.4},{-14,-4,4},{-18,-7,11},{-15,-9,20},{-7,-10,25}},
    {{2,0,11},{-1,-1,4.4},{-7,-4,3.8},{-8,-10,8},{0,-13,15},{11,-9,15},{22,-3,9},{31,0,3}},
    {{2,0,11},{-1,-1,4.4},{-7,-4,3.8},{-7,-11,5},{1,-15,7},{11,-12,6},{20,-6,3},{27,-3,1.6}}}
}

local kinds={}
local ROAR={
  pose{z=-2.4,x=1.4,lean=.4,nod=.35,open=.2,r={-.9,.5,-.8},l={-.9,.5,.8}},
  pose{z=5.4,x=1.8,rise=6.6,lean=-.26,nod=-.42,jaw=1,open=1,r={.7,.94,-2.2,.3},l={.6,.94,2.2,.3},R={1.62,-.3},L={.2,.5}}}
local FLINCH=pose{x=-3.4,y=-1.4,z=2.6,rise=5.8,lean=-.72,turn=.45,side=.2,nod=.4,cock=.25,jaw=.8,open=.8,r={-.3,.75,-2.2,.4},l={.9,.7,.6,.6},spin=-.16}
local COILED=pose{x=1,z=-4.6,rise=3.6,lean=.34,nod=-.28,open=.12,spin=.5,long=1}
local KNEEL=pose{x=3.4,z=-4,rise=4,lean=.6,nod=.42,open=.22}
local BOW=pose{x=3.4,z=-1.6,lean=.46,nod=.36,open=.3}
local LOOK,LOOK2=pose{gaze=.9,turn=.28,yaw=.1},pose{gaze=-.9,turn=-.28,yaw=-.1}
local TASTE=pose{x=4.4,z=-1,lean=.34,nod=-.26,open=.3}
local RISE,STRIKE=pose{x=0,z=9,rise=8.2,lean=-.34,nod=-.1,open=1,jaw=.5},pose{x=12,z=-3.2,rise=7,lean=.86,nod=-.4,open=.9,jaw=1,long=1.14}

kinds.spear={
  rest=pose{r={-1.3,.74,-2.1},R={1.5,.05},l={-.9,.62,1.3},L={.1,.25}},
  run=pose{lean=.2,r={-1.3,.62,-1.35},R={.55,.1},l={-.5,.62,1.15},L={0,.1}},
  rush=pose{lean=.74,nod=-.42,open=.3,r={-1.75,.5,-1.45},R={.04,.06},l={-.15,.6,.95,.1},L={0,.1}},
  guard=pose{z=-1,lean=.16,turn=-.25,open=.7,r={-1.55,.6,-1.35},R={.12,.2},l={-.08,.62,1,.1},L={0,.15}},
  blows={both{
    {x=.4,z=.6,turn=-.62,lean=-.02,r={-2.5,.6,-1.5,.2},R={.06,.42},l={-.05,.7,.9},L={0,.3},open=.8},
    {x=8.6,z=-1.6,turn=.42,lean=.44,nod=-.2,r={-.03,1,-.6},R={-.06,-.16},l={-1.6,.7,1.5},L={0,.4},open=.9},
    {x=6.6,z=-1.2,turn=.3,lean=.36,nod=-.15,r={-.14,.86,-.7},R={-.1,-.1},l={-1.4,.7,1.5},L={0,.4}}},
  both{
    {x=1,z=2.4,turn=-.4,lean=-.16,r={2,.92,-1.1,.7},R={-.12,.12},l={.1,.72,.9},L={0,.2},open=.8},
    {x=8,z=-1.6,turn=.36,lean=.5,nod=-.25,r={.1,.98,-.6,.3},R={-.55,-.06},l={-1.6,.7,1.6},L={0,.4},open=.9},
    {x=6.4,z=-1.4,turn=.3,lean=.44,nod=-.2,r={-.3,.9,-.6},R={-.6,0},l={-1.4,.7,1.5},L={0,.4}}}},
  heavy=both{{r={2.05,.95,-.7,.8},R={-.5,.02},l={.3,.8,1.1,.3}},{r={-.2,.99,-.4},R={-.95,.02},l={-1.7,.75,1.8}},{r={-.4,.95,-.4},R={-1,.02},l={-1.7,.75,1.8}}},
  sweep=both{{r={-1.9,.7,-1.6},R={.5,-.4},l={-.2,.75,.6,.2},L={0,.5}},{r={.2,.9,-1.9,.3},R={.9,-.7},l={-.6,.8,1.9},L={0,.6}},{r={-.2,.85,-1.9},R={.7,-.6},l={-.8,.8,1.8},L={0,.5}}},
  cast=both{{r={1.2,.95,-1.2,.5},R={1.5,0},l={.6,.8,.9,.4},orb=0},{r={-.1,.97,-.8},R={.1,0},l={-.2,.9,.9}},{r={-.4,.85,-1},R={.4,0},l={-.5,.8,1}}},
  -- The shield stays below the head.
  raise=pose{l={.12,.92,2.5,.1},L={.1,.75}},
  salute=pose{r={-1.4,.8,-2.1},R={1.55,0},l={-.35,.42,-.25,.35},L={0,-.6}},
  kneel=pose{r={-1.75,.76,-2.2},R={1.5,.02},l={-.35,.42,-.25,.3},L={0,-.6}},
  coil=pose{r={-1.9,.55,-1.3},R={.1,.12},l={-.02,.62,.35,.1},L={0,0}},
  -- The spear goes to the side, so it does not hide the head.
  spit=both{{r={-1.25,.66,-1.9},R={1.35,-.35},l={-.4,.7,1.5},L={0,.3}},{r={-1.5,.8,-2.1},R={1.1,-.5},l={-1.3,.8,1.8},L={0,.5}},{r={-1.3,.72,-1.8},R={1.3,-.3},l={-1.1,.7,1.6},L={0,.4}}},
  heal=both{{r={-.9,.62,-1.3},R={1.45,0},l={-1,.7,.6}},{r={1.1,.95,-1.3,.5},R={1.55,0},l={1,.9,1.4,.4}},{r={0,.8,-1.4},R={1.5,0},l={-.2,.8,1.3}}}
}
kinds.seer={
  rest=pose{lean=.12,nod=.02,r={-1.35,.76,-2.1},R={1.5,.02},l={-.75,.55,1}},
  run=pose{lean=.26,r={-1.35,.76,-2.05},R={1.8,-.16},l={-1.1,.6,1.1}},
  rush=pose{lean=.72,nod=-.4,open=.3,r={-2,.62,-1.8},R={2.72,-.2},l={-.3,.8,1.1}},
  guard=pose{lean=.06,turn=-.15,open=.62,r={-1,.76,-2.05,.1},R={1.4,-.1},l={.05,.7,1,.3}},
  blows={both{
    {x=.8,z=1.4,turn=-.5,lean=-.12,r={2,.9,-1.1,.7},R={2.3,-.1},l={.1,.7,.9,.3},open=.8},
    {x=7.4,z=-1.2,turn=.36,lean=.46,nod=-.2,r={-.24,.98,-.4},R={-.2,.06},l={-1.6,.7,1.5},open=.9},
    {x=5.6,z=-1.2,turn=.5,lean=.4,nod=-.1,r={-.8,.92,.1},R={-.55,.3},l={-1.6,.7,1.5}}}},
  heavy=both{{r={1.95,.95,-.6,.8},R={2.2,0},l={1.8,.9,.6,.7},orb=0},{r={-.25,.98,-.3},R={-.5,0},l={-1.2,.85,1.7}},{r={-.5,.95,-.3},R={-.55,0},l={-1.2,.85,1.7}}},
  sweep=both{{r={-1.2,.7,-1.6},R={1.3,-.3},l={-.2,.75,.4,.2}},{r={.6,.95,-1.7,.4},R={1.2,-.5},l={-.4,.85,1.9}},{r={0,.85,-1.7},R={1.1,-.3},l={-.8,.8,1.8}}},
  cast=both{{r={1.35,.98,-1.15,.5},R={1.5,0},l={.7,.85,.9,.5}},{r={-.02,.99,-.7,.2},R={.35,0},l={-.05,.95,.8,.3}},{r={-.3,.88,-.9},R={.7,0},l={-.4,.85,1}}},
  salute=pose{r={-1.4,.8,-2.1},R={1.5,0},l={-.3,.36,-.2,.35}},
  kneel=pose{r={-1.75,.76,-2.2},R={1.5,.02},l={-.6,.6,.3,.2}},
  spit=both{{r={-1,.76,-2.1},R={1.45,-.1},l={-.4,.7,1.4}},{r={-1.55,.8,-2.2},R={1.25,-.2},l={-1.3,.8,1.8}},{r={-1.45,.78,-2.1},R={1.35,-.1},l={-1.1,.7,1.6}}},
  coil=pose{r={-.9,.6,-2},R={1.6,-.2},l={-.4,.45,-.1,.2}},
  heal=both{{r={-.9,.62,-1.3},R={1.45,0},l={-1,.7,.6}},{r={1.2,.97,-1.2,.5},R={1.55,0},l={1.1,.95,1.3,.5}},{r={-.1,.8,-1.3},R={1.5,0},l={-.3,.8,1.2}}}
}
kinds.mother={
  rest=pose{lean=-.04,nod=.06,open=.6,r={-.85,.62,-1.45},l={-.85,.62,1.45}},
  run=pose{lean=.14,open=.4,r={-1.35,.72,-1.6},l={-1.35,.72,1.6}},
  rush=pose{lean=.64,nod=-.36,open=.34,r={-2.35,.86,-2},l={-2.35,.86,2}},
  guard=pose{lean=.02,open=1,r={.05,.72,-1.5,.35},l={.05,.72,1.5,.35}},
  -- One claw after the other cuts down across the front. The arm rises beside the hood, so it stays in view.
  blows={both{
    {x=.4,z=2.4,turn=-.7,lean=-.16,side=-.08,r={1.15,.98,-2.7,.6},l={-.3,.75,1.5,.2},open=1,jaw=.5},
    {x=10,z=-1.8,turn=.55,lean=.56,nod=-.3,r={-.12,1,-.1,.2},l={-1.7,.8,1.9},open=1,jaw=.9},
    {x=7.6,z=-1.6,turn=.85,lean=.44,r={-.75,.95,1},l={-1.7,.8,1.9},open=.9}},
  both{
    {x=.4,z=2.4,turn=.7,lean=-.16,side=.08,l={1.15,.98,2.7,.6},r={-.3,.75,-1.5,.2},open=1,jaw=.5},
    {x=10,z=-1.8,turn=-.55,lean=.56,nod=-.3,l={-.12,1,.1,.2},r={-1.7,.8,-1.9},open=1,jaw=.9},
    {x=7.6,z=-1.6,turn=-.85,lean=.44,l={-.75,.95,-1},r={-1.7,.8,-1.9},open=.9}}},
  heavy=both{{r={1.7,.97,-1.4,.6},l={1.7,.97,1.4,.6}},{r={-.3,.98,-.6,.2},l={-.3,.98,.6,.2}},{r={-.6,.95,-.5},l={-.6,.95,.5}}},
  sweep=both{{r={-.4,.8,-1.2,.2},l={-.2,.75,.2,.2}},{r={.3,.95,-1.9,.3},l={-.2,.9,1.9,.2}},{r={-.2,.85,-1.8},l={-.5,.85,1.9}}},
  cast=both{{r={.9,.8,-.6,.6},l={.9,.8,.6,.6},orb=1},{r={.05,.98,-.5,.3},l={.05,.98,.5,.3},orb=0},{r={-.2,.88,-.8},l={-.2,.88,.8}}},
  salute=pose{lean=.12,nod=.16,r={-.35,.85,-1.7,.1},l={-.35,.4,.1,.3}},
  kneel=pose{r={-.35,.4,.1,.3},l={-.35,.4,-.1,.3}},
  coil=pose{r={-.35,.42,.25,.25},l={-.35,.42,-.25,.25}},
  heal=both{{r={-1.1,.7,-.6},l={-1.1,.7,.6}},{r={1.15,.97,-1.5,.4},l={1.15,.97,1.5,.4}},{r={.1,.85,-1.7,.2},l={.1,.85,1.7,.2}}}
}

-- The movements. w is the weight of the movement and u its progress.
local moves={}
function moves.flinch(q,w,u) to(q,FLINCH,w*hump(0,.16,.42,1,u)) end
function moves.roar(q,w,u)
  local b=hump(.14,.28,.8,1,u)*w
  to(q,ROAR[1],hump(0,.12,.15,.3,u)*w) to(q,ROAR[2],b)
  q.side,q.gaze,q.y=q.side+.05*sin(u*TAU*6)*b,q.gaze+.16*sin(u*TAU*3)*b,q.y+.5*sin(u*TAU*6)*b
end
function moves.heavy(q,w,u,p,kind)
  local a,h,f=stroke(p,u)
  -- She sways high on the coil until the blow.
  to(q,RISE,(h+f<1 and min(1,a/(1-h-f)) or 0)*w) to(q,STRIKE,min(1,h+f)*w)
  three(q,kind.heavy,a*w,h*w,f*w)
  q.cut=cut(h,f)*w
  q.y,q.side=q.y+1.4*sin(u*TAU*3)*a*w,q.side+.05*sin(u*TAU*3)*a*w
end
local function tail(q,w,u,p)
  local a,h,f=stroke(p,u)
  q.ta,q.tb,q.tc=a*w,h*w,f*w
  return a*w,h*w,f*w
end
local SWEEP=both{{x=1,z=-1.6,lean=.1,turn=.75,yaw=.3,gaze=-.2,open=.7},{x=.4,z=.6,lean=-.2,turn=-.35,yaw=-.2,side=.16,open=1,jaw=.6},{x=.8,z=.2,lean=-.08,turn=-.7,yaw=-.35,side=.1,open=.9}}
local LASH=both{{x=0,z=-.6,lean=-.14,turn=-.5,open=.8,nod=.05},{x=1.6,z=-1.8,lean=.34,turn=.4,side=-.12,open=1,jaw=.7},{x=1.6,z=-1.4,lean=.24,turn=.3,side=-.06,open=.8}}
function moves.sweep(q,w,u,p,kind)
  local a,h,f=tail(q,w,u,p)
  three(q,SWEEP,a,h,f) three(q,kind.sweep,a,h,f)
end
function moves.lash(q,w,u,p,kind)
  local a,h,f=tail(q,w,u,p)
  three(q,LASH,a,h,f) three(q,kind.sweep,a*.6,h*.6,f*.6)
  q.ta=q.ta*(1+.06*sin(u*TAU*8))
end
local CAST=both{{x=1.6,z=2.6,rise=5.6,lean=-.16,nod=-.14,open=.9},{x=5.6,z=-1,lean=.32,nod=-.12,open=1,jaw=.5},{x=4.4,z=-.6,lean=.2,open=.8}}
function moves.cast(q,w,u,p,kind)
  local a,h,f=stroke(p,u)
  three(q,CAST,a*w,h*w,f*w) three(q,kind.cast,a*w,h*w,f*w)
  local t=u*TAU*3
  q.ly,q.la,q.shine=q.ly+.16*sin(t)*a*w,q.la+.12*cos(t)*a*w,a*w
end
local CALL=pose{x=2,z=3.6,rise=6,lean=-.18,nod=-.36,jaw=.7,open=1,r={1.2,.98,-1.7,.4},l={1.2,.98,1.7,.4},R={1.45,-.2},L={.4,.4}}
function moves.raise(q,w,u,p,kind)
  local b=hump(.16,.36,.82,1,u)*w
  to(q,ROAR[1],hump(0,.14,.18,.34,u)*w) to(q,CALL,b)
  if kind.raise then to(q,kind.raise,b) end
  local t=sin(u*TAU*4)
  q.ra,q.la,q.side,q.y=q.ra+.1*t*b,q.la-.1*t*b,q.side+.06*t*b,q.y+.8*t*b
  q.shine=b
end
local SPIT=both{{x=.6,z=2.4,rise=5.6,lean=-.34,nod=-.3,open=.95},{x=6.4,z=0,lean=.42,nod=-.42,jaw=1,open=1},{x=4.8,z=-.4,lean=.3,nod=-.2,jaw=.6,open=.9}}
function moves.spit(q,w,u,p,kind)
  local a,h,f=stroke(p,u)
  three(q,SPIT,a*w,h*w,f*w)
  if kind.spit then three(q,kind.spit,a*w,h*w,f*w) end
  q.spit=min(1,h+ease(0,.7,f))*w
end
function moves.coil(q,w,u,p,kind) local a=ease(0,1,w) to(q,COILED,a) to(q,kind.coil,a) end
function moves.kneel(q,w,u,p,kind) local a=ease(0,1,w) to(q,KNEEL,a) to(q,kind.kneel,a) end
function moves.salute(q,w,u,p,kind)
  local a,b=hump(0,.2,.72,1,u)*w,hump(.3,.52,.68,.92,u)*w
  to(q,kind.salute,a) to(q,BOW,b)
end
local HEAL=both{{x=3,z=-1.6,lean=.4,nod=.3,open=.5},{x=2.4,z=3,rise=5.8,lean=-.12,nod=-.25,open=1},{x=2.6,z=1,lean=0,open=.8}}
function moves.heal(q,w,u,p,kind)
  -- The hands gather the light at the ground and lift it. It climbs around the body in a spiral.
  local a,b,c=hump(0,.2,.24,.46,u)*w,hump(.24,.5,.64,.84,u)*w,hump(.64,.84,.86,1,u)*w
  three(q,HEAL,a,b,c) three(q,kind.heal,a,b,c)
  q.heal,q.shine=hump(.1,.3,.8,1,u)*w,max(a,b)
end
function moves.look(q,w,u) to(q,LOOK,hump(.04,.18,.38,.52,u)*w) to(q,LOOK2,hump(.5,.64,.82,.96,u)*w) end
function moves.taste(q,w,u)
  local a=hump(0,.2,.8,1,u)*w
  to(q,TASTE,a)
  q.gaze,q.turn=q.gaze+.4*sin(u*TAU*1.5)*a,q.turn+.14*sin(u*TAU*1.5-.4)*a
  q.lick=max(0,min(1,sin(u*TAU*4)*4-1))*a
end

-- The death: the hit, and the trunk on the ground.
local DIE=pose{x=0,z=5,rise=6.4,lean=-.5,nod=-.3,cock=.2,jaw=1,open=1,r={1,.9,-2,.4},l={1.2,.9,1.8,.4},R={1.8,-.5}}
local DEAD=pose{x=7,lean=1.5,turn=.3,nod=.1,gaze=.6,cock=.3,jaw=.6,open=.55,r={-.05,.95,-2},l={-.1,.8,2.3},R={-.02,-.6},L={-1.2,.6},orb=0,spit=0,heal=0}

-- Places ----------------------------------------------------------------------------
local X,Y,H={},{},{}
-- Find the places of the links. a is the phase of the wave, and turn bends the tail away from the turn of the head.
local function course(m,q,a,slow,pace,turn,shape,fall)
  local N,thick=m.n,m.thick
  local wx,wy,wz,rise,coil=q.x,q.y,m.z+q.z,q.rise,q.coil
  local L,e,way,g,last=STEP*q.long,turn*m.bend,0,0,wz
  local cx=wx-COIL
  for i=0,N do
    local r,v=thick[i],i/rise
    -- The inner end of the coil lies on the outer one.
    local ground=r+max(0,3.4*(1-g/TAU))*coil
    local z=v<1 and ground+(wz-ground)*(1-v)^1.7 or ground
    if i>0 then
      local dz=last-z
      local h=sqrt(max(.1,L*L-dz*dz))
      way,g=way+h,g+h/(COIL+OUT*g/TAU)
    end
    last=z
    local x=wx-way
    local y=wy*max(0,1-v)+q.amp*3.9*min(1,way/8)*sin(a+x*TAU/WAVE)
    if coil>0 then
      local R=COIL+OUT*g/TAU
      local b=g+q.spin*min(1,way/8)
      x,y=x+(cx+R*cos(b)-x)*coil,y+(wy*max(0,1-v)+R*sin(b)-y)*coil
      -- The tip of the tail lifts itself and falls again.
      if i>N-5 then z=z+(i-N+5)*.42*(1+sin(slow*.5+i*.3))*coil end
    end
    if e~=0 then
      local b=e*min(1,way/11)
      local c,s=cos(b),sin(b)
      x,y=wx+(x-wx)*c-(y-wy)*s,wy+(x-wx)*s+(y-wy)*c
    end
    X[i],Y[i],H[i]=x,y,z
  end
  if shape then
    -- The tail goes to the shape of its movement, and the links at the waist stay with the trunk.
    local A,B,C,ta,tb,tc=shape[1],shape[2],shape[3],q.ta,q.tb,q.tc
    local sum=ta+tb+tc
    if sum>0 then
      for i=1,N do
        local k=ease(1,6,i)
        local u,v,w=A[i],B[i],C[i]
        local f=1-min(1,sum)*k
        X[i]=X[i]*f+(u[1]*ta+v[1]*tb+w[1]*tc)*k
        Y[i]=Y[i]*f+(u[2]*ta+v[2]*tb+w[2]*tc)*k
        H[i]=max(thick[i],H[i]*f+(u[3]*ta+v[3]*tb+w[3]*tc)*k)
      end
    end
  end
  if fall>0 then
    -- The body becomes limp from the waist to the tail. It lies in loose bends, and the tail still beats for a moment.
    for i=0,N do
      local t=ease(.24+.4*i/N,.5+.42*i/N,fall)
      local beat=(1-t)*ease(.2,.4,fall)
      local x,y=7-i*2.1+1.5*sin(i*.7),5.4*sin(i*.52+.4)*min(1,i/5)
      X[i],Y[i],H[i]=X[i]+(x-X[i])*t,Y[i]+(y-Y[i])*t,H[i]+(thick[i]*.92-H[i])*t+beat*3.4*max(0,i/N-.35)*(1+sin(fall*34+i*.5))
    end
  end
end
-- The soft parts and the tools of each kind.
local soft={}
function soft.spear() end
function soft.seer(m,q,slow,a,pace,drop,cx,cy,cz)
  -- The mantle hangs from the shoulders in two rows. Its hem swings behind the body.
  local yaw=q.yaw+q.turn
  local flow=pace*.8+.5*max(0,q.x-3)*.12
  for row=1,2 do
    local down,wide=(row==1 and 5 or 10.4)*(1-.7*drop),row==1 and 1.12 or 1.3
    for i=0,FOLDS do
      local g=(i/FOLDS-.5)*4.9
      local wave=.3*sin(slow+i*1.3-row)+.7*pace*sin(2*a+i*1.1-row*1.4)
      local x,y=-cos(g)*3.5*wide*(1+.08*(i%2)),sin(g)*4.9*wide*(1+.08*(i%2))
      local b,c,s=yaw*(1-.25*row),0,0
      c,s=cos(b),sin(b)
      -- The front edges stay open, and the back flows out behind.
      local out=row*(1.6*flow)*max(0,cos(g))+wave*row*.4
      x=x-out
      spot(VEIL+(row-1)*(FOLDS+1)+i,ROOT,cx+x*c-y*s-row*.5*sin(q.lean),cy+x*s+y*c,max(.8,cz+.4-down+out*.35-(i%2)*.5*row))
    end
  end
end
function soft.mother(m,q,slow,a,pace,drop)
  -- The veil hangs from the arms and swings after them.
  for i=0,1 do
    local d=1-2*i
    local x,y,z=F.at(FORE+i,1,0,0) local u,v,w=F.at(HAND+i,0,0,0)
    local wave=.7*sin(slow+i*2)+1.2*pace*sin(2*a+i*2)
    spot(VEIL+i,ROOT,x-1.4-2.4*pace,y+d*.6+wave*.4,max(.8,z-(6.4+.3*wave)*(1-.7*drop)))
    spot(VEIL+2+i,ROOT,u-2.2-3*pace,v+d*.8+wave*.7,max(.8,w-(8.6+.5*wave)*(1-.7*drop)))
  end
end
-- The pose of the present picture, the pose before its blow, and a pose of the past.
local q,was,old={},{},{}
-- Blend a pose with the movement and with the normal blow. Each blow takes the next form.
local function fight(q,p,m)
  local act,k,kind=p.act,p.k or 0,m.kinds
  if act then moves[act](q,k,p.u or 0,p,kind,m) end
  local j=1-(act and k or 0)
  local w,h,f=p.wind*j,p.hit*j,p.follow*j
  if w+h+f>0 then
    local n=(p.blows or 1)%#kind.blows+1
    three(q,kind.blows[n],w,h,f)
    q.cut=max(q.cut,cut(h,f)*j)
    if kind==kinds.mother and j==1 then q.hand=n end
  end
end
-- The waist of a living one is link 0 of the body.
local function trunk(m,q) F.place(m,q,q.x,q.y,m.z+q.z,q.yaw) end

-- The colours and the measures of a look:
--   kind    spear, seer or mother     k     the size          tall    the height of the waist above the ground
--   c band back belly                 the scales, every third link, the marks on the back, and the belly
--   links plates marks gap            the links of the body, the belly plates, the last link with a mark, and the way to the next mark
--   hood hoodSize eye                 the marks of the hood, its size, and the eyes
M.coilfolk={build=function(s,o)
  local m=s.m
  local c,band,belly=o.c,o.band or o.c,o.belly
  local N=o.links or 22
  local thick=girth(N)
  m.n,m.thick,m.tails=N,thick,{}
  for name,q in pairs(tails) do m.tails[name]={curve(N,q[1]),curve(N,q[2]),curve(N,q[3])} end
  local px=max(1,floor((o.k or 1)+.3))
  m.size,m.kind,m.kinds,m.z=o.k or 1,o.kind,kinds[o.kind],o.tall or 11
  m.T,m.sy,m.arm,m.neck,m.ahead=o.torso or 11.2,o.shoulder or 4.7,o.arm or 6.4,o.neck or 5,.7
  m.anger,m.falls,m.held,m.idle=true,1.3,.5,{{'taste',2.4},{'look',2.8}}
  m.stride,m.bend,m.mouth={WAVE,WAVE,28,58,5},1.6,{HEAD,5,0,-.6}
  m.seat={LINK+6,0,0,-3}
  s.fine=m.size>1.2 or nil
  -- The body.
  for i=0,N-1 do bond(s,LINK+i,0,0,0,LINK+i+1,0,0,0,thick[i],thick[i+1],i%3==2 and band or c) end
  -- The belly shows where the body rises.
  for i=0,(o.plates or 6)-1 do local a,b=thick[i],thick[i+1] bond(s,LINK+i,0,0,a*.42,LINK+i+1,0,0,b*.42,a*.8,b*.8,i%2==0 and belly or o.belly2 or belly) end
  if o.back then for i=5,o.marks or 17,o.gap or 2 do s.node=LINK+i local r=thick[i] egg(s,0,0,-r*.52,1.5,r*.62,r*.6,o.back) end end
  -- The trunk.
  s.node=HIP
  egg(s,0,0,.6,2.9,3.2,2.2,o.belt or c)
  bond(s,HIP,0,0,1.4,CHEST,0,0,-2.2,2.5,3.2,c) bond(s,HIP,1.2,0,1.6,CHEST,1.3,0,-2,1.8,2.3,belly)
  s.node=CHEST
  egg(s,0,0,-1.8,3.2,4.5,3.5,o.chest or c)
  bond(s,CHEST,0,0,.6,HEAD,-.6,0,-1.2,1.7,1.7,c)
  for i=0,1 do
    bond(s,ARM+i,0,0,0,FORE+i,0,0,0,1.6,1.3,o.sleeve or c)
    bond(s,FORE+i,0,0,0,HAND+i,0,0,0,1.35,1.05,o.bracer or c)
    s.node=HAND+i ball(s,.2,0,0,1.3,o.hand or c)
  end
  -- The hood of a cobra stands behind the head.
  local h=o.hoodSize or 1
  s.node=HOOD
  egg(s,-.9,0,-1.4,1.1,5.6*h,6.2*h,c) egg(s,-.3,0,-1.2,.95,4.5*h,5.1*h,belly)
  for d=-1,1,2 do egg(s,o.kind=='mother' and -2.1 or -1.7,d*2.6*h,-.4,.7,1.5*h,1.8*h,o.mark or o.hood) end
  -- The head.
  s.node=HEAD
  egg(s,.5,0,.5,3,2.5,2.1,c) egg(s,3.1,0,-.1,2.3,1.75,1.35,c)
  for d=-1,1,2 do limb(s,-.4,d*1.7,1.9,2.9,d*1.45,1.5,.8,.45,o.brow or band) end
  s.node=EYES for d=-1,1,2 do dot(s,2.6,d*1.9,1,o.eye or 0xffd34a,1.8,px+1,px+1) end
  s.node=JAW
  egg(s,2,0,-1,2.9,1.55,.8,belly)
  s.node=TONGUE
  limb(s,0,0,0,3.4,0,0,.36,.3,0xe8455a) for d=-1,1,2 do limb(s,3.4,0,0,5,d*.9,.2,.3,.15,0xe8455a) end
  if o.kind=='spear' then m.long,m.butt,m.shield=25,13,true elseif o.kind=='seer' then m.long,m.butt=22,14 end
  build[o.kind](s,o)
  s.node=ORB ball(s,0,0,0,2.2,o.glow or 0x8affa0,true)
  s.node=VENOM
  -- Three streams of poison end in heavy drops.
  for i=-1,1 do limb(s,1,0,0,18-i*i*4,i*4.4,-2.6-i*i*1.2,.5,1.5,o.poison or 0xa8f04a,true) end
  for i=0,MOTES-1 do s.node=MOTE+i ball(s,0,0,0,1.5-i%2*.4,i%2==0 and (o.glow or 0x8affa0) or white,true) end
end,move=function(s,p)
  local m=s.m
  local N=m.n
  local act,u=p.act,p.u or 0
  local fall,pace,turn=p.fall,p.pace,p.turn or 0
  local kind=m.kinds
  local a,slow=TAU*p.step,TAU*p.time
  local live=1-min(1,fall*5)
  local still=(1-pace)*live
  for i=1,count do local n=names[i] q[n]=normal[n] end
  q.lick,q.shine=0,0
  to(q,kind.rest,1)
  to(q,kind.guard,(p.anger or 0)*(1-.4*pace))
  -- In a fast glide the trunk lies low ahead of the body, and the hood closes.
  local rush=pace*min(1,p.run or 0)
  to(q,kind.run,(pace-rush)*(1-.6*(p.anger or 0)))
  to(q,kind.rush,rush)
  -- In a glide the body becomes long behind the waist, which follows the wave a little. The trunk stays calm above it.
  local wave=sin(a+7*TAU/WAVE)
  q.coil,q.x,q.long,q.amp=1-pace,q.x+4.6*pace+1.4*rush,q.long-.06*pace+.1*rush,1-.24*rush
  q.z=q.z-2.6*rush
  q.y,q.yaw,q.turn,q.side=q.y+1.1*wave*pace,q.yaw+.1*cos(a+.6)*pace,q.turn-.1*cos(a+.6)*pace-.2*turn,q.side+.05*sin(a+1)*pace
  q.z,q.lean,q.gaze=q.z+.35*sin(slow)*still+.3*sin(2*a)*pace,q.lean+.02*sin(slow-.5)*still,q.gaze-.4*turn
  q.y,q.side,q.spin=q.y+.5*sin(slow*.5)*still,q.side+.025*sin(slow*.5-.6)*still,q.spin+.05*sin(slow*.5-1)*still
  q.ra,q.la=q.ra+.035*sin(slow+.3)*still,q.la-.035*sin(slow+.8)*still
  for i=1,count do local n=names[i] was[n]=q[n] end
  fight(q,p,m)
  q.cut=q.cut*live
  F.trail(m,q,p,names,was,old,fight,trunk)
  local drop=0
  if fall>0 then
    drop=ease(.18,.5,fall)
    to(q,DIE,hump(0,.14,.2,.46,fall)) to(q,DEAD,drop)
    q.z=q.z+(3-m.z-q.z)*drop
    q.y=q.y*(1-drop)
  end
  course(m,q,a,slow,pace*live,turn,act and m.tails[act],fall)
  for i=0,N do
    -- Each link points to the next one, and its z axis to the belly.
    local j=min(i,N-1)
    aim(LINK+i,ROOT,X[i],Y[i],H[i],X[j+1]-X[j],Y[j+1]-Y[j],H[j+1]-H[j])
  end
  local cx,cy,cz=F.place(m,q,X[0],Y[0],H[0],q.yaw)
  -- The hood stands on the neck and opens to the sides.
  local open=q.open
  -- It follows the neck and not the head. So it does not hang below the chin when the trunk bends forward, and it stays upright
  -- when the head looks up.
  local bow=(.62*max(0,q.lean-.1)-.45*min(0,q.nod))*(1-drop)
  -- The hood of a dead one lies flat over the neck.
  joint(HOOD,HEAD,-.6-1.4*drop-1.9*bow,0,-.4+.8*drop+.3*bow,-.4*q.gaze*(1-drop),-.25-.35*q.nod+(m.kind=='mother' and .2 or .85)*drop+bow,0) stretch(HOOD,1,.4+.72*open,.74+.32*open-.2*drop)
  spot(EYES,HEAD,0,0,0) Z[EYES]=fall<.5 and 1 or 0
  local lick=max(q.lick,(1-min(1,q.jaw*3))*max(0,min(1,sin(slow+.6)*6-4.6)))*live+drop
  joint(TONGUE,HEAD,3.6+2*lick,0,-.7,0,.2+.25*sin(slow*4+u*40),0)
  Z[TONGUE]=lick>.05 and 1 or 0
  soft[m.kind](m,q,slow,a,pace,drop,cx,cy,cz)
  -- The stone of the staff breathes, and it grows bright in a spell.
  if m.kind=='seer' then spot(STONE,RIGHT,20.4,0,0) Z[STONE]=(1+.12*sin(slow)+.8*q.shine)*(1-.5*drop) end
  Z[VENOM]=q.spit>.05 and 1 or 0
  if q.spit>.05 then joint(VENOM,HEAD,4.4,0,-1,0,.15,0) stretch(VENOM,q.spit,.4+.6*q.spit,q.spit) end
  for i=0,MOTES-1 do
    if q.heal<=.03 then Z[MOTE+i]=0
    else
      local v=(u*2.2+i/MOTES)%1
      local g=v*9+i*TAU/MOTES
      local R=11-3*v
      spot(MOTE+i,ROOT,1+cos(g)*R,sin(g)*R,1.5+v*31)
      Z[MOTE+i]=q.heal*min(1,v*8,(1-v)*5)
    end
  end
end,acts={'flinch','roar','heavy','sweep','lash','cast','raise','spit','coil','kneel','salute','heal','look','taste'}}
end
