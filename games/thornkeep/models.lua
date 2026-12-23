-- Every figure in the game. build records the shapes of a look on the nodes of a skeleton.
-- move places the nodes for one pose. The fields of a pose are continuous, so a movement has no fixed frames.
--   step          The position in the stride, in cycles. The left leg touches the ground at 0.
--   pace          The size of the steps. 0 stands and 1 takes full steps.
--   run           The gait. 0 walks and 1 runs. An animal with four legs walks at 0, trots at 1 and gallops at 2.
--   wind, hit, follow   The weights of the three parts of an attack. Their sum is at most 1.
--   time          A slow clock in cycles, for breath, wings and flames.
--   fall          0 stands and 1 lies on the ground.
--   roll          The position in a dodge roll, from 0 to 1. low bends the knees of a figure that sneaks.
local ffi=require 'ffi'
local Rig=require 'rig'
local M={}
local sin,cos,pi,max,min,abs,floor,sqrt,atan2=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt,math.atan2
local TAU=2*pi
local limb,ball,egg,tri,quad,box,dot,bond,streak=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.box,Rig.dot,Rig.bond,Rig.streak
local joint,aim,spot,stretch,Z=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z
local ink,bone,steel,wood,gold=0x1a1026,0xf1e6c8,0xb9c4d6,0x8a5a34,0xf0b93a
local ROOT=0

-- Curves -----------------------------------------------------------------------
-- Ten keys describe one leg over a full stride. The foot touches the ground at the first key.
local function keys(t)
  local c=ffi.new('float[13]')
  for i=0,12 do c[i]=t[(i-1)%10+1] end
  return c
end
local function curve(t,u)
  u=(u-floor(u))*10
  local i=floor(u)
  u=u-i
  local a,b,c,d=t[i],t[i+1],t[i+2],t[i+3]
  return b+.5*u*(c-a+u*(2*a-5*b+4*c-d+u*(3*(b-c)+d-a)))
end
-- For each gait: the ankle in front of the hip, its height above the ground, and the angle of the foot with the toes down.
-- While the foot stands, it moves back at the speed of the ground.
local legs={
  walk={x=keys{6.4,4,1.3,-1.4,-4,-6.1,-7.2,-4.4,1.3,5.8},z=keys{.35,0,0,0,.25,1.1,2.6,3.2,2.1,1.1},p=keys{-.32,-.04,0,0,.14,.42,.8,.76,.28,-.2}},
  run={x=keys{5,-1,-6.8,-10.6,-11.6,-8.2,-1.6,5.4,9.8,9.2},z=keys{.1,0,.9,3.8,7.2,9.2,8,5.2,3.1,1.4},p=keys{-.07,0,.32,.9,1.4,1.5,1.1,.5,.04,-.17}}
}
-- The same for an animal with four legs. One unit is the length of a leg.
local paws={
  [0]={x=keys{.42,.28,.14,0,-.14,-.28,-.41,-.36,0,.34},z=keys{0,0,0,0,0,0,.02,.13,.16,.08}},
  {x=keys{.42,.21,0,-.21,-.42,-.5,-.3,.08,.42,.52},z=keys{0,0,0,0,.02,.19,.33,.31,.18,.06}},
  {x=keys{.5,.06,-.4,-.68,-.66,-.32,.14,.54,.8,.78},z=keys{0,0,.02,.2,.38,.46,.44,.34,.21,.08}}
}
-- The time at which each foot touches the ground: hind left, hind right, front left, front right.
local beats={[0]={0,.5,.25,.75},{0,.5,.5,1},{0,.13,.44,.57}}

-- Weapons start at the hand and point along dx,dy,dz. kit is rig.lua or sculpt.lua.
local function weapon(kit,s,kind,x,y,z,dx,dy,dz,c,glow)
  local limb,ball,quad,dot=kit.limb,kit.ball,kit.quad,kit.dot
  local l=sqrt(dx*dx+dy*dy+dz*dz)
  dx,dy,dz=dx/l,dy/l,dz/l
  local function at(d) return x+dx*d,y+dy*d,z+dz*d end
  local function rod(a,b,r1,r2,col,g)
    local x1,y1,z1=at(a) local x2,y2,z2=at(b)
    limb(s,x1,y1,z1,x2,y2,z2,r1,r2,col,g)
  end
  c=c or steel
  if kind=='sword' then
    rod(-3,2,.85,.85,wood) rod(-3,-2,1,1,gold)
    rod(2,17,1.13,.32,c,glow)
    local a,b,d=at(2)
    limb(s,a-2.4*dz,b-1.5,d+2.4*dx,a+2.4*dz,b+1.5,d-2.4*dx,.8,.8,gold)
    local u,v,w=at(16)
    limb(s,a,b+.75,d+.55,u,v+.4,w+.3,.4,.28,0xfff7db,true)
  elseif kind=='knife' then rod(-1,1,.8,.8,wood) rod(1,8,1.1,.6,c,glow)
  elseif kind=='mace' then rod(-2,11,.9,.9,wood) local a,b,d=at(12) ball(s,a,b,d,2.9,c,glow) dot(s,a+1,b,d+1,0xffffff)
  elseif kind=='hammer' then
    rod(-3,13,.95,.95,wood) local a,b,d=at(13) limb(s,a,b-3.6,d,a,b+3.6,d,2.5,2.5,c,glow)
  elseif kind=='axe' or kind=='double' then
    rod(-3,14,.95,.95,wood)
    local a,b,d=at(11.5)
    local function edge(r,z) return {a+r*dz+z*dx,b,d-r*dx+z*dz} end
    for side=kind=='double' and -1 or 1,1,2 do
      quad(s,edge(-1,1.6),edge(4*side,2.6),edge(5*side,-4),edge(-1,-1.6),c,1,glow)
      quad(s,edge(4*side,2.6),edge(5*side,2),edge(6*side,-4),edge(5*side,-4),0xd6dada,1.2,true)
    end
    ball(s,a,b,d,1.7,c)
  elseif kind=='spear' then rod(-9,15,.85,.85,wood) rod(15,20,1.7,.4,c,glow)
  elseif kind=='staff' then
    rod(-9,12,.95,.95,wood) local a,b,d=at(13.5) ball(s,a,b,d,2.2,c,true)
  elseif kind=='bow' then
    local px,py,pz
    for i=-5,4 do
      local function q(j) local u=j/5 return x+2.4-u*u*4,y,z+u*9 end
      px,py,pz=q(i) local a,b,d=q(i+1)
      limb(s,px,py,pz,a,b,d,.9,.9,c)
    end
  elseif kind=='cross' then
    limb(s,x-2,y,z,x+7,y,z,1.1,1,wood) limb(s,x+6,y,z,x+3.5,y-5,z,.9,.7,c) limb(s,x+6,y,z,x+3.5,y+5,z,.9,.7,c)
  elseif kind=='pick' then
    rod(-3,11,.9,.9,wood) local a,b,d=at(11)
    limb(s,a+dz*5,b,d-dx*5-dz,a,b,d,.6,1.3,c) limb(s,a-dz*5,b,d+dx*5-dz,a,b,d,.6,1.3,c)
  elseif kind=='rod' then rod(-2,17,.8,.5,wood)
  elseif kind=='torch' then rod(-2,7,1,1.1,wood) local a,b,d=at(9) ball(s,a,b,d,2.4,0xffa531,true) ball(s,a,b,d+2,1.4,0xffe27a,true)
  end
end
M.weapon=weapon

-- A person -----------------------------------------------------------------------
-- Nodes for a pair hold the left side first.
local HIP,GUT,CHEST,HEAD=1,2,3,4
local THIGH,SHIN,FOOT,ARM,FORE,HAND=6,8,10,12,14,16
local TOOL,GUARD,NOCK,WIRE,WING,TAIL=18,19,20,21,22,26
local HEM,FOLD,FLAP,TRAIL,LAP=30,64,100,110,130
local PLEATS=16
-- The options select the skin, the clothes, the armour and what the hands hold.
local function buildHuman(s,o)
  local m=s.m
  local skin,shirt,cloth,boots=o.skin or 0xe0a878,o.shirt or 0x9a6a3c,o.legs or 0x5a4632,o.boots or 0x4a3222
  local arm=o.sleeve or shirt
  local human=not (o.tusk or o.bones or o.wings or o.horn or o.antler or o.snout)
  local w=(o.wide or 1)*(human and .88 or 1)
  local thin=o.thin and .62 or 1
  m.human,m.w,m.size=human,w,o.k or 1
  m.hip,m.sh=human and 15.4 or 13,(human and 26.5 or 24)-(o.tusk and 1.4 or 0)
  m.shin=human and 6.3 or 5.3
  m.thigh=m.hip-1.8-m.shin+.05
  m.leg=(m.thigh+m.shin)/13.6
  m.arm=(m.sh-14.6)/2+.3
  local ride=o.mount
  local T=m.sh-m.hip
  -- Legs. A robe hides them down to the shoes.
  for i=0,1 do
    local d=1-2*i
    if not (o.robe and not ride) then
      bond(s,THIGH+i,0,0,0,SHIN+i,0,0,0,2.3*thin*w,1.9*thin*w,cloth)
      if not o.bones then
        s.node=SHIN+i
        egg(s,0,0,0,2.15,2.05,1.35,o.greave or boots)
        if o.greave then egg(s,.4,0,0,2,2.1,.65,0x53505a) ball(s,1.4,0,.3,1.4,o.greave) end
      end
    end
    s.node=FOOT+i
    if not o.robe or ride then bond(s,SHIN+i,0,0,0,FOOT+i,0,0,0,1.9*thin,1.5*thin,o.greave or boots) end
    if not o.bones and (not o.robe or ride) then
      egg(s,0,0,1.1,1.9,1.75,.7,o.greave or wood)
      if o.greave then egg(s,0,0,.7,1.95,1.85,.45,0x54331c) end
    end
    egg(s,1.1,0,-.4,2.7*max(.8,thin),1.7*max(.8,thin),1.5,boots)
  end
  if o.robe and not ride then
    m.robe=true
    -- Three rings of pleats: the waist, the knees and the hem.
    local function pleat(i,ring)
      if ring<2 then return {0,0,0,HEM+ring*PLEATS+i%PLEATS} end
      local a,r=i*TAU/PLEATS,3.95*w+(i%2)*.48
      return {cos(a)*r,sin(a)*r,1,HIP}
    end
    for i=0,PLEATS-1 do
      quad(s,pleat(i,0),pleat(i+1,0),pleat(i+1,1),pleat(i,1),o.robe)
      quad(s,pleat(i,1),pleat(i+1,1),pleat(i+1,2),pleat(i,2),o.robe)
      bond(s,HEM+i,0,0,0,HEM+(i+1)%PLEATS,0,0,0,.7,.7,o.trim or o.robe)
    end
  end
  if o.cloak then
    -- Seven columns and five rows of points. move lets them follow the air. The folds alternate between two shades.
    local c=o.cloak
    local dark=floor(floor(c/65536)*.76)*65536+floor(floor(c/256)%256*.76)*256+floor(c%256*.8)
    for i=0,5 do
      local c=i%2==1 and c or dark
      for j=0,3 do
        local a=FOLD+j*7+i
        quad(s,{0,0,0,a},{0,0,0,a+1},{0,0,0,a+8},{0,0,0,a+7},c)
      end
      bond(s,FOLD+28+i,0,0,0,FOLD+29+i,0,0,0,.65,.6,o.cloak)
    end
  end
  -- Torso.
  if o.bones then
    bond(s,HIP,0,0,0,CHEST,0,0,1,1.1,1.1,shirt)
    s.node=CHEST
    for i=0,3 do for d=-1,1,2 do limb(s,-1,d*.5,3.5+i*2-T,1.2,d*3.2,3.1+i*2-T,.75,.75,shirt) end end
    s.node=HIP
    limb(s,0,-2.4,0,0,2.4,0,1.6,1.6,shirt)
  else
    s.node=HIP
    egg(s,0,0,1,3.3*w,4*w,3,o.belly or cloth)
    bond(s,HIP,0,0,2,CHEST,0,0,-1.6,3*w,3.9*w,shirt)
    s.node=CHEST
    egg(s,0,0,-1.9,3.9*w,5.2*w,3.8,o.chest or shirt)
    if o.chest then
      s.node=GUT
      for j=0,2 do egg(s,0,0,j*1.45,3.6*w,4.05*w,.95,j==0 and shirt or o.chest) end
      if o.greave then
        s.node=HIP
        for j=0,3 do egg(s,0,0,-1.7+j*.92,3.4*w,(5.3-j*.2)*w,.82,j%2==0 and 0x4e505d or 0x83858c) end
        s.node=CHEST
        for d=-1,1,2 do limb(s,2,d*3.4,.6,3.65,0,-4,.32,.27,0xd7a448) end
      end
    end
    s.node=CHEST
    if o.quiver then
      limb(s,-4,-2,-T,-4,3,1,1.7,1.9,0x724526)
      for j=-1,1 do limb(s,-4,3+j,1,-4,5+j,6-j%2,.48,.68,bone) end
    end
    if o.trim then dot(s,4*w,-.5,-2,o.trim,3,2,3) end
    if o.belt then
      s.node=HIP
      for d=-1,1 do egg(s,.4,d*2,2,3.6*w,2.6*w,.9,o.belt) end
      dot(s,4*w,0,2,gold,3,2,1)
      if human then
        box(s,3.6*w,0,2,.7,2.2,1.7,gold)
        egg(s,1.2,-3.6*w,1.2,1.7,1.45,1.7,0x8b5029)
        dot(s,2,-4.6*w,1.6,gold,1)
      end
    end
  end
  if o.apron then
    m.apron=true
    local function top(i) local a,r=(i-3)*pi/10,(3.8+(i+1)%2*.32)*w return {cos(a)*r,sin(a)*r,1.5,HIP} end
    local function edge(n,i) return {0,0,0,n+i} end
    for i=0,5 do
      if m.robe then
        quad(s,top(i),top(i+1),edge(LAP,i+1),edge(LAP,i),o.apron,.6) quad(s,edge(LAP,i),edge(LAP,i+1),edge(FLAP,i+1),edge(FLAP,i),o.apron,.6)
      else quad(s,top(i),top(i+1),edge(FLAP,i+1),edge(FLAP,i),o.apron,.6) end
    end
    for d=-1,1,2 do bond(s,CHEST,2,d*3,.5,HIP,3.5,d*1.8,2,.65,.55,o.apron) end
  end
  if o.pauldron then
    s.node=CHEST
    for d=-1,1,2 do
      egg(s,0,d*5.5*w,-2,3,2.7,1.2,o.pauldron)
      egg(s,0,d*5.4*w,-.6,3.25,3,.56,0x393441)
      egg(s,0,d*5.4*w,.35,3.1,2.9,2.1,o.pauldron)
      dot(s,1,d*7*w,.7,0xffefcb,1.5,2)
      dot(s,2.6,d*6.6*w,0,gold,1)
    end
  end
  -- Arms, weapon and shield.
  local ar=(o.bones and .95 or 1.75)*(o.arm or 1)
  for i=0,1 do
    bond(s,ARM+i,0,0,0,FORE+i,0,0,0,ar*1.12,ar,arm)
    bond(s,FORE+i,0,0,0,HAND+i,0,0,0,ar,ar*.88,o.bracer or arm)
    if o.bracer or o.pauldron then s.node=FORE+i limb(s,0,0,0,m.arm*.63,0,0,ar*1.15,ar*.95,o.bracer or boots) end
    s.node=HAND+i
    ball(s,0,0,0,ar*1.05,o.glove or skin)
  end
  local kind=o.weapon
  m.ranged=kind=='bow' or kind=='cross'
  if kind then
    s.node=TOOL
    weapon(Rig,s,kind,0,0,0,1,0,0,o.metal or m.ranged and wood or nil,o.glow)
    if m.ranged then bond(s,NOCK,0,0,0,TOOL,6,0,0,.5,.45,bone) end
    if kind=='bow' then for d=-1,1,2 do bond(s,TOOL,-1.6,0,d*9,WIRE,0,0,0,.3,.3,bone) end end
  end
  if o.tip then
    -- The streak joins the last places of the blade.
    local c=o.glow and o.metal or 0xffefcd
    for j=0,7 do
      local a,b,u,v=TRAIL+j*2,TRAIL+j*2+2,1-j/8,1-(j+1)/8
      streak(s,{0,0,0,a,12*u},{0,0,0,b,12*v},{0,0,0,b+1,4*v},c)
      streak(s,{0,0,0,a,12*u},{0,0,0,b+1,4*v},{0,0,0,a+1,4*u},c)
    end
  end
  s.node=GUARD
  if o.kite then
    local function point(u,v,k) return {1.4-u*.32+k,-1+u*.95+k*.32,v} end
    local function layer(w,h,k,col)
      quad(s,point(-w,h,k),point(w,h,k),point(w,-2,k),point(-w,-2,k),col)
      tri(s,point(-w,-2,k),point(w,-2,k),point(0,-h-2,k),col)
    end
    layer(5.1,6.3,0,0xd09642) layer(4.45,5.6,.48,o.shield)
    local function branch(x,y,u,v)
      local a,b=point(x,y,.85),point(u,v,.85)
      limb(s,a[1],a[2],a[3],b[1],b[2],b[3],.35,.22,gold)
    end
    branch(0,-4,0,3.5)
    for d=-1,1,2 do branch(0,-1,2.65*d,1.8) branch(0,1,2.2*d,3.4) end
    for d=-1,1,2 do local p=point(d*3.6,4.6,.7) dot(s,p[1],p[2],p[3],gold,1) end
  elseif o.shield then
    egg(s,1.6,.6,0,1.3,4.6,5.4,o.shield) egg(s,2.3,.7,0,1.2,2.6,3.2,o.crest or gold)
  end
  -- Head.
  local hr=(o.head or 1)*(human and 2.78 or 3.35)
  s.node=CHEST
  egg(s,0,0,1.6,2.6,2.8,2.1,o.cloak or shirt)
  local function face(y)
    egg(s,0,y,0,hr*.95,hr*.92,hr*1.06,o.skull or skin)
    if o.tusk then egg(s,hr*.5,y,-1.6,hr*.79,hr*.82,hr*.63,skin) end
    if o.snout then egg(s,hr*.8,y,-1.2,hr*.55,hr*.55,hr*.42,o.snout) end
    for d=-1,1,2 do
      if o.bones or o.sockets then dot(s,hr,y+d*hr*.42,.3,ink,2,2,2) dot(s,hr,y+d*hr*.42,.1,o.eye or 0xff5a3c,3)
      else
        dot(s,hr*(human and .82 or .95),y+d*hr*.42,.4,o.eye or ink,2,2)
        if human then
          dot(s,hr*.77,y+d*hr*.45,1,0x5b3823,1.6,2)
          dot(s,hr*.74,y+d*hr*.22,-1.15,0x733629,1.6,2)
        end
      end
      if o.tusk then
        limb(s,hr*.83,y+d*hr*.2,1,hr*.62,y+d*hr*.79,1.55,.65,.44,skin)
        dot(s,hr*1.2,y+d*.9,-1.4,ink,1.2,2)
        limb(s,hr*.99,y+d*2,-2.6,hr*1.24,y,-2.7,.23,.34,0x371f1a)
        limb(s,hr,y+d*2.3,-2.4,hr*1.38,y+d*2.6,-.2,.89,.42,bone)
        dot(s,hr*.8,y+d*2.5,.3,ink,2,2,1)
        dot(s,hr*.87,y+d*2.4,.3,o.eye or gold,3)
      end
      if o.ear then limb(s,-.2,y+d*hr*.8,.2,-1.2,y+d*(hr+o.ear*.85),1.7,1.15,.25,skin) end
      if o.horn then
        limb(s,-.4,y+d*hr*.6,2.6,-1,y+d*hr*1.3,5,1.2,.9,o.horn) limb(s,-1,y+d*hr*1.3,5,.8,y+d*hr*1.15,8,.9,.35,o.horn)
      end
      if o.antler then
        local a=o.antler
        limb(s,-.5,y+d*2,3,-2,y+d*5,8,.9,.7,a) limb(s,-2,y+d*5,8,-1,y+d*8,13,.7,.4,a)
        limb(s,-1.6,y+d*4,6.4,3,y+d*6,9,.6,.4,a) limb(s,-2,y+d*5.4,9,2,y+d*8.5,11,.6,.35,a)
      end
    end
    if o.beard then egg(s,hr*.55,y,-hr*.8,hr*.55,hr*.7,hr*.8,o.beard) end
    if o.hair and not o.helm then
      egg(s,-1,y,1.3,hr*1.02,hr*1.06,hr*.95,o.hair)
      if o.long then egg(s,-hr*.75,y,-2.2,hr*.5,hr*.95,hr*1.15,o.hair) end
    end
  end
  s.node=HEAD
  if o.twin then face(-4.4) face(4.4) else face(0) end
  local h=o.helm
  local hc=o.helmc or steel
  if h=='hood' then
    egg(s,-1.1,0,.7,hr*1.16,hr*1.2,hr*1.2,hc) limb(s,-2,0,3,-5.5,0,1,2.2,.8,hc)
  elseif h=='cap' then egg(s,-.7,0,1.8,hr*1.12,hr*1.14,hr*.86,hc)
  elseif h=='helm' then
    egg(s,-.5,0,.25,hr*1.2,hr*1.18,hr*1.36,hc)
    egg(s,0,0,.36,hr*1.32,hr*1.31,.6,0x292936)
    egg(s,.1,0,1,hr*1.32,hr*1.3,.72,hc)
    egg(s,1,0,-1.1,hr,hr*1.13,hr*.87,hc)
    limb(s,3.4,-2.45,0,3.4,2.45,0,.62,.62,ink)
    limb(s,3.5,-2.6,.85,3.5,2.6,.85,.36,.36,hc)
    for d=-1,1,2 do
      for j=1,3 do dot(s,3.8-j*.3,d*j*.77,-1.7,ink,1,1,2) end
      dot(s,.5,d*3.8,-.65,gold,1)
      dot(s,2.15,d*3.35,0,ink,2)
    end
    limb(s,4,0,.5,4,0,-2.5,.32,.4,hc)
  elseif h=='great' then
    egg(s,-.3,0,.4,hr*1.2,hr*1.2,hr*1.3,hc)
    for i=-2,2 do dot(s,hr*1.15,i*.8,.2,ink,3) end
    for i=0,4 do egg(s,-1-i*1.3,0,5.4+sin(i*.8)*1.6,1.5,1.1,1.7,o.plume or 0xc93a3a) end
  elseif h=='dragon' then
    egg(s,-.4,0,.8,hr*1.18,hr*1.18,hr*1.14,hc)
    for d=-1,1,2 do limb(s,-1,d*3,3,-4,d*5.6,7,1.2,.4,bone) dot(s,hr*1.1,d*1.6,0,0xffd34a,3,2,1) end
  elseif h=='hat' then
    for i=0,7 do egg(s,-.5-i*.35,0,2.8+i*1.15,hr*(1.0-i*.115),hr*(1.0-i*.115),1.1,hc) end
    egg(s,-.2,0,2.3,hr*1.65,hr*1.65,.8,hc)
  elseif h=='brim' then egg(s,0,0,2.4,hr*1.6,hr*1.6,.8,hc) egg(s,-.2,0,3.4,hr*.95,hr*.95,2.2,hc)
  elseif h=='crown' then
    for i=0,7 do local a=i*pi/4 limb(s,cos(a)*3.5,sin(a)*3.5,2.6,cos(a)*4.1,sin(a)*4.1,i%2==0 and 7 or 4.6,.95,.45,hc,o.crownGlow) end
  end
  if o.wings then
    for i=0,1 do
      local d=1-2*i
      -- The inner node turns at the shoulder and the outer node turns at the first joint of the wing.
      local a,b1={0,0,0,WING+i},{-4,d*11,9,WING+i}
      local c1,c2,c3={-1,d*8,-8,WING+2+i},{0,d*1,-14,WING+2+i},{-2,d*5,-8,WING+i}
      tri(s,a,b1,c1,o.wings) tri(s,a,c1,c2,o.wings) tri(s,a,c2,c3,o.wings)
      bond(s,WING+i,0,0,0,WING+2+i,0,0,0,1.1,.9,shirt) bond(s,WING+2+i,0,0,0,WING+2+i,-1,d*8,-8,.9,.4,shirt)
    end
  end
  if o.tail then
    bond(s,HIP,-3,0,0,TAIL,0,0,0,1.5,1,o.tail) bond(s,TAIL,0,0,0,TAIL+1,0,0,0,1,.4,o.tail)
  end
  -- Where the hands rest, measured from the chest.
  local r={x=4,y=-6.6*w,z=15.5-m.sh,dx=.5,dy=-.1,dz=.85}
  local l={x=2,y=6.6*w,z=14-m.sh}
  if kind=='spear' then r.dx,r.dz=.12,1 elseif kind=='staff' then r.dx,r.dz=.1,1
  elseif kind=='sword' and not ride then r.x,r.y,r.z,r.dx,r.dy,r.dz=3.2,-6*w,14-m.sh,1,.23,-.44
  elseif kind=='axe' then r.x,r.y,r.dx,r.dz=8,-2,.11,.99 end
  if o.tusk and kind=='axe' then l.x,l.y,l.z,m.both=7,1,r.z-2,true end
  if o.shield then l.x,l.z=o.kite and 5.5 or 5,(o.kite and 19 or 18)-m.sh m.guard=true end
  if m.ranged then l.x,l.z=4,14-m.sh end
  m.r,m.l=r,l
  m.armed=kind and not m.ranged
  m.thrust=kind=='spear' or kind=='knife' or not kind
  m.heavy=kind=='double' or kind=='hammer' or kind=='staff'
