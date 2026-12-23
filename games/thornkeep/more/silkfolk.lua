-- The spider people: the trunk of a person rises from the front of a spider body. High bodies, many legs and hard edges.
-- twofolk.lua loads this file once. F is folk.lua, which places the trunk, the arms and the weapons.
return function(M,kit,F)
local Rig,ROOT,TAU,bend=kit.Rig,kit.ROOT,kit.TAU,kit.bend
local limb,ball,egg,tri,quad,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond
local joint,spot,stretch,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.Z
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
local ease,hump,stroke,to,three,pose,mirror,cut=F.ease,F.hump,F.stroke,F.to,F.three,F.pose,F.mirror,F.cut
local HIP,CHEST,HEAD,ARM,FORE,HAND,RIGHT,LEFT,NOCK,WIRE,ORB=F.HIP,F.CHEST,F.HEAD,F.ARM,F.FORE,F.HAND,F.RIGHT,F.LEFT,F.NOCK,F.WIRE,F.ORB
local ink,bone,white=0x1a1026,0xf1e6c8,0xf4f6ff

-- Nodes. BODY is the front body with the legs, and REAR is the large rear body on the waist of the spider.
-- LEG is the knee, TOE the ankle and FOOT the point of a leg: the four left ones from the front, then the four right ones.
local BODY,REAR,LEG,TOE,FOOT=24,25,32,40,48
-- HAIR is the soft part. EYES go out in the death. SILK is a throw of silk, BUNDLE a load in both arms, and THREAD the work of the hands.
local HAIR,EYES,SILK,BUNDLE,THREAD=56,62,70,71,72

-- For each pair of legs from the front: the hip on the body, the point of the foot and the length of the leg.
local legs={{3.4,2.4,-.2,13.2,11.6,1.06},{1.3,2.9,-.1,4.8,15.6,1},{-1.2,2.9,-.1,-5.8,15,.98},{-3.2,2.3,-.2,-13.8,10.8,1.08}}
-- The point of the foot of each pair in a jump, on the axes of the front body.
local jump={{15,7,1},{8,13,2},{-9,12.5,0},{-17,7,-2.5}}

-- Shapes --------------------------------------------------------------------------
-- The rear body is an egg with the measures g={x,z,rx,ry,rz}. on() returns a point on its skin: u runs from the back to the front,
-- and a is the angle to the left of the top. f moves the point off the skin.
local function on(g,u,a,f)
  local q=sqrt(max(0,1-u*u))*(f or 1)
  return g[1]+g[3]*u*(f or 1),g[4]*q*sin(a),g[2]+g[5]*q*cos(a)
end
local function skin(g,u,a) return {on(g,u,a,1.01)} end

local build={}
-- A worker: small and bent, in a hood of raw silk, with bundles of silk on her back and a hook to cut threads.
function build.drone(s,o,g)
  local silk,cord=o.silk,o.cord
  s.node=CHEST
  egg(s,-.5,0,-1.6,3.5,4.7,3.6,o.cloth)
  -- The shawl.
  egg(s,-.7,0,.5,3.7,4.9,2.1,silk)
  for d=-1,1,2 do limb(s,1.8,d*2.9,.2,3.1,d*.9,-4.4,1.3,.8,silk) end
  s.node=HEAD
  egg(s,.7,0,-.3,2.5,2.25,2.7,o.skin)
  egg(s,-.9,0,.6,2.9,2.9,3.2,silk) limb(s,-2,0,2.4,-5,0,.6,1.9,.7,silk)
  for d=-1,1,2 do limb(s,2.4,d*1,-1.9,3.1,d*.3,-3.6,.6,.15,o.tip) end
  s.node=EYES
  for d=-1,1,2 do dot(s,2.9,d*1.05,.1,o.eye,1.6,2,2) dot(s,2.5,d*1.2,1.3,o.eye,1.6,1,1) end
  -- The hook.
  s.node=RIGHT
  limb(s,-1.6,0,0,3.4,0,0,.75,.7,o.wood) limb(s,3.2,0,0,6.4,0,1.2,.9,.8,o.steel) limb(s,6.4,0,1.2,6.9,0,4.4,.8,.12,o.steel)
  F.streaks(s,{{RIGHT,7.4,0,3,1,0,0}},0xf4ecd8)
  -- Three bundles on the rear body, and the cords around them.
  s.node=REAR
  for i,q in ipairs{{-4.2,2.7,6.2,3.4,2.4,2.3,.5},{-5.6,-2.6,6.3,3.6,2.5,2.4,-.4},{-8.6,.6,7.4,3,2.6,2.3,0}} do
    egg(s,q[1],q[2],q[3],q[4],q[5],q[6],i==2 and o.silk2 or silk)
    egg(s,q[1]-.4,q[2],q[3],.45,q[5]+.3,q[6]+.3,cord)
  end
end
-- A warrior: slim and pale, with a mask of bone and two long blades.
function build.blade(s,o,g)
  local plate,dark=o.plate,o.dark
  s.node=CHEST
  egg(s,0,0,-1.9,3,4.3,3.5,plate)
  -- A breastplate with a sharp ridge.
  for d=-1,1,2 do tri(s,{1.9,d*3.7,.9},{3.5,0,.5},{3.7,0,-5.4},plate,.7) end
  dot(s,3.5,0,-.6,o.sash,2,3,3)
  for d=-1,1,2 do
    -- A plate with a point covers each shoulder.
    limb(s,.2,d*4,-.9,-1.6,d*8.6,3.2,2.1,.2,plate)
  end
  s.node=HEAD
  egg(s,-.5,0,.3,2.7,2.5,3,dark)
  -- The mask runs from a broad brow to a pointed chin.
  limb(s,1.4,0,1.5,2.3,0,-3,2.35,.7,bone)
  for d=-1,1,2 do
    limb(s,1.6,d*1.3,2.4,-1.4,d*3.7,6.8,.85,.12,bone)
    dot(s,3.4,d*1,.4,ink,1.6,3,2)
  end
  s.node=EYES for d=-1,1,2 do dot(s,3.4,d*1,.2,o.eye,2.6,2,1) end
  -- A long braid.
  bond(s,HEAD,-2.4,0,1,HAIR,0,0,0,1.5,1.3,o.hair) bond(s,HAIR,0,0,0,HAIR+1,0,0,0,1.3,1,o.hair) bond(s,HAIR+1,0,0,0,HAIR+2,0,0,0,1,.15,o.hair)
  for i=0,1 do
    s.node=RIGHT+i
    limb(s,-3,0,0,1.8,0,0,.8,.75,dark) limb(s,1.9,0,-1.3,2.3,0,1.9,.7,.4,o.sash)
    limb(s,2.4,0,0,12.5,0,.3,1.25,1.05,o.steel) limb(s,12.5,0,.3,22,0,2.8,1.05,.12,o.steel)
  end
  F.streaks(s,{{RIGHT,21,0,2.6,7,0,0},{LEFT,21,0,2.6,7,0,0}},0xe2ecff)
  -- Bands and thorns make the rear body a piece of armour.
  s.node=REAR
  for i=0,2 do
    local u=.42-i*.5
    local x=g[1]+g[3]*u
    local q=sqrt(1-u*u)
    egg(s,x,0,g[2]+.15,.7,g[4]*q+.3,g[5]*q+.3,dark)
    tri(s,{x+1.7,0,g[2]+g[5]*q-.4},{x-1.6,0,g[2]+g[5]*q-.6},{x-2.6,0,g[2]+g[5]*q+3.4-i*.5},bone,.8)
  end
