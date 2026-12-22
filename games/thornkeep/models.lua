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
M.ghost={build=function(s,o)
  s.m.size=o.k or 1
  for i=0,7 do local u=i/7 s.node=LINK+i egg(s,0,0,0,1.2+u*3.2,1.4+u*4,2.2,o.c) end
  for i=0,1 do
    bond(s,BODY,.5,(1-2*i)*4.4,12.5,LEG+16+i,0,0,0,1.6,.9,o.c)
    s.node=LEG+16+i
    for k=-1,1 do limb(s,0,0,0,3,k*1.6,-1,.6,.35,o.claw or bone) end
  end
  s.node=BODY+1
  egg(s,1,0,18,3.6,3.5,4.2,o.hood or o.c) egg(s,2.6,0,17.6,2.6,2.5,3,0x181024)
  for d=-1,1,2 do dot(s,5.4,d*1.2,18,o.eye or 0x8ff7ff,3,1,2) end
  if o.crown then for i=0,5 do local a=i*pi/3 limb(s,1+cos(a)*3.2,sin(a)*3.2,21,1+cos(a)*3.8,sin(a)*3.8,25,.9,.4,o.crown) end end
end,move=function(s,p)
  local a=TAU*p.time
  local z=(6+1.3*sin(a))*(1-p.fall)+p.fall
  local lean=.16*p.pace-.12*p.wind+.3*p.hit+.2*p.follow
  local down=1-.55*p.fall
  joint(BODY,ROOT,0,0,z,0,lean,0) stretch(BODY,1,1,down)
  joint(BODY+1,ROOT,0,0,z,0,lean+.04*sin(a-.6),0) stretch(BODY+1,1,1,down)
  for i=0,7 do
    local u=i/7
    local v=1-u
    spot(LINK+i,BODY,-3+u*3-p.pace*3*v+sin(i*1.2-a)*1.1*v,sin(i*1.5-a*1.3)*1.9*v,u*13)
  end
  for i=0,1 do
    local d=1-2*i
    spot(LEG+16+i,BODY,5-4*p.wind+4.5*p.hit+2*p.follow,d*(5-1.2*p.hit),10+6*p.wind+.8*sin(a+d))
  end
end}
M.golem={build=function(s,o)
  s.m.size=o.k or 1
  local c,h=o.c,o.core or 0x74f2ff
  for i=0,1 do
    s.node=LEG+i box(s,0,0,3.4,6,5,7,c)
    s.node=TOE+i box(s,0,0,0,6.4,6.4,8.6,c)
  end
  s.node=BODY box(s,0,0,0,7,10,7,c)
  s.node=BODY+1
  box(s,0,0,0,9,15,10,c)
  for d=-1,1,2 do box(s,0,d*9.6,1,6,6,6,c) end
  ball(s,4.4,0,.5,2,h,true)
  if o.spike then for i=-1,1 do limb(s,-2,i*5,5,-4,i*6.4,12-abs(i)*2,2,.4,o.spike) end end
  if o.flame then for i=0,8 do local a=i*2.4 bond(s,BODY+1,cos(a)*4,sin(a)*6,5,STING+i%3,cos(a)*4-1,sin(a)*6,10,1.8,.4,i%2==0 and 0xff7a2a or 0xffc93c,true) end end
  s.node=BODY+2
  box(s,0,0,0,7,8,6,c)
  for d=-1,1,2 do dot(s,4.6,d*1.8,.5,h,3,2,1) end
end,move=function(s,p)
  topple(p,16,5)
  local a=TAU*p.step
  local c=cos(a)*p.pace
  local sway=sin(a)*p.pace
  local lean=.06*p.pace-.12*p.wind+.24*p.hit+.16*p.follow
  local z=11-.7*p.pace*(1-abs(sway))+.25*sin(TAU*p.time)*(1-p.pace)
  joint(BODY,ROOT,0,sway*1.2,z,-.12*c,lean*.4,-.05*sway)
  joint(BODY+1,BODY,lean*6,0,8,.3*c,lean*.8,-.02*sway)
  joint(BODY+2,BODY+1,2,0,7.5,-.2*c,-lean*.6,.05*sway)
  for i=0,1 do
    local d=1-2*i
    local u=p.step+i*.5
    joint(LEG+i,ROOT,curve(legs.walk.x,u)*.9*p.pace+(d*-1.2)*(1-p.pace),d*4.4,max(0,curve(legs.walk.z,u))*1.1*p.pace,0,curve(legs.walk.p,u)*.35*p.pace,0)
    -- Both fists rise over the head and fall together.
    local x,y,h=2-d*c*4.2+1*p.wind+8*p.hit+7*p.follow,d*(10.4-3*(p.wind+p.hit+p.follow)),-6.5+16*p.wind-3*p.hit-9*p.follow
    joint(TOE+i,BODY+1,x,y,h,0,d*c*.35-.5*p.wind+.4*p.hit,0)
  end
  for i=0,2 do spot(STING+i,BODY+1,sin(TAU*(p.time*3+i*.33))*.9-c,0,sin(TAU*(p.time*4+i*.4))*2) end
end}
M.treant={build=function(s,o)
  s.m.size=o.k or 1
  local c,l=o.c or 0x6b4a2e,o.leaf or 0x5f8f3a
  for i=0,3 do bond(s,BODY,0,0,6,LEG+i,0,0,0,2,1,c) end
  bond(s,BODY,0,0,5,BODY+1,0,0,-1,3.6,4.2,c)
  for i=0,1 do
    local d=1-2*i
    bond(s,BODY+1,0,d*3,-4,TOE+i,0,0,0,1.8,1.4,c) bond(s,TOE+i,0,0,0,TOE+2+i,0,0,0,1.4,1.1,c)
    s.node=TOE+2+i for k=-1,1 do limb(s,0,0,0,4,k*2.6,-2,.8,.4,c) end
  end
  s.node=BODY+1
  for i=0,8 do local a=i*2.4 ball(s,cos(a)*(i%3+2)*1.7-1,sin(a)*(i%3+2)*1.9,3+i%3*2.2,3.3,i%2==0 and l or o.leaf2 or l) end
  for d=-1,1,2 do dot(s,4,d*1.7,-5.5,0xffd34a,3,2,2) end
  dot(s,4,-1,-9.5,ink,3,3,1)
end,move=function(s,p)
  topple(p,16,4)
  local a=TAU*p.step
  local c,q=cos(a)*p.pace,sin(a)*p.pace
  local lean=.05*p.pace-.1*p.wind+.26*p.hit+.16*p.follow
  joint(BODY,ROOT,0,q*.8,0,0,lean*.3,-.05*q)
  joint(BODY+1,BODY,0,0,23+.4*sin(TAU*p.time),.12*c,lean,-.03*q+.02*sin(TAU*p.time-1))
  for i=0,3 do
    local r=i*pi/2+.6
    local u=p.step+i*.25
    u=u-floor(u)
    local x=u<.7 and 1-u/.35 or -1+(u-.7)/.15
    spot(LEG+i,ROOT,cos(r)*7+x*2.6*p.pace,sin(r)*6,.8+(u<.7 and 0 or sin((u-.7)/.3*pi)*2.4*p.pace))
  end
  for i=0,1 do
    local d=1-2*i
    local up=12*p.wind+1*p.hit-6*p.follow
    spot(TOE+i,BODY+1,3+2*p.hit,d*9,-6+up*.5+d*q)
    spot(TOE+2+i,BODY+1,5+7*p.hit+5*p.follow-d*c*2,d*8,-10+up+.5*sin(TAU*p.time+d))
  end
end}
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