end
-- Bend a limb of two bones in the upright plane. Return the middle joint and the end that the limb can reach.
local function bend(hx,hz,ax,az,a,b,side)
  local dx,dz=ax-hx,az-hz
  local d=max(1e-3,sqrt(dx*dx+dz*dz))
  local reach=(a+b)*.998
  if d>reach then dx,dz=dx*reach/d,dz*reach/d d=reach ax,az=hx+dx,hz+dz end
  d=max(d,abs(a-b)+.05)
  local u=(a*a-b*b+d*d)/(2*d)
  local h=sqrt(max(0,a*a-u*u))*side
  return hx+(dx*u-dz*h)/d,hz+(dz*u+dx*h)/d,ax,az
end
-- Place one arm on the chest. The elbow points back, outward and down.
local function reachOut(i,d,sy,x,y,z,a)
  local vx,vy,vz=x,y-sy,z+.6
  local D=max(.1,sqrt(vx*vx+vy*vy+vz*vz))
  local reach=2*a*.995
  if D>reach then vx,vy,vz=vx*reach/D,vy*reach/D,vz*reach/D D=reach end
  local ux,uy,uz=vx/D,vy/D,vz/D
  local px,py,pz=-.8,d*.5,-.4
  local k=px*ux+py*uy+pz*uz
  px,py,pz=px-k*ux,py-k*uy,pz-k*uz
  k=sqrt(max(0,a*a-D*D/4))/max(.05,sqrt(px*px+py*py+pz*pz))
  local ex,ey,ez=vx/2+px*k,sy+vy/2+py*k,-.6+vz/2+pz*k
  aim(ARM+i,CHEST,0,sy,-.6,ex,ey-sy,ez+.6)
  aim(FORE+i,CHEST,ex,ey,ez,vx-ex,sy+vy-ey,vz-.6-ez)
  spot(HAND+i,CHEST,vx,sy+vy,vz-.6)
end
-- The path of a cut. The hand moves on an arc around the shoulder, so the blade never passes through the body.
local function chop(r,w,wind,hit,follow)
  local rest=1-wind-hit-follow
  local x,z=r.x,r.z+.6
  local a=rest*atan2(z,x)+2.2*wind-.28*hit-1.15*follow
  local q=rest*sqrt(x*x+z*z)+8*wind+11.2*hit+9.8*follow
  local b=rest*atan2(r.dz,r.dx)+2.55*wind-.13*hit-.8*follow
  return q*cos(a),rest*r.y-7*w*wind-2*hit+3*follow,q*sin(a)-.6,cos(b),rest*r.dy-.22*wind+.14*hit+.63*follow,sin(b)
end
local pleatX,pleatY={},{}
for i=0,PLEATS-1 do pleatX[i],pleatY[i]=cos(i*TAU/PLEATS),sin(i*TAU/PLEATS) end

local function moveHuman(s,p)
  local m,o=s.m,s.o
  local w,scale,T=m.w,m.leg,m.sh-m.hip
  local t,run,time=p.step,min(1,p.run),p.time
  local wind,hit,follow=p.wind,p.hit,p.follow
  local act=wind+hit+follow
  local rest=1-act
  local low,fall,ride,fly=p.low,p.fall,p.ride,p.fly
  local tuck=not ride and p.roll>0 and p.roll<1 and min(1,7*p.roll,5*(1-p.roll)) or 0
  if fall>0 then joint(ROOT,ROOT,15*fall,0,3.6*fall,0,-pi/2*fall,0) end
  -- A roll turns the body around the centre of the ball that it makes.
  if tuck>0 then joint(ROOT,ROOT,5*tuck,0,11.5-2*tuck,0,TAU*p.roll,0) spot(ROOT,ROOT,-6*tuck,0,-11.5) end
  local gait=(ride or fly) and 0 or p.pace*(1-tuck)*(1-fall)
  local c,q=cos(TAU*t),sin(TAU*t)
  local swing=c*gait
  local breath=sin(TAU*time)*(1-gait)*(1-fall)
  local beat=2*TAU*t
  -- The body is lowest while one leg carries the weight of a runner, and highest there for a walker.
  local bob=-gait*((1-run)*(.75+.4*cos(beat))+run*(1.35+1.15*cos(beat-1.63)))*scale
  local hip=m.hip+bob-(.7*wind+1.1*hit+1.5*follow)*(1-.5*gait)-3.2*low-.25*(1-gait)-5*tuck
  local lean=(.03+.17*run)*gait+.34*low-.1*wind+.2*hit+.26*follow+1.2*tuck+(ride and .2*p.pace*run or 0)
  local fx=(o.lean or 0)-(1.6*wind-2.6*hit-1.7*follow)*(ride and .6 or 1)
  local sway=(1-run)*.55*q*gait
  local tilt=-(.05-.02*run)*q*gait
  local turn=m.ranged and -.6*act or .6*follow+.38*hit-.5*wind
  local hips=-(.1+.07*run)*swing+turn*.3
  local twist=(.12+.16*run)*swing+turn
  local px=fx*.35
  joint(HIP,ROOT,px,sway,hip,hips,lean*.35,tilt)
  joint(GUT,ROOT,fx*.5+T*.29*sin(lean),sway*.8,hip+T*.29,twist*.4,lean*.7,tilt*.5)
  joint(CHEST,ROOT,fx+T*sin(lean),sway*.5,hip+T*cos(lean)+.3*breath,twist,lean,-tilt)
  joint(HEAD,CHEST,.6+(o.lean or 0)*.5+3*tuck,0,5.1+.12*breath-2.1*tuck,p.gaze-twist*.75,-lean*.72+1.35*tuck-.12*hit+.03*breath-(m.human and .17 or 0),tilt)
  -- Legs.
  local kl,kr,fl,fr=0,0,0,0
  for i=0,1 do
    local d=1-2*i
    local u=t+i*.5
    local a,b=legs.walk,legs.run
    local x=(curve(a.x,u)*(1-run)+curve(b.x,u)*run)*scale
    local z=(curve(a.z,u)*(1-run)+curve(b.z,u)*run)*scale
    local foot=(curve(a.p,u)*(1-run)+curve(b.p,u)*run)*gait
    -- A long robe shortens the steps.
    if m.robe then x,z,foot=x*.84,z*.55,foot*.5 end
    x=px+x*gait-d*(2+1.6*act+1.3*hit)*(1-gait)
    z=1.8+max(0,z)*gait
    local hx,hy,y=px-d*2.4*w*sin(hips),sway+d*2.4*w,sway*.3+d*2.7*w
    if tuck>0 then x,z,foot=x+(3.2-x)*tuck,z+(hip-3.4-z)*tuck,.3*tuck end
    if fall>0 then x,z,foot=x*(1-fall)+(d-1)*.9*fall,z+.4*fall,foot+.6*fall y=y+d*1.5*fall end
    if fly then x,z,foot=x*.4-3.2+d*.6*breath,3.4+d*.7,.9 end
    if ride then x,y,z,foot=.6,d*6.3,hip-8.3,-.12 end
    local kx,kz
    kx,kz,x,z=bend(hx,hip,x,z,m.thigh,m.shin,1)
    local ky=hy+(y-hy)*.6+(ride and d*1.4 or d*.15)
    spot(THIGH+i,ROOT,hx,hy,hip)
    joint(SHIN+i,ROOT,kx,ky,kz,0,atan2(kx-x,kz-z),0)
    joint(FOOT+i,ROOT,x,y,z,d*.12,foot,0)
    if i==0 then kl,fl=kx,x else kr,fr=kx,x end
  end
  if m.robe then
    -- The cloth follows the knees and the shoes. The side with the front leg swings forward.
    local a,b=(fl+fr)*.5,(fl-fr)*.5
    local f,g=(kl+kr)*.5,(kl-kr)*.5
    local wide,side=abs(b)*.5,abs(g)*.4
    local lift=.35*abs(b)
    for i=0,PLEATS-1 do
      local x,y,e=pleatX[i],pleatY[i],(i%2)*.48
      local r=5.5*w+e
      spot(HEM+i,ROOT,a*.6+x*(r+wide)+y*b*.55,sway*.4+y*r,1.9+lift*.25*(1-x)+.25*sin(TAU*time+i))
      r=4.7*w+e
      spot(HEM+PLEATS+i,ROOT,f*.75+x*(r+side)+y*g*.7,sway*.6+y*r,hip*.5)
    end
    -- An apron lies on the robe.
    if m.apron then
      for i=0,6 do
        local x,y,r,q=cos((i-3)*pi/10),sin((i-3)*pi/10),4.7*w+.9,5.5*w+.9
        local kx,ky=f*.75+x*(r+side)+y*g*.7,sway*.6+y*r
        spot(LAP+i,ROOT,kx,ky,hip*.5)
        spot(FLAP+i,ROOT,kx*.35+.65*(a*.6+x*(q+wide)+y*b*.55),ky*.35+.65*(sway*.4+y*q),hip*.175+1.3)
      end
    end
  elseif m.apron then
    for i=0,6 do
      local a=(i-3)*pi/10
      local r=(5.7+(i+1)%2*.32)*w
      local y=sin(a)*r
      local side=.5+y/(9*w)
      local leg=(kr+(kl-kr)*side-px)*.85
      spot(FLAP+i,HIP,max(cos(a)*r*.86,leg+2.1),y,-6.5)
    end
  end
  if o.cloak then
    -- The cloak hangs from the shoulders and streams out behind a runner.
    local speed=ride and p.pace*(.35+.55*min(1,p.run*.6)) or gait*(.28+.72*run)
    local flow=min(1,speed+.3*(hit+follow)+.5*tuck)
    local back,drop=3.6+12*flow,20-7*flow*flow
    local cx,cz=fx+T*sin(lean),hip+T*cos(lean)
    local low1=fall>0 and 1-.55*fall or 1
    for j=0,4 do
      local u=j*.25
      local v=u*u
      for i=-3,3 do
        local wave=sin(2*TAU*t-4.6*u+i*.9)*flow*1.5+sin(TAU*time-2.4*u+i*1.2)*.45
        -- The edges reach around the body, and they are shorter than the middle.
        local e=i*i/9
        local x=-2.2+e*(1+1.6*u)-u*back*low1-sin(u*pi)*(.6+1.5*flow)+wave*u
        local y=i*(1.25+u*(1-.18*e))+(swing*1.2+wave*.35)*u-turn*2.4*u
        local z=.5-u*(drop+i%2*.5-2.6*e*u)+sin(u*pi)*2.2*flow+wave*.6*v
        -- Keep the hem above the ground.
        spot(FOLD+j*7+i+3,ROOT,cx+x-y*sin(twist)*(1-u),sway*.5+y,max(cz+z,1.2))
      end
    end
  end
  -- Arms. A free arm swings against the leg on its side.
  local r,l,arm=m.r,m.l,m.arm
  local sy=5.3*w
  local wide=sy+.5
  local big=.42+.4*run
  local bent=.42+1.1*run*gait
  local fore=-.06-.1*run*gait
  local a,b=fore+big*swing,bent+.28*max(0,swing)
  local rx,ry,rz=arm*(sin(a)+sin(a+b)),-wide+1.7*max(0,sin(a))*run,-.6-arm*(cos(a)+cos(a+b))+.15*breath
  a,b=fore-big*swing,bent+.28*max(0,-swing)
  local lx,ly,lz=arm*(sin(a)+sin(a+b)),wide-1.7*max(0,sin(a))*run,-.6-arm*(cos(a)+cos(a+b))+.15*breath
  local dx,dy,dz=r.dx,r.dy,r.dz
  if m.armed then rx,ry,rz=r.x+2.3*swing,r.y,r.z+.5*abs(swing)+1.2*run*gait+.15*breath dz=dz+.12*swing end
  if m.both then lx,ly,lz=rx-1,l.y,rz-2
  elseif m.guard then lx,ly,lz=l.x-.9*swing,l.y,l.z+.4*abs(swing)+.15*breath
  elseif m.ranged then lx,ly,lz=l.x-1.6*swing,l.y,l.z+.8*run*gait end
  if ride then
    if not m.guard and not m.ranged then lx,ly,lz=6,2.2,-9.6 end
    if not m.armed then rx,ry,rz=6,-2.2,-9.6 end
  end
  if act>0 then
    if m.ranged then
      lx,ly,lz=rest*lx+9*(wind+hit)+8*follow,rest*ly+wind+hit+2*follow,rest*lz-3*follow
      rx,ry,rz=rest*rx-hit+2*follow,rest*ry-2*wind-3*hit-4*follow,rest*rz-4*follow
    else
      -- A blow can start while the hands come back from a spell. cast is the part of the spell in the pose.
      local cast=o.cast and 1 or p.cast or 0
      local x,y,z=rest*rx+2*wind+8*hit+6*follow,rest*ry-5*wind-4*hit-4*follow,rest*rz+7*wind+2*hit-2*follow
      local a,b,c=rest*lx+2*wind+8*hit+6*follow,rest*ly+5*wind+4*hit+4*follow,rest*lz+7*wind+2*hit-2*follow
      local u,v,q=rest*dx+.3*wind+.6*hit+.45*follow,dy,rest*dz+act
      if m.thrust then
        -- Keep the point level as the hand pulls back, then drive it straight ahead.
        rx,ry,rz=rest*rx-3*wind+10.5*hit+7*follow,rest*ry-5*wind-1.5*hit-2*follow,rest*rz-5*wind-4*hit-5*follow
        dx,dy,dz=rest*dx+act,rest*dy+.2*wind+.06*(hit+follow),rest*dz+.12*wind-.08*hit-.15*follow
        if o.weapon=='spear' then lx,ly,lz=rest*lx+5*wind+6*hit+5*follow,rest*ly-3*wind-2*hit-2*follow,rest*lz-4*(wind+hit)-5*follow end
      else
        rx,ry,rz,dx,dy,dz=chop(r,w,wind,hit,follow)
        if m.heavy or m.both then lx,ly,lz=lx*rest+(rx-2*dx)*act,ly*rest+(ry-2*dy)*act,lz*rest+(rz-2*dz)*act end
      end
      rx,ry,rz,dx,dy,dz=rx+(x-rx)*cast,ry+(y-ry)*cast,rz+(z-rz)*cast,dx+(u-dx)*cast,dy+(v-dy)*cast,dz+(q-dz)*cast
      lx,ly,lz=lx+(a-lx)*cast,ly+(b-ly)*cast,lz+(c-lz)*cast
    end
    if m.guard then lx,ly,lz=lx+wind-2*hit,ly+hit*2,lz+2*wind-1.5*follow end
    -- The hands keep their direction while the shoulders turn.
    local e,f=cos(turn*act),sin(turn*act)
    rx,ry,dx,dy,lx,ly=rx*e+ry*f,ry*e-rx*f,dx*e+dy*f,dy*e-dx*f,lx*e+ly*f,ly*e-lx*f
  end
  if o.reach then lx,rx,lz,rz=lx+o.reach,rx+o.reach,lz+3,rz+3 end
  if tuck>0 then
    lx,ly,lz=lx+(4.5-lx)*tuck,ly+(3-ly)*tuck,lz+(-7-lz)*tuck
    if not m.armed then rx,ry,rz=rx+(4.5-rx)*tuck,ry+(-3-ry)*tuck,rz+(-7-rz)*tuck end
  end
  if fall>0 then
    lx,ly,lz=lx*(1-fall)-1.2*fall,ly+(9.5-ly)*fall,lz+(-6-lz)*fall
    rx,ry,rz=rx*(1-fall)-1.2*fall,ry+(-9-ry)*fall,rz+(-7.5-rz)*fall
    dx,dy,dz=dx+(-.05-dx)*fall,dy+(-.6-dy)*fall,dz+(-1-dz)*fall
  end
  reachOut(0,1,sy,lx,ly,lz,arm)
  reachOut(1,-1,-sy,rx,ry,rz,arm)
  if m.ranged then
    aim(TOOL,CHEST,lx,ly,lz,cos(turn*act),-sin(turn*act),fall>0 and -.5*fall or 0)
    local pull=min(1,wind*1.4)
    Z[NOCK]=wind>.2 and 1 or 0
    spot(NOCK,CHEST,rx,ry+1,rz)
    spot(WIRE,TOOL,-1.6,0,0)
    if pull>0 then
      local e,f=cos(turn*act),sin(turn*act)
      spot(WIRE,CHEST,(lx-1.6*e)*(1-pull)+rx*pull,(ly+1.6*f)*(1-pull)+(ry+1)*pull,lz*(1-pull)+rz*pull)
    end
  elseif m.armed then aim(TOOL,CHEST,rx,ry,rz,dx,dy,dz) end
  if m.guard then joint(GUARD,CHEST,lx,ly,lz,-twist*.6,-lean*.8,0) end
  if o.tip then
    if p.trail>0 then
      -- The streak turns with the hands, so it starts at the blade.
      local e,f=cos(turn*act),sin(turn*act)
      for j=0,8 do
        local x,y,z,a,b,c=chop(r,w,p.past[j*3],p.past[j*3+1],p.past[j*3+2])
        local l=o.tip/sqrt(a*a+b*b+c*c)
        x,y,a,b,c=x*e+y*f,y*e-x*f,(a*e+b*f)*l,(b*e-a*f)*l,c*l
        spot(TRAIL+2*j,CHEST,x+a,y+b,z+c)
        spot(TRAIL+2*j+1,CHEST,x+a*.45,y+b*.45,z+c*.45)
      end
    else for j=0,7 do Z[TRAIL+2*j]=0 end end
  end
  if o.wings then
    local big=fly and .5 or .1+.1*gait
    local beat=sin(TAU*time)
    for i=0,1 do
      local d=1-2*i
      joint(WING+i,CHEST,-2,d*2,0,d*.12*act,0,d*(.08+big*beat+.35*wind-.3*hit-1.1*fall))
      joint(WING+2+i,WING+i,-4,d*11,9,0,0,d*(big*.7*sin(TAU*time-1.1)-.1*act))
    end
  end
  if o.tail then
    local a=sin(TAU*time*.5+1)*1.2
    spot(TAIL,HIP,-8,swing*2+a*.6,-6) spot(TAIL+1,HIP,-12,swing*3+a*1.6,-3)
  end