end
-- A queen: tall, dark red and black, with a halo of silk threads, a high collar and a bow from horn.
function build.matron(s,o,g)
  local red,dark,silk=o.red,o.dark,o.silk
  s.node=CHEST
  egg(s,0,0,-1.9,3.2,4.4,3.6,red)
  for d=-1,1,2 do tri(s,{1.9,d*3,1.2},{3.2,0,1},{3.6,0,-6.6},dark,.8) end
  dot(s,3.4,0,-.8,o.gold,2.4,3,3)
  -- The collar stands behind the head like an open fan. Its points are high.
  local function edge(i,high)
    local a=i*.47
    local r=high and (i%2==0 and 8.8 or 6.9) or 3
    return {-cos(a)*r*(high and .62 or .8)-.4,sin(a)*r*1.02,high and (i%2==0 and 8.2 or 5.4)-abs(i)*.75 or -.2}
  end
  for i=-4,3 do quad(s,edge(i),edge(i+1),edge(i+1,true),edge(i,true),i%2==0 and red or o.red2) end
  s.node=HEAD
  egg(s,-1,0,.5,3,2.9,3.2,o.hair)
  egg(s,.5,0,-.2,2.4,2.2,2.95,o.skin)
  s.node=EYES for d=-1,1,2 do dot(s,2.75,d*.95,.1,o.eye,1.6,2,2) dot(s,2.5,d*.7,1.4,o.eye,1.6,1,1) dot(s,2.3,d*1.6,1,o.eye,1.6,1,1) end
  s.node=HEAD
  for d=-1,1,2 do limb(s,2,d*.9,-1.9,2.8,d*.25,-3.3,.5,.12,dark) end
  dot(s,2.7,0,-1.5,o.red,1.4,2,1)
  -- The halo is a web: five spokes and two rows of thread.
  local function web(i,r) local a=i*.5 return -1.6-r*.1,sin(a)*r,1+cos(a)*r end
  for i=-2,2 do
    local x,y,z=web(i,11.4-abs(i)*.6)
    local u,v,w=web(i,2.4)
    limb(s,u,v,w,x,y,z,.62,.2,silk)
    if i<2 then for _,r in ipairs{6.2,9.4} do
      local a,b,c=web(i,r) local e,f,h=web(i+1,r)
      limb(s,a,b,c,e,f,h,.36,.36,silk)
    end end
  end
  -- Her hair falls over the back.
  for i=-1,1 do bond(s,HEAD,-2.6,i*1.4,-.4,HAIR+(i+1)*2,0,0,0,1.5,1.3,o.hair) bond(s,HAIR+(i+1)*2,0,0,0,HAIR+(i+1)*2+1,0,0,0,1.3,.2,o.hair) end
  -- Two horns make the bow.
  s.node=LEFT
  limb(s,0,0,-1.8,0,0,1.8,1.1,1.1,o.red)
  for d=-1,1,2 do
    limb(s,0,0,d*1.6,2.2,0,d*6,1.15,1.05,o.horn) limb(s,2.2,0,d*6,1.6,0,d*10,1.05,.8,o.horn) limb(s,1.6,0,d*10,-1.4,0,d*12.6,.8,.15,bone)
    bond(s,LEFT,-1,0,d*12,WIRE,0,0,0,.28,.28,silk)
  end
  -- The arrow goes from the string over the hand to its point.
  bond(s,NOCK,0,0,0,LEFT,6,0,0,.42,.42,bone) bond(s,NOCK,0,0,0,LEFT,8.6,0,0,.1,.7,silk,true)
  -- The mark of her house: three pale diamonds between red thorns.
  s.node=REAR
  for i=0,2 do
    local u,r,w=.5-i*.5,.25-i*.03,.4+i*.06
    tri(s,skin(g,u+r,0),skin(g,u,w),skin(g,u,-w),o.mark,2) tri(s,skin(g,u-r,0),skin(g,u,w),skin(g,u,-w),o.mark,2)
    for d=-1,1,2 do tri(s,skin(g,u-.02,d*.95),skin(g,u-.34,d*1.0),skin(g,u-.2,d*1.75),red,2) end
  end
  s.m.scythes=true
  F.streaks(s,{{FOOT,0,0,0,0,0,0,TOE},{FOOT+4,0,0,0,0,0,0,TOE+4}},o.glow)
end

