-- Every figure in the game. build records the shapes of a look on the nodes of a skeleton.
-- move places the nodes for one pose. The fields of a pose are continuous, so a movement has no fixed frames.
--   step          The position in the stride, in cycles. The left leg touches the ground at 0. For a flier it is the wing beat.
--   pace          The size of the steps. 0 stands and 1 takes full steps.
--   run           The gait. 0 walks and 1 runs. An animal with four legs walks at 0, trots at 1 and gallops at 2.
--   wind, hit, follow   The weights of the three parts of an attack. Their sum is at most 1.
--   time          A slow clock in cycles, for breath, wings and flames.
--   hop           How far the body is off the ground in a jump, from 0 to 1.
--   fall          0 stands and 1 lies on the ground.
--   roll          The position in a dodge roll, from 0 to 1. low bends the knees of a figure that sneaks.
--   act, u, k     The name of a movement such as roar, its progress from 0 to 1, and its weight. The weight is 0 at both ends.
--   air, glide    1 in the air, and 1 for wings that stay still.
--   bank, turn    The lean of a flight and the turn of a body with many legs or a long tail. A positive value means right.
--   under         A body plan writes here how much of the body is in the ground, from 0 to 1. The scene then weakens its shadow.
--   turn          The direction of the steps of an animal. 0 is ahead, and pi/2 is a turn to the right on the spot.
--   anger         1 for a dragon with a foe, which holds its wings half open.
--   at            The part of a movement at which its blow lands, from 0 to 1. A movement without a blow has 1.
--   form          The form of the hero's blow. 1 is the normal blow.
--   hop           The height of a jump, from 0 to 1. 1 is 12 pixels or more.
--   free          The rules gave no moment for the blow of a movement, so its curve sets the moment.
--   stand         1 lets the feet take the stance of a movement, and 0 keeps them in the step.
--   chill         1 in cold air, where a breath shows, and 0 in all other lands.
--   flow, swing, gust, flap   Loose cloth: the air of the way ahead, the lag in a turn, the strength of the wind and the phase of its waves.
local ffi=require 'ffi'
local Rig=require 'rig'
local Arms,Plates,Wings,Clothes,Faces=require 'arms',require 'plates',require 'wings',require 'clothes',require 'faces'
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

-- A person -----------------------------------------------------------------------
-- Nodes for a pair hold the left side first.
local HIP,GUT,CHEST,HEAD=1,2,3,4
local THIGH,SHIN,FOOT,ARM,FORE,HAND=6,8,10,12,14,16
local TOOL,GUARD,NOCK,WIRE,TAIL,WINGS=18,19,20,21,26,144
-- clothes.lua takes the nodes from 30 to 109 and from 128 to 139 for loose cloth and hair, and plates.lua the nodes from 154 to 167.
local TRAIL=110
local JAW,MOUTH,ROCK,FLASK=140,141,142,143
-- The open mouth of a roar, the stone of a throw and the flask of a drink. All people share this record, so no look counts these 5 shapes.
local spare=Rig.record({build=function(s)
  s.node=MOUTH egg(s,0,0,0,1,1,1,0x4a1018)
  s.node=ROCK egg(s,0,0,0,1.15,1.05,1,0x8c867a) egg(s,.25,.2,.45,.8,.75,.7,0xa8a294)
  s.node=FLASK egg(s,0,0,0,1.5,1.5,1.7,0xb83a4a) limb(s,0,0,1.6,0,0,3,.62,.72,0xd8e6ea)
end},{})
-- Write the shapes of one body. m.more tells that a shared shape shows.
local function trace(s,out,n)
  n=Rig.trace(s,out,n)
  if s.spare and s.m.more then n=Rig.trace(s.spare,out,n) end
  return n
end
-- The options select the skin, the clothes, the armour and what the hands hold.
local function buildHuman(s,o)
  local m=s.m
  -- The armour and the clothes give the colours below them and draw their own pieces in place of the simple ones.
  local suit,dress=Plates.suit(o),Clothes.suit(o)
  -- A long dress has no room for the plates of the shins.
  if dress.covered then suit.shins=nil end
  local skin,shirt,cloth,boots=o.skin or 0xe0a878,suit.shirt or dress.shirt or o.shirt or 0x9a6a3c,suit.legs or dress.legs or o.legs or 0x5a4632,suit.boots or dress.boots or o.boots or 0x4a3222
  local arm=suit.sleeve or dress.sleeve or o.sleeve or shirt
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
  -- A mount that swims takes its rider into the water. The water then hides his feet too.
  m.wet=ride and ride.wet
  local T=m.sh-m.hip
  -- Legs. A robe hides them down to the shins.
  local covered=not ride and o.robe or dress.covered
  for i=0,1 do
    -- Trousers and high boots bring legs of their own.
    if not covered and (not dress.thigh or o.greave) then
      bond(s,THIGH+i,0,0,0,SHIN+i,0,0,0,2.3*thin*w,1.9*thin*w,cloth)
      if not o.bones and not suit.shins then s.node=SHIN+i egg(s,0,0,0,2.15,2.05,1.35,o.greave or dress.knee or dress.shin or boots) end
    end
    s.node=FOOT+i
    if not suit.shins then
      if not dress.calf or o.greave then bond(s,SHIN+i,0,0,0,FOOT+i,0,0,0,1.9*thin,1.5*thin,o.greave or dress.shin or boots) end
      if not o.bones and not covered and not suit.feet and not dress.feet then egg(s,0,0,1.1,1.9,1.75,.7,o.greave or wood) end
    end
    if not suit.feet then egg(s,1.1,0,-.4,2.7*max(.8,thin),1.7*max(.8,thin),1.5,boots) end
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
    egg(s,0,0,1,3.3*w,4*w,3,o.belly or dress.hip or cloth)
    bond(s,HIP,0,0,2,CHEST,0,0,-1.6,3*w,3.9*w,shirt)
    s.node=CHEST
    if not suit.body then egg(s,0,0,-1.9,3.9*w,5.2*w,3.8,o.chest or shirt) end
    if o.trim then dot(s,4*w,-.5,-2,o.trim,3,2,3) end
    if o.belt and not suit.body and not dress.belt then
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
  if o.quiver then s.node=CHEST Arms.quiver(s,o,T) end
  -- Arms, weapon and shield.
  local ar=(o.bones and .95 or 1.75)*(o.arm or 1)
  for i=0,1 do
    bond(s,ARM+i,0,0,0,FORE+i,0,0,0,ar*1.12,ar,arm)
    if not suit.hands then
      bond(s,FORE+i,0,0,0,HAND+i,0,0,0,ar,ar*.88,o.bracer or dress.fore or o.fore or arm)
      s.node=HAND+i ball(s,0,0,0,ar*1.05,dress.glove or o.glove or skin)
    end
  end
  local kind=o.weapon
  m.ranged=kind=='bow' or kind=='cross'
  if kind then
    Arms.arm(s,o)
    -- A creature takes the length of its streak from the shape of its weapon.
    if o.tip==true then o.tip=m.held.tip end
  end
  if o.tip then
    -- The streak joins the last places of the blade.
    local c=o.streak or 0xffefcd
    s.swing=true
    for j=0,7 do
      local a,b,u,v=TRAIL+j*2,TRAIL+j*2+2,1-j/8,1-(j+1)/8
      streak(s,{0,0,0,a,12*u},{0,0,0,b,12*v},{0,0,0,b+1,4*v},c)
      streak(s,{0,0,0,a,12*u},{0,0,0,b+1,4*v},{0,0,0,a+1,4*u},c)
    end
  end
  if o.shield then Arms.board(s,o) end
  -- Head.
  local hr=(o.head or 1)*(human and 2.78 or 3.35)
  if not suit.body then s.node=CHEST egg(s,0,0,1.6,2.6,2.8,2.1,o.cloak or dress.neck or shirt) end
  -- A person has a skull, a jaw, a nose and two ears. Faces.lua holds the measures of each face.
  local person=human and not o.sockets and Faces.of(o)
  local function face(y)
    if person then return Faces.draw(s,o,person,y,hr/2.78,skin) end
    egg(s,0,y,0,hr*.95,hr*.92,hr*1.06,o.skull or skin)
    if o.tusk then s.node=JAW egg(s,hr*.5,y,-1.6,hr*.79,hr*.82,hr*.63,skin) s.node=HEAD end
    if o.snout then egg(s,hr*.8,y,-1.2,hr*.55,hr*.55,hr*.42,o.snout) end
    for d=-1,1,2 do
      if o.bones or o.sockets then dot(s,hr,y+d*hr*.42,.3,ink,2,2,2) dot(s,hr,y+d*hr*.42,.1,o.eye or 0xff5a3c,3)
      else dot(s,hr*(human and .82 or .95),y+d*hr*.42,.4,o.eye or ink,2,2) end
      if o.tusk then
        limb(s,hr*.83,y+d*hr*.2,1,hr*.62,y+d*hr*.79,1.55,.65,.44,skin)
        dot(s,hr*1.2,y+d*.9,-1.4,ink,1.2,2)
        s.node=JAW
        limb(s,hr*.99,y+d*2,-2.6,hr*1.24,y,-2.7,.23,.34,0x371f1a)
        limb(s,hr,y+d*2.3,-2.4,hr*1.38,y+d*2.6,-.2,.89,.42,bone)
        s.node=HEAD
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
  end
  s.node=HEAD
  if o.twin then face(-4.4) face(4.4) elseif not suit.head or suit.head.open then face(0)
  -- A helm from plates.lua hides the face, and long hair falls out below its edge.
  elseif o.hair and (o.long or o.style=='long') and (o.helm=='helm' or o.helm=='dragon') then egg(s,-hr*1.02,0,-3.9,hr*.5,hr*.95,hr*1.15,o.hair) end
  -- The place and the size of the open mouth. The second head has a mouth of its own.
  m.jaw=o.tusk or o.bones
  m.mouth=o.tusk and {hr*.8,-1.9,1.1,hr*.62,1.3} or {hr*(o.beard and 1.02 or .86),-1.5,.55,.95,1.1}
  if o.twin then m.twin=4.4 s.node=MOUTH egg(s,0,-8.8/m.mouth[4],0,1,1,1,0x4a1018) end
  s.spare=spare
  if o.bones then
    s.node=JAW
    egg(s,hr*.5,0,-hr*.86,hr*.52,hr*.55,hr*.3,skin)
    dot(s,hr*.98,-.6,-hr*.66,ink,1,2,1)
  end
  s.node=HEAD
  Plates.wear(s,o,suit)
  Clothes.wear(s,o,dress,suit.head and not suit.head.open)
  if o.wings then
    -- A look with wings shows its anger, because it opens them for a foe.
    m.anger=true
    Wings.build(s,o,{n=WINGS,at=CHEST,x=-2.4*w,y=2.2*w,z=-1.4,hip=HIP,hx=-3*w,hy=1.8*w,hz=2.4})
  end
  if o.tail then
    bond(s,HIP,-3,0,0,TAIL,0,0,0,1.5,1,o.tail) bond(s,TAIL,0,0,0,TAIL+1,0,0,0,1,.4,o.tail)
  end
  -- Where the hands rest, measured from the chest.
  local r={x=4,y=-6.6*w,z=15.5-m.sh,dx=.5,dy=-.1,dz=.85}
  local l={x=2,y=6.6*w,z=14-m.sh}
  if kind=='spear' then r.dx,r.dz=.12,1 elseif kind=='staff' then r.dx,r.dz=.1,1
  elseif kind=='sword' and not ride then r.x,r.y,r.z,r.dx,r.dy,r.dz=3.2,-6*w,14-m.sh,1,.23,-.44
  elseif kind=='axe' then r.x,r.y,r.dx,r.dz=8,-2,.11,.99
  elseif (kind=='double' or kind=='hammer') and not ride then
    -- Both hands hold a great weapon across the body.
    r.x,r.y,r.z,r.dx,r.dy,r.dz,l.y,m.both=6.4,-2.8*w,-8,.2,-.49,.85,-1.2*w,true
  end
  if o.tusk and kind=='axe' then l.x,l.y,l.z,m.both=7,1,r.z-2,true end
  if o.shield then
    -- A torch stands beside the shoulder, so that its flame is free.
    local hold=Arms.guard(o.board).hold
    l.x,l.z,m.guard=5.4,18.6-m.sh,true
    if hold then l.x,l.y,l.z=hold[1],hold[2]*w,hold[3]-m.sh end
  end
  if m.ranged then l.x,l.z=4,14-m.sh end
  m.r,m.l=r,l
  m.armed=kind and not m.ranged
  -- The hand of a rider that holds the reins: 1 left, 2 both, 3 right. Beside a shield, the reins lie on the neck.
  m.reins=not kind and 2 or m.ranged and 3 or m.guard and 0 or 1
  -- The length of the weapon in front of the hand.
  m.long=m.held and m.held.tip or 15
  -- Small movements at rest. A rider only looks around. Only an empty hand reaches for the head, and only a long weapon
  -- carries a person who rests. An entry holds the time and the part of it in which the body does not move.
  m.idle={{'look',2.6}}
  if not ride then
    m.idle[2]={'shift',3.2,.2,.8}
    if o.wings then m.idle[3]={'shake',1.3}
    else
      if not kind and not o.bones and not suit.head and o.helm~='crown' and o.helm~='circlet' then m.idle[3]={'scratch',2.2} end
      if not m.ranged and kind~='knife' and not o.bones then m.idle[#m.idle+1]={'fold',4.4,.16,.84} end
    end
  end
  m.thrust=kind=='spear' or kind=='knife' or not kind
  m.heavy=kind=='double' or kind=='hammer' or kind=='staff'
  -- A look can have parts of its own, such as the horns of a helm, and moves for them.
  if o.more then o.more(s,m) end
  if jit and o.moves then jit.off(o.moves) end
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
-- Keep a hand inside the reach of its arm.
local function within(x,y,z,sy,L)
  local a,b,c=x,y-sy,z+.6
  local d=sqrt(a*a+b*b+c*c)
  if d<=L then return x,y,z end
  d=L/d
  return a*d,sy+b*d,c*d-.6
end
-- Place one arm on the chest. The elbow points back, outward and down. up from 0 to 1 lifts it to the side.
local function reachOut(i,d,sy,x,y,z,a,up)
  local vx,vy,vz=x,y-sy,z+.6
  local D=max(.1,sqrt(vx*vx+vy*vy+vz*vz))
  local reach=2*a*.995
  if D>reach then vx,vy,vz=vx*reach/D,vy*reach/D,vz*reach/D D=reach end
  local ux,uy,uz=vx/D,vy/D,vz/D
  up=up or 0
  local px,py,pz=-.8+.9*up,d*(.5+.6*up),-.4+.5*up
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
-- The same for a thrust. The first six numbers are the hand and the tool at rest.
local function poke(x,y,z,a,b,c,wind,hit,follow)
  local rest=1-wind-hit-follow
  return rest*x-3*wind+10.5*hit+7*follow,rest*y-5*wind-1.5*hit-2*follow,rest*z-5*wind-4*hit-5*follow,
    rest*a+1-rest,rest*b+.2*wind+.06*(hit+follow),rest*c+.12*wind-.08*hit-.15*follow
end
-- The path of a thrust is a line, so its streak is a narrow leaf of light around the point. way is the last part of the path.
-- The third of the nine places lies on the point.
local function flash(x,y,z,a,b,c,tip,way)
  local l=1/sqrt(a*a+b*b+c*c)
  a,b,c=a*l,b*l,c*l
  for j=0,8 do
    local q,g=tip+way*(.6-j*.3),sin(pi*(j+.3)/8.6)*way*.38
    spot(TRAIL+2*j,CHEST,x+a*q,y+b*q,z+c*q+g) spot(TRAIL+2*j+1,CHEST,x+a*q,y+b*q,z+c*q-g)
  end
end
-- The streak of the normal thrust. e and f turn it with the hands, and past holds the last places of the blow.
local function dart(r,past,e,f,tip)
  local x,y,z,a,b,c=poke(r.x,r.y,r.z,r.dx,r.dy,r.dz,past[0],past[1],past[2])
  local way=max(0,x-poke(r.x,r.y,r.z,r.dx,r.dy,r.dz,past[24],past[25],past[26]))
  flash(x*e+y*f,y*e-x*f,z,a*e+b*f,b*e-a*f,c,tip,way)
end

-- Movements of a person --------------------------------------------------------------
-- A movement has up to four key poses, and its curve gives the weight of each one. A movement with a blow has one pose
-- for the rise, one for the blow, one for the end of the swing, and one that shakes. A pose holds changes of the normal pose:
--   hip fore left     the pelvis: up, forward and to the left, in pixels. yaw turns it to the left.
--   lean turn side    the chest: forward, to the left, and the left side up
--   nod gaze cock     the head: down, to the left, and the left side up
--   r l={a,q,y,up}    the hands. a is the angle above the horizon, seen from the side. It is above 1.57 behind the head.
--                     q is the reach, and 1 is a straight arm. y is the place to the left, and 1 is the left shoulder.
--                     up lifts the elbow.
--   tool={b,e,o}      the weapon: its angle above the horizon, its turn to the left and the roll of its edge
--   slip              the shaft moves forward through the hand, so its end does not hit the body.
--   grip              the left hand holds the weapon this far behind the right hand.
--   fl fr={x,y,p,z}   the feet: forward, outward, toes down, up. A foot that changes its place makes a step.
--   jaw wing sail     the mouth and the wings. 1 is wide open, and a wing below 0 beats down. sail turns the wings forward.
--   stone flask       what the hands hold: a stone and a flask. A minus sign stands for the left hand.
--   pass bare         the weapon goes to the left hand, or it is gone after a throw.
local gesture,variant,total,Q,still
do
local sums={'hip','fore','left','yaw','lean','turn','side','nod','gaze','cock','rw','ra','rq','ry','ru','lw','la','lq','ly','lu','tw','tb','te','to','gw','far','jaw','wing','sail','pass','stone','flask','bare','slip'}
Q,still={},{}
for _,c in ipairs(sums) do Q[c],still[c]=0,0 end
for i=0,9 do Q[i],still[i]=0,0 end
local function pose(m,t)
  local k,arm,wide=m.leg,2*m.arm,5.3*m.w
  local c={n=0}
  local function put(name,v) if v and v~=0 then c[c.n+1],c[c.n+2]=name,v c.n=c.n+2 end end
  for _,q in ipairs{'yaw','lean','turn','side','nod','gaze','cock','jaw','wing','sail','pass','stone','flask','bare','slip'} do put(q,t[q]) end
  for _,q in ipairs{'hip','fore','left'} do put(q,(t[q] or 0)*k) end
  for q,h in pairs{r=t.r or false,l=t.l or false} do
    if h then put(q..'w',h.w or 1) put(q..'a',h[1]) put(q..'q',h[2]*arm) put(q..'y',h[3]*wide) put(q..'u',h[4]) end
  end
  local h=t.tool
  if h then put('tw',1) put('tb',h[1]) put('te',h[2]) put('to',h[3]) end
  if t.grip then put('gw',1) put('far',t.grip) end
  for i,f in ipairs{t.fl or false,t.fr or false} do
    if f then
      local x,y=(f[1] or 0)*k,(f[2] or 0)*k
      i=i*5-5
      put(i,x) put(i+1,y) put(i+2,(f[4] or 0)*k) put(i+3,f[3]) put(i+4,x*x+y*y)
    end
  end
  return c
end
local function add(c,w) for i=1,c.n,2 do local q=c[i] Q[q]=Q[q]+c[i+1]*w end end
-- Sum up the key poses for the weights of one moment. With more, the last sums stay and the new ones go on top.
function total(f,a,b,c,d,more)
  if not more then
    for i=1,#sums do Q[sums[i]]=0 end
    for i=0,9 do Q[i]=0 end
  end
  if a~=0 and f[1] then add(f[1],a) end
  if b~=0 and f[2] then add(f[2],b) end
  if c~=0 and f[3] then add(f[3],c) end
  if d and d~=0 and f[4] then add(f[4],d) end
  return Q
end

-- Curves. They turn the part u of the time into the weights of the key poses.
local function ease(u) return u<=0 and 0 or u>=1 and 1 or u*u*(3-2*u) end
-- Rise from a to b and fall from c to d.
local function hump(u,a,b,c,d) return ease((u-a)/(b-a))*(1-ease((u-c)/(d-c))) end
local function stroke(u,p,f)
  local w,h,g=p.wind,p.hit,p.follow
  -- The rules gave no time for the blow. With a time, the sum is also 0 until the rise begins, and at is less than 1.
  if p.free or w+h+g==0 and (p.at or 1)==1 then w=hump(u,0,.35,.5,.6) h=u<.6 and ease((u-.5)/.1) or 1-ease((u-.63)/.1) g=hump(u,.63,.73,.73,1) end
  return w,h,g,f.fast and sin(u*f.fast)*g*g or 0
end

-- Swap the left side and the right side of a pose.
local function mirror(t)
  local o={}
  for q,v in pairs(t) do o[q]=v end
  local function hand(h) return h and {h[1],h[2],-h[3],h[4],w=h.w} end
  o.r,o.l,o.fl,o.fr=hand(t.l),hand(t.r),t.fr,t.fl
  for _,q in ipairs{'left','yaw','turn','side','gaze','cock'} do o[q]=t[q] and -t[q] end
  if t.tool then o.tool={t.tool[1],-(t.tool[2] or 0),-(t.tool[3] or 0)} end
  return o
end
-- A pack can wrap one of these functions for a person with gear of its own, such as a gun that nobody throws.
local plans={}
M.gestures=plans
local function twoHands(m,o) return (m.heavy or m.both or o.weapon=='spear') and not m.guard end
-- A spear and a staff reach far behind the hand.
local function shaft(o) return o.weapon=='spear' or o.weapon=='staff' end
function plans.flinch(m,o,pose)
  return {curve=function(u) return 1.2-.35*u,ease((u-.35)/.4) end,
    pose{hip=-1.6,fore=-2.2,lean=-.42,turn=.25,side=.08,nod=-.3,r={-1.9,.85,-2.3},l={.95,.75,.45,.6},fl={-3.5,.6},fr={0,0,-.25},jaw=.6,wing=.6},
    pose{lean=.14,nod=.45}}
end
-- A large body shakes more after a blow, and the loose bones of a skeleton rattle.
local function large(m,o) return o.tusk or m.size>1.15 end
function plans.roar(m,o,pose)
  return {curve=function(u) return hump(u,0,.12,.14,.26),ease((u-.13)/.13),0,u>.2 and sin(u*88)*ease((u-.2)/.1) or 0 end,
    pose{hip=-3.2,lean=.4,nod=.35,r={-.9,.62,-.4},l={-.9,.62,.4},tool={shaft(o) and 1.35 or .2,0}},
    pose{hip=-1.2,fore=1.4,lean=-.34,nod=-.45,r={-.7,.6,-3,.2},l={-.7,.6,3,.2},tool={.9,-.5},fl={-1,2},fr={1,2},jaw=1,wing=1},nil,
    o.bones and pose{side=.11,lean=.05,cock=.16,turn=.1,fore=.6,jaw=-.5} or pose{side=.05,lean=.025,cock=.06,fore=.3}}
end
function plans.heavy(m,o,pose)
  local two,big,slip=twoHands(m,o),large(m,o),shaft(o) and 5 or nil
  -- A long shaft and a wide blade stay higher at the end, so they do not go into the ground.
  local slope=(slip or o.weapon=='axe' or o.weapon=='double') and -.3 or -.5
  return {own=true,curve=stroke,fast=big and 48 or 70,
    pose{hip=1.8,fore=-.6,lean=-.3,turn=-.12,nod=-.1,r={2.05,.95,-.35,.8},l=m.guard and {-.1,.6,.9} or not two and {2.05,.9,.35,.8} or nil,tool={3.55,0},grip=two and 3 or nil,fl={-.5,.3,.75},fr={.5,.3,.75},wing=.9},
    pose{hip=-3.4,fore=2.4,lean=.72,turn=.1,nod=-.2,r={-.42,.97,-.2},l=m.guard and {-1.9,.7,2.2} or not two and {-.42,.95,.3} or nil,tool={-.72,0},slip=slip,grip=two and 3 or nil,fl={-3.6,.5,.5},fr={5.5,.3},jaw=.8,wing=-.7},
    pose{hip=-4.4,fore=2.8,lean=.86,turn=.12,nod=-.25,r={-.85,.95,-.15},l=m.guard and {-2,.7,2.2} or not two and {-.85,.95,.3} or nil,tool={slope,0},slip=slip,grip=two and 3 or nil,fl={-3.6,.5,.5},fr={5.5,.3},wing=-.4},
    pose{hip=big and 1 or .5,lean=big and -.09 or -.05}}
end
function plans.sweep(m,o,pose)
  local two,slip=twoHands(m,o),shaft(o) and 5 or nil
  local grip=two and 3 or nil
  if not m.armed then
    -- Both arms swing wide, from one side to the other.
    return {own=true,curve=stroke,fast=60,
      pose{hip=-1.8,lean=.1,turn=-1.2,yaw=-.65,r={-.9,.25,-3.2,.2},l={-.25,.8,-.9,.3},fl={3,0},fr={-3,.5,.2}},
      pose{hip=-3,lean=.26,r={-.3,.98,-1.2,.2},l={-.3,.9,1.7,.2},fl={.5,.5},fr={.5,.5},jaw=.6},
      pose{hip=-2.4,lean=.15,turn=1.25,yaw=.65,r={-.25,.85,.9,.3},l={-.9,.25,3.2,.2},fl={-2.5,.5,.2},fr={3.5,0}}}
  end
  return {own=true,curve=stroke,fast=60,
    pose{hip=-1.8,lean=.1,turn=-1.2,yaw=-.65,r={-.6,.8,-1,.3},l=not two and {-.6,.8,-.1} or nil,tool={-.15,-.85,1.5},slip=slip,grip=grip,fl={3,0},fr={-3,.5,.2}},
    pose{hip=-3,lean=.22,r={-.45,.97,-.4},l=not two and {-1,.8,1.7} or nil,tool={-.15,0,1.5},slip=slip,grip=grip,fl={.5,.5},fr={.5,.5},jaw=.6},
    pose{hip=-2.4,lean=.15,turn=1.25,yaw=.65,r={-.6,.85,.4},l=not two and {-1.7,.7,2.2} or nil,tool={-.1,.95,1.5},slip=slip,grip=grip,fl={-2.5,.5,.2},fr={3.5,0}}}
end
function plans.stomp(m,o,pose)
  local big=large(m,o)
  return {own=true,curve=stroke,fast=big and 48 or 70,
    pose{hip=.6,left=2,lean=-.22,side=-.17,r={0,.8,-2.2,.45},l={0,.8,2.2,.45},tool={1.1,-.4},fr=m.robe and {2.8,-1.1,-.3,7.5} or {4,1.2,-.35,10}},
    pose{hip=-3.2,lean=.34,nod=-.1,r={-1.5,.9,-2.3},l={-1.5,.9,2.3},tool={.6,-.5},fl={-1.5,.5},fr={4.5,.3},jaw=.8},
    pose{hip=-2.6,lean=.3,r={-1.4,.9,-2.2},l={-1.4,.9,2.2},tool={.6,-.5},fl={-1.5,.5},fr={4.5,.3}},
    pose{hip=big and 1.2 or .7,lean=big and -.08 or -.05}}
end
function plans.throw(m,o,pose)
  local kind=o.weapon
  local spear=kind=='spear' or kind=='knife'
  if not kind then
    -- A large stone in both hands.
    return {own=true,curve=stroke,two=true,size=4.2,
      pose{hip=-1,fore=-1.5,lean=-.4,nod=.05,r={2.1,.88,-.62,.9},l={2.1,.88,.62,.9},fl={2.2,.3},fr={-2.5,.4,.2},stone=1},
      pose{hip=-1.6,fore=2,lean=.35,nod=-.1,r={.6,.98,-.62,.4},l={.6,.98,.62,.4},fl={3,.3},fr={-3,.4,.6},jaw=.6},
      pose{hip=-2.4,fore=2.4,lean=.55,nod=-.1,r={-.7,.95,-.7},l={-.7,.95,.7},fl={3,.3},fr={-3,.4,.6}}}
  end
  -- A spear or a knife leaves the hand at the blow. The others throw a stone with the free hand.
  local right=spear or m.ranged or m.guard
  local side=right and pose or function(t) return pose(mirror(t)) end
  local stone=not spear and (right and 1 or -1) or nil
  local pass=right and not spear and m.guard and 1 or nil
  local function tool(b) return spear and {b,0} or pass and {1.3,.3} or nil end
  -- A stone is a little larger than the fist. A spear is gone from the blow on, and the next one is in the hand when the arm is back.
  return {own=true,size=1.1+1.9*(o.bones and .6 or 1)*(o.arm or 1),
    curve=function(u,p,f) local w,h,g=stroke(u,p,f) return w,h,g,spear and (w>0 and ease((h-.85)/.15) or ease((h+g-.08)/.2)) or 0 end,
    side{hip=-.8,fore=-2,lean=-.34,turn=-.75,yaw=-.3,r={2.5,.62,-1.5,.9},l={.25,.92,.9},tool=tool(.12),fl={3.2,.2},fr={-2.8,.3,.2},stone=stone,pass=pass},
    side{hip=-1,fore=1.5,lean=.25,turn=.25,r={.55,1,-.8},l={-1.2,.7,1.7},tool=tool(.1),fl={3.2,.2},fr={-2.8,.3,.5},jaw=.6,pass=pass},
    side{hip=-2,fore=2.2,lean=.5,turn=.6,yaw=.2,r={-1,.92,.5},l={-2,.7,1.9},tool=tool(-.4),fl={3.2,.2},fr={-2.8,.3,.7},pass=pass},
    spear and pose{bare=1} or nil}
end
function plans.raise(m,o,pose)
  local function curve(u,p) return 1,p.hit+p.follow end
  if m.ranged or m.guard or o.tusk or o.weapon=='staff' or o.weapon=='spear' or not o.weapon then
    -- The right hand with the weapon, or the empty right hand.
    return {own=true,curve=curve,
      pose{hip=.3,lean=-.12,nod=-.22,side=.1,r={1.5,.98,-1.1,.6},l={-1.2,.8,1.5},tool=m.armed and {1.5,0} or nil,jaw=.4},
      pose{hip=.5,lean=-.06,nod=-.1,jaw=.4}}
  end
  return {own=true,curve=curve,
    pose{hip=.3,lean=-.12,nod=-.22,side=-.1,l={1.5,.98,1.1,.6},jaw=.4},
    pose{hip=.5,lean=-.06,nod=-.1,jaw=.4}}
end
function plans.leap(m,o,pose)
  local two=twoHands(m,o)
  local grip=two and 3 or nil
  return {own=true,curve=function(u,p,f) local w,h,g=stroke(u,p,f) local up=p.hop or 0 return w*(1-up),h+g,w*up,g end,fast=50,air=true,
    pose{hip=-5.4,lean=.55,nod=-.35,r={-2.1,.85,-1.5},l=not two and {-2.1,.85,1.5} or nil,tool={2.95,0},grip=grip,fl={-.5},fr={.5},wing=-.5},
    pose{hip=(m.thigh+1.9-m.hip)/m.leg,fore=.5,lean=.62,nod=-.3,r={-.7,.9,-.4},l=m.guard and {-1.5,.8,2} or not two and {-1.3,.9,1.8} or nil,tool={-.45,0},slip=shaft(o) and 5 or nil,grip=grip,fl={6,.3},fr={-6.5,0,1.35}},
    pose{lean=.15,nod=.1,r={1.75,.95,-.5,.7},l=m.guard and {0,.6,1} or not two and {1.2,.9,1.8,.5} or nil,tool={2.6,0},grip=grip,fl={-2,-1.3,.9,4.5},fr={-3.4,-1.3,.9,4},wing=1.1},
    pose{hip=.4,lean=.04}}
end
-- A pose that stays has the weight 1. As a movement with an end, the body goes down slowly and gets up again.
local function stay(u) return u<1 and hump(u,0,.25,.72,.96) or 1 end
function plans.kneel(m,o,pose)
  local kind=o.weapon
  local long=kind=='spear' or kind=='staff'
  return {curve=stay,
    pose{hip=(m.thigh+1.9-m.hip)/m.leg,lean=.12,nod=.35,fl={5.5,.3},fr={-6,0,1.35},
      r=m.armed and (long and {-.75,.62,-1.4} or {-.1,.62,-.5}) or {-1.1,.8,-1},tool=long and {1.55,0} or {-1.5,0},l={-.75,.85,.9}}}
end
function plans.sit(m,o,pose)
  return {curve=stay,
    pose{hip=(3.8-m.hip)/m.leg,fore=-2,lean=.1,nod=.05,fl={8,.4,-.1},fr={10,1,-.1},r={-1.1,.85,-1.3},l=m.ranged and {-.1,.7,1.1} or {-.6,.8,1},tool={.1,.6},wing=.5}}
end
-- Return the function that builds a pose for the free hand, the sign of that hand, and the weight of a change of hands.
-- near is the reach from the shoulder to the mouth.
local function free(m,o,pose)
  local near=6.4/(2*m.arm)
  if o.weapon and not m.ranged and not m.guard then return function(t) return pose(mirror(t)) end,-1,nil,near end
  return pose,1,m.guard and m.armed and 1 or nil,near
end
function plans.drink(m,o,pose)
  local side,sign,pass,near=free(m,o,pose)
  local tool=pass and {1.3,.3} or nil
  return {curve=function(u) local a=hump(u,.2,.36,.74,.88) return 1-a,a,a*sin(u*44) end,
    side{r={-.45,.62,-.35},nod=.12,flask=sign,pass=pass,tool=tool},
    side{lean=-.14,nod=-.46,r={.5,near*1.06,-.2,.7},flask=sign,pass=pass,tool=tool},
    side{nod=.03,r={w=0,.03,0,0}}}
end
function plans.cheer(m,o,pose)
  return {curve=function(u) local b=.5-.5*cos(u*TAU*3) return 1-b,b end,
    pose{hip=-1.4,lean=-.05,nod=-.15,r={.9,.75,-1.5,.6},l={.9,.75,1.5,.6},tool={1.4,-.2},jaw=.5},
    pose{hip=1.4,lean=-.16,nod=-.35,r={1.45,.98,-1.3,.8},l={1.45,.98,1.3,.8},tool={1.5,-.1},fl={0,0,.6},fr={0,0,.6},jaw=1}}
end
function plans.whistle(m,o,pose)
  local side,_,pass,near=free(m,o,pose)
  return {own=true,curve=function(u) return 1,hump(u,.3,.42,.72,.86) end,
    side{r={.72,near,-.14,.6},nod=.05,pass=pass,tool=pass and {1.3,.3} or nil},
    side{lean=-.1,nod=-.24,hip=.3,fore=.6}}
end
function plans.cast(m,o,pose)
  -- Both arms rise and draw a circle, then they push the spell forward. A staff stays upright in the hand.
  local staff=m.armed and (o.weapon=='staff' or o.weapon=='spear')
  local tool=m.armed and {1.45,0} or nil
  return {own=true,curve=function(u,p,f) local w,h,g=stroke(u,p,f) return w,h,g,w*sin(u*26) end,
    pose{hip=.4,lean=-.16,nod=-.18,r={1.15,.92,staff and -1.3 or -1.6,.5},l={1.15,.92,1.6,.5},tool=tool,wing=.6},
    pose{hip=-1.8,fore=1.6,lean=.2,nod=-.05,r={.12,.95,-.7},l={.12,.95,.5},tool=tool,fl={-1.4,.3},fr={2,.3},jaw=.7,wing=.3},
    pose{hip=-1.2,fore=1,lean=.12,r={-.1,.85,-.8},l={-.1,.85,.6},tool=tool,fl={-1.4,.3},fr={2,.3}},
    pose{r={w=0,.14,0,.22},l={w=0,-.14,0,.22}}}
end
function plans.breath(m,o,pose)
  -- The head goes back, then it stays forward with an open mouth until the end.
  local tool=m.armed and {.35,-.6} or nil
  return {own=true,curve=function(u,p,f) local w,h,g=stroke(u,p,f) return w,sqrt(max(0,h+g)),0,sin(u*90)*(h+g) end,
    pose{hip=-.8,fore=-1.4,lean=-.3,nod=-.25,r={-1.5,.8,-1.8},l={-1.5,.8,1.8},tool=tool,fl={-1.5,.6},fr={1,.6}},
    pose{hip=-2.6,fore=2.4,lean=.5,nod=-.3,r={-1.8,.85,-2.1},l={-1.8,.85,2.1},tool=tool,fl={-2,.8},fr={2.6,.8},jaw=1,wing=.5},nil,
    pose{side=.02,nod=.03}}
end
function plans.charge(m,o,pose)
  -- The head and one shoulder go first. The legs run on below.
  return {curve=function() return 1 end,
    pose{hip=-1.6,fore=.8,lean=.5,turn=.3,nod=.1,wing=-.5,r=m.armed and {-.9,.6,-1.3} or {-1.7,.7,-1.4},l=m.guard and {-.1,.62,.4} or {-.5,.62,.5,.3},tool=m.thrust and {.05,-.2} or m.armed and {2.4,0} or nil}}
end
-- How the hands hold a weapon on foot. A rider holds a sword and a great weapon in another way.
local function afoot(m,o)
  local w=m.w
  if o.weapon=='sword' then return {-1.31,.98,-1.13},{-.41,.2} end
  if o.weapon=='double' or o.weapon=='hammer' then return {-.86,.78,-.53},{1.34,-.51},{-1.05,.86,-.23} end
end
function plans.mount(m,o,pose)
  -- Seat.climb moves the body. On foot, the hero only bends his knees for the jump.
  if not o.mount then return {curve=function(u) return ease(u*2.5) end,pose{hip=-3.6,lean=.4,nod=-.2,r={-.2,.7,-.7},l={-.2,.7,.7}}} end
  local r,tool,l=afoot(m,o)
  return {curve=function(u) return 1-ease((u-.08)/.5),hump(u,.04,.2,.5,.8) end,pose{r=r,tool=tool,l=not m.guard and l or nil},pose{nod=-.2}}
end
function plans.dismount(m,o,pose)
  -- The knees take the landing. This pose shows for a moment after the hero has left the mount.
  if not o.mount then return {curve=function(u) return u<.9 and ease(u*3) or 1 end,pose{hip=-2.2,lean=.16,nod=.05,fl={1,.5},fr={-1,.5}}} end
  local r,tool,l=afoot(m,o)
  return {curve=function(u) return ease((u-.42)/.5),hump(u,.1,.4,.7,1) end,pose{r=r,tool=tool,l=not m.guard and l or nil},pose{nod=-.1}}
end
function plans.thrown(m,o,pose)
  if o.mount then return {curve=function(u) return hump(u,0,.12,.7,1) end,pose{lean=-.6,nod=-.3,r={1.2,.9,-1.7,.6},l={1.4,.9,1.7,.6},tool={1.6,-.6},jaw=.8}} end
  return {curve=function(u) return .6*(1-ease(u*12))+hump(u,0,.1,.3,.44),hump(u,.56,.66,.72,.86),hump(u,.74,.82,.88,1),sin(u*70)*hump(u,.74,.82,.88,1) end,
    pose{hip=.5,lean=-.25,nod=-.35,r={1,.92,-1.9,.5},l={1.3,.92,1.8,.5},tool={1.3,-.8},fl={7,.8,-.5,7},fr={5,1.4,-.3,3.5},jaw=.9},
    pose{hip=-3,lean=.35,nod=.1,l={-.75,.95,.9},r=m.armed and {.25,.62,-1.3} or {-.7,.95,-.9},tool={1,-.4},fl={2.5,.8},fr={-3.5,.4,.5}},
    pose{hip=-1,nod=.25,lean=.12},pose{gaze=.22,nod=.05}}
end
function plans.look(m,o,pose)
  return {curve=function(u) return hump(u,.04,.18,.38,.52),hump(u,.5,.64,.82,.96) end,
    pose{gaze=.75,turn=.12,left=.4},
    pose{gaze=-.75,turn=-.12,left=-.4}}
end
function plans.shift(m,o,pose)
  return {curve=function(u) return hump(u,0,.2,.8,1) end,
    pose{hip=-.5,left=1.5,side=-.07,cock=.05,fr={1.2,.6,.3}}}
end
function plans.scratch(m,o,pose)
  local side,_,pass=free(m,o,pose)
  return {curve=function(u) local a=hump(u,0,.18,.84,1) return a,a*sin(u*70) end,
    side{r={1.9,.72,-.5,.9},nod=.22,cock=-.14,lean=.04,pass=pass,tool=pass and {1.3,.3} or nil},
    side{r={w=0,.12,.02,.12},nod=.03}}
end
function plans.fold(m,o,pose)
  if m.armed and o.weapon~='knife' then
    -- An armed person rests on the weapon. The point or the end of the shaft stands on the ground before the feet.
    if shaft(o) then
      local slip=11.3-m.sh+1.6*m.arm*sin(.72)
      return {curve=function(u) return hump(u,0,.16,.84,1) end,
        pose{r={-.72,.8,-.62},tool={1.5,.02},slip=slip,grip=not m.guard and -3.6 or nil,hip=-.4,left=-1.4,side=.07,lean=.05}}
    end
    local z=m.long+1.4-m.sh
    local a,q=atan2(z,5.4),min(.97,sqrt(z*z+29)/(2*m.arm))
    return {curve=function(u) return hump(u,0,.16,.84,1) end,
      pose{r={a,q,-.12},tool={-1.5,.05},grip=not m.guard and -1.7 or nil,lean=.07,nod=.05,fl={0,.5},fr={0,.5}}}
  end
  return {curve=function(u) return hump(u,0,.16,.84,1) end,
    pose{r={-.62,.44,.75,.5},l={-.5,.66,-.72,.4},lean=-.05,left=.6}}
end

-- Movements of the wings. A body without wings does not have them.
function plans.wing(m,o,pose)
  -- The wings go up and back, then both push to the front.
  return {own=true,curve=stroke,fast=50,
    pose{hip=-1.8,fore=-1.8,lean=-.3,nod=-.15,r={-1.9,.8,-2.1},l={-1.9,.8,2.1},tool={.5,-.6},fl={-2,.6},fr={2.4,.6},jaw=.3,wing=1,sail=-.75},
    pose{hip=-3,fore=3,lean=.42,nod=-.3,r={-1.6,.9,-2.5},l={-1.6,.9,2.5},tool={.2,-.7},fl={-3,.8,.3},fr={3.4,.8},jaw=1,wing=.7,sail=1.1},
    pose{hip=-2.4,fore=2.2,lean=.34,nod=-.2,r={-1.5,.85,-2.2},l={-1.5,.85,2.2},tool={.2,-.6},fl={-3,.8,.3},fr={3.4,.8},wing=.45,sail=.8}}
end
function plans.takeoff(m,o,pose)
  return {curve=function(u) return hump(u,0,.26,.34,.48),hump(u,.36,.5,.82,1),hump(u,.44,.56,.66,.86) end,
    pose{hip=-5,fore=.4,lean=.5,nod=-.4,r={-2.2,.8,-1.7},l={-2.2,.8,1.7},tool={2.7,0},fl={0,.4,.2},fr={0,.4,.2},wing=1},
    pose{hip=1.6,fore=1,lean=.14,nod=-.2,r={-1.7,.95,-1.6},l={-1.7,.95,1.6},tool={.2,-.4},fl={-1.4,-.2,.9,1.6},fr={-2.2,-.2,.9,.6}},
    pose{wing=-1}}
end
function plans.land(m,o,pose)
  return {curve=function(u) return hump(u,0,.2,.42,.62),hump(u,.46,.62,.74,1),0,sin(u*44)*hump(u,0,.1,.4,.6) end,
    pose{lean=-.24,nod=.2,r={-.9,.75,-2.2,.3},l={-.9,.75,2.2,.3},tool={.9,-.5},fl={5,.4,-.1},fr={3.4,.4,-.1},wing=1,sail=.35},
    pose{hip=-4.8,lean=.42,nod=-.3,r={-1.2,.9,-2.4},l={-1.2,.9,2.4},tool={.1,-.6},fl={1,.9},fr={-1,.9},wing=.75},nil,
    pose{wing=-.45}}
end
function plans.dive(m,o,pose)
  -- The body falls with narrow wings. The blow opens them, and the legs strike first.
  return {own=true,curve=stroke,fast=50,
    pose{hip=1,fore=1,lean=.95,nod=-.7,r={-2.4,.85,-1.2},l={-2.4,.85,1.2},tool={2.9,0},fl={-5,0,.9,4},fr={-6,0,.9,3},wing=.3,sail=-1},
    pose{hip=.6,fore=-1,lean=-.2,nod=.15,r={.2,.9,-1.2,.5},l={.2,.9,1.2,.5},tool={.5,0},fl={6,.3,-.5,4.4},fr={7,.3,-.5,3},jaw=1,wing=1,sail=.3},
    pose{hip=-2.4,lean=.3,r={-.8,.9,-1},l={-.8,.9,1.1},tool={-.3,0},fl={2,.6},fr={-2,.6,.2},wing=.8}}
end
function plans.shake(m,o,pose)
  return {curve=function(u) local a=hump(u,0,.16,.7,1) return a,a*sin(u*46) end,
    pose{hip=-.8,nod=.12,r={-1.35,.85,-1.5},l={-1.35,.85,1.5},wing=.2},
    pose{side=.07,turn=.1,cock=-.12,wing=.12}}
end

-- The other forms of a blow. The numbers of the poses are the same as for the movements. The normal blow is the first form.
local function edge(u,p) return p.wind,p.hit,p.follow end
function plans.back(m,o,pose)
  -- From the left hip up to the right side.
  return {own=true,curve=edge,
    pose{hip=-1.2,fore=-.8,lean=.08,turn=.6,yaw=.2,r={-.75,.62,.55,.2},l={-1.6,.75,1.9},tool={-.15,1.7,-1.4},fl={-1.6},fr={1.6}},
    pose{hip=-1.8,fore=2.6,lean=.2,r={-.12,.97,-.4},l={-1.9,.7,2.1},tool={0,.05,-1.4},fl={-2.9},fr={2.9}},
    pose{hip=-1.2,fore=1.5,lean=.08,turn=-.65,yaw=-.25,r={.12,.8,-2.2},l={-1.2,.8,1.7},tool={.2,-1.1,-1.4},fl={-1.6},fr={1.6}}}
end
function plans.thrust(m,o,pose)
  return {own=true,line=true,curve=edge,
    pose{hip=-1.4,fore=-1.8,lean=-.06,turn=-.55,yaw=-.25,r={-2.4,.55,-1.5},l={-.2,.8,.8},tool={.02,.5},fl={-1.6},fr={.6}},
    pose{hip=-3,fore=4.5,lean=.3,turn=.4,yaw=.1,r={-.02,1,-.45},l={-1.8,.8,1.7},tool={-.02,-.35},fl={-3,.2,.4},fr={6,.2}},
    pose{hip=-2.6,fore=3.4,lean=.26,turn=.25,r={-.12,.88,-.6},l={-1.7,.8,1.6},tool={-.1,-.2},fl={-3,.2,.4},fr={6,.2}}}
end
function plans.high(m,o,pose)
  return {own=true,curve=edge,
    pose{hip=1.3,fore=-1.2,lean=-.22,turn=-.2,nod=-.08,r={2.15,.95,-.5,.7},l={-.1,.7,1},tool={3.3,0},fl={-1,0,.5},fr={1,0,.5}},
    pose{hip=-2.6,fore=3,lean=.42,turn=.2,r={-.3,.97,-.4},l={-1.8,.75,1.9},tool={-.3,.05},fl={-3,.2,.3},fr={4,.2}},
    pose{hip=-3.2,fore=2.8,lean=.52,turn=.3,r={-1,.94,0},l={-1.9,.75,2},tool={-.95,.2},fl={-3,.2,.3},fr={4,.2}}}
end
function plans.wide(m,o,pose)
  local slip=shaft(o) and 4 or nil
  return {own=true,curve=edge,
    pose{hip=-1.8,lean=.1,turn=1,yaw=.45,r={-.62,.8,.6,.2},tool={-.1,1.1,-1.5},slip=slip,grip=3,fl={-2},fr={2}},
    pose{hip=-2.4,fore=2,lean=.22,r={-.4,.97,-.3},tool={-.06,0,-1.5},slip=slip,grip=3,fl={-2.6,.2},fr={2.6,.2}},
    pose{hip=-1.8,fore=.8,lean=.1,turn=-1.05,yaw=-.45,r={-.5,.85,-.7,.2},tool={.1,-1,-1.5},slip=slip,grip=3,fl={-1.6},fr={1.6}}}
end
function plans.slash(m,o,pose)
  local grip=not m.guard and -5 or nil
  return {own=true,curve=edge,
    pose{hip=-1.8,lean=.1,turn=-1,yaw=-.45,r={-1.1,.7,-1.3},tool={-.1,-1,1.4},slip=4,grip=grip,fl={2},fr={-2}},
    pose{hip=-2.4,fore=2,lean=.22,r={-.7,.8,-.9},tool={-.1,.05,1.4},slip=4,grip=grip,fl={-1,.2},fr={2.6,.2}},
    pose{hip=-1.8,fore=.8,lean=.1,turn=1,yaw=.45,r={-.8,.75,-.6},tool={.05,1,1.4},slip=4,grip=grip,fl={-1.6},fr={1.6}}}
end
function plans.stab(m,o,pose)
  return {own=true,curve=edge,
    pose{hip=1,fore=-1,lean=-.16,turn=-.3,r={1.9,.85,-.7,.7},l={-.2,.7,.9},tool={-.5,.1},fl={-1.4,0,.3},fr={1.4,0,.3}},
    pose{hip=-2.2,fore=3,lean=.34,turn=.3,r={-.2,.96,-.35},l={-1.7,.75,1.8},tool={-1,.05},fl={-2.6,.2},fr={3.6,.2}},
    pose{hip=-2.6,fore=2.6,lean=.4,turn=.35,r={-.8,.9,-.1},l={-1.7,.75,1.8},tool={-1.2,.05},fl={-2.6,.2},fr={3.6,.2}}}
end
function plans.left(m,o,pose)
  return {own=true,curve=edge,
    pose{hip=-1,fore=-1,turn=.45,r={-.1,.5,-.5},l={-2.1,.6,1.3},fl={-1},fr={1}},
    pose{hip=-1.6,fore=3,lean=.2,turn=-.5,r={-.1,.45,-.6},l={.02,1,.35},fl={2.6,.1},fr={-1.6,.1,.3}},
    pose{hip=-1.4,fore=2,lean=.16,turn=-.35,r={-.1,.5,-.6},l={-.2,.75,.5},fl={2.6,.1},fr={-1.6,.1,.3}}}
end
function plans.hook(m,o,pose)
  return {own=true,curve=edge,
    pose{hip=-3.2,fore=-.6,lean=.28,turn=-.55,r={-2,.75,-1.3},l={0,.5,.5},fl={-1.2},fr={1.4}},
    pose{hip=.4,fore=3,lean=0,turn=.35,r={.45,.82,-.2},l={-.4,.5,.9},fl={-2,.1,.4},fr={2.4,.1,.2}},
    pose{hip=.8,fore=2.4,lean=-.1,turn=.5,r={1.05,.9,0},l={-.6,.6,1},fl={-2,.1,.4},fr={2.4,.1,.4}}}
end
-- The forms that follow the normal blow, for each kind of weapon. A new kind strikes like an axe until it has a row of its own.
local forms={sword={'back','thrust'},axe={'back','high'},mace={'back','high'},knife={'back','stab'},double={'wide'},hammer={'wide'},staff={'wide'},spear={'slash'},none={'left','hook'}}

-- A rider strikes over the neck of the mount and beside its head. He bends less, and his hands stay high.
local above={heavy=true,sweep=true,leap=true,back=true,thrust=true,high=true,wide=true,slash=true,stab=true}
-- The blade cuts in these movements, so it leaves a streak.
local cuts={heavy=true,sweep=true,leap=true}
local function mounted(t)
  local function high(a) return a<0 and a>-1.5 and a*.35 or a end
  if (t.lean or 0)>0 then t.lean=t.lean*.5 end
  for _,q in ipairs{'r','l','tool'} do if t[q] then t[q][1]=high(t[q][1]) end end
  t.turn=(t.turn or 0)-.22
  return t
end
local function plan(s,name)
  local m=s.m
  m.moves=m.moves or {}
  local f=plans[name](m,s.o,function(t) return pose(m,s.o.mount and above[name] and mounted(t) or t) end)
  f.blade=cuts[name] or f.curve==edge
  m.moves[name]=f
  return f
end
-- Return the sums of the movement of a pose. k is its weight.
function gesture(s,p,k)
  local name=p.act
  local f=s.m.moves and s.m.moves[name] or plan(s,name)
  local a,b,c,d=f.curve(p.u,p,f)
  return total(f,a*k,(b or 0)*k,(c or 0)*k,(d or 0)*k),f
end
-- Return the sums of the second or the third form of a blow, or nil for the normal blow. more adds them to a movement.
function variant(s,p,more)
  local t=forms[s.o.weapon or 'none'] or s.m.armed and forms.axe
  local name=t and t[p.form-1]
  if not name then return end
  local f=s.m.moves and s.m.moves[name] or plan(s,name)
  return total(f,p.wind,p.hit,p.follow,0,more),f
end
end
-- Move a hand on an arc from its normal place to the place of a key pose.
local function arc(x,y,z,W,a,q,Y)
  local r=1-W
  a,q=a+r*atan2(z+.6,x),q+r*sqrt(x*x+(z+.6)*(z+.6))
  return q*cos(a),Y+r*y,q*sin(a)-.6
end
-- Lift a weapon that would go into the ground. x, y and z are its direction, a, b and c the direction up, and least is the lowest slope.
local function lifted(x,y,z,a,b,c,least)
  local v=a*x+b*y+c*z
  if v>=least or least>=.9 then return x,y,z end
  local k=sqrt((1-least*least)/max(.02,1-v*v))
  local u=least-v*k
  return x*k+a*u,y*k+b*u,z*k+c*u
end

-- A rider ------------------------------------------------------------------------------
-- The root of a rider takes only a part of the turn of the back. The node SADDLE has the full turn, so the legs, the stirrups and
-- the reins keep their places on the back in each movement. It lies at the place of the pelvis. One unit is one pixel of the rider.
-- M.trace writes these fields of a pose:
--   slope heel   The pitch of the back, with a positive value for a back that drops, and its roll with the left side up.
--   tip rock     The part of both that the root of the rider has.
--   seat         How the rider sits on this kind of mount, see easy.
--   rider        The measures of the rider, for the reins and the stirrups of the mount.
--   held         The weight of the grip on the reins.
--   load pull    The weight of a rider who comes into the saddle, from 0 to 1, and the roll of the body to the side of a rider who
--                climbs. The left side goes down below 0.
-- The node GROUND keeps the axes of the ground below the mount. No body plan uses the first two nodes, because they stay between the
-- mount and the rider. arms.lua places the marks of a shield on them, so all code of the seat comes before Arms.move.
-- The other four belong to the plan beast.
local SADDLE,GROUND,REIN,STIRRUP=188,189,146,148
local Seat={feet={{},{}},ground={}}
-- lean is the pitch of the chest in a gallop, rise the way out of the saddle there, and post the same for a trot.
-- sway is 1 for shoulders that stay level while the back rolls. ahead moves the hands to the front in a gallop.
Seat.easy={lean=.34,rise=1.2,post=0,sway=.5,ahead=0}
do
local N=Rig.N
local function ease(u) return u<=0 and 0 or u>=1 and 1 or u*u*(3-2*u) end
Seat.ease=ease
-- Return a place on the saddle in the axes of a node.
function Seat.on(n,x,y,z)
  local a,b=N+SADDLE*12,N+n*12
  local k=1/(Rig.k*Rig.k)
  local u,v,w=a[0]*x+a[1]*y+a[2]*z+a[3]-b[3],a[4]*x+a[5]*y+a[6]*z+a[7]-b[7],a[8]*x+a[9]*y+a[10]*z+a[11]-b[11]
  return (b[0]*u+b[4]*v+b[8]*w)*k,(b[1]*u+b[5]*v+b[9]*w)*k,(b[2]*u+b[6]*v+b[10]*w)*k
end
-- The hands with the reins, forward and above the seat. The mount brings the ends of its reins to the same place.
function Seat.hands(p)
  local g=p.pace*max(0,min(2,p.run)-1)
  return 5.7+(p.seat or Seat.easy).ahead*g,1.9+.5*g
end
-- Return how the body of a rider follows the back: up from the saddle, forward, the lean of the chest, the roll of the hips
-- and the way of the shoulders to the left. busy is 1 in a blow or in a movement.
function Seat.body(p,busy)
  local q=p.seat
  local wave,pace,g=TAU*p.step,p.pace*(1-p.fall),min(2,p.run)
  local trot,fast=pace*(1-abs(g-1)),pace*max(0,g-1)
  -- He rises with each second beat of a trot. In a gallop he stands in the stirrups, and his knees take the way of the back.
  local rise=trot*q.post*(.5+.5*sin(wave-.6))+fast*q.rise*(1-.4*cos(wave-5.4))
  local lean=.02+.07*trot+pace*max(0,1-g)*.025*sin(2*wave+.8)+fast*(q.lean+.05*sin(wave-2))
  -- On a steep back he bends to the neck, and on a back that drops he leans behind.
  local s=p.slope
  lean=lean*(1-.55*busy)-(s<0 and .22 or .5)*s*(1-.6*fast)
  local roll=p.heel-p.rock
  return rise,.9*fast+.3*trot*q.post,lean-p.tip,roll,11.1*p.rock*q.sway
end
-- The hands stay on the reins in these movements.
Seat.keep={look=true,shift=true,flinch=true}
function Seat.held(s,p,act,shared)
  local m,k=s.m,1-p.fall
  if Seat.v<1 then k=k*ease((Seat.v-.62)/.2) elseif act and shared~=2 and not Seat.keep[act] then k=k*(1-p.k) end
  if m.ranged or m.heavy or (p.cast or 0)~=false and (p.cast or 0)~=0 then k=k*max(0,1-p.wind-p.hit-p.follow) end
  return k
end
-- Read the turn of the back and the part that the root has. A point goes up with .5 of its depth and .866 of its way up the picture.
function Seat.turn(p)
  local a,k=N+SADDLE*12,1/Rig.k
  p.slope=-math.asin(max(-1,min(1,(.5*a[8]-.866*a[4])*k)))
  p.heel=math.asin(max(-1,min(1,(.5*a[9]-.866*a[5])*k/max(.2,cos(p.slope)))))
  p.tip=-math.asin(max(-1,min(1,(.5*N[8]-.866*N[4])*k)))
  p.rock=math.asin(max(-1,min(1,(.5*N[9]-.866*N[5])*k/max(.2,cos(p.tip)))))
end
-- A rider who dies slides off the back of the falling mount and lies beside it. Turn the root and return the weight of the lying pose.
function Seat.slide(m,fall)
  local e=ease(fall*1.15)
  local a,b=N+SADDLE*12,N+GROUND*12
  -- The mount had another size, so the axes of the ground get the pixels of the rider.
  local k=Rig.k/sqrt(b[0]*b[0]+b[4]*b[4]+b[8]*b[8])
  for j=0,8,4 do b[j],b[j+1],b[j+2]=b[j]*k,b[j+1]*k,b[j+2]*k end
  k=1/(Rig.k*Rig.k)
  local u,v,w=a[3]-b[3],a[7]-b[7],a[11]-b[11]
  -- The way from the ground to the seat in the axes of the ground, in pixels of the rider.
  local x,y,z=(b[0]*u+b[4]*v+b[8]*w)*k,(b[1]*u+b[5]*v+b[9]*w)*k,(b[2]*u+b[6]*v+b[10]*w)*k
  local roll=1.5*e
  y,z=y-3.4*e,z+(4.4-z)*e*e
  joint(ROOT,GROUND,x+1.5*e,y+m.hip*sin(roll),z-m.hip*cos(roll),.25*e,.12*e,roll)
  return ease((fall-.2)/.6)
end
-- Bring one leg to its place on the flank. x,y,z is the hip, and the lists of the feet hold the place of the foot and the way to the knee.
function Seat.leg(m,p,i,d,hx,hy,hz)
  local q=Seat.feet[i+1]
  local x,y,z=Seat.on(ROOT,q[1],q[2],q[3])
  local px,py,pz=Seat.on(ROOT,q[1]+q[4],q[2]+q[5],q[3]+q[6])
  px,py,pz=px-x,py-y,pz-z
  -- The legs of a rider who lies on the ground are almost straight.
  local e=Seat.lies
  if e>0 then
    x,y,z=x+(d*1.6-x)*e,y+(d*2.2-y)*e,z+(2.6+d*.5-z)*e
    px,py,pz=px+(1-px)*e,py*(1-e),pz*(1-e)
  end
  local a,b=m.thigh,m.shin
  local g=q[8]
  if g then
    -- The leg that swings over the back is almost straight. It goes from the ground up behind the hip and down on the other side.
    local r=(a+b)*(.96-.3*max(0,g-.5))
    local up=1.85*sin(pi*.85*g)
    local way=pi-d*.9*ease(g)
    local u,v,w=hx+r*sin(up)*cos(way),hy+r*sin(up)*sin(way),hz-r*cos(up)
    local X,Y,Z=Seat.on(ROOT,q[9],q[10],q[11])
    local k=ease(g*4)
    u,v,w=X+(u-X)*k,Y+(v-Y)*k,Z+(w-Z)*k
    k=ease(g*2.5-1.5)
    x,y,z=u+(x-u)*k,v+(y-v)*k,w+(z-w)*k
    -- The knee points forward first, and out and up while the foot is behind the body.
    k=ease(g*3)*(1-k)
    px,py,pz=px+(-.2-px)*k,py+(d*.9-py)*k,pz+(.9-pz)*k
  end
  local dx,dy,dz=x-hx,y-hy,z-hz
  local l=max(.1,sqrt(dx*dx+dy*dy+dz*dz))
  dx,dy,dz=dx/l,dy/l,dz/l
  if l>(a+b)*.998 then l=(a+b)*.998 x,y,z=hx+dx*l,hy+dy*l,hz+dz*l end
  local u=(a*a-b*b+l*l)/(2*l)
  local v=px*dx+py*dy+pz*dz
  px,py,pz=px-v*dx,py-v*dy,pz-v*dz
  v=sqrt(max(0,a*a-u*u))/max(.01,sqrt(px*px+py*py+pz*pz))
  local kx,ky,kz=hx+dx*u+px*v,hy+dy*u+py*v,hz+dz*u+pz*v
  spot(THIGH+i,ROOT,hx,hy,hz)
  -- The shin points at the foot, and its front turns a little to the outside.
  local yaw=d*.2
  local c,e=cos(yaw),sin(yaw)
  dx,dy,dz=(kx-x)/b,(ky-y)/b,(kz-z)/b
  joint(SHIN+i,ROOT,kx,ky,kz,yaw,atan2(c*dx+e*dy,dz),-math.asin(max(-1,min(1,c*dy-e*dx))))
  joint(FOOT+i,ROOT,x,y,z,yaw,(q[7]+(p.slope-p.tip)*.6)*(1-e)+.5*e,0)
end
-- Bring the free hands to the reins. p.held is the weight of the grip, because a blow or a cheer takes the hands away.
function Seat.grip(m,p,lx,ly,lz,rx,ry,rz)
  local n,k=m.reins,p.held
  local a,b=Seat.hands(p)
  if n==1 or n==2 then
    local x,y,z=Seat.on(CHEST,a,n==1 and .7 or 1.6,b)
    lx,ly,lz=lx+(x-lx)*k,ly+(y-ly)*k,lz+(z-lz)*k
  end
  if n>1 then
    local x,y,z=Seat.on(CHEST,a,n==3 and -.7 or -1.6,b)
    rx,ry,rz=rx+(x-rx)*k,ry+(y-ry)*k,rz+(z-rz)*k
  end
  return lx,ly,lz,rx,ry,rz
end
-- The way between the ground and the saddle, in the movements mount and dismount. Seat.v is 0 beside the mount and 1 in the saddle.
-- p.goal can name the place on the ground: the tiles forward and to the left of the mount, and the turn of the body to the left.
-- Without it, a rider who gets up starts at his last place, and one who gets off takes the side that the player sees.
local SPRING,ABOVE=.18,.68
function Seat.path(p,angle,size)
  local act,v=p.act,1
  local load,pull=0,0
  if (act=='mount' or act=='dismount') and p.k>0 then
    v=act=='mount' and p.u or 1-p.u
    local q=p.goal or act=='mount' and p.afoot
    local f,l=q and q[1] or 0,q and q[2] or 0
    if abs(l)<.35 then f,l=0,sin(angle)<0 and -.8 or .8 end
    l=max(-1.2,min(1.2,l))
    if act=='mount' then Seat.turned=q and q[3] or 0 else Seat.turned=0 end
    Seat.f,Seat.l=max(-.8,min(.8,f))*22.6/size,(l<0 and min(-.6,l) or max(.6,l))*22.6/size
    load=ease((v-.68)/.14)*(1-ease((v-.84)/.16))
    pull=(l<0 and 1 or -1)*ease((v-.1)/.2)*(1-ease((v-.4)/.26))
  end
  Seat.v,p.load,p.pull=v,load,pull
end
-- Return a place on the ground, forward and to the left of the seat, in the axes of the saddle. The mount moves, and the feet stand still.
function Seat.below(x,y,z)
  local a,b,s=N+SADDLE*12,N+GROUND*12,N
  local g=Rig.k/sqrt(b[0]*b[0]+b[4]*b[4]+b[8]*b[8])
  local k=1/(Rig.k*Rig.k)
  -- The seat is a small way behind the middle of the mount.
  local u,v,w=(b[0]*x+b[1]*y+b[2]*z)*g+b[3]-a[3],(b[4]*x+b[5]*y+b[6]*z)*g+b[7]-a[7],(b[8]*x+b[9]*y+b[10]*z)*g+b[11]-a[11]
  return (a[0]*u+a[4]*v+a[8]*w)*k,(a[1]*u+a[5]*v+a[9]*w)*k,(a[2]*u+a[6]*v+a[10]*w)*k
end
-- Place the root and the feet on this way. Return the lean of the chest.
function Seat.climb(m)
  local v,q=Seat.v,m.sit
  local F,G,turn=Seat.f,abs(Seat.l),Seat.turned
  local side=Seat.l<0 and -1 or 1
  local low=-q.tall                      -- The ground.
  local stand=low+m.hip
  local a,b,c=ease(v/SPRING),max(0,min(1,(v-SPRING)/(ABOVE-SPRING))),max(0,(v-ABOVE)/(1-ABOVE))
  local e=ease(b)
  -- He bends his knees, jumps over the back and comes down in the saddle.
  local x,y,z,yaw=F,side*(G-1.5*a),stand-3.6*a,turn-(side*.8+turn)*a
  if v>SPRING then x,y,z,yaw=F-(F+.5)*e,side*(G-1.5)*(1-e),stand-3.6+(7.2-stand)*sin(b*pi/2),-side*.8*(1-e) end
  if v>ABOVE then x,z=-.5*(1-c),c<.45 and 3.6-4.8*(c/.45)^2 or -1.2*(1-ease((c-.45)/.55)) end
  joint(ROOT,ROOT,x,y,z,yaw,0,0)
  for i=1,2 do
    local d,f=3-2*i,Seat.feet[i]
    local X,Y,Z=Seat.below(F-d*2*cos(turn)-d*2.4*sin(turn),side*G-d*2*sin(turn)+d*2.4*cos(turn),1.8)
    local tx,ty,tz=f[1],f[2],f[3]
    if d==side then
      -- The near foot goes up into the stirrup.
      local w=ease((v-.26)/.4)
      local out=sin(pi*w)
      f[1],f[2],f[3],f[7]=X+(tx-X)*w,Y+(ty-Y)*w+d*1.6*out,Z+(tz-Z)*w,-.14*w+.7*out
    else
      -- The other leg swings over the back behind the saddle. Seat.leg moves it from the ground to this place.
      if b<1 then
        local g=max(0,(b-.12)/.88)
        f[8],f[9],f[10],f[11]=.7*g+.3*ease(g),X,Y,Z
        f[1],f[2],f[3],f[4],f[5],f[6],f[7]=tx-4.5,ty+d*1.5,tz+5.5,1,f[5]*g,.2,1.3*sin(pi*g)
      else
        local w=1-ease(c/.45)
        f[1],f[2],f[3]=tx-4.5*w,ty+d*1.5*w,tz+5.5*w
      end
    end
  end
  return v<SPRING and .06+.42*a or .48+.2*sin(pi*b)-.48*ease(c/.8)
end
-- The hands hold the front of the saddle and pull the body up.
function Seat.pull(m,lx,ly,lz,rx,ry,rz)
  local v,side=Seat.v,Seat.l<0 and -1 or 1
  local k=ease((v-.04)/.14)*(1-ease((v-.6)/.2))
  if not (m.guard or m.ranged) then
    local x,y,z=Seat.on(CHEST,4.6,side>0 and 1.2 or .6,1.6)
    lx,ly,lz=lx+(x-lx)*k,ly+(y-ly)*k,lz+(z-lz)*k
  end
  if not m.armed then
    local x,y,z=Seat.on(CHEST,4.2,side>0 and -.6 or -1.2,1.6)
    rx,ry,rz=rx+(x-rx)*k,ry+(y-ry)*k,rz+(z-rz)*k
  end
  return lx,ly,lz,rx,ry,rz
end
-- The fall from the saddle: backward onto the back, over the shoulder and up again. Turn the root and return how far the body is tucked.
-- The rules carry the figure through the air for the first third of the time.
function Seat.tumble(u)
  local way,h,turn,tuck
  if u<.33 then
    local w=u/.33
    way,h,turn,tuck=8*ease(w),11.5-5*w*w,-.2-1.6*w^1.4,.15+.35*w
  elseif u<.62 then
    local w=(u-.33)/.29
    local e=sin(w*pi/2)
    way,h,turn,tuck=8-14*e,6.5+3*sin(min(1,w*1.6)*pi/2)+2.4*sin(pi*w)^2,-1.8-(TAU-1.8)*(.35*w+.65*ease(w)),.5+.5*ease(w*2.4)
  else
    local w=ease((u-.62)/.26)
    way,h,turn,tuck=-6*(1-w),9.5+2*w,0,1-w
  end
  joint(ROOT,ROOT,way+5*tuck,0,h,0,turn,0) spot(ROOT,ROOT,-6*tuck,0,-11.5)
  return tuck
end
-- In the roll, the weapon points to the side. The body turns around this line, so the blade stays out of the ground.
function Seat.away(u,x,y,z,a,b,c)
  local k=ease((u-.34)/.1)*(1-ease((u-.6)/.1))
  return x+(3.6-x)*k,y+(-5.4-y)*k,z+(-3-z)*k,a+(.12-a)*k,b+(-1-b)*k,c+(.1-c)*k
end
-- A rider who fell lies on his right side. Both arms and the weapon lie in front of him on the ground, away from the mount.
function Seat.spill(k,lx,ly,lz,rx,ry,rz,dx,dy,dz)
  return lx+(6-lx)*k,ly+(1.5-ly)*k,lz+(-2.5-lz)*k,rx+(7-rx)*k,ry+(-2-ry)*k,rz+(1.5-rz)*k,dx+(.86-dx)*k,dy+(.04-dy)*k,dz+(.5-dz)*k
end
-- The feet in the stirrups.
function Seat.rest(m)
  local q=m.sit
  for i=1,2 do
    local d,f=3-2*i,Seat.feet[i]
    f[1],f[2],f[3],f[4],f[5],f[6],f[7],f[8]=q.x,d*q.y,q.z,q.px,d*q.py,q.pz,-.14,nil
  end
end
end

local function moveHuman(s,p)
  local m,o=s.m,s.o
  local w,scale,T=m.w,m.leg,m.sh-m.hip
  local t,run,time=p.step,min(1,p.run),p.time
  local wind,hit,follow=p.wind,p.hit,p.follow
  -- q holds the changes of the movement, and mass is their weight. blade tells whether the blade cuts.
  local q,move,own,mass,blade=still,nil,0,0,not m.thrust
  local other=(p.form or 1)>1 and wind+hit+follow>0
  if p.act then
    -- A flinch gives way to a blow of the hero.
    q,move=gesture(s,p,other and p.k*max(0,1-wind-hit-follow) or p.k)
    own,mass=move.own and p.k or 0,p.k
    if own>0 then blade=move.blade and not p.free end
  end
  if other and own==0 then
    local a,b=variant(s,p,move)
    if b then q,move,own,mass,blade=a,b,1,max(mass,min(1,wind+hit+follow)),b.blade end
  end
  if own>0 then wind,hit,follow=wind*(1-own),hit*(1-own),follow*(1-own) end
  local act=wind+hit+follow
  local rest=1-act
  local low,fall,ride,fly=p.low,p.fall,p.ride,p.fly or o.wings and (p.air or 0)>.5
  local tuck=not ride and p.roll>0 and p.roll<1 and min(1,7*p.roll,5*(1-p.roll)) or 0
  local thrown=p.act=='thrown' and p.k>0 and not ride
  if ride and not m.hang then Seat.lies=fall>0 and Seat.slide(m,fall) or 0
  elseif fall>0 and not m.hang then joint(ROOT,ROOT,15*fall,0,3.6*fall,0,-pi/2*fall,0) end
  -- A roll turns the body around the centre of the ball that it makes.
  if thrown then tuck=Seat.tumble(p.u)
  elseif tuck>0 then joint(ROOT,ROOT,5*tuck,0,11.5-2*tuck,0,TAU*p.roll,0) spot(ROOT,ROOT,-6*tuck,0,-11.5) end
  local gait=(ride or fly) and 0 or p.pace*(1-tuck)*(1-fall)
  local cycle=sin(TAU*t)
  local swing=cos(TAU*t)*gait
  local breath=sin(TAU*time)*(1-gait)*(1-fall)
  local beat=2*TAU*t
  -- The body is lowest while one leg carries the weight of a runner, and highest there for a walker.
  local bob=-gait*((1-run)*(.75+.4*cos(beat))+run*(1.35+1.15*cos(beat-1.63)))*scale
  local hip=m.hip+bob-(.7*wind+1.1*hit+1.5*follow)*(1-.5*gait)-3.2*low-.25*(1-gait)-5*tuck
  local lean=(.03+.17*run)*gait+.34*low-.1*wind+.2*hit+.26*follow+1.2*tuck
  local fx=(o.lean or 0)-(1.6*wind-2.6*hit-1.7*follow)*(ride and .6 or 1)
  local sway=(1-run)*.55*cycle*gait
  local tilt=-(.05-.02*run)*cycle*gait
  local level=0
  if ride and not m.hang then
    local a,b,c,d,e=Seat.body(p,min(1,max(act,own)))
    Seat.rest(m)
    if fall>0 then local k=1-Seat.ease(fall*2) a,b,c,d,e=a*k,b*k,c*k,d*k,e*k end
    if Seat.v<1 then local k=max(0,2*Seat.v-1) a,b,c,d,e=a*k,b*k,c*k+Seat.climb(m),d*k,e*k end
    hip,fx,lean,tilt,level=hip+a,fx+b,lean+c,d,e
  end
  local turn=m.ranged and -.6*act or .6*follow+.38*hit-.5*wind
  local hips=-(.1+.07*run)*swing+turn*.3
  local twist=(.12+.16*run)*swing+turn
  local px=fx*.35
  -- A movement moves the pelvis over the feet. A rider stays on the seat.
  local base,free,stand=hip,ride and 0 or 1,p.stand or 1-gait
  local ox,oy,yaw=px+q.fore*free,sway+q.left*free,hips+q.yaw*free
  hip=hip+q.hip*(ride and .25 or 1-.6*gait)
  lean,twist,fx=lean+q.lean,twist+q.turn,fx+q.fore*(ride and .5 or 1)
  local sx,sz=fx+T*sin(lean),hip+T*cos(lean)
  joint(HIP,ROOT,ox,oy,hip,yaw,lean*.35,tilt+.3*q.side)
  joint(GUT,ROOT,fx*.5+(ox-px)*.5+T*.29*sin(lean),oy-.2*sway,hip+T*.29,twist*.4+q.yaw*.6*free,lean*.7,tilt*.5+.6*q.side)
  joint(CHEST,ROOT,sx,oy-.5*sway-T*sin(q.side)+level,sz+.3*breath,twist,lean,q.side-tilt)
  joint(HEAD,CHEST,.6+(o.lean or 0)*.5+3*tuck,0,5.1+.12*breath-2.1*tuck,p.gaze-twist*.75+q.gaze,-lean*.72+1.35*tuck-.12*hit+.03*breath-(m.human and .17 or 0)+q.nod,tilt+q.cock-.6*q.side)
  if m.jaw then joint(JAW,HEAD,0,0,0,0,.42*q.jaw,0) end
  if q.jaw>0 then
    local a=m.mouth
    spot(MOUTH,HEAD,a[1],m.twin or 0,a[2])
    stretch(MOUTH,a[3],a[4],a[5])
  end
  Z[MOUTH],Z[ROCK],Z[FLASK]=min(1,q.jaw*1.2),0,0
  m.more=q.jaw>0 or q.stone~=0 or q.flask~=0
  -- Legs.
  local kl,kr,fl,fr,ul,ur,vl,vr=0,0,0,0,0,0,0,0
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
    local hx,hy,y=ox-d*2.4*w*sin(yaw),oy+d*2.4*w*cos(q.yaw),sway*.3+d*2.7*w
    if tuck>0 then x,z,foot=x+(3.2-x)*tuck,z+(hip-3.4-z)*tuck,.3*tuck end
    if fall>0 then x,z,foot=x*(1-fall)+(d-1)*.9*fall,z+.4*fall,foot+.6*fall y=y+d*1.5*fall end
    if fly then x,z,foot=x*.4-3.2+d*.6*breath,3.4+d*.7,.9 end
    if move then
      -- A foot that moves between two key poses leaves the ground, so it does not slide. The toes stay down when the heel goes up.
      local j=i*5
      local gx,gy,pitch=q[j],q[j+1],q[j+3]
      x,y=x+gx*stand,y+d*gy*stand
      z=z+(q[j+2]+.7*sqrt(max(0,q[j+4]-gx*gx-gy*gy))+(pitch>0 and 3 or -1.2)*sin(pitch))*stand
      foot=foot+pitch*stand
    end
    local kx,kz=0,0
    -- The knees of a person below a mount are at its flanks, and the hands hold its hair beside the head.
    if m.hang then local k=1-fall x,y,z,foot=x+(8.4-x)*k,y+(d*7.6-y)*k,z+(base-2.4-z)*k,-.12 end
    if ride and not m.hang then Seat.leg(m,p,i,d,hx,hy,hip)
    else
      kx,kz,x,z=bend(hx,hip,x,z,m.thigh,m.shin,1)
      spot(THIGH+i,ROOT,hx,hy,hip)
      joint(SHIN+i,ROOT,kx,hy+(y-hy)*.6+d*(m.hang and 1.4 or .15),kz,0,atan2(kx-x,kz-z),0)
      joint(FOOT+i,ROOT,x,y,z,d*.12,foot,0)
    end
    if i==0 then kl,fl,ul,vl=kx,x,z,kz else kr,fr,ur,vr=kx,x,z,kz end
    -- The cloth of a robe hides the shoe of a leg that kneels.
    if m.robe and q[i*5]<-2.5 then Z[FOOT+i]=0 end
  end
  -- Arms. A free arm swings against the leg on its side.
  local r,l,arm=m.r,m.l,m.arm
  local sy=5.3*w
  local raise,lift=0,0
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
  if m.hang then lx,ly,lz,rx,ry,rz=7.4,6,1,7.4,-6,1 end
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
        rx,ry,rz,dx,dy,dz=poke(rx,ry,rz,dx,dy,dz,wind,hit,follow)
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
  -- The direction up on the axes of the chest.
  local ux,uy,uz
  if move or m.armed then
    -- The key poses measure the angles from the horizon, and the axes of the chest lean with it.
    local g=1-act
    local L=2*arm*.995
    if q.rw~=0 then rx,ry,rz=arc(rx,ry,rz,q.rw*g,(q.ra+q.rw*lean)*g,q.rq*g,q.ry*g) rx,ry,rz=within(rx,ry,rz,-sy,L) lift=q.ru*g end
    if q.lw~=0 then lx,ly,lz=arc(lx,ly,lz,q.lw*g,(q.la+q.lw*lean)*g,q.lq*g,q.ly*g) lx,ly,lz=within(lx,ly,lz,sy,L) raise=q.lu*g end
    if q.tw~=0 then
      if m.ranged then dx,dy,dz=1,0,0 end
      local u=q.tw*g
      local b=(q.tb+q.tw*lean)*g+(1-u)*atan2(dz,dx)
      local e=q.te*g+(1-u)*math.asin(dy/sqrt(dx*dx+dy*dy+dz*dz))
      dx,dy,dz=cos(e)*cos(b),sin(e),cos(e)*sin(b)
    end
    if m.armed then
      local side=q.side-tilt
      ux,uy,uz=-sin(lean),cos(lean)*sin(side),cos(lean)*cos(side)
      local l,u=1/sqrt(dx*dx+dy*dy+dz*dz),q.pass
      dx,dy,dz=dx*l,dy*l,dz*l
      local a,b,c=dx,dy,dz
      dx,dy,dz=lifted(a,b,c,ux,uy,uz,(.8-sz-ux*(rx+(lx-rx)*u)-uy*(ry+(ly-ry)*u)-uz*(rz+(lz-rz)*u))/(m.long+q.slip))
      -- The second hand stays on the shaft.
      if act>0 and (m.heavy or m.both) and not m.guard then lx,ly,lz=lx-2*act*(dx-a),ly-2*act*(dy-b),lz-2*act*(dz-c) end
    end
    if q.gw~=0 then local u=q.gw*g local far=q.far/q.gw lx,ly,lz=lx+(rx-far*dx-lx)*u,ly+(ry-far*dy-ly)*u,lz+(rz-far*dz-lz)*u end
  end
  if tuck>0 then
    lx,ly,lz=lx+(4.5-lx)*tuck,ly+(3-ly)*tuck,lz+(-7-lz)*tuck
    if not m.armed then rx,ry,rz=rx+(4.5-rx)*tuck,ry+(-3-ry)*tuck,rz+(-7-rz)*tuck end
  end
  if thrown and m.armed then rx,ry,rz,dx,dy,dz=Seat.away(p.u,rx,ry,rz,dx,dy,dz) end
  if fall>0 and ride and not m.hang then lx,ly,lz,rx,ry,rz,dx,dy,dz=Seat.spill(fall,lx,ly,lz,rx,ry,rz,dx,dy,dz)
  elseif fall>0 then
    lx,ly,lz=lx*(1-fall)-1.2*fall,ly+(9.5-ly)*fall,lz+(-6-lz)*fall
    rx,ry,rz=rx*(1-fall)-1.2*fall,ry+(-9-ry)*fall,rz+(-7.5-rz)*fall
    dx,dy,dz=dx+(-.05-dx)*fall,dy+(-.6-dy)*fall,dz+(-1-dz)*fall
  end
  if ride then
    if m.armed and p.slope<-.4 then
      -- On a mount that rears, he holds the weapon high beside its neck.
      local k=Seat.ease((-p.slope-.4)/.4)*rest*(1-mass)*(1-fall)
      rx,ry,rz=rx+(1.6-rx)*k,ry+(-sy-4.4-ry)*k,rz+(5.4-rz)*k
      dx,dy,dz,lift=dx+(.12-dx)*k,dy+(-.5-dy)*k,dz+(1-dz)*k,lift+.6*k
    end
    if Seat.v<1 then lx,ly,lz,rx,ry,rz=Seat.pull(m,lx,ly,lz,rx,ry,rz) end
    if p.held>0 then lx,ly,lz,rx,ry,rz=Seat.grip(m,p,lx,ly,lz,rx,ry,rz) end
  end
  reachOut(0,1,sy,lx,ly,lz,arm,raise)
  reachOut(1,-1,-sy,rx,ry,rz,arm,lift)
  if m.ranged then
    aim(TOOL,CHEST,lx,ly,lz,cos(turn*act),-sin(turn*act),fall>0 and -.5*fall or 0)
    local pull=min(1,wind*1.4)
    -- At the release the string takes the arrow along, until the shot leaves the bow.
    local loose=hit>0 and wind>0 and follow==0
    Z[NOCK]=(wind>.2 or loose) and 1 or 0
    spot(NOCK,CHEST,rx,ry+1,rz)
    spot(WIRE,TOOL,-1.6,0,0)
    if pull>0 then
      local e,f=cos(turn*act),sin(turn*act)
      spot(WIRE,CHEST,(lx-1.6*e)*(1-pull)+rx*pull,(ly+1.6*f)*(1-pull)+(ry+1)*pull,lz*(1-pull)+rz*pull)
      if loose then spot(NOCK,WIRE,0,0,0) end
    end
  elseif m.armed then
    local u=q.pass
    local v=q.slip
    aim(TOOL,CHEST,rx+(lx-rx)*u+v*dx,ry+(ly-ry)*u+v*dy,rz+(lz-rz)*u+v*dz,dx,dy,dz)
    if q.to~=0 then joint(TOOL,TOOL,0,0,0,0,0,q.to) end
    if q.bare>0 then Z[TOOL]=1-q.bare end
  end
  if q.stone~=0 then
    -- The stone keeps its full size until it leaves the hand.
    local k=min(1,abs(q.stone)*7)*move.size
    if move.two then spot(ROCK,CHEST,(lx+rx)*.5+1,(ly+ry)*.5,(lz+rz)*.5+k*.75)
    elseif q.stone>0 then spot(ROCK,CHEST,rx+.6,ry,rz+.6*k) else spot(ROCK,CHEST,lx+.6,ly,lz+.6*k) end
    Z[ROCK]=1
    stretch(ROCK,k,k,k)
  elseif q.flask~=0 then
    -- The neck of the flask points to the mouth when the head goes back. A large hand holds a large flask.
    local a,k,x,y,z=-1.2-2.6*q.nod,max(1,o.arm or 1),rx,ry,rz
    if q.flask<0 then x,y,z=lx,ly,lz end
    joint(FLASK,CHEST,x+.9*k,y*.7,z+.8*k,0,a,0)
    stretch(FLASK,k,k,k)
    Z[FLASK]=min(1,abs(q.flask)*1.5)
  end
  if m.guard then joint(GUARD,CHEST,lx,ly,lz,-(twist-q.turn)*.6,-lean*.8,0) end
  if o.weapon or m.guard then Arms.move(s,p) end
  if m.suit then Plates.move(s,p) end
  if m.loose then Clothes.move(s,p) end
  if o.wings then Wings.person(s,p,q,mass,fly and 1 or p.air or 0,gait,wind,hit,follow,fall,tuck) end
  if o.tail then
    local a=sin(TAU*time*.5+1)*1.2
    local low=move and 1.6-hip or -9
    spot(TAIL,HIP,-8,swing*2+a*.6,max(low,-6)) spot(TAIL+1,HIP,-12,swing*3+a*1.6,max(low,-3))
  end
  if o.moves then o.moves(s,p,q) end
  -- The streak comes last, because the places of its past replace the sums of the movement.
  if o.tip then
    if p.trail>0 and own==0 and m.thrust then dart(r,p.past,cos(turn*act),sin(turn*act),o.tip)
    elseif p.trail>0 and blade then
      local e,f=cos(turn*act),sin(turn*act)
      local now=q.turn
      -- The hand and the blade of this moment. The streak turns with the hands and starts there.
      local l=(o.tip+q.slip)/sqrt(dx*dx+dy*dy+dz*dz)
      local hx,hy,hz,vx,vy,vz=rx,ry,rz,dx*l,dy*l,dz*l
      local x0,y0,z0,a0,b0,c0
      for j=0,8 do
        local w1,h1,g1=p.past[j*3],p.past[j*3+1],p.past[j*3+2]
        local x,y,z,a,b,c
        if own>0 then
          -- The shoulders carry the blade, so each place of the past turns with them.
          if move.air then w1,h1,g1=w1*(1-p.hop),h1+g1,w1*p.hop end
          local q=total(move,w1*own,h1*own,g1*own)
          x,y,z=arc(r.x,r.y,r.z,q.rw,q.ra+q.rw*lean,q.rq,q.ry)
          local b1,e1=q.tb+q.tw*lean+(1-q.tw)*atan2(r.dz,r.dx),q.te+(1-q.tw)*r.dy
          a,b,c=cos(e1)*cos(b1),sin(e1),cos(e1)*sin(b1)
          e,f=cos(now-q.turn),sin(now-q.turn)
        else x,y,z,a,b,c=chop(r,w,w1,h1,g1) end
        l=1/sqrt(a*a+b*b+c*c)
        x,y,a,b,c=x*e+y*f,y*e-x*f,(a*e+b*f)*l,(b*e-a*f)*l,c*l
        l=o.tip+(own>0 and Q.slip or 0)
        if ux then a,b,c=lifted(a,b,c,ux,uy,uz,(.8-sz-ux*x-uy*y-uz*z)/l) end
        a,b,c=a*l,b*l,c*l
        -- The hand has a limit. The older places take less of this change.
        if j==0 then hx,hy,hz,vx,vy,vz=hx-x,hy-y,hz-z,vx-a,vy-b,vz-c end
        local k=1-j/8
        x,y,z,a,b,c=x+hx*k,y+hy*k,z+hz*k,a+vx*k,b+vy*k,c+vz*k
        if move and move.line then
          -- The light of a thrust needs the first place and the way of the point since the last one.
          if j==0 then x0,y0,z0,a0,b0,c0=x,y,z,a,b,c
          elseif j==8 then
            local tip=sqrt(a0*a0+b0*b0+c0*c0)
            flash(x0,y0,z0,a0,b0,c0,tip,max(0,((x0+a0-x-a)*a0+(y0+b0-y-b)*b0+(z0+c0-z-c)*c0)/tip))
          end
        else spot(TRAIL+2*j,CHEST,x+a,y+b,z+c) spot(TRAIL+2*j+1,CHEST,x+a*.45,y+b*.45,z+c*.45) end
      end
    else for j=0,7 do Z[TRAIL+2*j]=0 end end
  end
end
M.human={build=buildHuman,move=moveHuman,acts={'flinch','roar','heavy','sweep','stomp','throw','raise','leap','cast','breath','charge','kneel','sit','drink','cheer','whistle','look','shift','scratch','fold','mount','dismount','thrown'},
  -- These movements start at once and keep their full weight, because each picture of them is a place on a way.
  whole={mount=true,dismount=true,thrown=true},
  -- Movements for a mount that knows them too: 1 moves it together with the rider, and 2 moves it alone.
  shared={roar=1,leap=1,charge=1,breath=2,stomp=2,kneel=2}}
M.lying,M.piece,M.folded=Arms.lying,Plates.piece,Clothes.folded
-- A person with wings knows the movements of the wings, and not those of a guest at a table. This is a list only, and the body plan is the same.
M.winged={acts={'flinch','roar','heavy','sweep','stomp','throw','raise','leap','cast','breath','charge','kneel','sit','wing','takeoff','land','dive','look','shift','shake'},shared=M.human.shared}

-- An animal with four legs --------------------------------------------------------
-- The four legs follow the order hind left, hind right, front left, front right.
local TRUNK,RUMP,FRONT,NECK,SKULL,MANE=1,2,3,4,5,6
local UPPER,LOWER,PAW,BRUSH=8,12,16,20
do
-- The tail uses 5 nodes from BRUSH on. The eyes have a node of their own, because a sleeper closes them.
local JAW,EYES,EAR=7,25,26
-- The normal and the big blows, each with its name. A look names one of each.
local blows,heavy={},{}
-- A kind of animal gives its build, its habits and its blows. A row of the cast can change each value.
--   chest, croup  The size along, across and up in parts of the girth, and the height of the middle.
--   loin          The girth of the waist. low is the part of the leg below the wrist and the heel.
--   skull         The size of the skull in parts of the head. snoot holds the radius of the muzzle at its root and at its end.
--   strike        The normal blow: bite, butt or paw.
--   heavy         The big blow: rise on the hind legs, gore from below, pull the prey down, or claw with one paw.
--   fangs         Two teeth on the lower jaw. The closed muzzle hides them.
--   gape          The angle of the open jaw. A long head opens its mouth less.
--   haunches      true lets an animal with hoofs sit on its haunches. The other ones lie down with the head up.
--   idle          The small movements at rest, with their time in seconds. A movement can stand in the list more than one time.
--   way           How the back moves in a gait: the roll of a walk, the bend of a gallop and the height of its jump. 1 is the normal one.
--   seat          How a rider follows this back, see Seat.
local kinds={
  wolf={way={1,1.3,1},seat={lean=.52,rise=1.2,post=.4,sway=.4,ahead=2.4},chest={1.16,.92,1.22,-.12},croup={1.1,.86,1,.02},loin=.74,skull={.98,.86,.84},snoot={.54,.36},ears='point',tail='bush',fangs=true,strike='bite',heavy='pull',idle={{'look',2.6},{'sniff',2.8},{'shake',1},{'sit',4.2}}},
  bear={way={2.4,.95,.85},seat={lean=.3,rise=.8,post=.3,sway=1,ahead=1},chest={1.16,1.02,1.12,-.06},croup={1.2,1.08,1.1,-.02},loin=1,skull={1,1.02,.92},snoot={.56,.44},ears='round',tail='stub',claws=0xd8ccb4,fangs=true,strike='paw',heavy='rise',idle={{'sniff',3},{'look',2.8},{'shake',1.2},{'sit',4.8}}},
  cat={way={1.2,1.35,1},seat={lean=.5,rise=1.2,post=.4,sway=.4,ahead=2.2},chest={1.2,.92,1.1,-.05},croup={1.15,.94,1.06,.02},loin=.8,skull={1.02,.98,.94},snoot={.56,.46},ears='round',tail='long',fangs=true,strike='paw',heavy='claw',idle={{'look',2.6},{'sniff',2.6},{'shake',.9},{'sit',4.6}}},
  horse={way={.9,.85,1.15},seat={lean=.44,rise=1.7,post=1.6,sway=.3,ahead=2.6},chest={1.3,.96,1.18,-.07},croup={1.26,1,1.06,.07},loin=.86,skull={1.05,.88,.92},snoot={.62,.45},drop=1.14,gape=.6,hoof=2.5,low=.36,ears='point',tail='hair',hair=true,strike='bite',heavy='rise',idle={{'graze',3.8},{'look',2.6},{'graze',5},{'shake',1.1},{'graze',4.4},{'scratch',1.6}}},
  deer={way={.8,1.1,1.75},seat={lean=.36,rise=1.7,post=1.3,sway=.3,ahead=1.8},chest={1.24,.92,1.2,-.1},croup={1.2,.94,1.08,.08},loin=.82,skull={1,.84,.88},snoot={.55,.36},hoof=1.5,low=.42,ears='leaf',tail='tuft',strike='butt',heavy='gore',idle={{'graze',3.4},{'look',2.2},{'graze',4.4},{'shake',.9}}},
  ox={way={1.8,.7,.7},seat={lean=.28,rise=.9,post=.4,sway=.8,ahead=1},chest={1.26,1,1.22,-.12},croup={1.16,.98,1.06,.08},loin=.98,skull={1,.94,.96},snoot={.68,.6},hoof=1.7,low=.42,ears='flop',tail='cow',strike='butt',heavy='gore',idle={{'graze',4.2},{'look',3},{'graze',5.4},{'shake',1.2}}},
  boar={way={1.3,.75,.75},seat={lean=.4,rise=1.4,post=.7,sway=.6,ahead=1.6},chest={1.3,.98,1.16,.06},croup={1,.84,.92,-.1},loin=.9,skull={1.1,.9,1},snoot={.72,.42},hoof=1.4,low=.42,ears='point',tail='cow',tailk=.76,haunches=true,strike='butt',heavy='gore',idle={{'sniff',3.2},{'look',2.4},{'shake',1},{'sit',4.4}}},
  sheep={chest={1.1,.98,1.02,0},croup={1.1,1,1.02,0},loin=1,skull={1,.84,.92},snoot={.6,.44},hoof=1.3,low=.42,ears='flop',tail='tuft',strike='butt',heavy='gore',idle={{'graze',3.6},{'look',2.4},{'graze',4.8},{'shake',1}}},
  rat={chest={1.05,.9,.98,-.1},croup={1.3,1.06,1.18,.08},loin=.96,skull={1.05,.84,.84},snoot={.6,.2},gape=.66,ears='round',tail='long',strike='bite',heavy='pull',idle={{'sniff',2},{'sit',2.2},{'look',1.6},{'sit',2.8},{'shake',.7}}},
  hare={side=1.1,chest={1,.88,.98,-.1},croup={1.3,1.02,1.18,.12},loin=.95,skull={1,.86,.9},snoot={.6,.42},ears='long',tail='tuft',hop=true,strike='butt',heavy='pull',idle={{'graze',2.6},{'sit',2.2},{'graze',3.4},{'sit',3}}}
}
-- Each kind of ear: its place in parts of the head, the tilt to the side and the tilt to the front.
local ears={point={-.12,.46,.56,.2,.05},round={-.3,.7,.56,.3,.1},leaf={-.2,.6,.46,1,-.15},flop={-.15,.72,.36,1.75,-.1},long={-.2,.4,.6,.16,-.4}}
-- Each kind of tail: its links, the length of one in parts of the back, the angle below the horizontal and the bend from link to link.
local tails={bush={3,.39,1.12,-.2},long={5,.3,1.05,-.46},cow={4,.23,1.2,.12},hair={2,.5,.95,.25},tuft={},stub={},none={}}
-- Each kind of horn: the turn of a dead head that lays the horns on the ground.
local horns={antler=.5,bull=.68,ram=.1,spire=.1}

-- The neck brings the nose to a height above the ground. Return its bend for a length and a pitch of the trunk.
local function dip(m,z,hump,face,height,len,P)
  local base=z-(m.hip+m.L*.7)*sin(P)+(hump+m.R*.3)*cos(P)
  local want=height-base+m.nose*sin(face)-m.drop*cos(face)
  local a,b=0,atan2(m.nz,m.nx)+.95
  local function at(v) return len*(m.nz*cos(v)-m.nx*sin(v)) end
  local close=at(b)<=want
  for _=1,24 do local v=(a+b)/2 if at(v)>want then a=v else b=v end end
  return a-P,close
end
-- A short neck gets longer for this, and the front goes down.
local function reach(m,z,face,height)
  for e=0,20 do
    local a,close=dip(m,z,m.hump,face,height,1+e*.035,e*.016)
    if close or e==20 then return a,1+e*.035,e*.016 end
  end
end

-- The options of a look. A colour that is absent takes the colour of a part beside it.
--   kind                  A row of kinds. Each field of that row is an option too.
--   len girth leg lr k    The length, the thickness, the height and the radius of the legs, and the size.
--   front hind hump rump  The size of the chest and the croup, and how high the shoulders and the croup stand.
--   neck neckz nr         The way from the shoulders to the head, forward and up, and the radius of the neck.
--   head snout ear        The size of the head, the length of the muzzle and the size of the ears.
--   c back belly bib patch humpc haunch legs shin sock hoofs    Colours of the body from the back to the feet.
--   face muzzle bridge cheek jawc disc nose eye inner earc      Colours of the head.
--   horn                  antler, bull, ram or spire. hornk is the size, hornc and horn2 are the colours, and hornGlow gives light.
--   tusk                  The size of the tusks.
--   fur                   The size of the tufts on the body in parts of the girth.
--   ruff ruff2 ruffk      A mane around the neck with two colours and its size.
--   ridge ridgec ridge2   Bristles on the neck and the back with their height and two colours.
--   hair                  true gives the mane and the soft nose of a horse.
--   crest crest2 mane mane2    The colours of the mane, of the skin of the neck and of a tail with long hair.
--   bare                  true draws no mane, no long tail and no fire at the hoofs. The function more adds its own ones.
--   tail                  bush, long, cow, hair, tuft, stub or none.
--   tailc tailk tailEnd tip    The colour and the length of the tail, and the colour of its end.
--   ears                  point, round, leaf, flop or long.
--   flame shine           flame burns on mane, tail and hoofs. shine gives light to them.
--   wool                  The colour of a coat of wool.
--   saddle cloth trim strap reins    The colours of a light saddle with 12 shapes: the leather, the blanket, its border, the straps
--                         and the reins.
--   more moves            Two functions for parts of its own. more(s,m) adds their shapes, and moves(s,p,q) places their nodes for a pose.
--                         The numbers from 28 to 143 are free. q holds the controls of the body, see below, and moves only reads them.
--   acts                  Movements of its own by their name, each one a function as below. M.beast.tools holds the controls and the
--                         helpers for them. A plan that uses this body names them in its list acts.
--   hang                  For a mount only: its person hangs below the belly and holds on. Its plan places the seat there.
local function known(list,name,what) return assert(list[name],'No '..what..' has the name '..tostring(name)) end
local normal={1,1,1}
local function buildBeast(s,o)
  local m=s.m
  local kind=known(kinds,o.kind or 'wolf','kind of animal')
  local function get(name) local v=o[name] if v==nil then v=kind[name] end return v end
  local L,R,H=o.len or 9,o.girth or 4,o.leg or 8
  local c,belly,crest,lr=o.c,o.belly or o.c,o.crest or o.c,o.lr or 1.5
  local hind,front,hump,rump=o.hind or 1,o.front or 1,o.hump or 0,o.rump or 0
  local hoof,tail,fire=get('hoof'),get('tail'),o.flame
  local light=fire or o.shine
  local legs=o.legs or c
  local sock=o.sock or legs
  m.L,m.R,m.H,m.size=L,R,H,o.k or 1
  m.jump,m.idle,m.rump,m.hump,m.hoof=get('hop'),get('idle'),rump,hump,hoof
  m.strike,m.heavy,m.haunches=get('strike'),get('heavy'),get('haunches')
  known(blows,m.strike,'normal blow') known(heavy,m.heavy,'big blow')
  m.acts=o.acts
  if jit and o.acts then for _,f in pairs(o.acts) do jit.off(f) end end
  m.z=H+R*.5
  m.foot=hoof or max(1.1,lr*.88)
  -- The lower joint is the wrist of a front leg and the heel of a hind leg. A hind leg is longer, so it stands with a bend.
  m.lower=H*(get('low') or .47)
  m.upper=m.z-m.foot-m.lower+.1
  m.thigh=m.upper*1.1
  m.knee=atan2(m.thigh*.5,R*.4)
  m.leg4=m.z-m.foot
  m.hip,m.side,m.lr=L*.68,R*(get('side') or .7),lr
  m.tread=sqrt(m.hip*m.hip+m.side*m.side)
  m.held,m.often=.45,true
  local way=get('way') or normal
  m.rolls,m.arch,m.spring=way[1],way[2],way[3]
  -- A tuft of hair starts at x,y,z on a node and ends in a point.
  local function tuft(n,x,y,z,dx,dy,dz,r,col,glow) s.node=n limb(s,x,y,z,x+dx,y+dy,z+dz,r,r*.22,col,glow) end
  for l=0,3 do
    local d=l%2==0 and 1 or -1
    local U=l<2 and m.thigh or m.upper
    s.node=UPPER+l
    if l<2 then
      -- The knee lies in front of the line from the hip to the heel.
      local kx,kz=R*.4,-U*.5
      limb(s,-.1*R,-d*R*.12,.08*U,kx,0,kz,R*.62*hind,lr*1.5,o.haunch or c)
      bond(s,UPPER+l,kx,0,kz,LOWER+l,0,0,0,lr*1.42,lr*.96,legs)
    else
      egg(s,-.05*R,-d*R*.12,-U*.16,R*.56*front,R*.42*front,U*.52,o.haunch or c)
      bond(s,UPPER+l,-.1*R,0,-U*.2,LOWER+l,0,0,0,lr*1.5,lr*1.02,legs)
    end
    if hoof then
      local q=hoof/2.5
      bond(s,LOWER+l,0,0,0,PAW+l,0,0,0,lr*1.02,lr*.76,o.shin or legs)
      if o.sock then s.node=LOWER+l limb(s,0,0,-m.lower*.5,0,0,-m.lower,lr*.82,lr*.86,sock) end
      s.node=PAW+l
      limb(s,0,0,0,.55*q,0,lr*.92-hoof,lr*.82,lr*.92,sock)
      egg(s,.95*q,0,-1.75*q,lr*1.28,lr*1.08,hoof*.32,o.hoofs or 0x332829,o.shine)
      if fire and not o.bare then tuft(PAW+l,-.6*q,0,-.9*q,-2.2*q,0,1.5*q,lr*.8,0xff7a2a,true) end
    else
      bond(s,LOWER+l,0,0,0,PAW+l,0,0,0,lr,lr*.88,sock)
      s.node=PAW+l
      egg(s,lr*.5,0,lr*.62-m.foot,lr*1.36,lr*1.1,lr*.68,sock)
      if get('claws') then for j=-1,1 do limb(s,lr*1.4,j*lr*.56,.7-m.foot,lr*1.4+1.5,j*lr*.66,.35-m.foot,.46,.18,get('claws')) end end
    end
  end
  -- The trunk: the waist between a deep chest and a round croup.
  local a,b,w=get('chest'),get('croup'),get('loin')
  local ax,ay,az,ah=R*a[1]*front,R*a[2]*front,R*a[3]*front,hump*.5+a[4]*R
  local bx,by,bz,bh=R*b[1]*hind,R*b[2]*hind,R*b[3]*hind,rump+b[4]*R
  bond(s,RUMP,0,0,rump,FRONT,-.4,0,hump*.5,R*w*hind,R*w*front*1.05,c)
  s.node=RUMP egg(s,.15,0,bh,bx,by,bz,c)
  s.node=FRONT egg(s,-.35,0,ah,ax,ay,az,c)
  if hump>0 then egg(s,-R*.12,0,hump+R*.42*front,R*.84*front,R*.6*front,R*.68*front,o.humpc or c) end
  if belly~=c then s.node=TRUNK egg(s,L*.04,0,-R*.46*w,L*.68,R*.76*w,R*.6*w,belly) end
  -- back colours the upper side from the neck to the tail, bib the chest, and patch the hair around the tail.
  if o.back then
    s.node=RUMP egg(s,.1*R,0,bh+bz*.32,bx*.92,by*.76,bz*.8,o.back)
    s.node=TRUNK egg(s,0,0,R*.3*w+(rump+hump*.5)*.5,L*.6,R*.86*w,R*.86*w,o.back)
    s.node=FRONT egg(s,-.45,0,ah+az*.34,ax*.96,ay*.8,az*.78,o.back)
  end
  if o.bib then s.node=FRONT egg(s,ax*.42,0,ah-az*.22,ax*.66,ay*.72,az*.76,o.bib) end
  if o.patch then s.node=RUMP egg(s,-bx*.42,0,bh-bz*.08,bx*.62,by*.6,bz*.66,o.patch) end
  if o.wool then
    s.node=TRUNK
    for i=-2,2 do for d=-1,1 do ball(s,i*L*.32,d*R*.55,R*.45-abs(d)*1.2+(i%2)*.5,R*.62,o.wool) end end
  end
  -- Neck and head.
  local nx,nz=o.neck or 4,o.neckz or 3
  local nr=o.nr or R*.62
  m.nx,m.nz=nx,nz
  bond(s,NECK,-1,0,0,SKULL,-.2,0,0,nr*1.28,nr,o.mane or c)
  local hr=o.head or 3
  local k1,k2=get('skull'),get('snoot')
  local nose,drop=hr*(o.snout or 1.7),-hr*(get('drop') or .45)
  local fc,mc=o.face or c,o.muzzle or o.face or c
  m.hr=hr
  s.node=SKULL
  egg(s,hr*.3,0,0,hr*k1[1],hr*k1[2],hr*k1[3],fc)
  limb(s,hr*.7,0,-hr*.2,nose,0,drop,hr*k2[1],hr*k2[2],mc)
  -- A light muzzle keeps a dark bridge. disc is the flat end of a snout.
  if o.bridge then limb(s,hr*.8,0,hr*.16,nose-hr*.12,0,drop+hr*.24,hr*.36,hr*.22,o.bridge) end
  if o.disc then egg(s,nose+hr*.2,0,drop,hr*.24,hr*.46,hr*.42,o.disc) end
  if get('hair') then egg(s,nose,0,drop,1.4,1.6,1.5,o.nose or crest) else dot(s,nose+hr*.4,0,drop+hr*.14,o.nose or ink,2,2,1) end
  if o.cheek then for d=-1,1,2 do egg(s,hr*.12,d*hr*.5,-hr*.3,hr*.62,hr*.52,hr*.56,o.cheek) end end
  -- The lower jaw turns on a joint below the ear. Its inside is red, and the closed muzzle hides it.
  s.node=JAW
  local jx,jz=max(nose-hr*.66,min(hr*.94,nose-hr*.46)),drop+hr*.14
  limb(s,0,0,0,jx,0,jz,hr*k2[1]*.62,hr*k2[2]*.56,o.jawc or mc)
  m.gape=get('gape') or .92
  local v=hr*.28/math.sqrt(jx*jx+jz*jz)
  limb(s,jx*.15-jz*v,0,jz*.15+jx*v,jx*.86-jz*v,0,jz*.86+jx*v,hr*k2[1]*.56,hr*k2[2]*.52,0xb02a38,fire)
  if get('fangs') then for d=-1,1,2 do limb(s,jx*.94,d*hr*k2[2]*.44,jz+hr*.16,jx,d*hr*k2[2]*.5,jz+hr*.56,hr*.13,hr*.05,bone) end end
  s.node=EYES
  for d=-1,1,2 do
    dot(s,hr*.98,d*hr*.54,hr*.34,ink,2.2,2,hr>2.6 and 2 or 1)
    if o.eye then dot(s,hr*1.02,d*hr*.54,hr*.24,o.eye,2.8,hr>2.9 and 2 or 1) end
  end
  -- Ears.
  local form=get('ears')
  m.ear=known(ears,form,'kind of ear')
  local inner,ear,ec=o.inner or 0x4a2f34,hr*(o.ear or 1),o.earc or c
  for i=0,1 do
    s.node=EAR+i
    if form=='point' then limb(s,0,0,0,0,0,ear*.96,ear*.32,.16,ec) limb(s,ear*.16,0,ear*.1,ear*.1,0,ear*.56,ear*.19,.1,inner)
    elseif form=='round' then ball(s,0,0,ear*.14,ear*.36,ec) ball(s,ear*.2,0,ear*.17,ear*.23,inner)
    elseif form=='leaf' then egg(s,0,0,ear*.6,ear*.2,ear*.32,ear*.72,ec) egg(s,ear*.12,0,ear*.6,ear*.14,ear*.2,ear*.5,inner)
    elseif form=='flop' then limb(s,0,0,0,0,0,ear*.95,ear*.3,ear*.24,ec)
    else limb(s,0,0,0,0,0,ear*1.75,ear*.4,ear*.3,ec) limb(s,ear*.22,0,ear*.4,ear*.2,0,ear*1.6,ear*.22,ear*.14,inner) end
  end
  -- Horns. hornk is their size.
  local hk,hc=o.hornk or 1,o.hornc or bone
  m.horns=o.horn and known(horns,o.horn,'kind of horn') or .1
  s.node=SKULL
  if o.horn=='spire' then
    -- One straight horn on the forehead. Its turns are light and dark.
    for j=0,4 do
      local u,v=j*hr*.62*hk,(j+1)*hr*.62*hk
      limb(s,hr*.72+u*.66,0,hr*.62+u*.75,hr*.72+v*.66,0,hr*.62+v*.75,hr*(.27-j*.045),hr*(.21-j*.04),j%2==0 and hc or o.horn2 or 0xd8c890,o.hornGlow)
    end
  end
  for d=-1,1,2 do
    if o.horn=='antler' then
      local function beam(x1,y1,z1,x2,y2,z2,r1,r2) limb(s,x1*hk,d*y1*hk,hr*.7+z1*hk,x2*hk,d*y2*hk,hr*.7+z2*hk,r1,r2,hc) end
      beam(-.4,1,0,-2.4,3.3,4,.85,.7) beam(-2.4,3.3,4,-2.2,5.4,7.4,.7,.56) beam(-2.2,5.4,7.4,.3,6.4,10.6,.56,.26)
      beam(-.9,1.6,1.3,2.8,2.6,3.6,.6,.24) beam(-2.4,3.4,4.2,1.2,4.8,7,.56,.22) beam(-2.2,5.4,7.4,-4.4,6.8,10,.5,.22)
    elseif o.horn=='bull' then
      limb(s,0,d*hr*.6,hr*.5,hr*.1,d*hr*1.45*hk,hr*.66,hr*.32,hr*.27,hc) limb(s,hr*.1,d*hr*1.45*hk,hr*.66,hr*.42,d*hr*1.95*hk,hr*1.08,hr*.27,hr*.2,hc)
      limb(s,hr*.42,d*hr*1.95*hk,hr*1.08,hr*.8,d*hr*1.9*hk,hr*1.75,hr*.2,hr*.06,o.horn2 or 0x5a4a44)
    elseif o.horn=='ram' then
      -- The horn turns around the ear and gets thin toward its end.
      local x1,y1,z1
      for j=0,6 do
        local g=1.15+j*.86
        local v=hr*(.86-j*.055)*hk
        local x2,y2,z2=-hr*.22+v*cos(g),d*hr*(.52+j*.115),hr*.12+v*sin(g)
        if j>0 then limb(s,x1,y1,z1,x2,y2,z2,hr*(.44-j*.045),hr*(.4-j*.045),j%2==0 and (o.horn2 or 0xa8946a) or hc) end
        x1,y1,z1=x2,y2,z2
      end
    end
  end
  if o.tusk then
    s.node=JAW
    local k=o.tusk==true and 1 or o.tusk
    for d=-1,1,2 do
      limb(s,jx-hr*.12,d*hr*.34,jz+hr*.05,jx+hr*.12,d*hr*.62,jz+hr*.42*k,hr*.17,hr*.14,bone) limb(s,jx+hr*.12,d*hr*.62,jz+hr*.42*k,jx+hr*.02,d*hr*.66,jz+hr*.95*k,hr*.14,.12,bone)
    end
  end
  -- The coat ------------------------------------------------------------------------
  -- fur is the size of its tufts in parts of the girth. ridge is the height of the bristles on the neck and the back.
  local fur=(o.fur or 0)*R
  local dark=o.back or crest
  if fur>0 then
    for d=-1,1,2 do
      -- The shoulder, the flank and the haunch. The tufts of the back break its lower edge.
      tuft(FRONT,-ax*.1,d*ay*.78,ah+az*.36,-fur*1.1,d*fur*.22,-fur*.75,fur*.5,dark)
      tuft(FRONT,-ax*.62,d*ay*.7,ah+az*.3,-fur*1.15,d*fur*.12,-fur*.6,fur*.46,dark)
      tuft(FRONT,-ax*.42,d*ay*.74,ah-az*.1,-fur*.95,d*fur*.05,-fur*.42,fur*.42,c)
      tuft(RUMP,bx*.35,d*by*.68,bh+bz*.42,-fur*1.1,d*fur*.2,-fur*.6,fur*.46,dark)
      tuft(RUMP,-bx*.55,d*by*.62,bh-bz*.05,-fur*.7,0,-fur*.4,fur*.44,c)
      tuft(FRONT,ax*.2,d*ay*.5,ah-az*.6,-fur*.5,0,-fur*.45,fur*.38,o.bib or belly)
    end
  end
  if o.cheek and fur>0 then
    for d=-1,1,2 do
      tuft(SKULL,-hr*.1,d*hr*.72,-hr*.24,-hr*.85,d*hr*.42,-hr*.5,hr*.34,o.cheek)
      tuft(SKULL,-hr*.2,d*hr*.66,hr*.14,-hr*.95,d*hr*.4,-hr*.1,hr*.3,c)
    end
  end
  if o.ruff then
    -- A mane around the neck in two rows. ruffk is its size.
    local v=nr*(o.ruffk or 1)
    for j=0,1 do
      local u=j*.52
      local x,z,g1=nx*(.62-u),nz*(.62-u),nr*(1.12+.14*j)
      for i=0,6 do
        local g=(i-3)*.86+(j%2)*.43
        if g<2.9 then
          local cg,sg=cos(g),sin(g)
          tuft(NECK,x,sg*g1*.86,z+cg*g1*.86,-v*(1.05-.2*cg),sg*v*.62,cg*v*.34-v*.34,v*.5,(i+j)%3==0 and (o.ruff2 or crest) or o.ruff)
        end
      end
    end
  end
  if o.ridge then
    local v,col,col2=o.ridge,o.ridgec or crest,o.ridge2 or o.ridgec or crest
    for i=0,3 do local u=i/3 tuft(NECK,nx*(1-u)-.4,0,nz*(1-u)+nr*.95,-v*.75,(i%2-.5)*.5,v*(.72+.12*i),v*.42,i%2==0 and col or col2,fire) end
    for i=0,3 do tuft(FRONT,ax*(.5-i*.42),0,ah+az*(.86-.05*i)+(hump>0 and i<3 and hump*.45 or 0),-v*.8,(i%2-.5)*.6,v*(1-.1*i),v*.42,i%2==0 and col2 or col,fire) end
    for i=0,2 do tuft(RUMP,bx*(.95-i*.62),0,bh+bz*(.72+.16*(i%2)),-v*.7,(i%2-.5)*.5,v*(.62-.1*i),v*.34,i%2==0 and col or col2,fire) end
  end
  if get('hair') then
    -- The mane falls to both sides. It starts on the neck, and its ends hang from a node of their own.
    m.hair=true
    for i=0,o.bare and -1 or 12 do
      local u,d=i/12,i%2==0 and 1 or -1
      local x,z=-2.8+(nx+1)*u,nz*u+nr*(1.28-.28*u)*.9
      bond(s,NECK,x,d*.3,z,MANE,x-1.2,d*nr*(1.02-.2*u),z-3.6+i%3*.5,1.28,.36,fire and (i%3==0 and 0xffc93c or 0xff6a24) or i%4==3 and (o.crest2 or c) or crest,light)
    end
    s.node=SKULL
    if not o.bare then limb(s,hr*.05,0,hr*.82,hr*1.05,hr*.12,hr*.42,hr*.32,hr*.12,fire and 0xffc93c or crest,light) end
  end
  -- Tail.
  local tc=o.tailc or c
  local q=known(tails,tail,'kind of tail')
  if q[1] then
    m.links,m.link,m.droop,m.curl=q[1],q[2]*L*(get('tailk') or 1),q[3],q[4]
    m.tx,m.tz,m.tr=-R*.92*hind,rump+R*.3*hind,tail=='bush' and R*.5 or tail=='cow' and lr*1.05 or .75
  end
  if tail=='hair' then
    m.broom=true
    m.tx,m.tz,m.tr=-R*.95*hind,rump+R*.5*hind,1.7
    for j=-2,o.bare and -3 or 2 do
      local hue=fire and (j%2==0 and 0xffc93c or 0xff6a24) or o.mane2 or crest
      bond(s,RUMP,m.tx+.4,0,m.tz,BRUSH,j*.25,j*.53,0,.93,.88,hue,light)
      bond(s,BRUSH,j*.25,j*.53,0,BRUSH+1,j*.25,j*.53,j*.7,.94,.22,hue,light)
    end
  elseif tail=='tuft' then s.node=RUMP egg(s,-bx*.96,0,bh+bz*.34,R*.32,R*.3,R*.42,o.tailc or bone)
  elseif tail=='stub' then s.node=RUMP egg(s,-bx*.92,0,bh+bz*.2,R*.24,R*.2,R*.26,o.tailc or c)
  elseif q[1] then
    local n=q[1]
    for i=0,n-1 do
      local r1,r2,col
      if tail=='bush' then r1,r2,col=R*(i==0 and .32 or i==1 and .52 or .4),i==2 and .22 or R*(i==0 and .52 or .4),i==1 and dark or i==2 and (o.tip or belly) or tc
      else
        local r=tail=='cow' and lr*.5 or R*.27
        r1,r2,col=r*(1-i*.12),r*(.88-i*.12),tc
      end
      if i==0 then bond(s,RUMP,m.tx+.4,0,m.tz,BRUSH,0,0,0,r1,r2,col) else bond(s,BRUSH+i-1,0,0,0,BRUSH+i,0,0,0,r1,r2,col) end
    end
    if tail=='cow' or o.tailEnd then s.node=BRUSH+n-1 egg(s,0,0,0,lr*.7,lr*.7,lr*1.05,o.tailEnd or crest,light) end
  end
  -- A light saddle: the blanket with its border, the seat and the rise behind it, the girth, two stirrups, a ring around the nose and
  -- the reins. top is the height of the back. The reins end on nodes of their own, because a rider takes them into his hands.
  local wide=R*w
  local top,out=wide*(o.back and 1.16 or 1)+(rump+hump*.5)*.5,wide+(o.fur or 0)*R*.16
  if o.saddle then
    local strap=o.strap or 0x2c1a18
    local rein=o.reins or strap
    m.tack=true
    s.node=TRUNK
    egg(s,-.6,0,top*.15,L*.86,out+.8,top*.94,o.trim or 0xe0a83c)
    egg(s,-.6,0,top*.26,L*.71,out+.96,top*.87,o.cloth or 0x8a2f3a)
    egg(s,-.6,0,top-.2,2.9,R*.6,1.25,o.saddle)
    egg(s,-3.3,0,top+.6,.75,R*.56,1.5,o.saddle)
    egg(s,1.6,0,-R*.06,.55,out+.55,wide*1.06,strap)
    for i=0,1 do bond(s,TRUNK,.3,(1-2*i)*(out+.7),top*.4,STIRRUP+i,0,0,0,.32,.62,strap) end
    local e=hr*(k2[1]+k2[2])*.55
    s.node=SKULL egg(s,(hr*.7+nose)*.5,0,(drop-hr*.2)*.5,.5,e,e*1.04,rein)
    for i=0,1 do
      local d=1-2*i
      bond(s,SKULL,nose-hr*.3,d*hr*k2[2]*1.1,drop,NECK,nx*.34,d*nr*1.24,nz*.34+nr*.3,.34,.32,rein)
      bond(s,NECK,nx*.34,d*nr*1.24,nz*.34+nr*.3,REIN+i,0,0,0,.32,.34,rein)
    end
  end
  if o.more then o.more(s,m) end
  -- The hero puts an armour on his steed. A field tells it, because a new function cannot go to the thread of worker.lua.
  if o.plated then Plates.bard(s,o) end
  if jit and o.moves then jit.off(o.moves) end
  -- flat brings the neck in line with the back, and sag is the bend that lays the head of a dead animal on the ground.
  local width=max(ay,by,R*(.5+.62*hind),R*.62+lr*1.5,ay*.78+(o.fur or 0)*R*.55,o.saddle and out+1.2 or 0)
  m.flat,m.sag=atan2(nz,nx)-.15,math.asin(max(0,min(.6,(width-hr*(m.cheek or o.horn=='ram' and 1.3 or 1.1))/math.sqrt(nx*nx+nz*nz))))
  -- flank is the height of the root when the body lies on its side.
  m.flank=width-m.z*cos(pi*.48)
  -- The places that the head and the body take in the movements.
  m.nose,m.drop=nose+hr*.3,drop-hr*.2
  m.lie=.2-min(ah-az,bh-bz)
  m.breast,m.croup,m.chin=az-ah+.1,bz-bh+.1,nose-hr*.4
  -- A rider sits on the middle of the back. saddle tells how he follows it.
  m.seat,m.saddle={TRUNK,-.8,0,top+1.8},get('seat')
  -- room is the way from the chest to the ground, and toe the length of the foot in front of its joint.
  m.room=m.z-m.lie
  m.toe=hoof and .95*hoof/2.5+1.28*lr or 1.86*lr+(get('claws') and 1.4 or 0)
  m.gf=hoof and .95 or .5
  m.gn,m.gl,m.gp=reach(m,m.z,m.gf,.5)
  -- A tired animal lets its head hang. On short legs, the nose comes almost to the ground.
  -- 1 for legs that are short beside a thick chest, and 0 for long ones. Short legs reach farther out, so the chest does not hide them.
  m.short=max(0,min(1,(2.2-m.leg4/m.R)/.6))
  m.tired=dip(m,m.z,m.hump,m.gf*.75,max(.6,m.z*.5-2.6),1+(m.gl-1)*.8,m.gp*.8)
  m.ln=dip(m,m.lie,0,.12,1.4,1.4,0)
  -- A kneeling animal rests on the wrists of the front legs.
  local U=m.upper
  m.bow=math.asin(max(0,min(.7,(m.z-max(.9*U+lr,az-ah+.2))/(2*m.hip))))
  m.bowx=(.43*U-m.lower)/m.leg4
  -- It lowers its head almost to the ground, and a long neck stays higher. Short legs give a small bow, so the croup of such an animal rises more.
  m.rise=max(0,.32-m.bow)*.9
  m.kn=dip(m,m.z,m.hump*.4,.6,m.z*.1+max(0,nz-2)*.55,1.12,m.bow+m.rise)
  -- A sitting animal keeps the front legs straight. A boar has short legs, so prop lifts its shoulders for a clear slope of the back.
  local ground=max(R*.98,bz-bh)
  m.sit=math.asin(max(0,min(.75,(m.z-ground)/(2*m.hip))))
  m.prop=0
  if m.haunches then m.sit=max(m.sit,.38) m.prop=max(0,ground+2*m.hip*sin(m.sit)-m.z) end
  -- An animal with short legs sits upright. squat brings its croup down to the ground.
  local up=1.02
  m.up=not hoof and m.sit<.3 and up
  m.squat=math.sqrt((bx*sin(up))^2+(bz*cos(up))^2)-bh*cos(up)+(L*.6-m.hip)*sin(up)-m.z+.1
end

-- Movements. Each one adds to the controls q, and moveBeast then places the nodes once.
--   x, y, z       The shift of the trunk.
--   pitch, yaw, roll    The turn of the trunk. tip turns it around the hips at -1 or around the shoulders at 1.
--   neck, side    The bend of the neck down and to the left. long is its length.
--   face, turn, tilt    The pitch of the head in the world, and its turn and tilt on the neck.
--   jaw, ear      1 opens the mouth and lays the ears back.
--   tail, wag     The lift of the tail and its turn to the left. limp takes the bend out of it.
--   sink          1 brings the neck down from the hump to the chest.
--   curl          The back bends up. heave makes the sides wide and narrow. shut closes the eyes.
local q={}
-- For each leg: the shift of its foot on the ground, forward and to the outside in leg lengths, and the height above it.
local ahead,wide,high={},{},{}
-- free lifts a leg to a place relative to its hip. fold shortens its upper part.
local free,fx,fy,fz,fold={},{},{},{},{}
-- used tells that a movement changed the controls, so the next pose clears them.
local used=true
local function clear()
  q.x,q.y,q.z,q.pitch,q.yaw,q.roll,q.neck,q.side,q.long,q.face,q.turn,q.tilt,q.jaw,q.ear,q.tail,q.wag,q.limp,q.sink,q.curl,q.shut,q.heave=0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0
  for l=1,4 do ahead[l],wide[l],high[l],free[l],fx[l],fy[l],fz[l],fold[l]=0,0,0,0,0,0,0,0 end
end
local function ease(x) x=max(0,min(1,x)) return x*x*(3-2*x) end
-- Rise until a, stay until b and go back until the end.
local function swell(u,a,b) return u<a and ease(u/a) or u>b and ease((1-u)/(1-b)) or 1 end
local function tip(m,a,at)
  local v=at*m.hip
  q.pitch=q.pitch+a
  q.x,q.z=q.x+v*(1-cos(a)),q.z+v*sin(a)
end
local function lift(l,w,x,z,y)
  free[l],fx[l],fz[l],fy[l]=free[l]+w,fx[l]+w*x,fz[l]+w*z,fy[l]+w*(y or 0)
end
local function step(a,b,x,y) ahead[a],ahead[b]=ahead[a]+x,ahead[b]+x if y then wide[a],wide[b]=wide[a]+y,wide[b]+y end end

-- The normal blows. w, h and f are the weights of the rise, the blow and the way back.
function blows.bite(m,w,h,f)
  -- The body leans back, and then it jumps forward with both front feet above the ground.
  tip(m,-.06*w-.05*h+.05*f,-1)
  q.x=q.x+m.L*(-.2*w+.36*h+.12*f)
  q.z=q.z-m.room*(.3*w+.14*h+.1*f)
  q.neck=q.neck-.36*w+.4*h+.2*f
  q.face=q.face-.2*w+.1*h+.08*f
  q.long=q.long-.06*w+.2*h
  q.jaw=max(q.jaw,.95*w,h*(1-h)*3.6)
  q.ear=max(q.ear,w,h)
  q.side=q.side+.5*f*(1-f)
  q.tail=q.tail+.3*(w+h)
  step(1,2,.08*w-.12*h) step(3,4,.06*w+.2*f)
  lift(3,.9*h,.46,-.7) lift(4,.9*h,.34,-.78)
end
function blows.butt(m,w,h,f)
  q.x=q.x+m.L*(-.16*w+.22*h+.1*f)
  q.z=q.z-m.leg4*(.08*w+.02*h)
  tip(m,.07*w-.08*h,-1)
  q.neck=q.neck+.5*w+.1*h-.12*f
  q.face=q.face+.62*w+.2*h-.1*f
  q.ear=max(q.ear,w,h)
  step(3,4,-.06*w+.14*h+.06*f)
end
function blows.paw(m,w,h,f)
  -- The paw rises beside the head and comes down across the front.
  tip(m,-.4*w+.1*h+.05*f,-1)
  q.x=q.x+m.L*(-.06*w+.2*h+.1*f)
  q.z=q.z-m.leg4*(.06*w+.1*h+.04*f)
  q.yaw=q.yaw-.16*w+.2*h+.07*f
  q.roll=q.roll-.12*w+.08*h
  q.neck=q.neck+.12*w+.16*h+.06*f
  q.face=q.face-.12*w+.14*h
  q.side=q.side+.34*w+.16*h
  q.jaw=max(q.jaw,.9*w,.6*h)
  q.ear=max(q.ear,w,h)
  lift(4,w,.5,.42,-.5)
  lift(4,h,.98,-.6,.42)
  lift(4,f*.5,.5,-.8,.35)
  step(1,2,.08*w)
end

local acts={}
local names={'flinch','roar','heavy','pounce','rear','kick','kneel','charge','howl','sit','lie','graze','look','shake','sniff','scratch','leap','stomp','sweep','breath'}
-- k is the weight of a movement and u its progress.
function acts.flinch(m,k,u)
  local a=k*(1-ease((u-.35)/.65))
  tip(m,-.17*a,-1)
  q.x=q.x-m.L*.12*a
  q.neck,q.face,q.side=q.neck-.5*a,q.face-.4*a,q.side+.4*a
  q.jaw,q.ear,q.tail=.55*a,a,-.4*a
  lift(3,.9*a,.22,-.62)
end
function acts.roar(m,k,u)
  local a,b=k*swell(u,.16,.82),k*(1-ease((u-.1)/.12))
  local shake=sin(u*TAU*13)*a
  tip(m,-.12*a+.06*b,-1)
  q.x=q.x+m.L*(.05*a-.08*b)
  q.y=q.y+.14*shake
  q.neck=q.neck-.34*a+.25*b
  q.face=q.face-.42*a+.05*shake
  q.long=q.long+.1*a
  q.jaw,q.ear,q.tail=a*(.92+.08*shake),a,.5*a
  step(3,4,.1*a,.14*a)
  step(1,2,-.06*a,.08*a)
end
-- An animal without a time for its blow gets one at 45 percent of the movement.
local function parts(u,w,h,f)
  if w+h+f>0 then return w,h,f end
  if u<.38 then return ease(u/.26),0,0 elseif u<.45 then local v=ease((u-.38)/.07) return 1-v,v,0
  elseif u<.55 then local v=ease((u-.45)/.1) return 0,1-v,v end
  return 0,0,1-ease((u-.55)/.45)
end
function heavy.rise(m,w,h,f,u)
  local bear=not m.hoof
  tip(m,(bear and -1.16 or -.98)*w+.14*h+.07*f,-1)
  q.x=q.x+m.L*(-.1*w+.12*h+.06*f)
  q.z=q.z-m.leg4*((bear and .16 or .06)*w+.16*h+.1*f*(.6+.4*cos(u*60)))
  q.neck=q.neck+(bear and .38 or .5)*w+.2*h+.12*f
  q.face=q.face+(bear and -.3 or .3)*w+.3*h+.14*f
  q.jaw,q.ear,q.long=max(bear and w or .3*w,.6*h,.25*f),max(w,h),q.long+(bear and .4 or 0)*w
  q.curl=q.curl-.3*w+.5*h
  step(1,2,.12*w)
  -- A bear spreads its arms, so that its claws and its open mouth are in view.
  if bear then lift(3,w,.5,.2,-.42) lift(4,w,.54,.34,-.46) else lift(3,w,.6,-.02) lift(4,w,.5,-.3) end
  step(3,4,.3*h+.16*f,.06*h)
end
function heavy.gore(m,w,h,f,u)
  tip(m,.14*w-.2*h-.05*f,-1)
  q.x=q.x+m.L*(-.16*w+.24*h+.1*f)
  q.z=q.z-m.leg4*(.1*w-.04*h)
  q.neck=q.neck+min(.8,m.gn*.8)*w-.62*h-.2*f
  q.face=q.face+.75*w-.75*h-.25*f
  q.side=q.side+.24*f*sin((1-f)*9)
  q.ear=max(w,h)
  q.tail=q.tail+.5*w+.6*h
  step(1,2,-.1*w-.1*h)
  step(3,4,.02*w+.1*h)
  lift(4,.7*h,.3,-.55) lift(3,.4*h,.2,-.72)
end
function heavy.pull(m,w,h,f,u)
  -- The animal bends low, jumps at the prey and drags it back.
  tip(m,.12*w-.16*h+.14*f,-1)
  q.x=q.x+m.L*(-.24*w+.42*h-.08*f)
  q.z=q.z-m.room*(.6*w+.06*h+.34*f)
  q.neck=q.neck-.3*w+.42*h+.42*f
  q.face=q.face-.2*w+.16*h+.25*f
  q.long=q.long+.2*h
  q.jaw,q.ear=max(w,h*(1-h)*3.6,.14*f),max(w,h,f)
  -- The jaws hold the prey, and the head shakes it.
  local s=sin(u*TAU*7)*f
  q.side,q.tilt,q.yaw=q.side+.7*s,q.tilt+.45*s,q.yaw-.08*s
  q.tail,q.curl=q.tail+.7*w+.5*h,q.curl+.5*w-.5*h
  step(1,2,.14*w-.16*h-.05*f) step(3,4,-.04*w+.3*f,.16*f)
  lift(3,h,.6,-.56) lift(4,h,.5,-.66)
end
function heavy.claw(m,w,h,f)
  tip(m,-.62*w+.12*h+.06*f,-1)
  q.x=q.x+m.L*(-.06*w+.2*h+.1*f)
  q.z=q.z-m.leg4*(.1*w+.12*h+.06*f)
  q.yaw=q.yaw-.2*w+.24*h+.08*f
  q.neck=q.neck+.2*w+.2*h+.08*f
  q.face=q.face-.12*w+.2*h
  q.side=q.side+.36*w+.3*h
  q.jaw,q.ear=max(q.jaw,w,.8*h,.3*f),max(w,h)
  lift(4,w,.36,.34,-.45) lift(3,w,.42,-.4)
  lift(4,h,.95,-.66,.4)
  lift(4,.4*f,.6,-.85,.25)
  q.tail=q.tail+.6*w
end
function acts.heavy(m,k,u,w,h,f)
  w,h,f=parts(u,w,h,f)
  heavy[m.heavy](m,w*k,h*k,f*k,u)
end
-- A deep bend and a long jump. air is 1 while the body is above the ground.
function acts.pounce(m,k,u,w,h,f,air)
  w,h,f=parts(u,w,h,f)
  w,h,f=w*k,h*k,f*k
  local g=w*(1-air)
  local a=(w+h)*air
  q.z=q.z-m.room*(.76*g+.45*h*(1-air)+.3*f)
  q.x=q.x+m.L*(-.16*g+.06*h)
  tip(m,.08*g-.3*w*air+.16*h+.05*f,-1)
  q.neck=q.neck+.34*g+.1*w*air+.2*h+.1*f
  q.face=q.face+.05*g-.12*w*air+.15*h
  -- A hunter jumps at its prey with an open mouth.
  if m.hoof then q.jaw=.2*(w+h) else q.jaw=max(.35*g,.95*w*air,h*(1-h)*3) end
  q.ear=max(w,h)
  q.tail=q.tail+.3*g+.9*w*air
  q.curl=q.curl+.7*g-.6*w*air
  step(1,2,.16*g) step(3,4,-.04*g+.18*h+.1*f)
  lift(3,a,.8*w+.5*h,-.36*w-.7*h) lift(4,a,.7*w+.42*h,-.5*w-.78*h)
  lift(1,a,-.72*w-.2*h,-.56*w-.62*h) lift(2,a,-.62*w-.1*h,-.66*w-.66*h)
end
acts.leap=acts.pounce
-- Up on the hind legs, and the front legs beat the air.
function acts.rear(m,k,u,w,h,f)
  local up=w+h+f>0 and k*w or k*swell(u,.24,.7)
  local down=k*h
  tip(m,(m.hoof and -1 or -1.1)*up+.1*down+.05*k*f,-1)
  q.x=q.x-m.L*.1*up
  q.z=q.z-m.leg4*(.06*up+.14*down)
  local r=m.short
  q.neck,q.face=q.neck+(.5-.25*r)*up+.15*down,q.face+(m.hoof and .25 or -.25)*up+.2*down
  q.jaw,q.ear=.45*up,.7*up
  q.tail=q.tail-.2*up
  step(1,2,.1*up)
  local a=u*TAU*3
  local s,c=sin(a),cos(a)
  local out=m.hoof and 0 or -.26
  local ax,az=.55+.3*r,-.18-.2*r
  lift(3,up,ax+.2*s,az+.2*c,out) lift(4,up,ax-.2*s,az-.2*c,out)
  step(3,4,.15*down)
end
-- The hind feet push the croup up, stay out behind the body for a moment and come down slowly.
function acts.kick(m,k,u,w,h,f)
  w,h,f=parts(u,w,h,f)
  local out=ease((h+f-.3)/.5)*k
  w,f=w*k,f*k
  tip(m,-.1*w+.44*out+.1*f,1)
  q.x=q.x+m.L*(.1*w-.05*out)
  q.z=q.z-m.leg4*(.14*w+.03*out)
  q.neck,q.face=q.neck+.42*w+.2*out,q.face+.3*w+.42*out
  q.side,q.ear,q.jaw=.35*w,max(w,out),.3*h*k
  q.tail,q.curl=q.tail+.5*w+1.1*out,q.curl+.7*w-.5*out
  step(1,2,.2*w) step(3,4,-.05*w+.08*out)
  lift(1,out,-1.02,.1) lift(2,out,-.96,-.06)
end
function acts.kneel(m,k)
  k=ease(k)
  tip(m,m.bow*k,-1) tip(m,m.rise*k,1)
  q.neck,q.face,q.long,q.sink=q.neck+m.kn*k,q.face+.6*k,q.long+.12*k,.6*k
  q.ear,q.tail=.7*k,-.3*k
  ahead[3],ahead[4]=ahead[3]+m.bowx*k,ahead[4]+(m.bowx+.04)*k
  step(1,2,.05*k,.05*k)
end
-- One front leg scrapes the ground. The foot goes forward in the air and back on the ground. v counts the strokes.
local function scrape(a,v)
  v=v-floor(v)
  ahead[4]=ahead[4]+(v<.45 and -.34+.72*ease(v/.45) or .38-.72*(v-.45)/.55)*a
  high[4]=high[4]+(v<.45 and .22*sin(pi*v/.45) or 0)*a
end
-- A tired animal. The head hangs low, the paws stand apart and the sides heave.
local function pant(m,a,u)
  local breath=sin(u*TAU*9)
  tip(m,m.gp*.8*a,-1)
  q.neck,q.long,q.face=q.neck+(m.tired+.05*breath)*a,q.long+(m.gl-1)*.8*a,q.face+m.gf*.75*a
  q.jaw,q.ear,q.heave=max(q.jaw,(.55+.25*breath)*a),max(q.ear,.5*a),breath*a
  step(1,2,-.04*a,.16*a) step(3,4,.06*a,.18*a)
end
-- The movements that make an animal tired, when more than a third of their time is left after the blow.
local hard={heavy=true,pounce=true,leap=true,rear=true,stomp=true}
-- A charge with a time shows three parts. The animal scrapes the ground, then it runs, and then it stands with a low head and pants.
-- The weights of the blow tell the parts from each other, because the key of a picture has a place for them.
function acts.charge(m,k,u,w,h,f,hop,gait)
  local horn=m.heavy=='gore'
  local still=u<1 and k*(1-gait) or 0
  local before,after=still*w,still*ease(f*8)
  k=k-after
  tip(m,.06*k,-1)
  q.z=q.z-m.leg4*.05*k
  q.neck,q.face,q.long=q.neck+(horn and min(.55,m.gn*.6) or .1)*k,q.face+(horn and .55 or .02)*k,q.long+(horn and 0 or .14)*k
  q.ear,q.tail,q.jaw=k,q.tail+.5*k,max(q.jaw,horn and 0 or .35*k)
  if before>0 then
    -- The body rocks with each stroke of the leg.
    local v=u*6.4
    local beat=sin(v*TAU)
    scrape(1.5*before,v)
    tip(m,(.1+.06*beat)*before,-1)
    q.x,q.neck=q.x-m.L*(.12+.05*beat)*before,q.neck-.13*beat*before
  end
  if after>0 then pant(m,after,u) end
end
-- An animal with paws sits down to howl. One with hoofs stays on its feet and calls.
function acts.howl(m,k,u)
  local a=k*swell(u,.24,.84)
  local call=sin(u*TAU*9)*a
  tip(m,m.hoof and -.07*a or -m.sit*.6*a,1)
  q.neck,q.face,q.long=q.neck-(m.hoof and .26 or .42)*a,q.face-(m.hoof and .72 or 1.02)*a,q.long+.16*a
  q.jaw,q.ear,q.tail=(m.hoof and .7 or .5)*a+.05*call,.9*a,(m.hoof and .3 or -.3)*a
  if m.hoof then step(3,4,.12*a,.06*a) q.side=q.side+.05*call else step(1,2,.28*a,.1*a) end
end
local function rest(m,k,sleep)
  local hoof=m.hoof
  q.z=q.z+(m.lie-m.z)*k
  for l=1,4 do
    fold[l]=fold[l]+(l<3 and .34 or hoof and .2 or 0)*k
    wide[l]=wide[l]+(l<3 and .34 or .2)*m.R/m.leg4*k
  end
  local jx=hoof and .5 or .4
  ahead[1],ahead[2]=ahead[1]+jx*k,ahead[2]+(jx+.05)*k
  if hoof then ahead[3],ahead[4]=ahead[3]-.12*k,ahead[4]-.04*k else ahead[3],ahead[4]=ahead[3]+.55*k,ahead[4]+.62*k end
  q.neck=q.neck+(sleep*m.ln-(1-sleep)*.1)*k
  q.face,q.long,q.sink=q.face+sleep*.12*k,q.long+.4*sleep*k,sleep*k
  q.ear=max(q.ear,.4*sleep*k)
  q.wag,q.limp=q.wag+(m.broom and .25 or .9)*k,k
end
function acts.lie(m,k) k=ease(k) rest(m,k,1) q.shut=k end
function acts.sit(m,k,u)
  k=ease(k)
  -- As a short movement, the animal sits down, looks to both sides and stands up again.
  if u<1 then
    k=k*swell(u,.16,.86)
    local a=k*sin(TAU*max(0,min(1,(u-.18)/.66)))
    q.side,q.turn=q.side+.3*a,q.turn+.6*a
  end
  if m.hoof and not m.haunches then return rest(m,k,0) end
  if m.up then
    -- The hind legs point forward, and the front paws hang.
    tip(m,-m.up*k,-1)
    q.z=q.z+m.squat*k
    q.neck,q.face=q.neck+.62*k,q.face+.06*k
    ahead[1],ahead[2]=ahead[1]+1.25*k,ahead[2]+1.2*k
    wide[1],wide[2]=wide[1]+.34*k,wide[2]+.34*k
    lift(3,k,.42,-.3) lift(4,k,.46,-.26)
    return
  end
  tip(m,-m.sit*k,1)
  q.z=q.z+m.prop*k
  q.neck,q.face=q.neck+m.sit*.55*k,q.face-.04*k
  step(1,2,.42*k,.3*m.R/m.leg4*k)
  fold[1],fold[2]=.3*k,.3*k
  fold[3],fold[4]=-m.prop/m.upper*k,-m.prop/m.upper*k
  -- The tail lies around the body.
  q.wag,q.limp=.95*k,k
end
function acts.graze(m,k,u)
  local a=k*swell(u,.2,.8)
  tip(m,m.gp*a,-1)
  q.long=q.long+(m.gl-1)*a
  q.neck=q.neck+m.gn*a+.03*a*sin(u*TAU*5)
  q.face=q.face+m.gf*a+.06*a*sin(u*TAU*9)
  q.side=q.side+.2*a*sin(u*TAU*1.5)
  q.jaw=max(0,.16*a*sin(u*TAU*9))
  if m.hoof then ahead[3],ahead[4]=ahead[3]+.14*a,ahead[4]-.1*a else step(3,4,-.24*a,.06*a) end
end
function acts.sniff(m,k,u)
  local a=k*swell(u,.22,.8)
  tip(m,m.gp*a*.9,-1)
  q.long=q.long+(m.gl-1)*a
  q.neck=q.neck+(m.gn-.06)*a+.035*a*sin(u*TAU*8)
  q.face=q.face+m.gf*a+.05*a*sin(u*TAU*12)
  q.side=q.side+.34*a*sin(u*TAU*1.5)
  q.ear=-.2*a
  step(3,4,(m.hoof and -.1 or -.24)*a,.06*a)
  q.tail=q.tail+.2*a
end
function acts.look(m,k,u)
  local a=max(-1,min(1,1.7*sin(u*TAU)))*k
  local b=k*swell(u,.2,.8)
  q.side,q.turn=q.side+.5*a,q.turn+.5*a
  q.neck,q.face=q.neck-.14*b,q.face-.05*b
  q.ear=-.3*b
end
-- The coat shakes from the head to the tail.
function acts.shake(m,k,u)
  local s=u*TAU*6
  local a,b,c=swell(min(1,u*1.9),.2,.6),swell(max(0,min(1,u*1.7-.25)),.25,.65),swell(max(0,min(1,u*1.7-.6)),.25,.7)
  q.turn,q.tilt=q.turn+.3*a*sin(s)*k,q.tilt+.55*a*sin(s)*k
  q.neck,q.face=q.neck+.18*k,q.face+.16*k
  q.ear=.5*a*(1+sin(s*2))*k
  q.y=q.y+.14*m.R*b*sin(s-1)*k
  q.roll,q.yaw=q.roll+.2*b*sin(s-1)*k,q.yaw+.07*c*sin(s-1.8)*k
  q.wag=q.wag+.8*c*sin(s-2.6)*k
  q.z=q.z-m.leg4*.04*k
  step(3,4,0,.08*k)
end
function acts.scratch(m,k,u)
  local a=k*swell(u,.16,.86)
  scrape(a,u*3.5)
  tip(m,.05*a,-1)
  q.x=q.x-m.L*.05*a
  q.neck,q.face=q.neck+.38*a,q.face+.4*a
  q.ear,q.tail=.6*a,q.tail+.3*a
end
function acts.stomp(m,k,u,w,h,f)
  w,h,f=parts(u,w,h,f)
  w,h,f=w*k,h*k,f*k
  tip(m,-.5*w+.1*h+.05*f,-1)
  q.x=q.x+m.L*(-.04*w+.06*h)
  q.z=q.z-m.leg4*(.04*w+.14*h+.07*f)
  q.neck,q.face=q.neck+.3*w+.18*h,q.face+.1*w+.2*h
  q.ear,q.jaw=max(w,h),.4*w
  local r=.45*m.short
  lift(3,w,.4+r,-.34-.2*r) lift(4,w,.44+r,-.24-.2*r)
  step(3,4,.12*h+.06*f)
end
-- A wide blow from the left to the right. A bear and a cat use a paw, a wolf its teeth, and the other ones the head.
function acts.sweep(m,k,u,w,h,f)
  w,h,f=parts(u,w,h,f)
  w,h,f=w*k,h*k,f*k
  q.ear,q.wag=max(w,h),q.wag-.6*w+.8*h
  if m.strike=='paw' then
    tip(m,-.5*w-.3*h-.04*f,-1)
    q.x,q.z=q.x+m.L*(-.05*w+.18*h+.1*f),q.z-m.leg4*(.1*w+.08*h+.05*f)
    q.yaw,q.roll=q.yaw+.36*w-.44*h-.2*f,q.roll+.14*w-.1*h
    q.neck,q.face,q.side=q.neck+.3*w+.3*h+.08*f,q.face-.08*w+.08*h,q.side-.14*w+.2*h
    q.jaw=max(w,.6*h)
    lift(3,w,.26,.24,-.85) lift(3,h,1.02,-.34,.75) lift(3,.7*f,.6,-.75,.65)
    step(1,2,.1*w-.04*h,.12*(w+h))
    return
  end
  local bite=m.strike=='bite'
  q.y=q.y+m.R*(.35*w-.5*h-.16*f)
  q.z=q.z-m.leg4*(.14*w+.1*h+.04*f)
  q.yaw=q.yaw+.36*w-.42*h-.14*f
  q.side,q.turn=q.side+.75*w-.8*h-.3*f,q.turn+.3*w-.34*h
  if bite then
    q.x,q.long=q.x+m.L*(-.12*w+.2*h+.06*f),q.long+.2*h
    q.neck,q.face,q.jaw=q.neck+.24*w+.36*h+.1*f,q.face+.08*w+.14*h,max(w,h*(1-h)*3.6)
    lift(3,.8*h,.4,-.7,.1) lift(4,.8*h,.36,-.66,-.4)
  else
    -- The low head points the horns at the foe.
    q.neck,q.face,q.tilt=q.neck+min(.7,m.gn*.7)*(w+h)+.14*f,q.face+.62*w+.66*h+.16*f,q.tilt+.16*w-.2*h
  end
  step(1,2,0,.1*(w+h)) step(3,4,.04*(w+h),.14*(w+h))
end
function acts.breath(m,k,u,w,h,f)
  w,h,f=parts(u,w,h,f)
  local a=k*max(h,min(1,f*2.4))
  w=w*k
  tip(m,-.1*w+.07*a,-1)
  q.x=q.x+m.L*(-.1*w+.08*a)
  q.z=q.z-m.leg4*(.02*w+.12*a)
  q.neck,q.long=q.neck-.4*w+.26*a,q.long+.14*a
  q.face=q.face-.25*w+.05*a+.03*sin(u*TAU*16)*a
  q.jaw,q.ear=max(.2*w,a),max(w,a)
  step(3,4,.12*a,.12*a)
end
if jit then for _,t in ipairs{blows,heavy,acts} do for _,f in pairs(t) do jit.off(f) end end end

local function moveBeast(s,p)
  local m=s.m
  local L,R,leg,hip=m.L,m.R,m.leg4,m.hip
  local t,gait,run,time,fall=p.step,p.pace*(1-p.fall),min(2,p.run),p.time,p.fall
  if m.jump then run=2 end
  local g=run<1 and 0 or 1
  local u=run-g
  -- The weight of each gait.
  local slow,mid,fast=max(0,1-run),1-abs(run-1),max(0,run-1)
  local breath=sin(TAU*time)*(1-gait)*(1-fall)
  if used then clear() end
  -- A walk and a trot rise twice in each stride. A gallop rises once, when no foot touches the ground.
  local wave=TAU*t
  q.z=leg*gait*(slow*(-.035-.012*cos(2*wave-1))+mid*(-.05-.035*cos(2*wave-2.6))+fast*(-.07+.075*m.spring*cos(wave-5.4)))
  local pitch=gait*(slow*.012*sin(2*wave)+mid*.015*sin(2*wave+1)+fast*.135*(.5+.5*m.spring)*sin(wave-1.1))
  -- The back of a runner bends: the hind legs reach under the body while the body flies.
  q.curl=gait*fast*m.arch*cos(wave-5.6)
  -- The neck balances the front legs.
  local nod=gait*(slow*.085*sin(2*wave+2.6)+mid*.02*sin(2*wave)-fast*.12*sin(wave-1.5))
  if m.hair then nod=nod+gait*(.05*mid+.2*fast) end
  q.pitch,q.neck,q.face=pitch,nod,.3*nod+.4*pitch
  local w,h,f,k=p.wind,p.hit,p.follow,p.k
  local act=p.act and (m.acts and m.acts[p.act] or acts[p.act])
  used=act~=nil or w+h+f>0 or p.turn~=0 or fall>0
  if act then
    act(m,k,p.u,w,h,f,p.hop or 0,gait)
    -- The rest after a big blow is the chance of the hero, so the animal shows it.
    if f>0 and (p.at or 1)<.64 and hard[p.act] then pant(m,k*(1-gait)*min(ease((1-h-f)*6),ease(f*8)),p.u) end
    -- A long warning is not still. The weight goes from side to side above the paws, the sides heave and the tail moves.
    if w>0 and act~=acts.charge then
      local a,v=w*k*(1-(p.hop or 0)),p.u*TAU*5
      local s=sin(v)*a
      q.y,q.roll,q.side,q.heave=q.y+.16*R*s,q.roll-.03*s,q.side+.07*s,s
      q.neck,q.wag=q.neck+.05*sin(v-1)*a,q.wag+.35*sin(v-1.5)*a
    end
  elseif w+h+f>0 then blows[m.strike](m,w,h,f) end
  -- A turn on the spot. The feet move along a circle around the middle of the body.
  local turn=p.turn or 0
  local on,round=1,0
  if turn~=0 then
    -- turn is above 0 to the right. round is above 0 to the left, like each yaw.
    on,round=cos(turn),-sin(turn)
    q.side,q.turn=q.side+.3*round,q.turn+.15*round
    q.wag=q.wag-.3*round
  end
  if fall>0 then
    -- The legs give way, and then the body falls on its side.
    q.z,q.jaw,q.tilt=q.z-m.room*.62*sin(pi*fall),max(q.jaw,.3*fall),q.tilt-m.horns*fall
    -- The neck lies in line with the back, and the head sinks to the ground.
    local sag=m.sag*fall*fall
    q.neck,q.face,q.side,q.turn=q.neck+m.flat*fall,q.face+.12*fall,q.side-sag,q.turn+sag
    joint(ROOT,ROOT,0,m.z*.55*fall,m.flank*fall,0,0,pi*.48*fall*fall)
  end
  if m.jump and gait>0 then
    -- A rabbit flies twice in one stride: after the push of the hind legs and after the push of the front legs.
    local v=t<.5 and (t-.2)/.22 or (t-.74)/.26
    if v>0 and v<1 then joint(ROOT,ROOT,0,0,leg*gait*(t<.5 and 3.4 or 1.4)*v*(1-v),0,0,0) end
  end
  local P,Y,curl=q.pitch,q.yaw,q.curl
  local cp,sp,cy,sy=cos(P),sin(P),cos(Y),sin(Y)
  local x,y,z=q.x,q.y,m.z+.18*breath+q.z
  -- The body gives way below a rider who comes into the saddle, and it leans to the side on which he climbs.
  local rolls=q.roll
  if (p.load or 0)+abs(p.pull or 0)>0 then z,rolls=z-m.leg4*.1*p.load,rolls+.07*p.pull end
  -- The chest and the croup stay above the ground.
  if fall==0 then z=max(z,m.breast*cp+L*.55*sp,m.croup*cp-L*.6*sp) end
  -- A heavy animal rolls from side to side, and a little of it stays in a run.
  local sway=gait*(slow+max(0,m.rolls-1)*.4*(mid+fast))*m.rolls
  joint(TRUNK,ROOT,x,y,z,Y+sway*.03*sin(wave),P,rolls+sway*.035*sin(wave+.6))
  joint(RUMP,TRUNK,-L*.6+curl*.7,0,-abs(curl)*.35,-.12*round,-curl*.12,0)
  joint(FRONT,TRUNK,L*.55-curl*.3,0,.12*breath,.12*round,curl*.1,0)
  local bend4=P+q.neck+.015*breath
  local base=m.hump*(1-q.sink)+R*.3
  joint(NECK,TRUNK,L*.7-curl*.4+q.sink*m.hump*.6,0,base,q.side,q.neck+.015*breath,0)
  -- The head and the open jaw stay above the ground.
  local hr,ca,sa=m.hr,cos(bend4),sin(bend4)
  local sx,sz=m.nx*q.long,m.nz*q.long+.12*breath
  local low=z-L*.7*sp+base*cp-sx*sa+sz*ca
  low=min(low-hr,low-m.nose*sin(q.face)+m.drop*cos(q.face)-hr*.1)-.2
  if q.jaw>.1 then low=min(low,z-L*.7*sp+base*cp-sx*sa+sz*ca-m.chin*sin(q.face+.3+m.gape*q.jaw)-hr*.7) end
  if low<0 and fall==0 then sx,sz=sx+low*sa,sz-low*ca end
  joint(SKULL,NECK,sx,0,sz,q.turn,q.face-bend4,q.tilt)
  spot(EYES,SKULL,0,0,0)
  -- The chest of a sleeper rises and falls once in 5 seconds.
  if q.shut>.5 then Z[EYES],Z[FRONT]=0,1+.08*q.shut*sin(pi*time) end
  if q.heave~=0 then Z[FRONT],Z[TRUNK]=1+.05*q.heave,1+.06*q.heave end
  joint(JAW,SKULL,hr*.35,0,-hr*(.26+.16*q.jaw),0,m.gape*max(0,q.jaw),0)
  local e=m.ear
  for i=0,1 do
    local d=1-2*i
    joint(EAR+i,SKULL,e[1]*hr,d*e[2]*hr,e[3]*hr,d*.2,e[5]-.85*q.ear,-d*(e[4]+.25*max(0,q.ear))*(1-fall))
  end
  -- Legs.
  local a,b=paws[g],paws[min(2,g+1)]
  local ba,bb=beats[g],beats[min(2,g+1)]
  local duty=slow*.62+mid*.42+fast*.2
  local calm=1-min(1,w+h)
  local far=hip/m.tread
  local near4=m.side/hip*far
  for l=0,3 do
    local n=l+1
    local i,d=l<2 and -1 or 1,l%2==0 and 1 or -1
    local beat=ba[n]+(bb[n]-ba[n])*u
    if m.jump then beat=l<2 and 0 or l==2 and .42 or .48 end
    local v=t-beat
    local sx,sh=0,0
    if gait>0 then
      sx,sh=curve(a.x,v),curve(a.z,v)
      if u>0 then sx,sh=sx+(curve(b.x,v)-sx)*u,sh+(curve(b.z,v)-sh)*u end
      sx,sh=sx*leg*gait,max(0,sh)*leg*gait
    end
    -- The hip in the world.
    local lx,ly=(i*hip+(i<0 and curl*1.6 or -curl*.7))*cp,d*R*.62
    local hx,hy,hz=x+lx*cy-ly*sy,y+lx*sy+ly*cy,z-lx/cp*sp+ly*sin(q.roll)
    -- Stand with the feet a little apart.
    local gx=i*hip+(i*d*.12*calm+(i<0 and -.04 or .02))*leg*(1-gait)+sx*(on-d*round*near4)+ahead[n]*leg
    local gy=d*m.side+sx*round*i*far+d*wide[n]*leg
    local gz=m.foot+sh+high[n]*leg
    -- The legs of a dead animal lie apart on the ground.
    if fall>0 then gx,gy,gz=gx+(i<0 and -.54+.12*d or .3-.2*d)*leg*fall,d>0 and gy or gy*(1-.4*fall),gz+(d>0 and .24 or .1)*leg*fall end
    local o=free[n]
    if o>0 then
      o=min(1,o)
      gx,gy,gz=gx*(1-o)+hx*o+fx[n]*leg,gy*(1-o)+hy*o+d*fy[n]*-leg,max(m.foot,gz*(1-o)+hz*o+fz[n]*leg)
    end
    local U=(l<2 and m.thigh or m.upper)*(1-fold[n])
    -- A front leg folds its wrist forward. A hind leg folds its heel back.
    local kx,kz
    kx,kz,gx,gz=bend(hx,hz,gx,gz,U,m.lower,i)
    kz=max(kz,m.lr)
    -- The knee of a folded hind leg points forward.
    local upper=atan2(hx-kx,hz-kz)
    if l<2 and fold[n]>0 then upper=upper+(.2-m.knee-upper)*min(1,fold[n]*3) end
    joint(UPPER+l,ROOT,hx,hy,hz,Y,upper,0)
    joint(LOWER+l,ROOT,kx,hy*.4+gy*.6,kz,0,atan2(kx-gx,kz-gz),0)
    -- The hoof trails while the leg swings, and turns forward again before it lands.
    v=v-floor(v)
    local e=max(0,(v-duty)/(1-duty))
    local toes=gait*min(1,sh/(leg*.16))*(1-e*e)*(m.hoof and 1.35 or .8)+o*atan2(kx-gx,kz-gz)*.85
    -- The toes stay above the ground.
    joint(PAW+l,ROOT,gx,gy,gz,0,min(toes,(gz-m.foot)/m.toe),0)
  end
  -- The mane hangs down from a bent neck and flows in a run.
  if m.hair then
    local flow=gait*(.12*slow+.4*mid+fast)
    local w1=sin(2*wave)*flow*.5+sin(TAU*time)*.2
    local hang=max(-1,min(1.3,bend4))
    spot(MANE,NECK,3.4*sin(hang)-1.7*flow,w1*.4,3.4*(1-cos(hang))+2*flow+w1)
    if s.o.flame then local mane=TAU*time*3 spot(MANE,NECK,-1.2-1.4*flow+sin(mane)*.6,sin(mane*.7)*.5,3.6+cos(mane*1.3)*.8) end
  end
  -- The tail hangs from the croup and stays above the ground.
  local n=m.links
  if n then
    local flow=gait*(.12*slow+.4*mid+fast)
    local bx,bz=-L*.6+curl*.7+m.tx,m.tz-abs(curl)*.35
    local tx,tz=x+(bx*cp+bz*sp)*cy,z-bx*sp+bz*cp
    local ty=y+(bx*cp+bz*sp)*sy
    local down=min(1.6,m.droop-.6*P-q.tail-flow*.85)
    for i=0,n-1 do
      local a=down+i*m.curl*(1-.7*flow)*(1-q.limp)+gait*.12*sin(2*wave-i*.9)+.05*sin(TAU*time-i)
      local g=Y+(q.wag+gait*slow*.22*sin(wave-i*.7)+.12*sin(TAU*time*.5-i*.8)*(1-gait))*(1+i*.35)
      -- A tail on the ground keeps its length.
      local fallen=max(m.tr,tz-m.link*sin(a))
      local r=sqrt(max(0,m.link*m.link-(tz-fallen)*(tz-fallen)))
      tx,ty,tz=tx-r*cos(g),ty-r*sin(g),fallen
      spot(BRUSH+i,ROOT,tx,ty,tz)
    end
  end
  if m.tack then
    -- The stirrups hang at the flanks, or they carry the feet of the rider. The reins lie on the neck, or they go to his hands.
    local r,z=p.ride and p.rider,m.seat[4]
    local g=r and r.size/m.size or 0
    local hold=r and r.reins>0 and p.held or 0
    local a,b=0,0
    if hold>0 then a,b=Seat.hands(p) end
    for i=0,1 do
      local d=1-2*i
      if r then local f=r.sit spot(STIRRUP+i,TRUNK,f.x*g-.8,d*(f.y+.5)*g,(f.z-1.4)*g+z)
      else spot(STIRRUP+i,TRUNK,.4+gait*sin(wave+i)*.5,d*(m.R*.98+.9-1.2*fall),z-m.R*1.9) end
      local x,y,h=L*.7-1.4,d*.9,z-.8
      if hold>0 then
        local c=r.reins==2 and d*1.6 or (r.reins==1 and .7 or -.7)+d*.35
        x,y,h=x+(a*g-.8-x)*hold,y+(c*g-y)*hold,h+(b*g+z-h)*hold
      end
      spot(REIN+i,TRUNK,x,y,h)
    end
  end
  if s.o.moves then s.o.moves(s,p,q) end
end
-- nodes tells the options more and moves where a part of the body is. A leg adds its number from 0 to 3.
-- tools is for the option acts: the controls q, the lists of the four legs, and the helpers and the movements above.
M.beast={build=buildBeast,move=moveBeast,acts=names,nodes={trunk=TRUNK,rump=RUMP,front=FRONT,neck=NECK,skull=SKULL,jaw=JAW,upper=UPPER,lower=LOWER,paw=PAW,tail=BRUSH},
  tools={q=q,ahead=ahead,wide=wide,high=high,fold=fold,ease=ease,swell=swell,tip=tip,lift=lift,step=step,parts=parts,scrape=scrape,pant=pant,rest=rest,acts=acts,blows=blows,heavy=heavy}}
end

-- Creatures without a common skeleton ------------------------------------------------
local BODY=1
local function topple(p,x,z) if p.fall>0 then joint(ROOT,ROOT,x*p.fall,0,z*p.fall,0,-pi/2*p.fall,0) end end
-- The axes and the place of a body on legs. A leg bends on these axes, and its foot can stand on the ground.
local B=ffi.new('float[12]')
local function carry(x,y,z,yaw,pitch,roll)
  joint(BODY,ROOT,x,y,z,yaw,pitch,roll)
  local cw,sw,cp,sp,cr,sr=cos(yaw),sin(yaw),cos(pitch),sin(pitch),cos(roll),sin(roll)
  B[0],B[1],B[2],B[3]=cw*cp,sw*cp,-sp,x
  B[4],B[5],B[6],B[7]=cw*sp*sr-sw*cr,sw*sp*sr+cw*cr,cp*sr,y
  B[8],B[9],B[10],B[11]=cw*sp*cr+sw*sr,sw*sp*cr-cw*sr,cp*cr,z
end
-- Return the place of a point of the ground on the axes of the body.
local function inside(x,y,z)
  x,y,z=x-B[3],y-B[7],z-B[11]
  return B[0]*x+B[1]*y+B[2]*z,B[4]*x+B[5]*y+B[6]*z,B[8]*x+B[9]*y+B[10]*z
end
-- Divide the blow of a pose between the movement with a name and the normal blow. The movement takes its part by its weight,
-- so a bite fades under a movement that starts, and a movement that ends early leaves no jump. The first three numbers are the
-- weights for the movement, and the last three are the weights for the normal blow.
local function share(p)
  local k=p.act and p.k or 0
  local j=1-k
  return p.wind*k,p.hit*k,p.follow*k,p.wind*j,p.hit*j,p.follow*j
end
do -- Slimes. The base is node 1 and the upper part node 2.
local CORE,MOUTH,HALF,FACE,TEETH,BUBBLE,BLOB,FIRE,SADDLE=3,4,5,6,7,8,12,20,24
-- The options of a slime: kind gives it a friendly face. crust, flame and prey add dark plates, a fire and the last meal.
M.slime={acts={'flinch','roar','heavy','split','spit','leap','bubble','wobble'},idle={{'bubble',2},{'wobble',1.2}},build=function(s,o)
  local m=s.m
  local k,c=o.k or 1,o.c
  local core,rim,px=o.core or 0xc8f878,o.rim or c,max(1,floor(k+.4))
  -- It stands in its normal shape at the point .23 of a hop, so it starts there.
  m.size,m.stride,m.first,m.fire,m.seat=k,{15,20,20,60,4},.23,o.flame and true,{SADDLE,0,0,0}
  s.node=BODY
  egg(s,0,0,4.3,8.5,8.3,5.7,c) egg(s,0,0,1.2,10,9.7,1.9,rim)
  s.node=FACE
  for d=-1,1,2 do
    egg(s,7.1,d*2.8,6.1,1.2,1.35,1.75,ink) dot(s,8.2,d*2.8+.4,6.9,0xffffff,2,px,px)
    -- A brow gives the eyes an evil look.
    if not o.kind then limb(s,5.1,d*4.3,8.1,7.6,d*1.4,7.3,.6,.55,rim) end
  end
  s.node=BODY+1
  egg(s,0,0,0,6.1,5.9,4.7,c)
  s.node=HALF
  egg(s,0,0,4.2,6.6,6.4,5.4,c) egg(s,0,0,1.1,7.8,7.6,1.8,rim)
  for d=-1,1,2 do egg(s,5.4,d*2.2,5.8,1,1.1,1.4,ink) dot(s,6.4,d*2.2+.4,6.5,0xffffff,2,px,px) end
  s.node=CORE
  egg(s,0,0,0,3.3,3.2,2.4,core,true)
  s.node=MOUTH
  egg(s,0,0,0,1.3,2.9,1.5,0x3a1024)
  s.node=TEETH for d=-1,1 do tri(s,{1.2,d*1.4-.7,0},{1.2,d*1.4+.7,0},{1.5,d*1.4,-1.8},bone,1) end
  for i=0,3 do s.node=BUBBLE+i ball(s,0,0,0,1.25-i%2*.35,core,true) end
  for i=0,7 do s.node=BLOB+i ball(s,0,0,0,1.6-i%3*.3,i%2==0 and c or rim) end
  if o.crust then
    -- Dark plates float on the hot body.
    s.node=BODY
    for i=0,8 do
      local a,h=i*2.4+.5,.15+i%3*.3
      local q=sqrt(1-h*h)
      if cos(a)*q<.72 then egg(s,cos(a)*q*7.9,sin(a)*q*7.7,4.3+h*5.4,2.3-i%2*.5,2-i%3*.3,1.5,o.crust) end
    end
    s.node=BODY+1 egg(s,-3,2.2,2.6,2.4,2.1,1.5,o.crust) egg(s,-1.6,-3,2.2,2.1,1.7,1.6,o.crust)
  end
  if o.flame then for i=0,3 do local a=i*1.57+.4 bond(s,BODY+1,cos(a)*2.4,sin(a)*2.4,2.6,FIRE+i,0,0,0,1.7,.25,i%2==0 and o.flame or core,true) end end
  if o.prey then
    -- The last meal: a skull and a bone.
    s.node=BODY+1
    egg(s,-2.4,3.2,2.9,2.1,1.9,1.8,bone) limb(s,-1.2,4,1.9,-.6,4.2,1.4,1.1,.9,bone) dot(s,-.9,3.2,3.4,ink,2,px+1,px+1) dot(s,-1.2,4.7,3.2,ink,2,px+1,px+1)
    limb(s,-2.6,-2.6,2.6,-4.6,-4.4,5.4,.7,.7,bone) ball(s,-4.4,-4.9,5.6,.95,bone) ball(s,-5.1,-4.2,5.5,.95,bone)
  end
end,move=function(s,p)
  local act,u,k=p.act,p.u or 0,p.k or 0
  local wind,hit,follow,w0,h0,f0=share(p)
  local fall,pace,run=p.fall,p.pace,p.run or 0
  local slow=TAU*p.time
  local still=(1-pace)*(1-fall)
  local m=s.m
  -- q is the height of the body and w its width. The body keeps its volume.
  local q,w,x,z,lean,mouth=1+.045*sin(slow)*still,1,0,0,.25*sin(slow*.5)*still,.42+.06*sin(slow)
  -- In a jump or a big blow, it does not hop on the way.
  if act=='leap' or act=='heavy' then pace=pace*(1-k) end
  if pace>0 then
    -- It stands on its place while it presses itself down, then it jumps to the next place.
    local v,duty=p.step-floor(p.step),.46
    local way=m.stride
    local far=duty*.5*(way[1]+(way[2]-way[1])*run)*pace
    if v<duty then
      v=v/duty
      x,q=far*(1-2*v),q+pace*(.2*sin(v*TAU*.75+4.71)-.12*sin(v*pi))
      lean=lean+pace*(2*v-1)*1.3
    else
      -- It is long in the air and becomes flat just before it lands.
      v=(v-duty)/(1-duty)
      x,z,q=far*(2*v-1),sin(v*pi)*(3+1.6*run)*pace,q+pace*.2*(sin(v*pi)-v^6)
      lean=lean+pace*(1-2*v)*1.3
    end
  end
  local spray,drop,part=0,0,0
  if w0+h0+f0>0 then
    q,w,lean=q-.3*w0+.28*h0+.14*sin(f0*18)*f0,w+.1*w0-.04*h0,lean-1.8*w0+3.4*h0+.8*f0
    x,z,mouth=x-2.6*w0+6.4*h0+2.2*f0,z+2.2*h0,mouth+.35*w0+1.5*h0+.5*f0
  end
  if act=='roar' then
    local g=sin(u*TAU*9)*k
    q,w,lean,mouth=q+(.34+.05*g)*k,w+(.2-.04*g)*k,lean+.9*g,mouth+1.5*k
    spray,drop=k,u
  elseif act=='flinch' then
    local g=sin(u*TAU*2)*k
    x,q,w,lean,mouth=x-3*k,q-.2*k+.12*g,w+.05*k,lean-2.6*k,mouth+.5*k
    spray,drop=k,.3+u*.7
  elseif act=='heavy' then
    -- It rises to a high pillar that sways, and falls flat on the ground in front of it.
    q,w,lean=q+1.05*wind-.66*hit-.4*follow+.1*sin(follow*24)*follow,w-.24*wind+.6*hit+.36*follow,lean+(sin(u*TAU*7)-1.8)*wind+2*hit
    x,z,mouth=x-1.5*wind+5*hit+3*follow,z+.8*wind,mouth+.9*wind+.3*hit
    spray,drop=hit+follow,1-follow*.7
  elseif act=='leap' then
    local c,f=4*wind*max(0,1-wind-hit),wind*wind
    q,w,z,mouth=q-.36*c+.3*f-.5*hit-.24*follow,w+.2*c-.1*f+.4*hit+.18*follow,z+1.5*f,mouth+.9*f
    spray,drop=hit+follow,1-follow*.7
  elseif act=='spit' then
    q,w,lean,x,mouth=q+.16*wind-.12*hit,w+.1*wind-.06*hit,lean-3.4*wind+4.4*hit+1.4*follow,x-1.5*wind+2.5*hit,mouth*(1-wind)+1.7*hit+.8*follow
  elseif act=='split' then
    -- The body parts into two halves, and they flow together again at the end.
    local g=max(0,min(1,(u-.1)/.4))
    part=g*g*(3-2*g)*k
    q,w=q-.18*sin(g*pi)*k,w-.26*part
  elseif act=='bubble' then q=q+.05*sin(u*TAU*3)*k
  elseif act=='wobble' then
    local g=sin(u*TAU*4)*(1-u)*k
    q,w,lean=q+.14*g,w-.05*g,lean+1.6*sin(u*TAU*4+1)*(1-u)*k
  end
  if fall>0 then
    -- It runs out into a flat pool.
    q,w,x,z,lean,part=q+(.13-q)*fall,w+(1.05-w)*fall,x*(1-fall),z*(1-fall),lean*(1-fall),part*(1-fall)
    mouth=mouth*(1-fall)
  end
  local r=w/sqrt(max(.42,q))
  local side=part*7.6
  spot(BODY,ROOT,x,side,z) stretch(BODY,r,r,q)
  spot(FACE,BODY,max(0,lean)*.45/r,0,.18*max(0,lean))
  local top=6.6*q
  spot(BODY+1,ROOT,x+lean,side,z+top) stretch(BODY+1,r,r,q)
  spot(SADDLE,ROOT,x+lean,side,z+top+4*q)
  Z[HALF]=part>.02 and 1 or 0
  if part>.02 then spot(HALF,ROOT,x,-side,z) stretch(HALF,r*(.86+.14*part),r*(.86+.14*part),q*(.86+.14*part)) end
  -- The light of the core shines through the skin at the top.
  spot(CORE,BODY+1,-.4+.5*sin(slow),.6*cos(slow*.5),2.75) Z[CORE]=1-fall
  joint(MOUTH,BODY,7.6+.25*mouth,0,3.9-.6*mouth,0,.1,0)
  local gape=.62+.22*min(1.4,mouth)
  stretch(MOUTH,1,gape,max(.08,mouth))
  spot(TEETH,MOUTH,0,0,1.25) stretch(TEETH,1,1,min(1,.5+mouth*.4)/max(.3,mouth))
  if fall>0 then local g=max(0,1-fall*2.2) Z[FACE],Z[MOUTH],Z[TEETH]=g,g,g end
  for i=0,3 do
    -- Bubbles rise below the skin and burst at the top.
    local g=p.time*.5+i*.25+(act=='bubble' and u*2 or 0)
    g=g-floor(g)
    local a,e=i*2.2+1.3,-.1+g*1.25
    spot(BUBBLE+i,BODY,cos(a)*cos(e)*8,sin(a)*cos(e)*7.8,4.3+sin(e)*5.3)
    Z[BUBBLE+i]=max(0,1-fall*1.6)*min(1,g*5,(1-g)*9)*(act=='bubble' and 1+.9*k or 1)
  end
  for i=0,7 do
    -- Small blobs lie around the base. In a movement they fly away, and they are back at its end.
    local a=i*.785+.35
    local d=9.2*r+1.2*sin(slow+i*1.9)*still
    local h=.5
    if spray>0 or fall>0 then
      -- In the fall they roll away and stay there.
      local g=min(1,drop)
      d=d+(3+i%3*2.6)*(spray*g*(1-fall)+fall)
      h=h+spray*(1-fall)*sin(g*pi)*(7+i%4*3)
    end
    spot(BLOB+i,ROOT,x+cos(a)*d,sin(a)*d+(part>0 and (sin(a)>0 and side or -side) or 0),z*.4+h)
    Z[BLOB+i]=.8+.2*sin(slow+i)*still
  end
  if m.fire then
    for i=0,3 do
      local a,g=i*1.57+.4,TAU*(p.time*2+i*.27)
      spot(FIRE+i,BODY+1,cos(a)*2-1+sin(g)*.8,sin(a)*2+cos(g)*.6,(7.2+1.8*sin(g*2+i))*(1-.8*fall)+2*(wind+w0))
    end
  end
end}
end
local LEG,TOE,STING,CLAW=8,16,24,31
do -- Spiders and scorpions. The front body is node 1 and carries the legs. The rear body is node 2 and hangs on the waist.
local JAW,FEEL,THREAD,FOOT,MOUND,ELBOW,THUMB,STRAND,FUR=3,5,7,40,48,49,51,53,54
local RAG,NET,BUNDLE=70,78,82       -- The shreds below the legs, the net between the front feet, and what hangs from the rear body.
-- For each pair of legs from the front: the hip on the body, the point of the foot and the length of the leg.
local spider={{3.6,2.4,.2,15.4,10.8,1.1},{1.3,2.9,.3,5.4,15.6,1},{-1,2.9,.3,-5,15.4,.98},{-2.9,2.3,.2,-14.8,11.4,1.12}}
local scorpion={{3.6,3.2,-.4,9,11.4,.8},{1.4,3.6,-.4,2.8,13.6,.82},{-1.2,3.6,-.4,-4.2,13.8,.86},{-3.4,3.2,-.4,-11,12.4,.94}}
-- The point of the foot of each pair in a jump, on the axes of the front body.
local jump={{17,8.5,2.5},{9,14,3.5},{-9,13.5,1},{-18,7.5,-1.5}}
-- Place a leg of three parts. fx,fy,fz is a point on the ground. free is 1 for a leg that moves with the body and has no point
-- on the ground, and tall is then the height of the body above the foot. fold draws the foot to the point qx,qy,qz of the body.
-- The knee stays above the line from the hip to the ankle. up is 1 for a leg that points away from the ground.
local function leg(n,hx,hy,hz,fx,fy,fz,a,b,c,up,free,tall,fold,qx,qy,qz,fur)
  local x,y,z=inside(fx,fy,fz)
  x,y,z=x+(fx-x)*free,y+(fy-y)*free,z+(fz-tall-z)*free
  x,y,z=x+(qx-x)*fold,y+(qy-y)*fold,z+(qz-z)*fold
  local dx,dy=x-hx,y-hy
  local d=max(.5,sqrt(dx*dx+dy*dy))
  dx,dy=dx/d,dy/d
  local kr,kz,er,ez=bend(0,hz,d-c*(.3+.5*up),z+c*(.95-1.3*up),a,b,1)
  spot(LEG+n,BODY,hx+dx*kr,hy+dy*kr,kz)
  spot(TOE+n,BODY,hx+dx*er,hy+dy*er,ez)
  spot(FOOT+n,BODY,x,y,z)
  if fur then
    aim(FUR+n,BODY,hx,hy,hz,dx*kr,dy*kr,kz-hz)
    aim(FUR+8+n,BODY,hx+dx*kr,hy+dy*kr,kz,dx*(er-kr),dy*(er-kr),ez-kz)
  end
end
-- The rear body of a spider is an egg with these measures. on() returns a point on its skin: u runs from the back to the front,
-- and a is the angle to the left of the top.
local EX,EZ,RX,RY,RZ=-7,1.6,7.1,5.9,5.6
local function on(u,a,f)
  local q=sqrt(1-u*u)*(f or 1)
  return EX+RX*u*(f or 1),RY*q*sin(a),EZ+RZ*q*cos(a)
end
local function skin(u,a) return {on(u,a,1.01)} end
-- The marks on the back.
local signs={
  bars=function(s,c)
    for i=0,1 do
      local u=.62-i*.62
      for d=-1,1,2 do tri(s,skin(u,0),skin(u-.36,0),skin(u-.42,d*(.95-i*.1)),c,1.6) end
    end
  end,
  glass=function(s,c)
    tri(s,skin(-.72,-.75),skin(-.72,.75),skin(-.08,0),c,1.6) tri(s,skin(.5,-.62),skin(.5,.62),skin(-.14,0),c,1.6)
  end,
  -- A pale skull. Its chin points to the front, so everybody in front of the spider sees a face.
  skull=function(s,c)
    local rim={{-.6,0},{-.52,.5},{-.2,.84},{.14,.78},{.3,.44},{.62,.42},{.7,0}}
    for d=-1,1,2 do
      for i=1,6 do tri(s,skin(.04,0),skin(rim[i][1],rim[i][2]*d),skin(rim[i+1][1],rim[i+1][2]*d),c,2.6) end
      tri(s,skin(-.22,d*.2),skin(.16,d*.13),skin(.04,d*.66),ink,3.8) tri(s,skin(.46,d*.06),skin(.46,d*.22),skin(.7,d*.16),ink,3.8)
    end
    tri(s,skin(.2,-.08),skin(.2,.08),skin(.36,0),ink,3.8)
  end
}
-- Hairs that lean to the back, and light specks between them.
local function hairs(s,rows,len,c)
  for _,r in ipairs(rows) do
    for i=1,r[2] do
      local a=((i-.5)/r[2]-.5)*r[3]
      local x,y,z=on(r[1],a,.95)
      local q=sqrt(1-r[1]*r[1])
      limb(s,x,y,z,x+len*(r[1]-.6),y+len*.8*q*sin(a),z+len*.8*q*cos(a),.5,.1,c)
    end
  end
end
-- What hangs from a point of the body: the node keeps the axes of the ground, down units below the point. sway moves it on the picture.
local NN=Rig.N
local CE30,SE30=cos(pi/6),sin(pi/6)
local function hangs(n,parent,x,y,z,down,sway)
  spot(n,parent,x,y,z)
  local q,k=NN+n*12,Rig.k
  for i=0,8,4 do q[i],q[i+1],q[i+2]=NN[i],NN[i+1],NN[i+2] end
  q[3],q[7],q[11]=q[3]+sway*k,q[7]+down*CE30*k,q[11]-down*SE30*k
end
-- The parts of an old spinner. Spindles of bone stand around the sign on the back, and each one is wound with silk.
local function spindles(s,silk,rod)
  for _,q in ipairs{{.34,1.02,1},{-.12,1.12,1.12},{-.5,.98,1.05},{-.82,.62,.95}} do for d=-1,1,2 do
    local x,y,z=on(q[1],q[2]*d,.92)
    local a,b,c=(x-EX)/RX-.75,(y)/RY*1.05,(z-EZ)/RZ+.55
    local l=q[3]/sqrt(a*a+b*b+c*c)
    a,b,c=a*l,b*l,c*l
    limb(s,x,y,z,x+a*11.4,y+b*11.4,z+c*11.4,.62,.12,rod)
    limb(s,x+a*2.2,y+b*2.2,z+c*2.2,x+a*2.9,y+b*2.9,z+c*2.9,1.45,1.35,rod)
    limb(s,x+a*3.6,y+b*3.6,z+c*3.6,x+a*5.4,y+b*5.4,z+c*5.4,.95,1.75,silk) limb(s,x+a*5.4,y+b*5.4,z+c*5.4,x+a*8,y+b*8,z+c*8,1.75,.5,silk)
  end end
end
-- Two fans of needles with silk between them stand behind the head. The gap between them keeps the sign on the back in view.
local function collar(s,silk,needle)
  for d=-1,1,2 do
    local tips={}
    for i=0,3 do
      local a,r=(.5+i*.36)*d,10.2-abs(i-1)*1.1
      tips[i]={.9-r*.36,sin(a)*r,1.2+cos(a)*r*.96}
      limb(s,.9,sin(a)*2.4,1.2+cos(a)*1.9,tips[i][1],tips[i][2],tips[i][3],.6,.1,needle)
    end
    for i=0,2 do
      local p,q=tips[i],tips[i+1]
      quad(s,{.7,p[2]*.24,1.2+(p[3]-1.2)*.2},{.9+(p[1]-.9)*.84,p[2]*.84,1.2+(p[3]-1.2)*.84},{.9+(q[1]-.9)*.84,q[2]*.84,1.2+(q[3]-1.2)*.84},{.7,q[2]*.24,1.2+(q[3]-1.2)*.2},silk)
    end
  end
end
-- Shreds of old web below the first and the last legs.
local function rags(s,c)
  for n=0,7 do
    tri(s,{1.2,0,0,FUR+n},{8,0,0,FUR+n},{0,0,0,RAG+n},c)
    tri(s,{0,0,0,FUR+8+n},{4.6,0,0,FUR+8+n},{1.4,0,2.6,RAG+n},c)
  end
end
-- What an old spider keeps for later: three bundles of silk on threads. One of them still has its helm, and one its boots.
local function bundles(s,c)
  for i=0,2 do
    local d=i==0 and 1 or i==1 and -1 or 0
    bond(s,BODY+1,-6.5-(d==0 and 7 or 0),d*5.2,-1.4,BUNDLE+i,0,0,3.6,.22,.22,0xd8d4e4)
    s.node=BUNDLE+i
    limb(s,0,0,2.2,0,0,-1.6,1.5,2,c) limb(s,0,0,-1.6,0,0,-4,2,1,c)
    limb(s,-.3,-1.7,.6,.3,1.7,-.4,.42,.42,0xf4f2fa) limb(s,.3,-1.8,-2,-.3,1.8,-1.3,.42,.42,0xf4f2fa)
    if i==0 then egg(s,0,0,-4.9,1.7,1.6,1.7,0x9aa6bc) limb(s,1.4,-.9,-5,1.4,.9,-5,.4,.4,ink)
    elseif i==1 then for e=-1,1,2 do limb(s,0,e*.7,2.4,.3,e*.9,4.4,.8,.8,0x5a3a26) limb(s,.3,e*.9,4.4,1.6,e*1,4.7,.8,.6,0x5a3a26) end
    else egg(s,0,0,-4.6,1.5,1.4,1.5,bone) for e=-1,1,2 do dot(s,1.3,e*.7,-4.4,ink,1.5,2,2) end end
  end
end
-- Splinters of ice on the back of a spider from a cold cave.
local function shards(s,c)
  for _,q in ipairs{{.4,0,5.4},{.05,.7,4.6},{.05,-.7,4.6},{-.35,0,6.2},{-.5,.85,4.4},{-.5,-.85,4.4},{-.8,.2,4.6}} do
    local x,y,z=on(q[1],q[2],.9)
    local a,b,e=(x-EX)/RX-.5,y/RY,(z-EZ)/RZ+.3
    local l=q[3]/sqrt(a*a+b*b+e*e)
    limb(s,x,y,z,x+a*l,y+b*l,z+e*l,1.15,.1,c)
  end
end
-- Poses of a claw on the axes of the front body: the elbow, the hand, its turn to the outside, its pitch and the open finger.
local poses={rest={8,8.4,1.4,11.6,7.4,-1,-.3,.05,.42},back={5.8,10.4,3.4,7.6,12,4.4,.15,-.35,1.05},grab={11.6,5.8,.8,16,4.2,0,-.36,.1,.02},
  high={6.4,9.4,6.4,8,11.4,12.5,.1,-.95,1},low={6.6,10,-2,10.4,10.4,-3.4,-.3,.05,.6},dig={5,7.4,.6,8.6,8.4,.6,-.35,-.2,.3},tuck={6,7,.4,9.2,5.6,-1.4,-.75,.15,.08}}
local G={0,0,0,0,0,0,0,0,0}
local function toward(t,w) for i=1,9 do G[i]=G[i]+(t[i]-G[i])*w end end
-- Place the claws and the tail of a scorpion.
local function grip(s,p,act,k,wind,hit,follow,w0,h0,f0,still,slow,sink,tall)
  local u,fall=p.u or 0,p.fall
  -- The first link of the tail rises from the back at the angle base, and each next link bends by curl. lash turns the tail to the side.
  local base,curl,lash,flick=.62,.47,.07*sin(slow)*still+.06*cos(TAU*p.step)*p.pace,.1*sin(slow+1)*still
  toward(poses.rest,1)
  local open,long,wipe=.14*sin(slow)*still,4.1,0
  if w0+h0+f0>0 then
    toward(poses.back,w0) toward(poses.grab,min(1,h0+.55*f0))
    base=base+.14*w0-.1*h0
  end
  if act=='heavy' or act=='spit' or act=='web' then
    toward(poses.back,wind) toward(poses.low,min(1,hit+follow))
    -- The tail rises high and trembles, then it strikes over the head. It becomes longer in the strike.
    base,curl,long=base+.2*wind+1.5*hit+1.05*follow,curl+(.02*sin(u*TAU*11)-.15)*wind-.125*hit-.1*follow,long+.3*wind+2.4*hit+1.3*follow
  elseif act=='roar' then
    toward(poses.high,k)
    open,flick,base=open-(open+.45*(1+sin(u*TAU*5)))*k,flick+.1*sin(u*TAU*9)*k,base+.16*k
  elseif act=='sweep' then
    toward(poses.tuck,min(1,wind+hit+follow))
    local w=min(1,wind+hit+follow*1.4)
    base,curl,lash=base-.5*w,curl-.4*w,lash+1.5*wind-1.7*hit-1.1*follow
  elseif act=='flinch' then toward(poses.tuck,.9*k) base,curl,lash,flick=base-.3*k,curl-.17*k,lash+.35*k,flick+.2*k
  elseif act=='leap' then toward(poses.back,wind) toward(poses.grab,hit) base=base+.2*wind
  elseif act=='burrow' then toward(poses.dig,k) base,curl=base+.2*k,curl+.1*k
  elseif act=='kneel' then
    -- The claws and the tail lie on the ground.
    toward(poses.low,k)
    base,curl,lash,open=base+(.1-base)*k,curl+(.09-curl)*k,lash+.9*k,open-(open+.3)*k
  elseif act=='stuck' then
    -- The sting is in the ground before the head. The body goes back when it pulls, and these numbers keep the point at its place.
    local q=max(0,sin(slow*3))
    toward(poses.low,k)
    base,curl,long,lash,flick=base+(1.46+.23*q)*k,curl-(.105+.0525*q)*k,long+2.4*k,lash*(1-k),flick*(1-k)
  elseif act=='snap' then toward(poses.back,.5*k) open=open-(open+max(0,sin(u*TAU*2.5)))*k
  elseif act=='clean' then toward(poses.tuck,k) wipe=1.6*sin(u*TAU*4)*k end
  if fall>0 then
    toward(poses.low,fall)
    base,curl,lash=base+(.06-base)*fall,curl+(.05-curl)*fall,lash+1*fall
  end
  -- The body of a scorpion that kneels, pulls at its sting or dies is low. The claws and the elbows lie on the ground then, and not in it.
  local down=max(fall,(act=='kneel' or act=='stuck') and k or 0)
  if down>0 then G[3],G[6],G[8]=G[3]+(max(G[3],1.3-tall)-G[3])*down,G[6]+(max(G[6],(act=='stuck' and 3.9 or 2.7)-tall)-G[6])*down,G[8]*(1-down) end
  for i=0,1 do
    local d=1-2*i
    spot(ELBOW+i,BODY,G[1],G[2]*d,G[3])
    joint(CLAW+i,BODY,G[4]+wipe*d,G[5]*d,G[6]+.3*sin(slow+i*2)*still+.5*wipe*d,G[7]*d,G[8],0)
    joint(THUMB+i,CLAW+i,5,-d*1.4,0,-d*max(0,G[9]+open),0,0)
  end
  if s.o.sting then
    joint(STING,BODY+1,-12+6*sink,0,.4-2.4*sink,pi+lash*.5,-base,0)
    for i=1,6 do joint(STING+i,STING+i-1,long-i*.06,0,0,lash*.16,-curl-(i==6 and flick or 0),0) end
    if long>4.1 then for i=0,5 do stretch(STING+i,long/4.1,1,1) end end
  end
end
-- One of the young that ride on the back of a queen.
local function young(s,o,px,x,y,z)
  egg(s,x,y,z,1.15,.95,.85,o.brood)
  for d=-1,1,2 do limb(s,x+.5*d,y-1.9,z-.5,x-.5*d,y+1.9,z-.5,.3,.3,o.brood) end
  dot(s,x+.9,y,z+.5,o.eye or 0xff4949,1.5,px,px)
end
-- The body of a scorpion: plates that lie over each other, two claws with a finger that moves, and a tail with a sting.
local function armoured(s,o,c,l,joints,tip,mark,px)
  local rim=o.rim or c
  s.node=BODY
  egg(s,.6,0,.2,5.2,4.4,2.3,c) egg(s,3.4,0,.9,2.6,2.6,1.5,rim)
  local eye=o.eye or 0xff4949
  for d=-1,1,2 do
    dot(s,4.2,d*.8,2.3,eye,1.5,px+1,px+1) dot(s,5.2,d*2.2,1.2,eye,1.5,px,px)
    s.node=JAW+(d>0 and 0 or 1) limb(s,0,0,0,2.4,0,-.5,1.1,.5,rim)
    s.node=BODY
  end
  s.node=BODY+1
  if o.shell then
    -- A beetle carries two hard covers with a seam between them and spots on their sides.
    for d=-1,1,2 do
      egg(s,-5.4,d*2.1,1.3,7,3.9,4.4,o.shell)
      for i=0,2 do egg(s,-1.6-i*3.6,d*(3.3+i%2*.7),4.5-i%2*.7,1.3,1.1,.9,mark) end
    end
    limb(s,1,0,4.4,-11.6,0,2.8,.45,.35,rim)
  else for i=0,4 do local q=1-abs(i-1)*.09 egg(s,-1.6-i*2.5,0,.5-i*.05,2.1,4.7*q,2.7*q,i%2==0 and rim or c) end end
  if o.brood then for i=0,6 do young(s,o,px,-1.6-i*1.45,(i%3-1)*2.2,3.1-i%3%2*.3) end end
  if o.sting then
    for i=0,5 do s.node=STING+i egg(s,2,0,0,2.7-i*.06,1.95-i*.09,1.85-i*.08,i%2==0 and c or rim) end
    s.node=STING+6
    egg(s,1.7,0,0,2.7,2.1,2.2,mark) limb(s,3.6,0,.2,6.2,0,-1.2,1,.45,tip) limb(s,6.2,0,-1.2,7.2,0,-3.4,.45,.1,o.fang or ink)
  end
  for i=0,1 do
    local d=1-2*i
    bond(s,BODY,4.2,d*3.6,-.2,ELBOW+i,0,0,0,1.35,1.5,l) bond(s,ELBOW+i,0,0,0,CLAW+i,0,0,0,1.45,1.6,rim)
    -- The outer finger belongs to the hand, and the inner finger moves.
    s.node=CLAW+i
    egg(s,2.8,d*.2,0,3.6,2.5,2.1,c) limb(s,5,d*1.5,0,8.4,d*1.7,0,1.35,.9,c) limb(s,8.4,d*1.7,0,11,d*.2,0,.9,.2,tip)
    s.node=THUMB+i
    limb(s,0,0,0,3.2,-d*.7,0,1.15,.8,rim) limb(s,3.2,-d*.7,0,6,d*.3,0,.8,.2,tip)
  end
  s.node=MOUND
  local sand=o.sand or 0x84693f
  egg(s,-1.5,0,-.6,13,10.5,2.8,sand)
  for i,q in ipairs{{6,7,3.6},{10,-1,3},{4,-8.4,3.8},{-6,8.6,4},{-13,3,3.4},{-9,-7.6,4.2}} do egg(s,q[1],q[2],-.2,q[3],q[3]*.85,1.5+i%3*.3,sand) end
end
-- The options of a spider: long makes the legs longer, and sign names the mark on the back. hair, fur, spikes and brood add
-- hairs, bristles on the legs, thorns and young ones. sting makes a scorpion, claws a scorpion without a tail, and shell a beetle.
-- An old spinner has more: spindles, a collar, rags below the legs, bundles that hang from its back, and weaves for a net between its
-- front feet. rod is the colour of the spindles and the needles. head makes the head larger and gives it eyes that glow, spurs adds a thorn
-- to each knee, shards adds splinters of ice, and tiny leaves out what nobody sees on a small one.
M.spider={acts={'flinch','roar','heavy','leap','web','spit','hang','sweep','burrow','tap','clean','snap','kneel','weave','stuck'},joins={stuck='heavy'},build=function(s,o)
  local m=s.m
  local k,c=o.k or 1,o.c
  local claws=o.sting or o.claws
  local l,joints,tip,mark=o.leg or c,o.knee or o.leg or c,o.tip or o.leg or c,o.mark or 0xd94f4f
  local long=o.long or 1
  local px=max(1,floor(k+.3))
  m.size,m.claws,m.fur,m.seat=k,claws and true,(o.fur or o.rags or o.spurs) and true,{BODY,-1,0,claws and 2.2 or 2.6}
  m.rags,m.bundles,m.weaves,m.jaw=o.rags and true,o.bundles and true,o.weaves and true,3+2.4*(o.head or 1)
  m.z=(claws and 5.6 or 7.8)+(long-1)*5
  m.legs={}
  for n=0,7 do
    local q,d=(claws and scorpion or spider)[n%4+1],n<4 and 1 or -1
    local f=q[6]*(claws and 1 or long)
    m.legs[n]={q[1],q[2]*d,q[3],q[4]*long,q[5]*d*long,8.4*f,9.8*f,4.6*f}
  end
  -- The steps: the cycle of a walk and of a run, the speeds for them, and the most cycles in one second.
  m.stride=claws and {11,16,26,60,6} or {12.5*long,18.5*long,30,72,6}
  m.turn=15*long
  m.idle=claws and {{'snap',1.3},{'tap',1.5}} or {{'tap',1.5},{'clean',2.6}}
  for n=0,7 do
    local q=m.legs[n]
    local r=claws and .92 or 1
    bond(s,BODY,q[1],q[2],q[3],LEG+n,0,0,0,1.3*r,1.05*r,l)
    s.node=LEG+n if not o.tiny then ball(s,0,0,0,1.2*r,joints) end
    bond(s,LEG+n,0,0,0,TOE+n,0,0,0,.95*r,.7*r,l) bond(s,TOE+n,0,0,0,FOOT+n,0,0,0,.7*r,.3*r,tip)
  end
  if o.fur then
    -- A strong spider has bristles on its legs. They need the direction of each part of a leg.
    for n=0,7 do
      s.node=FUR+n for i=0,2 do local a=(i-1)*.9 limb(s,2+i*2,sin(a)*.9,cos(a)*.9,1.4+i*2,sin(a)*2.9,cos(a)*2.9+.3,.45,.08,o.fur) end
      s.node=FUR+8+n for i=0,1 do local a=1.4*i-.7 limb(s,2.6+i*3.4,sin(a)*.7,cos(a)*.7,3.2+i*3.4,sin(a)*2.4,cos(a)*2.4,.38,.08,o.fur) end
    end
  end
  if o.spurs then for n=0,7 do s.node=FUR+8+n limb(s,.4,0,.4,-3.4,0,2.2,.85,.1,o.spurs) end end
  if claws then return armoured(s,o,c,l,joints,tip,mark,px) end
  s.node=BODY
  local big=o.head or 1
  egg(s,0,0,0,4.9,3.8,2.8,c) egg(s,2.8+.8*big,0,.9,2.8*big,2.6*big,2.3*big,o.face or c)
  bond(s,BODY,-3.6,0,.4,BODY+1,0,0,0,1.3,1.3,l)
  -- Eight eyes: two large ones, and six small ones around them.
  local eye=o.eye or 0xff4949
  for d=-1,1,2 do
    if big>1 then
      -- The two large eyes of an old one are balls with a slit.
      limb(s,2.8+3.1*big,d*1.15*big,.9+.4*big,2.8+3.1*big,d*1.15*big,.9+.4*big,.95,.95,eye,true) dot(s,3.4+3.2*big,d*1.05*big,.9+.42*big,ink,2.6,px>1 and px-1 or 1,px+1)
      for _,q in ipairs{{2.5,2.2,.9},{2,1,2},{1,2.1,2}} do dot(s,2.8+q[1]*big,d*q[2]*big,.9+q[3]*big,eye,1.8,px,px) end
    else
      dot(s,6,d*1,1.4,eye,1.5,px+1,px+1) dot(s,5.4,d*2.1,1.8,eye,1.5,px,px)
      if not o.tiny then dot(s,5,d*.9,3,eye,1.5,px,px) dot(s,4,d*1.9,3,eye,1.5,px,px) end
    end
  end
  for i=0,1 do
    local d=1-2*i
    s.node=JAW+i
    limb(s,0,0,0,1.5*big,0,-2.5*big,1.4*big,big,o.face or c) limb(s,1.7*big,0,-2.7*big,.9*big,-d*.3,-2.7*big-2.3*big*big,.62*big,.15,o.fang or bone)
    s.node=BODY
    if not o.tiny then limb(s,4.4,d*2.4,-.2,7.6,d*4,.9,.8,.7,l) bond(s,BODY,7.6,d*4,.9,FEEL+i,0,0,0,.7,.45,tip) end
  end
  s.node=BODY+1
  egg(s,EX,0,EZ,RX,RY,RZ,c) egg(s,-13,0,.7,2.6,2.4,2.2,c)
  for d=-1,1,2 do limb(s,-14.8,d*.8,.4,-16.4,d*1.3,.9,.6,.25,tip) end
  signs[o.sign or 'bars'](s,mark)
  if o.spikes then
    -- Thorns in two rows.
    for i=0,3 do for d=-1,1,2 do
      local u,a=.45-i*.38,d*(.62+i*.1)
      local x,y,z=on(u,a,.9)
      limb(s,x,y,z,x-2.4-i*.5,y*1.6,z+3.4-i*.7,1.1,.12,o.spikes)
    end end
  end
  if o.brood then
    -- Three rows of young. With bristles, two of them stay away, because each shape costs time.
    for i=0,8 do if not (o.fur and (i==6 or i==8)) then young(s,o,px,on(-.06-floor(i/3)*.3-i%3%2*.12,(i%3-1)*(.72+floor(i/3)*.14),1.04)) end end
  end
  if o.hair then hairs(s,{{-.42,3,3.4},{-.8,4,4.4}},2.6,o.hair) end
  if o.shards then shards(s,o.shards) end
  if o.spindles then spindles(s,o.spindles,o.rod or bone) end
  if o.bundles then bundles(s,o.bundles) end
  if o.rags then rags(s,o.rags) end
  if o.collar then s.node=BODY collar(s,o.collar,o.rod or bone) end
  if o.weaves then
    -- A net between the four front feet: eight threads and a ring. It shows only while the spider weaves. The node measures it from 0 to 1.
    s.node=NET
    local p={{0,0},{.5,0},{1,0},{1,.5},{1,1},{.5,1},{0,1},{0,.5}}
    for i=1,8 do
      local a,b=p[i],p[i%8+1]
      limb(s,.5,.5,0,a[1],a[2],0,.2,.2,o.silk or 0xf0eefa,true)
      limb(s,.5+(a[1]-.5)*.62,.5+(a[2]-.5)*.62,0,.5+(b[1]-.5)*.62,.5+(b[2]-.5)*.62,0,.2,.2,o.silk or 0xf0eefa,true)
    end
  end
  s.node=THREAD limb(s,0,0,0,0,0,78,.3,.2,0xc8ccdc)
  s.node=STRAND
  for i=-1,1 do limb(s,0,0,0,18-i*i*2.5,i*5,4+i,.22,.4,0xf4f6ff) end
end,move=function(s,p)
  local m=s.m
  local act,u,k=p.act,p.u or 0,p.k or 0
  local wind,hit,follow,w0,h0,f0=share(p)
  local fall,pace,run,turn=p.fall,p.pace,p.run or 0,p.turn or 0
  local a,slow=TAU*p.step,TAU*p.time
  local still=(1-pace)*(1-fall)
  local claws=m.claws
  -- A scorpion does not hang on a thread, so it shows the normal blow.
  if claws and act=='hang' then act,k,w0,h0,f0=nil,0,p.wind,p.hit,p.follow end
  -- The front body, the pitch and the yaw of the rear body, and the jaws.
  local x,y,z=0,0,m.z+.4*sin(2*a+.6)*pace-.6*run*pace+.3*sin(slow)*still
  local yaw,pitch,roll=.05*cos(a)*pace,.02*sin(2*a)*pace,.04*sin(a)*pace
  local tail,swing=.05*sin(2*a-1)*pace+.05*sin(slow-.8)*still,-.08*cos(a-.6)*pace
  local jaw=.1+.08*sin(slow*2)*still
  -- The first two pairs of legs: rise lifts a foot to a point in the air, and stab puts it on a point in front.
  -- lift0 and stab0 are the same for the bite.
  local rise,rise2,stab,rx,ry,rz,sx,sy,lift0,stab0=0,0,0,14.5,11.5,18,18.5,8.5,0,0
  local side,wave,fold,free,jumps,wide,web,sink=0,0,0,0,0,1,0,0
  local qx,qy,qz=8.5,16.5,14
  if w0+h0+f0>0 then
    if claws then x,z,pitch=x-2.2*w0+4.4*h0+1.6*f0,z+.4*w0-.6*h0,pitch-.12*w0+.1*h0
    else
      x,z,pitch,tail=x-2.6*w0+5.4*h0+1.8*f0,z+.8*w0-1.3*h0-.4*f0,pitch-.44*w0+.28*h0+.08*f0,tail+.22*w0-.08*h0
      lift0,rise2,stab0,jaw=.9*w0,.2*w0,.9*h0+.4*f0,(jaw+1.2*w0+.3*f0)*(1-.9*h0)
    end
  end
  if claws then
    if act=='heavy' or act=='spit' or act=='web' then
      x,z,pitch,tail=x-3.6*wind+9*hit+4.5*follow,z-.8*wind+.6*hit+.2*follow,pitch-.12*wind+.2*hit+.1*follow,tail-.06*wind+.1*hit
    elseif act=='roar' then x,z,pitch,tail,jaw=x-2*k,z+1.4*k,pitch-.22*k,tail+.16*k,jaw+.8*k
    elseif act=='flinch' then x,z,roll,pitch,tail=x-4.4*k,z-.6*k,roll+.16*k,pitch-.2*k,tail-.1*k
    elseif act=='leap' then
      local c,f=4*wind*max(0,1-wind-hit),wind*wind
      x,z,pitch,jumps=x-1.5*c,z-2.4*c+1.2*f-2.2*hit-follow,pitch-.1*c-.12*f+.1*hit,f
    elseif act=='sweep' then yaw,x,z=yaw+.5*wind-.55*hit-.25*follow,x-wind+1.5*hit,z-.8*(wind+hit)
    elseif act=='burrow' then sink=k z,fold,pitch=z-(z+2)*k,.8*k,pitch*(1-k)
    elseif act=='kneel' then z,pitch,wide=z+(2.6-z)*k,pitch+.06*k,1+.12*k
    elseif act=='stuck' then
      -- It pulls at its sting with the whole body.
      local q=max(0,sin(slow*3))
      x,z,pitch,tail=x+(7.5-2.6*q)*k,z+(m.z-.4+.7*q-z)*k,pitch+(.18-.1*q-pitch)*k,tail+(.1-tail)*k
    elseif act=='tap' then rise,rx,ry,rz,side=k,10.5,11.5,6,99
    -- A scorpion has no silk. It sways in place of the weaving.
    elseif act=='weave' then x,z,pitch,yaw,roll=x-1.5*k,z+1.8*k,pitch-.18*k,yaw+.2*sin(u*TAU*2)*k,roll+.1*sin(u*TAU*2-1)*k end
  elseif act=='roar' then
    local q=sin(u*TAU*5)*k
    x,z,pitch,tail=x-3*k,z+5.4*k,pitch-.95*k,tail+.5*k+.03*q
    rise,rise2,rx,ry,rz,wave,jaw=k,rise2+.85*k,3,14.5,34,q*1.6,jaw+(1.1+.25*q)*k
  elseif act=='flinch' then
    -- The blow throws the front up and back.
    x,z,pitch,roll,tail=x-6.5*k,z+2.4*k,pitch-.6*k,roll+.2*k,tail+.15*k
    rise,rise2,rx,ry,rz,jaw=k,rise2+.6*k,6,14,24,jaw+k
  elseif act=='heavy' then
    x,z,pitch,tail=x-3.4*wind+6*hit+3.2*follow,z+6.2*wind-1.8*hit-.9*follow,pitch-1.05*wind+.34*hit+.14*follow,tail+.56*wind+.1*hit
    rise,rise2,rx,ry,rz=wind,rise2+.6*wind,2,7,36.5
    -- The legs shake before they come down.
    wave,stab,sx,sy,jaw=1.5*sin(u*TAU*9)*wind,hit+.8*follow,21,4.2,jaw+1.1*wind+.5*hit+.3*follow
    z=z+.5*sin(follow*22)*follow
  elseif act=='leap' then
    local c,f=4*wind*max(0,1-wind-hit),wind*wind
    x,z,pitch,tail=x-1.5*c,z-3.6*c+1.5*f-3.6*hit-1.7*follow,pitch-.16*c-.2*f+.14*hit,tail+.12*f-.1*hit
    jumps,wide,jaw=f,1+.14*hit+.06*follow,jaw+.9*f
  elseif act=='web' then
    x,z,pitch=x-2*wind-3*hit-follow,z+5.4*wind+6.4*hit+2.4*follow,pitch-.5*wind-.9*hit-.28*follow
    tail=tail-.95*wind-1.75*hit-.6*follow
    rise,rise2,rx,ry,rz,web=.6*wind+hit+.3*follow,rise2+.5*hit,12,14,24,hit
  elseif act=='spit' then
    -- The head goes up with open legs, then it comes down to the front with open fangs.
    x,z,pitch,tail=x-3.4*wind+6.5*hit+2.4*follow,z+4*wind-1.4*hit,pitch-.8*wind+.3*hit+.1*follow,tail+.42*wind-.1*hit
    rise,rise2,rx,ry,rz,jaw=.9*wind+.35*hit,rise2+.3*wind,10,16.5,17,jaw+.4*wind+1.6*hit+.7*follow
  elseif act=='weave' then
    -- The spider sits up. Its four front feet pull a net wide and bring it together again.
    local q=sin(u*TAU*3)*k
    x,z,pitch,tail=x-3*k,z+5*k,pitch-.8*k,tail+.42*k+.03*q
    rise,rise2,rx,ry,rz,qx,qy,qz,jaw=k,max(rise2,k),12.5,8.5+2.6*q,29+1.4*q,qx+(17-qx)*k,qy+(9-qy)*k-2*q,qz+(12.5-qz)*k-1.6*q,jaw+.35*k
    -- With a blow, the feet throw the net.
    if u>(p.at or 1) then local f=min(1,(u-p.at)*9) x,pitch,rx,ry,rz,qx,qy,jaw=x+4*f*k,pitch+.3*f*k,rx+7*f,ry+5*f,rz-9*f,qx+3*f,qy+7*f,jaw+.8*f*k end
  elseif act=='hang' then
    pitch,yaw,z,x=pitch+1.42*k,yaw+.3*sin(slow)*k,z+(9-z+.6*sin(slow))*k,x+(2+1.2*sin(slow+.6))*k
    fold,free,tail=k,k,tail-.1*k
  elseif act=='sweep' then
    -- Both front legs go up on the left side and cut across to the right side.
    yaw,x,z,pitch=yaw+.6*wind-.55*hit-.2*follow,x-2.5*wind+3.5*hit+follow,z+2*wind-.6*hit,pitch-.34*wind+.06*hit
    rise,rx,ry,rz,side=min(1,wind+hit+follow),12.5*wind+18*hit+16*follow,4.5,22*wind+3.5*hit+1.5*follow,12*wind-12*hit-9*follow
  elseif act=='burrow' then
    -- A spider presses itself flat on the ground and lies in wait.
    z,wide,pitch,tail=z+(3.2-z)*k,1+.16*k,pitch*(1-k),tail-.1*k
  elseif act=='kneel' then
    -- The spider lies down with a low head, and its front legs point to the hero.
    x,z,pitch,tail=x-2*k,z+(3.7-z)*k,pitch+.34*k,tail-.04*k
    rise,rx,ry,rz,jaw=k,19,4.4,0,jaw*(1-k)
  elseif act=='stuck' then
    -- The two front legs are deep in the ground, and the spider pulls at them.
    local q=max(0,sin(slow*3))*k
    x,z,pitch,stab,sx,sy=x+3.4*k-2.6*q,z-.8*k+.8*q,pitch+.12*k-.12*q,k,21,4.2
  elseif act=='tap' then rise,rx,ry,rz,side,z,pitch=k,16.5,9,13,99,z+.6*k,pitch-.1*k
  elseif act=='clean' then
    pitch,z=pitch-.14*k,z+.5*k
    rise,rx,ry,rz,wave=k,8.6,1.6,7.4,sin(u*TAU*7)*1.5*k
  elseif act=='snap' then
    local q=max(0,sin(u*TAU*2.5))*k
    x,z,pitch,jaw=x+1.6*q,z-.8*k,pitch-.16*k,jaw+1.5*q
  end
  if fall>0 and claws then
    z,pitch,yaw,wide=z+(2.5-z)*fall,pitch*(1-fall),yaw*(1-fall),1+.3*fall
  elseif fall>0 then
    -- The legs give way, then the spider rolls on its back and draws its legs in.
    local f=max(0,min(1,(fall-.25)/.75))
    f=f*f*(3-2*f)
    z=z+(6.7-z)*fall+3*sin(f*pi)
    roll,pitch,yaw,tail=roll+pi*f,pitch*(1-fall)+.16*f,yaw*(1-fall),tail*(1-fall)
    fold,free,jaw=max(f,fold*(1-fall)),max(free,min(1,fall*4)),jaw*(1-fall)+.5*f
  end
  carry(x,y,z,yaw,pitch,roll)
  joint(BODY+1,BODY,-3.8,0,.4,swing,tail,0)
  -- A foot moves back at the speed of the ground, and it moves around the body in a turn.
  local duty=.62-.12*run
  local way=m.stride
  local far=duty*.5*(way[1]+(way[2]-way[1])*run)*pace
  local go,round,high=far*(1-abs(turn)),-turn*far/m.turn,(2.6+1.2*run)*pace
  for n=0,7 do
    local i,q=n%4,m.legs[n]
    local v=p.step+(i%2==(n<4 and 0 or 1) and 0 or .5)-i*.04
    v=v-floor(v)
    local f,h=1-2*v/duty,0
    if v>duty then v=(v-duty)/(1-duty) f,h=-1+2*v*v*(3-2*v),sin(v*pi)*high end
    local c,g=cos(round*f),sin(round*f)
    local fx,fy=q[4]*wide,q[5]*wide
    fx,fy=fx*c-fy*g+go*f,fx*g+fy*c
    local up,d=0,n<4 and 1 or -1
    if i==0 then
      if lift0+stab0>0 then
        fx,fy,h=fx+(14.5-fx)*lift0,fy+(11.5*d-fy)*lift0,h+(18-h)*lift0
        fx,fy,h=fx+(18.5-fx)*stab0,fy+(8.5*d-fy)*stab0,h*(1-stab0)
      end
      -- A tap uses one front leg after the other.
      local w=side==99 and max(0,d*sin(u*TAU*2))*rise or rise
      local e=side==99 and 0 or side
      fx,fy,h=fx+(rx-fx)*w,fy+(ry*d+e-fy)*w,h+(rz+wave*d-h)*w
      fx,fy,h=fx+(sx-fx)*stab,fy+(sy*d+e-fy)*stab,h*(1-stab)
      up=max(lift0,w*min(1,rz*.06))
    elseif i==1 then
      fx,fy,h=fx+(qx-fx)*rise2,fy+(qy*d-fy)*rise2,h+(qz-wave*d-h)*rise2
      up=rise2*.8
    end
    if jumps>0 then local j=jump[i+1] leg(n,q[1],q[2],q[3],fx,fy,h,q[6],q[7],q[8],max(up,.6*jumps),free,m.z,jumps,j[1],j[2]*d,j[3],m.fur)
    else leg(n,q[1],q[2],q[3],fx,fy,h,q[6],q[7],q[8],up*(1-fold),free,m.z,fold,q[1]*1.6,(5-1.2*fall)*d,-8-5*fall,m.fur) end
  end
  if claws then
    Z[MOUND],p.under=sink,.7*sink
    if sink>0 then spot(MOUND,ROOT,0,0,0) end
    if sink>.7 then for n=0,7 do Z[LEG+n],Z[TOE+n],Z[FOOT+n]=0,0,0 end end
    joint(JAW,BODY,5.6,1.1,-.3,.3*jaw,.1,0) joint(JAW+1,BODY,5.6,-1.1,-.3,-.3*jaw,.1,0)
    return grip(s,p,act,k,wind,hit,follow,w0,h0,f0,still,slow,sink,z)
  end
  for i=0,1 do
    local d=1-2*i
    joint(JAW+i,BODY,m.jaw,d*m.jaw*.25,-.5,d*.4*jaw,-.75*jaw,0)
    spot(FEEL+i,BODY,9.6+.5*sin(slow*2+i*2)*still+1.2*jaw,d*(3.4+.8*jaw),-4.4+1.2*sin(slow+i*1.7)*still+3*max(lift0,rise))
  end
  if m.rags then
    -- The shreds hang from the middle of the upper leg, and they follow the leg a moment later.
    for n=0,7 do
      local q=m.legs[n]
      local x,y,z=inside(q[4]*.42,q[5]*.42,0)
      hangs(RAG+n,LEG+n,q[1]*.4,0,-1,7.6-n%4*.5,(n<4 and 1 or -1)*(.5*sin(a-n*.8)*pace+.35*sin(slow+n)*still))
    end
  end
  if m.bundles then
    local up=fall>0 and fall or act=='hang' and k or 0
    for i=0,2 do
      local d=i==0 and 1 or i==1 and -1 or 0
      hangs(BUNDLE+i,BODY+1,-6.5-(d==0 and 7 or 0),d*5.2,-1.4,(d==0 and 2.6 or 3)*(1-.6*up),1.3*sin(a-1.2-i)*pace+.8*sin(slow-.6-i)*still)
      stretch(BUNDLE+i,.78,.78,.78) Z[BUNDLE+i]=.78
    end
  end
  if m.weaves then
    Z[NET]=act=='weave' and k>.35 and u<=(p.at or 1) and 1 or 0
    if Z[NET]>0 then
      -- The first axis goes from foot to foot, and the second one from the first pair to the second pair.
      local q,a,b,c=NN+NET*12,NN+FOOT*12,NN+(FOOT+4)*12,NN+(FOOT+1)*12
      for i=0,8,4 do q[i],q[i+1],q[i+2],q[i+3]=b[i+3]-a[i+3],c[i+3]-a[i+3],0,a[i+3] end
    end
  end
  local hang=act=='hang' and k or 0
  Z[THREAD],Z[STRAND]=hang>.5 and 1 or 0,web>.2 and 1 or 0
  if hang>.5 or web>.2 then
    -- The silk leaves the end of the rear body. A thread goes straight up, and a web flies to the front.
    local e=pitch+tail
    spot(hang>.5 and THREAD or STRAND,ROOT,x-3.8*cos(pitch)+.4*sin(pitch)-16*cos(e)+.8*sin(e),0,z+3.8*sin(pitch)+.4*cos(pitch)+16*sin(e)+.8*cos(e))
  end
end}
end
local LINK=8
do -- Snakes. The head is node 1 and its jaw node 2. The body is a chain of links from the tail to the neck.
local TONGUE,HOOD,FOAM,HEAP=3,34,35,42
local N,STEP,WAVE=24,1.9,24
-- The radius of each link.
local thick={}
for i=0,N do
  local u=i/N
  thick[i]=u<.55 and .4+2.2*(1-(1-u/.55)^2) or 2.6-1.05*min(1,((u-.55)/.33)^1.5)
end
-- The places of the links in the present pose.
local X,Y,H={},{},{}
-- The options of a snake: sign is rings or diamonds. hood, fin, horn and rattle add these parts in their colour. A snake that
-- swims shows its loops above the water, and rise adds links to its neck.
M.serpent={acts={'flinch','roar','heavy','coil','spit','dive','sweep','leap','taste','rattle','kneel'},idle={{'taste',2.2}},build=function(s,o)
  local m=s.m
  local k,c,band=o.k or 1,o.c,o.band or o.c
  local belly,px=o.belly or band,max(1,floor(k+.3))
  m.size,m.stride,m.bend=k,o.swim and {26,26,0,1,3} or {WAVE,WAVE,0,1,5},1.6
  m.swim,m.fin,m.hood,m.rise,m.seat=o.swim,o.fin and true,o.hood and true,o.rise or 0,{LINK+N-10,0,0,2.4}
  local rings=o.sign~='diamonds'
  for i=1,N do bond(s,LINK+i-1,0,0,0,LINK+i,0,0,0,thick[i-1],thick[i],rings and i%3==0 and band or c) end
  if not rings then for i=3,N-2,2 do s.node=LINK+i egg(s,0,0,thick[i]*.5,1.75,thick[i]*.8,thick[i]*.62,band) end end
  -- The belly shows when the front of the body rises.
  for i=N-10,N-1 do local r=thick[i] bond(s,LINK+i,0,0,-r*.42,LINK+i+1,0,0,-r*.42,r*.82,r*.8,belly) end
  if o.hood then
    -- The hood has two eyes on its back and a pale front.
    s.node=HOOD
    egg(s,-.6,0,.2,5.6,6.3,1.1,c) egg(s,3.2,0,.2,4,4.4,1.1,c) egg(s,-.4,0,-.45,5,5.3,.9,belly)
    for d=-1,1,2 do egg(s,.2,d*2.9,.95,1.5,1.55,.6,o.hood) egg(s,.4,d*2.9,1.35,.65,.7,.45,belly) end
  end
  if o.fin then
    for i=2,N-3 do local r=thick[i] local h=r*(1.1+.5*(i%2)) s.node=LINK+i tri(s,{1.3,0,r*.7},{-1.5,0,r*.7},{-2,0,r+h},o.fin,.6) limb(s,-.4,0,r*.6,-1.8,0,r+h,.45,.2,o.spine or band) end
  end
  s.node=BODY
  egg(s,2,0,.4,3.9,2.8,1.95,c) egg(s,4.9,0,.1,2.6,2,1.4,c)
  for d=-1,1,2 do
    limb(s,.8,d*1.8,1.7,4.2,d*1.55,1.5,.75,.45,band)
    dot(s,3.7,d*2.05,1.2,o.eye or 0xffd34a,1.8,px+1,px+1) dot(s,7,d*.8,.7,ink,1.5,px,px)
    limb(s,5.6,d*1.05,-.6,5.3,d*1.05,-2.8,.48,.1,bone)
  end
  if o.horn then for d=-1,1,2 do limb(s,.2,d*1.5,1.6,-3.6,d*2.6,4.4,.8,.15,o.horn) end end
  if o.fin then for d=-1,1,2 do for j=0,1 do tri(s,{.6,d*2,.8-j},{0,d*1.9,-.6-j},{-3.4-j*.4,d*(4.6-j*.6),2.6-j*3},o.fin,.8) end end end
  s.node=BODY+1
  egg(s,3.1,0,-.5,3.7,2,.85,belly) limb(s,1.6,0,.15,5,0,.12,1.1,.9,0xc8485a)
  s.node=TONGUE
  limb(s,0,0,0,2.6,0,0,.36,.3,0xe8455a) for d=-1,1,2 do limb(s,2.6,0,0,4.2,d*.8,.2,.3,.15,0xe8455a) end
  if o.rattle then s.node=LINK for i=0,2 do ball(s,-.6-i*1.1,0,.2,.85-i*.15,o.rattle) end end
  if o.swim then for i=0,6 do s.node=FOAM+i egg(s,0,0,0,3.4,3.4,.42,0xc4e4ec) end
  else
    -- The earth above a snake that is in the ground.
    s.node=HEAP
    for _,q in ipairs{{0,0,6.4,2.3},{4.6,2.8,2.8,1.6},{-4.4,-2.6,3.2,1.8},{-2.6,3.6,2.2,1.2}} do egg(s,q[1],q[2],-.2,q[3],q[3]*.82,q[4],o.sand or 0x84693f) end
  end
end,move=function(s,p)
  local m=s.m
  local act,u,k=p.act,p.u or 0,p.k or 0
  local wind,hit,follow,w0,h0,f0=share(p)
  local fall,pace,turn=p.fall,p.pace,p.turn or 0
  local a,slow=TAU*p.step,TAU*p.time
  local still,swim=(1-pace)*(1-fall),m.swim
  -- The neck: the angle of its lower and of its upper half, the number of links in it, and how far they stretch.
  local low,high,links,long=1.2-.65*pace+.07*sin(slow)*still,.12-.12*pace,9,1
  -- The rear body: the shift of the front, how close the links lie, and the size of the wave.
  local shift,pack,wave,sway=0,1,1,.1*sin(slow-.7)*still
  local nod,jaw,hood,coil,under,whip,bow=.05,0,.12,0,0,0,0
  if swim then low,high,links=1.5-.2*pace+.06*sin(slow)*still,.35-.1*pace,9+m.rise,1 end
  if w0+h0+f0>0 then
    -- A bite: the neck draws back in the shape of an S, then the head shoots forward.
    low,high,links=low+1.1*w0-(low-(swim and .6 or .24))*h0-.2*f0,high+.7*w0-(high+.1)*h0,links+3*(w0+h0+f0*.6)
    long,shift,jaw,nod,hood=1+.3*h0+.1*f0,-3*w0+5.5*h0+2.4*f0,.95*w0+.6*h0,nod+.2*w0,hood+.6*w0+.3*h0
  end
  if act=='roar' then
    low,high,links=low+(1.7-low)*k,high+(1.05-high)*k,links+5*k
    sway,nod,jaw,hood=sway+.24*sin(u*TAU*2.5)*k,nod+.3*k,jaw+.95*k,hood+(1-hood)*k
  elseif act=='flinch' then
    low,high,shift,sway,jaw,nod=low+.9*k,high+1.1*k,shift-3*k,sway+.45*k,jaw+.7*k,nod-.6*k
  elseif act=='heavy' or act=='leap' then
    local w=min(1,wind+hit+follow)
    links,low,high=min(17,links+6*w),low+1.35*wind-(low-(swim and .72 or .28))*hit+(.45-low)*follow*.6,high+.75*wind-(high+(swim and .3 or .16))*hit
    long,shift,pack,wave=long+.42*hit+.12*follow,shift-4*wind+9*hit+4*follow,1-.2*wind+.1*hit,1+.35*wind-.5*hit
    sway=sway+.14*sin(u*TAU*4)*wind
    jaw,nod,hood=jaw+1.05*wind+.75*hit+.2*follow,nod+.35*wind-.05*hit,hood+.75*w
  elseif act=='spit' then
    links,low,high=links+3*(wind+hit+follow*.5),low+1*wind+.5*hit+.2*follow,high+.8*wind-.35*hit
    shift,nod,jaw,hood=shift-2*wind+3*hit+follow,nod-.3*wind+.15*hit,jaw+.25*wind+1.1*hit+.4*follow,hood+.6*(wind+hit)
  elseif act=='coil' then coil,hood=k,hood+.35*k
  elseif act=='kneel' then coil,bow=k,k        -- The head lies on the coils.
  elseif act=='dive' then
    -- The snake goes into the ground or into the water and comes out again. In a pose that stays, it is out of sight.
    under=u==1 and k or max(0,min(1,u<.5 and u/.42 or (1-u)/.42))*k
  elseif act=='sweep' then whip,shift,low,jaw=3.5*wind-4.4*hit-2.6*follow,shift-wind+2*hit,low+.35*wind-.2*hit,jaw+.6*(wind+hit)
  elseif act=='taste' then low,links,sway,high=low+.55*k,links+3*k,sway+.22*sin(u*TAU*1.5)*k,high+.1*k
  elseif act=='rattle' then low,links,hood,jaw=low+.5*k,links+2*k,hood+.5*k,jaw+.2*k end
  local live=1-fall
  if fall>0 then low,high,links,hood,jaw,nod,sway,shift,under=low*live,high*live,links*live+7*fall,hood*live,jaw*live+.55*fall,nod*live,sway*live+.3*fall,shift*live,under*live wave=wave+.35*fall end
  local base=N-links
  local rear=pack*STEP
  -- The height of the point at which the neck begins.
  local b=floor(base)
  local foot=swim and -1.5*live or thick[b]+(thick[b+1]-thick[b])*(base-b)
  -- The body lies in the track of its head, because the wave runs back along it at the speed of the snake.
  local x,z=0,0
  for i=0,N do
    local r=thick[i]
    local v=(i-base)/links
    local f=a+i*rear*TAU/WAVE
    local y=3.6*wave*(1-.8*max(0,min(1,v*1.3)))*sin(f)*(swim and .35+.65*fall or 1)
    if v<=0 then
      x,z=-21.5+i*rear+shift*i/base,r
      -- The loops of a snake that swims become flat where the neck begins.
      if swim then z=(5.2*sin(a+i*rear*TAU/26)-.1)*live*min(1,(base-i)*.3)-1.5*live end
    else
      -- The neck begins at a point between two links, so it grows without a jump.
      local g=min(1,v*2.4)*(low+(high-low)*v*v*(3-2*v))
      local q=STEP*long
      if i-base<=1 then x,z,q=-21.5+base*rear+shift,foot,q*(i-base) end
      x,z=x+cos(g)*q,z+sin(g)*q
      y=y+sway*v*v*16
    end
    X[i],Y[i],H[i]=x,y,z
  end
  -- The tail follows the turn of the head later. A whip bends the rear half to the side.
  if abs(turn)>.02 or whip~=0 then
    local b=(turn*m.bend+whip)/38
    if abs(b)<1e-4 then b=1e-4 end
    for i=0,N do
      local d=2-X[i]
      if d>0 then
        local e=b*d
        local c,g,y=cos(e),sin(e),Y[i]
        X[i],Y[i]=2-g/b-y*g,-(1-c)/b+y*c
      end
    end
  end
  if coil>0 then
    for i=0,N do
      local j=N-7-i
      local cx,cy,cz
      if j>=0 then
        local g,r=.6-j*.45,3.6+j*.33
        cx,cy,cz=cos(g)*r-1.5,sin(g)*r,thick[i]+max(0,3.4-j*.32)
      else
        local v=-j/7
        cx,cy,cz=1.6*(1-v)^2-5*v*(1-v)*(1-bow)+(4.6+3.6*bow)*v*v,2*(1-v)^2+sway*v*v*10,5.6+v*(9.5-9.1*bow)+(.5-.3*bow)*sin(slow)*v
      end
      X[i],Y[i],H[i]=X[i]+(cx-X[i])*coil,Y[i]+(cy-Y[i])*coil,H[i]+(cz-H[i])*coil
    end
  end
  -- A dark shape below the water stays in sight.
  p.under=swim and 0 or under
  -- The hole of a dive: its place, the size of the earth on it, and how far the body has gone along its track, in links.
  local hx,hy,heap,gone=0,0,0,0
  if under>0 then
    -- The body slides along its own track: over an arch into a hole in front of the head, and later out of a hole behind the tail.
    local ax,ay,az=X[N],Y[N],H[N]
    local R=max(4,az*.5)
    heap,gone=min(1,under*4),under*sqrt(under)
    if u<.5 or u==1 then
      hx,hy,gone=ax+R,ay,gone*(N+(R*.57+az+3.5)/STEP)
      if u<1 then heap=min(heap,max(.15,(.5-u)*20)) end
      for i=0,N do
        local v=i+gone
        if v<N then
          local j=floor(v)
          v=v-j
          X[i],Y[i],H[i]=X[j]+(X[j+1]-X[j])*v,Y[j]+(Y[j+1]-Y[j])*v,H[j]+(H[j+1]-H[j])*v
        else
          v=(v-N)*STEP
          local g=min(pi/2,v/R)
          X[i],Y[i],H[i]=ax+R*sin(g),ay,az-R*(1-cos(g))-v+g*R
        end
      end
    else
      -- This track is longer, because the head starts deep in the ground.
      ax,ay,az=X[0],Y[0],H[0]
      hx,hy,heap,gone=ax-7.3,ay,min(heap,max(.15,(u-.5)*20)),gone*(N+(20+az)/STEP)
      for i=N,0,-1 do
        local v=i-gone
        if v>0 then
          local j=min(N-1,floor(v))
          v=v-j
          X[i],Y[i],H[i]=X[j]+(X[j+1]-X[j])*v,Y[j]+(Y[j+1]-Y[j])*v,H[j]+(H[j+1]-H[j])*v
        else
          v=-v*STEP
          local g=max(0,min(pi/2,(v-8)/2.5))
          X[i],Y[i],H[i]=ax-.6*min(8,v)-2.5*sin(g),ay,az+2.5*(1-cos(pi*min(1,v/8)))-2.5*(1-cos(g))-max(0,v-8-g*2.5)
        end
      end
    end
  end
  local foam=0
  for i=0,N do
    local x,y,z,n,r=X[i],Y[i],H[i],LINK+i,thick[i]
    if m.fin or i>=N-10 then
      local j=min(i,N-1)
      aim(n,ROOT,x,y,z,X[j+1]-X[j],Y[j+1]-Y[j],H[j+1]-H[j])
    else spot(n,ROOT,x,y,z) end
    -- A link that sinks becomes thin before it goes out of sight.
    if (under>0 or swim) and z<0 then Z[n]=max(0,1+z/r) end
    if swim and i>0 and foam<7 and (z>-.5)~=(H[i-1]>-.5) then
      spot(FOAM+foam,ROOT,x,y,0) Z[FOAM+foam]=(.6+.3*r)*(.9+.1*sin(slow*2+i))*min(1,.15+abs(z-H[i-1]))
      foam=foam+1
    end
  end
  if swim then
    if heap>0 then
      -- The water boils where it goes in.
      for j=0,2 do
        local f,g=min(6,foam+j),j*2.6+slow
        spot(FOAM+f,ROOT,hx+(j>0 and cos(g)*5.5 or 0),hy+(j>0 and sin(g)*5.5 or 0),0) Z[FOAM+f]=(j==0 and 1.1 or .55)*(1+.25*sin(slow*2+j*2))*heap
      end
      foam=foam+3
    end
    for i=foam,6 do Z[FOAM+i]=0 end
  else
    Z[HEAP]=heap>0 and 1 or 0
    if heap>0 then spot(HEAP,ROOT,hx,hy,.3*sin(slow*2)) stretch(HEAP,heap,heap,heap) end
  end
  local yaw,tilt=sway*1.6+.16*cos(a+N*rear*TAU/WAVE)*pace*(1-coil),nod+.12*sin(slow+1)*still*(1-bow)+.05*coil+.1*bow
  if gone>0 then
    -- The head follows the track.
    local dx,dy,w=X[N]-X[N-1],Y[N]-Y[N-1],min(1,gone*.4)
    tilt=tilt+(max(-.7,atan2(H[N-1]-H[N],sqrt(dx*dx+dy*dy)))-tilt)*w
    yaw=yaw*(1-w)+(dx>.2 and atan2(dy,dx) or 0)*w
  end
  joint(BODY,ROOT,X[N],Y[N],H[N],yaw,tilt,2.4*fall)
  -- The head becomes small in the hole and is out of sight below the ground. Its nose goes in first and comes out first.
  local size=1
  if gone>0 then
    local q=sin(tilt)
    if u<.5 or u==1 then size=(H[N]+1.5)/(1.5+3.5*max(.3,q)) else size=1+H[N]/(3.5*max(.3,-q)) end
    size=max(0,min(1,size))
    stretch(BODY,size,size,size)
  end
  joint(BODY+1,BODY,.2,0,-.5,0,jaw,0)
  -- The tongue slides out now and then. It stays in the mouth in a bite and in a dive, and it hangs out at death.
  local lick=max(0,min(1,sin(slow*2)*5-1))
  if act=='taste' then lick=lick*(1-k)+max(0,min(1,sin(u*TAU*5)*5-1))*k elseif act and act~='coil' and pace>0 then lick=lick*(1-k) end
  lick=lick*max(0,min(1,2.4-6*jaw))*max(0,1-gone)*live+fall
  joint(TONGUE,BODY,2+4.6*lick,0,-.7,0,.25+.25*sin(slow*6),0)
  if lick==0 or size<1 then Z[TONGUE]=0 end
  if size<1 then Z[BODY],Z[BODY+1]=size,size end
  if m.hood then
    local n=N-5
    aim(HOOD,ROOT,X[n],Y[n],H[n],X[n+2]-X[n-2],Y[n+2]-Y[n-2],H[n+2]-H[n-2]) hood=min(1,hood) stretch(HOOD,.4+.6*hood,.2+.8*hood,1)
    Z[HOOD]=Z[LINK+n]
  end
  if act=='rattle' or act=='coil' then spot(LINK,ROOT,X[0],Y[0]+.5*sin(u*TAU*9+slow*8)*k,H[0]+3*k) end
end}
end
do -- Bats and birds. The body is node 1, the head node 2 and the lower jaw node 3.
local JAW,EAR,ARM,PALM,PRONG,FOOT=3,4,8,10,12,24
local N=Rig.N
-- The five ends of a wing: the angle from the side to the back, and the length.
local fingers={{-.14,1},{.2,.72},{.5,.98},{.92,.68},{1.34,.86}}
-- Place one wing on the body. The arm rises by the angle lift and the hand by the angle tip. shut closes the wing like a fan,
-- sweep turns it to the back, and puff bends its rear edge up.
local function wing(row,i,x,y,z,arm,hand,lift,tip,shut,sweep,puff)
  local d=1-2*i
  local cs,ss,cl,sl=cos(sweep),sin(sweep),cos(lift)*d,sin(lift)
  local u,v=arm*(.45-.27*shut),-arm*(.18+.3*shut)
  spot(ARM+i,BODY,x+v*cs-u*ss,y*d+(u*cs+v*ss)*cl,z+(u*cs+v*ss)*sl)
  u,v=arm*(.96-.76*shut),arm*(.12+.08*shut)
  local wx,wy,wz=x+v*cs-u*ss,y*d+(u*cs+v*ss)*cl,z+(u*cs+v*ss)*sl
  spot(PALM+i,BODY,wx,wy,wz)
  local ct,st=cos(tip)*d,sin(tip)
  for j=1,5 do
    local f,l=row[j][1],row[j][2]*hand
    f=f+(1.62+.03*j-f)*shut+sweep*(1-shut)
    u,v=l*cos(f),l*sin(f)
    spot(PRONG-1+i*5+j,BODY,wx-v,wy+u*ct,wz+u*st+puff*v)
  end
end
-- The places of the joints of a wing around a bat that hangs: the elbow, the wrist and the five ends, on the axes of its body.
local cloak={{1.2,3,-.2},{4.6,2.5,-1.9},{-5.8,.3,-3.2},{-3.6,1.6,-3.7},{-6.4,2.2,-1.9},{-4,3.5,-.7},{-5.4,2.3,1.3}}
local function wrap(w)
  local q=N+BODY*12
  for i=0,1 do
    for j=1,7 do
      local c=cloak[j]
      local x,y,z=c[1],c[2]*(1-2*i),c[3]
      local m=N+(j<3 and ARM-2+j*2+i or PRONG-3+i*5+j)*12
      for b=0,8,4 do m[b+3]=m[b+3]+(q[b]*x+q[b+1]*y+q[b+2]*z+q[b+3]-m[b+3])*w end
    end
  end
end
M.bat={acts={'flinch','roar','heavy','dive','screech','perch','twitch','swoop'},idle={{'twitch',1.6},{'swoop',1.4}},build=function(s,o)
  local m=s.m
  local k,c=o.k or 1,o.c
  local skin,fur,ear,px=o.wing or c,o.belly or o.wing or c,o.ear or 0xc8808a,max(1,floor(k+.3))
  m.size,m.floats,m.flap,m.seat=k,true,o.beat or 4.4/sqrt(k),{BODY,-.8,0,2.8}
  for i=0,1 do
    local d=1-2*i
    local e,w,hip={0,0,0,ARM+i},{0,0,0,PALM+i},{-3,d*1.3,-.4,BODY}
    local function at(j) return {0,0,0,PRONG-1+i*5+j} end
    for j=1,4 do tri(s,w,at(j),at(j+1),skin) end
    tri(s,e,w,at(5),skin) tri(s,e,at(5),hip,skin) tri(s,{1.4,d*1.6,1.2,BODY},e,hip,skin)
    bond(s,BODY,1.4,d*1.6,1.2,ARM+i,0,0,0,1.1,.75,c) bond(s,ARM+i,0,0,0,PALM+i,0,0,0,.75,.6,c)
    for j=1,5,2 do bond(s,PALM+i,0,0,0,PRONG-1+i*5+j,0,0,0,.5,.2,c) end
    s.node=PALM+i limb(s,0,0,0,1.5,d*.2,.9,.4,.1,o.claw or bone)
    bond(s,BODY,-2.6,d*.9,-.8,FOOT+i,0,0,0,.7,.45,c)
    s.node=FOOT+i for q=-1,1 do limb(s,0,0,0,-.9,q*.5,-.6,.3,.1,o.claw or bone) end
    s.node=EAR+i
    tri(s,{.5,-d*.9,0},{.2,d*1.2,-.6},{-1.2,d*1.4,4.6},c,.4) tri(s,{-1.1,-d*.3,-.3},{.2,d*1.2,-.6},{-1.2,d*1.4,4.6},c,.2) tri(s,{.7,-d*.4,.4},{.5,d*.8,0},{-.9,d*1.2,3.4},ear,1)
  end
  s.node=BODY
  egg(s,0,0,0,3.6,2.9,3.1,c) egg(s,1.1,0,-1,2.5,2.4,2.3,fur)
  for i=-2,2 do local a=i*.85 limb(s,2.2,sin(a)*1.7,.5+cos(a)*1.7,1.2,sin(a)*3.3,.6+cos(a)*3.2,1,.15,fur) end
  s.node=BODY+1
  ball(s,0,0,0,2.6,c) egg(s,2,0,-.6,1.4,1.3,1.1,ear) dot(s,3.4,0,-.1,ink,1,px,px)
  for d=-1,1,2 do
    dot(s,2.2,d*1.2,.9,o.eye or 0xffd34a,1.8,px+1,px+1)
    limb(s,2.4,d*.65,-1.1,2.5,d*.6,-2.7,.4,.1,bone)
  end
  s.node=JAW egg(s,1.3,0,-.4,1.6,1.1,.7,c) egg(s,1.5,0,.1,1.4,.9,.5,0x8a2438)
end,move=function(s,p)
  local act,u,k=p.act,p.u or 0,p.k or 0
  local wind,hit,follow,w0,h0,f0=share(p)
  local fall,pace=p.fall,p.pace
  local a,slow=TAU*p.step,TAU*p.time
  -- A wing goes down in the first half of a beat and up in the second half. It closes on its way up.
  local beat=(1-(p.glide or 0))*(1-fall)
  local base,span,tip,shut,sweep,puff=.2,.75,.12,.6*max(0,-sin(a))*beat,.14*pace,.34*sin(a)*beat
  local x,y,z,pitch,yaw,roll=0,0,16,-.12+.3*pace,0,(p.bank or 0)*.6+(p.turn or 0)*.5
  local jaw,nod,turn,ears,hang=0,0,0,0,0
  if w0+h0+f0>0 then
    x,z,pitch,jaw=x-3*w0+6*h0+2*f0,z+4*w0-4.5*h0-1.5*f0,pitch-.35*w0+.75*h0+.1*f0,1.1*w0+.55*h0
    base,tip,sweep,span=base+.8*w0+.25*h0+.1*f0,tip+.9*w0+.2*h0,sweep-.2*w0+.6*h0,span*(1-.85*(w0+h0))
  end
  if act=='dive' and wind+hit+follow==0 and (p.at or 1)==1 then
    -- Without a blow, the dive follows its own time.
    wind,hit,follow=max(0,1-abs(u-.2)*6)*k,max(0,1-abs(u-.45)*5)*k,max(0,min(1,(u-.5)*4,(1-u)*3))*k
  end
  -- It keeps the pose of the blow while it still flies on.
  if act=='dive' then hit,follow=hit+follow*pace,follow*(1-pace) end
  if act=='flinch' then
    x,z,pitch,roll,base,sweep,jaw=x-3.4*k,z+1.5*k,pitch-.75*k,roll+.5*k,base+.5*k,sweep-.6*k,jaw+.7*k
    span=span*(1-.6*k)
  elseif act=='roar' or act=='screech' then
    -- It stands upright in the air with wide wings that shake.
    local g=sin(u*TAU*8)*k
    x,z,pitch,nod,jaw,ears=x-1.5*k,z+3*k,pitch-(pitch+1.3)*k,-.5*k,jaw+1.2*k,-.5*k
    base,tip,sweep=base+(.34-base)*k+.07*g,tip+(.3-tip)*k+.1*g,sweep-.25*k
    span,shut,puff=span*(1-k),shut*(1-k),puff*(1-k)+.25*k
  elseif act=='heavy' or act=='dive' then
    x,z,pitch=x-3.5*wind+8*hit+3*follow,z+8*wind-10*hit-3*follow,pitch-(pitch+.6)*wind+(1-pitch)*hit-.35*follow
    base,sweep,jaw,nod=base+.95*wind+.45*hit+.4*follow,sweep-.2*wind+1.05*hit-.2*follow,jaw+1.1*wind+.9*hit+.2*follow,.3*wind
    span,tip,shut=span*(1-.65*wind-hit),tip+1.1*wind+.5*hit+.5*follow,shut*(1-.65*wind-hit)+.42*hit
  elseif act=='perch' then hang=k
  elseif act=='twitch' then turn,ears,nod=.75*sin(u*TAU)*k,.5*sin(u*TAU*4)*k,-.1*k
  elseif act=='swoop' then local g=sin(u*pi) x,z,pitch,roll=x+3*sin(u*TAU)*k,z-6*g*g*k,pitch+.7*cos(u*pi)*k,roll+.5*sin(u*TAU)*k end
  if fall>0 then
    -- It turns over and lies on the ground with open wings.
    local g=sin(fall*pi)
    x,z,pitch,roll=x*(1-fall),z+(2.6-z)*fall,pitch*(1-fall)+.1*fall,roll*(1-fall)+2*g+.12*fall
    base,tip,shut,sweep,puff=base+(-.12-base)*fall,tip+(-.1-tip)*fall,shut*(1-fall)+.2*fall,sweep*(1-fall)+.2*fall,puff*(1-fall)
    jaw,nod,ears,turn=jaw*(1-fall)+.5*fall,nod*(1-fall)+.35*fall,ears*(1-fall)-.9*fall,turn*(1-fall)
  end
  z=z-1.7*cos(a-.35)*beat*(1-hang)
  if hang>0 then
    -- It hangs with the head down and shows the belly to the front.
    local q=hang*hang*(3-2*hang)
    x,z=x+.5*sin(slow)*hang,z+2*hang
    pitch,roll,yaw=pitch+(pi/2+.07*sin(slow)-pitch)*q,roll+(pi-roll)*q,0
    turn,ears=.6*sin(slow*.5)*hang,.25*sin(slow*2)*hang
  end
  joint(BODY,ROOT,x,y,z,yaw,pitch,roll)
  joint(BODY+1,BODY,3+.4*hang,0,2-1.4*hang,turn,(nod-pitch*.8)*(1-hang)+1.4*hang,-roll*.4*(1-hang)*(1-fall))
  joint(JAW,BODY+1,1.1,0,-1.2,0,.08+.85*jaw,0)
  local lift=base+span*cos(a)*beat
  tip=tip+span*1.25*cos(a-.75)*beat
  for i=0,1 do
    local d=1-2*i
    wing(fingers,i,1.4,1.6,1.2,7,10.5,lift,tip,shut,sweep,puff)
    joint(EAR+i,BODY+1,-.4,d*1.5,1.9,0,-.1-ears*.8,-d*(.12+.3*ears))
    spot(FOOT+i,BODY,-4.2-2.4*hang-2*fall,d*(1+.5*(hit+h0)),-1.9+2.1*hang-1.6*(hit+h0))
  end
  if hang>0 then wrap(hang) end
end}
-- The options of a bird: fly is the height at which the rules keep it, so a bird that perches comes down by it. hook gives it
-- the beak of a hunter, and neck its height. tent folds the tail upright.
local feathers={{-.12,.94},{.14,1.03},{.4,1},{.68,.9},{1,.76}}
local TAIL,KNEE,SHANK=26,28,30
M.bird={acts={'flinch','roar','heavy','dive','screech','perch','peck','preen','look','scratch'},build=function(s,o)
  local m=s.m
  local k,c=o.k or 1,o.c
  local cover,tip,belly,leg=o.wing or c,o.tip or o.wing or c,o.belly or c,o.leg or 0xe8a13c
  local head,beak,px=o.head or c,o.beak or 0xf0a83a,max(1,floor(k+.3))
  m.size,m.flap,m.seat=k,o.beat or (o.fly and 2.7 or 5)/sqrt(k),{BODY,-.6,0,2.6}
  m.fly,m.neck,m.tent=o.fly and o.fly/k,o.neck or 1.4,o.tent and true
  m.arm,m.hand=o.arm or 6.4,o.hand or 9.4
  if o.fly then m.floats,m.soar,m.idle=true,o.soar or 1.1,{{'look',1.8}}
  else m.stride,m.idle={8,14,30,75,5},{{'peck',1.7},{'look',1.8},{'preen',2.4},{'scratch',1.6}} end
  for i=0,1 do
    local d=1-2*i
    local e,w={0,0,0,ARM+i},{0,0,0,PALM+i}
    local rear,root={-4.4,0,-.1,ARM+i},{-3.6,d*1.2,.6,BODY}
    -- The arm with its small feathers, the rear edge of the wing and five long feathers.
    bond(s,BODY,1.8,d*1.5,1.2,ARM+i,0,0,0,1.5,1.3,cover) bond(s,ARM+i,0,0,0,PALM+i,0,0,0,1.3,.9,cover)
    tri(s,{1.6,d*1.6,1.3,BODY},e,rear,cover) tri(s,{1.6,d*1.6,1.3,BODY},rear,root,cover)
    tri(s,e,w,{0,0,0,PRONG+4+i*5},cover) tri(s,e,{0,0,0,PRONG+4+i*5},rear,cover)
    for j=0,4 do bond(s,PALM+i,-.3,0,0,PRONG+i*5+j,0,0,0,.8,.75-(j==0 and .15 or 0),tip) end
    -- The legs.
    bond(s,BODY,-.4,d*1.3,-1.5,KNEE+i,0,0,0,1.6,.75,o.thigh or belly) bond(s,KNEE+i,0,0,0,SHANK+i,0,0,0,.6,.5,leg)
    s.node=SHANK+i
    for q=-1,1 do limb(s,0,0,0,2.2-abs(q)*.3,q*1.2,-.1,.5,.35,leg) end limb(s,0,0,0,-1.3,0,-.1,.45,.3,leg)
    if o.hook then for q=-1,1 do limb(s,2.2-abs(q)*.3,q*1.2,-.1,2.9-abs(q)*.3,q*1.5,-.7,.35,.1,ink) end end
  end
  s.node=BODY
  egg(s,0,0,0,4.6,2.7,2.8,c) egg(s,1.3,0,-.6,3.4,2.5,2.4,belly) egg(s,-3.4,0,.3,2.5,1.7,1.6,c)
  if o.bars then for i=0,2 do for d=-1,1,2 do limb(s,4.3-i*1.2,d*.4,-1.5-i*.35,3.9-i*1.1,d*1.6,-.9-i*.4,.35,.3,o.bars) end end end
  -- The tail opens like a fan.
  s.node=TAIL
  local n,long=o.tent and 4 or 5,o.tail or 7
  for j=1,n do local q=(j-(n+1)/2) limb(s,0,q*.35,-abs(q)*.1,-long+abs(q)*.5,q*1.2,-abs(q)*.25,.75,.95,q%2==0 and (o.fan or cover) or tip) end
  bond(s,BODY,2.9,0,.9,BODY+1,-.3,0,-.6,2,1.7,o.ruff or head)
  s.node=BODY+1
  egg(s,0,0,0,2.3,2,2,head)
  if o.crown then egg(s,-.4,0,.7,2.1,1.9,1.6,o.crown) end
  for d=-1,1,2 do dot(s,1.3,d*1.5,.7,o.eye or ink,1.6,px+(o.hook and 1 or 0),px+(o.hook and 1 or 0)) end
  if o.hook then
    limb(s,1.4,0,.1,3,0,-.1,1.1,.75,o.cere or beak) limb(s,3,0,-.1,3.9,0,-1.5,.75,.15,beak)
    for d=-1,1,2 do limb(s,.6,d*1.3,1.5,2.3,d*.9,.9,.5,.4,o.crown or head) end
  else limb(s,1.5,0,-.1,3.9,0,-.5,.9,.25,beak) end
  s.node=JAW limb(s,0,0,0,1.8,0,-.2,.6,.2,o.hook and o.cere or beak)
  s.node=BODY+1
  if o.comb then
    for i=0,3 do ball(s,1.3-i*1.05,0,2.1-abs(i-1.2)*.25,.85,o.comb) end
    for d=-1,1,2 do ball(s,1.8,d*.5,-1.9,.75,o.comb) end
  end
  if o.crest then for i=0,2 do limb(s,-.6-i*.4,0,1.5,-3.2-i*.4,0,3.4-i*1.1,.6,.15,o.crest) end end
end,move=function(s,p)
  local m=s.m
  local act,u,k=p.act,p.u or 0,p.k or 0
  local wind,hit,follow,w0,h0,f0=share(p)
  local fall,pace,run=p.fall,p.pace,p.run or 0
  local a,slow=TAU*p.step,TAU*p.time
  local flier=m.fly
  -- up is 1 for a bird in the air and 0 for one that stands.
  local up=flier and 1 or p.air or 0
  -- A bird that perches can still use its beak.
  if act=='perch' then up,w0,h0,f0=up*(1-k),p.wind,p.hit,p.follow end
  local down=1-up
  local walk=flier and 0 or pace*down
  local still=(1-pace)*(1-fall)
  local beat=(1-(p.glide or 0))*(1-fall)
  local open,flap=up,beat*up
  local base,span,tip,sweep=.16,.66,.08,.1*(flier and pace or 0)
  local x,y,z,pitch,yaw,roll=0,0,0,0,0,(p.bank or 0)*.6+(flier and p.turn or 0)*.5
  local jaw,nod,look,neck,fan,reach,rise=0,0,0,1,.35,0,0
  -- The body of a bird that flies is level, and a hunter that stands holds itself upright.
  local stand=m.neck>2 and -.12 or -.62
  if w0+h0+f0>0 then
    -- A blow with the beak.
    x,pitch,neck=-2*w0+(3+3*up)*h0+1.5*f0,-.35*w0+(.55+.1*up)*h0+.15*f0,1+.25*w0-.3*h0*down
    rise,nod,jaw=(3*w0-4*h0-f0)*up,-.2*w0+.45*h0,.9*w0+.3*h0
    open,base,span=max(open,.4*w0+.55*h0+.2*f0),base+.55*w0+.3*h0,span*(1-.8*(w0+h0))
    sweep=sweep+.4*h0*up
  end
  if act=='dive' and wind+hit+follow==0 and (p.at or 1)==1 then
    wind,hit,follow=max(0,1-abs(u-.2)*6)*k,max(0,1-abs(u-.45)*5)*k,max(0,min(1,(u-.5)*4,(1-u)*3))*k
  end
  -- It keeps the pose of the blow while it still flies on.
  if act=='dive' then hit,follow=hit+follow*pace,follow*(1-pace) end
  if act=='flinch' then
    -- A bird on the ground beats its wings two times.
    if up==0 then a=TAU*u*2 end
    x,rise,pitch,roll,jaw=x-3*k,rise+2*k,pitch-.55*k,roll+.35*k,jaw+k
    open,base=max(open,.85*k),base+.5*k
    flap,neck=flap+(1-flap)*k*down,neck-.3*k
  elseif act=='roar' or act=='screech' then
    local g=sin(u*TAU*8)*k
    rise,pitch,nod,jaw,neck,fan=rise+1.2*k,pitch-(up>.5 and 1.05 or .3)*k,nod-.6*k,jaw+1.4*k,neck+.35*k*down,.35+.65*k
    open,base,tip,span=max(open,k),base+(.42-base)*k+.07*g,tip+(.4-tip)*k+.1*g,span*(1-k)
  elseif act=='heavy' or act=='dive' then
    -- The claws go first.
    x,rise=x-3.5*wind+8*hit+3*follow,rise+(8*up+3*down)*wind+(8*down-9*up)*hit-2.5*follow*up
    pitch=pitch-.65*wind+(.5*up-.5*down)*hit-.45*follow
    open,base,tip,sweep=max(open,wind+hit+follow*.8),base+.8*wind+.6*hit+.35*follow,tip+.9*wind+.6*hit+.4*follow,sweep-.2*wind+.55*hit*up
    span,reach,jaw,fan=span*(1-.65*wind-hit),.35*wind+hit+.7*follow,jaw+.7*wind+.8*hit,.35+.65*(wind+follow)
  elseif act=='peck' then
    local g=max(0,sin(u*TAU*2.5))
    pitch,neck,nod=pitch+(.55+.25*g)*k,neck-(.75+.4*g)*k,nod+(.9+.25*g)*k
  elseif act=='preen' then look,nod,neck,open,base=2.3*k,nod+(.45+.25*sin(u*TAU*6))*k,neck-.3*k,max(open,.18*k),base+.3*k
  elseif act=='look' then
    local g=floor(u*5)
    look=(g==1 and .9 or g==2 and .5 or g==3 and -.9 or 0)*k
    neck=neck+.12*k
  elseif act=='scratch' then pitch,neck,nod,x=pitch+.4*k,neck-.45*k,nod+.7*k,x-.8*k end
  local way=m.stride
  local swing=0
  if walk>0 then
    -- The head stays in its place while the body moves on, then it moves forward.
    local v=2*p.step-floor(2*p.step)
    local g=way[1]+(way[2]-way[1])*run
    swing=(v<.7 and 1-v/.35 or -1+(v-.7)/.15)*.16*g*walk*(1-.6*run)
    pitch,roll,yaw=pitch+(.05+.22*run)*walk,roll+.06*cos(a)*walk,yaw+.05*cos(a)*walk
    open,neck=max(open,.16*run*walk),neck-.15*run*walk
  end
  -- A bird turns its head with a jerk.
  if act=='perch' or not act and still>0 and not flier then
    local g=floor(p.time*2)%8
    look=look+(g==1 and .8 or g==3 and -.7 or g==4 and -.2 or g==6 and .5 or 0)*still*(act and k or 1)
  end
  local tall=5.6
  z=(tall+.12*sin(slow)*still+.3*cos(2*a)*walk)*down+15*up+rise
  if flier then z=z-m.fly*down end
  z=z-1.5*cos(a-.35)*flap
  pitch=pitch+stand*down*(1-.6*walk)+(-.1+.12*pace)*up
  if fall>0 then
    -- It falls on its back, and its feet point to the sky.
    x,z,pitch,roll,yaw=x*(1-fall),z*(1-fall)+3*fall+2.5*sin(fall*pi)*down,pitch*(1-fall),roll*(1-fall)+2.95*fall,yaw*(1-fall)
    open,base,tip,reach=open*(1-fall)+.72*fall,base*(1-fall)+.1*fall,tip*(1-fall)+.1*fall,reach*(1-fall)
    jaw,nod,neck,look=jaw*(1-fall)+.6*fall,nod*(1-fall)+.3*fall,neck*(1-fall)+.4*fall,look*(1-fall)+.5*fall
  end
  carry(x,y,z,yaw,pitch,roll)
  -- The neck carries the head, and the head stays level.
  local nz=m.neck*neck
  joint(BODY+1,BODY,3.9+swing-.25*nz*down,0,1.5+nz+.4*down,look,nod-pitch*.85,-roll*.6*(1-fall))
  joint(JAW,BODY+1,1.5,0,-.7,0,.1+.7*jaw,0)
  joint(TAIL,BODY,-4,0,.6,0,(m.tent and .95 or .2)*(1-.8*up)*(1-fall)-.25*pitch*up+.08*sin(slow)*still*down,0)
  stretch(TAIL,1,.35+.9*max(fan,up*(p.glide or 0),up*.5*(1-pace)),1)
  local lift=base+span*cos(a)*flap
  tip=tip+span*1.25*cos(a-.75)*flap
  -- A closed wing lies along the body.
  local shut=1-open+open*.5*max(0,-sin(a))*flap
  lift,tip=lift*open-.25*(1-open),tip*open-.2*(1-open)
  for i=0,1 do
    local d=1-2*i
    wing(feathers,i,1.8,1.6,1.3,m.arm,m.hand,lift,tip,shut,sweep*open,.28*sin(a)*flap*open)
    stretch(ARM+i,1-.5*shut,1,1)
    -- The foot stands on the ground, or it lies under the tail in the air.
    local fx,fy,fz=0,1.5*d,.3
    if walk>0 then
      local v=p.step+i*.5
      v=v-floor(v)
      local duty=.58-.1*run
      local far=duty*.5*(way[1]+(way[2]-way[1])*run)*walk
      local f=v<duty and 1-2*v/duty or -1+2*(v-duty)/(1-duty)
      fx,fz=far*f,v<duty and .3 or .3+sin((v-duty)/(1-duty)*pi)*(2.2+run)*walk
    end
    if act=='scratch' and i==0 then local g=u*TAU*3 fx,fz=fx+(1.5-2.8*sin(g))*k,fz+max(0,cos(g))*2.2*k end
    fz=fz-(flier and m.fly*down or 0)
    fx,fy,fz=inside(fx,fy,fz)
    -- Under the tail, or in front with open claws.
    local w=max(up,fall,reach)
    local tx,ty,tz=-5+10.6*reach+4.2*fall,(1.1+.8*reach+.3*fall)*d,-1.7-3.1*reach-4.4*fall
    fx,fy,fz=fx+(tx-fx)*w,fy+(ty-fy)*w,fz+(tz-fz)*w
    local kx,kz,ex,ez=bend(-.4,-1.5,fx,fz,3.1,3.6,-1)
    spot(KNEE+i,BODY,kx,1.3*d+(fy-1.3*d)*.5,kz)
    joint(SHANK+i,BODY,ex,fy,ez,0,-pitch*(1-w)+(2.7-3.5*reach-1.9*fall)*w,0)
  end
end}
end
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
-- A dragon -------------------------------------------------------------------------
-- One plan carries the drakes, the dragons, the wyvern, the young dragon and the mounts that fly. The options are:
--   c belly wing arm bone back eye fire smoke   The colours of the scales, the belly, the skin and the bones of the wings,
--                the horns and claws, the crest, the eyes, the breath and the smoke.
--   k            The size, from 1.2 for a drake to 3 for the greatest dragon. scale is a second name for it.
--   horns        back, curled, crown, antler or none. horn is their length, where 1 is normal.
--   crest        spikes, plates, sail or none. ridge is its height.
--   tailEnd      spade, spikes, club, fin, sting or none
--   legs=2       A wyvern, which walks on the wrists of its wings.
--   head snout neck tail span girth   The size of one part, where 1 is normal.
--   young        From 0 for a grown dragon to 1 for one out of the egg, which has a large head, short wings and small horns.
--   frill        The colour of the fins behind the jaw.
--   rich         More horns, teeth, claws and scales for a boss.
--   hot flame    The belly glows, and fire burns on the back.
--   saddle trim  The colours of the saddle of a mount.
do
local BODY,HIPS,CHEST,SKULL,JAW,FIRE,EYES,LIDS=1,2,3,4,5,6,7,8
local THIGH,SHANK,HOCK,TOES=10,14,18,22      -- Hind left, hind right, front left and front right.
local LINK,TAIL=28,36                        -- 7 nodes for the neck and 10 nodes for the tail.
local ARM,PUFF,FLAME,REIN=48,84,88,94        -- 16 nodes for each wing, 3 clouds of smoke, 6 flames and 2 ends of the reins.
local feet,ceil=paws,math.ceil
local NL,TL=2.95,3.35                        -- The length of one link of the neck and of the tail.
local neckR={4.1,3.55,3.05,2.65,2.35,2.15,2}
local tailR={3,2.65,2.3,1.95,1.62,1.32,1.06,.82,.6,.4}
local TREAD=6.7                              -- The way from the middle of the body to a foot.
local function dim(c,k) return min(255,floor(floor(c/65536)*k))*65536+min(255,floor(floor(c/256)%256*k))*256+min(255,floor(c%256*k)) end

-- Shapes ------------------------------------------------------------------------
-- One horn or one half of a crown. d is the side, h the size of the head and l the length.
local horns={none=function() end}
function horns.back(s,d,h,l,c)
  limb(s,-.4*h,d*1.4*h,1.7*h,-3.4*h*l,d*2.5*h,(1.7+1.8*l)*h,1.05*h,.75*h,c)
  limb(s,-3.4*h*l,d*2.5*h,(1.7+1.8*l)*h,-6.8*h*l,d*2.7*h,(1.7+2.2*l)*h,.75*h,.18*h,c)
end
-- The horn goes back, down and forward around the ear, and its point stands away from the cheek. Each row is a place and a radius.
local curl={{-.4,1.3,1.6,1.3},{-2.6,2.2,3.1,1.25},{-4.7,3,2.6,1.1},{-5.5,3.7,.6,.95},{-4.7,4.3,-1.2,.75},{-2.9,4.9,-2,.5},{-.6,5.6,-1.6,.14}}
local hook={{-.4,1.3,1.6,1.15},{-3.4,2.5,3.1,1},{-5.4,3.7,.6,.75},{-3.6,4.9,-2.4,.14}}
function horns.curled(s,d,h,l,c,rich)
  local t=rich and curl or hook
  for i=1,#t-1 do
    local a,b=t[i],t[i+1]
    limb(s,a[1]*h,d*a[2]*h,a[3]*h,b[1]*h,d*b[2]*h,b[3]*h,a[4]*h,b[4]*h,rich and i%2==0 and dim(c,.84) or c)
  end
end
function horns.crown(s,d,h,l,c)
  for i=0,2 do
    local a=.36+i*.62
    limb(s,-.8*h,d*sin(a)*1.7*h,(.7+cos(a)*1.4)*h,(-4.6+.8*i)*h*l,d*sin(a)*(4.6-.3*i)*h*l,(1+cos(a)*4.8*l)*h,.75*h,.14*h,c)
  end
end
function horns.antler(s,d,h,l,c)
  limb(s,-.4*h,d*1.3*h,1.7*h,-3*h*l,d*2.7*h,4.2*h,.95*h,.65*h,c)
  limb(s,-3*h*l,d*2.7*h,4.2*h,-7.2*h*l,d*3.5*h,6.4*h,.65*h,.14*h,c)
  limb(s,-3*h*l,d*2.7*h,4.2*h,-2.4*h*l,d*4.1*h,7.4*h,.58*h,.14*h,c)
end
-- The end of the tail.
local ends={none=function() end}
function ends.spade(s,o,horn,wing)
  for d=-1,1,2 do
    tri(s,{1.6,0,.3},{-1.2,d*2.9,.1},{-6.2,0,0},d>0 and wing or dim(wing,.84),.5)
    tri(s,{1.6,0,.3},{-1.2,d*2.9,.1},{2.6,d*2.2,.1},d>0 and dim(wing,.84) or wing,.5)
  end
  if o.rich then limb(s,1.6,0,.4,-5.6,0,.3,.7,.2,o.arm or dim(o.c,.86)) end
end
function ends.spikes(s,o,horn)
  for i=0,o.rich and 2 or 1 do for d=-1,1,2 do limb(s,1.6+i*2.6,d*.4,.3+i*.2,-1.4+i*2.2,d*(3.6+i*.3),2+i*.5,.75,.14,horn) end end
end
function ends.club(s,o,horn)
  egg(s,-1.4,0,.2,2.9,2.4,2.1,o.c)
  for d=-1,1,2 do limb(s,-1,d*1.2,.8,-1.8,d*3.5,1.7,.95,.2,horn) end
  limb(s,-1.8,0,1.4,-3.4,0,3.5,.9,.2,horn)
end
function ends.fin(s,o,horn,wing)
  local arm=o.arm or dim(o.c,.86)
  limb(s,1.4,0,.2,-4,0,4,.5,.14,arm) limb(s,1.4,0,.2,-4.8,0,-.4,.5,.14,arm)
  tri(s,{3,0,.3},{-4,0,4},{-2.6,0,1.4},wing) tri(s,{1.4,0,.2},{-2.6,0,1.4},{-4.8,0,-.4},dim(wing,.84))
end
function ends.sting(s,o,horn)
  egg(s,-1.2,0,.4,2.3,1.6,1.6,o.c)
  limb(s,-2.8,0,1,-4.8,0,2.8,.9,.55,horn) limb(s,-4.8,0,2.8,-4.4,0,5,.55,.12,horn)
  ball(s,-1.2,0,1.7,.8,o.fire or 0x9bd84a,true)
end

local function build(s,o)
  assert(horns[o.horns or 'back'] and ends[o.tailEnd or 'spade'],'The horns or the tailEnd of a dragon have an unknown name')
  local m,rich=s.m,o.rich
  local c,belly=o.c,o.belly or 0xe8c070
  local horn,back,wing=o.bone or bone,o.back or dim(o.c,.66),o.wing or o.c
  local arm,skin,belly2=o.arm or dim(c,.86),dim(wing,.84),dim(belly,.86)
  local young=o.young or 0
  local g,h,l=(o.girth or 1)*(1+.06*young),1.12*(o.head or 1)*(1+.5*young),(o.snout or 1)*(1-.3*young)
  local two=o.legs==2
  m.size,m.four,m.two=o.scale or o.k or 1,true,two
  -- The height of the middle of the body, the height of a foot, the circle of the feet and the beats of the wings.
  m.z,m.foot,m.H,m.tread,m.flap=two and 11.2 or 10.4,1.6,8,TREAD,1.5/sqrt(m.size)
  -- A heavy body lies down slowly and dies slowly.
  m.held,m.falls,m.anger=.35+.25*m.size,.4+.34*m.size,true
  -- A large body breathes slowly.
  m.breath=m.size>1.6 and .25 or .5
  -- The fingers of a closed wing lie under the skin. Those of a small wing vanish.
  m.thin=young>.4 and .6 or .45
  m.span,m.neck,m.tail,m.head,m.girth=(o.span or 1)*(1-.3*young),NL*(o.neck or 1)*(1-.25*young),TL*(o.tail or 1)*(1-.3*young),h,g
  m.seat={BODY,5.4,0,5.1}
  -- The least height of the end of each link of the neck. The head needs more room than the neck.
  m.least={}
  for i=1,6 do m.least[i]=max(neckR[i+1]*.8*g,(i-4)*.95*h) end
  -- The chest is deep and the waist is narrow.
  s.node=CHEST
  egg(s,0,0,0,5.3,4.6*g,5.2*g,c)
  bond(s,BODY,1,0,.9,HIPS,0,0,.5,3.8*g,2.7*g,c)
  s.node=HIPS
  egg(s,-1.6,0,.2,4,3.2*g,3.4*g,c)
  for j=0,2 do
    s.node=j<2 and CHEST or BODY
    egg(s,2.7-j*2.7,0,-1.4-j*.5,3.1,(3.6-j*.3)*g,4.2*g,j%2==0 and belly or belly2,o.hot)
  end
  -- Neck, from the chest to the head. Each link has a plate at the throat.
  for i=0,5 do
    local r,q=neckR[i+1]*g,neckR[i+2]*g
    bond(s,LINK+i,0,0,0,LINK+i+1,0,0,0,r,q,c)
    s.node=LINK+i
    egg(s,m.neck*.5,0,-r*.42,m.neck*.62,r*.78,r*.72,i%2==0 and belly or belly2,o.hot and i<4)
  end
  for i=0,8 do bond(s,TAIL+i,0,0,0,TAIL+i+1,0,0,0,tailR[i+1]*g,tailR[i+2]*g,c) end
  -- The crest runs from the head to the tail. Each row is a node, a place on it, the height of the skin there and a length.
  local rows={{LINK+5,.6,2,1.7},{LINK+4,.6,2.1,2.1},{LINK+3,.6,2.3,2.4},{LINK+2,.6,2.6,2.6},{LINK+1,.8,3,2.8},{LINK,.8,3.5,2.9},{BODY,4.4,4.4,3},{BODY,.6,4,3},{HIPS,-.4,3.5,2.8},
    {TAIL,-1,2.8,2.6},{TAIL+1,-1.6,2.5,2.3},{TAIL+2,-1.6,2.1,2.1},{TAIL+3,-1.6,1.8,1.9},{TAIL+4,-1.6,1.5,1.7},{TAIL+5,-1.6,1.2,1.5},{TAIL+6,-1.6,.9,1.3},{TAIL+7,-1.6,.7,1.1}}
  local crest,step,ridge=o.crest or 'spikes',rich and 1 or 2,(o.ridge or 1)*(1-.55*young)
  for i,q in ipairs(rows) do
    local x,z,e=q[2],q[3]*g*.86,q[4]*ridge
    s.node=q[1]
    if crest=='spikes' and (rich or i<10 or i%2==1 and i<16) then limb(s,x+.5,0,z-.2,x-e*.75,0,z+e,.95-.02*i,.14,back)
    elseif crest=='plates' and (rich or i<13) then
      local d=i%2*2-1
      tri(s,{x+1.7,d*.3,z-.2},{x-1.7,d*.7,z-.2},{x-1.3,d*1.5,z+e*1.25},i%4<2 and back or dim(back,1.2))
    elseif crest=='sail' and i%step==1%step and i<(rich and 14 or 9) then
      local n=rows[i+step]
      local w,f=n[3]*g*.86,n[4]*ridge
      e,f=e*1.7,f*1.7
      limb(s,x+.3,0,z-.2,x-e*.55,0,z+e,.5,.16,arm)
      tri(s,{x+.3,0,z},{x-e*.55,0,z+e},{n[2]-f*.3,0,w+f*.55,n[1]},wing) tri(s,{x+.3,0,z},{n[2]-f*.3,0,w+f*.55,n[1]},{n[2],0,w-.2,n[1]},skin)
    end
  end
  s.node=TAIL+9
  ends[o.tailEnd or 'spade'](s,o,horn,wing)
  -- Head.
  local eye,tip=o.eye or 0xffe14a,(3+4.4*l)*h
  m.mouth={SKULL,tip-1.2*h,0,-1.1*h}
  local large=m.size>=1.7
  s.node=SKULL
  egg(s,1*h,0,.5*h,3.1*h,2.5*h,2.2*h,c)
  limb(s,2.6*h,0,.35*h,(2.6+4.6*l)*h,0,-.3*h,1.85*h,1.25*h,c)
  egg(s,tip,0,.1*h,1.35*h,1.35*h,1*h,c)
  for d=-1,1,2 do
    limb(s,.1*h,d*1.8*h,1.8*h,(4-1.4*young)*h,d*(1.15+.3*young)*h,1.35*h,(.85-.4*young)*h,(.5-.2*young)*h,young>.4 and dim(c,.8) or back)
    dot(s,tip+.7*h,d*.7*h,.8*h,dim(c,.4),1.5,1,1)
    horns[o.horns or 'back'](s,d,h*(1-.5*young),(o.horn or 1)*(1-.3*young),horn,rich)
    limb(s,tip-.8*h,d*1*h,-.7*h,tip-.6*h,d*1.05*h,-2.1*h,.45*h,.12*h,bone)
    if o.frill then
      -- The fins behind the jaw.
      for i=0,rich and 1 or 0 do
        limb(s,-.6*h,d*2.1*h,(.4-i)*h,-4.6*h,d*(4.9-.6*i)*h,(2.9-4.2*i)*h,.5*h,.14*h,arm)
        tri(s,{-.6*h,d*2*h,(.9-i)*h},{-4.6*h,d*(4.9-.6*i)*h,(2.9-4.2*i)*h},{-3*h,d*3.4*h,(-1-i)*h},o.frill)
      end
    end
    if rich then
      -- A smaller pair of horns, spikes at the jaw and a row of teeth.
      limb(s,-.6*h,d*2*h,.6*h,-4.6*h,d*3.7*h,1.3*h,.75*h,.14*h,horn)
      limb(s,-.2*h,d*1.9*h,-.9*h,-2.8*h,d*3.1*h,-1.6*h,.75*h,.15*h,horn)
      for i=1,2 do limb(s,tip-(.8+1.7*i)*h,d*(1.05+.2*i)*h,-.7*h,tip-(.7+1.7*i)*h,d*(1.1+.2*i)*h,-1.75*h,.34*h,.1*h,bone) end
    end
  end
  if rich then limb(s,tip-.4*h,0,.7*h,tip-1.1*h,0,2.9*h,.75*h,.14*h,horn) end
  -- Large eyes glow and have a dark slit. Small eyes are bright pixels, and a young dragon has large round ones.
  s.node=EYES
  for d=-1,1,2 do
    if large then egg(s,3*h,d*1.62*h,.7*h,.95*h,.5*h,.4*h,eye,true) dot(s,3.3*h,d*1.95*h,.8*h,ink,2.4,1,ceil(m.size))
    elseif young>.4 then dot(s,2.7*h,d*1.8*h,1.05*h,eye,2.4,3,3) dot(s,2.7*h,d*1.8*h,1.05*h,ink,2.6,1,2)
    else dot(s,3.1*h,d*1.75*h,.75*h,eye,2.4,2,m.size>1.1 and 2 or 1) end
  end
  if large or young>.4 then
    s.node=LIDS
    for d=-1,1,2 do dot(s,(large and 3.1 or 2.7)*h,d*1.75*h,(large and .6 or .9)*h,ink,2.6,large and ceil(m.size*1.5) or 3,1) end
  end
  s.node=JAW
  limb(s,.4*h,0,-.6*h,tip-1.4*h,0,-.8*h,1.4*h,.9*h,c)
  egg(s,tip*.45,0,-.3*h,tip*.42,1*h,.6*h,0x6a1a26)
  if rich then
    for d=-1,1,2 do
      limb(s,tip-1.6*h,d*.65*h,-.4*h,tip-1.4*h,d*.7*h,.8*h,.4*h,.1*h,bone)
      limb(s,1.6*h,d*1.1*h,-1.1*h,-.6*h,d*1.7*h,-3*h,.6*h,.14*h,horn)
    end
    limb(s,tip-2.4*h,0,-1.3*h,tip-3.4*h,0,-3.1*h,.6*h,.14*h,horn)
  end
  s.node=FIRE
  egg(s,0,0,0,1.5*h,1.5*h,1.5*h,o.fire or 0xffc93c,true)
  for i=0,rich and 2 or 1 do s.node=PUFF+i ball(s,0,0,0,1.6,o.smoke or 0xa8a2a6,true) end
  -- Legs. A wyvern has only the hind legs, and they are larger.
  for i=0,two and 1 or 3 do
    local f=(two and 1.15 or 1)*g
    bond(s,THIGH+i,0,0,0,SHANK+i,0,0,0,(i<2 and 3.1 or 2.7)*f,1.75*f,c)
    bond(s,SHANK+i,0,0,0,HOCK+i,0,0,0,1.65*f,1.1*f,c)
    bond(s,HOCK+i,0,0,0,TOES+i,0,0,0,1.15*f,1*f,c)
    f=two and 1.15 or 1
    s.node=TOES+i
    egg(s,.7,0,-.1,1.7*f,1.5*f,.9,c)
    for j=-1,1 do limb(s,1.4*f,j*.95*f,-.1,3.2*f,j*1.55*f,-.65,.64,.14,horn) end
    if rich or two then limb(s,-.6,0,0,-2.1,0,-.6,.6,.14,horn) end
    if rich then s.node=SHANK+i limb(s,-.4,0,.4,-2.6,0,1.6,.8,.14,horn) end
  end
  -- Wings: an arm, a claw at the wrist and four fingers with the skin between them.
  -- The triangles of one piece of skin share a number, so there is no ink between them. The small wing of a young dragon has one number.
  local soft=young>.4
  local function same(on) if on then s.n=s.n-1 end end
  local function sheet(a,b,e,w,on) same(on or soft) tri(s,a,b,e,w,-.35) end
  for i=0,1 do
    local d,n=1-2*i,ARM+i*16
    local function at(j) return {0,0,0,n+j} end
    bond(s,BODY,3.4,d*2.6,3.3,n,0,0,0,1.7,1.2,arm) bond(s,n,0,0,0,n+1,0,0,0,1.2,.95,arm)
    if two then s.node=n+1 egg(s,.2,0,-.1,1.4,1.2,.9,arm) for j=-1,1,2 do limb(s,.6,j*.6,-.1,2.4,j*1.1,-.5,.65,.14,horn) end
    else bond(s,n+1,0,0,0,n+14,0,0,0,.85,.14,horn) end
    for j=0,3 do
      same(soft and j>0) bond(s,n+1,0,0,0,n+2+j,0,0,0,.8-.08*j,.6-.05*j,arm) same(soft) bond(s,n+2+j,0,0,0,n+6+j,0,0,0,.6-.05*j,.16,arm)
    end
    for j=0,2 do
      local w=(j%2==0 or soft) and wing or skin
      sheet(at(1),at(2+j),at(3+j),w) sheet(at(2+j),at(6+j),at(10+j),w,true) sheet(at(2+j),at(10+j),at(3+j),w,true) sheet(at(3+j),at(10+j),at(7+j),w,true)
    end
    local hip={-7,d*2.3,1.8,BODY}
    local w=soft and wing or skin
    sheet(at(1),at(5),at(0),w) sheet(at(5),at(9),at(13),w,true) sheet(at(5),at(13),at(0),w,true) sheet(at(0),at(13),hip,wing,true) sheet(at(0),hip,{3.4,d*2.8,3.4,BODY},wing,true)
    if rich then sheet({5,d*2.2,3,BODY},at(0),at(1),wing) end
  end
  -- Large scales lie on the neck, the shoulders and the thighs, each one over the next one.
  if rich then
    local plate,plate2=o.scales or dim(c,1.22),o.scales and dim(o.scales,.84) or dim(c,1.08)
    for d=-1,1,2 do
      for i=0,3 do s.node=LINK+i local r=neckR[i+1]*g egg(s,1.5,d*r*.72,r*.34,1.5,r*.36,r*.5,i%2==0 and plate or plate2) end
      s.node=CHEST
      for i=0,1 do egg(s,1.8-i*2.4,d*3.6*g,(2.1-i*.6)*g,2.2,1.05,1.2,i==0 and plate2 or plate) end
      -- A wyvern has no front thighs.
      for i=0,two and 0 or 1 do
        s.node=THIGH+i*2+(d>0 and 0 or 1)
        egg(s,.3,d*1.7,.3,2.7,1.45,2,plate) egg(s,-.2,d*1.75,-1.9,2.2,1.4,1.7,plate2)
      end
    end
  end
  if o.flame then
    -- Each flame has a yellow root and an orange point.
    for i=0,5 do s.node=FLAME+i limb(s,.3,0,-.8,-.3,0,1,1.5,1.25,0xffdc5a,true) limb(s,-.4,0,1.5,-2.2,0,5.4,1.1,.14,0xff8a2a,true) end
  end
  if o.saddle then
    -- A cloth with a border lies over the shoulders. The seat, a collar and the reins complete the saddle.
    local cloth,trim,hide=o.saddle,o.trim or gold,0x4a2e22
    s.node=CHEST
    egg(s,.2,0,.8,4.7,4.75*g,4.9*g,trim) egg(s,.2,0,1,4,4.95*g,4.95*g,cloth)
    s.node=BODY
    egg(s,5,0,5.1*g,2.9,2.2,.95,hide) limb(s,2.5,-1.5,5.7*g,2.5,1.5,5.7*g,.95,.95,hide) limb(s,7.6,0,5*g,8.1,0,6.8*g,.75,.6,trim)
    s.node=LINK
    egg(s,1,0,.1,.8,4.3*g,4.35*g,hide)
    for d=-1,1,2 do bond(s,REIN,tip*.62,d*1.45*h,-.6*h,REIN+1,9.6,d*1.5,6.4,.26,.26,hide) end
  end
end

-- Pose --------------------------------------------------------------------------
-- frame places the body and out turns a point of the body into root coordinates.
local bx,by,bz,a1,a2,a3,b1,b2,b3,c1,c2,c3=0,0,0,1,0,0,0,1,0,0,0,1
local function frame(x,y,z,yaw,pitch,roll)
  local cw,sw,cp,sp,cr,sr=cos(yaw),sin(yaw),cos(pitch),sin(pitch),cos(roll),sin(roll)
  bx,by,bz=x,y,z
  a1,a2,a3=cw*cp,cw*sp*sr-sw*cr,cw*sp*cr+sw*sr
  b1,b2,b3=sw*cp,sw*sp*sr+cw*cr,sw*sp*cr-cw*sr
  c1,c2,c3=-sp,cp*sr,cp*cr
  -- A dragon reaches farther toward the camera than away from it. This shift keeps the largest one inside the depth of a picture.
  Rig.N[11]=Rig.N[11]-3.6*Rig.k
  joint(BODY,ROOT,x,y,z,yaw,pitch,roll)
end
local function out(x,y,z) return bx+a1*x+a2*y+a3*z,by+b1*x+b2*y+b3*z,bz+c1*x+c2*y+c3*z end
-- Return a number that rises smoothly from 0 to 1 while u goes from a to b.
local function ramp(u,a,b) u=(u-a)/(b-a) return u<=0 and 0 or u>=1 and 1 or u*u*(3-2*u) end
-- Place one link of the neck or the tail and return its end. way is 1 for the neck and -1 for the tail, because all links face forward.
-- rise is the angle above the ground. A link that would go below the height r lies flat.
local function link(n,x,y,z,way,l,rise,yaw,roll,r)
  local s=min(.999,max(sin(rise),(r-z)/l,-.999))
  local c=sqrt(1-s*s)*l
  joint(n,ROOT,x,y,z,yaw,-way*atan2(s*l,c),roll)
  return x+way*c*cos(yaw),y+way*c*sin(yaw),z+s*l
end
-- The rise of each link of the neck in radians: at rest, in the air, low, drawn back, high, and in a kneel.
local REST,AIR={.3,.85,1.4,1.55,1.05,.3},{.45,.7,.6,.3,-.05,-.2}
local LOW,BACK,HIGH,BOW={-.15,-.3,-.2,-.05,.05,.05},{1.1,1.85,2.25,1.95,1.05,.1},{.75,1.2,1.45,1.35,1,.6},{-.35,-.1,.35,.3,-.05,-.35}
-- The rise of each link of the tail: at rest, in a step and straight in the air.
local DROP,STEP,LINE={-.2,-.55,-.8,-.72,-.4,-.12,0,.05,.12},{-.05,-.3,-.42,-.4,-.3,-.14,0,.1,.2},{-.02,-.05,-.05,-.03,0,0,0,.02,.04}
-- One wing: the length of the arm, of the forearm and of the two parts of each finger. spread is the way of each finger in an open wing.
local REACH,FORE=6.6,8.2
local first,second={9.6,9.8,9.4,8.4},{9,9.2,8.6,7.8}
local spread={-.1,-.5,-.92,-1.36}
-- The ways of the arm, the forearm and the two parts of each finger in a closed wing: against the body, on the ground below a wyvern,
-- on the ground in anger, to the outer side while the claw of a wyvern strikes, along the back in sleep, over the body in death and
-- flat on the ground in death.
local closed={
  fold={-.86,.42,-.28,.68,.04,.74,-.98,-.08,-.14,-.98,-.08,-.24,-.93,-.03,-.34,-.93,-.03,-.44,-.84,.02,-.54,-.84,.02,-.64,-.7,.06,-.72,-.7,.06,-.82},
  grip={-.5,.6,-.4,.3,.2,-.9,-.6,.24,.76,-.86,.02,.5,-.76,.18,.62,-.95,0,.3,-.88,.12,.45,-1,0,.1,-.96,.06,.26,-1,0,-.1},
  flare={-.5,.6,-.4,.3,.2,-.9,-.05,.36,.93,-.15,.3,.94,-.35,.34,.87,-.52,.28,.8,-.64,.3,.7,-.8,.2,.56,-.86,.22,.46,-.97,.08,.22},
  swipe={-.3,.8,.2,.8,.4,0,.1,.82,.56,-.15,.92,.36,-.3,.88,.36,-.45,.88,.1,-.55,.82,.12,-.72,.68,-.12,-.78,.62,.02,-.88,.44,-.2},
  tuck={-.9,.36,-.1,.72,.16,.28,-.97,-.12,.06,-.95,-.2,-.1,-.97,-.08,-.12,-.95,-.15,-.28,-.94,0,-.3,-.9,-.05,-.45,-.86,.05,-.5,-.8,0,-.6},
  drape={-.35,.75,-.3,.26,-.25,-.93,-.1,-.35,-.93,-.1,-.85,-.5,-.5,-.3,-.8,-.45,-.78,-.4,-.78,-.2,-.56,-.75,-.6,-.2,-.95,-.1,-.2,-.92,-.4,.1},
  flat={-.4,.22,.89,.5,.21,.84,.05,.25,.96,-.1,.25,.96,-.42,.22,.88,-.55,.2,.81,-.76,.16,.63,-.85,.13,.5,-.95,.06,.28,-.98,.04,.14}}
-- The movements in which a wyvern stands on its hind legs and shows its open wings.
local rears={roar=true,raise=true,land=true,stretch=true}
local way={}
-- Bring the shape in the table way closer to another one. e is the weight of the other one.
local function shape(T,e) for j=1,30 do way[j]=way[j]+(T[j]-way[j])*e end end
local tx,ty,tz={},{},{}
local ground=.3                              -- No bone of a wing goes below this height.
local gripX,gripY,gripZ={},{},{}             -- The places of the wrists of a wyvern on the ground.
local function put(n,x,y,z) spot(n,ROOT,x,y,z<ground and ground or z) end
-- fold is 1 for a wing that is closed as in the table F and 0 for a wide open one. up lifts the arm and late lifts the fingers.
-- ahead turns the wing forward, droop bends the fingers down, and push presses the edge of the skin up or down.
-- tilt is 1 for a wing that stands upright and pushes to the front.
local function wing(i,k,fold,up,late,ahead,droop,push,tilt,F,grip,thin)
  local d,n,open=1-2*i,ARM+i*16,1-fold
  local a=ahead-.3
  local x,y,z=3.4,2.6*d,3.3
  local u,v,w=open*sin(a)+F[1]*fold,open*cos(a)*cos(up)+F[2]*fold,open*cos(a)*sin(up)+F[3]*fold
  local l=REACH*k/sqrt(u*u+v*v+w*w)
  x,y,z=out(x+u*l,y+v*l*d,z+w*l)
  local px,py,pz=x,y,z
  a=ahead+.42
  local mid=(up+late)*.5
  u,v,w=open*sin(a)+F[4]*fold,open*cos(a)*cos(mid)+F[5]*fold,open*cos(a)*sin(mid)+F[6]*fold
  l=FORE*k/sqrt(u*u+v*v+w*w)
  u,v,w=u*l,v*l*d,w*l
  x,y,z=x+a1*u+a2*v+a3*w,y+b1*u+b2*v+b3*w,z+c1*u+c2*v+c3*w
  if grip>0 then
    -- The wrist stands on the ground, and the elbow points up and back.
    local sx,sy,sz=out(3.4,2.6*d,3.3)
    local gx,gy,gz=gripX[i],gripY[i],gripZ[i]
    local ex,ey,ez=gx-sx,gy-sy,gz-sz
    local h=sqrt(max(0,(REACH+FORE)^2*k*k-ex*ex-ey*ey-ez*ez))*.5
    x,y,z=x+(gx-x)*grip,y+(gy-y)*grip,z+(gz-z)*grip
    px,py,pz=px+(sx+ex*.5-h*.66-px)*grip,py+(sy+ey*.5+h*.45*d-py)*grip,pz+(sz+ez*.5+h*.6-pz)*grip
  end
  put(n,px,py,pz) put(n+1,x,y,z) put(n+14,x+a1*1.8+a2*.5*d+a3*1.6,y+b1*1.8+b2*.5*d+b3*1.6,z+c1*1.8+c2*.5*d+c3*1.6)
  for j=1,4 do
    a=spread[j]*(1-tilt)+ahead
    local q=late-.1*j*open+(spread[j]+.4)*tilt
    local f=j*6
    u,v,w=open*sin(a)+F[f+1]*fold,open*cos(a)*cos(q)+F[f+2]*fold,open*(cos(a)*sin(q)-push*sin(a))+F[f+3]*fold
    l=first[j]*k/sqrt(u*u+v*v+w*w)
    u,v,w=u*l,v*l*d,w*l
    local ex,ey,ez=x+a1*u+a2*v+a3*w,y+b1*u+b2*v+b3*w,z+c1*u+c2*v+c3*w
    put(n+1+j,ex,ey,ez) Z[n+1+j]=thin
    a,q=a-.24*(1-tilt),q-droop-.24*tilt
    u,v,w=open*sin(a)+F[f+4]*fold,open*cos(a)*cos(q)+F[f+5]*fold,open*(cos(a)*sin(q)-push*1.4*sin(a))+F[f+6]*fold
    l=second[j]*k/sqrt(u*u+v*v+w*w)
    u,v,w=u*l,v*l*d,w*l
    ex,ey,ez=ex+a1*u+a2*v+a3*w,ey+b1*u+b2*v+b3*w,ez+c1*u+c2*v+c3*w
    tx[j],ty[j],tz[j]=ex,ey,ez
    put(n+5+j,ex,ey,ez) Z[n+5+j]=thin
  end
  tx[5],ty[5],tz[5]=out(-7,2.3*d,1.8)
  -- The edge of the skin hangs in a curve between two fingers.
  for j=1,4 do
    if j==4 then x,y,z=px,py,pz end
    put(n+9+j,(tx[j]+tx[j+1])*.41+x*.18,(ty[j]+ty[j+1])*.41+y*.18,(tz[j]+tz[j+1])*.41+z*.18)
  end
end

local function move(s,p)
  local m,o=s.m,s.o
  local two=m.two
  local fall,air=p.fall,p.air or 0
  local still=1-air
  -- A dragon dies in parts. It throws its head up, its legs give way, it falls to its side, the head follows, and one wing comes down last.
  local cry,limp,drop,veil=0,0,fall,fall
  if fall>0 and fall<1 then
    cry,limp,drop,veil=ramp(fall,0,.3)*(1-ramp(fall,.32,.62))*still,ramp(fall,.2,.5)*still,ramp(fall,.5,.92),ramp(fall,.62,1)
    -- In the air it falls to its side at once. The body settles after it meets the ground.
    fall=fall<.84 and max(0,(fall-.34*still)/(.84-.34*still))^1.7 or 1-.05*sin(pi*(fall-.84)/.16)
  end
  local up=1-fall
  local wind,hit,follow=p.wind*up,p.hit*up,p.follow*up
  local act,k,u=p.act,(p.k or 0)*up,p.u or 0
  local gait,run=p.pace*up*still,min(2,p.run)
  local g=run<1 and 0 or 1
  local slow,mid,fast=max(0,1-run),1-abs(run-1),max(0,run-1)
  local t,a,b=p.step,TAU*p.step,TAU*p.time*m.breath
  local calm,flap=(1-gait)*up*still,1-(p.glide or 0)
  local beat,bank,on,round=air*flap*up,(p.bank or 0)*air,cos(p.turn or 0),sin(p.turn or 0)*gait
  local leg=m.z-m.foot
  -- The body. It sinks while the wings rise, and it rises with the beat.
  local x,y,z=0,0,m.z-4*air+.25*sin(b)*calm-1.5*sin(a-.5)*beat
  z=z+leg*gait*(slow*(-.035-.012*cos(2*a-1))+mid*(-.05-.035*cos(2*a-2.6))+fast*(-.07+.075*cos(a-5.4)))
  local pitch=gait*(slow*.012*sin(2*a)+mid*.015*sin(2*a+1)+fast*.135*sin(a-1.1))+.06*cos(a)*beat-.05*air
  local yaw,roll,arch=gait*slow*.05*sin(a),gait*slow*.04*sin(a+.6)+.6*bank,gait*fast*cos(a-5.6)
  -- The weights of the shapes of the neck, then the turn of the neck, the angle of the head and the jaw.
  local low,back,high,bow,turn,nod,jaw,fire,gulp=0,0,0,0,-.3*bank-.45*round,.14-.1*air,0,0,0
  -- The tail turns to the right hand and rises. curl rolls it up.
  local swing,whip,lift,curl=.4*round,0,0,0
  -- The wings.
  -- In a turn without a beat they stand in a V. Flat wings would lie in the line of the camera and become a thin line.
  local vee=abs(bank)*(1-flap)
  local fold,rise,late=still,air*(.12+.72*sin(a)*flap)+.42*vee,air*(.14+.86*sin(a-1)*flap)+.7*vee
  local ahead,push,droop,tilt=0,-.22*cos(a)*beat,.18+.1*sin(a-1.6)*beat,0
  -- rage is the anger. An angry dragon has its wings open already, and spare is the part that is left for a flinch or a bite.
  -- If the outer part of such a wing rises more, the wing becomes a thin line from the side. A wyvern has its wings on the ground.
  local rage=(p.anger or 0)*up*still
  local spare=two and 1 or 1-rage
  if not two then
    local loose=gait*min(1,run)*(1-.8*rage)
    fold,rise,late=fold-.16*loose,rise+(.2+.08*sin(2*a))*loose,late+(.2+.12*sin(2*a-1))*loose
  end
  -- paws lifts the front feet to a place in front of the chest. down bends all legs. pivot turns the body around the hips. spin turns the feet too.
  -- hang lets the legs hang down below a body that leaves the ground, and kick draws the hind legs back.
  local paws,pawx,pawz,down,pivot,spin,hang,kick=0,8,-3,0,0,0,0,0
  local puff,shut=0,0
  -- A jump and a dive end with their blow. This number is 1 before the blow and 0 after it.
  local before=wind>0 and 1-hit or hit+follow>0 and 0 or u<1 and 1-ramp(u,.8,.93) or 1

  if act=='roar' then
    local fill,shout=ramp(u,0,.2)*(1-ramp(u,.2,.34))*k,ramp(u,.2,.34)*k
    back,high=.8*fill,shout
    jaw,nod=shout,nod+.25*fill-.55*shout
    turn=turn+.14*sin(u*26)*shout
    pitch,x,down=pitch+.12*fill-.24*shout,-1.4*fill+1*shout,1.6*fill
    fold,rise,late=fold+(.32-fold)*shout-.2*fill*fold,rise+(.95-rise)*shout+.2*fill,late+(1.2-late)*shout+.2*fill+.07*sin(u*60)*shout
    -- The skin of the wings faces the foe.
    lift,swing,tilt=.5*shout,swing+.25*sin(u*19)*shout,.95*shout
  elseif act=='flinch' then
    back,turn,nod,jaw=.55*k,turn+.55*k,nod-.5*k,.6*k
    x,pitch,down=-2*k,pitch-.12*k,.8*k
    fold,rise,late=fold*(1-.35*k*spare),rise+.45*k,late+.6*k*spare
    swing=swing-.4*k
  elseif act=='heavy' then
    -- The body turns up around the hips, then both front legs stamp.
    pitch,pivot=pitch-wind+.12*hit+.06*follow,wind+hit+follow
    paws,pawx,pawz=wind,7.5,-3.4
    back,low,nod=.35*wind,.7*hit+.45*follow,nod+.75*wind-.1*hit
    jaw=.7*wind+.5*hit+.3*follow
    down=2.4*hit+1.6*follow+.7*sin(follow*17)*follow
    x=1.8*hit+1.2*follow
    fold,rise,late=fold*(1-.72*wind-.45*hit-.3*follow),rise+1.15*wind+.1*hit,late+1.35*wind-.25*hit
    lift=.25*(hit+follow)
  elseif act=='stomp' then
    -- The wings lift the whole body off the ground. Then it falls flat, and the feet and both wings hit the ground at once.
    local crouch,flat,q=ramp(wind,0,.3)*(1-ramp(wind,.35,.8)),hit+.85*follow,u*25
    hang=ramp(wind,.35,1)
    -- A heavy body rises less. The largest one also needs room in its picture.
    z=z+(min(9.8-m.size,14-3*m.size)*still+2*air-1.1*sin(q-.6))*hang-2*air*hit
    down=3.2*crouch+4.2*hit+3*follow+.7*sin(follow*17)*follow
    pitch=pitch-.1*crouch-(two and .1 or .28)*hang+.04*flat
    fold=fold*(1-max(.45*crouch,hang,two and 0 or flat))
    rise,late=rise+.7*crouch,late+.9*crouch
    rise,late=rise+(.3+.62*sin(q)-rise)*hang,late+(.45+.8*sin(q-1)-late)*hang
    rise,late,droop,push=rise-(.42+rise)*flat,late-(.5+late)*flat,droop*(1-flat),push-.22*cos(q)*hang
    back,low,nod,jaw=.4*crouch+.45*hang,.75*flat,nod+.5*hang-.1*flat,.25*hang+.95*hit+.5*follow
    lift,tilt,ahead=.3*hang+.1*flat,.9*hang,.4*hang
  elseif act=='sweep' then
    -- The tail draws back to the right hand and goes around to the left one. The body turns against it, and the feet follow.
    local e=wind+hit+follow
    swing,whip=swing+1.1*wind-.9*hit-1.3*follow,1.5*wind+1.1*hit-1.5*follow
    spin=-.55*wind+.25*hit+.6*follow
    turn=.55*wind-.25*hit-.5*follow
    down,low,jaw,nod=1.2*wind+2*hit+1.3*follow,.3*e,.35*wind+.6*hit+.2*follow,nod-.1*wind
    lift=.1*wind+.16*hit+.1*follow
    fold,rise,late=fold*(1-.2*wind-.45*hit-.3*follow),rise+.4*(hit+follow),late+.5*(hit+follow)
    roll=roll-.16*wind+.2*hit+.12*follow
  elseif act=='breath' then
    -- The chest fills, and a glow climbs up the throat until the blow. The last glow shows between the teeth.
    -- Then the head goes forward and turns from the left hand to the right hand.
    -- The turn covers a cone with a half angle of about .45 radians.
    local e=hit+follow
    local stay,wide=ramp(e,0,.3),ramp(e,0,.6)
    back,low=1.05*wind,.8*stay
    if hit+follow==0 and u<(p.at or 1) then gulp=u/(p.at or 1) end
    turn=turn+stay*.45*(1-2*min(1,1.4-1.4*e))
    jaw,fire,nod=.12*wind+.26*ramp(gulp,.74,.86)+stay,(hit>0 and 1 or stay)*(1.1+.2*sin(u*70)),nod-.45*wind+(.08+.3*air)*stay
    pitch,x,down=pitch-.2*wind+.06*stay,-2*wind+1.4*stay,1.1*stay
    fold,rise,late=fold*(1-.35*wind-.75*wide),rise+.35*wind+.6*wide*still,late+.45*wind+(.8*still+.04*sin(u*70))*wide
    lift,tilt=.2*stay,.9*wide*still
  elseif act=='wing' then
    -- The wings go up and back, then both beat to the front.
    fold=fold*(1-wind-hit-.75*follow)
    rise,late=rise+(.8-rise)*wind+(.3-rise)*hit+.15*follow,late+(.95-late)*wind+(.35-late)*hit+.1*follow
    ahead,tilt=-.6*wind+.85*hit+.65*follow,hit+.8*follow
    push=push+.35*wind
    pitch,x=pitch-.45*wind-.12*hit,-1.8*wind+1.2*hit+.6*follow
    paws,pawx,pawz=.6*wind,7,-6
    pivot=wind+hit
    back,low,jaw,nod=.55*wind,.3*hit+.2*follow,.4*wind+.8*hit+.3*follow,nod+.25*wind
    lift=.3*wind+.1*hit
  elseif act=='claw' then
    -- The body rears, and one front foot strikes. In the air the hind feet strike.
    -- The neck sways to the left hand, so that the raised foot is free.
    back,jaw=(.95*wind+.4*hit)*still+.7*air*(wind+hit),.5*wind+.3*hit
    turn=turn+(.55*wind-.4*hit-.2*follow)*still
    pitch,yaw,roll=pitch-(.56*wind+.02*hit)*still-(.35*wind+.75*hit+.35*follow)*air,yaw+(-.2*wind+.4*hit+.3*follow)*still,roll+(-.2*wind+.14*hit)*still
    x,pivot=x+(-1.4*wind+3.6*hit+1.6*follow)*still,max(pivot,wind*still)
    nod=nod+(.2*wind+.6*hit+.2*follow)*air
    if not two or air>0 then fold=fold*(1-.35*(wind+hit)-.2*follow) end
    rise,late=rise+.5*(wind+hit)*still+(.5*hit+.3*wind)*air,late+.6*(wind+hit)*still+(.6*hit+.3*wind)*air
    down=.8*wind+1.2*hit
  elseif act=='kneel' then
    bow,down,pitch=k,5.6*k,pitch+.1*k
    nod=nod+.1*k
  elseif act=='sleep' then
    -- The neck and the tail lie in a ring on the left side.
    curl,down,puff=k,5.6*k,k
    if k>.5 then shut=1 end
    low,turn,nod=k,2.75*k,.05*(1-k)
    roll=roll-.06*k
    z=z+.35*sin(b)*k
  elseif act=='takeoff' then
    -- A crouch with the wings up, then the wings and the legs push at once.
    local crouch,leap=ramp(u,0,.34)*(1-ramp(u,.4,.56))*k,ramp(u,.4,.56)*k
    down=4.4*crouch-1.9*leap*still
    pitch=pitch-.1*crouch-.34*leap*(1-ramp(u,.75,1))
    fold=fold*(1-crouch-leap)
    rise,late=rise*(1-k)+1.05*crouch-.45*leap*(1-ramp(u,.7,1)),late*(1-k)+1.25*crouch-.2*leap*(1-ramp(u,.8,1))
    push,tilt=push-.35*leap*(1-ramp(u,.7,1)),.9*crouch
    low,back,nod=.3*leap,.3*crouch,nod-.3*crouch-.15*leap
    lift,z=.15*leap,z+4*air*k
  elseif act=='land' then
    -- The body rears, the legs reach for the ground and the wings brake. The knees take the weight.
    local reach,meet=ramp(u,0,.3)*(1-ramp(u,.6,.75))*k,ramp(u,.6,.75)*(1-ramp(u,.82,1))*k
    pitch=pitch-.6*reach
    fold,rise,late=fold*(1-reach-.75*meet),rise+(.55+.3*sin(u*38)-rise)*reach+.5*meet,late+(.75+.35*sin(u*38-1)-late)*reach+.7*meet
    ahead,push,tilt=.3*reach,push-.3*reach*cos(u*38),.9*reach+.6*meet
    down=3.4*meet
    high,nod,jaw=.3*reach,nod+.45*reach,.2*reach+.3*meet
    lift,z=.2*reach,z+4*air*k
  elseif act=='leap' then
    -- A jump to a point: the wings beat down once, the hind legs trail behind, and the weight comes down on the front feet.
    local jump,drop=ramp(u,.12,.3)*before*k,ramp(u,.36,.58)
    local crouch=k*(1-ramp(u,.12,.3))
    down=3.6*crouch+2.6*hit+1.8*follow-4*jump
    pitch,x=pitch-.12*crouch-(.45-.65*drop)*jump+.1*hit,-1.6*crouch+1.4*hit+follow
    paws,pawx,pawz,hang,kick=jump,9.5,-5,jump,4.4-6*drop
    local beat,after=ramp(u,.2,.34)*(1-ramp(u,.4,.54)),ramp(u,.25,.4)*(1-ramp(u,.46,.6))
    fold=fold*(1-.72*crouch-jump-.5*hit-.3*follow)
    rise=rise+.7*crouch+(.85-1.25*beat-rise)*jump+.5*hit+.2*follow
    late=late+.9*crouch+(1-1.6*after-late)*jump+.8*hit+.3*follow
    back,low,jaw=.6*crouch,.35*jump+.8*hit+.5*follow,.7*jump+.4*hit
    lift,tilt=.3*jump,.9*crouch*ramp(u,0,.12)+.9*jump*drop
  elseif act=='raise' then
    -- A call: the head goes up and the wings stand wide open.
    high,nod,jaw=k,nod-.75*k,.7*k
    pitch,pivot=pitch-.3*k,k
    fold,rise,late=fold*(1-.95*k),rise+(1.2-rise)*k,late+(.95+.05*sin(TAU*p.time)-late)*k
    lift,tilt,ahead=.3*k,k,.45*k
  elseif act=='pant' then
    -- A tired dragon: the head hangs and the wings lie on the ground.
    local heave=sin(TAU*p.time)
    low,nod,jaw,down=.92*k,nod+.35*k,(.45+.15*heave)*k,(1.8+.35*heave)*k
    if not two then fold,rise,late,ahead=fold*(1-.6*k),rise-.1*k,late-.5*k,-.35*k end
    swing=swing*(1-k)
  elseif act=='eat' then
    low,nod,jaw=1.35*k,nod+.55*k,(.35+.3*sin(TAU*p.time*2))*k
    down,turn,pitch=1.4*k,turn+.12*sin(TAU*p.time)*k,pitch+.1*k
  elseif act=='dive' then
    -- The body falls with narrow wings. The blow opens them, and all claws go forward.
    local e=before*k
    pitch=pitch+.8*e-.55*hit-.3*follow
    fold,rise,late,ahead,push=fold*(1-k)+.5*e,rise*(1-k)+.7*e+.75*hit+.4*follow,late*(1-k)+.5*e+.9*hit+.5*follow,-.45*e,push*(1-k)
    low,back,nod,jaw=.7*e,.5*hit,nod-.3*e+.5*hit,.3*e+.8*hit
  elseif act=='look' then
    turn,nod=turn+.95*sin(u*TAU)*k,nod-.08*sin(u*TAU*2)*k
    high=.3*k
  elseif act=='stretch' then
    local open=sin(pi*min(1,u*1.05))
    open=open*open*k
    fold,rise,late=fold*(1-.8*open),rise+.75*open,late+.8*open+.08*sin(u*50)*open
    high,nod,pitch,tilt=.5*open,nod-.2*open,pitch-.05*open,.9*open
  elseif act=='snort' then
    local dip=sin(pi*u)*k
    low,turn,nod,jaw=.35*dip,turn+.22*sin(u*22)*dip,nod+.25*dip,.25*dip
    puff=min(1,2*dip)
  end
  if limp>0 or cry>0 then
    high,jaw,nod,turn=high+.9*cry,max(jaw,.95*cry),nod-.5*cry,turn+.16*sin(p.fall*34)*cry
    fold,rise,late,ahead,tilt=fold*(1-.6*cry),rise+.75*cry,late+.95*cry,ahead+.4*cry,tilt+(.8-tilt)*cry
    down,pitch=down+4.6*limp,pitch+.1*limp*up-.1*cry
  end
  -- The normal blow is a bite.
  if wind+hit+follow>0 and k<1 then
    local w=1-k
    wind,hit,follow=wind*w,hit*w,follow*w
    back,low=back+.95*wind,low+hit+.7*follow
    jaw=jaw+.95*wind+.12*hit+.1*follow
    nod=nod-.12*wind+(.12+.25*air)*hit
    x,down=x-1.6*wind+2.8*hit+1.6*follow,down+.8*wind+1*hit+.4*follow
    pitch=pitch-.12*wind+.1*hit
    if not two then fold,rise,late=fold*(1-(.28*wind+.2*hit+.12*follow)*spare),rise+.35*wind+.25*hit,late+(.45*wind+.3*hit)*spare end
  end
  -- An angry dragon holds its wings half open, draws its neck back and shows its teeth. A wyvern lifts the fingers of its wings.
  -- Every movement except a flinch takes over from this pose: a blow with its own weight, and the other ones in their first part.
  local snarl=0
  if rage>0 then
    local w=min(1,p.wind+p.hit+p.follow)
    if act and act~='flinch' then rage=rage*(1-k*((p.at or 1)<1 and w or min(1,5*u))) end
    -- A fast runner holds the wings closer.
    rage=rage*(1-.45*fast*gait)
    snarl=rage*(1-w)
    local sway=sin(b/m.breath*.5)*calm*snarl
    back,jaw,nod,turn=back+.42*snarl,jaw+.2*snarl,nod+.1*snarl,turn+.1*sway
    lift,swing=lift+.12*snarl,swing+.18*sway
    if not two then
      fold,rise,late=fold*(1-.52*rage),rise+.6*rage,late+.6*rage
      ahead,tilt=ahead+.6*rage,tilt+(.9-tilt)*rage
    end
  end
  -- A wyvern stands on its wrists. It rises on the hind legs when the wings open.
  local grip=0
  if two then
    grip=max(0,1-1.6*(1-fold))*(1-curl)*up*still
    local e=(1-grip-curl)*still*up
    pitch,pivot,nod,down=pitch-.16*still*up*(1-curl)-.42*e,max(pivot,still),nod+.3*e,down+.8*curl
    -- The body leans back, and the open wings turn against this lean. Without it they become a thin line from behind.
    if rears[act] then ahead,tilt,late=max(ahead,.65*e),tilt*(1-.6*e),late+.1*e end
  end

  if pivot>0 then x,z=x-5.4*(1-cos(pitch))*pivot,z-5.4*sin(pitch)*pivot end
  z,yaw=z-down*still,yaw+spin
  frame(x,y,z+(3.9*m.girth-z)*fall,yaw,pitch,roll+1.32*fall)
  joint(HIPS,BODY,-4+arch*.5,0,.2-abs(arch)*.3,0,-arch*.12,0)
  joint(CHEST,BODY,4,0,.1,0,0,0)
  Z[CHEST]=1+.03*sin(b)*calm+(act=='breath' and .1*wind or act=='pant' and .05*sin(TAU*p.time)*k or 0)

  -- Legs.
  local from,to=feet[g],feet[min(2,g+1)]
  local ba,bb=beats[g],beats[min(2,g+1)]
  local w=run-g
  -- When the feet turn with the body, two of them leave the ground at a time.
  local cs,sn,hop,hop2=1,0,0,0
  if spin~=0 then
    local e=9*hit*(1-hit)
    cs,sn=cos(spin),sin(spin)
    hop,hop2=hit==0 and 1.8*sin(pi*wind) or follow>0 and e or 0,hit==0 and 1.8*sin(pi*follow) or wind>0 and e or 0
  end
  -- The front foot at the right hand rises beside the head and strikes across. A wyvern strikes with the claws of its wrist.
  local swipe,ox,oy,oz=0,0,0,0
  if act=='claw' and still*up>0 then
    local w,h,f=p.wind,p.hit,p.follow
    local q=1/max(.01,w+h+f)
    swipe=min(1,w+h+f)*k*still
    w,h,f=w*q,h*q,f*q
    if two then ox,oy,oz=out(7*w+16*h+10.5*f,-12*w+1.5*h+4.5*f,8*w-2*h-7.5*f)
    else ox,oy,oz=out(12.5*w+15.4*h+11*f,-6.5*w+2*h+4.5*f,6.5*w-.5*h-6.5*f) end
    oz=max(.9,oz)
  end
  for i=0,3 do
    local hind,d=i<2,1-i%2*2
    local strike=i==3 and swipe or 0
    local v=t-ba[i+1]-(bb[i+1]-ba[i+1])*w
    local dx=(curve(from.x,v)+(curve(to.x,v)-curve(from.x,v))*w)*leg*gait
    local dz=max(0,curve(from.z,v)+(curve(to.z,v)-curve(from.z,v))*w)*leg*gait
    local fx,fy=(hind and (two and -2.8 or -4.6) or two and 7.2 or 5.8)+(hind and -.9 or .9)*d*(1-gait),d*(two and not hind and 6.2 or 4.3)
    -- In a turn on the spot each foot goes around the middle of the body.
    fx,fy=fx+dx*(on+round*fy/TREAD),fy-dx*round*fx/TREAD
    fx,fy=fx*cs-fy*sn,fx*sn+fy*cs
    local fz=.9+dz+(hind==(d>0) and hop or hop2)
    if two and not hind then gripX[i-2],gripY[i-2],gripZ[i-2]=fx+(ox-fx)*strike,fy+(oy-fy)*strike,fz-.2+(oz-fz)*strike
    else
      local hx,hy,hz=out(hind and -5.4+arch*1.4 or 5-arch*.5,d*2.9,-.3)
      local heel=hind and .64+.05*dx+.12*dz or .3+.1*dz
      local point=min(1.1,.3*dz)
      -- In the air the front legs fold and the hind legs lie along the tail.
      local off,px,pz,tilt=air,hind and -10.5 or 7.4,hind and -2.4 or -4.6,hind and -1.2 or -.8
      if act=='land' then
        local reach=ramp(u,0,.3)*k
        px,pz,tilt=px+((hind and -3 or 9)-px)*reach,pz+((hind and -9.5 or -6)-pz)*reach,tilt+((hind and .4 or .1)-tilt)*reach
      elseif air>0 and (act=='claw' or act=='dive') then
        -- The claws go forward below the body.
        local e=min(1,(act=='claw' and wind or 0)+hit+.6*follow)
        px,pz,tilt=px+((hind and 2.5+4*hit or 9.5)-px)*e,pz+((hind and -8.5 or -4)-pz)*e,tilt+((hind and 1.1 or .2)-tilt)*e
      end
      if hang>0 then off,px,pz,tilt=max(off,hang),px+((hind and -5.2-kick or 6.4)-px)*hang,pz+((hind and -10.2+.5*kick or -9.2)-pz)*hang,tilt+((hind and .35-.2*kick or .2)-tilt)*hang end
      if not hind and paws>0 then off,px,pz,tilt=max(off,paws),pawx,pawz+.8*d*sin(t*TAU),.5 end
      if off>0 then
        local e,f,q=out(px,d*3.4,pz)
        if air<1 then q=max(.9,q) end
        fx,fy,fz,heel,point=fx+(e-fx)*off,fy+(f-fy)*off,fz+(q-fz)*off,heel+(tilt-heel)*off,point+(1-point)*off
      end
      if strike>0 then fx,fy,fz,heel,point=fx+(ox-fx)*strike,fy+(oy-fy)*strike,fz+(oz-fz)*strike,heel+(.9-heel)*strike,point-.9*strike end
      local bone,over=hind and 2.9 or 1.6,hind and 4.9 or 4.5
      local ex,ez=fx-bone*sin(heel),fz+bone*cos(heel)
      local kx,kz
      kx,kz,ex,ez=bend(hx,hz,ex,ez,over,over,hind and 1 or -1)
      local ky,ey=(hy+fy)*.5+d*1,fy-d*.1
      if fall>0 then
        -- The body lies on its right side, and the legs stretch to the left hand.
        local e,f=hind and -7.5 or 6.5,d>0 and 2.2 or .9
        kx,ky,kz=kx+(e+1.5-kx)*fall,ky+(hy+3.6-ky)*fall,kz+(f+1.4-kz)*fall
        ex,ey,ez=ex+(e+d*1.6-ex)*fall,ey+(hy+6.6-ey)*fall,ez+(f+.6-ez)*fall
        fx,fy,fz=fx+(e+d*1.6+.8-fx)*fall,fy+(hy+8.6-fy)*fall,fz+(f-fz)*fall
      end
      spot(THIGH+i,ROOT,hx,hy,hz) spot(SHANK+i,ROOT,kx,ky,kz) spot(HOCK+i,ROOT,ex,ey,ez)
      joint(TOES+i,ROOT,fx,fy,fz,d*.08+yaw+1.2*fall,point,0)
    end
  end

  -- Neck. No link of the neck or the tail goes below the ground. A body in the air has room below its feet, and a fall closes this room.
  local deep=min(99*air,p.fall>0 and 40*max(0,1-(p.fall/.84)^2) or 99)
  local px,py,pz=out(7.2,0,1.8)
  local rest=max(0,1-low-back-high-bow)*up
  local aim=act=='breath' and .22*air*low or 0
  local sink=p.ride and .3*rest or 0
  low=low+drop
  for i=1,6 do
    local e=(REST[i]+(AIR[i]-REST[i])*air)*rest+LOW[i]*low+BACK[i]*back+HIGH[i]*high+BOW[i]*bow-sink-aim
    e=e+.04*sin(b-i*.4)*calm+.05*sin(a-.4-i*.3)*beat+gait*(.05*slow*sin(2*a-i*.3)-.1*fast*sin(a-1.2-i*.15))+(i>4 and .5*curl or 0)
    px,py,pz=link(LINK+i-1,px,py,pz,1,m.neck,e,yaw+turn*i/6+.5*fall,1.2*fall,m.least[i]-deep)
  end
  joint(LINK+6,ROOT,px,py,pz,yaw+turn+.5*fall,-.2,1.2*fall)
  joint(SKULL,ROOT,px,py,pz,yaw+turn*1.1+.7*fall,nod*up+.1*fall,1.25*fall-(act=='snort' and .12*sin(u*22)*puff or 0))
  if fall>.9 then shut=1 end
  spot(EYES,SKULL,0,0,0) spot(LIDS,SKULL,0,0,0)
  Z[EYES],Z[LIDS]=1-shut,shut
  joint(JAW,SKULL,0,0,-.5,0,.03+.62*jaw+.25*fall,0)
  -- The glow of a breath lies on the throat like one of its plates. Then the fire stands in the open mouth.
  if gulp>0 and gulp<.8 then
    local q=gulp*6.5
    local i=floor(q)
    local r,e=(neckR[i+1]+(neckR[i+2]-neckR[i+1])*(q-i))*m.girth,1/(1.5*m.head)
    joint(FIRE,LINK+i,m.neck*(q-i),0,-r*.42,0,0,0) stretch(FIRE,m.neck*1.2*e,r*.96*e,r*.92*e)
    Z[FIRE]=min(1,gulp*9)*k*(1+.07*sin(u*80))
  else spot(FIRE,SKULL,4.6*m.head,0,-1.1*m.head) Z[FIRE]=gulp>0 and (.95+.1*sin(u*80))*k or fire end
  -- Smoke rises from the nose.
  for i=0,2 do
    if puff>0 then
      local q=((act=='snort' and u*1.6 or p.time*.5)+i/3)%1
      local e=yaw+turn*1.1
      -- The way of the smoke does not grow with the size of the body.
      local r=8*m.head+q*3/m.size
      spot(PUFF+i,ROOT,px+cos(e)*r+sin(q*7+i*2)*.8,py+sin(e)*r,pz+1+q*(4+8/m.size))
      Z[PUFF+i]=puff*min(1,5*q,3*(1-q))*(.35+.85*q)
    else Z[PUFF+i]=0 end
  end

  -- Tail. A wave runs to its end.
  px,py,pz=out(-8.4,0,.3)
  local sway=b/m.breath*.5
  for i=1,9 do
    local q=i/9
    local e=DROP[i]+(STEP[i]-DROP[i])*gait
    e=(e+(LINE[i]-e)*air)*up-.9*fall*still+lift*(.1+.09*i)+.09*sin(a-i*.55)*beat-.6*curl
    local v=yaw+swing*(.45+.55*q)+whip*q*q+.32*sin(i*.62+sway)*calm*(1-curl)+(.06+.025*i)*sin(a-i*.55)*gait+bank*.06*i-.12*i*fall-(.5+.4*i)*curl
    px,py,pz=link(TAIL+i-1,px,py,pz,-1,m.tail,e,v,1.2*fall,tailR[i+1]*m.girth-deep)
    if i==9 then joint(TAIL+9,ROOT,px,py,pz,v,-e*.5,0) end
  end

  -- Wings. When the body lies down, one wing falls over it and the other one lies on the ground.
  ground=.3-deep
  for i=0,1 do
    local d,F,f=1-2*i,closed.fold,fold
    if fall+curl+grip>0 then
      for j=1,30 do way[j]=F[j] end
      F=way
      if grip>0 then
        shape(closed.grip,grip)
        if rage>0 then shape(closed.flare,rage*grip) end
        if i==1 and swipe>0 then shape(closed.swipe,swipe) end
      end
      if fall>0 then local e=i==0 and veil or fall shape(i==0 and closed.drape or closed.flat,e) f=f+(1-f)*e elseif curl>0 then shape(closed.tuck,curl) end
    end
    wing(i,m.span,f,rise-bank*d*.12,late-bank*d*.1,ahead,droop,push,tilt,F,grip,1-m.thin*f)
  end
  if o.saddle then
    spot(REIN,SKULL,0,0,0) spot(REIN+1,BODY,0,0,0)
    local r=max(0,1-2*curl)*(1-fall)
    Z[REIN],Z[REIN+1]=r,r
  end
  if o.flame then
    for i=0,5 do
      local q=i<3 and LINK+i*2 or i==3 and BODY or i==4 and HIPS or TAIL+1
      local r=(.85+.25*sin(TAU*(p.time*1.5+i*.37)))*(1-fall)
      joint(FLAME+i,q,i==3 and 1.5 or i==5 and -2 or 0,0,i<3 and neckR[i*2+1]*.9 or i==3 and 4 or 2.8,0,-.25*sin(TAU*(p.time*.5+i*.21)),.3*sin(TAU*(p.time*.75+i*.4)))
      stretch(FLAME+i,r,r,r) Z[FLAME+i]=r>.1 and r or 0
    end
  end
end
M.dragon={build=build,move=move,
  nodes={body=BODY,skull=SKULL,jaw=JAW,fire=FIRE,eyes=EYES,toes=TOES,neck=LINK,tail=TAIL,arm=ARM},
  acts={'flinch','roar','heavy','stomp','sweep','breath','wing','claw','leap','raise','kneel','sleep','pant','eat','takeoff','land','dive','look','stretch','snort'},
  idle={{'look',2.6},{'stretch',2.4},{'snort',1.4}}}
end
do -- Wisps. The core is node 1. Tongues of flame rise around it, and sparks move in circles.
local HEART,FACE,FLAME,ROOTS,SPARK,TRAIN=2,3,8,16,24,34
local N=Rig.N
M.wisp={acts={'flinch','roar','heavy','raise','dance'},idle={{'dance',2.6}},build=function(s,o)
  local m=s.m
  local c,c2=o.c,o.c2 or o.c
  m.size,m.floats,m.flap,m.seat=o.k or 1,true,.8,{BODY,0,0,3.4}
  local px=max(1,floor(m.size+.3))
  -- The tongues: one in the middle, and six around it.
  for i=0,6 do bond(s,ROOTS+i,0,0,0,FLAME+i,0,0,0,i==0 and 3.1 or 2.1,.25,i==0 and c or i%2==0 and c or c2,true) end
  s.node=BODY
  egg(s,0,0,0,3.6,3.5,3.7,c,true)
  s.node=HEART
  egg(s,0,0,0,2.7,2.7,2.7,o.core or 0xffffff,true)
  s.node=FACE
  for d=-1,1,2 do dot(s,2.9,d*1.25,.9,o.eye or 0x1c2c5a,4,px+1,px+2) end
  for i=0,5 do s.node=SPARK+i ball(s,0,0,0,1-i%3*.18,i%2==0 and (o.core or 0xffffff) or c,true) end
  for i=0,4 do s.node=TRAIN+i ball(s,0,0,0,1.9-i*.3,i%2==0 and c2 or c,true) end
end,move=function(s,p)
  local act,u,k=p.act,p.u or 0,p.k or 0
  local wind,hit,follow,w0,h0,f0=share(p)
  local fall,pace,turn=p.fall,p.pace,p.turn or 0
  -- The step is the only clock of a wisp, and it runs in each pose. All waves have whole numbers of it, so it has no seam.
  local a=TAU*p.step
  local x,y,z=0,0,13+1.3*sin(a)
  -- The size of the core, the height and the width of the flame, and the circle of the sparks.
  local core,tall,wide,round,rise,burst,lean=1+.05*sin(a*2),7.5,2.3,6.2,0,0,-3.4*pace
  if w0+h0+f0>0 then
    x,z,core,tall,lean=x-2.4*w0+4.5*h0+1.5*f0,z+2.2*w0-1.2*h0,core+.25*w0-.2*h0,tall+4*w0-1.5*h0,lean+3*w0-5*h0-2*f0
    round=round-3*w0+5*h0+2*f0
  end
  if act=='flinch' then
    x,core,tall,wide,round,lean=x-3.5*k,core-.4*k,tall-3.5*k,wide+1.6*k,round+6*k,lean-5*k
  elseif act=='roar' then
    local g=sin(u*TAU*7)*k
    core,tall,wide,round,z=core+.35*k+.06*g,tall+7*k+1.5*g,wide+1.3*k,round+2.5*k,z+2*k
  elseif act=='heavy' then
    -- It draws all its light in, then it bursts.
    core,tall,wide,round=core-.45*wind+.75*hit+.1*follow,tall+5*wind-2*hit,wide-1.3*wind,round-4.6*wind+11*hit+5*follow
    z,x,burst=z+3*wind,x+3*hit+follow,hit+.45*follow
  elseif act=='raise' then
    -- A high pillar of light, with sparks that climb in it.
    core,tall,wide,round,z,rise=core+.3*k,tall+15*k+1.5*sin(a*3)*k,wide+.5*k,round-.8*k,z+1.5*k,k
  elseif act=='dance' then
    x,y,z=x+4.5*sin(u*TAU)*k,5*sin(u*TAU*2)*k,z+2.5*sin(u*TAU*2+1)*k
    lean=lean-3*cos(u*TAU)*k
  end
  local live=1-fall
  if fall>0 then
    -- The light sinks to the ground and goes out. A few sparks stay.
    x,y,z,core,tall,wide,round,lean=x*live,y*live,z*live+1.2*fall,core*(1-.72*fall),tall*(1-.85*fall),wide*(1-.6*fall),round+4*fall,lean*live
  end
  spot(BODY,ROOT,x,y,z) Z[BODY]=core
  -- The light of the core shines through the flame, so the core lies on the side of the viewer.
  local vx,vy,vz=N[8]/Rig.k,N[9]/Rig.k,N[10]/Rig.k
  local near=1.9*core
  spot(HEART,ROOT,x+vx*near,y+vy*near,z+vz*near-.3) Z[HEART]=core*(1+.06*sin(a*3))
  spot(FACE,ROOT,x,y,z) stretch(FACE,core,core,core) Z[FACE]=fall<.5 and min(1.2,core) or 0
  for i=0,6 do
    local g=i*TAU/6+.3
    local n,f,e=i==0 and 0 or 1,a*(i%2+2)+i*2.1,a*(1+i%2)+i*2
    local bx,by=cos(g)*wide*n,sin(g)*wide*n
    local h=(tall-(n>0 and 2.4+i%3*1.1 or 0))*(1+.16*sin(f))
    spot(ROOTS+i,ROOT,x+bx*.75-.6,y+by*.75,z+.6-n*.8)
    -- In a burst, each tongue points away from the core.
    local tx,ty,tz=x+bx*.9+lean*(.6+.4*n)+.9*sin(e),y+by*.9+.9*cos(e)-turn*2.5,z+max(1.5,h)
    if burst>0 then
      tx,ty,tz=tx+(x+cos(g)*15*n-tx)*burst,ty+(y+sin(g)*15*n-ty)*burst,tz+(z+(n>0 and 1.5-i%2*3 or 15)-tz)*burst
    end
    spot(FLAME+i,ROOT,tx,ty,tz)
    Z[ROOTS+i],Z[FLAME+i]=core*(1-.25*burst),max(.3,core)
  end
  for i=0,5 do
    local g=a+i*TAU/6+(i%2)*.5
    local h,size=z+sin(g*2+i)*2.6+(i%3-1)*1.8,(.85+.3*sin(a*3+i*2))*(1-.35*fall)
    if rise>0 then
      -- The sparks climb, go out at the top and start again at the ground.
      local v=u*2.5+i/6+p.step
      v=v-floor(v)
      h=h+(v*34-h)*rise g=g+v*7*rise size=size*(1-min(1,rise*12)*(1-min(1,v*8,(1-v)*8)))
    end
    if fall>0 then h=h*live+.5*fall+5*sin(min(1,fall*1.2)*pi)*(i%3)*.5 end
    local dx,dy,dz=cos(g)*round-pace*1.5,sin(g)*round,h-z
    spot(SPARK+i,ROOT,x+dx,y+dy,h)
    -- A spark in front of the core would cover the face, so it goes out there.
    local q=dx*vx+dy*vy+dz*vz
    if q>0 then size=size*max(0,min(1,(dx*dx+dy*dy+dz*dz-q*q)/(8*core*core)-1)) end
    Z[SPARK+i]=size
  end
  for i=0,4 do
    -- The trail hangs back behind a wisp that moves.
    local q=(i+1)*pace
    spot(TRAIN+i,ROOT,x-3-q*2.7,y+sin(a*2-i*.9)*1.1*q*.5+turn*q*q*.35,z-q*.35+cos(a*2-i)*.5)
    Z[TRAIN+i]=pace>.15 and fall<.3 and pace or 0
  end
end}
end

-- The packs add models. They use the same helpers as the models in this file.
M.kit={Rig=Rig,ROOT=ROOT,TAU=TAU,keys=keys,curve=curve,legs=legs,paws=paws,beats=beats,bend=bend,reachOut=reachOut,chop=chop,topple=topple,Arms=Arms,SADDLE=SADDLE,GROUND=GROUND,Seat=Seat}
require('more').each('models',M,M.kit)

-- The code of a pose is long and has many branches. The compiler would work on it for whole frames and gain little,
-- so it compiles only the small functions that a pose calls.
if jit then for _,model in pairs(M) do if type(model)=='table' and model.move then jit.off(model.move) end end end

-- Looks ----------------------------------------------------------------------------
-- A body plan lists its movements in acts. Their numbers go into the key of a picture, so a list has at most 20 rows.
-- A rider uses his own movements first. The other ones move the mount. The field shared of his plan names the exceptions.
-- In the list, shared is 1 when both move and 2 when only the mount moves.
local lists={}
local function movements(kind,mount)
  local id=kind..'+'..(mount or '')
  local t=lists[id]
  if not t then
    t={own=0,shared={},whole={}}
    lists[id]=t
    for i,plan in ipairs{kind,mount} do
      for _,name in ipairs(M[plan] and M[plan].acts or {}) do
        if not t[name] then t[#t+1]=name t[name]=#t if i==2 then t.shared[name]=2 end
        elseif i==2 then t.shared[name]=(M[kind].shared or {})[name] end
      end
      if i==1 then t.own=#t for name in pairs(M[plan] and M[plan].whole or {}) do if t[name] then t.whole[t[name]]=true end end end
    end
    assert(#t<=38,'Too many movements in '..id)
  end
  return t
end
-- A look holds the recorded shapes of one figure. A rider also holds the shapes of the mount.
-- The options of a mount can name its body plan in the field model. The plan of a beast is the normal one.
local mounts=setmetatable({},{__mode='k'})
-- The small movements of a rider at rest: his own ones, and those that only the mount knows. Each one is in the list one time.
-- A mount does not sit down below its rider.
local function mounted(s,m,plan)
  local l,seen={},{sit=true}
  for i,list in ipairs{s.m.idle or {},m.idle or plan.idle or {}} do
    for _,q in ipairs(list) do
      local n=s.acts[q[1]]
      if n and not seen[q[1]] and (i==1 or n>s.acts.own) then l[#l+1]=q seen[q[1]]=true end
    end
  end
  return l[1] and l
end
-- Fit the legs of a rider to the body of his mount. Each leg moves outward until no part of the body hides it. The result is the
-- place of the foot and the way from there to the knee, in pixels of the rider from the seat. tall is the height of the seat.
do
local N=Rig.N
local shapes,tries={},nil
-- Return the way from a point to the closest surface. It is negative inside the body.
local function gap(n,x,y,z)
  local best=9
  for i=1,n do
    local q=shapes[i]
    local a,b,c=x-q[1],y-q[2],z-q[3]
    local v
    if q.egg then
      local e,f,g=(a*q[4]+b*q[5]+c*q[6])/q[13],(a*q[7]+b*q[8]+c*q[9])/q[14],(a*q[10]+b*q[11]+c*q[12])/q[15]
      local r=sqrt(e*e+f*f+g*g)
      v=r<.01 and -q[15] or sqrt(a*a+b*b+c*c)*(1-1/r)
    else
      local u=max(0,min(1,(a*q[4]+b*q[5]+c*q[6])*q[7]))
      a,b,c=a-u*q[4],b-u*q[5],c-u*q[6]
      v=sqrt(a*a+b*b+c*c)-q[8]-u*q[9]
    end
    if v<best then best=v end
  end
  return best
end
-- Collect the shapes of a mount beside the seat, in the axes of the saddle. A strap and a thin horn do not push a leg away.
local function collect(f,g)
  local n,k,S=0,g/Rig.k,N+SADDLE*12
  local function at(m,x,y,z)
    local a,b,c=m[0]*x+m[1]*y+m[2]*z+m[3]-S[3],m[4]*x+m[5]*y+m[6]*z+m[7]-S[7],m[8]*x+m[9]*y+m[10]*z+m[11]-S[11]
    local k=1/Rig.k
    return (S[0]*a+S[4]*b+S[8]*c)*k,(S[1]*a+S[5]*b+S[9]*c)*k,(S[2]*a+S[6]*b+S[10]*c)*k
  end
  for i=0,f.limbCount-1 do
    local q=f.limbs[i]
    local r1,r2=q.r1*g*Rig.Z[q.n1],q.r2*g*Rig.Z[q.n2]
    if (q.n1<REIN or q.n1>=STIRRUP+2) and (q.n2<REIN or q.n2>=STIRRUP+2) and max(r1,r2)>1.1 then
      local x,y,z=at(N+q.n1*12,q.x1,q.y1,q.z1) local a,b,c=at(N+q.n2*12,q.x2,q.y2,q.z2)
      a,b,c=a-x,b-y,c-z
      n=n+1 shapes[n]={x,y,z,a,b,c,1/max(.01,a*a+b*b+c*c),r1,r2-r1}
    end
  end
  for i=0,f.eggCount-1 do
    local q=f.eggs[i]
    if Rig.Z[q.n]>0 then
      local m=N+q.n*12
      local x,y,z=at(m,q.x,q.y,q.z)
      local t={x,y,z,egg=true}
      for j=0,2 do
        local a,b,c=m[j],m[j+4],m[j+8]
        local l=1/max(.01,sqrt(a*a+b*b+c*c))
        for i=0,2 do t[4+j*3+i]=(S[i]*a+S[i+4]*b+S[i+8]*c)*l/Rig.k end
        t[13+j]=(j==0 and q.rx or j==1 and q.ry or q.rz)*g*Rig.Z[q.n]/(l*Rig.k)
      end
      n=n+1 shapes[n]=t
    end
  end
  return n
end
function Seat.fit(s)
  local m,mount=s.m,s.mount
  local key=m.thigh*64+m.w+m.size*4096
  mount.sits=mount.sits or {}
  m.sit=mount.sits[key]
  if m.sit then return end
  local q=mount.m.seat or mount.m.R and {TRUNK,-.8,0,mount.m.R*1.3}
  -- A plan without a place for a rider gets the normal seat. A person below a mount has no saddle.
  if not q or m.hang then m.sit={x=.2,y=6.3,z=-9,px=1,py=.4,pz=.2,tall=12} return end
  local compile=jit and jit.status()
  if compile then jit.off() end
  local a=require('motion').update({x=0,y=0,fx=1,fy=0,def={}},s,0,8)
  local p=a.pose
  -- Each run of the game and the thread of worker.lua must find the same seat, so the mount stands at the start of its step.
  p.step,p.time=0,0
  p.ride,p.gaze,p.under,p.seat=true,0,0,mount.m.saddle or Seat.easy
  Rig.view(0,1)
  local up=N[11]
  mount:move(p)
  local g=(mount.m.size or 1)/m.size
  Rig.seat(q[1],q[2],q[3],q[4],1,m.hip,SADDLE)
  local S=N+SADDLE*12
  local tall=(S[11]*sin(pi/6)-S[7]*cos(pi/6))*g
  local n=collect(mount,g)
  if compile then jit.on() end
  -- The best leg is long, close to the body and has a closed knee. The search takes the first one that no part of the body hides.
  local hy,t,k=2.4*m.w,m.thigh,m.shin
  local sit={x=.2,y=6.3,z=-9,px=1,py=.4,pz=.2,tall=tall}
  if not tries then
    -- Each try has the place of the foot to the side and down in parts of the leg, and the way of the knee to the outside.
    tries={}
    for y=0,16 do for z=0,14 do for out=0,6 do
      tries[#tries+1]={.2+y*.036,.87-z*.032,out*.4,y*.036*1.15+z*.032*1.5+out*.055}
    end end end
    table.sort(tries,function(a,b) return a[4]<b[4] end)
  end
  local leg=t+k
  for _,q in ipairs(tries) do
    local x,y,z,out=sit.x,hy+q[1]*leg,-q[2]*leg,q[3]
    local d=sqrt(x*x+(y-hy)^2+z*z)
    if d<leg*.94 and d>leg*.55 then
      local dx,dy,dz=x/d,(y-hy)/d,z/d
      local u=(t*t-k*k+d*d)/(2*d)
      local v=dx+out*dy+sit.pz*dz
      local px,py,pz=1-v*dx,out-v*dy,sit.pz-v*dz
      v=sqrt(max(0,t*t-u*u))/sqrt(px*px+py*py+pz*pz)
      local kx,ky,kz=dx*u+px*v,hy+dy*u+py*v,dz*u+pz*v
      local free=gap(n,kx,ky,kz)>.8 and gap(n,x+2.8,y+.5,z-.4)>.7 and gap(n,x,y,z)>.8
      for i=1,3 do
        if free then
          local e=.4+i*.15
          free=gap(n,kx*e,hy+(ky-hy)*e,kz*e)>(i<2 and .1 or .4)
          e=i*.25
          free=free and gap(n,kx+(x-kx)*e,ky+(y-ky)*e,kz+(z-kz)*e)>.8
        end
      end
      if free then sit.y,sit.z,sit.py,sit.fits=y,z,out,true break end
    end
  end
  m.sit,mount.sits[key]=sit,sit
end
end
-- A person who hangs below a mount needs both hands and room, so these parts are away. The option hang of a mount tells it.
local away={'weapon','tip','shield','quiver','cloak','mantle','over','robe'}
local function holding(o)
  local q={} for k,v in pairs(o) do q[k]=v end
  for _,name in ipairs(away) do q[name]=nil end
  return q
end
function M.look(kind,o)
  local hang=o.mount and o.mount.hang
  if hang then o=holding(o) end
  local s=Rig.record(M[kind],o)
  s.m.hang=hang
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
  -- tread is the way from the middle of an animal to its feet. anger tells that the plan has a pose for a figure with a foe.
  -- jump tells that an animal hops when it turns. An animal without a rider makes its small movements often.
  s.tread,s.anger,s.jump,s.often=m.tread and m.tread*s.size,m.anger,m.jump,m.often and not mount
  -- What motion.lua asks: the steps of the look, its first step, the feet of a turn, the bend of a long body, and wings that never rest.
  s.stride,s.first,s.turn,s.bend,s.floats,s.soar=m.stride,m.first,m.turn,m.bend,m.floats,m.soar
  -- Loose cloth needs its own state, and more pictures while it moves.
  s.loose=s.m.loose
  s.acts=movements(o.wings and kind=='human' and 'winged' or kind,mount and body)
  s.idle=s.m.idle or not mount and M[kind].idle or nil
  -- A pose that stays takes held seconds, for one look or for the whole plan. Only a number in this field is a time.
  s.held,s.joins=tonumber(m.held) or M[kind].held,M[kind].joins
  s.shapes=s.count+(s.mount and s.mount.count or 0)
  -- The light of a body that burns or shines: red, green, blue and the size. A rider has the light of his mount.
  s.light=o.light or mount and mount.light
  s.falls=not mount and m.falls or nil       -- The seconds of a long fall. A rider has the normal one.
  -- A person who hangs below a mount only holds on, so all movements belong to the mount.
  if hang then s.acts=movements('none',body) end
  if mount then s.idle,s.fine=mounted(s,m,M[body]) or nil,s.fine or s.mount.fine Seat.fit(s) end
  return s
end
-- The same figure in another size, such as a champion. Both share the recorded shapes, so this costs no time.
function M.grow(s,k)
  local q={}
  for name,v in pairs(s) do q[name]=v end
  q.grown,q.size,q.leg=(s.grown or 1)*k,s.size*k,s.leg*k
  if not (s.mount or s).m.flap then q.flap=s.flap/sqrt(k) end
  if s.tread then q.tread=s.tread*k end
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
  -- The size of a look must not depend on the number of the figures that came before.
  local seed=motion.seed(0)
  s.tall,s.wide=0,0
  -- A person with wings has three more views, with the wings open. They count for the width only, because a name stands above the head.
  for k=0,s.model=='human' and s.o.wings and 5 or 2 do
    local e={x=0,y=0,fx=cos(k*pi/2+pi/4),fy=sin(k*pi/2+pi/4),def={fly=k>2 and 1 or nil}}
    local a=motion.update(e,s,0,8)
    M.trace(s,a.angle,a.pose,out,0)
    local x0,y0,x1,y1=Rig.bounds()
    s.tall,s.wide=max(s.tall,k<3 and -y0/2 or 0),max(s.wide,-x0/2,x1/2)
  end
  motion.seed(seed)
  if compile then jit.on() end
  return s
end
-- The node that carries the body of a plan. At rest it stands above the place of the figure. A pack can add its plan.
M.trunks={human=1,ghost=2,beast=1,slime=1,spider=1,bat=1,bird=1,golem=1,treant=1,dragon=1,wisp=1,gryphon=1,necks=1,serpent=20}
local N=Rig.N
-- Write into the pose how far the body is away from its place on the ground, in pixels of the screen. The scene moves the shadow
-- and the rings with it. The sway of a gait stays below 2 pixels, and the shadow does not follow it.
local function stray(plan,p)
  local n=M.trunks[plan]
  p.wayx,p.wayy=0,0
  if not n then return end
  n=n*12
  -- The camera looks down at 30 degrees, so half of the way toward the viewer shows. The picture has double size.
  local x,y=N[n+3]*.5,(N[n+7]*.5+N[n+11]*.8660254)*.5
  local d=sqrt(x*x+y*y)
  if d>2 then local k=1-2/d p.wayx,p.wayy=x*k,y*k*.5 end
end
-- Each trace writes these fields into the pose before it reads them, so a pose does not take them to the thread of worker.lua.
-- The scene reads the ones in tells, so they come back. The ones in own serve one trace. What a plan keeps for its next picture
-- does not belong here.
M.tells={'under','wayx','wayy'}
M.own={'gaze','ride','seat','rider','held','pull','slope','heel','tip','rock'}
-- Write the shapes of a look for one pose. Return the next free place in the list.
function M.trace(s,angle,p,out,n)
  local mount=s.mount
  p.gaze,p.ride,p.under=0,mount~=nil,0
  if s.model=='human' then
    -- A person who shows the side turns a little toward the camera. A rider turns only the head.
    local a=(s.o.tusk and .37 or .28)*sin(angle)^3
    if mount then p.gaze=mount.o.hang and -1.25*sin(angle) or a else angle=angle-a end
  end
  if not mount then
    Rig.view(angle,2*s.size)
    s:move(p)
    stray(s.model,p)
    return trace(s,out,n)
  end
  -- The rider strikes, and the mount keeps its gait. In a movement of the mount, the rider sits still.
  Rig.view(angle,2*s.size)
  local act,wind,hit,follow,trail=p.act,p.wind,p.hit,p.follow,p.trail
  local shared=act and s.acts.shared[act]
  local k=(s.m.size or 1)*(s.grown or 1)
  Seat.path(p,angle,k)
  p.seat,p.rider,p.held=mount.m.saddle or Seat.easy,s.m,s.m.hang and 0 or Seat.held(s,p,act,shared)
  local ground=Seat.ground
  for i=0,11 do ground[i]=Rig.N[i] end
  if not shared then p.act,p.wind,p.hit,p.follow=nil,0,0,0 end
  mount:move(p)
  stray(s.body,p)
  for i=0,11 do Rig.N[GROUND*12+i]=ground[i] end
  -- An arm at rest leaves no streak.
  if shared==2 or s.m.hang then p.act,p.wind,p.hit,p.follow,p.trail=nil,0,0,0,0 else p.act,p.wind,p.hit,p.follow=act,wind,hit,follow end
  n=Rig.trace(mount,out,n)
  -- The rider sits on the back of the mount and follows half of its pitch.
  local q=mount.m.seat
  if q then Rig.seat(q[1],q[2],q[3],q[4],2*k,s.m.hip,SADDLE)
  else Rig.seat(TRUNK,-.8,0,mount.m.R*1.3,2*k,s.m.hip,SADDLE) end
  Seat.turn(p)
  s:move(p)
  p.act,p.wind,p.hit,p.follow,p.trail=act,wind,hit,follow,trail
  return trace(s,out,n)
end
if jit then jit.off(M.trace) end
-- Return the place where a breath starts: the way from the feet to the mouth in tiles along x and y, and the lift in the picture.
-- The build function gives the mouth as a node and a place on it. Other figures return nil.
-- The numbers belong to the normal size of the figure. For a larger look, multiply them by its field grown.
function M.mouth(look,angle,p)
  local s=look.mount or look
  local q,N=s.m.mouth,Rig.N
  if not q then return end
  p.gaze,p.ride=0,look.mount~=nil
  for i=0,11 do N[i]=i%5==0 and 1 or 0 end
  Rig.k=0
  s:move(p)
  local o,k=q[1]*12,s.m.size or 1
  local x,y,z=(N[o]*q[2]+N[o+1]*q[3]+N[o+2]*q[4]+N[o+3])*k,(N[o+4]*q[2]+N[o+5]*q[3]+N[o+6]*q[4]+N[o+7])*k,(N[o+8]*q[2]+N[o+9]*q[3]+N[o+10]*q[4]+N[o+11])*k
  -- A tile is 32 pixels wide in the picture, and the camera shows .866 of a height.
  local c,d=cos(angle)/32,sin(angle)/32
  return x*(c-d)+y*(c+d),x*(c+d)+y*(d-c),z*.866
end
return M