end
M.human={build=buildHuman,move=moveHuman}

-- An animal with four legs --------------------------------------------------------
-- The four legs follow the order hind left, hind right, front left, front right.
local TRUNK,RUMP,FRONT,NECK,SKULL,MANE=1,2,3,4,5,6
local UPPER,LOWER,PAW,BRUSH=8,12,16,20
local function buildBeast(s,o)
  local m=s.m
  local L,R,H=o.len or 9,o.girth or 4,o.leg or 8
  local c,belly=o.c,o.belly or o.c
  local horse=o.tail=='hair'
  local lr=o.lr or 1.5
  m.L,m.R,m.H,m.horse,m.size=L,R,H,horse,o.k or 1
  m.z=H+R*.5
  -- The lower joint is the wrist of a front leg and the heel of a hind leg.
  m.foot=horse and 2.5 or 1.1
  m.lower=horse and H*.36 or H*.47
  m.upper=m.z-m.foot-m.lower+.1
  m.hop=o.ears=='long'
  for l=0,3 do
    local i,d=l<2 and -1 or 1,l%2==0 and 1 or -1
    bond(s,UPPER+l,0,0,0,LOWER+l,0,0,0,lr*1.35,lr,o.legs or c)
    if horse then
      s.node=UPPER+l
      egg(s,0,-d*R*.12,-1.6,2.9,2.2,4.9,c)
      bond(s,LOWER+l,0,0,0,PAW+l,0,0,0,1.18,.86,o.mane2)
      s.node=LOWER+l
      limb(s,0,0,-m.lower*.52,0,0,-m.lower,.94,1,o.sock)
      s.node=PAW+l
      limb(s,0,0,0,.55,0,-1.3,.95,1.05,o.sock)
      egg(s,.95,0,-1.75,1.5,1.25,.8,0x332829)
    else
      bond(s,LOWER+l,0,0,0,PAW+l,0,0,0,lr,lr*.9,o.sock or o.legs or c)
      s.node=PAW+l
      if o.tail=='bush' then egg(s,.6,0,-.1,1.65,1.1,.9,belly) else egg(s,.35,0,-.2,lr*1.15,lr*.95,lr*.75,o.sock or o.legs or c) end
    end
  end
  if horse then
    -- The croup is round, the chest is deep and the belly rises to the flank.
    bond(s,RUMP,0,0,.15,FRONT,-.5,0,-.1,R*.8,R*.93,c)
    s.node=RUMP egg(s,.2,0,.3,R*1.3,R*1.02,R*1.08,c)
    s.node=FRONT egg(s,-.4,0,-.3,R*1.32,R*.98,R*1.2,c)
  else bond(s,RUMP,0,0,o.rump or 0,FRONT,0,0,o.hump or 0,R*(o.hind or 1),R*(o.front or 1.05),c) end
  if o.tail=='bush' then
    for i=-1,1,2 do
      s.node=i<0 and RUMP or FRONT
      egg(s,0,0,-.75,R*1.08,R*1.07,R*1.29,c)
      for j=0,18 do
        local a=j*.39-3.3
        local t=R*.92-(j%4)*.71
        for d=-1,1,2 do limb(s,a,d*R*.72,t,a-1.2,d*R*.92,t-1,.72,.44,j%3==1 and belly or o.crest or c) end
      end
    end
  end
  s.node=TRUNK
  if belly~=c then egg(s,0,0,-R*.45,L*.75,R*.75,R*.62,belly) end
  if o.wool then for i=-2,2 do for d=-1,1 do ball(s,i*L*.32,d*R*.55,R*.45-abs(d)*1.2+(i%2)*.5,R*.62,o.wool) end end end
  -- Neck and head.
  local nx,nz=o.neck or 4,o.neckz or 3
  local nr=o.nr or R*.62
  bond(s,NECK,-1,0,0,SKULL,0,0,0,nr*1.2,nr,o.mane or c)
  if horse then
    -- The mane starts on the neck, and its ends hang from a node of their own.
    for i=0,12 do
      local u=i/12
      local x,y,t=-2.8+(nx+.9)*u,2+i%3*.19,2.3+nz*u
      bond(s,NECK,x,0,t,MANE,x-1,y,t-3.8+i%3*.46,1.32,.38,i%4==0 and c or o.crest)
    end
  elseif o.crest then
    s.node=NECK
    for i=0,9 do
      local u=i/9
      local x,top=-2+nx*u,nz*u+R*.78
      limb(s,x,0,top,x-2-i%2,0,top+1,1.45,.45,o.crest)
      for d=-1,1,2 do limb(s,x,d,top,x-2,d*R*.83,top-R*.95,1.2,.6,i%3==0 and o.crest or c) end
    end
  end
  local hr=o.head or 3
  local nose,muzzle=hr*(o.snout or 1.7),-hr*(horse and 1.14 or .45)
  s.node=SKULL
  egg(s,hr*.3,0,0,hr*1.05,hr*.88,hr*.92,o.face or c)
  limb(s,hr*.7,0,-hr*.25,nose,0,muzzle,hr*.62,hr*.45,o.muzzle or o.face or c)
  if horse then egg(s,nose,0,muzzle,1.4,1.6,1.5,o.crest) end
  dot(s,nose+hr*.4,0,muzzle+hr*.1,o.nose or ink,2,1,1)
  for d=-1,1,2 do
    dot(s,hr*.95,d*hr*.55,hr*.3,o.eye or ink,2.4)
    if o.ears=='long' then limb(s,-.5,d*hr*.4,hr*.7,-2,d*hr*.6,hr*2.4,.95,.7,c)
    elseif o.ears=='round' then ball(s,-hr*.2,d*hr*.75,hr*.8,hr*.36,c)
    elseif o.ears=='flop' then limb(s,0,d*hr*.8,hr*.4,-.6,d*hr*1.5,-hr*.1,1,.7,c)
    else limb(s,-.2,d*hr*.5,hr*.6,-.5,d*hr*.75,hr*(horse and 1.65 or 1.5),hr*.26,.2,c) end
    if o.horn=='antler' then
      limb(s,-.5,d*1.2,hr*.8,-2,d*4,7,.8,.6,bone) limb(s,-2,d*4,7,-1,d*5.6,11,.6,.4,bone)
      limb(s,-1.6,d*3.2,5.4,2.4,d*4.6,8,.55,.4,bone)
    elseif o.horn=='bull' then limb(s,0,d*hr*.8,hr*.6,0,d*hr*1.7,hr*.9,1,.8,bone) limb(s,0,d*hr*1.7,hr*.9,1.4,d*hr*1.8,hr*1.9,.8,.35,bone)
    elseif o.horn=='ram' then limb(s,-.5,d*hr*.7,hr*.7,-2.4,d*hr*1.3,hr*.2,1.2,1,0xc9b48a) limb(s,-2.4,d*hr*1.3,hr*.2,.2,d*hr*1.5,-hr*.7,1,.5,0xc9b48a) end
    if o.tusk then limb(s,hr*1.3,d*1.5,-hr*.7,hr*1.7,d*2.3,hr*.2,.7,.35,bone) end
  end
  -- Tail.
  if o.tail=='bush' then
    bond(s,RUMP,-L*.2,0,R*.3,BRUSH,0,0,0,1.55,2.2,o.tailc or c)
    bond(s,BRUSH,0,0,0,BRUSH+1,0,0,0,2,.45,o.crest or belly)
  elseif horse then
    for j=-2,2 do
      bond(s,RUMP,-L*.25,0,R*.62,BRUSH,j*.25,j*.53,0,.93,.78,o.mane2)
      bond(s,BRUSH,j*.25,j*.53,0,BRUSH+1,j*.25,j*.53,j*.7,.84,.22,o.mane2)
    end
  elseif o.tail=='thin' then
    bond(s,RUMP,-L*.2,0,0,BRUSH,0,0,0,.9,.7,o.tailc or c) bond(s,BRUSH,0,0,0,BRUSH+1,0,0,0,.7,.4,o.tailc or c)
  elseif o.tail=='tuft' then s.node=RUMP ball(s,-L*.35,0,R*.6,1.7,o.tailc or bone) end
  if o.saddle then
    local strap=0x361e17
    s.node=TRUNK
    egg(s,-.5,0,R*.87,4.7,R*.94,1.7,o.saddle)
    for d=-1,1,2 do
      local y=d*R
      box(s,-.8,y,1.6,8.2,.8,4.8,0x66311d)
      box(s,-.8,y+d*.46,-.5,8.3,.4,.55,0xd09b55)
      limb(s,0,y,3.2,0,y+d*.8,-R,.67,.5,strap)
      box(s,-3.3,y+d*.7,1,3.4,1.5,3.5,o.saddle)
      dot(s,-3.3,y+d*1.5,1,gold,2,2,2)
      bond(s,SKULL,0,d*hr*.82,2,SKULL,nose,d*1.5,muzzle,.42,.45,strap)
      bond(s,SKULL,nose,d*1.5,muzzle,TRUNK,L*.7-1,y,1,.32,.34,strap)
      limb(s,L*.7-1,y,1,0,y,3.2,.34,.38,strap)
      s.node=SKULL ball(s,nose,d*1.5,muzzle,.59,gold) s.node=TRUNK
    end
    bond(s,SKULL,nose,-1.5,muzzle,SKULL,nose,1.5,muzzle,.63,.63,strap)
  end
  if o.flame then
    for i=0,4 do local u=i/4 bond(s,NECK,-2+nx*u,0,3+nz*u,MANE,-5+nx*u,0,7+nz*u,1.4,.4,i%2==0 and 0xff7a2a or 0xffc93c,true) end
  end
end

local function moveBeast(s,p)
  local m,o=s.m,s.o
  local L,R,H,horse=m.L,m.R,m.H,m.horse
  local t,gait,run,time=p.step,p.pace*(1-p.fall),min(2,p.run),p.time
  local wind,hit,follow,fall=p.wind,p.hit,p.follow,p.fall
  if m.hop then run=2 end
  local g=run<1 and 0 or 1
  local u=run-g
  -- The weight of each gait.
  local slow,mid,fast=max(0,1-run),1-abs(run-1),max(0,run-1)
  local breath=sin(TAU*time)*(1-gait)*(1-fall)
  local leg=m.z-m.foot
  if fall>0 then joint(ROOT,ROOT,0,m.z*.55*fall,R*.95*fall,0,0,pi*.48*fall) end
  -- A walk and a trot rise twice in each stride. A gallop rises once, when no foot touches the ground.
  local wave=TAU*t
  local bob=leg*gait*(slow*(-.035-.012*cos(2*wave-1))+mid*(-.05-.035*cos(2*wave-2.6))+fast*(-.07+.075*cos(wave-5.4)))
  local pitch=gait*(slow*.012*sin(2*wave)+mid*.015*sin(2*wave+1)+fast*.135*sin(wave-1.1))
  -- The back of a runner bends: the hind legs reach under the body while the body flies.
  local arch=gait*fast*cos(wave-5.6)
  local lung=-2*wind+4*hit+follow
  local z=m.z+bob+.18*breath-.6*wind-.5*hit
  pitch=pitch-.1*wind+.09*hit
  joint(TRUNK,ROOT,lung*.4,0,z,gait*slow*.03*sin(wave),pitch,gait*slow*.035*sin(wave+.6))
  joint(RUMP,TRUNK,-L*.6+arch*.7,0,-abs(arch)*.35,0,-arch*.12,0)
  joint(FRONT,TRUNK,L*.55-arch*.3,0,.12*breath,0,arch*.1,0)
  -- The neck balances the front legs.
  local nod=gait*(slow*.085*sin(2*wave+2.6)+mid*.02*sin(2*wave)-fast*.12*sin(wave-1.5))-.13*wind+.24*hit+.08*follow
  if horse then nod=nod+gait*(.05*mid+.2*fast) end
  nod=nod+.015*breath+.35*fall
  joint(NECK,TRUNK,L*.7+lung*.35-arch*.4,0,(o.hump or 0)+R*.3,0,nod,0)
  joint(SKULL,NECK,o.neck or 4,0,(o.neckz or 3)+.12*breath,0,-nod*.7-pitch*.6+.18*hit-gait*fast*(horse and .12 or .05),0)
  -- Legs.
  local cp,sp=cos(pitch),sin(pitch)
  local a,b=paws[g],paws[min(2,g+1)]
  local ba,bb=beats[g],beats[min(2,g+1)]
  for l=0,3 do
    local i,d=l<2 and -1 or 1,l%2==0 and 1 or -1
    local beat=ba[l+1]+(bb[l+1]-ba[l+1])*u
    if m.hop then beat=l<2 and 0 or l==2 and .42 or .48 end
    local v=t-beat
    local x=(curve(a.x,v)+(curve(b.x,v)-curve(a.x,v))*u)*leg*gait
    local h=max(0,curve(a.z,v)+(curve(b.z,v)-curve(a.z,v))*u)*leg*gait
    -- Stand with the feet a little apart.
    local rest=(i*d*.12*(1-wind-hit)+(i<0 and -.04 or .02))*leg*(1-gait)
    local hx,hy=i*L*.68+(i<0 and arch*1.6 or -arch*.7),d*R*.62
    local hz=z-hx*sp
    hx=hx*cp+lung*.4
    x,h=i*L*.68+rest+x+lung*.12,m.foot+h
    if fall>0 then x,h=x+i*2.2*fall,h+(d>0 and 1.8 or .4)*fall end
    local kx,kz
    -- A front leg folds its wrist forward. A hind leg folds its heel back.
    kx,kz,x,h=bend(hx,hz,x,h,m.upper,m.lower,i<0 and -1 or 1)
    joint(UPPER+l,ROOT,hx,hy,hz,0,atan2(hx-kx,hz-kz),0)
    joint(LOWER+l,ROOT,kx,d*R*.68,kz,0,atan2(kx-x,kz-h),0)
    -- The hoof trails while the leg swings, and turns forward again before it lands.
    local duty=slow*.62+mid*.42+fast*.2
    v=v-floor(v)
    local e=max(0,(v-duty)/(1-duty))
    joint(PAW+l,ROOT,x,d*R*.7,h,0,gait*min(1,(h-m.foot)/(leg*.16))*(1-e*e)*(horse and 1.35 or .8),0)
  end
  -- Mane and tail follow the air.
  if horse then
    local flow=gait*(.12*slow+.4*mid+fast)
    local w1,w2=sin(2*wave)*flow*.5+sin(TAU*time)*.2,sin(wave*2-1.6)*flow+sin(TAU*time-1.2)*.5
    spot(MANE,NECK,-1.7*flow,.8*flow+w1*.5,2.1*flow+w1)
    spot(BRUSH,RUMP,-L*.6-1.6-3.4*flow,gait*slow*sin(wave)*1.3+w1,-4.6+4.4*flow+w1*.8)
    spot(BRUSH+1,RUMP,-L*.6-3-9*flow,gait*slow*sin(wave-.7)*1.9+w2*.9,-10.2+8.6*flow+w2*1.4)
  else
    local w1,w2=sin(wave)*gait*1.5+sin(TAU*time)*.4,sin(wave-.8)*gait*2.2+sin(TAU*time-1)*.9
    local lift=gait*fast
    if o.tail=='bush' then
      spot(BRUSH,RUMP,-L*.4-4,w1,(o.rump or 0)-2+3*lift)
      spot(BRUSH+1,RUMP,-L*.4-8,w2,(o.rump or 0)-3.5+5*lift+w1*.3)
    else
      spot(BRUSH,RUMP,-L*.4-6,w1*1.3,(o.rump or 0)-2+2*lift)
      spot(BRUSH+1,RUMP,-L*.4-11,-w2,(o.rump or 0)-3+3.5*lift)
    end
  end
  if o.flame then spot(MANE,NECK,sin(TAU*time*3)*.7-gait*run,sin(TAU*time*2)*.6,cos(TAU*time*4)*.8) end
end
M.beast={build=buildBeast,move=moveBeast}