-- Movements ------------------------------------------------------------------------
-- The numbers of the lower body, beside those of the trunk in folk.lua:
--   x y z yaw pitch roll   the front body: forward, to the left and up, and its turns
--   tail swing             the rear body: up and to the left
--   wide tuck              the feet: far from the body, and close below it
--   fw fx fy fz            the first pair of legs in the air: 1 for the place fx,fy,fz
--   fs ft                  fs lifts the left one more than the right one, and ft turns both places to the left around the body
--   sw sx sy sz            the same for the second pair
--   jump                   1 for legs that stretch in a jump
--   left right             1 for a left or a right front leg that feels the ground before the body
--   silk bundle thread     the size of a throw of silk, of a load in both arms, and of the thread between the hands
-- No number has the name of a number of the trunk.
local normal={}
for k,v in pairs(F.normal) do normal[k]=v end
for k,v in pairs{x=0,y=0,z=0,yaw=0,pitch=0,roll=0,tail=.05,swing=0,wide=1,tuck=0,fw=0,fx=14,fy=10,fz=16,fs=0,ft=0,sw=0,sx=8,sy=15,sz=12,jump=0,silk=0,bundle=0,thread=0,left=0,right=0} do assert(not normal[k],k) normal[k]=v end
local names={}
for k in pairs(normal) do names[#names+1]=k end
table.sort(names)
local count=#names

-- Each kind has a pose at rest, one for a run, one for a figure with a foe, the blows, and the key poses of its movements.
local kinds={}
local function both(t) return {pose(t[1]),pose(t[2]),pose(t[3])} end
local function other(t) return {pose(mirror(t[1])),pose(mirror(t[2])),pose(mirror(t[3]))} end
-- The poses that all three share.
local ROAR={
  pose{x=-1,z=-2.4,lean=.45,nod=.35,r={-.9,.5,-.9},l={-.9,.5,.9},tail=-.12},
  pose{x=-2.6,z=4.4,pitch=-.42,tail=.5,lean=-.3,nod=-.42,jaw=1,r={.55,.9,-2,.3},l={.55,.9,2,.3},R={1.35,-.7},L={1.35,.7},fw=1,fx=8.5,fy=14.5,fz=29,sw=.2,sx=9,sy=19,sz=15}}
local FLINCH=pose{x=-5.4,z=1.2,pitch=-.3,roll=.16,yaw=.1,tail=.2,lean=-.45,turn=.4,side=.12,nod=.35,cock=.2,jaw=.7,r={-.2,.7,-2.2,.4},l={.9,.7,.6,.6},fw=.9,fx=9,fy=12,fz=17,fs=4,sw=.4,sx=6,sy=17,sz=8}
local CROUCH=pose{x=-1.4,z=-4.6,pitch=-.05,lean=.5,nod=-.3,tail=.12,wide=1.05}
local FLY=pose{x=1,z=1.4,pitch=-.2,lean=.2,nod=-.1,tail=-.12,jump=1}
local LAND=pose{x=3.4,z=-4.4,pitch=.12,lean=.62,nod=-.2,tail=.16,wide=1.14}
local KNEEL=pose{x=-1.2,z=-4.4,pitch=.2,tail=.12,lean=.42,nod=.42,fw=1,fx=10.5,fy=5.5,fz=1,r={-1.15,.62,-.3},l={-.85,.5,-.2}}
local BOW,DEEP=pose{x=-1.6,z=-2.6,pitch=.16,tail=.1,lean=.48,nod=.35},pose{x=-1.6,z=-2.4,pitch=.18,tail=.14,lean=1,nod=.2}
local LOOK=pose{gaze=.9,turn=.3,yaw=.06}
local LOOK2=pose{gaze=-.9,turn=-.3,yaw=-.06}

kinds.blade={
  rest=pose{lean=.02,r={-1.2,.8,-1.75},l={-1.2,.8,1.75},R={-.42,-.55},L={-.42,.55}},
  run=pose{lean=.42,nod=-.1,r={-2.25,.9,-1.5},l={-2.25,.9,1.5},R={2.95,-.25},L={2.95,.25},z=-1},
  guard=pose{z=-1.2,lean=.16,nod=-.05,turn=-.18,r={-.5,.62,-1.5,.3},R={.85,.3},l={-.05,.72,1.1,.35},L={1.15,-.5}},
  blows={}
}
do
  local cut={{x=-2.6,z=1.2,pitch=-.16,yaw=-.08,turn=-.6,lean=-.14,side=.06,r={2.25,.92,-1.15,.75},R={2.95,-.2},l={.1,.7,.75,.3},L={1.15,-.75}},
    {x=5,z=-1.8,pitch=.12,yaw=.06,turn=.42,lean=.46,r={-.22,.99,-.3,.2},R={-.32,.12},l={-2.1,.75,1.6},L={2.7,.2}},
    {x=3.6,z=-1.4,pitch=.06,yaw=.06,turn=.75,lean=.4,r={-.95,.92,.5},R={-1,.6},l={-2.1,.75,1.6},L={2.7,.2}}}
  kinds.blade.blows={both(cut),other(cut),both{
    {x=-2,z=-1.4,lean=.12,r={-.1,.5,.9,.4},R={.5,1.1},l={.1,.55,-.9,.4},L={.6,-1.1}},
    {x=5.4,z=-1,pitch=.05,lean=.3,r={-.12,.98,-1.5},R={-.05,-.55},l={-.12,.98,1.5},L={-.05,.55}},
    {x=3.6,z=-1,lean=.2,r={-.3,.9,-2.3},R={-.1,-1.25},l={-.3,.9,2.3},L={-.1,1.25}}}}
end
kinds.blade.heavy=both{
  {x=-4,z=5,pitch=-.46,tail=.42,lean=-.2,nod=-.05,r={2.02,.98,-.55,.8},l={2.02,.98,.55,.8},R={2.6,.1},L={2.6,-.1},fw=1,fx=7,fy=13,fz=27,sw=.6,sx=9,sy=18,sz=13},
  {x=7,z=-3.6,pitch=.2,tail=.1,lean=.8,nod=-.35,r={-.42,.98,-.5},l={-.42,.98,.5},R={-.5,.06},L={-.5,-.06},fw=1,fx=21,fy=9,fz=0},
  {x=6,z=-4,pitch=.2,tail=.1,lean=.86,nod=-.3,r={-.62,.95,-.5},l={-.62,.95,.5},R={-.62,.1},L={-.62,-.1},fw=1,fx=21,fy=9,fz=0}}
kinds.blade.sweep=both{
  {x=-1.4,z=-2.4,lean=.18,turn=-1.2,yaw=-.3,r={-.35,.6,-1.9,.2},R={.05,-1.35},l={-.3,.8,-.35,.25},L={.05,-1.05}},
  {x=1,z=1,lean=.2,turn=0,r={-.12,.99,-1.8},R={0,-.75},l={-.12,.99,1.8},L={0,.75},wide=.9},
  {x=1.5,z=-1.6,lean=.24,turn=.7,yaw=.1,r={-.2,.95,-1.2},R={0,-.35},l={-.25,.9,2.2},L={0,1.3}}}
kinds.blade.leap={pose{r={-2.3,.85,-1.5},l={-2.3,.85,1.5},R={2.7,-.2},L={2.7,.2}},pose{r={1.75,.97,-1.1,.7},l={1.75,.97,1.1,.7},R={2.3,-.1},L={2.3,.1}},
  pose{r={-.5,.97,-.7},l={-.5,.97,.7},R={-.75,.05},L={-.75,-.05}}}

kinds.drone={
  rest=pose{lean=.42,nod=-.18,r={-.85,.62,-1.15},R={.55,-.25},l={-.75,.55,.85}},
  run=pose{lean=.62,nod=-.35,r={-1.3,.7,-1.35},l={-1.0,.6,1.1},R={.2,-.3}},
  guard=pose{x=-.8,z=-1,lean=.34,nod=-.2,turn=-.2,r={.35,.6,-1.4,.5},R={1.5,.1},l={-.05,.7,1,.3}},
  blows={both{
    {x=-2,z=.8,pitch=-.12,turn=-.5,lean=.1,r={2.1,.9,-1.2,.7},R={2.4,-.1},l={0,.7,.9,.3}},
    {x=4.6,z=-1.4,pitch=.12,turn=.4,lean=.7,nod=-.4,r={-.3,.98,-.3},R={-.6,.1},l={-1.7,.7,1.5}},
    {x=3,z=-1.2,turn=.6,lean=.66,nod=-.3,r={-1,.9,.3},R={-1.2,.4},l={-1.7,.7,1.5}}},
  both{
    {x=-1.6,z=-.8,turn=.6,lean=.4,r={-.4,.55,.9,.3},R={.3,1.3},l={-.9,.6,1.2}},
    {x=4.4,z=-.8,turn=0,lean=.5,nod=-.3,r={-.2,.98,-.9},R={0,-.1},l={-1.5,.7,1.4}},
    {x=3,z=-.8,turn=-.6,lean=.4,r={-.1,.9,-2},R={.1,-1.1},l={-1.4,.7,1.4}}}}
}
kinds.drone.heavy=both{
  {x=-3.4,z=4,pitch=-.42,tail=.4,lean=-.05,nod=-.1,r={2,.97,-.35,.8},l={2,.9,.35,.8},R={2.5,0},fw=1,fx=7,fy=12,fz=23,sw=.5,sx=8,sy=16,sz=10},
  {x=6,z=-3,pitch=.2,lean=.9,nod=-.5,r={-.45,.98,-.2},l={-.45,.95,.3},R={-.7,0},fw=1,fx=18.5,fy=8,fz=0},
  {x=5,z=-3.2,pitch=.2,lean=.92,nod=-.4,r={-.7,.95,-.2},l={-.7,.95,.3},R={-.9,0},fw=1,fx=18.5,fy=8,fz=0}}
kinds.drone.sweep=both{
  {x=-1,z=-1.6,lean=.35,turn=-1.2,yaw=-.25,r={-.4,.7,-2,.2},R={0,-1.3},l={-.6,.6,.3}},
  {x=2,z=-1,lean=.5,turn=0,yaw=.05,r={-.25,.98,-1},R={0,-.1},l={-.8,.8,1.4}},
  {x=1.4,z=-1.2,lean=.4,turn=1.1,yaw=.25,r={-.25,.9,.4},R={.05,.9},l={-1.2,.8,1.9}}}
kinds.drone.leap={pose{r={-2,.7,-1.3},l={-2,.7,1.3}},pose{r={1.6,.95,-1,.7},l={1.4,.9,1.2,.7},R={2,0}},pose{r={-.5,.97,-.5},l={-.7,.9,.8},R={-.8,0}}}

kinds.matron={
  rest=pose{lean=-.05,nod=.08,r={-.72,.5,-.75,.05},l={-1.08,.72,1.75},L={.04,0,-.12}},
  run=pose{lean=.26,nod=-.08,r={-1.5,.7,-1.7},l={-.7,.75,1.7},L={.3,0,-.3}},
  guard=pose{lean=.02,turn=-.35,r={-.35,.55,-.4,.3},l={-.08,.9,1.05},L={0,.3,-.1}},
  blows={both{
    {x=-1.6,z=.6,pitch=-.1,turn=-.75,lean=-.06,l={.03,.98,1.1},L={.02,.72,-.08},r={.02,.62,-1.3,.75},pull=1},
    {x=-2.2,z=.4,pitch=-.12,turn=-.78,lean=-.1,l={.05,1,1.1},L={.03,.75,-.2},r={.1,.85,-2.1,.7},pull=0},
    {x=-1,z=.2,turn=-.6,lean=-.06,l={-.15,.95,1.1},L={0,.55,-.2},r={-.3,.8,-2.1,.3},pull=0}}}
}
kinds.matron.heavy=both{
  {x=-5,z=6,pitch=-.6,tail=.56,lean=-.24,nod=.1,r={1.45,.98,-2.2,.5},l={.5,.42,2.75,.2},L={.15,1,.25},fw=1,fx=5,fy=17,fz=36,sw=.7,sx=8,sy=18,sz=16},
  {x=8,z=-3,pitch=.22,tail=.1,lean=.5,nod=-.2,r={-.6,.95,-1.7},l={-.5,.9,1.8},L={.2,.3},fw=1,fx=23,fy=6,fz=0},
  {x=6.5,z=-3.2,pitch=.2,tail=.1,lean=.5,nod=-.1,r={-.9,.9,-1.7},l={-.7,.9,1.8},L={.2,.3},fw=1,fx=23,fy=6,fz=0}}
-- She rears up and mows with both front legs like scythes, from her free hand over the front to the side of the bow.
kinds.matron.sweep=both{
  {x=-3.4,z=4.4,pitch=-.44,yaw=-.42,roll=-.1,turn=-.5,lean=-.16,nod=.08,tail=.34,swing=.34,r={-1.7,.8,-2.1,.3},l={-.2,.5,2.7,.1},L={.25,.9,.2},fw=1,fx=8,fy=14,fz=34,ft=-.75,sw=.4,sx=9,sy=19,sz=11},
  {x=5,z=-1.6,pitch=.08,yaw=.1,turn=.1,lean=.3,nod=-.2,swing=-.12,r={-.5,.95,-1.9},l={.1,.95,1.9},L={.5,.4},fw=1,fx=25,fy=4,fz=3,ft=.05},
  {x=3,z=-1.2,pitch=.02,yaw=.5,roll=.08,turn=.45,lean=.18,swing=-.4,r={-.4,.95,-.6},l={-.2,.9,2.1},L={.4,.5},fw=1,fx=22,fy=5,fz=5,ft=1.05}}
kinds.matron.leap={pose{r={-2,.7,-1.6},l={-1.7,.7,1.7}},pose{r={1.2,.95,-1.6,.6},l={.9,.95,1.6,.5},L={.6,0}},pose{r={-.7,.95,-1.6},l={-.6,.9,1.8}}}

-- A throw of silk. A worker and a queen throw it with an empty hand. A warrior shoots it from her rear body, below her own legs.
kinds.blade.web=both{
  {x=-2.4,z=4.6,pitch=-.4,tail=-.55,lean=.1,r={-1.6,.85,-2,.2},l={-1.6,.85,2,.2},R={2.9,-.5},L={2.9,.5},fw=.7,fx=10,fy=14,fz=17,sw=.2},
  {x=-3.4,z=6.4,pitch=-.62,tail=-1.7,lean=.02,nod=-.1,r={-.4,.9,-2.4,.2},l={-.4,.9,2.4,.2},R={1.2,-.9},L={1.2,.9},fw=1,fx=11,fy=15.5,fz=23,sw=.5,sx=9,sy=19,sz=12},
  {x=-1.6,z=3,pitch=-.3,tail=-.7,lean=.06,r={-.8,.85,-2},l={-.8,.85,2},R={.6,-.7},L={.6,.7},fw=.5,fx=11,fy=14,fz=12}}
kinds.drone.web=both{
  {x=-2,z=.6,pitch=-.14,turn=.75,lean=.2,l={-2.7,.85,1.2,.3},r={-.6,.6,-1}},
  {x=3.4,z=-.6,pitch=.05,turn=-.35,lean=.55,nod=-.35,l={.05,1,.5},r={-1.2,.7,-1.4}},
  {x=2,z=-.4,turn=-.5,lean=.5,nod=-.3,l={-.2,.95,.2},r={-1.2,.7,-1.4}}}
kinds.matron.web=both{
  {x=-2.4,z=1.6,pitch=-.2,turn=-.8,lean=-.1,r={-2.8,.9,-1.2,.4},l={-.5,.8,1.4},L={.3,0},tail=.3},
  {x=3.6,z=0,turn=.4,lean=.3,nod=-.1,r={.08,1,-.4,.2},l={-1,.8,1.9},L={.4,.2},fw=.5,fx=16,fy=12,fz=10},
  {x=2,z=0,turn=.5,lean=.24,r={-.15,.95,-.1},l={-1,.8,1.9},L={.4,.2}}}

-- A spell: the light grows between the hands, which rise and push it forward.
for _,q in pairs(kinds) do
  q.cast=both{
    {x=-1.4,z=1.4,pitch=-.12,lean=-.12,nod=-.12,r={.75,.72,-.5,.6},l={.75,.72,.5,.6},R={1.75,-.35},L={1.75,.35},orb=1,fw=.6,fx=10,fy=13,fz=12},
    {x=3.2,z=-.6,lean=.3,nod=-.1,r={.05,.97,-.45,.3},l={.05,.97,.45,.3},R={.9,-.6},L={.9,.6},orb=0},
    {x=2,z=-.4,lean=.2,r={-.2,.9,-.6},l={-.2,.9,.6},R={.7,-.6},L={.7,.6}}}
  -- She calls: both arms go up wide, the rear body rises, and the front legs beat the air.
  q.raise={pose{x=-.6,z=-1.2,lean=.3,nod=.3,r={-.9,.5,-.4},l={-.9,.5,.4}},
    pose{x=-1.4,z=3.4,pitch=-.22,tail=.72,lean=-.2,nod=-.4,jaw=.7,r={1.25,.98,-1.9,.4},l={1.25,.98,1.9,.4},R={1.5,-.3},L={1.5,.3},fw=1,fx=12,fy=14,fz=20}}
end
-- The queen holds her bow upright at her side, so it does not cross her face.
kinds.matron.roar=pose{l={.8,.5,2.75,.2},L={.15,1.1,.25}}
kinds.matron.raise[2]=pose{x=-1.4,z=3.4,pitch=-.22,tail=.72,lean=-.2,nod=-.4,jaw=.7,r={1.25,.98,-1.9,.4},l={1,.5,2.9,.3},L={.15,1.1,.25},fw=1,fx=12,fy=14,fz=20}
kinds.matron.cast[1]=pose{x=-1.4,z=1.4,pitch=-.12,lean=-.12,nod=-.1,r={.95,.85,-.7,.7},l={-.5,.8,1.6},L={.3,0},orb=1,fw=.6,fx=10,fy=13,fz=12}
kinds.matron.cast[2]=pose{x=3.2,z=-.6,turn=.35,lean=.26,r={.05,1,-.6,.3},l={-.8,.8,1.8},L={.3,.1},orb=0}
kinds.matron.cast[3]=pose{x=2,z=-.4,turn=.3,lean=.2,r={-.2,.9,-.8},l={-.8,.8,1.8},L={.3,.1}}

kinds.drone.cast[1]=pose{x=-1.4,z=1.4,pitch=-.12,lean=.06,nod=-.12,r={.7,.72,-.7,.5},l={.75,.72,.5,.6},R={.9,-1.25},orb=1,fw=.6,fx=10,fy=13,fz=12}

-- A load in both arms. The weapons go to the back first.
local CARRY=pose{lean=-.02,nod=.12,r={-.5,.66,-.62,.1},l={-.5,.66,.62,.1},bundle=1}
local SHEATHE=pose{r={2.3,.8,-1,.8},l={2.3,.8,1,.8},lean=.06}
kinds.drone.carry=pose{lean=.2,nod=-.05,r={-.42,.66,-.7,.1},l={-.42,.66,.7,.1},bundle=1}
-- She works on a thread: the hands move in circles, and the thread between them grows and shrinks.
local WORK=pose{lean=.2,nod=.32,r={-.3,.58,-.55,.25},l={-.3,.58,.55,.25},thread=1}

-- A greeting among friends. The warrior shows her blade, the queen opens her hand, and the worker folds her hands.
kinds.blade.salute=pose{z=1,lean=-.06,nod=-.04,r={.32,.5,-.3,.35},R={1.57,.05,1.57},l={-1.3,.75,1.7},L={-.6,.5}}
kinds.matron.salute=pose{lean=.06,nod=.1,turn=.1,r={-.25,.8,-1.7,.1},l={-.8,.8,1.8},L={.1,.2,-.1}}
kinds.drone.salute=pose{z=-.6,lean=.5,nod=-.05,r={.1,.45,-.12,.2},l={.1,.45,.12,.2},stow=1}

-- The movements. w is the weight of the movement and u its progress.
local moves={}
function moves.flinch(q,w,u) to(q,FLINCH,w*hump(0,.16,.4,1,u)) end
function moves.roar(q,w,u,p,kind)
  local b=hump(.14,.28,.8,1,u)*w
  to(q,ROAR[1],hump(0,.12,.15,.3,u)*w) to(q,ROAR[2],b)
  if kind.roar then to(q,kind.roar,b) end
  local t=sin(u*TAU*6)
  q.fs,q.side,q.gaze=q.fs+3*t*b,q.side+.05*t*b,q.gaze+.16*sin(u*TAU*3)*b
end
function moves.heavy(q,w,u,p,kind)
  local a,h,f=stroke(p,u)
  three(q,kind.heavy,a*w,h*w,f*w)
  q.cut=cut(h,f)*w
  q.z=q.z+.6*sin(f*26)*f*f*w
end
function moves.sweep(q,w,u,p,kind,m)
  local a,h,f=stroke(p,u)
  three(q,kind.sweep,a*w,h*w,f*w)
  q.cut=cut(h,f)*w
  if m.kind=='blade' then
    -- The warrior turns around herself one time, and both blades cut a circle.
    local at=p.free and .56 or p.at or 1
    local e=ease(at-.07,min(.94,at+.3),u)
    if e<1 then q.yaw,q.cut=q.yaw+TAU*e*w,max(q.cut,hump(0,.1,.7,1,e)*w) end
  end
end
function moves.leap(q,w,u,p,kind)
  local a,h,f=stroke(p,u)
  -- The rules lift the body in the last seven tenths of the time until the blow, which is the landing.
  local v=u/(p.free and .58 or max(.05,p.at or 1))
  local up=hump(.24,.44,.84,1,v)
  to(q,CROUCH,a*(1-up)*w) to(q,kind.leap[1],a*(1-up)*w)
  to(q,LAND,(h+f*.8)*w) to(q,kind.leap[3],(h+f)*w)
  to(q,FLY,up*w) to(q,kind.leap[2],up*(1-h)*w)
  q.cut=cut(h,f)*w
end
function moves.web(q,w,u,p,kind)
  local a,h,f=stroke(p,u)
  three(q,kind.web,a*w,h*w,f*w)
  q.silk=min(1,h+ease(0,.7,f))*w
end
function moves.cast(q,w,u,p,kind)
  local a,h,f=stroke(p,u)
  three(q,kind.cast,a*w,h*w,f*w)
  local t=u*TAU*3
  q.ry,q.ly,q.ra,q.la=q.ry-.12*sin(t)*a*w,q.ly+.12*sin(t)*a*w,q.ra+.1*cos(t)*a*w,q.la+.1*cos(t)*a*w
end
function moves.raise(q,w,u,p,kind)
  local b=hump(.16,.36,.82,1,u)*w
  to(q,kind.raise[1],hump(0,.14,.18,.34,u)*w) to(q,kind.raise[2],b)
  local t=sin(u*TAU*5)
  q.fs,q.tail,q.ra,q.la=q.fs+4.5*t*b,q.tail+.09*t*b,q.ra+.08*t*b,q.la-.08*t*b
end
function moves.carry(q,w,u,p,kind)
  local a=ease(.4,1,w)
  if kind~=kinds.drone then to(q,SHEATHE,hump(0,.36,.56,.92,w)) q.stow=max(q.stow,ease(.28,.64,w)) else q.stow=max(q.stow,ease(.1,.5,w)) end
  to(q,kind.carry or CARRY,a)
end
function moves.kneel(q,w,u,p,kind)
  local a=ease(0,1,w)
  to(q,KNEEL,a)
  if kind==kinds.blade then q.rb,q.re,q.lb,q.le=q.rb+(-1.25-q.rb)*a,q.re+(.35-q.re)*a,q.lb+(-1.25-q.lb)*a,q.le+(-.35-q.le)*a
  elseif kind==kinds.matron then q.la,q.ly,q.lq=q.la+(-1.2-q.la)*a,q.ly+(1.7-q.ly)*a,q.lq+(.8-q.lq)*a end
end
function moves.salute(q,w,u,p,kind)
  local a,b=hump(0,.2,.42,.62,u)*w,hump(.36,.58,.72,1,u)*w
  -- The right blade goes up before the mask. Then she bows and both blades sink to the sides.
  to(q,kind.salute,kind==kinds.blade and a or max(a,b))
  to(q,kind==kinds.drone and DEEP or BOW,b)
end
function moves.spin(q,w,u,p,kind)
  local a=hump(0,.16,.84,1,u)*w
  if kind~=kinds.drone then q.stow=max(q.stow,ease(.26,.7,a)) to(q,SHEATHE,hump(0,.4,.56,.95,a)) a=ease(.5,1,a) else q.stow=max(q.stow,ease(.2,.6,a)) end
  to(q,WORK,a)
  local t=u*TAU*6
  q.ra,q.la,q.ry,q.ly=q.ra+.22*sin(t)*a,q.la+.22*sin(t+2.4)*a,q.ry-(.2+.35*cos(t))*a,q.ly+(.2+.35*cos(t+2.4))*a
  q.thread=q.thread*(a>.85 and 1 or 0)
  q.gaze=q.gaze+.12*sin(u*TAU*2)*a
end
function moves.look(q,w,u) to(q,LOOK,hump(.04,.18,.38,.52,u)*w) to(q,LOOK2,hump(.5,.64,.82,.96,u)*w) end
function moves.tap(q,w,u)
  -- The front legs feel the threads on the ground, one after the other.
  local a=hump(0,.12,.88,1,u)*w
  local t=sin(u*TAU*3)
  q.left,q.right=max(0,t)*a,max(0,-t)*a
  q.nod,q.gaze=q.nod+.12*a,q.gaze+.3*t*a
end

-- The death: the pose of the hit, and the pose on the ground.
local DIE=pose{x=-3,z=2,pitch=-.34,lean=-.5,nod=-.3,cock=.2,jaw=1,r={1,.9,-2,.4},l={1.2,.9,1.8,.4},R={1.9,-.6},L={1.9,.6},fw=1,fx=9,fy=14,fz=22,sw=.6,sx=8,sy=18,sz=12,tail=.2}
local DEAD=pose{pitch=.1,turn=.24,nod=-.1,gaze=.7,cock=.25,jaw=.5,r={-.16,.96,-2.1},l={-.2,.8,2.3},R={-.02,-.5,.6},L={-.02,.8,-1.5},tail=-.16,swing=.12,fw=0,sw=0,orb=0,silk=0,bundle=0,thread=0}

-- Places --------------------------------------------------------------------------
-- The axes and the place of the front body. A leg bends on these axes, and its foot stands on the ground.
local B={0,0,0,0,0,0,0,0,0,0,0,0}
local function carry(x,y,z,yaw,pitch,roll)
  joint(BODY,ROOT,x,y,z,yaw,pitch,roll)
  local cw,sw,cp,sp,cr,sr=cos(yaw),sin(yaw),cos(pitch),sin(pitch),cos(roll),sin(roll)
  B[1],B[2],B[3],B[4]=cw*cp,sw*cp,-sp,x
  B[5],B[6],B[7],B[8]=cw*sp*sr-sw*cr,sw*sp*sr+cw*cr,cp*sr,y
  B[9],B[10],B[11],B[12]=cw*sp*cr+sw*sr,sw*sp*cr-cw*sr,cp*cr,z
end
-- Turn a point of the ground into the axes of the front body, and a point of the front body into the axes of the root.
local function inside(x,y,z)
  x,y,z=x-B[4],y-B[8],z-B[12]
  return B[1]*x+B[2]*y+B[3]*z,B[5]*x+B[6]*y+B[7]*z,B[9]*x+B[10]*y+B[11]*z
end
local function outside(x,y,z) return B[1]*x+B[5]*y+B[9]*z+B[4],B[2]*x+B[6]*y+B[10]*z+B[8],B[3]*x+B[7]*y+B[11]*z+B[12] end
-- Place a leg of three parts. fx,fy,fz is a point in the axes of the root. free moves the foot to the point jx,jy,jz of the body.
-- up is 1 for a leg that points away from the ground. The knee stays above the line from the hip to the ankle.
local function leg(n,g,fx,fy,fz,up,free,jx,jy,jz)
  local x,y,z=inside(fx,fy,fz)
  if free>0 then x,y,z=x+(jx-x)*free,y+(jy-y)*free,z+(jz-z)*free end
  local hx,hy,hz,c=g[1],g[2],g[3],g[8]
  local dx,dy=x-hx,y-hy
  local d=max(.5,sqrt(dx*dx+dy*dy))
  dx,dy=dx/d,dy/d
  local kr,kz,er,ez=bend(0,hz,d-c*(.3+.5*up),z+c*(.95-1.3*up),g[6],g[7],1)
  spot(LEG+n,BODY,hx+dx*kr,hy+dy*kr,kz)
  spot(TOE+n,BODY,hx+dx*er,hy+dy*er,ez)
  spot(FOOT+n,BODY,x,y,z)
end
-- The soft parts of each kind. They swing behind the body with their own weight.
local soft={}
function soft.drone() end
function soft.blade(m,q,slow,a,pace,run,drop)
  local x,y,z=F.at(HEAD,-2.4,0,1)
  local flow=pace*(.25+.75*run)
  F.hang(HAIR,3,x,y,z,4.4,(.3+flow*.9+max(0,-q.lean)*.4)*(1-drop)-1.2*drop,.12,-.2*q.turn,.1+.12*pace,slow+2*a)
end
function soft.matron(m,q,slow,a,pace,run,drop)
  local flow=pace*(.2+.6*run)
  for i=-1,1 do
    local x,y,z=F.at(HEAD,-2.6,i*1.4,-.4)
    F.hang(HAIR+(i+1)*2,2,x,y,z,5.4,(.28+flow*.8+max(0,-q.lean)*.4)*(1-drop)-1.1*drop,.1,i*.1-.2*q.turn,.08+.1*pace,slow+2*a+i)
  end
end
-- The pose of the present picture, the pose before its blow, and a pose of the past.
local q,was,old={},{},{}
-- Blend a pose with the movement and with the normal blow. Each blow takes the next form, so the two blades strike in turn.
local function fight(q,p,m)
  local act,k,kind=p.act,p.k or 0,m.kinds
  if act then moves[act](q,k,p.u or 0,p,kind,m) end
  local j=1-(act and k or 0)
  local w,h,f=p.wind*j,p.hit*j,p.follow*j
  if w+h+f>0 then
    local n=(p.blows or 1)%#kind.blows+1
    three(q,kind.blows[n],w,h,f)
    q.cut=max(q.cut,cut(h,f)*j)
    if kind==kinds.blade and n<3 and j==1 then q.hand=n end
  end
  -- A queen shoots with her bow and strikes with her front legs.
  if m.scythes and q.fw<.9 then q.cut=0 end
end
-- The place of a front leg in the air. d is 1 for the left one and -1 for the right one.
local function front(q,d)
  local x,y,z=q.fx,q.fy*d,max(0,q.fz+q.fs*d)
  if q.ft~=0 then local c,s=cos(q.ft),sin(q.ft) x,y=x*c-y*s,x*s+y*c end
  return x,y,z
end
-- The front body carries the waist. The streak of a queen begins at the points of her front legs.
local function trunk(m,q)
  carry(q.x,q.y,m.z+q.z,q.yaw,q.pitch,q.roll)
  local x,y,z=outside(3,0,m.waist)
  F.place(m,q,x,y,z,q.yaw)
  if m.scythes then spot(FOOT,ROOT,front(q,1)) spot(FOOT+4,ROOT,front(q,-1)) end
end

-- The colours and the measures of a look:
--   kind    drone, blade or matron     k       the size       tall   the height of the front body    long   the length of the legs
--   c leg knee tip                     the front body, the legs, the knees and the points of the legs
--   rear    {x,z,rx,ry,rz}             the rear body          rc     its colour
--   skin cloth skirt skirt2 hand       the trunk and its skirt of plates
M.silkfolk={build=function(s,o)
  local m=s.m
  local k,long,kind=o.k or 1,o.long or 1.12,o.kind
  local c,leg,knee,tip,skirt=o.c,o.leg or o.c,o.knee or o.leg or o.c,o.tip or bone,o.skirt or o.c
  local g=o.rear
  m.size,m.kind,m.kinds,m.g,m.z=k,kind,kinds[kind],g,o.tall or 10.4
  m.waist,m.T,m.sy,m.arm,m.neck,m.ahead=o.waist or 3.6,o.torso or 11,o.shoulder or 4.5,o.arm or 6.3,o.neck or 4.9,.6
  m.anger,m.falls,m.held=true,1.15,.4
  -- The lean that brings the chest to the ground when the front body lies there.
  m.flat=math.acos(max(-.6,(1.2-m.waist)/m.T))
  m.idle=kind=='blade' and {{'look',2.6},{'tap',2},{'look',2.6},{'spin',3.4}} or {{'spin',3.4},{'look',2.6},{'tap',2}}
  m.legs={}
  for n=0,7 do
    local q,d=legs[n%4+1],n<4 and 1 or -1
    local f=q[6]*long
    m.legs[n]={q[1],q[2]*d,q[3],q[4]*(o.spread or 1),q[5]*d*(o.spread or 1),8.8*f,10*f,4.8*f}
  end
  m.stride={12*(o.step or 1.1),18*(o.step or 1.1),30,72,6}
  m.turn=15.5
  s.fine=k>1.2 or nil
  m.seat={BODY,-3,0,3}
  -- Legs: hard points on the knees and at the ends.
  for n=0,7 do
    local q=m.legs[n]
    local x,y=q[4]-q[1],q[5]-q[2]
    local l=sqrt(x*x+y*y)
    x,y=x/l,y/l
    bond(s,BODY,q[1],q[2],q[3],LEG+n,0,0,0,1.5,1.05,leg)
    s.node=LEG+n
    if o.spike==false then ball(s,0,0,0,1.3,knee) else limb(s,-x*.3,-y*.3,-.5,x*1.6,y*1.6,3.3,1.3,.12,knee) end
    bond(s,LEG+n,0,0,0,TOE+n,0,0,0,1.05,.8,leg) bond(s,TOE+n,0,0,0,FOOT+n,0,0,0,.85,.16,tip)
  end
  -- The front body, the stalk to the waist, and the rear body.
  s.node=BODY
  egg(s,-.4,0,0,5.2,3.9,2.9,c)
  bond(s,BODY,2.6,0,.6,HIP,0,0,.4,2.9,2.3,c)
  bond(s,BODY,-3.8,0,.4,REAR,0,0,0,1.4,1.4,leg)
  s.node=REAR
  egg(s,g[1],0,g[2],g[3],g[4],g[5],o.rc or c)
  local x,_,z=on(g,-.94,2.6)
  limb(s,x+1.4,0,z+1,x-1.4,0,z-.3,1.3,.3,tip)
  -- The waist and the back. A skirt of plates covers the place where the two bodies meet.
  s.node=HIP
  egg(s,0,0,1.2,2.6,3,2.3,o.cloth)
  local count=o.plates or 6
  for i=0,count-1 do
    local a=(i-(count-1)/2)*TAU/(count+1.6)
    local b=.34
    tri(s,{cos(a-b)*2.7,sin(a-b)*3.1,1.8},{cos(a+b)*2.7,sin(a+b)*3.1,1.8},{cos(a)*5,sin(a)*5.8,-4.6-(i%2)*1.2},i%2==0 and skirt or o.skirt2 or skirt,.4)
  end
  bond(s,HIP,0,0,2,CHEST,0,0,-2.4,2.1,2.9,o.cloth)
  s.node=CHEST
  limb(s,0,0,.4,.5,0,3.4,1.25,1.05,o.skin)
  -- The arms.
  for i=0,1 do
    bond(s,ARM+i,0,0,0,FORE+i,0,0,0,1.5,1.15,o.sleeve or o.skin)
    bond(s,FORE+i,0,0,0,HAND+i,0,0,0,1.2,.95,o.glove or o.skin)
    s.node=HAND+i ball(s,.2,0,0,1.25,o.hand or o.skin)
  end
  -- What the hands hold, and its place on the back. A bow has its string at -1 on the axes of the hand.
  if kind=='blade' then m.long,m.long2,m.back=22,22,{{-3.6,-2.6,1.6,.1,.45,-.9},{-4.2,2.6,1.6,.1,-.45,-.9}}
  elseif kind=='drone' then m.long,m.back=7,{{-1,-4.6,-7,.1,-.1,-1}}
  else m.bow,m.palm,m.back=-1,true,{false,{-4,2,-3,-.2,.1,.2}} end
  build[kind](s,o,g)
  -- The light of a spell, a throw of silk, a load for both arms and a thread between the hands.
  s.node=ORB ball(s,0,0,0,2.1,o.glow or white,true)
  s.node=SILK
  local a,b=o.net or 19,(o.net or 19)*.34
  for i=-1,1 do limb(s,0,0,0,a-i*i*2.5,i*b,1.6-i*i*.6,.25,.6,white) end
  local blade=kind=='blade'
  for d=-1,1,2 do for j=blade and .86 or .6,.92,.32 do limb(s,a*j,0,1.6*j,(a-2.5)*j-.8,d*b*j,j,.36,.36,white) end end
  s.node=BUNDLE
  egg(s,0,0,0,3,4.5,2.9,o.silk or 0xe9e4d6) for d=blade and 0 or -1,1,2 do egg(s,0,d*1.8,0,3.1,.4,3,o.cord or 0x9a8a6a) end
  bond(s,THREAD,0,0,.6,HAND+1,0,0,.6,.3,.3,white)
end,move=function(s,p)
  local m=s.m
  local fall,pace,run,turn=p.fall,p.pace,min(1,p.run or 0),p.turn or 0
  local kind=m.kinds
  local a,slow=TAU*p.step,TAU*p.time
  local live=1-min(1,fall*5)
  pace=pace*live
  local still=(1-pace)*live
  for i=1,count do local n=names[i] q[n]=normal[n] end
  to(q,kind.rest,1)
  -- A turn on the spot has quick steps, but the arms stay calm.
  local rush=pace*run*(1-abs(turn))
  to(q,kind.guard,(p.anger or 0)*(1-rush))
  to(q,kind.run,rush)
  -- The steps move the body, and the rear body follows a moment later. In a turn the head goes first.
  q.z=q.z+(.45*sin(2*a+.6)-.6*run)*pace+.28*sin(slow)*still
  q.yaw,q.pitch,q.roll=q.yaw+.05*cos(a)*pace,q.pitch+.02*sin(2*a)*pace,q.roll+.035*sin(a)*pace
  q.tail,q.swing=q.tail+.05*sin(2*a-1)*pace+.045*sin(slow-.9)*still,-.09*cos(a-.7)*pace+.03*sin(slow*.5)*still+.3*turn*pace
  q.turn,q.gaze,q.side=q.turn-.06*cos(a-.3)*pace-.22*turn*pace,q.gaze-.5*turn*pace,q.side+.03*sin(a-.5)*pace
  q.lean=q.lean+(.03+.03*sin(2*a-.4))*pace+.018*sin(slow-.5)*still
  local arms=.12*sin(a)*pace
  q.ra,q.la=q.ra+arms+.03*sin(slow)*still,q.la-arms+.03*sin(slow+.4)*still
  if m.edges then for i=1,count do local n=names[i] was[n]=q[n] end end
  fight(q,p,m)
  if m.edges then q.cut=q.cut*live F.trail(m,q,p,names,was,old,fight,trunk) end
  local drop=0
  if fall>0 then
    -- The blow throws her back. The legs give way, the trunk sinks to the ground, and the legs fold over the body.
    local f,g=hump(0,.16,.22,.5,fall),ease(.16,.52,fall)
    drop=g
    to(q,DIE,f) to(q,DEAD,g)
    q.z,q.x,q.tuck,q.wide,q.lean=q.z+(3.1-m.z-q.z)*g,q.x*(1-g),ease(.5,.95,fall),q.wide+.22*g,q.lean+(m.flat-q.lean)*g
    q.side,q.roll=q.side+.22*g,q.roll+.12*g
  end

  trunk(m,q)
  joint(REAR,BODY,-3.8,0,.4,q.swing,q.tail,0)

  -- A foot moves back at the speed of the ground, and it moves around the body in a turn.
  local duty=.62-.12*run
  local way=m.stride
  local far=duty*.5*(way[1]+(way[2]-way[1])*run)*pace
  local go,round,high=far*(1-abs(turn)),-turn*far/m.turn,(2.8+1.2*run)*pace
  -- The feet stay in their places in a small turn of the body. When she turns around herself, they follow the body.
  local twist=q.yaw-sin(q.yaw)
  local ct,st,hop=cos(twist),sin(twist),1.5*abs(sin(twist*.5))
  for n=0,7 do
    local i,g=n%4,m.legs[n]
    local d=n<4 and 1 or -1
    local v=p.step+(i%2==(n<4 and 0 or 1) and 0 or .5)-i*.04
    v=v-floor(v)
    local f,h=1-2*v/duty,0
    if v>duty then v=(v-duty)/(1-duty) f,h=-1+2*v*v*(3-2*v),sin(v*pi)*high end
    local c,e=cos(round*f),sin(round*f)
    local fx,fy=g[4]*q.wide,g[5]*q.wide
    fx,fy=fx*c-fy*e+go*f,fx*e+fy*c
    fx,fy,h=fx*ct-fy*st,fx*st+fy*ct,h+hop
    local up=0
    if i==0 then
      local w=q.fw
      if w>0 then local x,y,z=front(q,d) fx,fy,h=fx+(x-fx)*w,fy+(y-fy)*w,h+(z-h)*w up=w*min(1,q.fz*.06) end
      w=d>0 and q.left or q.right
      if w>0 then fx,fy,h=fx+(18-fx)*w,fy+(8*d-fy)*w,h+4*w*(1-w)+2.4*w end
    elseif i==1 and q.sw>0 then
      local w=q.sw
      fx,fy,h=fx+(q.sx-fx)*w,fy+(q.sy*d-fy)*w,h+(max(0,q.sz-q.fs*.5*d)-h)*w up=w*.8*min(1,q.sz*.08)
    end
    -- A dead leg folds: the foot slides to the body, and the knee stands up.
    local t=q.tuck>0 and ease(.09*(3-i)+(d>0 and .06 or 0),.6+.09*(3-i),q.tuck) or 0
    if t>0 then fx,fy=fx+(g[1]*1.5+(i<2 and 3 or -3)-fx)*t,fy+(5.4*d-fy)*t h=h+2.2*sin(t*pi) end
    local jx,jy,jz=0,0,0
    if q.jump>0 then local b=jump[i+1] jx,jy,jz=b[1],b[2]*d,b[3] end
    leg(n,g,fx,fy,h,max(up,.6*q.jump),q.jump,jx,jy,jz)
  end

  soft[m.kind](m,q,slow,a,pace,run,drop)
  spot(EYES,HEAD,0,0,0) Z[EYES]=fall<.5 and 1 or 0
  Z[BUNDLE],Z[THREAD],Z[SILK]=q.bundle>.05 and q.bundle or 0,q.thread>.5 and 1 or 0,q.silk>.05 and 1 or 0
  if q.thread>.5 then spot(THREAD,HAND,0,0,0) end
  if q.bundle>.05 then
    local b,c=HAND*12,(HAND+1)*12
    spot(BUNDLE,CHEST,1.2,0,0)
    -- The load lies between the hands.
    local N,o=Rig.N,BUNDLE*12
    for i=3,11,4 do N[o+i]=N[o+i]-N[CHEST*12+i]+(N[b+i]+N[c+i])*.5 end
  end
  if q.silk>.05 then
    if m.kind=='blade' then
      -- The silk leaves the end of the rear body and flies below her own legs.
      local x,y,z=F.at(REAR,m.g[1]-m.g[3]-1,0,m.g[2]-1)
      spot(SILK,ROOT,x,y,z)
    else spot(SILK,ROOT,F.at(m.kind=='drone' and HAND or HAND+1,1,0,0)) end
    local w=min(1,q.silk)
    stretch(SILK,w,.4+.6*w,w)
  end
end,acts={'flinch','roar','heavy','sweep','leap','web','cast','raise','carry','kneel','salute','spin','look','tap'}}
end