-- Creatures without a common skeleton ------------------------------------------------
local BODY=1
local function topple(p,x,z) if p.fall>0 then joint(ROOT,ROOT,x*p.fall,0,z*p.fall,0,-pi/2*p.fall,0) end end
M.slime={build=function(s,o)
  s.m.size=o.k or 1
  s.node=BODY
  egg(s,0,0,5,8,8,6,o.c)
  s.node=BODY+1
  ball(s,-2,2,6,2.6,o.core or 0xf4ffd2,true)
  for d=-1,1,2 do dot(s,8,d*2.6,6,ink,3,2,2) end
  dot(s,8,0,4,ink,3,2,1)
end,move=function(s,p)
  -- The body presses down, jumps and lands again in each step.
  local a=TAU*p.step
  local q=1+p.pace*.24*sin(a-.9)+.05*sin(TAU*p.time)*(1-p.pace)-.26*p.wind+.3*p.hit+.05*p.follow
  q=q*(1-p.fall)+.32*p.fall
  local r=1/sqrt(q)
  for n=BODY,BODY+1 do
    spot(n,ROOT,-1.5*p.wind+5*p.hit+2*p.follow,0,p.pace*3.2*max(0,sin(a))^1.5)
    stretch(n,r,r,q)
  end
  if p.fall>.3 then Z[BODY+1]=0 end
end}
local LEG,TOE,STING,CLAW=8,16,24,31
M.spider={build=function(s,o)
  s.m.size=o.k or 1
  for l=0,7 do
    local d=l<4 and 1 or -1
    bond(s,BODY,2,d*1.5,0,LEG+l,0,0,0,1.1,.9,o.leg or o.c) bond(s,LEG+l,0,0,0,TOE+l,0,0,0,.9,.5,o.leg or o.c)
  end
  s.node=BODY+1
  egg(s,-6,0,2,6.2,5.4,5,o.c) egg(s,-7,0,5,3,2.4,2.6,o.mark or 0xd94f4f)
  s.node=BODY
  egg(s,3,0,.6,3.8,3.4,3,o.c)
  for i=0,3 do dot(s,7,(i-1.5)*1.3,1.4,o.eye or 0xff4949,3) end
  if o.sting then
    bond(s,BODY+1,-10,0,3,STING,0,0,0,1.6,1.5,o.c)
    for i=0,4 do bond(s,STING+i,0,0,0,STING+i+1,0,0,0,1.6,1.4,o.c) end
    bond(s,STING+5,0,0,0,STING+6,0,0,0,1.3,.4,o.mark)
    for d=-1,1,2 do
      local n=d>0 and CLAW or CLAW+1
      bond(s,BODY,5,d*3,0,n,0,0,0,1.3,1.4,o.c) s.node=n egg(s,2,-d,0,2.8,1.8,1.6,o.c)
    end
  end
end,move=function(s,p)
  local o=s.o
  local lung=-2*p.wind+3*p.hit+p.follow
  local z=6+.3*sin(2*TAU*p.step)*p.pace+.25*sin(TAU*p.time)*(1-p.pace)-1.4*p.wind
  z=z*(1-p.fall)+2.4*p.fall
  spot(BODY,ROOT,lung,0,z)
  joint(BODY+1,ROOT,lung*.5,0,z,0,-.12*p.wind+.1*p.hit,0)
  for l=0,7 do
    local i,d=l%4,l<4 and 1 or -1
    local a=(i-1.5)*.55
    -- Each leg moves with the second leg after it and against its neighbours.
    local u=p.step+(i%2==(d>0 and 0 or 1) and 0 or .5)
    u=u-floor(u)
    local x=u<.55 and 1-u/.275 or -1+(u-.55)/.225
    local h=u<.55 and 0 or sin((u-.55)/.45*pi)*3*p.pace
    x=x*p.pace*3.4
    local up=i==3 and 6*p.wind or 0
    local fold=1-.5*p.fall
    local tx,ty=sin(a)*14*fold+x+lung*.4,d*(cos(a)*11+3)*fold
    spot(LEG+l,ROOT,sin(a)*8+x*.6+lung*.7,d*(cos(a)*7+2),z+4+h*.7+up-p.fall*2)
    spot(TOE+l,ROOT,tx,ty,.6+h+up+p.fall*4)
  end
  if o.sting then
    local sway=sin(TAU*p.time)*.8
    for i=0,5 do
      local a=i*.42
      spot(STING+i,ROOT,-12+sin(a)*3+i*(1.6+1*p.hit-.5*p.wind)+lung*.5,sway*i*.2,z+3+i*2.8*(1-.8*p.fall))
    end
    spot(STING+6,ROOT,-12+sin(2.1)*3+5*(1.6+p.hit-.5*p.wind)+4+lung*.5,sway,z+15*(1-.8*p.fall))
    for i=0,1 do spot(CLAW+i,ROOT,11+lung+p.hit*2,(1-2*i)*(6-2*p.hit),z) end
  end
end}
local LINK=8
M.serpent={build=function(s,o)
  s.m.size=o.k or 1
  for i=1,11 do
    local u=i/11
    bond(s,LINK+i-1,0,0,0,LINK+i,0,0,0,.7+u*2,.9+u*2.1,i%2==0 and o.c or o.band or o.c)
  end
  if o.fin then for i=0,4 do local n=LINK+3+i tri(s,{0,0,0,n},{0,0,0,n+1},{-1.5,0,5.5+i*.9,n},o.fin,1) end end
  s.node=BODY
  egg(s,1.5,0,.6,3.6,2.7,2.2,o.c)
  for d=-1,1,2 do dot(s,4,d*1.7,1.6,o.eye or 0xffd34a,3) end
  s.node=BODY+1
  limb(s,4,0,0,7.5,0,-.4,.5,.4,0xe8455a)
end,move=function(s,p)
  local o=s.o
  local up=(4*p.wind-1.5*p.hit+(o.rise or 0)+.4*sin(TAU*p.time))
  local a=TAU*p.step
  local x,y,z
  for i=0,11 do
    local u=i/11
    -- The wave runs back along the body at the speed of the snake.
    y=sin(i*.85-a)*3.4*(1-u*.4)
    x,z=-16+i*2.5-2*p.wind*u*u,1.8+max(0,u-.55)*(16+up*2.2)*(1-p.fall)
    if u>.7 then x=x+(6*p.hit+2*p.follow)*(u-.7)/.3 end
    spot(LINK+i,ROOT,x,y,z)
  end
  joint(BODY,ROOT,x,y,z,.18*cos(11*.85-a)*p.pace,-.25*p.wind+.2*p.hit,p.fall*2)
  spot(BODY+1,BODY,0,0,0)
  -- The tongue shows now and then.
  Z[BODY+1]=p.fall<.1 and (p.hit>.3 or sin(TAU*p.time*2)>.2) and 1 or 0
end}
local TIP=8
M.bat={build=function(s,o)
  s.m.size=o.k or 1
  local c=o.wing or o.c
  for i=0,1 do
    local d=1-2*i
    local a,b,e,g,h={1.5,d*1.5,1,BODY},{0,0,0,TIP+i},{-3,d*1.5,-1,BODY},{0,0,0,TIP+2+i},{0,0,0,TIP+4+i}
    tri(s,a,b,e,c) tri(s,b,g,h,c) tri(s,b,h,e,c)
  end
  s.node=BODY
  egg(s,0,0,0,3,2.6,3,o.c) ball(s,1.8,0,3,2.4,o.c)
  for d=-1,1,2 do tri(s,{1.6,d*.7,5},{1.6,d*2.2,4.6},{1,d*2.2,8},o.c,1) dot(s,4.2,d,3.4,o.eye or 0xffd34a,2) end
end,move=function(s,p)
  local a=TAU*p.time
  local fold=1-p.fall
  local flap=sin(a)*(1-.6*p.wind-.5*p.hit)*fold
  local z=(16-1.4*sin(a+.5)+2.4*p.wind-3*p.hit)*fold+2.2*p.fall
  joint(BODY,ROOT,-1.5*p.wind+3.5*p.hit,0,z,0,.1*p.pace-.3*p.wind+.35*p.hit,0)
  for i=0,1 do
    local d=1-2*i
    local up=6*p.wind-4*p.hit
    spot(TIP+i,ROOT,p.hit*2,d*8,z+2*fold+7*flap+up)
    spot(TIP+2+i,ROOT,-1-1.5*abs(flap),d*(15-1.5*abs(flap)),z+1+7.5*sin(a-.9)*fold+up*.6)
    spot(TIP+4+i,ROOT,-3,d*7,z-1.6*fold+3*sin(a-.5)*fold+up*.3)
  end
end}
M.bird={build=function(s,o)
  s.m.size=o.k or 1
  for i=0,1 do bond(s,LEG+i,0,0,0,TOE+i,0,0,0,.6,.55,0xe8a13c) s.node=TOE+i egg(s,.8,0,-.2,1.3,.7,.45,0xe8a13c) end
  s.node=BODY
  egg(s,-.5,0,0,4.2,2.9,3.1,o.c) tri(s,{-3,-1,1},{-3,1,1},{-7.5,0,4},o.tail or o.c,1)
  for d=-1,1,2 do egg(s,-.6,d*2.5,.3,2.9,.9,2,o.wing or o.c) end
  bond(s,BODY,2.6,0,1,BODY+1,0,0,0,1.7,1.5,o.neck or o.c)
  s.node=BODY+1
  limb(s,1.2,0,0,3.2,0,-.4,.8,.4,0xf0a83a)
  dot(s,1.2,-1,1,ink,2) dot(s,1.2,1,1,ink,2)
  if o.comb then for i=0,2 do ball(s,-1.4+i*1.1,0,2,.9,o.comb) end end
end,move=function(s,p)
  topple(p,3,1.5)
  local t=p.step
  local z=5.4+.3*cos(2*TAU*t)*p.pace
  -- A hen that stands picks at the ground from time to time.
  local pick=max(0,sin(TAU*p.time*.25)-.86)*7*(1-p.pace)*(1-p.fall)
  pick=max(min(1,pick),p.hit)
  joint(BODY,ROOT,0,0,z,0,.35*pick,.05*cos(TAU*t)*p.pace)
  -- The head stays in place while the body moves on, then it moves forward.
  local u=2*t-floor(2*t)
  local x=(u<.7 and 1-u/.35 or -1+(u-.7)/.15)*p.pace*1.1
  joint(BODY+1,ROOT,4+x+2.4*pick,0,z+4-6.6*pick,0,1.1*pick,0)
  for i=0,1 do
    local d,v=1-2*i,t+i*.5
    v=v-floor(v)
    local a=v<.6 and 1-v/.3 or -1+(v-.6)/.2
    local h=v<.6 and 0 or sin((v-.6)/.4*pi)*2.2*p.pace
    spot(LEG+i,ROOT,-.2,d*1.2,z-1.6) spot(TOE+i,ROOT,a*2.2*p.pace,d*1.2,.6+h)
  end
end}
-- Giants of cloth, stone and wood ------------------------------------------------------
-- The left part of a pair comes first. A limb has two bones at n and n+2, and its hand or foot is at n+4.
do
local BASE,UPPER,FACE,JAW,EYES,CORE,PAD,ARM,LEG,LUMP,GIRTH,VEIN,BIT,FIRE,CROWN,ROOTS=1,2,3,4,5,6,7,10,16,22,23,25,30,36,42,48
local N=Rig.N
local function tone(c,k)
  local function f(v) return min(255,floor(v*k+.5)) end
  return f(floor(c/65536))*65536+f(floor(c/256)%256)*256+f(c%256)
end
local function chance(i,seed) local v=sin(i*12.9898+seed*78.233)*43758.5453 return v-floor(v) end
-- Place the end of a bone or the corner of a cloth. It has no axes, so this takes half the time of spot.
local function point(n,parent,x,y,z)
  n,parent=n*12,parent*12
  N[n+3]=N[parent]*x+N[parent+1]*y+N[parent+2]*z+N[parent+3]
  N[n+7]=N[parent+4]*x+N[parent+5]*y+N[parent+6]*z+N[parent+7]
  N[n+11]=N[parent+8]*x+N[parent+9]*y+N[parent+10]*z+N[parent+11]
end
-- A hewn stone. Each row is one ring of corners from the base to the top: the height, the back, the front and the half width.
-- The corners move a little, so each side breaks into two planes. cap closes the top at 1, the base at -1 and both at 0. At 2 both stay open.
-- A fifth field names the sides that show above a ring: 1 right, 2 front, 3 left, 4 back.
local function rock(s,c,seed,cap,...)
  local rings={...}
  local n=#rings
  for i,q in ipairs(rings) do
    local w,r=(q[3]-q[2]+2*q[4])*.055,{}
    for k=0,3 do
      local j=i*16+k*3
      r[k+1]={((k==0 or k==3) and q[2] or q[3])+(chance(j,seed)-.5)*2*w,(k<2 and -q[4] or q[4])+(chance(j+1,seed)-.5)*2*w,q[1]+(chance(j+2,seed)-.5)*2*w}
    end
    r.sides=q[5] or '1234'
    rings[i]=r
  end
  local mx,my,mz=0,0,0
  for i=1,n do for k=1,4 do local p=rings[i][k] mx,my,mz=mx+p[1]/n/4,my+p[2]/n/4,mz+p[3]/n/4 end end
  -- The fold of a side points out.
  local function side(a,b,d,e,j)
    local function far(p,q) return ((p[1]+q[1])/2-mx)^2+((p[2]+q[2])/2-my)^2+((p[3]+q[3])/2-mz)^2 end
    local col=tone(c,.93+.14*chance(j,seed+7))
    if far(a,d)>=far(b,e) then quad(s,a,b,d,e,col) else quad(s,b,d,e,a,col) end
  end
  for i=1,n-1 do for k=1,4 do if rings[i].sides:find(k,1,true) then side(rings[i][k],rings[i][k%4+1],rings[i+1][k%4+1],rings[i+1][k],i*4+k) end end end
  if cap==0 or cap==1 then local r=rings[n] side(r[1],r[2],r[3],r[4],97) end
  if cap<=0 then local r=rings[1] side(r[1],r[2],r[3],r[4],98) end
end
-- Bend two bones of the lengths a and b from a joint to a point, in the axes of the root. The middle joint turns to px,py,pz.
-- Return the places of the middle joint and of the end.
local function reach(n,sx,sy,sz,x,y,z,a,b,px,py,pz)
  local vx,vy,vz=x-sx,y-sy,z-sz
  local D=max(.1,sqrt(vx*vx+vy*vy+vz*vz))
  local most=(a+b)*.995
  if D>most then local k=most/D vx,vy,vz,D=vx*k,vy*k,vz*k,most end
  local ux,uy,uz=vx/D,vy/D,vz/D
  local k=px*ux+py*uy+pz*uz
  px,py,pz=px-k*ux,py-k*uy,pz-k*uz
  local u=max(-a,min(a,(a*a-b*b+D*D)/(2*D)))
  local h=sqrt(a*a-u*u)/max(.05,sqrt(px*px+py*py+pz*pz))
  local ex,ey,ez=ux*u+px*h,uy*u+py*h,uz*u+pz*h
  aim(n,ROOT,sx,sy,sz,ex,ey,ez)
  aim(n+2,ROOT,sx+ex,sy+ey,sz+ez,vx-ex,vy-ey,vz-ez)
  return sx+ex,sy+ey,sz+ez,sx+vx,sy+vy,sz+vz
end
-- The upper body in the axes of the root. from() turns a point of the upper body into a point of the root.
local ox,oy,oz,cw,sw,cp,sp,cr,sr=0,0,0,1,0,1,0,1,0
local function torso(x,y,z,yaw,pitch,roll)
  ox,oy,oz,cw,sw,cp,sp,cr,sr=x,y,z,cos(yaw),sin(yaw),cos(pitch),sin(pitch),cos(roll),sin(roll)
  joint(UPPER,ROOT,x,y,z,yaw,pitch,roll)
end
local function from(x,y,z)
  y,z=cr*y-sr*z,sr*y+cr*z
  local a=cp*x+sp*z
  return ox+cw*a-sw*y,oy+sw*a+cw*y,oz-sp*x+cp*z
end
-- Let a part drop to a place and a turn in the axes of the root. f goes from 0 to 1. The part hops up between.
local SPARE=191
local function drop(n,f,x,y,z,yaw,pitch,roll,hop)
  if f<=0 then return end
  joint(SPARE,ROOT,x,y,z+4*hop*(1-f),yaw,pitch,roll)
  local m,q=N+n*12,N+SPARE*12
  for i=0,11 do m[i]=m[i]+(q[i]-m[i])*f end
  if f>=1 then return end
  -- The mix of two turns is not a turn. Make its axes straight again.
  local k=sqrt(q[0]*q[0]+q[4]*q[4]+q[8]*q[8])
  local a,b,c,d,e,g=m[0],m[4],m[8],m[1],m[5],m[9]
  local l=1/max(.01,sqrt(a*a+b*b+c*c))
  a,b,c=a*l,b*l,c*l
  l=a*d+b*e+c*g
  d,e,g=d-a*l,e-b*l,g-c*l
  l=1/max(.01,sqrt(d*d+e*e+g*g))
  d,e,g=d*l,e*l,g*l
  m[0],m[4],m[8],m[1],m[5],m[9]=a*k,b*k,c*k,d*k,e*k,g*k
  -- The view axes are left-handed.
  m[2],m[6],m[10]=(c*e-b*g)*k,(a*g-c*d)*k,(b*d-a*e)*k
end
-- A giant moves between key poses. A row holds the change of each measure from the pose at rest:
--   1 to 3 the hips forward, left and up, 4 to 6 the turn, the bend and the tilt of the chest, 7 and 8 the chest forward and up,
--   9 and 10 the turn and the bend of the head, 11 the mouth, 12 the shoulders up, 13 to 16 the left and the right foot forward and up.
-- Six more numbers are the places of the left and the right hand in the axes of the root. They replace the hands at rest.
local F=ffi.new('float[26]')
local function blend(row,w)
  if w<=0 then return end
  local n=#row
  for i=1,n do F[i]=F[i]+row[i]*w end
  if n>16 then F[0]=F[0]+w end
end
-- The heavy step of a golem covers 38 pixels in one stride. The foot goes up, moves forward and meets the ground flat.
local tread={x=keys{11.4,7.6,3.8,0,-3.8,-7.6,-11.2,-9,1.5,10.5},z=keys{0,0,0,0,0,.1,.8,4.6,6.4,3.8},p=keys{-.06,0,0,0,.02,.12,.4,.5,.1,-.16}}
-- Return the place of a foot ahead of the hips and its height in a stride. v is the place in the stride, way its direction from
-- around(), and rest the place of the foot when the body stands. The last step of a walk lifts the foot to that place.
local function stride(v,way,rest,gait)
  if gait<=0 then return rest,0 end
  local x,z=curve(tread.x,v)*way,max(0,curve(tread.z,v))*gait
  return x*gait+rest*(1-gait),z+12*gait*(1-gait)*min(1,abs(x-rest)/8)
end
-- A giant that turns on the spot takes steps. TREAD is the way from the middle of its body to a foot, and it sets the speed of the
-- turn. Its look has the field leg for the length of these steps. Return the way of the left and of the right foot in one stride:
-- 1 is ahead and -1 is back. p.turn is the direction of the steps: 0 is ahead, and pi/2 is around to the right.
local TREAD=10
local function around(p)
  local turn=p.turn or 0
  if turn==0 then return 1,1 end
  local on,round=cos(turn),.65*sin(turn)
  return on+round,on-round
end
-- A curve that rises from 0 to 1 between a and b.
local function ease(u,a,b)
  u=(u-a)/(b-a)
  u=u<0 and 0 or u>1 and 1 or u
  return u*u*(3-2*u)
end
-- The rise before a slow blow does not stand still at its top. It gains its last part in the time until the blow.
local function strain(u,at) return .8+.2*ease(u/at,.3,.95) end
-- The feet of a giant go to the stand of its pose one after the other, and each foot leaves the ground. F[0] is the part of the way
-- to the pose. F[23] and F[24] get the same number for the left and the right foot.
local function steps(high)
  local q=F[0]
  if q<=0 then return end
  for i=0,1 do
    local j,g=13+2*i,ease(q,.4*i,.6+.4*i)
    local far=F[j]/q
    F[j],F[j+1],F[23+i]=far*g,F[j+1]+high*min(1,abs(far)/3)*sin(pi*g),g
  end
end
-- Blend the two poses of a roar. A body gathers, then it opens up, and it goes back slowly. With a blow, it gathers and trembles
-- until the blow and opens at that moment. Return how far it is open, how much it trembles, and the time since it began to open.
local function roar(gather,proud,k,u,at)
  local g,q,from,rise=ease(u,.1,.29),0,.1,1
  if at<1 then g,from,rise=ease(u,at-.06,at+.03),at,strain(u,at) q=u<at and .55*u/at or 0 end
  k=k*(1-ease(u,max(.7,min(.9,from+.2)),1))
  blend(gather,k*(1-g)*rise) blend(proud,k*g)
  return k*g,k*max(g,q),u-from
end

-- A ghost. Its robe is a net of points in rings, so waves run through the cloth from the chest to the ragged hem.
local ROBE,TIP,MIST,DRAPE,HOOD,SKULL,ORB,PUFF,HAIR,CLAW=40,90,100,22,24,25,26,28,115,135
-- Mist is a cloud that always faces the camera. The points n to n+3 are its middle line: the top, the head, the belly and the tail
-- near the ground. The points n+4 to n+9 are the soft edges to the left and the right of the top, the head and the belly.
-- size is its width, lift its height, and turn rolls the cloud from side to side. The cloud leans to the hood, so the eyes are in it.
local function smoke(n,x,y,z,size,lift,turn)
  local k=Rig.k
  local px,py,pz=N[0]*x+N[1]*y+N[2]*z+N[3],N[4]*x+N[5]*y+N[6]*z+N[7],N[8]*x+N[9]*y+N[10]*z+N[11]-6*k
  local lean=(N[FACE*12+3]-px)/27
  for i=0,3 do
    local h=i==0 and 38 or i==1 and 25 or i==2 and 11 or -4
    local mx,o=px+lean*min(27,h)+2.2*size*k*sin(turn-i*1.7),(n+i)*12
    N[o+3],N[o+7],N[o+11]=mx,py-h*lift*k,pz
    if i<3 then
      local w=(i==0 and 5.6 or i==1 and 9.8 or 10.6)*size*k
      for e=0,1 do
        o=(n+4+2*i+e)*12
        N[o+3],N[o+7],N[o+11]=mx+(2*e-1)*w*(1+.22*sin(turn*1.5+i*2.1+e*2)),py-(h+(i==0 and -2.6 or 2.6*sin(turn+i*2+e*3)))*lift*k,pz
      end
    end
  end
end
-- Hang the robe between the chest and the hem. way is the direction of the cloth, 0 for down and pi/2 for back, and it grows
-- by flow toward the hem. lag is the turn of the hem from the chest, while the body spins. calm and quick are the strengths of the
-- waves at rest and in flight. shown is the last ring that shows.
local function hang(s,p,x,y,z,way,flow,yaw,spin,lag,wide,calm,quick,fall,shown)
  local m=s.m
  local C,R,ca,sa=m.cols,m.rows,m.ca,m.sa
  local t,q=TAU*p.time*.5,TAU*p.step
  local l=m.long/R
  local ux,uz,dx,dz=0,0,0,0
  -- The points of the cloth have no axes, as in point. All of them use the numbers of the root, so this code reads those once.
  local a1,a2,a3,a4,b1,b2,b3,b4,c1,c2,c3,c4=N[0],N[1],N[2],N[3],N[4],N[5],N[6],N[7],N[8],N[9],N[10],N[11]
  for r=0,R do
    local v=r/R
    local a=way+flow*v
    ux,uz=sin(a),cos(a)
    if r>0 then x,z=x-l*ux,z-l*uz end
    local cy=y+v*v*(1.2*calm*sin(t-3.2*v)+2.4*quick*sin(q-4.4*v))
    -- A second wave lifts the cloth away from its own direction.
    local up=v*v*(.5*calm*sin(t*.5-3*v)+2.6*quick*sin(q-4.8*v+1.6))
    local rx,ry=(3+3.1*v*v+.6*v)*wide,(4.3+2.9*v*v+.3*v)*wide
    local turn=yaw*(1-.7*v)+spin+lag*v
    local cw,sw=cos(turn),sin(turn)
    local node=ROBE+r*C
    local high=max(.8,z)*(1-fall)+fall*(3-2.6*v)
    local far=1-fall+fall*(1.35+.75*v)
    for j=0,C-1 do
      local w=1+v*((calm~=0 and .17*calm*sin(t-4*v+j*2.4) or 0)+(quick~=0 and .24*quick*sin(q-5.2*v+j*2.4) or 0)+.09*(j%2*2-1))
      local ex,ey=ca[j]*rx*w*far,sa[j]*ry*w*far
      local e=ex*(uz*(1-fall)+fall)
      local px,py,pz=x+uz*up+cw*e-sw*ey,cy+sw*e+cw*ey,max(.4,high+(up-ex)*ux*(1-fall)+fall*(j%2)*.9*(1-v))
      local o=(node+j)*12
      N[o+3],N[o+7],N[o+11]=a1*px+a2*py+a3*pz+a4,b1*px+b2*py+b3*pz+b4,c1*px+c2*py+c3*pz+c4
      if r>=shown then Z[node+j]=0 end
    end
    dx,dz=ux,uz
  end
  -- The hem breaks into points of different length, and mist follows them.
  local a=ROBE+R*C
  for j=0,C-1 do
    local e,f=(a+j)*12,(a+(j+1)%C)*12
    local mx,my,mz=(N[e+3]+N[f+3])*.5,(N[e+7]+N[f+7])*.5,(N[e+11]+N[f+11])*.5
    local far=m.tip[j]*(1+.3*fall)
    local w=(calm~=0 and calm*sin(t-5.6+j*2.4) or 0)+(quick~=0 and quick*sin(q-5.6+j*2.4) or 0)
    for g=1,2 do
      local h=g==1 and far or far+6+3*quick
      local px,py,pz=-dx*h*(1-fall)+fall*ca[j]*far,w*1.3*g+fall*sa[j]*far,-dz*h*(1-fall)
      local o=((g==1 and TIP or MIST)+j)*12
      N[o+3],N[o+7],N[o+11]=mx+a1*px+a2*py+a3*pz,my+b1*px+b2*py+b3*pz,mz+c1*px+c2*py+c3*pz
    end
    if shown<=R then Z[TIP+j]=0 end
  end
end
-- The options of a ghost: c the robe, hood, claw, eye, face the skull, and k the size. With crown it is a lord, who has six
-- limbs of a spider on the back, a crown of spikes and long hair.
M.ghost={build=function(s,o)
  local m=s.m
  m.size=o.k or 1
  local lady=o.crown~=nil
  local C,R=lady and 9 or 7,lady and 4 or 3
  m.cols,m.rows,m.long,m.lady=C,R,lady and 18 or 15.5,lady
  m.ca,m.sa,m.tip={},{},{}
  for j=0,C-1 do m.ca[j],m.sa[j],m.tip[j]=cos((j+.5)*TAU/C),sin((j+.5)*TAU/C),2.6+3.4*chance(j,4) end
  local c,hood=o.c,o.hood or tone(o.c,.8)
  local claw,eye,face,hair=o.claw or bone,o.eye or 0x8ff7ff,o.face or bone,o.hair or 0xc9bbe4
  for r=0,R do for j=0,C-1 do
    local a,b=ROBE+r*C+j,ROBE+r*C+(j+1)%C
    local col=tone(c,(1.06-.36*r/R)*(j%2==0 and 1 or .88))
    if r<R then quad(s,{0,0,0,a},{0,0,0,b},{0,0,0,b+C},{0,0,0,a+C},col)
    else
      tri(s,{0,0,0,a},{0,0,0,b},{0,0,0,TIP+j},col)
      if lady or j%2==0 then streak(s,{0,0,0,a,7},{0,0,0,b,7},{0,0,0,MIST+j,0},tone(c,1.2)) end
    end
  end end
  s.node=UPPER
  egg(s,-.3,0,1.4,3.5,5.3,3.7,tone(c,1.04))
  if lady then
    -- The red mark of a widow spider on the chest.
    tri(s,{3.7,-2,2},{3.7,2,2},{4.1,0,-.6},eye,1.6) tri(s,{3.7,-2,-3.2},{3.7,2,-3.2},{4.1,0,-.6},eye,1.6)
    -- Six long limbs of a spider come out of her back, with webs between them.
    for i=0,5 do
      local n=CLAW+i*3
      bond(s,UPPER,-2.4,(1-2*(i%2))*1.6,2.4-floor(i/2)*1.6,n,0,0,0,1.5,1.25,hood)
      bond(s,n,0,0,0,n+1,0,0,0,1.25,.95,tone(hood,1.15)) bond(s,n+1,0,0,0,n+2,0,0,0,.95,.15,tone(hood,1.4))
      if i<4 then
        streak(s,{-2.4,0,2,UPPER,3},{0,0,0,n,6},{0,0,0,n+6,6},o.crown)
        streak(s,{0,0,0,n,6},{0,0,0,n+1,4},{0,0,0,n+6,6},o.crown) streak(s,{0,0,0,n+1,4},{0,0,0,n+7,4},{0,0,0,n+6,6},o.crown)
      end
    end
  end
  -- The hood with a thick rim around a dark hole.
  local rim=tone(hood,1.14)
  s.node=HOOD
  egg(s,-1,0,.4,4.5,4.4,5.1,hood)
  if not lady then limb(s,-2.8,0,3.6,-7.6,0,2.2,2.5,.3,hood) end
  for d=-1,1,2 do limb(s,1.3,d*3.3,-3.8,2.7,d*3.2,1,1.2,1.1,rim) limb(s,2.7,d*3.2,1,1.8,0,4.5,1.1,1.3,rim) end
  if lady then
    -- A crown of seven spikes with threads between them, and long hair.
    for i=-3,3 do
      local a=i*.36
      local h=i%2==0 and 7.4 or 5
      limb(s,-.4-abs(i)*.3,sin(a)*4.2,.6+cos(a)*4.6,-1.4-abs(i)*.5,sin(a)*(4.2+h),.6+cos(a)*(4.6+h),1.05,.25,o.crown)
      if i<3 then
        local e=(i+1)*.36
        streak(s,{-1.2,sin(a)*8,.6+cos(a)*8.4,HOOD,9},{-1.2,sin(e)*8,.6+cos(e)*8.4,HOOD,9},{-.6,sin((a+e)/2)*5.6,.6+cos((a+e)/2)*6,HOOD,4},o.crown)
      end
    end
    for i=0,4 do
      local n=HAIR+i*3
      local y=(i-2)*1.7
      bond(s,HOOD,-3.6+abs(i-2)*.5,y,1,n,0,0,0,1.2,1.1,hair) bond(s,n,0,0,0,n+1,0,0,0,1.1,.8,i%2==0 and hair or tone(hair,.86)) bond(s,n+1,0,0,0,n+2,0,0,0,.8,.1,hair)
    end
  end
  s.node=FACE
  egg(s,.7,0,-.5,3,3.1,4,0x150d1d)
  -- The skull stays in the dark until the hood opens.
  s.node=SKULL
  egg(s,1.5,0,.7,2.6,2.7,2.9,face)
  for d=-1,1,2 do dot(s,3.5,d*1.3,.5,0x1c1018,1,4,4) end
  s.node=JAW
  limb(s,2.5,-1.1,-2.3,2.5,1.1,-2.3,1.2,1.2,face)
  -- The eyes come after the holes of the skull, because the first dot stays below the next one.
  s.node=EYES
  for d=-1,1,2 do dot(s,3.4,d*1.3,.2,eye,1.4,3,2) end
  if lady then s.node=ORB for d=-1,1,2 do dot(s,3.4,d*.8,2.4,eye,1.4,2,2) dot(s,3,d*2.3,2,eye,1.4,2,2) end
  else s.node=ORB ball(s,0,0,0,2.4,eye,true) end
  for i=0,1 do
    local d=1-2*i
    s.node=ARM+i limb(s,0,0,0,6.5,0,0,2.2,1.8,c)
    -- A wide sleeve hangs from the forearm.
    s.node=ARM+2+i limb(s,0,0,0,6,0,0,1.8,2.8,tone(c,.92))
    tri(s,{.5,0,0},{6.6,0,-.6},{0,0,0,DRAPE+i},tone(c,.72))
    s.node=ARM+4+i
    local n=lady and 4 or 3
    for k=0,n-1 do local y=(k-(n-1)/2)*(lady and .9 or 1.1) limb(s,-.6,y,0,5.2-abs(y)*.5,y*1.9,-1.2,.8,.22,claw) end
  end
  -- The smoke that takes the place of the body.
  local fog=tone(c,1.35)
  local function q(i,level) return {0,0,0,PUFF+i,level} end
  for e=0,1 do
    streak(s,q(1,11),q(4+e,0),q(0,0),fog) streak(s,q(1,11),q(6+e,0),q(4+e,0),fog) streak(s,q(1,11),q(2,9),q(6+e,0),fog)
    streak(s,q(2,9),q(8+e,0),q(6+e,0),fog) streak(s,q(2,9),q(3,0),q(8+e,0),fog)
  end
end,acts={'flinch','roar','heavy','sweep','reach','raise','cast','web','leap','fade','look','shiver'},idle={{'look',2.6},{'shiver',1.2}},
move=(function()
  -- The rows of a ghost use these places: 11 the hood opens, 12 the robe grows wide, 13 the robe flows back, 14 the limbs of the
  -- spider spread, 15 they strike.
  local slash={{-2,0,2,-.5,-.15,-.1,0,0,.3,.05,.15,.05,.1,.2,.1,0,9,6,17,-4,-10,33},{6,0,-2.5,.55,.5,.05,0,0,-.4,-.2,.5,0,.5,.1,.8,0,3,8,15,19,3,13},{3,0,-1.5,.5,.3,.05,0,0,-.3,-.05,.2,.1,.2,0,.4,0,6,7,14,13,7,9}}
  local blows={
    heavy={{-3,0,7,0,-.35,0,0,0,0,.1,.5,.4,-.1,.8,.3,0,1,12,43,1,-12,43},{8,0,-6,0,.8,0,0,0,0,-.4,1,.1,.7,.5,1,0,22,3,7,22,-3,7},{6,0,-5,0,.6,0,0,0,0,-.2,.5,.15,.4,.2,.7,0,18,-2,8,18,2,8}},
    sweep={{-1,0,1.5,-.9,0,-.1,0,0,.5,0,.2,.2,0,.4,.1,0,3,9,24,-7,-14,23},{2,0,0,0,.12,0,0,0,0,0,.6,.55,0,.6,.3,0,3,15,20,6,-15,18},{1,0,0,0,.05,0,0,0,0,0,.2,.35,0,.3,.1,0,4,13,20,7,-13,18}},
    reach={{-4,0,1,-.55,-.1,0,0,0,.4,0,.2,.1,0,.3,0,0,8,6,17,-5,-6,25},{5,0,0,.5,.32,0,0,0,-.4,-.1,.6,0,.35,.1,.3,0,0,8,16,30,-1,21},{4,0,0,.45,.28,0,0,0,-.35,-.1,.4,0,.2,.1,.2,0,1,8,16,27,-1,20}},
    raise={{0,0,-3,0,.4,0,0,0,0,.2,0,-.1,0,0,0,0,10,6,9,10,-6,9},{0,0,6,0,-.25,0,0,0,0,-.2,.6,.45,0,1,0,0,3,14,41,3,-14,41},{0,0,5,0,-.2,0,0,0,0,-.15,.4,.35,0,.8,0,0,4,13,39,4,-13,39}},
    cast={{-1,0,1,0,-.1,0,0,0,0,.1,.1,.1,0,.4,0,0,7,3.4,25,7,-3.4,25},{3,0,1,0,.25,0,0,0,0,-.1,.6,.1,.2,.7,.2,0,16,5,25,16,-5,25},{2,0,1,0,.15,0,0,0,0,0,.3,.1,.1,.4,.1,0,14,6,24,14,-6,24}},
    web={{-3,0,3,0,-.25,0,0,0,0,.2,.2,.2,0,.2,-.2,0,2,2,27,2,-2,27},{5,0,1,0,.4,0,0,0,0,-.2,1,.2,.3,1,.6,0,16,11,27,16,-11,27},{3,0,1,0,.2,0,0,0,0,-.1,.6,.2,.1,.7,.3,0,14,11,24,14,-11,24}},
    leap={{-5,0,5,0,-.3,0,0,0,0,.1,.3,.2,-.1,.5,0,0,2,8,30,2,-8,30},{9,0,-3,0,1,0,0,0,0,-.5,1,-.2,.6,.2,1,0,26,4,18,26,-4,18},{5,0,-2,0,.6,0,0,0,0,-.3,.6,0,.4,.1,.6,0,20,5,14,20,-5,14}}}
  local flinch={-5,1,2,.3,-.4,.15,0,0,.3,-.2,.5,.3,.5,.3,0,0,6,13,27,-1,-12,30}
  local gather={0,0,-3,0,.5,0,0,0,0,.35,0,-.2,0,-.3,0,0,8,1,17,8,-1,17}
  local proud={1,0,5,0,-.3,0,0,0,0,-.05,1,.6,.1,1,0,0,-1,15,31,-1,-15,31}
  local dead={0,0,0,.2,.2,0,0,0,0,0,.5,0,0,-.7,0,0,7,11,1.4,3,-13,1.4}
  -- The limbs of the lady for one side: the direction of each bone, up and forward, at rest, spread and in a blow.
  local function limbs(open,strike,fall,t)
    for i=0,5 do
      local d,r=1-2*(i%2),floor(i/2)
      local x,y,z=-2.4,d*1.6,2.4-r*1.6
      local twitch=.09*sin(t*(.5+.25*r)+i*1.9)*(1-fall)
      local e=(1.25-.5*r)+.12*open+twitch
      local ahead=-.5+.25*r
      for g=0,2 do
        -- Each bone bends down from the last one. The bend is small when the limbs spread.
        local bend=(g==0 and 0 or g==1 and .85-.5*open or 1.9-1.15*open)+(g>0 and .5*strike or 0)
        local a=(e-bend)*(1-fall)+fall*(1.5+g*1.35)
        local f=ahead*(1-strike)+strike*(g==0 and .3 or 1.2)
        local l=(g==0 and 8 or g==1 and 9 or 8.5)*(1-.2*fall)
        local ca=cos(a)
        x,y,z=x+l*sin(f)*(g==0 and 1 or .8),y+d*l*ca*cos(f),z+l*sin(a)
        point(CLAW+i*3+g,UPPER,x,y,z)
      end
    end
  end
  return function(s,p)
    local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
    local wind,hit,follow=p.wind,p.hit,p.follow
    local gait=p.pace*(1-fall)
    local lady=s.m.lady
    local t,n=TAU*p.time,1-k
    -- dim turns the body into mist. grow is the length of the right arm. spin turns the whole body, and the hem comes after it.
    local dim,grow,spin,lag,tremble,glow=0,1,0,0,0,0
    ffi.fill(F,104)
    blend(slash[1],wind*n) blend(slash[2],hit*n) blend(slash[3],follow*n)
    if k>0 then
      local odd=floor(u*63)%2*2-1
      local rows=blows[act]
      if act=='fade' then
        -- The body goes away and comes back. With a blow it comes back with both claws up and strikes. In a pose that stays, it stays away.
        if at<1 then dim,rows=k*ease(u,.12*at,.45*at)*(1-ease(u,.62*at,.82*at)),blows.heavy
        else dim=k*(u<1 and ease(u,0,.34)*(1-ease(u,.66,1)) or 1) end
        F[12]=-.3*dim F[3]=2*dim
      end
      if rows then
        blend(rows[1],wind*k*strain(u,at)) blend(rows[2],hit*k) blend(rows[3],follow*k)
        if act=='sweep' then
          spin=TAU*ease(u,at-.12,min(.88,at+.34))
          lag=TAU*ease(u,at-.05,min(.97,at+.42))-spin
        elseif act=='reach' then grow=1+.75*k*max(hit,follow)
        elseif act=='cast' then glow=k*wind elseif act=='raise' then tremble=odd*k*max(hit,follow)*.5 end
      elseif act=='flinch' then blend(flinch,k) dim=k*sin(pi*min(1,u*1.15))
      elseif act=='roar' then
        local _,q=roar(gather,proud,k,u,at)
        tremble=odd*q
      elseif act=='look' then F[9]=k*.8*sin(TAU*u) F[4]=F[4]+k*.3*sin(TAU*u-.6) F[10]=F[10]+.12*k*sin(TAU*2*u)
      elseif act=='shiver' then
        -- The head snaps to the side two times.
        local g=u<.5 and ease(u,.1,.16)*(1-ease(u,.38,.46)) or -ease(u,.5,.56)*(1-ease(u,.8,.95))
        F[9],F[10],F[12],F[14]=k*.5*g,F[10]+.2*k*abs(g),F[12]+.15*k*sin(pi*u),.4*k*abs(g) F[6]=F[6]+.12*k*g
      end
    end
    if fall>0 then blend(dead,fall) end
    -- The arms and the chest go first, and the hood goes last. It goes in one step, because small parts of a hood come apart.
    local full,cap=min(1,1.7-4.5*dim),dim<.56 and 1 or 0
    if full<.3 then full=0 end
    local open,stay=F[11],1-fall
    local bob=(1.3*sin(t*.25)+.5*tremble)*stay
    local yaw,pitch=F[4],.12+.2*gait+F[5]
    local hz=max(12,20.5+bob+F[3])*stay+2.6*fall
    local hx,hy=F[1],F[2]+.7*sin(t*.25-1)*stay
    torso(hx,hy,hz,yaw+spin,pitch,F[6]+.04*sin(TAU*p.step)*gait)
    joint(FACE,UPPER,1.8+1.2*open,0,8.4-.5*open,F[9]-.5*yaw,F[10]-.8*pitch+.05*sin(t*.25-1)+.08*tremble,.05*sin(t*.25+1))
    -- The empty hood lies on the robe. The skull rolls out of it.
    drop(FACE,fall,3,0,4.6,.35,-.5,.15,1)
    joint(HOOD,FACE,-1.8*open,0,-.7*open,0,-.55*open,0)
    joint(SKULL,FACE,2.4*open-.9,0,.2-.4*open,0,-.12*open,0)
    if not lady then drop(SKULL,max(0,fall*1.6-.6),10.5,-4,2.7,-.7,.1,.35,2) end
    joint(JAW,SKULL,0,0,-1.7*open*(1-.7*fall),0,.25*open,0)
    spot(EYES,SKULL,.9*(1-open),0,0)
    local bones=(lady or open>.3) and cap or 0
    Z[SKULL],Z[JAW],Z[EYES]=bones,bones,fall<.5 and 1 or 0
    Z[UPPER],Z[HOOD],Z[FACE]=full*(1-.4*fall),cap,cap
    if lady then spot(ORB,SKULL,0,0,0) Z[ORB]=open>.3 and fall<.5 and 1 or 0
    else spot(ORB,ROOT,(F[17]+F[20])*.5+3,0,(F[19]+F[22])*.5) Z[ORB]=glow*(1+.2*sin(t*3)) end
    local x,y,z=from(-.4,0,-1.4)
    hang(s,p,x,y,z,pitch,.5*gait+F[13]-.3*pitch*n*(1-gait),yaw,spin,lag,(1-.12*gait+F[12])*(1-.35*dim),1-gait,gait+.35*abs(tremble)+.3*F[13],fall,dim>.3 and 0 or dim>.08 and s.m.rows or 99)
    for i=0,1 do
      local d=1-2*i
      local sx,sy,sz=from(0,d*4.4,2.4)
      -- At rest the hands hang before the body. In flight they reach forward.
      local g,j=F[0],17+i*3
      local hx=(sx+6+4*gait)*(1-g)+F[j]
      local hy=(sy+d*(1.6-2*gait))*(1-g)+F[j+1]
      local hz=(sz-7.5+4.8*gait+.7*sin(t*.5+i*2))*(1-g)+F[j+2]
      if spin~=0 then local c,q=cos(spin),sin(spin) hx,hy=c*hx-q*hy,q*hx+c*hy end
      hz=max(1.4,hz)
      local l=6.5*(i==1 and grow or 1)
      local ex,ey,ez,wx,wy,wz=reach(ARM+i,sx,sy,sz,hx,hy,hz,l,l,-.5,d*.8,-.4)
      if l~=6.5 then stretch(ARM+i,l/6.5,1,1) stretch(ARM+2+i,l/6.5,1,1) end
      joint(ARM+4+i,ARM+2+i,6.2,0,0,0,(.5-.4*gait)*(1-min(1,g))+.3*wind-.25*open,0)
      -- The end of the sleeve swings late.
      local low=5.5+1.5*F[12]
      point(DRAPE+i,ROOT,(ex+wx)/2-1.5-2.5*gait-3*F[13],(ey+wy)/2+d+.8*sin(t*.5-1+i),max(.6,(ez+wz)/2-low+1.5*gait+.5*sin(t*.5-1+i*2)))
      Z[ARM+i],Z[ARM+2+i],Z[ARM+4+i]=full,full,full
    end
    if lady then
      limbs(F[14],F[15],fall,t)
      for i=0,17 do Z[CLAW+i]=full end
      -- The hair flows behind the head.
      local bx,by,bz=from(-.6,0,9)
      for i=0,4 do
        local x,y,z=bx-2,by+(i-2)*1.7,bz
        for g=0,2 do
          local a=.25+.75*gait+.5*F[13]+.45*open+.25*sin(t*.5-g*1.1+i*.9)
          local l=g==2 and 7 or 5.5
          x,y,z=x-l*sin(a),y+(i-2)*.55+.9*sin(t*.5-g*1.3+i*2),z-l*cos(a)
          if fall>0 then x,y,z=x*stay+(-4-g*4)*fall,y*stay+(i-2)*(2+g*1.6)*fall,z*stay+fall end
          point(HAIR+i*3+g,ROOT,x,y,max(.8,z)) Z[HAIR+i*3+g]=cap
        end
      end
    end
    -- The smoke takes the place of the body, and it goes up from a robe that falls.
    local mist=max(dim,1.3*sin(pi*fall)-.3)
    if mist<=.03 then for i=0,9 do Z[PUFF+i]=0 end
    else smoke(PUFF,hx-2-3*dim,hy,.5+5*fall,.35+.75*mist,(.6+.5*mist)*(1-.45*fall),t*.5+u*5) end
  end
end)()}
-- The options of a golem: c the stone, core the eyes and the heart, and k the size. moss grows on an old golem, vein glows between
-- the stones, spike puts crystals on the shoulders, and flame lets the back burn.
M.golem={build=function(s,o)
  local m=s.m
  m.size,m.tread,m.leg=o.k or 1,TREAD,2.22
  local c,core=o.c,o.core or 0x74f2ff
  local c2,c3=tone(c,.8),tone(c,1.09)
  -- vein is the glow of molten stone or of old ice in the joints between the blocks.
  local v,hot=o.vein or c2,o.vein~=nil
  -- Hips and waist.
  s.node=BASE
  egg(s,0,0,-.6,5,6.6,4,c2)
  bond(s,GIRTH,0,0,3,GIRTH+1,.4,0,-7,4.4,4.2,o.vein or tone(c,.9),hot)
  -- The chest grows wide toward the shoulders. The shoulders cover its sides.
  s.node=UPPER
  rock(s,c,3,1,{-8.4,-4.6,4.4,6},{-.6,-7,7.4,9.8,'24'},{8,-6,4.8,8.6})
  egg(s,-4.6,0,6,4.6,7.8,4.6,c2)
  s.node=CORE
  egg(s,-.3,0,0,1.6,3.3,3.3,0x1c1420)
  ball(s,0,0,0,2.1,core,true)
  for i=0,1 do
    s.node=PAD+i
    rock(s,c3,11+i*5,1,{-4.4,-5,5,4.8,i==0 and '234' or '124'},{5.6,-3.8,3.8,3.8})
    -- A boulder at the elbow, one for the forearm, and the fist.
    s.node=ARM+i limb(s,0,0,0,9,0,0,3.7,2.8,v,hot)
    s.node=ARM+2+i ball(s,0,0,0,3.7,c3) egg(s,5.4,0,0,5.2,4.3,4.5,c)
    s.node=ARM+4+i rock(s,c3,31+i*3,-1,{-9.8,-5,5.6,4.9},{-.4,-4,4.4,4})
    s.node=LEG+i egg(s,2.8,0,0,5.8,4.2,4.4,c)
    s.node=LEG+2+i limb(s,0,0,0,6.6,0,0,3.6,3.4,v,hot)
    -- The front of a foot slopes up to the shin.
    s.node=LEG+4+i rock(s,c,41+i*3,2,{-4.4,-4.6,6.8,4.6},{2.8,-2.4,1.4,2.6})
  end
  s.node=FACE
  rock(s,c3,23,1,{-3.2,-3.6,4,3.2},{3.6,-3.2,3,3})
  limb(s,3.7,-3.1,1,3.7,3.1,1,1.1,1.1,c2)
  s.node=EYES
  for d=-1,1,2 do dot(s,4.6,d*1.7,-.5,core,2.5,3,2) end
  s.node=JAW
  limb(s,2.4,-1.9,-1.2,2.4,1.9,-1.2,1.8,1.8,c2)
  -- Moss grows on the old stones, and runes hold them together.
  if o.moss then
    local g,g2=o.moss,tone(o.moss,.82)
    s.node=PAD egg(s,-.6,.4,5.4,4.4,4,1.6,g)
    s.node=PAD+1 egg(s,-1.8,-.6,5.5,3,3.4,1.2,g2)
    s.node=UPPER egg(s,-5.4,2.6,10.2,3.4,4.4,1.1,g)
    s.node=FACE egg(s,-.8,.6,3.7,2.8,2.6,.9,g)
    s.node=VEIN
    for d=-1,1,2 do limb(s,7.9,d*3.8,-.7,6.8+.2*d,d*7,3,.5,.45,core,true) end
    s.node=VEIN+1
    limb(s,5.3,-1.8,-3,5.6,1.8,-7,.45,.45,core,true) limb(s,5.4,1.6,-3,5.4,-.4,-4.8,.4,.4,core,true)
    s.node=VEIN+2
    limb(s,5.6,-1.8,-6.8,5.4,1.6,-3,.45,.45,core,true)
  end
  if o.spike then
    for i,q in ipairs{{0,0,3,-3,4,14,2.6},{0,2.4,2.6,1,8,10.5,2},{0,-2,2.6,-6,1,10,1.8},{1,-1,3,-4,-5,13,2.4},{1,2.2,2.6,2,-7,9,1.8}} do
      s.node=PAD+q[1] limb(s,q[2],0,q[3],q[4],q[5],q[6],q[7],.3,i%2==1 and o.spike or tone(o.spike,.86))
    end
    s.node=UPPER limb(s,-5,2,8,-10,3,17,2.2,.3,o.spike) limb(s,-5,-3,8,-11,-5,14,1.9,.3,tone(o.spike,.86))
    s.node=VEIN
    for d=-1,1,2 do limb(s,7.9,d*3.6,-.7,6.6+.2*d,d*7.2,3.6,.5,.45,core,true) end
    for i=0,1 do s.node=VEIN+1+i limb(s,5.5,2.2,-3.2,5.5,-1.6,-7.4,.55,.5,core,true) end
  end
  if o.flame then
    s.node=VEIN
    for d=-1,1,2 do limb(s,8,d*3.4,-.8,7.4+.15*d,d*5.2,1.4,.55,.5,core,true) limb(s,7.4+.15*d,d*5.2,1.4,6.4+.2*d,d*7.6,4.6,.5,.45,core,true) end
    for i=0,1 do s.node=VEIN+1+i limb(s,5.6,-2.4,-7.4,5.2,1.8,-3,.55,.5,core,true) end
    for i=0,4 do local y=(i-2)*4.4 bond(s,VEIN,-5+abs(i-2),y,7,FIRE+i,0,0,0,2.6,.4,i%2==0 and 0xff7a2a or 0xffc93c,true) end
  end
  -- A stone to throw, and small stones that a hard hit breaks off.
  s.node=LUMP egg(s,0,0,0,7,6.6,6,c)
  for i=0,2 do s.node=BIT+i ball(s,0,0,0,1.6-i*.15,i%2==0 and c or c3) end
end,acts={'flinch','roar','heavy','sweep','stomp','throw','kneel','wake','look','knock'},idle={{'look',2.8},{'knock',2}},held=.8,joins={wake='kneel'},
move=(function()
  local punch={{-2,-1,-1,-.8,-.12,-.08,0,0,.1,-.05,.2,1,5,0,0,0,14,12,22,-8,-22,34},{4,1,-2.4,.7,.34,.06,3,-1,-.2,-.05,.6,0,5,0,0,0,-1,20,18,31,-1,19},{2,1,-2.4,.85,.34,.08,1.5,-1,-.2,0,.3,0,5,0,0,0,-2,20,16,21,11,11}}
  local heavy={{-2,0,1.2,0,-.42,0,-1.5,1,0,-.1,.5,3,2,0,-2,0,-3,6.5,56,-3,-6.5,56},{5,0,-6,0,.95,0,5,-4,0,-.3,1,-1,2,0,-2,0,25,5.5,9,25,-5.5,9},{4.5,0,-6,0,.9,0,5,-4,0,-.2,.4,0,2,0,-2,0,25,5.5,8.6,25,-5.5,8.6}}
  local sweep={{-1,-1,-2.5,-1.3,.15,-.05,0,0,.3,0,.2,0,3,0,-3,0,9,6,20,-24,-17,20},{1,0,-3,.1,.22,0,0,0,0,0,.7,0,3,0,-3,0,-2,19,18,28,-12,18},{1,1,-3,1.35,.2,.05,0,0,-.3,0,.3,0,3,0,-3,0,-14,8,20,14,25,17}}
  local stomp={{-3,-4,1.4,.1,-.24,.2,-1,0,0,.35,.2,1,8,15,0,0,6,25,37,6,-25,31},{4,1,-5,-.1,.4,.03,1,-2,0,.1,.8,-1,5,0,0,0,9,23,12,9,-22,12},{3,1,-4.4,-.1,.34,.03,1,-2,0,.1,.3,-1,5,0,0,0,8,23,13,8,-22,13}}
  local throw={{4,0,-7,0,1,0,5,-4,0,0,0,0,4,0,-3,0,21,7.5,8,21,-7.5,8},{-2,0,1,0,-.4,0,-1,1,0,-.1,.4,3,4,0,-3,0,-4,7.5,52,-4,-7.5,52},{6,0,-2,0,.6,0,4,-1,0,-.3,.8,0,4,0,-3,0,35,8,34,35,-8,34},{4,0,-3,0,.6,0,4,-2,0,-.2,.2,0,4,0,-3,0,28,9,15,28,-9,15}}
  local flinch={-4,1,-1.5,-.35,-.4,-.1,-2,0,.2,.3,.7,2,0,0,0,0,15,3,39,-8,-22,18}
  local gather={0,0,-3,0,.35,0,0,-1,0,.3,0,1,2,0,-2,0,13,7,20,13,-7,20}
  local proud={1,0,1,0,-.5,0,1,1,0,-.4,1,2,2,0,-2,0,3,24,46,3,-24,46}
  local heap={-1,0,-10.6,0,.8,0,3,-6,0,.3,0,-1,6,0,6,0,17,12,9,17,-12,9}
  local push={3,0,-7,0,.8,0,3,-4,0,-.3,.3,2,6,0,6,0,20,11,9,20,-11,9}
  local knock={1,0,-.6,0,.05,0,0,0,0,.35,.1,1,0,0,0,0}
  return function(s,p)
    local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
    local wind,hit,follow=p.wind,p.hit,p.follow
    local gait=p.pace*(1-fall)
    local shake,glow,awake=0,1,1
    -- The time of the small stones from 0 to 1, their place, and the power that throws them.
    local loose,bx,by,bz,out,up=0,0,0,0,0,0
    -- The parts come loose one after the other: the shoulders, the arms and the head. A dead golem lies in a wide heap.
    local f1,f2,f3,wide=0,0,0,1
    local lump=0
    ffi.fill(F,104)
    -- A blow takes the place of a small movement that goes away slowly.
    if act=='look' or act=='knock' then k=k*(1-max(wind,hit,follow)) end
    local n=1-k
    blend(punch[1],wind*n) blend(punch[2],hit*n) blend(punch[3],follow*n)
    if k>0 then
      local odd=floor(u*63)%2*2-1
      if act=='heavy' or act=='sweep' or act=='stomp' then
        local rows=act=='heavy' and heavy or act=='sweep' and sweep or stomp
        blend(rows[1],wind*k*strain(u,at)) blend(rows[2],hit*k) blend(rows[3],follow*k)
        if act~='sweep' then
          shake=odd*(follow*follow*.8+.6*wind*ease(u/at,.5,.9))
          if u>at then loose=(u-at)/max(.05,1-at)*2 bx,by,bz,out,up=act=='heavy' and 25 or 9,act=='heavy' and 0 or 6,2,15,46 end
        end
      elseif act=='throw' then
        local v=u/at
        if v<1 then
          local g=ease(v,.42,.8)
          blend(throw[1],ease(v,0,.38)*(1-g)*k) blend(throw[2],g*(1-hit)*k)
          if v>.3 then lump=min(1,(v-.3)*8) end
        end
        blend(throw[3],hit*k) blend(throw[4],follow*k)
        if v>.4 then loose=(v-.4)*1.4 bx,by,bz,out,up=20,0,4,9,20 end
      elseif act=='flinch' then
        blend(flinch,k) loose,bx,by,bz,out,up=u,3,0,34,14,10
      elseif act=='roar' then
        local g,q,since=roar(gather,proud,k,u,at)
        shake,glow=odd*q*.5,1+.7*g
        if since>0 then loose,bx,by,bz,out,up=since*1.7,0,0,34,17,6 end
      elseif act=='kneel' then
        blend(heap,k) f1,f2,f3,wide=k,ease(k,0,.7),ease(k,.2,1),0
        glow,awake=1-k,k<.5 and 1 or 0
      elseif act=='wake' then
        local g,h=ease(u,.16,.5),ease(u,.5,.9)
        blend(heap,k*(1-g)) blend(push,k*g*(1-h))
        f1,f2,f3,wide=1-g,1-ease(u,.22,.52),1-ease(u,.46,.74),0
        shake,glow,awake=u<.25 and odd*.4 or 0,ease(u,.1,.5)+.8*sin(pi*ease(u,.6,1)),u>.7 and 1 or 0
        if u>.2 then loose=(u-.2)*1.6 bx,by,bz,out,up=4,0,14,16,24 end
      elseif act=='look' then F[9]=k*.75*sin(TAU*u) F[4]=F[4]+k*.2*sin(TAU*u-.5) F[10]=F[10]-.1*k
      elseif act=='knock' then
        -- The fists meet two times before the chest.
        local g=k*sin(pi*u)^.5
        local b=max(0,sin(TAU*2.5*u))
        blend(knock,g)
        F[0]=F[0]+g
        for i=0,1 do local j,d=17+i*3,1-2*i F[j]=F[j]+16*g F[j+1]=F[j+1]+d*(4.6+9*b)*g F[j+2]=F[j+2]+27*g end
        shake=u>.3 and u<.8 and b<.1 and odd*.4*k or 0
        if u>.4 then loose,bx,by,bz,out,up=(u-.4)*1.6,16,0,20,9,8 end
      end
    end
    if fall>0 then
      blend(heap,fall)
      f1,f2,f3=max(f1,fall),max(f2,ease(fall,0,.8)),max(f3,ease(fall,.15,1))
      glow,awake=glow*max(0,1-1.1*fall),fall<.4 and awake or 0
    end
    steps(3.2)
    local a=TAU*p.step
    local c,q=cos(a),sin(a)
    local left,right=around(p)
    -- The body sinks when a foot lands, and the shoulders follow a moment later.
    local w=2*p.step
    w=w-floor(w)
    local sink=(w<.15 and w/.15 or max(0,1-(w-.15)*2.2))*gait
    local late=max(0,1-abs(w-.3)*3.4)*gait
    local breath=sin(TAU*p.time)*(1-gait)*n*(1-fall)
    local hx,hy,hz=F[1],F[2]+2*sin(a-.3)*gait,15.6-.6*gait-1.8*sink+F[3]+shake*.6
    local yaw,pitch,roll=.2*c*gait+F[4],.26+.05*gait+F[5]+shake*.03,-.06*q*gait+F[6]
    joint(BASE,ROOT,hx,hy,hz,-.16*c*gait+.3*F[4],.35*F[5],.05*q*gait)
    local lean=.1+.42*(pitch-.26)
    torso(hx+1.5+14*sin(lean)+F[7],hy*.7,hz+14*cos(lean)+F[8]+.35*breath,yaw,pitch,roll)
    joint(FACE,UPPER,7.4,0,8.6+.3*F[12],F[9]-.75*yaw,F[10]-.75*pitch+.08,-roll*.5)
    drop(FACE,f3,20+3*wide,-1-5*wide,3.4,-.25-.6*wide,-.05,.08+.3*wide,6)
    joint(JAW,FACE,0,0,-.7*F[11],0,.6*F[11],0)
    spot(EYES,FACE,0,0,0) Z[EYES]=awake
    spot(GIRTH,BASE,0,0,0) spot(GIRTH+1,UPPER,0,0,0) Z[GIRTH],Z[GIRTH+1]=min(1,.2+glow),min(1,.2+glow)
    spot(CORE,UPPER,7.2,0,-1.9) Z[CORE]=glow*(1+.1*breath)
    spot(VEIN,UPPER,0,0,0) Z[VEIN]=glow*(1+.12*breath)
    for i=0,1 do
      local d=1-2*i
      local sx,sy,sz=from(0,d*13.4,3+F[12]-.8*late)
      local x,y,h=sx+5-d*cos(a-.45)*6*gait,sy+d*2.4,max(13.4,sz-18.3)-.6*late
      local g,j=F[0],17+i*3
      x,y,h=x*(1-g)+F[j],y*(1-g)+F[j+1],h*(1-g)+F[j+2]
      local over=max(0,min(1,(h-sz+6)/22))
      joint(PAD+i,UPPER,0,d*13,4+F[12]-.9*late+.3*breath-1.4*f1,0,.12*f1,d*(.4*over-.14*f1))
      reach(ARM+i,sx,sy,sz,x,y,h,9.5,9.5,-.6+over,d*.8,-.2)
      Z[ARM+i]=max(0,1-1.5*f2)
      -- A forearm keeps its fist.
      drop(ARM+2+i,f2,5-8*wide*i,d*(19-wide),4.2,d*(-.35+1.3*wide)+.5*i*wide,.02,0,3)
      joint(ARM+4+i,ARM+2+i,9.5,0,0,0,-pi/2,0)
      spot(VEIN+1+i,ARM+4+i,0,0,0) Z[VEIN+1+i]=glow
      local v=p.step+i*.5
      local way=i==0 and left or right
      local fx,lift=stride(v,way,1.5-4*i,gait)
      fx,lift=fx+F[13+2*i],lift+F[14+2*i]
      local fy=d*(6.2+.35*F[14+2*i])
      reach(LEG+i,hx,hy+d*4.6,hz-1,fx,fy,4.4+lift,7.8,7.8,1,d*.25,.3)
      Z[LEG+2+i]=min(1,.3+glow)
      joint(LEG+4+i,ROOT,fx,fy,4.4+lift,d*.14,curve(tread.p,v)*way*gait-.03*F[14+2*i],0)
    end
    -- The stone lies between the fists on the ground, and on top of them above the head.
    spot(LUMP,ROOT,(F[17]+F[20])*.5+2,0,(F[19]+F[22])*.5+9*ease(F[19],14,34)) Z[LUMP]=lump*min(1,3*k)
    for i=0,2 do
      local t=loose*(1+i*.12)
      local r,g=i*2.4+.6,out*t*(.6+.15*i)
      local h=bz+up*t-(bz+up)*t*t
      spot(BIT+i,ROOT,bx+cos(r)*g,by+sin(r)*g,max(1,h)) Z[BIT+i]=t>.02 and t<.98 and min(1,3*k) or 0
    end
    if s.o.flame then
      local t=p.time
      for i=0,4 do
        point(FIRE+i,UPPER,-8-4*gait+sin(TAU*(t+i*.3)),(i-2)*4.6,14+sin(TAU*(t*2+i*.37))*1.8-abs(i-2)*1.2+3*max(0,glow-1))
      end
    end
  end
end)()}
-- Leaves lie on a ball of leaves like the shingles of a roof, and their tips stand off. way is the free side of the ball, and
-- wide is the angle to each side of it that has leaves.
local function leaves(s,n,seed,way,wide,x,y,z,rx,ry,rz,...)
  local colors={...}
  for i=0,n-1 do
    local t=.5+1.35*((i*.618034+seed*.37)%1)
    local a=way+(((i+.5)/n)*2-1)*wide
    local function at(t,a,k) return {x+rx*k*sin(t)*cos(a),y+ry*k*sin(t)*sin(a),z+rz*k*cos(t)} end
    local w=.34/max(.45,sin(t))
    tri(s,at(t-.2,a-w,1),at(t-.2,a+w,1),at(t+.5,a+(chance(i,seed)-.5)*.5,1.24),colors[i%#colors+1],.4)
  end
end
-- The options of a treant: c the bark, leaf leaf2 leaf3 the crown, beard, eye, and k the size. With bare the tree is sick, so it
-- has boughs with thorns and only the last leaves.
M.treant={build=function(s,o)
  local m=s.m
  m.size,m.tread,m.leg=o.k or 1,TREAD,2
  local c=o.c or 0x6b4a2e
  local c2,c3=tone(c,.76),tone(c,1.16)
  local l=o.leaf or 0x55833a
  local l2,l3=o.leaf2 or tone(l,.8),o.leaf3 or tone(l,1.22)
  local eye,moss=o.eye or 0xffd34a,o.beard or 0x86a04a
  -- The trunk: long ridges of bark that turn around a dark core.
  bond(s,BASE,0,0,-1,UPPER,0,0,2,6.4,6.6,c2)
  for i=0,6 do
    local a=i*TAU/7+.35
    bond(s,BASE,cos(a)*5.2,sin(a)*5.8,-2,UPPER,cos(a+.5)*4.6,sin(a+.5)*5.6,5+chance(i,5)*3,2.3+.5*chance(i,2),2.2,i%3==1 and c3 or i%2==0 and c or tone(c,.88))
  end
  s.node=UPPER
  egg(s,-.6,0,6,5.6,7.4,5,c)
  -- The face. It has its own node, because it goes back into the bark when the treant sleeps.
  s.node=FACE
  for d=-1,1,2 do
    egg(s,6.2,d*2.9,2.2,1.4,2,1.7,0x1c1018)
    limb(s,7.3,d*.7,3.4,5.2,d*5.4,6.4,1.5,1.2,c3)
  end
  limb(s,6.4,0,3,9.4,0,-.4,1.5,1.7,c3)
  limb(s,6.7,-3.6,-2.6,6.7,3.6,-2.6,1.2,1.2,c)
  s.node=EYES
  for d=-1,1,2 do dot(s,7.5,d*2.8,2,eye,3,3,2) end
  s.node=CORE
  egg(s,6,0,-4.2,1.6,3.4,2.2,0x1c1018)
  for i=-1,1 do tri(s,{7.4,i*2-.9,-3},{7.4,i*2+.9,-3},{7.6,i*2,-5.4},0xd8c08a,1) end
  s.node=JAW
  limb(s,6.6,-3.4,-5.2,6.6,3.4,-5.2,1.5,1.5,c)
  for i=-2,2 do limb(s,7.4,i*1.6,-5.8,8.4-abs(i)*.7,i*1.9,-12.6+abs(i)*2,1.4,.4,i%2==0 and moss or tone(moss,.8)) end
  for i=0,1 do
    local d=1-2*i
    -- A leg stands on five roots.
    s.node=LEG+i limb(s,0,0,0,8,0,0,4.6,3.9,c) limb(s,1,d*2,1.4,8,d*1.4,2,2.9,2,c3)
    s.node=LEG+2+i limb(s,0,0,0,8,0,0,3.7,3.3,c2) limb(s,.5,d*1.6,1.6,7.4,d*1.2,1.8,1.7,1.4,c)
    s.node=LEG+4+i
    for k,q in ipairs{{8,-1,1.9},{5.4,5,1.7},{4.6,-5.4,1.7},{-5.6,d*1.4,1.6}} do limb(s,0,0,0,q[1],q[2],-3,q[3],.5,k%2==0 and c2 or c) end
    -- A branch for an arm, with a knot at the elbow, a twig and four fingers.
    s.node=PAD+i egg(s,0,0,0,4.4,4.2,4.6,c3)
    s.node=ARM+i limb(s,0,0,0,10.5,0,0,3.3,2.5,c)
    s.node=ARM+2+i ball(s,0,0,0,3.1,c3) limb(s,0,0,0,10.5,0,0,2.4,3,c2) limb(s,4,0,1.4,6.6,d*3.4,6,1,.4,c)
    s.node=ARM+4+i
    for k=-1,1 do limb(s,0,k*1.5,.3,6.2-abs(k)*.8,k*2.9,-.5,1.3,.4,k==0 and c or c3) end
    limb(s,-.6,-d*1.6,-.6,3.6,-d*3.8,-1.8,1.2,.4,c)
  end
  if o.bare then
    -- The crown of a sick tree: bare boughs with thorns, and the last leaves at their ends.
    for i,q in ipairs{{0,-1,2,7,-3,6,17},{1,0,5,6,3,16,12},{2,1,-5,6,0,-15,14},{3,-4,0,6,-13,-4,12},{0,3,-1,8,7,-5,15},{1,-3,4,6,-9,12,15}} do
      local n,x,y,z=CROWN+q[1],q[5],q[6],q[7]
      s.node=n
      -- A bough goes up, then it bends out.
      local mx,my,mz=q[2]+(x-q[2])*.35,q[3]+(y-q[3])*.35,z*.55
      bond(s,UPPER,q[2],q[3],q[4],n,mx,my,mz,2.4,1.6,c) limb(s,mx,my,mz,x,y,z,1.6,.4,c)
      limb(s,mx,my,mz,mx-(y-my)*.35,my+(x-mx)*.35,mz+8,1.1,.2,c3)
      limb(s,(mx+x)/2,(my+y)/2,(mz+z)/2,(mx+x)/2+(chance(i,3)-.5)*4,(my+y)/2+(chance(i,4)-.5)*4,(mz+z)/2+5.4,.9,.2,c2)
      for k=0,5 do
        local a,h=k*2.39996+i,.9-k*.34
        local dx,dy=cos(a)*sqrt(1-h*h),sin(a)*sqrt(1-h*h)
        local g=4.4+2*chance(i*7+k,3)
        tri(s,{x-dy*1.5,y+dx*1.5,z+.6},{x+dy*1.5,y-dx*1.5,z-.6},{x+dx*g,y+dy*g,z+h*g-.8},k%3==0 and l3 or k%3==1 and l or l2)
      end
    end
  else
    -- The crown: balls of leaves on four nodes that follow the trunk late.
    for i,q in ipairs{{0,0,0,9,9.6,11,7,6,pi,1.5},{1,1,9.6,5.6,7,7,5.6,8,1.4,1.65},{2,-.4,-10,7,7.4,7,5.6,8,-1.5,1.65},{3,6.6,.6,7.4,6,7.6,5,8,0,1.65},{1,-6.4,5.4,5,6,6.4,5.2,7,2.6,1.65},{2,-6.8,-5,6.6,6,6.4,5.2,6,-2.7,1.65},{0,-.8,1,14.2,6.6,7.6,4.6,13,.3,pi}} do
      s.node=CROWN+q[1]
      local a,b=i%3==0 and l3 or i%2==0 and l or l2,i%2==0 and l2 or l
      egg(s,q[2],q[3],q[4],q[5],q[6],q[7],a)
      leaves(s,q[8],i*1.7,q[9],q[10],q[2],q[3],q[4],q[5],q[6],q[7],b,l3,a)
    end
    for i,q in ipairs{{1,0,3.6,8,1,9,5},{2,0,-4,8,0,-9,6},{3,2.4,0,9,5,1,6}} do bond(s,UPPER,q[2],q[3],q[4],CROWN+q[1],q[5],q[6],q[7],2.5,1.8,c) end
  end
  -- Leaves that fall, and roots that come out of the ground.
  for i=0,5 do s.node=BIT+i limb(s,-1.3,0,0,2.9,0,0,1.35,.15,i%2==0 and l or l3) end
  for i=0,2 do s.node=ROOTS+i limb(s,0,0,-1,2.4,0,8,2.6,1.9,c2) limb(s,2.4,0,8,-2,1,16.5,1.9,.2,c3) end
end,acts={'flinch','roar','heavy','sweep','stomp','root','raise','sleep','wake','look','rustle'},idle={{'look',3},{'rustle',1.4},{'rustle',1.4}},held=.9,joins={wake='sleep'},
move=(function()
  local rake={{-2,-1,-.5,-.75,-.1,-.1,0,0,.2,-.15,.3,1,5,0,0,0,13,13,20,-7,-21,42},{4,1,-2,.65,.3,.06,2,-1,-.2,.2,.7,0,5,0,0,0,-2,17,20,27,1,19},{2,1,-2,.9,.28,.08,1,-1,-.3,.25,.3,0,5,0,0,0,-3,16,18,17,14,13}}
  local blows={
    heavy={{-3,0,1.4,0,-.38,0,-1,1,0,-.3,.6,3,3,0,-3,0,1,8,56,1,-8,56},{6,0,-6,0,.85,0,4,-4,0,.4,1,-1,3,0,-3,0,28,6,5,28,-6,5},{5,0,-6,0,.8,0,4,-4,0,.3,.3,0,3,0,-3,0,27,7,5,27,-7,5}},
    sweep={{-1,-1,-2.5,-1.25,.1,-.05,0,0,.3,0,.3,0,3,0,-3,0,9,11,22,-22,-16,26},{1,0,-3,.15,.2,0,0,0,0,0,.8,0,3,0,-3,0,-3,17,20,34,-12,15},{1,1,-3,1.3,.2,.05,0,0,-.3,0,.3,0,3,0,-3,0,-13,8,22,16,30,16}},
    stomp={{-3,-4,1.4,.1,-.2,.2,-1,0,0,.1,.3,1,8,14,0,0,4,22,42,4,-22,36},{4,1,-5,-.1,.4,.03,1,-2,0,.3,.8,-1,5,0,0,0,9,21,15,9,-20,15},{3,1,-4.4,-.1,.34,.03,1,-2,0,.2,.3,-1,5,0,0,0,8,21,16,8,-20,16}},
    root={{-2,0,1,.2,-.25,.05,0,0,0,-.1,.3,2,4,0,-4,0,10,14,22,6,-9,56},{6,-2,-7,.35,.75,-.1,4,-3,0,.3,.7,0,4,0,-4,0,8,17,14,25,-7,2.6},{6,-2,-7,.35,.72,-.1,4,-3,0,.2,.2,0,4,0,-4,0,8,17,14,25,-7,2.6}},
    raise={{1,0,-4,0,.4,0,1,-1,0,.2,.1,1,0,0,0,0,15,12,9,15,-12,9},{-1,0,1.4,0,-.25,0,0,1,0,-.25,.8,2,0,0,0,0,4,18,51,4,-18,51},{-1,0,1,0,-.2,0,0,1,0,-.1,.5,2,0,0,0,0,5,18,50,5,-18,50}}}
  local flinch={-4,1,-1,-.3,-.35,-.08,-1,0,.2,-.35,.7,2,0,0,0,0,13,5,43,-6,-21,24}
  local gather={1,0,-2.5,0,.35,0,0,-1,0,.2,0,1,2,0,-2,0,15,8,20,15,-8,20}
  local proud={0,0,1,0,-.35,0,0,1,0,-.2,1,2,2,0,-2,0,3,24,41,3,-24,41}
  local tree={0,0,3.7,0,-.12,0,0,0,0,0,0,0,-1.5,0,2.5,0,-6,6,51,-6,-6,51}
  local push={2,0,-3,0,.3,0,1,-1,0,.2,1,1,0,0,0,0,15,16,16,15,-16,16}
  local dead={0,0,1.4,.1,-.12,0,0,0,0,0,.7,0,-1.5,0,2.5,0,-5,21,36,-6,-18,24}
  return function(s,p)
    local act,k,u,at,fall=p.act,p.k or 0,p.u or 0,max(.01,p.at or 1),p.fall
    local wind,hit,follow=p.wind,p.hit,p.follow
    local gait=p.pace*(1-fall)
    -- quake moves the crown to and fro, and the trunk a little. shed is the time of the leaves that fall, from 0 to 1.
    -- grow is the length of the right arm. hide moves the face back into the bark.
    local quake,shed,grow,awake,still,sprout,hide=0,0,1,1,0,0,0
    -- A blow takes the place of a small movement that goes away slowly.
    if act=='look' or act=='rustle' then k=k*(1-max(wind,hit,follow)) end
    local n=1-k
    ffi.fill(F,104)
    blend(rake[1],wind*n) blend(rake[2],hit*n) blend(rake[3],follow*n)
    if k>0 then
      local odd=floor(u*63)%2*2-1
      local rows=blows[act]
      if rows then
        blend(rows[1],wind*k*strain(u,at)) blend(rows[2],hit*k) blend(rows[3],follow*k)
        if act=='sweep' then grow=1+.45*k*max(.6*wind,hit,follow)
        elseif act=='root' then
          grow=1+.25*k*max(hit,follow)
          sprout=ease(u,at,at+.12)*(1-ease(u,.86,1))*k
        end
        quake=odd*k*(act=='raise' and max(hit,follow) or follow*follow)
        if u>at then shed=(u-at)/max(.05,1-at) end
      elseif act=='flinch' then blend(flinch,k) quake,shed=odd*k*.7,u*.5
      elseif act=='roar' then
        local _,q,since=roar(gather,proud,k,u,at)
        quake,shed=odd*q*1.3,max(0,since)*1.2
      elseif act=='sleep' then blend(tree,k) still,awake,hide=k,k<.5 and 1 or 0,ease(k,.4,1)
      elseif act=='wake' then
        -- The face comes out of the bark first. Then the arms come down, and one foot after the other leaves the ground.
        local g,h=ease(u,.34,.62),ease(u,.7,.98)
        blend(tree,k*(1-g)) blend(push,k*g*(1-h))
        still,awake,hide=1-g,u>.14 and 1 or 0,1-ease(u,.04,.26)
        quake=u>.2 and u<.7 and odd*k or 0
        shed=max(0,u-.24)*1.4
      elseif act=='look' then F[4]=F[4]+k*.42*sin(TAU*u) F[9]=F[9]-k*.25*sin(TAU*u-.7) F[11]=.3*k*max(0,sin(TAU*u*1.5))
      elseif act=='rustle' then quake,shed=odd*k*sin(pi*u)*.8,u F[12]=k*sin(pi*u) end
    end
    if fall>0 then blend(dead,fall) awake=fall<.5 and awake or 0 end
    steps(3)
    -- The feet of a tree stand close together. From here, F[23] and F[24] say how close.
    if act~='sleep' then F[23],F[24]=0,0 end
    -- The arms of a tree without leaves are two more boughs.
    if s.o.bare then F[18],F[21]=F[18]+8*still,F[21]-8*still end
    if act=='wake' then
      for i=0,1 do
        local g=ease(u,.3+.17*i,.5+.17*i)
        F[13+2*i],F[14+2*i],F[23+i]=(4*i-1.5)*(1-g)*k,6*sin(pi*g)*k,(1-g)*k
      end
    end
    -- A leaf swings from side to side while it falls. The ground is the place of the root before the body falls.
    for i=0,5 do
      local t=fall>.7 and (fall-.7)/.3 or shed*(1+.15*(i%3))-.06*i
      local n=BIT+i
      if t<=0 or t>=1 and fall==0 or i>3 and act=='rustle' then Z[n]=0
      else
        local r,b=9+i%3*4,i*2.4+.5
        local x,y,z=cos(b)*r,sin(b)*r,46-44*t+3*sin(t*9+i)
        if fall>0 then x,y,z=x*1.3-24,y*1.4,max(.4,(1-t)*(16+i*3)) else x,y=x+5*sin(t*8+i),y+4*cos(t*7+i*2) end
        joint(n,ROOT,x,y,z,b+t*4,fall>0 and .1 or sin(t*9+i)*.9,fall>0 and .15 or cos(t*8+i)*.8) Z[n]=fall>0 and 1 or min(1,3*k)
      end
    end
    -- The dead tree falls on its back.
    if fall>0 then joint(ROOT,ROOT,25*fall,0,7*fall,0,-pi/2*fall,0) end
    local a=TAU*p.step
    local c,q=cos(a),sin(a)
    local left,right=around(p)
    local w=2*p.step
    w=w-floor(w)
    local sink=(w<.15 and w/.15 or max(0,1-(w-.15)*2.2))*gait
    local late=max(0,1-abs(w-.3)*3.4)*gait
    local sway=(1-gait)*(1-still)*(1-fall)
    local breath=sin(TAU*p.time)
    -- The trunk is stiff, so the whole body leans from foot to foot.
    local hx,hy,hz=F[1],F[2]+2.2*sin(a-.3)*gait,16.4-.4*gait-1.5*sink+F[3]+.3*quake
    local yaw,pitch,roll=.18*c*gait+F[4],.12+.05*gait+F[5]+.012*quake,-.09*sin(a-.3)*gait+F[6]+.012*breath*sway
    joint(BASE,ROOT,hx,hy,hz,-.16*c*gait+.3*F[4],.3*F[5],.5*roll)
    torso(hx+13*sin(pitch*.5)+F[7],hy+.4*sin(a-.8)*gait,hz+13*cos(pitch*.5)+F[8]+.3*breath*sway,yaw,pitch,roll)
    local mouth=F[11]
    spot(FACE,UPPER,-2.9*hide,0,0)
    spot(EYES,FACE,0,0,0) Z[EYES]=awake
    spot(CORE,FACE,0,0,-1.8*mouth+1.6) stretch(CORE,1,1,.35+.9*mouth) Z[CORE]=hide<.6 and 1 or 0
    joint(JAW,UPPER,-1.3*hide,0,1.8-4.6*mouth,0,.12*mouth,0)
    -- The crown follows the trunk late. On the ground it bends up behind the head, so its leaves show and not its lower side.
    local lie=s.o.bare and 0 or fall
    local cw,cp,cr=F[9]-.1*c*gait,F[10]-.3*hit+.12*follow+.05*sin(2*a-1)*gait-.06*late,.1*sin(a-1.3)*gait
    for i=0,3 do
      local e=p.time+i*.27
      joint(CROWN+i,UPPER,-2-2*still+4*fall-9*lie,0,10-2.6*still-.6*late+.4*sin(TAU*e)*sway+9*lie,cw+quake*.05*(i%2*2-1),cp+.025*sin(TAU*e)*(1-fall)+1.4*lie,cr+.02*sin(TAU*e-1)*(1-fall)+quake*.07)
      stretch(CROWN+i,1+.12*still-.2*fall,1+.14*still+.06*fall,1-.06*fall)
    end
    for i=0,1 do
      local d=1-2*i
      local sx,sy,sz=from(0,d*7.8,5+F[12]-.8*late)
      local x,y,h=sx+6-d*cos(a-.45)*6.5*gait+.4*sin(TAU*p.time+i*2)*sway,sy+d*6.4,max(13,sz-17.6)-.5*late
      local g,j=F[0],17+i*3
      x,y,h=x*(1-g)+F[j],y*(1-g)+F[j+1],h*(1-g)+F[j+2]
      local over=max(0,min(1,(h-sz+6)/22))
      spot(PAD+i,UPPER,0,d*7.4,5.4+F[12]-.8*late)
      local l=i==1 and grow or 1
      -- The elbows of a sleeping tree hide in the leaves too.
      reach(ARM+i,sx,sy,sz,x,y,h,10.5*l,10.5*l,-.6+over*(1-still),d*.8,-.2)
      if l~=1 then stretch(ARM+i,l,1,1) stretch(ARM+2+i,l,1,1) end
      -- The fingers open in a roar and close around a blow. Under the ground they do not show.
      joint(ARM+4+i,ARM+2+i,10.5,0,0,0,.25-.5*F[11]*(1-hit)+.3*wind,0)
      -- The hands of a sleeping tree hide in the leaves.
      Z[ARM+4+i]=(i==1 and act=='root' and max(hit,follow)>.5 or still>.6 and not s.o.bare) and 0 or 1
      local v=p.step+i*.5
      local way=.9*(i==0 and left or right)
      local fx,lift=stride(v,way,1.5-4*i,gait)
      fx,lift=fx+F[13+2*i],lift+F[14+2*i]
      local fy=d*(6.6-3.4*F[23+i]+.35*F[14+2*i])
      reach(LEG+i,hx,hy+d*4,hz-1,fx,fy,3.4+lift,8,8,1,d*.25,0)
      joint(LEG+4+i,ROOT,fx,fy,3.4+lift,d*(.2+.3*still),curve(tread.p,v)*way*gait-.03*F[14+2*i]+.5*fall,0)
    end
    for i=0,2 do
      local e=min(1,max(0,sprout*1.5-.25*i))
      Z[ROOTS+i]=e
      if e>0 then joint(ROOTS+i,ROOT,27+i%2*7,-15+i*8,0,i*2.4+.6,.2,.12*i) stretch(ROOTS+i,e,e,e*(1.08-.16*(i%2))) end
    end
  end
end)()}
end

-- A dragon with a long neck and two wings.
local COIL,THROAT,SAIL=20,28,36
M.dragon={build=function(s,o)
  local m=s.m
  m.size,m.four,m.trot=o.k or 1,true,true
  local c,b=o.c,o.belly or 0xe8c070
  for l=0,3 do
    bond(s,UPPER+l,0,0,0,LOWER+l,0,0,0,2.6,1.8,c) bond(s,LOWER+l,0,0,0,PAW+l,0,0,0,1.8,1.4,c)
    s.node=PAW+l egg(s,.8,0,-.3,2.2,1.6,1,c)
  end
  s.node=BODY
  limb(s,-7,0,1,7,0,2,4.6,5.2,c) egg(s,1,0,-1,8,3.8,3.4,b)
  local pr=3.6
  for i=0,6 do
    local r=3.2-i*.4
    if i==0 then bond(s,BODY,-9,0,1,COIL,0,0,0,pr,r,c) else bond(s,COIL+i-1,0,0,0,COIL+i,0,0,0,pr,r,c) end
    s.node=COIL+i
    if i%2==0 then limb(s,0,0,r,-1,0,r+2.6,.9,.3,o.spike or bone) end
    pr=r
  end
  pr=3.8
  for i=0,4 do
    local r=3.4-i*.2
    if i==0 then bond(s,BODY,8,0,4,THROAT,0,0,0,pr,r,c) else bond(s,THROAT+i-1,0,0,0,THROAT+i,0,0,0,pr,r,c) end
    s.node=THROAT+i
    limb(s,-1.4,0,2.4,-3,0,5,.9,.3,o.spike or bone)
    pr=r
  end
  s.node=SKULL
  egg(s,2,0,.4,4,3,2.8,c) limb(s,4,0,0,9,0,-1.2,2.3,1.6,c)
  for d=-1,1,2 do limb(s,0,d*2,2,-5,d*3.4,5.6,1.1,.3,o.spike or bone) dot(s,5,d*2,1.6,o.eye or 0xffe14a,3,1,1) end
  -- The lower jaw opens for a bite and for fire.
  s.node=MANE
  limb(s,3,0,-1.4,8,0,-2.6,1.4,1,c)
  s.node=NECK
  ball(s,9,0,-3,1.7,0xffc93c,true)
  local wing=o.wing or c
  for i=0,1 do
    local d=1-2*i
    local a,b={0,0,0,SAIL+i},{0,0,0,SAIL+2+i}
    local w1,w2,w3={0,0,0,SAIL+4+i},{0,0,0,SAIL+6+i},{-9,d*9,1,BODY}
    tri(s,a,b,w2,wing) tri(s,b,w1,w2,wing) tri(s,a,w2,w3,wing)
    bond(s,SAIL+i,0,0,0,SAIL+2+i,0,0,0,1.5,1.2,c) bond(s,SAIL+2+i,0,0,0,SAIL+4+i,0,0,0,1.1,.5,c) bond(s,SAIL+2+i,0,0,0,SAIL+6+i,0,0,0,.8,.4,c)
  end
end,move=function(s,p)
  local t,gait,fall=p.step,p.pace*(1-p.fall),p.fall
  local a,b=TAU*t,TAU*p.time
  local z=9*(1-fall)+4.4*fall+(.5*sin(2*a)-.6)*gait+.3*sin(b)*(1-gait)*(1-fall)-1.2*p.wind
  local pitch=.02*sin(2*a+1)*gait-.08*p.wind+.1*p.hit
  joint(BODY,ROOT,-1.5*p.wind+3*p.hit+p.follow,0,z,.05*sin(a)*gait,pitch,.05*sin(a+.5)*gait+.5*fall)
  local walk,trot=paws[0],paws[1]
  local u=min(1,p.run)
  for l=0,3 do
    local i,d=l<2 and -1 or 1,l%2==0 and 1 or -1
    local v=t-(beats[0][l+1]+(beats[1][l+1]-beats[0][l+1])*u)
    local x=(curve(walk.x,v)*(1-u)+curve(trot.x,v)*u)*9*gait-i*d*.8*(1-gait)
    local h=max(0,curve(walk.z,v)*(1-u)+curve(trot.z,v)*u)*9*gait
    local hx,hz=i*6,z-i*6*sin(pitch)
    x,h=i*6+x+(i<0 and .6 or .4)+fall*i*3,1.3+h
    local kx,kz
    kx,kz,x,h=bend(hx,hz,x,h,4.9,4.3,i<0 and -1 or 1)
    spot(UPPER+l,ROOT,hx,d*4,hz) spot(LOWER+l,ROOT,kx,d*6,kz)
    joint(PAW+l,ROOT,x,d*6,h,0,.5*gait*min(1,(h-1.3)/2),0)
  end
  -- The tail follows the body with a wave that grows toward its end.
  for i=0,6 do
    spot(COIL+i,ROOT,-12-i*2.8+.3*i*sin(b)*.3,sin(i*.6-a-.5)*(i*.65)*(.35+.65*gait)+sin(b*.5-i*.4)*i*.35*(1-fall),max(1.2,z-i*1.7))
  end
  local rear=6*p.wind-6*p.hit-1*p.follow
  local far=-4*p.wind+5*p.hit+3*p.follow
  local x,h
  for i=0,4 do
    local v=(i+1)/5
    x,h=8+v*8+far*v+.7*sin(2*a-v*2)*gait*v,z+4+sin(v*1.7)*12*(1-fall)+rear*v+.5*sin(b-v)*v*(1-fall)
    if fall>0 then x,h=x+v*5*fall,h+(3.4-h)*fall end
    spot(THROAT+i,ROOT,x,0,h)
  end
  joint(SKULL,ROOT,x,0,h,0,-.18*p.wind+.12*p.hit+.05*sin(b)*(1-fall),0)
  joint(MANE,SKULL,0,0,0,0,.42*p.hit+.1*p.wind+.15*fall,0)
  spot(NECK,SKULL,0,0,0)
  Z[NECK]=p.hit>.25 and 1 or 0
  -- The wings beat with the slow clock. A wing folds a little on the way up.
  local flap=sin(b)*(1-fall)
  local lag=sin(b-.9)*(1-fall)
  local up=9*p.wind-6*p.hit-9*fall
  for i=0,1 do
    local d=1-2*i
    spot(SAIL+i,ROOT,3,d*4,z+5)
    spot(SAIL+2+i,ROOT,-2,d*15,z+16+6.5*flap+up)
    spot(SAIL+4+i,ROOT,-7-1.5*lag,d*(27-1.5*flap),z+9+9.5*lag+up)
    spot(SAIL+6+i,ROOT,-11,d*19,z+3+4*lag+up*.4)
  end
end}
M.wisp={build=function(s,o)
  s.m.size=o.k or 1
  for i=0,6 do s.node=LINK+i ball(s,0,0,0,1.8-i*.18,o.c2 or o.c,true) end
  s.node=BODY ball(s,0,0,0,4,o.c,true) ball(s,1,0,.6,2.2,0xffffff,true)
end,move=function(s,p)
  local a=TAU*p.time
  local z=(13+1.6*sin(a)+2.5*p.wind-1.5*p.hit)*(1-p.fall)+2*p.fall
  spot(BODY,ROOT,3*p.hit-p.wind,0,z)
  Z[BODY]=1+.12*sin(a*2)+.25*p.wind-.4*p.fall
  for i=0,6 do
    local r=i*.9+a
    spot(LINK+i,ROOT,cos(r)*(3+i*.6)-p.pace*i*.8,sin(r)*(3+i*.6),(z-i*1.1+sin(r*2)*2)*(1-p.fall)+p.fall)
  end
end}

-- The packs add models. They use the same helpers as the models in this file.
M.kit={Rig=Rig,ROOT=ROOT,TAU=TAU,keys=keys,curve=curve,legs=legs,paws=paws,beats=beats,bend=bend,reachOut=reachOut,chop=chop,topple=topple,weapon=weapon}
require('more').each('models',M,M.kit)

-- The code of a pose is long and has many branches. The compiler would work on it for whole frames and gain little,
-- so it compiles only the small functions that a pose calls.
if jit then for _,model in pairs(M) do if type(model)=='table' and model.move then jit.off(model.move) end end end

-- Looks ----------------------------------------------------------------------------
-- A body plan lists its movements in acts. Their numbers go into the key of a picture, so a list has at most 20 rows.
-- A rider uses his own movements first. The other ones move the mount.
local lists={}
local function movements(kind,mount)
  local id=kind..'+'..(mount or '')
  local t=lists[id]
  if not t then
    t={own=0}
    lists[id]=t
    for i,plan in ipairs{kind,mount} do
      for _,name in ipairs(M[plan].acts or {}) do if not t[name] then t[#t+1]=name t[name]=#t end end
      if i==1 then t.own=#t end
    end
    assert(#t<=38,'Too many movements in '..id)
  end
  return t
end
-- A look holds the recorded shapes of one figure. A rider also holds the shapes of the mount.
-- The options of a mount can name its body plan in the field model. The plan of a beast is the normal one.
local mounts=setmetatable({},{__mode='k'})
function M.look(kind,o)
  local s=Rig.record(M[kind],o)
  local mount=o.mount
  local body=kind
  if mount then
    body=mount.model or 'beast'
    if not mounts[mount] then mounts[mount]=Rig.record(M[body],mount) end
    s.mount=mounts[mount]
  end
  -- The length of a leg in pixels gives the length of a stride.
  local q=s.mount or s
  local m=q.m
  s.model,s.size=kind,m.size or 1
  s.leg=(m.leg and m.leg*13.6 or m.H and m.z-m.foot or 9)*s.size
  -- The body that touches the ground gives the kind of step. flap is the number of wing beats in one second.
  s.body,s.four,s.trot=body,m.H~=nil or m.four,m.trot
  s.flap=m.flap or 1.7/math.sqrt(s.size)
  s.acts=movements(kind,mount and body)
  s.idle=not mount and (m.idle or M[kind].idle) or nil
  -- A pose that stays takes held seconds, for one look or for the whole plan.
  s.held,s.joins=m.held or M[kind].held,M[kind].joins
  s.shapes=s.count+(s.mount and s.mount.count or 0)
  return s
end
-- The same figure in another size, such as a champion. Both share the recorded shapes, so this costs no time.
function M.grow(s,k)
  local q={}
  for name,v in pairs(s) do q[name]=v end
  q.grown,q.size,q.leg=(s.grown or 1)*k,s.size*k,s.leg*k
  if not (s.mount or s).m.flap then q.flap=s.flap/sqrt(k) end
  if s.tall then q.tall,q.wide=s.tall*k,s.wide*k end
  return q
end
-- Measure a look at rest, in pixels: tall is its height above the ground, and wide is half of its width.
-- The name and the bar of a creature stand above tall. The scene uses both for the margin of the view.
function M.measure(s)
  local motion=require 'motion'
  local out=ffi.new('tk_shape[?]',s.shapes+1)
  -- The compiler learns the pose code from its first calls. These calls differ from the ones of a frame,
  -- and with them each later frame needs a third more time for its figures. So the compiler must not see them.
  local compile=jit and jit.status()
  if compile then jit.off() end
  s.tall,s.wide=0,0
  for k=0,2 do
    local e={x=0,y=0,fx=cos(k*pi/2+pi/4),fy=sin(k*pi/2+pi/4),def={fly=s.o.wings and 1 or nil}}
    local a=motion.update(e,s,0,8)
    M.trace(s,a.angle,a.pose,out,0)
    local x0,y0,x1,y1=Rig.bounds()
    s.tall,s.wide=max(s.tall,-y0/2),max(s.wide,-x0/2,x1/2)
  end
  if compile then jit.on() end
  return s
end
-- Write the shapes of a look for one pose. Return the next free place in the list.
function M.trace(s,angle,p,out,n)
  local mount=s.mount
  p.gaze,p.ride=0,mount~=nil
  if s.model=='human' then
    -- A person who shows the side turns a little toward the camera. A rider turns only the head.
    local a=(s.o.tusk and .37 or .28)*sin(angle)^3
    if mount then p.gaze=a else angle=angle-a end
  end
  if not mount then
    Rig.view(angle,2*s.size)
    s:move(p)
    return Rig.trace(s,out,n)
  end
  -- The rider strikes, and the mount keeps its gait. In a movement of the mount, the rider sits still.
  Rig.view(angle,2*s.size)
  local act,wind,hit,follow=p.act,p.wind,p.hit,p.follow
  local carried=act and s.acts[act]>s.acts.own
  if carried then mount:move(p) p.act,p.wind,p.hit,p.follow=nil,0,0,0
  else p.act,p.wind,p.hit,p.follow=nil,0,0,0 mount:move(p) p.act,p.wind,p.hit,p.follow=act,wind,hit,follow end
  n=Rig.trace(mount,out,n)
  -- The rider sits on the back of the mount and follows half of its pitch.
  local q=mount.m.seat
  local k=2*(s.m.size or 1)*(s.grown or 1)
  if q then Rig.seat(q[1],q[2],q[3],q[4],k,s.m.hip)
  else Rig.seat(TRUNK,-.8,0,mount.m.R*1.3,k,s.m.hip) end
  s:move(p)
  p.act,p.wind,p.hit,p.follow=act,wind,hit,follow
  return Rig.trace(s,out,n)
end
if jit then jit.off(M.trace) end
return M
