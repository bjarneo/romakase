-- The pirates of Pearl Cay: their people and weapons, the raid on Gullhaven, the hidden cove with its captain,
-- the large ship that the hero can win, and the treasure of the islets.
local P={}
local floor,ceil,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local TAU=2*pi
local rnd=math.random
local function pick(t) return t[rnd(#t)] end

-- The world ------------------------------------------------------------------------
-- The world script and the game share these places. Each large picture has its first tile, and the size of its foot along x and y.
-- The game draws the pictures, because a fire or a hand can change them. The world has a solid tile without a picture under each one.
local cove={
  x=475,y=448,
  -- The palisade, and the two tiles of its gate in the south wall. The north side is open to the beach.
  box={465,440,485,456},gate={474,475},beach={471,479},
  dock={474,424,475,439},
  fire={474,447},
  hole={485,442,447},                 -- The part of the east wall that the powder opens: x, and the first and the last y.
  plank={485,453},                    -- A loose plank that a careful eye finds.
  cage={482,453},tower={471,453},powder={482,444},loot={477,441},dice={470,450},flag={478,455},
  berth={478.6,430.5},
  props={
    {'hut_red',466,441,3,2},{'hut_blue',466,445,3,2},{'hut_grey',466,449,3,2},
    {'tower',471,453,2,2},{'powder_store',482,444,2,2},{'loot',477,441,2,1},
  },
}
local town={bell={410,402},landing={{413.5,404.5},{413.5,408.5}},anchor={420.8,407.4}}
-- The islets. A wreck has 4 tiles along x and 2 along y.
local islets={
  keelbreak={name='Keelbreak',x=462,y=392,wreck={460,391},chest={465,390}},
  saltbone={name='Saltbone Rock',x=430,y=490,chest={430,488}},
  candle={name='Candle Key',x=484,y=368},
}
-- The 8 dig places that only pirates know. marks are the things beside the place, and line is the riddle on the chart.
local charts={
  {x=428,y=370,land='The shore north of Gullhaven',line='Three grey sisters watch the gulls. The smallest one sits beside my share.',marks={{-3,-1,'boulder'},{-2,1,'boulder'},{-1,3,'boulder'}}},
  {x=374,y=443,land='The shore south of Gullhaven',line='One tree forgot its leaves. Dig where its shadow falls at noon.',marks={{0,-2,'deadtree'},{-3,1,'bones'}}},
  {x=453,y=477,land='The south of Pearl Cay',line='Five palms hold hands and dance. Dig where they look.',marks={{0,-2,'palm'},{3,0,'palm'},{2,3,'palm'},{-2,3,'palm'},{-3,0,'palm'}}},
  {x=484,y=369,land='Candle Key',line='Six candles burn for a crew that never got its pay.',marks={{-2,-1,'candles'},{0,-2,'candles'},{2,-1,'candles'},{2,1,'candles'},{0,2,'candles'},{-2,1,'candles'}}},
  {x=457,y=318,land='The coast of the Amber Reach',line='Two pillars hold up nothing at all. Dig between them.',marks={{-2,0,'pillar'},{2,0,'pillar'},{1,3,'rubble'}}},
  {x=72,y=431,land='The Lantern Isles',line='A cap too large for any head keeps my gold dry.',marks={{-1,-1,'giantcap'},{2,2,'ghostlamp'}}},
  {x=300,y=56,land='The north coast of the Copper Pass',line='A large fish came to the pines and stayed. Look between its ribs.',marks={{-1,0,'bones'},{1,0,'bones'},{0,-1,'bones'},{-3,2,'logs'}}},
  {x=456,y=171,land='The shore of the Ash Wall',line='A cold lamp guards a grave with no name. The grave tells no lies.',marks={{-1,-1,'grave'},{1,-1,'ghostlamp'}}},
}
P.cove,P.town,P.islets,P.charts=cove,town,islets,charts
-- bulk is a solid tile without a picture. The large pictures lie over it.
function P.defs(D,kit)
  D.wall('shipwood',true,kit.lit)
  kit.thing('bulk',{solid=true,shadow=0})
end

-- Weapons ---------------------------------------------------------------------------
-- The shapes of the weapons. arms.lua explains the pen.
local function arms(Arms)
  local weapon=Arms.weapon
  local brass,wood,hide,iron=0xe0a03c,0x7a4a2c,0x3a2620,0x4a4a5a
  -- A short, broad blade with a shell of brass before the hand.
  weapon('cutlass','sword',17.4,{3,-.6,13,-.4},function(p)
    p.sabre(.8,{2,1.15,.1,-1.35,7,1.2,-.1,-2.15,12.6,1.75,-.1,-2.6,17.4,2.4})
    p.bar(3,.55,11.4,.75,.3,.24,p.d)
    p.egg(p.s,1.6,0,-.6,.75,1.9,2.7,p.f) p.bar(1.5,-2.8,-1.2,-3.4,.75,.6,p.f) p.bar(-1.2,-3.4,-3.4,-.9,.6,.55,p.f)
    p.grip(-2.8,1,.85,hide,2) p.ball(p.s,-3.6,0,0,1.15,p.f)
  end)
  weapon('gullbite','sword',19,{3,-.6,15,.2},function(p)
    p.sabre(.85,{2,1.3,.1,-1.5,7.4,1.2,-.1,-2.5,13.6,2,0,-2.7,19,3.6})
    -- The blade has the notch of a beak, and white wings hold it.
    p.tri(p.s,{12.6,.1,1.7},{15.8,.1,2.5},{13.4,0,4.3},p.e,0,true)
    p.bar(3,.6,12.6,.9,.42,.26,0x3aa8c8,true)
    for k=-1,1,2 do p.bar(1.7,k*.8,5.8,k*3.9,1.15,.15,0xf4f0e4) end
    p.bar(1.4,-2.8,-1.4,-3.5,.7,.6,brass) p.bar(-1.4,-3.5,-3.8,-.9,.6,.5,brass)
    p.grip(-3,.8,.85,0x1f3a5a,1) p.ball(p.s,-4,0,0,1.25,brass) p.dot(p.s,1.6,0,0,0xff5a3c,2.4,2,2)
  end,{streak=0x9af0ff})
  -- A light axe with a long lower corner and a spike behind it.
  weapon('boarding_axe','axe',16.6,{7,-5,15.2,-4.8},function(p)
    p.rod(-4.4,14.6,.82,.82,wood) p.ring(-4.5,1.15,.6,p.f) for i=0,2 do p.ring(-1.4+i*1.5,1.05,.4,0x9a2f34) end
    p.plate({14.6,-.4,15.8,-4,12,-5,7.4,-5.4,10.8,-.4},.5,p.c)
    p.bevel(.5,{15.8,-4,12,-5,7.4,-5.4},{16.6,-5.6,11.9,-7,5.4,-7.2},1)
    p.rod(10.8,14.8,1.25,1.2,p.d) p.bar(12.9,.8,13.2,3,1,.7,p.d) p.bar(13.2,3,11.4,6,.7,.12,p.c)
  end,{sign={8.4,-3.4,15,-3}})
  -- A barrel of bronze on a stock. A lock with a flint sits behind it.
  weapon('hand_cannon','cross',12.4,{1,0,10,0},function(p)
    local s=p.s
    p.rod(-6.6,1.4,1.45,1.6,wood) p.limb(s,-6.2,0,-.2,-9.8,0,-2.2,1.5,2,wood) p.limb(s,-9.8,0,-2.2,-10.6,0,-2.7,2.05,2.05,p.f)
    p.rod(-1.6,10.6,1.9,1.6,p.c) p.rod(10.4,12.2,1.7,2.7,p.c) p.egg(s,12.3,0,0,.8,2.1,2.1,0x140e18) p.dot(s,12.9,0,0,0x100c14,2.2,3,3)
    p.ring(-1.4,2.3,.8,p.f) p.ring(3.6,2.15,.7,p.f) p.ring(8.6,2,.65,p.f)
    p.limb(s,-2.6,0,1.6,-4.4,0,3.4,.6,.5,p.d) p.limb(s,-4.4,0,3.4,-2.8,0,3.9,.5,.3,p.d) p.dot(s,-2.4,0,2.2,0xffb040,2.4,2,1)
    p.limb(s,-3.2,0,-1.2,-4.6,0,-3.2,.5,.4,p.d) p.limb(s,.6,0,-1.6,7,0,-1.4,.5,.5,wood)
  end,{deep=2,sign={-1,0,8,0},view={40,60},stuff=0x78829a,bare=true})
  -- The bosun swings a hook on a chain.
  weapon('chain_hook','mace',14.5,{9,0,14.5,0},function(p)
    p.rod(-3.4,5,.95,.95,wood) p.ring(5,1.3,.6,iron) p.ring(-3.4,1.2,.6,iron)
    p.rod(5.4,9.4,.55,.55,iron) p.ball(p.s,9.8,0,0,1.2,p.c)
    p.bar(9.8,0,13.4,-1.2,.95,.95,p.c) p.bar(13.4,-1.2,14.6,-4,.95,.8,p.c) p.bar(14.6,-4,12.2,-6.2,.8,.6,p.c) p.bar(12.2,-6.2,9.4,-5,.6,.1,p.e)
  end,{hang={-3.4,0,3,5}})
end

-- People ----------------------------------------------------------------------------
-- The clothes of the sea. These options of a look belong to this pack:
--   rag, ragc        a scarf around the head with two loose ends, and its second colour
--   cocked, rim      a hat with three corners and the colour of its rim. plume adds a feather.
--   patch            a patch over the left eye          ear    a ring of gold in the ear
--   stripes          the second colour of a shirt       vest   an open vest over the shirt
--   girdle           a sash around the hip with two loose ends
--   coat, cuff       a long coat with tails that swing
--   peg              a wooden right leg                 parrot a bird on the left shoulder
--   haul             what a person without a weapon holds: crate, sack or keg in both arms, mug in the right hand, or empty
--   pistol           a small hand cannon in the left hand
local CHEST,HEAD,HIP,GUT=3,4,1,2
local SHIN,FOOT,ARM,FORE,HAND,TOOL,NOCK,ARROW,FLASK=8,10,12,14,16,18,20,187,143
-- Nodes that no other part of these people uses. END holds the loose ends of the scarf and of the sash, and the tails of a coat take 8 nodes.
local END,PEG,BIRD,TAILS,GUN=144,148,149,152,160
local TURN=.5                                    -- The turn of the chest in a shot with a pistol, in radians.
local function dress(Rig,s,o)
  local limb,ball,egg,tri,quad,box,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.box,Rig.dot,Rig.bond
  local m=s.m
  local w,hr=m.w,(o.head or 1)*2.78
  local ink,gold=0x1a1026,0xf0b93a
  local T=m.sh-m.hip
  if o.stripes then
    local c=o.stripes
    s.node=CHEST
    egg(s,0,0,.2,3.7*w,4.9*w,1.05,c) egg(s,0,0,-2.6,4.2*w,5.5*w,1.05,c) egg(s,0,0,-5.2,4*w,4.6*w,1,c)
    s.node=GUT egg(s,0,0,-.9,3.75*w,4.1*w,.9,c)
    local ar=1.75*(o.arm or 1)
    for i=0,1 do
      s.node=ARM+i limb(s,m.arm*.42,0,0,m.arm*.58,0,0,ar*1.17,ar*1.17,c)
      if not o.bare then s.node=FORE+i limb(s,m.arm*.08,0,0,m.arm*.24,0,0,ar*1.14,ar*1.12,c) limb(s,m.arm*.6,0,0,m.arm*.76,0,0,ar*1.06,ar*1.04,c) end
    end
  end
  if o.vest then
    s.node=CHEST
    for d=-1,1,2 do
      egg(s,-.7,d*2.5*w,-1.7,3.8*w,3.1*w,4,o.vest) limb(s,1.6*w,d*3.9*w,.8,2.4*w,d*3.3*w,-5.4,1.25,1.1,o.vest)
    end
    egg(s,-1.7*w,0,-2.4,2.9*w,4.3*w,4.4,o.vest)
  end
  if o.girdle then
    s.node=HIP
    egg(s,0,0,2.2,3.75*w,4.5*w,1.35,o.girdle) egg(s,0,0,1,3.7*w,4.4*w,1.05,o.girdle)
    ball(s,1.6*w,3.9*w,1.4,1.25,o.girdle)
    bond(s,HIP,1.6*w,4*w,1.2,END+2,0,0,0,.95,1.25,o.girdle) bond(s,HIP,.6*w,4.2*w,1.2,END+3,0,0,0,.85,1.05,o.girdle)
  end
  if o.coat then
    local c=o.coat
    local dark=floor(floor(c/65536)*.74)*65536+floor(floor(c/256)%256*.74)*256+floor(c%256*.74)
    m.coat=true
    -- The coat is open in front. Its tails hang from the hip down to the knees.
    local function top(i) local a=.62+i*(TAU-1.24)/7 return {cos(a)*3.7*w,sin(a)*4.5*w,2.8,HIP} end
    for i=0,6 do quad(s,top(i),top(i+1),{0,0,0,TAILS+i+1},{0,0,0,TAILS+i},i%2==0 and c or dark) end
    for i=0,6 do bond(s,TAILS+i,0,0,0,TAILS+i+1,0,0,0,.55,.55,o.rim or c) end
    for _,i in ipairs{0,7} do local q=top(i) bond(s,HIP,q[1],q[2],q[3],TAILS+i,0,0,0,.6,.6,o.rim or c) end
    s.node=CHEST
    for d=-1,1,2 do limb(s,2.6*w,d*3*w,1.2,3.7*w,d*1.5*w,-5.4,1.05,.75,c) limb(s,2.9*w,d*2.3*w,1.5,3.95*w,d*1*w,-5.2,.34,.34,o.rim or gold) end
    for i=0,1 do s.node=FORE+i limb(s,m.arm*.5,0,0,m.arm*.86,0,0,2.15,2.55,o.cuff or c) limb(s,m.arm*.44,0,0,m.arm*.5,0,0,2.3,2.3,o.rim or gold) end
  end
  if o.haul=='mug' then
    s.node=HAND+1
    limb(s,1.2,0,-2,1.2,0,1.8,1.7,1.85,0x9a6236) egg(s,1.2,0,-.9,1.95,1.95,.5,0x4a4a5a) egg(s,1.2,0,2.2,1.75,1.75,.8,0xfff4dc)
    limb(s,2.9,0,1,3.9,0,-.2,.45,.45,0x6a4024) limb(s,3.9,0,-.2,2.8,0,-1.4,.45,.45,0x6a4024)
  elseif o.haul and o.haul~='empty' then
    s.node=CHEST
    if o.haul=='sack' then
      egg(s,6.4,0,-3.6,3.3,4,3.9,0xc9a878) limb(s,6,0,.4,5.6,0,2.4,1.5,.9,0xc9a878) egg(s,5.9,0,1,1.5,1.5,.5,0x7a4a2c)
    elseif o.haul=='keg' then
      limb(s,6.8,-2.6,-4.4,6.8,2.6,-4.4,3.2,3.2,0x9a6236) for d=-1,1,2 do egg(s,6.8,d*2.4,-4.4,3.6,.6,3.6,0x4a4a5a) egg(s,6.8,d*5.2,-4.4,2.4,.9,2.4,0xb98048) end
    else
      box(s,7.2,0,-4.4,6.6,8.4,6.2,0xa9713c) for d=-1,1,2 do limb(s,10.6,d*3.9,-7.4,10.6,d*3.9,-1.4,.55,.55,0x6a4024) end
      limb(s,10.6,-3.9,-1.4,10.6,3.9,-1.4,.55,.55,0x6a4024) limb(s,10.6,-3.9,-7.4,10.6,3.9,-7.4,.55,.55,0x6a4024) limb(s,10.7,-3.6,-7,10.7,3.6,-1.8,.45,.45,0x8a5630)
    end
  end
  if o.pistol then
    s.node=GUN
    limb(s,-1.6,0,-.6,1.4,0,.4,1,.95,0x7a4a2c) limb(s,.8,0,.5,6.4,0,.7,1.15,1,0x78829a) limb(s,6.4,0,.7,7.6,0,.7,1.1,1.6,0x78829a) dot(s,7.9,0,.7,ink,2,2,2) egg(s,2.2,0,.55,.45,1.4,1.4,gold)
  end
  if o.peg then
    s.node=SHIN+1 egg(s,0,0,-.8,2.25,2.2,1.4,0x5a3a26)
    bond(s,SHIN+1,0,0,-1,PEG,0,0,0,1.3,.95,0xb98a58) bond(s,PEG,0,0,0,PEG,0,0,-.9,1.35,1.35,0x4a4a5a)
  end
  if o.parrot then
    local a,b=o.parrot,o.wing or 0x2f8ad0
    s.node=BIRD
    limb(s,0,0,1,-.6,0,3.4,1.5,1.35,a) limb(s,-1,0,1.4,-2.4,0,-2.6,1,.35,b) limb(s,-.8,.2,1,-1.8,0,-2,.8,.3,0xf0c33a)
    for d=-1,1,2 do bond(s,BIRD,-.4,d*1.2,3,BIRD+1,0,d*1.5,0,.95,.5,b) end
    s.node=BIRD+2
    ball(s,0,0,0,1.55,a) limb(s,1.1,0,.2,2.3,0,-.9,.85,.25,0x2a2430) dot(s,.9,1.1,.5,0xffffff,1.8,2,2) dot(s,1,1.2,.5,ink,2.2) dot(s,.9,-1.1,.5,0xffffff,1.8,2,2) dot(s,1,-1.2,.5,ink,2.2)
  end
  s.node=HEAD
  if o.rag then
    local c=o.rag
    egg(s,-.45,0,1.25,hr*1.15,hr*1.13,hr*.92,c) egg(s,-.1,0,.95,hr*1.2,hr*1.17,.75,o.ragc or c)
    ball(s,-hr*1.1,.9,.8,1,c)
    bond(s,HEAD,-hr*1.15,.9,.8,END,0,0,0,.9,1.1,c) bond(s,HEAD,-hr*1.15,1.1,.6,END+1,0,0,0,.8,.95,o.ragc or c)
    if o.ragc then dot(s,1.7,1.1,3,o.ragc,1.4) dot(s,.6,-1.5,3.4,o.ragc,1.4) dot(s,-1.4,.6,3.9,o.ragc,1.4) dot(s,-2,-1.7,2.4,o.ragc,1.4) dot(s,-1.6,2.2,2.6,o.ragc,1.4) end
  end
  if o.cocked then
    local c,trim=o.cocked,o.rim or gold
    egg(s,-.2,0,3,hr*1.02,hr*1.02,2.5,c)
    -- The rim stands up between the three corners.
    local function corner(a,r,z) return {cos(a)*r-.2,sin(a)*r,z} end
    for i=0,2 do
      local a,b=i*TAU/3,(i+1)*TAU/3
      local p,q=corner(a,hr*1.95,2.3),corner(b,hr*1.95,2.3)
      local u,v=corner(a+.72,hr*1.24,5.5),corner(b-.72,hr*1.24,5.5)
      quad(s,p,u,v,q,c,.4) tri(s,p,{-.2,0,2.2},q,c)
      limb(s,p[1],p[2],p[3],u[1],u[2],u[3],.42,.42,trim) limb(s,u[1],u[2],u[3],v[1],v[2],v[3],.42,.42,trim) limb(s,v[1],v[2],v[3],q[1],q[2],q[3],.42,.42,trim)
    end
    if o.plume then
      for i=0,4 do egg(s,-1.2-i*1.25,2.6+i*.35,5+sin(i*.75)*2.6,1.5,.9,1.45-i*.1,i%2==0 and o.plume or 0xffffff) end
    end
    if o.skullsign then dot(s,hr*.9,0,4.6,0xf4f0e4,2.4,2,2) end
  end
  if o.patch then
    dot(s,hr*.84,hr*.42,.35,ink,2.2,3,3)
    limb(s,hr*.84,hr*.42,1,hr*.1,-hr*.96,2,.34,.34,ink) limb(s,hr*.84,hr*.5,.9,-hr*.1,hr*.98,1.1,.34,.34,ink)
  end
  if o.ear then else if o.ring then dot(s,-.1,hr*.98,-1.2,gold,2,1,2) dot(s,-.1,-hr*.98,-1.2,gold,2,1,2) end end
  if o.mane then
    -- Long hair falls over the shoulders and down the back.
    egg(s,-1,0,-.2,hr*1.04,hr*1.12,hr*1.1,o.mane)
    for d=-1,1,2 do bond(s,HEAD,-.6,d*hr*.98,-.6,CHEST,1.4,d*3.3*w,-1.4,1.35,.75,o.mane) end
    bond(s,HEAD,-hr*.8,0,-.6,CHEST,-4.6*w,0,-1.6,2.3,2.1,o.mane) bond(s,CHEST,-4.6*w,0,-1.6,CHEST,-5*w,.3,-6,2.1,.7,o.mane)
  end
  if o.stache then for d=-1,1,2 do limb(s,hr*.9,d*.3,-1,hr*.78,d*2.1,-1.7,.55,.3,o.stache) end end
  if o.braid then bond(s,HEAD,-hr*.9,0,-.5,CHEST,-4.6*w,0,-1.5,1.5,.95,o.braid) ball(s,-hr*.95,0,-.6,.6,gold) end
end

-- Movements of the clothes. They follow the pose that the body already has.
local function sway(Rig,s,p)
  local o,m=s.o,s.m
  local spot,joint,stretch,aim,Z=Rig.spot,Rig.joint,Rig.stretch,Rig.aim,Rig.Z
  local run,fall,t,time=min(1,p.run),p.fall,p.step,p.time
  local gait=(p.ride or p.fly) and 0 or p.pace*(1-fall)
  local w=m.w
  local blow=(p.hit+.6*p.follow-.4*p.wind)
  -- The wind of the sea moves each loose end a little.
  local puff=sin(TAU*time*2)*.35
  local held=m.held
  if held and held.bare then Z[NOCK],Z[ARROW]=0,0 end
  local shoots=p.act=='throw'
  -- The barrel jumps up at the shot, and then it sinks.
  if held and held.bare and (shoots or not p.act) then local kick=p.follow*p.follow if kick>0 then joint(TOOL,TOOL,-2.2*kick,0,0,0,-.62*kick,0) end end
  if o.pistol then
    -- The left shoulder goes first in a shot, so the pistol turns back to the line of the shot. At rest it points to the ground.
    local k=shoots and p.k*(p.wind+p.hit+p.follow) or 0
    joint(GUN,HAND,0,0,0,TURN*k,(1-k)*.5-.75*p.follow*k,0)
  end
  if shoots and o.shape=='chain_hook' and p.wind>0 and fall==0 then
    -- The hook goes around over the head three times.
    local a,k=-TAU*3*p.u/max(.05,p.at),p.wind*p.k
    aim(TOOL,HAND+1,0,0,.6,(1-k)*.5+k*cos(a),k*sin(a)-(1-k)*.1,(1-k)*.85+k*.22)
  end
  if o.rag or o.girdle then
    local back=gait*(1.6+3.4*run)+blow*1.4
    local hr=(o.head or 1)*2.78
    if o.rag then spot(END,HEAD,-hr*1.35-1.4-back*.8,1.5+puff,-2.4+back*.7+puff*.6) spot(END+1,HEAD,-hr*1.25-.6-back*.6,2.4-puff,-3.2+back*.5) end
    if o.girdle then
      local swing=sin(TAU*t)*gait
      spot(END+2,HIP,1.9*w-back*.7+swing*1.6,4.6*w,-3.6+back*.3) spot(END+3,HIP,.2*w-back+swing*1.2,4.9*w+puff,-2.6+back*.4)
    end
  end
  if o.coat then
    local swing=sin(TAU*t)*gait
    local long,back=m.leg*8.8,gait*(1+3*run)+blow*.8
    for i=0,7 do
      local a=.62+i*(TAU-1.24)/7
      local c,d=cos(a),sin(a)
      local flare=1+.16*gait+.05*sin(TAU*(time+i*.21))
      local x=c*5.2*w*flare-back*(1-.6*c)+swing*d*1.5
      -- The tails do not hang below the ground when the body bends low.
      spot(TAILS+i,HIP,x,d*5.9*w*flare,-long+back*.4*(1-c)+max(0,3.4*p.low))
    end
  end
  if o.haul=='mug' then
    -- The mug goes to the mouth, so nobody needs a flask.
    if p.act=='drink' then Z[FLASK]=0 end
  elseif o.haul and o.haul~='empty' and fall<.05 then
    local a=m.arm
    for i=0,1 do
      local d=1-2*i
      local sy=d*5.3*w
      local x,y,z=6.6,d*4.2-sy,-4.9+.6
      local l=sqrt(x*x+y*y+z*z)
      if l>2*a*.99 then local k=2*a*.99/l x,y,z,l=x*k,y*k,z*k,2*a*.99 end
      local k=(-.3*x+d*.6*y-.7*z)/(l*l)
      local u,v,q=-.3-k*x,d*.6-k*y,-.7-k*z
      k=sqrt(max(0,a*a-l*l/4))/max(.05,sqrt(u*u+v*v+q*q))
      u,v,q=x/2+u*k,y/2+v*k,z/2+q*k
      aim(ARM+i,CHEST,0,sy,-.6,u,v,q) aim(FORE+i,CHEST,u,sy+v,q-.6,x-u,y-v,z-q) spot(HAND+i,CHEST,x,sy+y,z-.6)
    end
  end
  if o.peg then spot(PEG,FOOT+1,.2,0,.4) Z[FOOT+1]=0 end
  if o.parrot then
    -- The bird rides on the shoulder. It opens its wings when the body moves fast or strikes.
    local flap=min(1,gait*run*1.1+p.hit+p.wind*.6+(p.act and .4*p.k or 0))
    local beat=sin(TAU*(time*8%1))
    joint(BIRD,CHEST,-.6,4.9*w,1.4+flap*(1.2+beat*.6),0,-.1+.12*sin(TAU*time*2),0)
    spot(BIRD+1,BIRD,-1.8-flap,0,-.4+flap*(3.6+3.4*beat)) stretch(BIRD+1,1,1+flap*2.6,1)
    joint(BIRD+2,BIRD,.2,0,4.6,.7*sin(TAU*time)*max(0,sin(TAU*time*3)),0,.25*sin(TAU*time*2))
  end
end

-- The Black Gull: black planks, bone white rails, red cloth with a white gull, and a gull at the bow.
local function rigged()
  local Ship=require 'more.ship'
  Ship.styles.gull={c=0x2f2a36,c2=0x3a3442,wale=0x18161f,keel=0x5c2226,band=0x39333f,lid=0xa82430,trim=0xd8a43c,deck=0xa8845a,seam=0x66492f,rail=0xd9cdb2,glass=0xffc860,metal=0x3c3a46,
    sail=0x9c2028,sail2=0x741620,sail3=0xa8303a,ink=0xf6f0e2,ink2=0xf0b93a,flag=0x201c28,flagink=0xf6f0e2,mark='gull',head='gull',masts=3}
  if Ship.titles[#Ship.titles]~='Black Gull' then Ship.titles[#Ship.titles+1]='Black Gull' end
  -- A gull with wide wings: two bent wings, a body and a beak.
  function Ship.marks.gull(s,c,Rig,c2)
    for d=-1,1,2 do
      Rig.limb(s,.4,d*1,-1,.4,d*7,5.4,2.5,2.1,c,true) Rig.limb(s,.4,d*7,5.4,.4,d*14.6,1.6,2.1,.4,c,true)
      Rig.limb(s,.2,d*3,1,.2,d*8.4,1,1.7,.4,c,true)
    end
    Rig.egg(s,.6,0,-2.4,1.2,2.6,4.6,c,true) Rig.ball(s,1,0,3.4,2.1,c,true) Rig.limb(s,1.6,0,3,1.8,0,.4,1,.2,c2 or 0xf0b93a,true)
    Rig.limb(s,.3,0,-6,.3,0,-10,1.2,2.2,c,true)
  end
  function Ship.heads.gull(s,x,z,o,Rig)
    local w,k=0xf4efe2,0x2a2632
    Rig.egg(s,x-3,0,z+2,5,3,3.4,w) Rig.limb(s,x-1,0,z+3,x+1,0,z+8,2.2,1.9,w) Rig.egg(s,x+2,0,z+9,2.7,2.1,2.1,w) Rig.limb(s,x+4,0,z+8.6,x+8,0,z+7,1.2,.4,0xf0a02e)
    for d=-1,1,2 do Rig.limb(s,x-4,d*2,z+4,x-9,d*8,z+10,2,1.5,w) Rig.limb(s,x-9,d*8,z+10,x-17,d*11,z+7,1.6,.4,k) Rig.dot(s,x+3,d*1.6,z+9.8,0x1a1026,1.5,1,1) end
  end
end
-- A shot, the cast of a hook and a roll of dice are throws without a stone. models.lua explains the numbers of a pose.
local function ease(u) u=max(0,min(1,u)) return u*u*(3-2*u) end
local function gestures(M)
  local throw=M.gestures.throw
  local function shot(u,p) if p.free then return 1,0,0 end return p.wind,p.hit,p.follow end
  -- The hook leaves the hand at the end of the cast, so the figure holds only the end of the chain.
  local function cast(u,p) if p.free then return 1,0,0 end return p.wind,p.hit,p.follow,min(1,p.hit*p.hit+p.follow*1.6) end
  function M.gestures.throw(m,o,pose)
    if o.pistol then
      local r,tool={-1.95,.8,-1.9},{-.75,-.9}
      return {own=true,curve=shot,
        pose{hip=-1.2,fore=-.6,lean=-.04,turn=-TURN,yaw=-.3,nod=.05,l={.04,.86,1.95,.2},r=r,tool=tool,fl={3.6,.2},fr={-3,.5,.2}},
        pose{hip=-1.2,fore=-.8,lean=-.06,turn=-TURN,yaw=-.3,nod=.05,l={.06,.84,1.95,.2},r=r,tool=tool,fl={3.6,.2},fr={-3,.5,.2}},
        pose{hip=-1.6,fore=-1.8,lean=-.2,turn=-TURN,yaw=-.3,nod=-.05,l={.55,.7,1.7,.4},r=r,tool=tool,fl={3.6,.2},fr={-3,.5,.2}}}
    elseif o.shape=='hand_cannon' then
      -- The stock lies below the left arm, and the right hand holds it there.
      return {own=true,curve=shot,
        pose{hip=-2.6,fore=.8,lean=.16,nod=.02,cock=.1,l={-.55,.78,1.15,.25},r={-.62,.62,.1},fl={4,.5},fr={-3.6,.5,.35}},
        pose{hip=-2.8,fore=.8,lean=.18,nod=.02,cock=.1,l={-.55,.78,1.15,.25},r={-.62,.62,.1},fl={4,.5},fr={-3.6,.5,.35}},
        pose{hip=-2,fore=-3,lean=-.24,nod=.1,l={-.28,.66,1.2,.4},r={-.6,.5,.05,.2},fl={3,.5},fr={-5,.5,.2},jaw=.5}}
    elseif o.shape=='chain_hook' then
      return {own=true,curve=cast,
        pose{hip=.2,fore=-1.4,lean=-.16,turn=-.35,yaw=-.2,nod=-.05,r={1.5,.97,-1.1,.8},l={-.25,.8,1.4},fl={2.6,.3},fr={-2.4,.4,.2}},
        pose{hip=-2.4,fore=3,lean=.42,turn=.4,yaw=.15,r={.08,1,-.45},l={-1.6,.8,1.7},tool={.02,0},fl={-3,.3,.5},fr={4.4,.3},jaw=.8},
        pose{hip=-2.8,fore=-2.2,lean=-.3,turn=-.2,yaw=-.1,nod=.05,r={-.35,.5,-.2},l={-.12,.86,.25},fl={4,.5,-.2},fr={-2.8,.6,.2},jaw=.5},
        pose{bare=1}}
    end
    if o.haul=='empty' then
      -- The hand shakes the dice beside the ear. Then it rolls them over the barrel.
      return {curve=function(u) local a,b=ease(u/.16)*(1-ease((u-.52)/.1)),ease((u-.52)/.1)*(1-ease((u-.74)/.22)) return a,b,0,a*sin(u*62) end,
        pose{r={.85,.66,-.62,.7},cock=-.1,nod=-.05},
        pose{fore=1,lean=.2,nod=.2,r={-.35,.95,.15}},nil,
        pose{r={w=0,.13,.04,.1}}}
    end
    return throw(m,o,pose)
  end
end
function P.models(M,kit)
  local Rig=kit.Rig
  rigged()
  arms(kit.Arms)
  gestures(M)
  local build,move=M.human.build,M.human.move
  local wears={'rag','cocked','patch','ring','stripes','vest','girdle','coat','peg','parrot','haul','pistol','stache','braid','mane'}
  function M.human.build(s,o)
    build(s,o)
    for _,k in ipairs(wears) do if o[k] then s.m.salt=true end end
    if s.m.salt then dress(Rig,s,o) elseif s.m.held and s.m.held.bare then s.m.salt=true end
  end
  function M.human.move(s,p)
    move(s,p)
    if s.m.salt then sway(Rig,s,p) end
  end
end

local skins={0xe6b088,0xc98a5e,0x8f5a3c,0xf0c8a4,0x5f3a28}
function P.cast(add,C)
  local function other(name,as,o)
    local c=C[name]
    for k,v in pairs(c.o) do if o[k]==nil then o[k]=v end end
    for k,v in pairs(o) do if v==0 then o[k]=nil end end
    add(as,c.model,o,c.w,c.h)
    c.others=c.others or {}
    c.others[#c.others+1]=as
  end
  -- The deckhands come from many coasts, so each look has its own skin, scarf and shirt.
  add('pirate_deckhand','human',{skin=skins[2],shirt=0xf0ead8,stripes=0xb8323a,legs=0x34405e,boots=0x4a3222,rag=0xc8343c,ragc=0xf4ecd8,girdle=0x3a6a8a,weapon='sword',shape='cutlass',ring=true})
  other('pirate_deckhand','pirate_deckhand_2',{skin=skins[5],shirt=skins[5],sleeve=skins[5],vest=0x3f6a4a,stripes=0,legs=0xd8cba8,rag=0xe8b93a,ragc=0x9a4a1e,girdle=0xa8323a,beard=0x1c1418})
  other('pirate_deckhand','pirate_deckhand_3',{skin=skins[4],shirt=0xe8eef2,stripes=0x2f5a96,legs=0x7a5a3a,rag=0x2f5a96,ragc=0,girdle=0xc87a2a,mane=0xc8622a,patch=true})
  other('pirate_deckhand','pirate_deckhand_4',{skin=skins[1],shirt=0x5a3a5e,sleeve=skins[1],vest=0x8a5a34,stripes=0,legs=0x3a3440,rag=0x4a9a8a,ragc=0xf0ead8,girdle=0xe0b040,beard=0xa8562c,weapon='axe',shape='boarding_axe',peg=true})
  -- The gunner has a tall hat, a belt with shot and a hand cannon.
  add('pirate_gunner','human',{skin=skins[3],shirt=0x4a3a56,sleeve=0xd8cba8,legs=0x3a3440,boots=0x2a2024,vest=0x6a2a30,cocked=0x3a2c3a,rim=0xd8a040,beard=0x1c1418,girdle=0x2f7a7a,weapon='cross',shape='hand_cannon',metal=0x78829a,fit=0xe0a03c,wide=1.06})
  other('pirate_gunner','pirate_gunner_2',{skin=skins[4],sleeve=0xe8eef2,vest=0x2f5a6a,cocked=0x5a4030,rim=0xf0ead8,beard=0,stache=0xd9a34a,hair=0xd9a34a,long=true,girdle=0xb8323a,patch=true})
  -- The bosun is wide and loud. His leg is of oak.
  add('pirate_bosun','human',{skin=skins[1],shirt=0xf0ead8,stripes=0x3a3a4a,sleeve=skins[1],bare=true,vest=0x7a3a2a,legs=0x4a3a30,rag=0x2a2a36,ragc=0xd8343c,girdle=0x8a2a34,beard=0x3a2218,stache=0x3a2218,wide=1.3,arm=1.25,k=1.12,peg=true,ring=true,weapon='mace',shape='chain_hook',metal=0xb9c4d6},52,54)
  -- The captain. Red hair, a red coat, a black hat and a green bird.
  add('orla_marr','human',{skin=skins[4],shirt=0xf6f0e2,chest=0xa82430,sleeve=0xa82430,coat=0xa82430,cuff=0x3a1a28,rim=0xf0b93a,legs=0x2a2430,boots=0x3a2620,hair=0xd8501e,mane=0xd8501e,cocked=0x241c2a,plume=0xe8e4f0,skullsign=true,girdle=0xe8b93a,
    weapon='sword',shape='gullbite',metal=0xe4f4ff,parrot=0x3aa84a,pistol=true,ring=true,k=1.08},56,58)
  add('orla_guest','human',{skin=skins[4],shirt=0xf6f0e2,chest=0xa82430,sleeve=0xa82430,coat=0xa82430,cuff=0x3a1a28,rim=0xf0b93a,legs=0x2a2430,boots=0x3a2620,hair=0xd8501e,mane=0xd8501e,cocked=0x241c2a,plume=0xe8e4f0,skullsign=true,girdle=0xe8b93a,parrot=0x3aa84a,ring=true},56,58)
  -- The mate who stayed with his chest.
  local bones=C.skeleton.o
  local mate={cocked=0x3a3440,rim=0x9a8a5a,girdle=0x6a2a30,weapon='sword',shape='cutlass',k=1.1,patch=true}
  for k,v in pairs(bones) do if mate[k]==nil and k~='shield' and k~='shieldShape' and k~='helm' then mate[k]=v end end
  add('dead_mate','human',mate,48,52)
  -- People around them.
  add('pirate_lookout','human',{skin=skins[2],shirt=0xd8cba8,stripes=0x6a7a3a,legs=0x5a4632,rag=0x6a7a3a,girdle=0xb8323a,weapon='knife',ring=true})
  add('navigator','human',{skin=skins[3],shirt=0xe8eef2,vest=0x2f5a7a,legs=0x5a4a3a,boots=0x3a2620,hair=0x181218,braid=0x181218,girdle=0xe0a83c,ring=true})
  add('ship_gunner','human',{skin=skins[1],shirt=0x7a8a5a,sleeve=skins[1],vest=0x4a3a30,legs=0x4a4238,helm='cap',helmc=0x4a5a44,beard=0xb8b0a8,girdle=0x8a2a34,wide=1.12})
  add('ship_cook','human',{skin=skins[4],shirt=0xf0ead8,stripes=0x3a7a8a,legs=0x5a4632,rag=0xf4f0e4,apron=0xe8dcc0,stache=0x8a3a1e,wide=1.18,peg=true})
  add('old_salt','human',{skin=skins[2],shirt=0x4a6a8a,legs=0x4a4238,rag=0x8a3a34,beard=0xe8e8f0,mane=0xe8e8f0,peg=true,patch=true,girdle=0x6a5a4a,parrot=0xd8443a,wing=0x3a7ad0})
end

-- Items and creatures ------------------------------------------------------------------
-- Red Orla Marr leaves this cutlass, or she gives it away when the hero spares her.
local gullbite={'gullbite','Gullbite',2300,20,30,.96,1.85,'blades',{style='sword',shape='gullbite',might=42,guard=10,bleed=3,named=true,fixed={haste=8,crit=8,luck=20},text='The cutlass of Red Orla Marr. A white gull holds the blade.'}}
P.named=gullbite
-- The smoke of a hand cannon. x,y is the muzzle, and dx,dy the direction of the shot.
local smoke={up=16,life=.9,fall=-14}
local function puff(G,e,dx,dy)
  local x,y,z=e.x+dx*.7,e.y+dy*.7,(e.z or 0)+15
  G.burst(x,y,z,5,255,196,96,3.2) G.burst(x+dx*.3,y+dy*.3,z,11,206,200,196,1.1,smoke)
end
local HOOK=.2                                    -- The seconds that the hook of the bosun flies.
function P.data(X,kit)
  local I,C=X.items,X.creatures
  kit.weapon('cutlass','Cutlass','cutlass',74,9,14,.84,1.65,'blades',{style='sword',might=16,guard=7,text='Short, broad and quick. Its shell stops a blow.'})
  kit.make('cutlass',1,'forge','smithing',22,{{'metal',6},{'hide',1}})
  kit.weapon('boarding_axe','Boarding Axe','boarding_axe',128,12,20,1.08,1.7,'hafted',{style='axe',w=6,might=26,chop=true,sunder=2,bleed=1.5,text='It opens doors, ropes and pirates.'})
  kit.make('boarding_axe',1,'forge','smithing',44,{{'metal',9},{'board',2},{'hide',1}})
  -- shoots names the ammunition, the picture and the sound of a weapon that does not shoot arrows.
  kit.weapon('hand_cannon','Hand Cannon','hand_cannon',540,46,72,3.3,8,'archery',{style='cross',hands=2,w=11,might=40,ammo=true,ranged=true,pierce=true,stun=.5,flight=24,text='Slow, loud and strong. It needs lead shot.',
    shoots={ammo='lead_shot',sprite='shot_ball',sound='captain_shot',none='You have no lead shot.',fn=function(G,h,dx,dy) puff(G,h,dx,dy) G.shake=min(1,G.shake+.16) h.recoilX,h.recoilY=-(dx-dy)*5,-(dx+dy)*2.5 end}})
  kit.make('hand_cannon',1,'forge','smithing',72,{{'metal',18},{'board',6},{'ember',1}})
  kit.weapon(gullbite[1],gullbite[2],gullbite[1],gullbite[3],gullbite[4],gullbite[5],gullbite[6],gullbite[7],gullbite[8],gullbite[9])
  kit.supply('lead_shot','Lead Shot','lead_shot',4,.1,{kind='ammo',text='Heavy balls for a hand cannon.'})
  kit.make('lead_shot',10,'forge','smithing',18,{{'iron',2}})
  if not I.tricorn then kit.armour('tricorn','Tricorn','tricorn','head',64,2,1,{luck=6,text='A hat with three corners. Pirates trust it.'}) end
  kit.armour('pirate_sash','Red Sash','pirate_sash','cloak',26,1,1,{text='Pirates of Pearl Cay wear it. With a tricorn, you look like one of them.'})
  local add=kit.add
  add('captain_letter','Letter with a Gull','sealed_letter','key',0,.1,{text='A black seal with a white gull closes it. Read it in your pack.',use=function(it,h) return P.read(it,h) end})
  for n=1,3 do add('captain_map_'..n,'Torn Map, Part '..n,'scrap','key',0,.1,{text='A third of a map. The edge is torn.',use=function(it,h) return P.read(it,h) end}) end
  add('captain_map','Map of Marrow Cove','pirate_chart','key',0,.1,{text='Three parts, and one cross at the north of Pearl Cay.',use=function(it,h) return P.read(it,h) end})
  add('pirate_chart','Pirate Chart','pirate_chart','map',180,.1,{text='A coast, a cross and a riddle. Use it to look at the picture.',use=function(it,h) return P.read(it,h) end})
  add('town_goods','Goods of Gullhaven','town_goods','key',0,6,{stack=true,text='Pirates took this crate. The people of Gullhaven want it back.'})

  local mob=kit.mob
  mob('pirate_deckhand','Deckhand',54,6,12,3,3.4,.98,1.55,8,24,'foe',{folk=true,drops={{'bandage',1,2,.3},{'bread',1,2,.25},{'pirate_sash',1,1,.1},{'tricorn',1,1,.03}},gear=.1,carries={'cutlass','boarding_axe'},xp=16})
  mob('pirate_gunner','Pirate Gunner',66,7,13,4,2.8,1.5,1.5,9.5,36,'foe',{folk=true,drops={{'lead_shot',4,10},{'tricorn',1,1,.14},{'pirate_sash',1,1,.1}},gear=.12,carries={'hand_cannon','cutlass'},xp=24})
  mob('pirate_bosun','Pirate Bosun',210,12,21,8,2.9,1.35,2,9,90,'foe',{folk=true,drops={{'pirate_sash',1,1},{'lead_shot',5,12,.5},{'heal_potion',1,2,.5}},gear=.7,carries={'boarding_axe','cutlass'},xp=62})
  mob('pirate_lookout','Lookout',40,5,10,2,3.7,.9,1.4,10,18,'foe',{folk=true,drops={{'pirate_sash',1,1,.1},{'bandage',1,2,.4}},gear=.06,xp=13})
  mob('orla_marr','Red Orla Marr',1140,63,108,11,4,1,1.75,12,340,'foe',{folk=true,drops={{'pearl',1,2},{'ruby',1,1}},gear=1,gifts=2,xp=520,phases={.66,.3,sound='captain_laugh'},boss={days=100000,title='Captain of the Black Gull'},carries={'hand_cannon','cutlass'}})
  -- A cook who hides his bones is still a foe: a guard of a chest, long dead.
  mob('dead_mate','The Dead Mate',190,13,23,6,2.8,1.2,1.7,7,0,'foe',{dead=true,drops={{'bonedust',3,6}},xp=70})

  -- One clear rule for each of them. A deckhand runs in a line. A gunner shows the line of the shot. The bosun pulls the hero to the hook.
  local function bang(m,t,row) puff(P.G,m,m.fx,m.fy) P.G.sound('captain_shot',m,1,nil,18) end
  C.pirate_deckhand.deeds={{id='rush',act='heavy',form='line',r=3.6,half=.42,charge=12,time=.92,rest=.6,wait=6.5,near=1.4,far=3.6,dmg=2.3,push=.6,words={'Have at you!','For the Gull!','Mine now!'}},
    {id='round',act='sweep',form='cone',r=2.1,half=1.1,time=.95,rest=.5,wait=7,far=2,cut=1,shape=false,dmg=1.6}}
  C.pirate_gunner.deeds={{id='shot',act='throw',form='line',r=9,half=.32,time=1.5,rest=1.1,wait=5,near=1.7,far=9,dmg=2.9,push=1.3,shape=false,streak='shot_ball',life=.5,sound='captain_cock',land=bang},
    {id='butt',act='heavy',form='cone',r=1.9,half=.6,time=.85,rest=.7,wait=5,far=1.8,shape=false,dmg=1.4,push=1.4}}
  C.pirate_bosun.deeds={{id='hook',act='throw',form='line',r=6.5,half=.45,time=1.25,rest=.8,wait=7,near=2.2,far=6.5,dmg=.7,hit={pull=5,slow=1,push=0},shape=false,streak='shot_hook',life=.6,sound='captain_chain',start=function(m) m.poseAt=m.poseAt-HOOK end,words={'Come here!','Reel in!'}},
    {id='ring',act='sweep',form='circle',r=2.7,time=1.1,rest=.9,wait=6,far=2.8,cut=2,shape=false,dmg=1.8,push=1.2,sound='captain_chain'},
    {id='whistle',act='whistle',call='pirate_deckhand',n=2,away=7,most=2,below=.6,time=.8,rest=.5,wait=40,sound='captain_whistle'}}
  C.pirate_lookout.deeds={{id='rush',act='heavy',form='line',r=3.2,half=.38,charge=12,time=.85,rest=.7,wait=7,near=1.3,far=3.2,dmg=2.2,push=.4}}
  C.dead_mate.deeds={{id='grip',act='raise',form='circle',from='target',r=1.4,kind='water',time=1,rest=.6,wait=8,near=1.2,far=6,dmg=1,hit={root=1,push=0},words='Mine. Still mine.'},
    {id='cleave',act='sweep',form='cone',r=2.4,half=1,time=1,rest=.7,wait=5,far=2.3,cut=2,shape=false,dmg=1.9,push=.6}}
  C.orla_marr.deeds={
    {id='swing',act='leap',opens=2,form='circle',from='target',track=true,r=1.7,leap=64,time=1.35,rest=.9,wait=9,near=1.8,far=9,dmg=2.1,push=1.3,throw=true,sound='captain_rope',can=function(m) return P.ropes(m) end,start=function(m) m.rope=1.35 m.extra=m.ship and 1 or nil end},
    {id='shot',act='throw',form='line',r=9,half=.34,time=1.35,rest=.7,wait=6,near=2,far=9,dmg=2.2,push=1,shape=false,streak='shot_ball',life=.5,sound='captain_cock',land=bang},
    {id='fan',act='sweep',form='cone',r=2.5,half=1.2,time=1.05,rest=.55,wait=5,far=2.4,cut=2,shape=false,dmg=1.7,push=.7},
    {id='rush',act='heavy',opens=3,form='line',r=4.4,half=.45,charge=14,time=.9,rest=.6,wait=7,near=1.8,far=4.4,dmg=1.9,push=.8,words={'Dance with me!','Too slow!','Mind the rail!'}}}
  C.orla_marr.harm=function(m,amount,source,o) return P.yield(m,amount,source,o) end
  C.orla_marr.update=function(m,dt) return P.captain(m,dt) end
  for id,pitch in pairs{pirate_deckhand=1.04,pirate_gunner=.92,pirate_bosun=.72,pirate_lookout=1.16,dead_mate=.8} do C[id].voice='man' C[id].pitch=pitch end
  C.orla_marr.voice,C.orla_marr.pitch='woman',.92
  C.dead_mate.voice=C.skeleton and C.skeleton.voice or 'man'

  -- Who sells what.
  local function more(role,...) local s=X.shops[role] s.more=s.more or {} for _,id in ipairs{...} do s.more[#s.more+1]=id end end
  more('smith','cutlass','boarding_axe','lead_shot') more('goods','lead_shot') more('boat','pirate_sash')
  X.shops.captain={sell={'cutlass','boarding_axe','hand_cannon','lead_shot','tricorn','pirate_sash','lockpick','boat'},buy={'weapon','armor','tool','good','jewel','map','ammo','herb','use'},teach={'blades','stealth'}}
  X.shops.salt={sell={'tricorn','fish_stew','rod'},buy={'good','armor','tool','use'},teach={'fishing'}}

  -- Talk.
  local talk=X.talk
  talk.salt={'I sailed with the Black Gull for nine years. Then I lost a leg and found a brain.','A parrot repeats a secret only when you feed it.','Her captain cannot stand a wet deck, or a dry joke.','A red sash and a tricorn. That is all a deckhand looks at.','When a black sail stands before the pier, ring the bell and run.'}
  talk.pirate={'New, are you? The captain counts heads at noon.','Keep your hands off the powder. The whole store goes at one spark.','We share the gold in equal parts. She counts the parts.','The one in the cage reads the stars. She does not read them for us.','Sing or stir the pot. Nobody sits here for free.','The bosun sleeps with one eye open. The other one is glass.','Do not look the captain in the eye. She knows each hat on this beach.'}
  talk.pirate_free={'No captain, no orders. I slept until noon.','Some of us go home. Some of us forgot where that is.','You fight well. Pour yourself a cup.','I will miss the songs more than the gold.'}
  talk.gull={'The Gull turns faster with a dry sail.','Pay on time, and a crew stays.','I like this deck. It creaks in the right places.','Land ahead means a warm bed and a cold beer.'}
  talk.navigator={'I know each star over this sea, and two of them know me.','The wind comes from the west at dawn. Be ready before it.','Thank you for the open cage. I count bars in my sleep.','Give me a chart, and I tell you which coast it shows.'}
  talk.orla={'I had a crew, a ship and a flag. You left me a chair. It is a good chair.','You fight like a storm with bad manners. I like it.','I can sell you a hat, a blade or a secret.','They sing about me in three towns. In two of them, I am taller.','Look after my Gull. She pulls to the left when she is sad.'}
  local function say(role,...) if talk[role] then for _,t in ipairs{...} do talk[role][#talk[role]+1]=t end end end
  say('folk','The bell at the pier of Gullhaven has a crack. It rang too often this year.','A pirate took my best goose. He paid for it. I do not know what to think.')
  say('guard','A black sail before the pier means one thing. Ring the bell, and we run.','Their gunners stand still before they shoot. Step aside then.')
  say('sailor','Red Orla Marr has the fastest hull south of the Vale.','There is smoke at the north of Pearl Cay, and no village.')
  say('adventurer','A bosun pulls you in with a hook. Roll before the chain is straight.')
  for _,t in ipairs{'Pirates land at Gullhaven. The bell at the pier calls the guards.','An old sailor in the inn of Gullhaven knows where the Black Gull sleeps.','A tricorn and a red sash fool a deckhand. They do not fool a captain.','Three islets lie in the sea east and south of Gullhaven. Wrecks lie there, and more.','Pirates bury their gold at the coast, and they draw a riddle beside the cross.'} do X.rumours[#X.rumours+1]=t end

  -- The Book of Deeds has a page for the sea.
  X.book=X.book or {}
  local function flag(k) return function(h) return h.flags and h.flags[k] end end
  local function met(id) return function(h) return h.flags and h.flags['captain_met_'..id] end end
  X.book[#X.book+1]={id='captain',name='Pirates',rows={
    {id='pirate_deckhand',name='Deckhand',look='pirate_deckhand',text='Runs at you in a line. Step aside, and strike the back.',have=met('pirate_deckhand')},
    {id='pirate_gunner',name='Pirate Gunner',look='pirate_gunner',text='Stands still before each shot. The line shows where the ball goes.',have=met('pirate_gunner')},
    {id='pirate_bosun',name='Pirate Bosun',look='pirate_bosun',text='Pulls you in with a hook, and then swings the chain around him.',have=met('pirate_bosun')},
    {id='orla_marr',name='Red Orla Marr',look='orla_marr',text='The captain of the Black Gull. She fights from the ropes.',have=flag('captain_won')},
    {id='raid',name='The Bell of Gullhaven',icon='i_gullflag',text='You stopped a raid at the pier.',have=flag('captain_stopped')},
    {id='gullbite',name='Gullbite',icon='i_gullbite_big',text='A cutlass with the beak of a gull.',have=function(h) return h.named and h.named.gullbite end},
    {id='charts',name='Eight Shares',icon='i_pirate_chart',text='The dig places of the pirates.',have=function(h) local n=0 for k=1,8 do if h.flags and h.flags['captain_share_'..k] then n=n+1 end end return n==8 end},
  }}
end

function P.voices(specs,families)
  local v={
    -- A lock clicks. Then a short, hard crack with a low push.
    cock={rate=16000,len=.2,loud=.55,{'body',hz=1450,modes='plate',fall=.013,hard=.0002,hits={0,1,.03,.6,.1,1},loose=.05},{'body',hz=430,modes='wood',fall=.012,hard=.0006,hits={0,.6,.1,1},vol=.6}},
    shot={rate=11025,len=.8,loud=1.1,{'air',pass='low',hz={0,3900,.08,1900,.3,700,1,240},wide=1.1,env={0,0,.02,1,.15,.45,.5,.18,1,0}},{'knock',len=.3,hz={70,84},count=1,fall=.06,bend=.5,snap=.8,vol=.24}},
    chain={rate=11025,len=.6,loud=.62,{'knock',hz={1300,3100},over='clink',rate={0,40,.5,70,1,24},fall=.022,env={0,.5,.4,1,1,.2},loose=.9},{'air',hz={0,700,.5,1700,1,800},wide=.5,env={0,0,.5,1,1,0},vol=.4}},
    whistle={rate=11025,len=.72,loud=.56,{'throat',tones={1,.14,.04,0},hz={0,1420,.2,2150,.62,2120,1,1380},breath=.16,shake={24,{0,0,.25,.012,.7,.012,1,0}},env={0,0,.06,1,.8,.8,1,0}},{'air',hz=2100,wide=.4,env={0,0,.1,1,.8,.7,1,0},vol=.2}},
    rope={rate=11025,len=.55,loud=.5,{'throat',hz={0,34,.5,76,1,48},mouth={0,'o',1,'e'},long=.75,rough=.6,breath=.6,env={0,0,.3,1,1,0},vol=.6},{'air',hz={0,600,.5,1500,1,700},wide=.7,env={0,0,.4,1,1,0}}},
    bell={rate=8000,len=1.05,level=1.15,{'knock',count=1,hz={658,658},over={1,.34,2,.2,3,.12,4.2,.08,.5,.12},fall=.34,snap=.2,loose=0}},
    dice={rate=11025,len=.5,loud=.5,{'body',hz=1050,modes='wood',fall=.01,hard=.0004,hits={0,1,.05,.7,.09,.9,.17,.6,.24,.5,.33,.35,.37,.25},loose=.12},{'body',hz=1330,modes='wood',fall=.009,hard=.0004,hits={.02,.9,.11,.7,.15,.5,.28,.4},loose=.12,vol=.7}},
    fuse={rate=11025,len=.6,loud=.5,{'air',hz={0,4300,1,3600},wide=.9,grit={260,.9},env={0,0,.15,1,.8,.8,1,0}},{'air',hz=1500,wide=1,grit={50,.98},env={0,0,.2,1,1,0},vol=.4}},
    blast={rate=8000,len=1.15,level=1.25,{'air',hz={0,1500,.08,700,.5,260,1,150},wide=2.4,env={0,1,.05,.9,.3,.5,1,0}},{'air',vol=.35,at=.36,len=.6,hz={0,1300,1,700},wide=1.2,flutter={{0,22,1,9},{0,.9,1,.9}},env={0,0,.1,1,1,0}},{'throat',vol=.7,len=.8,hz={0,92,.4,46,1,34},mouth={0,'u',1,'u'},rough=.4,bright=.3,env={0,1,.3,.7,1,0}}},
    parrot={rate=11025,len=.62,loud=.56,{'throat',len=.24,hz={0,620,.4,1150,1,560},mouth={0,'e',.5,'a',1,'e'},long=.42,rough=.35,bright=.9,breath=.3,env={0,0,.12,1,.7,.8,1,0}},{'throat',at=.3,len=.3,hz={0,700,.3,1300,1,480},mouth={0,'i',.4,'a',1,'o'},long=.42,rough=.4,bright=.9,breath=.3,env={0,0,.1,1,.7,.7,1,0}}},
    oar={rate=11025,len=.7,loud=.46,{'body',hz=260,modes='wood',fall=.026,hard=.001,vol=.5},{'air',at=.12,len=.55,hz={0,600,.3,1500,1,700},wide=1,env={0,0,.2,1,.5,.5,1,0}},{'knock',at=.25,len=.4,hz={380,1100},rate={0,30,1,8},fall=.018,bend=1.5,vol=.4}},
    cage={rate=11025,len=.85,loud=.62,{'body',hz=620,modes='plate',fall=.04,hard=.0003,hits={0,1,.06,.5,.62,.9},loose=.06},{'throat',at=.12,len=.48,hz={0,62,.5,118,1,80},mouth={0,'e',.6,'i',1,'e'},long=.8,rough=.45,bright=.95,env={0,0,.15,.7,.7,1,1,0},vol=.5}},
  }
  if families then
    families.captain=v
    -- Red Orla laughs when a new part of her fight begins: five short notes that fall, and one breath.
    v.laugh={rate=8000,len=.92,tail=.1,far=30,{'throat',hz={0,392,.09,430,.18,404,.27,438,.36,392,.45,410,.54,360,.63,372,.75,300,1,236},mouth={0,'h',.06,'a',.17,'h',.23,'a',.34,'h',.4,'a',.52,'h',.58,'a',.72,'e',1,'h'},long=.86,open=.6,bright=.9,rough=.1,breath=.22,drive=1.4,
      env={0,0,.03,1,.13,.15,.2,1,.31,.15,.37,.95,.48,.12,.55,.85,.66,.1,.74,.6,1,0}},{'air',vol=.22,at=.8,len=.24,hz={0,1500,1,800},wide=1.3,env={0,0,.3,1,1,0}}}
    -- One long sung note. The song at the fire plays it at the pitch of each step.
    v.song={rate=11025,len=.62,{'throat',hz={0,214,.08,220,1,219},mouth={0,'h',.12,'o',.6,'a',1,'o'},long=1,rough=.08,breath=.1,open=.55,bright=.7,shake={5,{0,0,.4,.012,1,.02}},env={0,0,.1,1,.7,.75,1,0}}}
  else for name,layers in pairs(v) do specs['captain_'..name]=layers end end
end

-- Rules ------------------------------------------------------------------------------
-- The modules of the game come here with P.game. A module that is loaded offline has none of them.
local G,S,World,X,D,PL
local good,warn,bad='aade78','ffda48','ff6a7a'
local DAYS                                 -- The seconds of play in one day of the realm.
local function flags() local h=G.hero h.flags=h.flags or {} return h.flags end
local function far2(x,y) local h=G.hero return (h.x-x)^2+(h.y-y)^2 end
local function find(id) local l=G.mobs for i=1,#l do if l[i].mob==id and not l[i].dead then return l[i] end end end
local function known(id) flags()['captain_met_'..id]=true end
-- Take a creature or a person out of the realm without a fight.
local function leave(m)
  if m.ship then S.leave(m) end
  if m.crew then local l=m.crew.crew for i=#l,1,-1 do if l[i]==m then table.remove(l,i) end end m.crew=nil end
  m.dead=true
  G.drop(m)
end
-- Walk to a place. Return true there.
local function go(m,x,y,dt,speed,r)
  local dx,dy=x-m.x,y-m.y
  if dx*dx+dy*dy<(r or .4)^2 then return true end
  m.wx,m.ai=nil,2
  speed=speed or m.def.speed*.55
  -- Somebody who does not get on walks around the thing in the way, first on one side and then on the other.
  m.goT=(m.goT or 0)-dt
  if m.goT<=0 then
    local a,b=m.x-(m.goX or 1e9),m.y-(m.goY or 0)
    m.detour=a*a+b*b<(speed*.2)^2 and (m.detour and -m.detour or 1) or nil
    m.goT,m.goX,m.goY=m.detour and .9 or .6,m.x,m.y
  end
  if m.detour then dx,dy=dx*.2-dy*m.detour,dy*.2+dx*m.detour end
  G.walk(m,dx,dy,speed,dt)
end
-- Change what a person holds: crate, sack, keg, mug, empty, or nil for the own weapon.
local loads=setmetatable({},{__mode='k'})
local function carry(m,what)
  if m.ownLook and m.load then m.look,m.ownLook,m.load=m.ownLook,nil,nil end
  local l=m.look
  if not what or type(l)~='table' or not (l.model=='human' or l.model=='pirate') then m.load=what return end
  local set=loads[l]
  if not set then set={} loads[l]=set end
  if not set[what] then
    local o={}
    for k,v in pairs(l.o) do o[k]=v end
    o.weapon,o.shield,o.pistol,o.ladle,o.haul=nil,nil,nil,nil,what
    set[what]=require('models').look(l.model,o)
  end
  m.ownLook,m.look,m.load=l,set[what],what
end

-- Disguise -------------------------------------------------------------------------------
-- A tricorn and a red sash make a pirate of the hero, until a blow or until the captain looks closely.
local sashes={pirate_sash=true,sash=true,waistsash=true}
-- The pirates see the form and the colour. A helm with the look of a tricorn fools them, and a blue sash does not.
local function seen(it) return it and (it.guise or it.id) end
local function red(it) local d=it.dye and X.dyes[it.dye] return not d or d.family=='madder' or d.family=='scarlet' end
local guise={blown=0,look=0}
P.guise=guise
function P.dressed(h)
  local g=h.gear
  if seen(g.head)~='tricorn' then return false end
  for _,it in pairs(g) do if sashes[seen(it)] and red(it) then return true end end
  return false
end
-- The pirates believe the hero now.
function P.masked()
  local h=G.hero
  return guise.blown<=G.time and not h.shade and not h.mount and P.dressed(h)
end
local function unmask(line,m)
  if guise.blown>G.time then return end
  local was=P.masked()
  guise.blown,guise.look=G.time+150,0
  if m and line then G.speak(m,line) end
  if was then G.say('The pirates know who you are.',bad) G.sound('captain_whistle',m or G.hero) end
  P.alarm()
end
P.unmask=unmask

-- The minds of the pirates ------------------------------------------------------------------
-- A pirate with a job does it and leaves the usual mind of a creature alone. m.awake gives the fight back to that mind.
local jobs={}
local function sees(m)
  local h=G.hero
  if h.shade or m.side~='foe' then return false end
  local r=m.def.sight*(h.sneak and .45 or 1)*(G.night() and .7 or 1)+(m.perch and 2 or 0)
  return (h.x-m.x)^2+(h.y-m.y)^2<r*r and World.sight(m.x,m.y,h.x,h.y)
end
local function rouse(m) if not m.awake then m.awake,m.calmT,m.hold,m.met=true,0,nil,true carry(m) if m.perch then m.whistleT=G.time+.7 end end m.target,m.alert=G.hero,8 end
-- Everybody in the cove hears the alarm.
function P.alarm(x,y,r)
  local c=P.camp
  if not c or flags().captain_won then return end
  for i=1,#c.mobs do local m=c.mobs[i] if m.side=='foe' and not m.dead and (not x or (m.x-x)^2+(m.y-y)^2<r*r) then rouse(m) end end
  c.alarmT=G.time
end
function P.mind(m,dt)
  local f=jobs[m.job]
  if f then return f(m,dt) end
  return false
end
local gawks={'look','whistle','scratch'}
local cries={'Water! Bring water!','Who smoked at the store?','The captain will skin somebody.','That was my hammock.','Nobody say a word to her.'}
-- A place in the camp: by the fire, at the dice, at the gate or on the tower.
function jobs.post(m,dt)
  local q=m.post
  if m.side~='calm' and not m.awake and (m.tagged or sees(m)) then
    rouse(m) G.voice(m,'call')
    if not q.tower then P.alarm(m.x,m.y,6) end
  end
  if m.awake then
    if m.perch then
      -- The lookout whistles for the camp first. Then he slides down the ladder.
      m.target,m.wind=nil,nil
      G.face(m,G.hero.x,G.hero.y)
      if m.whistleT and m.whistleT<G.time then m.whistleT=nil G.act(m,'whistle',.8) G.speak(m,'Alarm! To the gate!') G.sound('captain_whistle',m,1,nil,24) P.alarm() m.downT=G.time+2.6 end
      if not m.downT and not m.whistleT then m.downT=G.time+.8 end
      if m.downT and m.downT<G.time then
        m.air=max(0,m.air-70*dt)
        m.x,m.y=min(473.4,m.x+2*dt),min(455.45,m.y+2*dt)
        if m.air<=0 then m.perch,m.air,m.depth2,m.shadow,m.downT=nil,nil,nil,2,nil m.x,m.y=G.place(473.5,455.5,m.r) m.z=World.z(m.x,m.y) end
      end
      return true
    end
    -- A camp that lost the hero goes back to its songs.
    if far2(m.x,m.y)>400 or m.side=='calm' or G.hero.shade then m.calmT=m.calmT+dt if m.calmT>5 or m.side=='calm' then m.awake,m.target,m.tagged,m.alert=nil,nil,nil,nil end else m.calmT=0 end
    return false
  end
  m.target,m.wind=nil,nil
  if m.perch then
    -- The eyes of the lookout go slowly around.
    local a=G.time*.35+sin(G.time*.8)*.7
    m.fx,m.fy=cos(a),sin(a)
    return true
  end
  -- After a blast in the camp, everybody runs to the smoke. The gate and the pier have no guard then.
  local fired=P.camp and P.camp.fired
  if fired and fired>G.time then
    m.hold=nil carry(m)
    local a=(m.cove or 1)*2.4
    if go(m,cove.powder[1]-1.6+cos(a)*1.6,cove.powder[2]+1+sin(a)*2.6,dt,m.def.speed*.85,.5) then G.face(m,cove.powder[1]+1,cove.powder[2]+1) end
    m.idleT=(m.idleT or 1+rnd()*3)-dt
    if m.idleT<0 then
      m.idleT=3+rnd()*6 G.act(m,pick(gawks),1.2)
      -- One of them speaks at a time, and nobody repeats the line of another.
      local c=P.camp
      if (c.cryT or 0)<G.time then c.cryT,c.cry=G.time+3.4,(c.cry or 0)%#cries+1 G.speak(m,cries[c.cry]) end
    end
    return true
  end
  if q.haul then return jobs.stow(m,dt) end
  if q.round then
    local w=q.round[m.leg or 1]
    if (m.waitT or 0)>0 then m.waitT=m.waitT-dt return true end
    if go(m,w[1],w[2],dt,1.1) then m.leg=(m.leg or 1)%#q.round+1 m.waitT=1.5+rnd()*2.5 if rnd()<.4 then G.act(m,pick{'look','scratch','shift'},1.6) end end
    return true
  end
  if (m.x-q[2])^2+(m.y-q[3])^2>.05 then m.hold=nil if go(m,q[2],q[3],dt,nil,.18) then m.x,m.y=q[2],q[3] end return true end
  m.hold=q.hold
  -- Nobody drinks or plays dice with a drawn blade.
  local holds=q.song and 'mug' or q.dice and 'empty' or nil
  -- A new look takes a part of a millisecond, so the camp makes one at a time.
  local c=P.camp
  if m.load~=holds and c and (c.laid or 0)<=G.time then c.laid=G.time+.04 carry(m,holds) end
  if q.at then G.face(m,q.at[1],q.at[2]) end
  m.idleT=(m.idleT or rnd()*9)-dt
  if m.idleT<=0 then
    m.idleT=5+rnd()*8
    if not q.hold then G.act(m,pick{'look','scratch','shift','fold'},1.8) elseif q.song and rnd()<.5 then G.act(m,'drink',1.6) elseif q.dice then
      if rnd()<.35 then G.act(m,'cheer',1.2) else G.act(m,'throw',1.3) G.sound('captain_dice',m,.6) end
    end
  end
  return true
end
-- Two deckhands carry the goods of the camp to the ship, one crate after the other.
function jobs.stow(m,dt)
  if (m.waitT or 0)>0 then m.waitT=m.waitT-dt m.hold=m.waitT>0 and m.kneels and 'kneel' or nil return true end
  local way=m.post.haul
  local w=way[m.leg or 1]
  if go(m,w[1],w[2],dt,m.load and 1.35 or 1.9) then
    local n=m.leg or 1
    if n==1 then if m.kneels then m.kneels=nil carry(m,pick{'crate','keg','sack'}) m.leg=2 else m.kneels,m.waitT=true,.9 end
    elseif n==#way then if m.kneels then m.kneels,m.back=nil,true carry(m) m.leg=n-1 else m.kneels,m.waitT=true,.8 G.sound('ship_plank',m,.5) end
    else m.leg=n+(m.back and -1 or 1) if m.leg==1 then m.back=nil end end
  end
  return true
end

-- The cove -----------------------------------------------------------------------------------
-- The posts of the camp: the creature, its place, and what it does there. A bit of captain_dead remembers each one that fell.
local fire={474.5,447.5}
cove.posts={
  {'pirate_deckhand',472.55,446.9,hold='sit',at=fire,song=true},{'pirate_deckhand',473.3,449.15,hold='sit',at=fire,song=true},{'pirate_deckhand',476.3,448.4,hold='sit',at=fire,song=true},
  {'pirate_gunner',475.7,445.7,hold='sit',at=fire,song=true},
  {'pirate_deckhand',469.35,451.3,hold='sit',at={470.5,450.5},dice=true},{'pirate_deckhand',471.7,450.9,hold='sit',at={470.5,450.5},dice=true},
  {'pirate_deckhand',473.2,458.4,at={473.6,470},gate=true},{'pirate_gunner',476.5,458.4,at={476.4,470},gate=true},
  {'pirate_lookout',472,454,tower=true},
  {'pirate_bosun',479.4,446.4,round={{479.4,446.4},{480.6,449.6},{475,452.6},{470.4,447.6},{474.6,443.4}}},
  {'pirate_deckhand',478.4,443.4,haul={{478,442.6},{475.2,441.4},{474.9,433.2}}},{'pirate_deckhand',476.4,443.1,haul={{476.8,442.8},{474.8,441.2},{474.6,435.4}}},
}
cove.REST=2                 -- The days until new hands come to an empty camp.
local function bit(i) return 2^(i-1) end
local function has(n,i) return floor((n or 0)/bit(i))%2==1 end
-- A row of pictures. Each strip of a large picture has the depth of its own tile, so that a person can stand before one part and behind another.
local function strips(l,art,x0,y0,w,h,big)
  for n=1,w+h-1 do
    local x,y=n<=w and x0+n-1 or x0+w-1,n<=w and y0+h-1 or y0+h-1-(n-w)
    l[#l+1]={x=x0+w/2,y=y0+h/2,art=art..'_'..n,depth2=x+y+.99,big=big}
  end
end
local function single(l,art,x,y,depth,o) local e={x=x,y=y,art=art,depth2=depth or x+y} if o then for k,v in pairs(o) do e[k]=v end end l[#l+1]=e return e end
local pictures                  -- The pictures of all places of this pack. Each one is a part of the scene, without a new table in each frame.
local function hung()
  local l={}
  pictures=l
  for _,p in ipairs(cove.props) do
    if p[1]=='powder_store' then
      local n=#l+1
      strips(l,p[1],p[2],p[3],p[4],p[5],true)
      for i=n,#l do l[i].when='store' end
      single(l,'powder_ruin',p[2]+1,p[3]+1,p[2]+p[3]+.5,{when='ruin'})
    elseif p[1]=='loot' then local n=#l+1 strips(l,p[1],p[2],p[3],p[4],p[5]) for i=n,#l do l[i].when='loot' end
    else strips(l,p[1],p[2],p[3],p[4],p[5],p[1]~='tower') end
  end
  local t=cove.tower
  single(l,'tower_rail',t[1]+1,t[2]+1,t[1]+t[2]+2.1)
  local c=cove.cage
  single(l,'cage_back',c[1]+.5,c[2]+.5,c[1]+c[2]+.1) single(l,'cage_front',c[1]+.5,c[2]+.5,c[1]+c[2]+1.2,{when='shut'}) single(l,'cage_open',c[1]+.5,c[2]+.5,c[1]+c[2]+1.2,{when='open'})
  single(l,'dicebarrel',cove.dice[1]+.5,cove.dice[2]+.5,cove.dice[1]+cove.dice[2]+1)
  single(l,'gullflag',cove.flag[1]+.5,cove.flag[2]+.5) single(l,'gullflag',472.6,438.4)
  for _,q in ipairs{{cove.flag[1]+.5,cove.flag[2]+.5},{472.6,438.4}} do single(l,'gullflag',q[1],q[2],q[1]+q[2]+.01,{wave=true,frames={}}) end
  for i=1,#l do local e=l[i] if e.wave then for k=0,5 do e.frames[k]=e.art..'_'..k end end end
  for _,b in ipairs{{470.4,437.2,3},{481.2,437.6,1}} do single(l,'longboat_'..b[3],b[1],b[2],nil,{shadow=3}) single(l,'longboat_'..b[3]..'_side',b[1],b[2],b[1]+b[2]+.6) end
  single(l,'bell',town.bell[1]+.5,town.bell[2]+.5,town.bell[1]+town.bell[2]+1) single(l,'bell',town.bell[1]+.5,town.bell[2]+.5,town.bell[1]+town.bell[2]+1.01,{bell=true})
  local w=islets.keelbreak.wreck
  strips(l,'wreck',w[1],w[2],4,2)
  single(l,'deadcrew_2',islets.saltbone.chest[1]+1.5,islets.saltbone.chest[2]+.9,nil,{when='mate'})
  single(l,'deadcrew_1',islets.candle.x+4.4,islets.candle.y-2.6) single(l,'deadcrew_3',463.4,394.4)
  for i,b in ipairs(P.bottles) do single(l,'bottle',b[1],b[2],nil,{bottle=i}) end
end
-- What stands there now.
local shows={
  store=function(f) return not f.captain_blast end,ruin=function(f) return f.captain_blast end,
  shut=function(f) return not f.captain_free end,open=function(f) return f.captain_free end,
  loot=function(f) return not f.captain_loot end,
  mate=function(f) return not f.captain_mate and not find('dead_mate') end,
}
local moon={255,196,120,64,fire=true}
local function scene(sc,draw)
  local R=package.loaded.render
  if not R then return end
  if not pictures then hung() end
  local h=G.hero
  if h.y>=D.LAND then return end
  local ids,f,t=R.sprites,flags(),G.time
  local hx,hy=(h.x-h.y)*16,(h.x+h.y)*8-h.z
  for i=1,#pictures do
    local e=pictures[i]
    if abs(e.x-h.x)+abs(e.y-h.y)<56 and (not e.when or shows[e.when](f)) and not (e.bottle and f['captain_bottle_'..e.bottle]) then
      e.z=World.z(e.x,e.y)
      if draw.visible(e) then
        if e.wave then e.sprite=ids[e.frames[floor(t*8)%6]]
        elseif e.bell then local n=P.bellT>t and floor(t*4)%4 or 0 e.sprite=ids[n==1 and 'bell_1' or n==3 and 'bell_2' or 'bell_0']
        else e.sprite=ids[e.art] end
        -- A hull does not hide the hero.
        if e.big then
          local x,y=(e.x-e.y)*16,(e.x+e.y)*8-e.z
          e.alpha=h.x+h.y<e.depth2 and abs(hx-x)<44 and hy<y+6 and hy>y-46 and 120 or nil
        end
        draw.push(e)
      end
    end
  end
  -- The lanterns of the huts and of the tower.
  if (sc.lampPower or 0)>.05 and abs(h.x-cove.x)+abs(h.y-cove.y)<40 then
    for i=1,4 do
      local p=cove.props[i]
      local x,y=p[2]+(i<4 and 3.2 or 1),p[3]+(i<4 and 1.5 or 1.9)
      draw.lamp(x,y,World.z(p[2]+1,p[3]+1)+(i<4 and 16 or 44),moon)
    end
  end
  P.paint(sc,draw,ids)
end

-- The Black Gull at her pier. She belongs to the cove until the hero wins her, and she does not go into a save before that.
local function gull()
  for i=1,#S.list do local s=S.list[i] if s.style=='gull' and not s.sunk then return s end end
end
P.gull=gull
local function forget(s)
  for i=#s.crew,1,-1 do local m=s.crew[i] m.crew=nil leave(m) end
  for i=#s.deck,1,-1 do local e=s.deck[i] if e.def and not e.pet then leave(e) end end
  for i=#S.list,1,-1 do if S.list[i]==s then table.remove(S.list,i) end end
end
P.forget=forget
local function berth()
  local b=cove.berth
  local s=S.new('pirate',b[1],b[2],{a=-pi/2,name='Black Gull',style='gull',plan='hold',truce=1e9,max=420,crew={'orla_marr','pirate_gunner','pirate_deckhand','pirate_deckhand'}})
  if not s then return end
  s.truce,s.camp=1e9,true
  S.moor(s)
  if s.moored then s.moored.t=s.moored.time end
  for _,m in ipairs(s.crew) do m.job='deck' if m.mob=='orla_marr' then P.orla=m m.job='captain' end end
  return s
end
-- No serpent stays near a pier with cannons.
local function shy(x,y)
  for i=#G.mobs,1,-1 do local m=G.mobs[i] if m.mob=='sea_serpent' and not m.pet and not m.tagged and (m.x-x)^2+(m.y-y)^2<22*22 then leave(m) table.remove(G.mobs,i) end end
end
-- A sunk Black Gull is not lost. Her people swim ashore. The pirates raise their ship, and the shipwright of Gullhaven raises the one of the hero.
P.RAISE=600
local mates
local function lost(s)
  if s.style~='gull' then return end
  local f=flags()
  if s.mine then
    f.captain_sunk,f.captain_sunk_name,f.captain_sunk_sail,f.captain_sunk_max,f.captain_sunk_crew=true,s.name,s.sail,s.max,0
    for b in pairs(mates(s)) do f.captain_sunk_crew=f.captain_sunk_crew+b end
  elseif s.camp then f.captain_raised=G.hero.play+cove.REST*DAYS end
end
local function swim(s)
  s.swum=true
  local n
  for i=#s.crew,1,-1 do
    local m=s.crew[i]
    if not m.dead and (m.npc or m==P.orla) then
      n=m.npc and s.name or m.name
      G.burst(m.x,m.y,S.SEA+4,14,206,232,246,2.4,{up=70,life=.8}) G.sound('splash',m)
      if m.up then m.up,m.air,m.rope=nil,nil,nil end
      leave(m)
    end
  end
  if P.orla and P.orla.dead then P.orla=nil end
  if not n then return end
  if s.mine then G.say('The crew of the '..s.name..' swims ashore. The shipwright of Gullhaven can raise the ship.',warn)
  else G.say('Red Orla Marr dives into the sea. Her crew raises the ship in '..cove.REST..' days.',warn) end
end
-- Bring the sunk ship of the hero back to the sea. Return the ship.
function P.salvage()
  local f=flags()
  if not f.captain_sunk then return end
  local a=town.anchor
  local s=S.new('own',a[1],a[2],{style='gull',name=f.captain_sunk_name or 'Black Gull',sail=f.captain_sunk_sail,max=f.captain_sunk_max or 400,mine=true,reach=60})
  if not s then return end
  for n=1,3 do if has(f.captain_sunk_crew,n) then P.sign(s,n) end end
  f.captain_sunk,f.captain_sunk_name,f.captain_sunk_sail,f.captain_sunk_max,f.captain_sunk_crew=nil,nil,nil,nil,nil
  f.captain_paid=floor(G.hero.play/DAYS)
  return s
end
-- Call the camp when the hero comes near, and take it away when he is far.
local function camp(dt)
  local f=flags()
  local d=far2(cove.x,cove.y)
  local c=P.camp
  if G.hero.y>=D.LAND then d=1e9 end
  if not c then
    if d>36^2 then return end
    if f.captain_dead and f.captain_back and G.hero.play>f.captain_back and not f.captain_won then f.captain_dead,f.captain_back=nil,nil end
    c={mobs={},t=0}
    P.camp=c
    for i,q in ipairs(cove.posts) do
      if not has(f.captain_dead,i) and not (f.captain_won and not (q.song or q.dice)) then
        local m=G.spawn(q[1],q[2],q[3],{cove=i,post=q,job='post',side=f.captain_won and 'calm' or 'foe'})
        if q.tower then m.perch,m.air,m.depth2,m.shadow=true,53,q[2]+q[3]+1.05,nil end
        if f.captain_won then m.free=true end
        c.mobs[#c.mobs+1]=m
      end
    end
    if not f.captain_free then P.captive=G.person{role='captive',talk='navigator',name='Ysolde Vane',look='navigator',x=cove.cage[1]+.42,y=cove.cage[2]+.42,roam=0,title='a navigator'} P.captive.caged=true end
    if not f.captain_won and not gull() and (f.captain_raised or 0)<=G.hero.play then f.captain_raised=nil berth() end
    return
  end
  if c.mobs[1] and c.mobs[1].gone and not c.mobs[1].dead then d=1e9 end
  if d>40^2 then
    for _,m in ipairs(c.mobs) do if not m.dead and not m.gone then leave(m) end end
    if P.captive and P.captive.caged then leave(P.captive) P.captive=nil end
    local s=gull()
    if s and s.camp and not s.mine and G.hero.ship~=s then forget(s) P.orla=nil end
    P.camp=nil
    return
  end
  c.t=c.t-dt
  if c.t<=0 then
    c.t=.25
    shy(cove.berth[1],cove.berth[2])
    local side=(f.captain_won or P.masked()) and 'calm' or 'foe'
    for i=#c.mobs,1,-1 do
      local m=c.mobs[i]
      if m.dead then table.remove(c.mobs,i)
      elseif m.side~='ally' then
        if m.side=='calm' and side=='calm' and m.angry==G.hero then if f.captain_won then m.side='foe' rouse(m) else unmask('That is no friend!',m) end
        elseif not (f.captain_won and m.awake) then
          if m.side~=side then m.side=side m.angry,m.angryT=nil,nil if side=='calm' then m.awake,m.target=nil,nil end end
        end
      end
    end
    local s=gull()
    if s and s.camp then for i=1,#s.crew do local m=s.crew[i] if not m.yields then if m.side=='calm' and m.angry==G.hero then unmask('Strike the bell! We have a rat!',m) end m.side=side end end end
    if not c.seen and d<14^2 then 
      c.seen=true
      if not f.captain_seen then
        f.captain_seen=true
        P.banner={name='Marrow Cove',line='The hideout of the Black Gull',t=G.time} G.whereT=nil
        G.say('You see smoke, a watch tower and a black flag.',warn)
      end
    end
  end
  P.sing(dt)
end

-- A song at the fire. The first number of a step is a tone of the scale, and the second one its length in beats.
local songs={
  {beat=.3,{0,2,2,1,4,1,4,2,3,1,2,1,1,2,-1,2},{0,2,2,1,4,1,5,2,4,1,3,1,4,4},{5,2,5,1,4,1,3,2,3,1,2,1,1,2,3,2},{2,2,1,1,0,1,1,2,-1,2,0,4},
    text={'Oh, the sea took my hat and a crab took my shoe,','Haul away, lads, haul away home.','So I sailed for a year with a foot that was blue,','And the wind plays a tune on the bone.'}},
  {beat=.34,{4,1,4,1,5,1,4,1,2,2,0,2},{1,1,1,1,2,1,1,1,-1,4},{4,1,4,1,5,1,4,1,2,2,4,2},{3,1,2,1,1,1,-1,1,0,4},
    text={'Who stole the moon from the captain of tides?','Not I, said the cook with the light in his pot.','Then who made the silver that drips from your sides?','That is soup, and it is all we have got.'}},
}
local steps={[-1]=-2,[0]=0,2,3,5,7,8,10,12}
P.songs=songs
local chant={}
function P.sing(dt)
  local c=P.camp
  if flags().captain_quiet then return end
  local lead,n
  for i=1,#c.mobs do local m=c.mobs[i] if m.post.song and m.hold=='sit' and not m.awake then n=(n or 0)+1 lead=lead or m end end
  if not n or n<2 or far2(fire[1],fire[2])>17^2 then chant.song=nil return end
  if not chant.song then chant.song,chant.line,chant.at,chant.t=rnd(#songs),0,99,1.5 end
  chant.t=chant.t-dt
  if chant.t>0 then return end
  local q=songs[chant.song]
  local l=q[chant.line]
  if not l or chant.at>#l then
    chant.line,chant.at=chant.line+1,1
    if chant.line>4 then chant.song,chant.line,chant.at,chant.t=chant.song%#songs+1,0,99,7 for i=1,#c.mobs do local m=c.mobs[i] if m.post.song and not m.awake and rnd()<.6 then G.act(m,'cheer',1.2) end end return end
    l=q[chant.line]
    local who
    for i=1,#c.mobs do local m=c.mobs[i] if m.post.song and m.hold=='sit' and not m.awake then who=who or m if rnd()<.4 then who=m end end end
    G.speak(who or lead,q.text[chant.line])
  end
  local tone,long=l[chant.at],l[chant.at+1]
  chant.at=chant.at+2
  chant.t=long*q.beat
  local pitch=2^((steps[tone] or 0)/12)
  local k=0
  for i=1,#c.mobs do local m=c.mobs[i] if m.post.song and m.hold=='sit' and not m.awake then k=k+1 if k<=2 then G.sound('captain_song',m,k==1 and .5 or .3,pitch*(k==2 and .5 or 1)) end end end
end

-- A great blast: a ball of smoke that opens to all sides, with fire in it. The ships have the pictures of the smoke.
local function boom(x,y,z,n)
  S.awake=max(S.awake,G.time+5)
  for i=1,n do local a=i*TAU/n+rnd()*.4 local k=.35+rnd()*.5 S.puff(x+cos(a)*k,y+sin(a)*k,z+(i%3)*13,cos(a)*(.5+rnd()*.6),sin(a)*(.5+rnd()*.6),nil,1) end
  G.burst(x,y,z+8,46,255,196,92,6.5,{up=110,life=.9}) G.burst(x,y,z+16,34,255,112,40,4.6,{up=80,life=1.2}) G.burst(x,y,z+8,26,96,68,48,7.5,{up=130,life=1.3})
end
-- Dark smoke goes on for some seconds. It takes a puff that nobody needs any more.
local function soot(x,y,z)
  S.awake=max(S.awake,G.time+3)
  for i=1,#S.smoke do local q=S.smoke[i] if q.t>=1.9 then
    q.x,q.y,q.z,q.t,q.dx,q.dy,q.k=x+rnd()*1.2-.6,y+rnd()*1.2-.6,z+rnd()*6,.01,S.WX*.7,S.WY*.7,1+rnd()*.3
    q.flash,q.dark,q.ship,q.side=nil,true,nil,nil
    return
  end end
end

-- The powder store. A burning line of powder gives the hero six seconds. The blast opens the wall for good.
local fuse
function P.light()
  if fuse or flags().captain_blast then return end
  fuse={t=6,x=cove.powder[1]+1,y=cove.powder[2]+1}
  P.fuse=fuse
  G.say('The powder burns. Run.',bad) G.sound('captain_fuse',G.hero)
  G.mark('circle',fuse.x,fuse.y,{r=5.4,time=6,dmg=85,kind='fire',shape=false,hit={push=2.4,fire=3}})
end
-- Take the wall away at the hole. World.load puts all walls back, so a save with the flag does this again.
function P.breach()
  local q=cove.hole
  for y=q[2],q[3] do World.set(q[1],y,y%2==0 and 'rubble' or nil) end
  local p=cove.powder
  for y=0,1 do for x=0,1 do World.set(p[1]+x,p[2]+y,nil) end end
  World.set(484,442,nil) World.set(484,449,nil)
end
local function burn(dt)
  local c=P.camp
  if c and c.fired and c.fired>G.time then
    c.sootT=(c.sootT or 0)-dt
    if c.sootT<=0 then c.sootT=.16 local x,y=cove.powder[1]+1,cove.powder[2]+1 local z=World.z(x,y) soot(x,y,z+8) G.burst(x+rnd()*1.4-.7,y+rnd()*1.4-.7,z+4,2,255,150,60,1.2,{up=30,life=.5}) end
  end
  if not fuse then return end
  fuse.t=fuse.t-dt
  fuse.s=(fuse.s or 0)-dt
  if fuse.s<=0 then fuse.s=.07 local k=fuse.t/6 G.burst(fuse.x+1.6*k+.2,fuse.y+1.3+2*k,World.z(fuse.x,fuse.y)+3,3,255,190,80,1.4,{up=30,life=.35}) end
  fuse.h=(fuse.h or .5)-dt
  if fuse.h<=0 then fuse.h=.55 G.sound('captain_fuse',{x=fuse.x,y=fuse.y},.8) end
  if fuse.t>0 then return end
  local x,y=fuse.x,fuse.y
  fuse,P.fuse=nil,nil
  flags().captain_blast=true
  P.breach()
  G.shake=1
  local at={x=x,y=y}
  G.sound('captain_blast',at,1,nil,60)
  local z=World.z(x,y)
  boom(x,y,z+4,9)
  G.say('The powder store is gone, and a part of the wall with it.',warn)
  if P.camp then P.camp.fired=G.time+24 if P.masked() then G.say('Everybody runs to the smoke.',good) end end
  P.alarm()
end

-- The bell of Gullhaven ----------------------------------------------------------------------------
P.bellT=0
local function ring(time)
  P.bellT=max(P.bellT,G.time+time)
end
local function toll()
  if P.bellT<=G.time then P.tollT=nil return end
  if not P.tollT or P.tollT<G.time then P.tollT=G.time+.95 G.sound('captain_bell',{x=town.bell[1]+.5,y=town.bell[2]+.5},.9,nil,44) end
end

P.bottles={{440.6,470.5},{479.6,473.4},{489.4,366.6},{415.4,379.4},{62.5,424.5},{344.5,455.5}}

-- The raid ------------------------------------------------------------------------------------
-- A black sail comes, two boats land beside the pier, and the pirates carry goods away. It ends in one of these ways:
--   stopped   no crate reached the ship         lost      the goods lie in the cove until somebody brings them back
--   followed  the hero went along in disguise   missed    the hero was far away, and the town lost its goods
local raid
local doors={{393.6,412.2},{405.4,399.6},{405.5,386.4},{401.5,403.6}}
P.RAIDS=3                                  -- The days of the game between two raids.
function P.raiding() return raid end
local function harbour(r) return G.hero.y<D.LAND and far2(town.landing[1][1],town.landing[1][2])<r*r end
local function gulls() for i,t in ipairs(PL.towns) do if t.name=='Gullhaven' then return i end end end
local function launch(x,y,to,n)
  local b={x=x,y=y,fx=-1,fy=0,v=.5,tx=to[1],ty=to[2],hx=x,hy=y,land=to,crew={},goods=0,state='row',phase=rnd()}
  raid.boats[#raid.boats+1]=b
  for i=1,n do
    raid.n=raid.n+1
    -- The bosun leads the first boat. Each boat has one gunner at most, and the others carry.
    local id=raid.n==1 and 'pirate_bosun' or (i==n and n>2) and 'pirate_gunner' or 'pirate_deckhand'
    local m=G.spawn(id,to[1],to[2],{raider=raid,job='raid',seat=n>1 and -.66+1.32*(i-1)/(n-1) or 0,craft=b,state='ride',hauls=id=='pirate_deckhand',side=P.masked() and 'calm' or 'foe'})
    m.x,m.y,m.hold=x,y,'sit'
    m.hx,m.hy=to[1]-1,to[2]
    b.crew[i]=m
    raid.mobs[#raid.mobs+1]=m
  end
  return b
end
function P.raid(o)
  if raid then return false end
  o=o or {}
  raid={t=0,stage='sail',goods=0,lost=0,n=0,down=0,mobs={},boats={},crates=o.crates or 6}
  local a=town.anchor
  local s=S.new('pirate',a[1]+15,a[2]+9,{a=pi*1.1,name='Salt Wolf',truce=1e9,reach=14,crew={'pirate_deckhand','pirate_gunner','pirate_deckhand'}})
  raid.ship=s
  if s then
    s.raid=true
    s.home={x=a[1],y=a[2],r=1}
    S.course(s,'sail')
    s.leg,s.legT={a[1],a[2]},60
    for _,m in ipairs(s.crew) do m.job='deck' end
  end
  -- Without Red Orla, the last crew dares it less often.
  flags().captain_next=G.hero.play+(flags().captain_won and 8 or P.RAIDS)*DAYS+rnd(0,DAYS)
  G.say('A black sail stands before the pier of Gullhaven.',bad) G.sound('horn')
  return raid
end
-- The bell calls each guard of the town to the pier, and the others run from it.
function P.ring(mine)
  ring(7)
  if not raid then
    if mine then G.say('The bell rings over the harbour. No sail stands at sea.') end
    return
  end
  if raid.rung then return end
  raid.rung=G.time
  if mine then raid.mine=true G.hero.fame=G.hero.fame+4 G.say('The town hears you. The guards run to the pier.',good) else G.say('The harbour bell rings. Pirates!',bad) end
end
local flight={'Pirates!','Lock the doors!','Not my goose again!','To the hall!','Run!'}
-- What the people of the town say in a raid, in place of their idle talk.
P.alarms={
  guard={'Hold the pier!','Two boats! Stay together!','Aim at the ones who carry!','Do not let them back to the boats!'},
  folk={'Hide the silver!','They took my door!','Where are the guards?','I hear them on the planks.','Behind the hall, quick!'},
}
local function cry(m)
  local l=P.alarms[m.npc.role] or P.alarms.folk
  raid.cry=(raid.cry or 0)+1
  G.speak(m,l[raid.cry%#l+1])
end
-- One person near the hero calls out from time to time. The idle talk of the town waits.
local function shout(dt)
  local r,h,n=raid,G.hero,gulls()
  G.chatT=max(G.chatT,2)
  r.shoutT=(r.shoutT or 3)-dt
  if r.shoutT>0 then return end
  r.shoutT=3.5+rnd()*3
  local m,k
  for i=1,#G.mobs do local q=G.mobs[i] if q.npc and q.npc.town==n and not q.dead and (q.wordsT or 0)<=0 and far2(q.x,q.y)<100 then k=(k or 0)+1 if rnd(k)==1 then m=q end end end
  if m then cry(m) end
end
local function militia()
  local n=gulls()
  local l=town.landing[1]
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.npc and m.npc.town==n and not m.dead and not m.target then
      local d=(m.x-l[1])^2+(m.y-l[2])^2
      if m.npc.role=='guard' then if d>9 then m.wx,m.wy,m.run,m.ai=l[1]-1.6+(i%3)*.8,l[2]+(i%4)-1,true,2.5 end
      elseif d<90 and m.npc.role=='folk' or d<30 and m.npc.role=='crier' then
        if not m.fled or m.fled~=raid then m.fled=raid if rnd()<.6 then raid.fled=(raid.fled or rnd(5))+1 G.speak(m,flight[raid.fled%#flight+1]) end end
        m.wx,m.wy,m.run,m.ai=m.x-8,m.y-3+rnd()*6,true,2.5
      end
    end
  end
end
-- Drop a crate where the carrier stands. The hero can bring it back to the town.
local function crate(x,y,n)
  if n<=0 then return end
  G.bodies[#G.bodies+1]={body=true,x=x,y=y,z=World.z(x,y),thing='crate',name='Goods of Gullhaven',items={G.item('town_goods',n)},t=600,lift=0,tall=-8}
end
function jobs.raid(m,dt)
  local b=m.craft
  local r=m.raider
  -- A boat that rows close to a hull is no part of the ship.
  if m.ship and m.state~='shore' then S.leave(m) end
  if m.state=='ride' then
    m.target,m.wind,m.wx=nil,nil,nil
    m.x,m.y=b.x+b.fx*m.seat,b.y+b.fy*m.seat
    m.z,m.fx,m.fy,m.hold=World.z(b.x,b.y)+sin(G.time*2+b.phase*6)*.8,-b.fx,-b.fy,'sit'
    if m.seat>.5 then m.fx,m.fy=b.fx,b.fy end
    return true
  end
  if m.state=='jump' then
    m.jumpT=m.jumpT-dt
    local k=max(0,m.jumpT/.5)
    m.x,m.y=m.jx+(m.ox-m.jx)*k,m.jy+(m.oy-m.jy)*k
    m.air=sin(k*pi)*13
    m.z=World.z(b.land[1],b.land[2])
    if m.jumpT<=0 then
      m.air=nil G.sound('step',m) G.burst(m.x,m.y,m.z+2,4,190,214,226,1.4)
      if m.back then m.state='ride' G.voice(m,'call',.6) else m.state='shore' m.z=World.z(m.x,m.y) end
    end
    return true
  end
  -- Everybody runs to the boats at the end.
  if r.stage=='leave' then
    if b.state~='beach' then m.lone=true end
    if m.lone then
      -- The boat is gone. The last ones fight, or they swim.
      if m.target then return false end
      if go(m,b.land[1],b.land[2],dt,m.def.speed,1.2) then G.burst(m.x,m.y,m.z+2,8,190,214,226,2) G.sound('splash',m) leave(m) end
      return true
    end
    if m.wind or m.deed then return false end
    m.target=nil
    if go(m,b.land[1],b.land[2],dt,m.def.speed*(m.load and .7 or .95),1.1) then
      if m.load then carry(m) b.goods=b.goods+1 end
      m.state,m.jumpT,m.ox,m.oy,m.jx,m.jy,m.back='jump',.5,m.x,m.y,b.x+b.fx*m.seat,b.y+b.fy*m.seat,true
    end
    return true
  end
  if not m.hauls then
    -- The fighters hold the way between the houses and the boats.
    if m.side=='calm' or not m.target then
      if (m.x-b.land[1])^2+(m.y-b.land[2])^2>50 then go(m,b.land[1]-1.5,b.land[2],dt,m.def.speed*.8) return true end
    end
    return false
  end
  -- A carrier who gets a blow lets the crate fall and fights for some seconds.
  if m.tagged and m.side=='foe' and m.hp<(m.last or m.max) then
    if m.load then carry(m) crate(m.x,m.y,1) G.speak(m,pick{'My crate!','You break it, you pay it!'}) end
    m.fightT=7
  end
  m.last=m.hp
  if (m.fightT or 0)>0 then m.fightT=m.fightT-dt m.hold=nil if m.target or not World.sight(m.x,m.y,G.hero.x,G.hero.y) then return false end end
  m.target,m.wind=nil,nil
  if (m.waitT or 0)>0 then m.waitT,m.hold=m.waitT-dt,'kneel' if m.waitT<=0 then m.hold=nil if m.takes then m.takes=nil carry(m,pick{'crate','sack','keg'}) end end return true end
  if m.load then
    if go(m,b.land[1]-.3,b.land[2],dt,2.1,.9) then carry(m) b.goods=b.goods+1 r.goods=r.goods+1 G.sound('ship_plank',m,.7) end
  else
    r.turn=m.door and r.turn or (r.turn or rnd(4))+1 m.door=m.door or doors[r.turn%#doors+1]
    if go(m,m.door[1],m.door[2],dt,3,1) then m.door=nil if r.goods+r.busy>=r.crates then return true end r.busy=r.busy+1 m.takes,m.waitT=true,2.2 G.sound('captain_cage',m,.4) end
  end
  return true
end
-- Pirates on the deck of a raider only watch the sea.
function jobs.deck(m,dt)
  if m.side=='calm' then m.target,m.wind=nil,nil m.idleT=(m.idleT or rnd()*6)-dt if m.idleT<0 then m.idleT=5+rnd()*8 G.act(m,pick{'look','scratch','shift'},1.6) end return true end
  return false
end
local function pull(b,dt)
  local dx,dy=b.tx-b.x,b.ty-b.y
  local d=sqrt(dx*dx+dy*dy)
  if d<.25 then b.v=0 return true end
  local a,t=atan2(b.fy,b.fx),atan2(dy,dx)
  a=a+max(-1.8*dt,min(1.8*dt,(t-a+pi)%TAU-pi))
  b.fx,b.fy=cos(a),sin(a)
  b.v=min((b.v or 0)+1.6*dt,2.9,.5+d*1.1)
  b.x,b.y=b.x+dx/d*b.v*dt,b.y+dy/d*b.v*dt
  b.phase=b.phase+dt*.8
  if b.phase%1<dt*.8 then G.sound('captain_oar',b,.7) G.burst(b.x-b.fy*.9,b.y+b.fx*.9,World.z(b.x,b.y)+1,2,206,232,246,1) G.burst(b.x+b.fy*.9,b.y-b.fx*.9,World.z(b.x,b.y)+1,2,206,232,246,1) end
end
local function verdict(how)
  local r,f=raid,flags()
  raid=nil
  P.last=how
  for _,m in ipairs(r.mobs) do if not m.dead and not m.gone and m.state~='gone' then leave(m) end end
  if r.ship and not r.ship.sunk and not r.ship.mine and not r.ship.beaten then forget(r.ship) end
  local h=G.hero
  if r.lost>0 then f.captain_goods=min(12,(f.captain_goods or 0)+r.lost) f.captain_loot=nil end
  if how=='stopped' then
    local pay=140+r.down*15+(r.mine and 40 or 0)
    h.gold,h.fame,h.honour=h.gold+pay,h.fame+22,h.honour+14
    f.captain_stopped=true
    G.say('The raid is broken. Gullhaven pays you '..pay..' gold.',warn) G.sound('triumph')
    for i=1,#G.mobs do local m=G.mobs[i] if m.npc and m.npc.town==gulls() and far2(m.x,m.y)<200 then G.act(m,'cheer',1.4) end end
  elseif how=='lost' then
    if r.down>1 then h.fame=h.fame+6 end
    G.say('The pirates row away with '..r.lost..(r.lost==1 and ' crate.' or ' crates.')..' Somebody must bring the goods back.',bad)
  elseif how=='followed' then G.say('The boat brings you to a hidden cove. Nobody counts the hats.',warn)
  elseif how=='missed' then P.news='Pirates took goods from Gullhaven while you were away.' end
end
local function strew(b) crate(b.land[1]-1.2,b.land[2],b.goods) b.goods=0 end
local function invade(dt)
  local r=raid
  r.t=r.t+dt
  local h=G.hero
  -- The hero gets up again when the boat is gone, and when the hero walks away from it.
  local seat=P.rider
  if seat and seat.state~='home' and (seat.state~='beach' or far2(seat.x,seat.y)>5) then
    P.rider,h.hold,seat.rider=nil,nil,nil
    if seat.state~='beach' then h.x,h.y=G.place(seat.land[1]-1.4,seat.land[2]) G.say('Nobody rows this boat any more.',warn) end
  end
  -- Nobody waits for a hero who leaves. The raid then ends without a picture.
  if not harbour(46) and not (r.ship and h.ship==r.ship) then r.lost=r.lost+max(1,r.crates-r.down) verdict('missed') return end
  if h.shade and not r.shade then r.shade=true end
  local s=r.ship
  if s and (s.sunk or s.mine or s.beaten) then r.ship=nil s=nil end
  local alive=0
  local side=P.masked() and 'calm' or 'foe'
  r.busy=0
  for i=#r.mobs,1,-1 do
    local m=r.mobs[i]
    if m.dead then
      if m.killed then
        r.down=r.down+1
        if m.load then crate(m.x,m.y,1) end
      end
      m.state='gone'
      table.remove(r.mobs,i)
    else
      alive=alive+1
      if m.load or m.takes then r.busy=r.busy+1 end
      if m.side=='calm' and m.angry==h then unmask('Traitor!',m) side='foe' end
      if m.side~=side then m.side=side end
    end
  end
  for _,b in ipairs(r.boats) do
    if b.state=='row' and pull(b,dt) then
      b.state='beach' G.sound('step',b)
      for _,m in ipairs(b.crew) do if not m.dead and m.state=='ride' then m.state,m.jumpT,m.ox,m.oy,m.back,m.hold='jump',.5+(m.seat+.7)*.3,m.x,m.y,nil,nil m.jx,m.jy=G.place(b.land[1]-.4-rnd(),b.land[2]+m.seat*2,m.r) end end
    elseif b.state=='home' then if pull(b,dt) then b.state='done' r.lost=r.lost+b.goods for _,m in ipairs(b.crew) do if not m.dead then m.state='gone' leave(m) end end end
    elseif b.state=='sink' then b.a=(b.a or 1)-dt*.4 if b.a<=0 then b.state='done' end end
  end
  if r.stage=='sail' then
    -- A ship far from the hero rests, so it goes to its anchor in one step. Nobody sees it.
    if s and s.away and r.t>5 then local x,y=S.search(s,town.anchor[1],town.anchor[2],s.a,10) if x then s.x,s.y=x,y end r.t=99 end
    local near=s and (s.x-town.anchor[1])^2+(s.y-town.anchor[2])^2<20
    if near or r.t>16 or not s then
      if s then S.course(s,'hold') end
      r.stage='row'
      local x,y=town.anchor[1]-3.4,town.anchor[2]
      local x2,y2=x+.6,y+2.6
      -- The boats start beside the hull, on the side of the town.
      if s then
        local _,v=S.localOf(s,town.landing[1][1],town.landing[1][2])
        v=v>0 and 3.8 or -3.8
        x,y=S.world(s,1.8,v) x2,y2=S.world(s,-1.6,v)
        if y2<y then x,y,x2,y2=x2,y2,x,y end
      end
      -- A strong hero meets a larger crew.
      local n=G.hero.max>170 and 4 or 3
      launch(x,y,town.landing[1],n) launch(x2,y2,town.landing[2],n)
      G.say('Two boats row to the shore.',bad)
    end
  elseif r.stage=='row' then
    if not r.rung and r.boats[1].v and (r.boats[1].x-town.landing[1][1])<8 then P.ring() end
    if r.boats[1].state=='beach' and r.boats[2].state=='beach' then r.stage,r.t='land',0 end
  elseif r.stage=='land' then
    if not r.rung then P.ring() end
    if r.goods>=r.crates or r.t>75 or alive<=max(1,floor(r.n*.34)) then
      r.stage,r.t='leave',0
      if alive>0 then G.say('The pirates run to their boats.',warn) G.sound('captain_whistle',r.mobs[1]) end
    end
  elseif r.stage=='leave' then
    local wait
    for _,b in ipairs(r.boats) do
      if b.state=='beach' then
        local on,off=0,0
        for _,m in ipairs(b.crew) do if not m.dead then if m.state=='ride' then on=on+1 else off=off+1 end end end
        if on==0 and off==0 then strew(b) b.state='sink'
        elseif on>0 and (off==0 or r.t>16) then
          b.state,b.tx,b.ty='home',b.hx,b.hy
          if P.rider==b then b.rider=true end
        end
      end
      if b.state~='done' then wait=true end
    end
    for _,b in ipairs(r.boats) do if b.rider and b.state=='home' then
      -- The hero sits in the last seat of the boat.
      h.x,h.y=b.x-b.fx*.95,b.y-b.fy*.95
      h.z,h.fx,h.fy,h.hold,h.moving=World.z(b.x,b.y),b.fx,b.fy,'sit',0
      b.rideT=(b.rideT or 0)+dt
      if b.rideT>3.4 or (b.x-b.hx)^2+(b.y-b.hy)^2<1 then
        r.lost=r.lost+b.goods+r.busy
        P.rider,h.hold=nil,nil
        verdict('followed')
        G.fade=1
        G.travel(476.5,437.5,true)
        return
      end
    end end
    -- Nobody waits longer than a minute.
    if r.t>60 then for _,b in ipairs(r.boats) do if b.state~='done' then b.state='done' r.lost=r.lost+b.goods end end for _,m in ipairs(r.mobs) do if not m.dead then leave(m) end end wait,alive=nil,0 end
    if not wait and (alive==0 or r.t>30) then
      if r.lost==0 then verdict('stopped') else
        -- The hero can follow the sail to the cove.
        r.stage,r.t='away',0
        G.say('The black sail turns to the south-east.',warn)
        if s then S.course(s,'sail') s.truce=1e9 s.leg,s.legT={455,424},200 s.home={x=455,y=424,r=1} else verdict('lost') end
      end
    end
  elseif r.stage=='away' then
    if s then s.legT=200 if (s.x-455)^2+(s.y-424)^2<40 or (s.x-h.x)^2+(s.y-h.y)^2>900 or r.t>40 then verdict('lost') end else r.lost=0 verdict('stopped') end
  end
  if raid~=r then return end
  if r.rung and r.stage~='away' then shout(dt) end
  r.callT=(r.callT or 0)-dt
  if r.rung and r.stage~='away' and r.callT<=0 then r.callT=.6 militia() end
end

-- The captain -------------------------------------------------------------------------------------
-- Red Orla Marr fights on the deck of her ship. She swings down on the shadow that the hero sees first, and she climbs the ropes to shoot.
local keg
function P.ropes(m) local t=m.target return not m.up and (not m.ship or t and t.ship==m.ship) end
local function deckhand(s,u,v)
  local m=G.spawn('pirate_deckhand',s.x,s.y,{job='deck',alert=20})
  S.aboard(s,m,S.spot(s,u,v))
  m.air,m.target=70,G.hero
  m.job='swing'
  -- The slide takes 0.8 seconds, and the feet land with the end of the movement. The rope of the ship is there, so the figure draws none.
  m.extra=1
  G.act(m,'swing',1.1,.8)
  return m
end
-- A deckhand slides down a rope onto the deck.
function jobs.swing(m,dt)
  if m.air and m.air>0 then m.rope=1 m.air=max(0,m.air-88*dt) if m.air<=0 then m.air,m.rope,m.job=nil,nil,'deck' G.sound('step',m) G.shake=min(1,G.shake+.06) end return true end
  m.job='deck'
  return false
end
local function barrel(m)
  local s=m.ship
  if not s or keg then return end
  local u,v=S.spot(s,-.6,.1)
  keg={ship=s,u=u,v=v,du=0,dv=0,t=9,by=m,n=9}
  P.keg=keg
  -- The mark on the planks shows how far the blast reaches, and it goes along with the barrel.
  if not flags().captain_wet then local x,y=S.world(s,u,v) keg.mark=G.mark('circle',x,y,{r=4.6,time=9,dmg=0,kind='fire',shape=false,source=m}) end
  G.speak(m,'If I lose her, nobody sails her!')
  G.act(m,'stomp',.8)
  if flags().captain_wet then
    keg.wet=true
    G.say('Red Orla lights a barrel. The wet powder only smokes.',good)
  else G.say('Red Orla lights a barrel of powder. Push it into the sea!',bad) end
  G.sound('captain_fuse',m)
end
P.barrel=barrel
local function unmark(k) for i=#G.zones,1,-1 do if G.zones[i]==k.mark then table.remove(G.zones,i) end end k.mark=nil end
local function rolls(dt)
  local k=keg
  local s=k.ship
  if k.mark then if k.over or not k.by or k.by.yields then unmark(k) elseif k.x then k.mark.x,k.mark.y=k.x,k.y end end
  if s.sunk or G.hero.ship~=s and k.t>1 and not k.over and not G.hero.shade and far2(s.x,s.y)>400 then unmark(k) keg,P.keg=nil,nil return end
  k.t=k.t-dt
  if k.over then
    -- The barrel lies in the water. The sea takes the blast.
    k.fall=(k.fall or 0)+dt
    if k.fall>.75 then
      local x,y=S.world(s,k.u,k.v)
      for a=0,6 do S.spray(x+cos(a)*(a>0 and .7 or 0),y+sin(a)*(a>0 and .7 or 0)) end
      G.burst(x,y,S.SEA+2,60,214,238,250,4,{up=150,life=1.3}) G.burst(x,y,S.SEA+2,20,255,220,140,3,{up=60,life=.5})
      G.sound('captain_blast',{x=x,y=y},.8,nil,40) G.shake=min(1,G.shake+.5)
      s.roll=(s.roll or 0)+.1
      local m=k.by
      if m and not m.dead and not m.yields then G.speak(m,'You saved my ship. Now I almost like you.') end
      G.say('The barrel blows up under the water.',good) G.hero.fame=G.hero.fame+6
      flags().captain_barrel=true
      keg,P.keg=nil,nil
    end
    return
  end
  if k.wet then if k.t<4 then local m=k.by if m and not m.dead and not m.yields then G.speak(m,'Wet? Who wets the powder of a captain?') m.stun=max(m.stun or 0,3.5) end keg,P.keg=nil,nil end return end
  -- It rolls over the deck, and only the rail stops it for a moment.
  if abs(k.du)+abs(k.dv)>.05 then
    local u,v=k.u+k.du*dt,k.v+k.dv*dt
    local slow=math.exp(-2.6*dt)
    k.du,k.dv,k.turn=k.du*slow,k.dv*slow,(k.turn or 0)+dt
    if abs(v)>S.beam(u)-.42 then
      k.u,k.v,k.over=u,(v>0 and 1 or -1)*(S.beam(u)+.55),true
      G.sound('splash',{x=k.x,y=k.y}) return
    elseif S.open(u,v) then k.u,k.v=u,v
    elseif S.open(k.u,v) then k.v=v k.du=-k.du*.4 elseif S.open(u,k.v) then k.u=u k.dv=-k.dv*.4 else k.du,k.dv=-k.du*.3,-k.dv*.3 end
  end
  k.x,k.y=S.world(s,k.u,k.v)
  k.z=S.SEA+S.floorAt(k.u,k.v)
  k.s=(k.s or 0)-dt
  if k.s<=0 then k.s=.06 G.burst(k.x,k.y,k.z+19,2,255,200,90,1.5,{up=34,life=.35}) end
  local n=ceil(k.t)
  if n<k.n then k.n=n if n<=5 and n>0 then G.float(k,n,'ffda48') G.sound('captain_cock',k,.8,1+.1*(5-n)) elseif n>0 then G.sound('captain_fuse',k,.7) end end
  if k.t>0 then return end
  keg,P.keg=nil,nil
  G.sound('captain_blast',k,1,nil,50) G.shake=1
  boom(k.x,k.y,k.z+2,7)
  S.hurt(s,min(70,max(0,s.hp-60)),nil) S.ignite(s,.6)
  local h=G.hero
  local d=sqrt((h.x-k.x)^2+(h.y-k.y)^2)
  if d<4.6 and not h.cross then G.hurt(h,h.max*(.62-.07*d),k.by,{magic=true}) G.shove(h,h.x-k.x,h.y-k.y,1.6) end
  for i=1,#G.mobs do local m=G.mobs[i] if m.ship==s and m~=k.by and (m.x-k.x)^2+(m.y-k.y)^2<16 then G.hurt(m,60,k.by,{fire=6}) end end
  G.say('The barrel tears the deck open.',bad)
end
-- She never falls to a blow. At the end she kneels, and the hero decides.
function P.yield(m,amount,source,o)
  if m.final or not (m.ship or m.crew) then return amount end
  if m.yields then m.hp=6 return 0 end
  if m.up and not (o.magic or o.skill=='archery') then G.word(m,'Out of reach','c89aff') m.hp=m.hp+1 return 0 end
  if m.hp-amount>2 then return amount end
  m.hp,m.yields=6,true
  G.stopDeed(m)
  if m.up then m.up,m.air,m.rope=nil,nil,nil end
  m.side,m.target,m.wind,m.hold,m.poisonT,m.bleedT,m.bleed='calm',nil,nil,'kneel',0,0,nil
  if keg and not keg.over then for i=#G.zones,1,-1 do if G.zones[i]==keg.mark then table.remove(G.zones,i) end end keg,P.keg=nil,nil end
  local s=m.ship or m.crew
  if s then s.burn=0 for i=1,#s.deck do local q=s.deck[i] if q~=m and q.side=='foe' then q.side,q.target,q.wind,q.yields,q.job='calm',nil,nil,true,'deck' G.speak(q,pick{'The captain is down!','We yield!','Enough!'}) end end end
  G.speak(m,'Enough. You have me.')
  G.say('Red Orla Marr yields.',warn) G.sound('triumph')
  P.fateT=G.time+1.8
  return 0
end
function jobs.captain(m,dt) return P.captain(m,dt) end
function P.captain(m,dt)
  if m.yields then m.hold,m.target,m.wind='kneel',nil,nil return true end
  local h=G.hero
  local s=m.ship
  if not s then return false end
  -- She stands at the bow and looks over her beach. A hat and a sash fool her for some seconds only.
  m.boss=(m.awake or m.side~='calm' and h.ship==s) and m.def.boss or nil
  if m.side=='calm' or not m.awake then
    m.target,m.wind=nil,nil
    local aboard=h.ship==s and not h.cross
    if m.side=='calm' then
      local d=sqrt((h.x-m.x)^2+(h.y-m.y)^2)
      if aboard and d<5 or d<3 then
        G.face(m,h.x,h.y)
        guise.look=min(1,guise.look+dt/(4.6+d))
        if guise.look>.3 and not m.asked then m.asked=true G.speak(m,'You there. Look at me when I count.') G.sound('captain_parrot',m) end
        if guise.look>=1 then unmask('I know each hat on my ship. Yours is not one of them.',m) m.side='foe' m.introT=1.8 end
      else guise.look=max(0,guise.look-dt/4) m.asked=guise.look>.05 and m.asked or nil end
    elseif aboard then
      m.awake,m.met=true,true
      if not m.introT then m.introT=2.6 G.speak(m,'You walked through my whole camp. I am almost proud. Draw!') G.act(m,'cheer',1.1) end
      flags().captain_met_orla_marr=true
      m.perchT=G.time+13
    end
    m.idleT=(m.idleT or 3)-dt
    if m.idleT<0 then m.idleT=6+rnd()*7 G.act(m,pick{'look','fold','shift'},2) if rnd()<.3 then G.sound('captain_parrot',m) end end
    return true
  end
  if (m.introT or 0)>0 then m.introT=m.introT-dt G.face(m,h.x,h.y) return true end
  if m.rope then m.rope=m.rope-dt if m.rope<=0 then m.rope=nil end end
  -- She does not leave her ship. A hero on the beach gives her time to breathe.
  if h.ship~=s then
    m.target,m.wind=nil,nil
    m.awayT=(m.awayT or 0)+dt
    if m.awayT>9 then m.hp=min(m.max,m.hp+m.max*.02*dt) if not m.taunt then m.taunt=true G.speak(m,'Come back and finish it!') end end
    if m.awayT>60 or h.shade then m.awake,m.introT,m.taunt,m.phase=nil,nil,nil,1 end
    return true
  end
  m.awayT,m.taunt=0,nil
  -- Up in the ropes she takes aim twice. Only a shot or a spell reaches her there.
  if m.up then
    local q=m.up
    q.t=q.t+dt
    m.target,m.wind=nil,nil
    m.air=q.t<.9 and 46*q.t/.9 or 46
    m.u,m.v=q.u,q.v
    m.x,m.y=S.world(s,q.u,q.v) m.sx,m.sy=m.x,m.y
    m.rope=.2
    G.face(m,h.x,h.y)
    if q.t>1.2 and q.shots<2 and not q.mark then
      q.shots=q.shots+1
      local dx,dy=h.x-m.x,h.y-m.y
      local l=max(.01,sqrt(dx*dx+dy*dy))
      m.fx,m.fy=dx/l,dy/l
      G.sound('captain_cock',m) G.act(m,'throw',1.7,1.25)
      q.mark=G.mark('line',m.x,m.y,{r=8,half=.36,dx=dx/l,dy=dy/l,time=1.25,dmg=(m.def.lo+m.def.hi)*1.05,source=m,shape=false,streak='shot_ball',life=.5,hit={push=1},follow=true,track=h,fn=function() if not m.dead then puff(G,m,m.fx,m.fy) G.sound('captain_shot',m,1,nil,18) end q.mark=nil end})
    end
    if q.t>5.4 and not q.mark then
      m.up,m.air=nil,nil
      m.perchT=G.time+17
      m.target=h
      -- She jumps down onto the hero.
      for _,row in ipairs(m.def.deeds) do if row.id=='swing' then m.rope=1.35 G.startDeed(m,row,h,sqrt(far2(m.x,m.y))) end end
    end
    return true
  end
  if (m.perchT or 0)<G.time and m.phase>=2 and not m.deed and not m.wind and not keg then
    local side=m.v>=0 and 1 or -1
    m.up={t=0,shots=0,u=.35,v=side*(S.beam(.35)-.45)}
    G.speak(m,pick{'Catch me!','The view is better from here.','Look up!'}) G.sound('captain_rope',m)
    return true
  end
  return false
end
local function stage(m,n)
  if m.mob~='orla_marr' or m.yields then return end
  if n==2 and m.ship then
    G.speak(m,'All hands! We have a guest!') G.sound('captain_whistle',m)
    for i,q in ipairs{{2.4,-.8},{-1.4,1},{-2.6,-.4}} do local e=deckhand(m.ship,q[1],q[2]) e.air=60+i*18 end
    m.perchT=G.time+6
  elseif n==3 then barrel(m) end
end

-- The hero has won. how is spared or killed.
local names={{bit=1,role='sailor',talk='navigator',name='Ysolde Vane',look='navigator',title='the navigator'},{bit=2,role='sailor',talk='gull',name='Dorran Flint',look='ship_gunner',title='the gunner'},{bit=4,role='sailor',talk='gull',name='Pip Barrowby',look='ship_cook',title='the cook'}}
P.crewmen=names
P.WAGE,P.HIRE=12,40
function mates(s) local l={} for _,m in ipairs(s.crew) do if m.npc then for _,q in ipairs(names) do if m.npc.name==q.name then l[q.bit]=m end end end end return l end
P.mates=mates
function P.sign(s,n)
  local q=names[n]
  if not s or mates(s)[q.bit] then return end
  local p={} for k,v in pairs(q) do if k~='bit' then p[k]=v end end
  local m=S.hire(s,p)
  flags().captain_crew=true
  return m
end
function P.win(how)
  local m=P.orla or find('orla_marr')
  local s=gull()
  local f=flags()
  f.captain_won=how
  local h=G.hero
  if m and not m.dead then
    if how=='spared' then
      G.speak(m,'Her name is the Black Gull. She pulls to the left. Be kind to her.')
      h.honour=h.honour+20
      m.goesT=G.time+3.2 m.hold=nil P.leaves=m
      m.crew=nil
      if s then for i=#s.crew,1,-1 do if s.crew[i]==m then table.remove(s.crew,i) end end end
      G.hero.bosses=G.hero.bosses or {}
      G.hero.bosses.orla_marr={n=1,back=1e15,told=true}
    else
      m.final=true
      G.kill(m,h)
    end
  end
  local it=G.relic('gullbite')
  if not (h.named and h.named.gullbite) then if G.add(it) then require('deeds').got(it) else G.bodies[#G.bodies+1]={body=true,x=h.x,y=h.y,z=h.z,icon='i_gullbite',items={it},t=900,name='Gullbite',lift=0,tall=-8} end end
  if s then
    -- The crew that stays on the ship goes ashore, and three of them sign on again.
    for i=#s.crew,1,-1 do local q=s.crew[i] if q~=m then leave(q) end end
    for i=#s.deck,1,-1 do local q=s.deck[i] if q.mob and q~=m and not q.pet then leave(q) end end
    s.camp,s.truce,s.kind,s.max,s.hp,s.top,s.skill,s.burn=nil,nil,'own',400,400,S.kinds.own.top,1,0
    S.take(s)
    s.home=nil
    P.sign(s,2) P.sign(s,3)
    if f.captain_free then P.sign(s,1) end
    f.captain_paid=floor(h.play/DAYS)
  end
  if P.camp then for _,q in ipairs(P.camp.mobs) do if not q.dead then q.side,q.free,q.awake,q.target,q.angry='calm',true,nil,nil,nil end end end
  G.say('The Black Gull is your ship now. The wheel waits.',warn)
end

-- The ship of the hero and her crew -----------------------------------------------------------------
local function owed(s) return max(0,floor(G.hero.play/DAYS)-(flags().captain_paid or 0)) end
function P.mood() local n=owed() return n<2 and 'glad' or n<4 and 'sour' or 'angry',n end
function P.wages(s) local n=0 for _ in pairs(mates(s)) do n=n+1 end return n*P.WAGE*max(1,owed()),n end
function P.pay(s)
  local cost,n=P.wages(s)
  if n==0 or owed()==0 then return false end
  local h=G.hero
  if h.gold<cost then G.say('You need '..cost..' gold.',bad) G.sound('deny') return false end
  h.gold=h.gold-cost
  flags().captain_paid=floor(h.play/DAYS)
  G.sound('coin') G.say('The crew counts '..cost..' gold and smiles.',good)
  for _,m in pairs(mates(s)) do G.act(m,'cheer',1.2) end
  return true
end
local function tend(s,dt)
  local l=mates(s)
  local mood,n=P.mood()
  -- An angry crew works slowly. A navigator finds more wind, and a gunner loads faster.
  s.top=S.kinds.own.top*(s.swift or 1)*(mood=='angry' and .7 or l[1] and mood=='glad' and 1.1 or 1)
  if l[2] and mood=='glad' then for side=-1,1,2 do if (s.load[side] or 0)>0 then s.load[side]=max(0,s.load[side]-dt*.35) end end end
  local h=G.hero
  if h.ship~=s then return end
  if l[4] and mood~='angry' and not h.shade and G.quiet>5 and h.hp<h.max then h.hp=min(h.max,h.hp+h.max*.006*dt) end
  if mood~='glad' and P.told~=n then P.told=n for _,m in pairs(l) do G.speak(m,mood=='sour' and pick{'My purse is light, captain.','Pay day was yesterday.'} or 'No pay, no pull. The sails can wait.') break end end
  -- Under way the crew sings.
  if s.v>2.4 and h.steers and mood=='glad' then P.shanty(s,l,dt) end
end
function P.shanty(s,l,dt)
  local c=P.sea or {t=20} P.sea=c
  c.t=c.t-dt
  if c.t>0 then return end
  local q=songs[1]
  if not c.line then c.line,c.at=1,1 end
  local a,b=l[2] or l[4] or l[1],l[4] or l[1]
  if not a then return end
  local row=q[c.line]
  if c.at==1 then G.speak(c.line%2==1 and a or b or a,q.text[c.line]) end
  G.sound('captain_song',a,.45,2^((steps[row[c.at]] or 0)/12)) if b and b~=a then G.sound('captain_song',b,.28,.5*2^((steps[row[c.at]] or 0)/12)) end
  c.t=row[c.at+1]*q.beat
  c.at=c.at+2
  if c.at>#row then c.line,c.at=c.line+1,1 if c.line>4 then c.line,c.t=nil,70+rnd()*60 end end
end

-- Red Orla sits in a corner of the inn after the hero spared her.
local function guest()
  local f=flags()
  local want=f.captain_won=='spared' and far2(367,386)<34^2 and G.hero.y<D.LAND
  if want and not P.guestm then P.guestm=G.person{role='captain',name='Red Orla Marr',look='orla_guest',x=366.5,y=386.5,town=gulls(),roam=0,title='a guest of the inn',voice='woman'} P.guestm.fx,P.guestm.fy=.7,.7 P.guestm.hold='sit' G.live[P.guestm.npc]=P.guestm
  elseif P.guestm and (not want or P.guestm.gone or P.guestm.dead) then if not P.guestm.gone then leave(P.guestm) end P.guestm=nil end
end

-- Treasure --------------------------------------------------------------------------------------------
-- The numbers of the dig places in the world. A place of this pack carries the number of its chart.
local spots
local function digOf(n)
  if not spots then spots={} for i,q in ipairs(PL.digs) do if q.chart then spots[q.chart]=i end end end
  return spots[n]
end
function P.chartOf(it) local q=it and it.id=='pirate_chart' and PL.digs[it.dig] return q and q.chart end
-- Give the next chart that the hero never had. Return nil when he had all of them.
function P.chart()
  local f=flags()
  for n=1,#charts do
    if not f['captain_chart_'..n] then
      if not G.give('pirate_chart',1,{dig=digOf(n)}) then G.say('Your pack is full.',bad) return end
      f['captain_chart_'..n]=true
      G.say('You have a pirate chart. '..charts[n].land..'.',warn)
      return n
    end
  end
end
-- The map of the cove has three parts.
function P.piece(n)
  local f=flags()
  if f['captain_piece_'..n] then return end
  f['captain_piece_'..n]=true
  G.sound('page')
  if f.captain_piece_1 and f.captain_piece_2 and f.captain_piece_3 then
    for i=1,3 do G.take('captain_map_'..i,1) end
    f.captain_map=true
    G.give('captain_map')
    G.say('The three parts fit. The cross lies at the north of Pearl Cay.',warn) G.sound('triumph')
    G.open('captain_page',{id='captain_map'})
  else G.give('captain_map_'..n) G.say('You have a part of a torn map.',warn) end
end
function P.letter()
  local f=flags()
  if f.captain_letter or f.captain_won then return end
  f.captain_letter=true
  G.give('captain_letter')
  G.say('A letter with a black seal falls out of the coat.',warn) G.sound('page')
  P.piece(1)
end
function P.read(it,h)
  if it.id=='pirate_chart' then
    if not it.dig or not PL.digs[it.dig] then it.dig=digOf(1) end
    h.dig=it
    G.open('captain_chart',it)
  else G.open('captain_page',{id=it.id}) end
  G.sound('page')
  return true
end
local notes={
  {'To whoever finds this bottle.','I sit on Saltbone Rock with a chest and one biscuit. Please hurry. The biscuit is small.'},
  {'I buried my share and drew a chart.','Now I cannot read my own cross. Take it. Somebody must be rich.',chart=true},
  {'We lit six candles on Candle Key and swore to come back.','Four of us do not speak to each other any more. The candles still burn.'},
  {'Dear sea. Please send my goose home.','She is white and she bites. Signed, Lotta, six years old.',give='pearl'},
  {'The mate drank, the cook sang, and the ship met a rock.','I keep the chart in a dry bottle and myself in a wet coat.',chart=true},
  {'Orla. I still have your old hat. Come and get it, if you dare.','B. Reef',give='tricorn'},
}
P.notes=notes

-- The rules start here ----------------------------------------------------------------------------------
function P.game(game,kit)
  G,S,World,X,D,PL=game,require 'ship',require 'world',require 'data',require 'defs',require 'places'
  P.G,DAYS=G,G.DAYTIME
  for id,q in pairs{pirate_deckhand=1,pirate_gunner=1,pirate_bosun=1,pirate_lookout=1} do X.creatures[id].update=P.mind end
  for tier,l in pairs{[2]={'cutlass'},[3]={'cutlass','boarding_axe'},[4]={'boarding_axe'},[5]={'hand_cannon'},[6]={'hand_cannon'}} do if G.pools[tier] then for _,id in ipairs(l) do G.pools[tier][#G.pools[tier]+1]=id end end end
  local function clean()
    raid,keg,fuse,spots,pictures=nil,nil,nil,nil,nil
    P.camp,P.captive,P.guestm,P.orla,P.keg,P.fuse,P.rider,P.leaves,P.fateT,P.sea,P.news,P.last=nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil P.salute,P.toast,P.banner,P.freed=nil,nil,nil,nil
    guise.blown,guise.look,P.bellT,P.tollT=0,0,0,nil
    chant.song=nil
  end
  G.on('new',clean)
  -- A damaged save can hold a wrong value, so each number gets a test. The flags in untils are times of play.
  local counts={captain_dead=2^#cove.posts-1,captain_goods=12,captain_paid=1e7,captain_dice=1e7,captain_returned=1e7,captain_sunk_max=2000,captain_sunk_sail=99,captain_sunk_crew=7}
  local untils={'captain_next','captain_back','captain_raised'}
  local function mend(h)
    local f=h.flags
    if type(f)~='table' then h.flags={} return end
    for k,most in pairs(counts) do local v=f[k] if v~=nil and not (type(v)=='number' and v>=0 and v<=most) then f[k]=nil elseif v then f[k]=floor(v) end end
    for _,k in ipairs(untils) do local v=f[k] if v~=nil and not (type(v)=='number' and v>=0 and v<(h.play or 0)+20*DAYS) then f[k]=nil end end
    if f.captain_won and f.captain_won~='killed' then f.captain_won='spared' end
    if type(f.captain_sunk_name)~='string' or #f.captain_sunk_name>24 then f.captain_sunk_name=nil end
  end
  G.on('load',function(h)
    clean() mend(h)
    if h.flags and h.flags.captain_blast then P.breach() end
  end)
  -- A hero who saves on the deck of a ship that is not his own wakes up on the beach.
  G.on('save',function(out,h) local s=h.ship if s and s.camp and not s.mine then out.hero.x,out.hero.y=474.9,438.5 end if P.rider then out.hero.x,out.hero.y=town.landing[1][1]-1.5,town.landing[1][2] end end)
  G.on('phase',stage)
  G.on('ship_sunk',lost)
  G.on('kill',function(m,source,mine,first)
    local f=flags()
    if m.cove then f.captain_dead=has(f.captain_dead,m.cove) and f.captain_dead or (f.captain_dead or 0)+bit(m.cove) f.captain_back=G.hero.play+cove.REST*DAYS end
    if not mine then return end
    if X.creatures[m.mob or ''] and (m.mob:find('^pirate_')) then known(m.mob) end
    if m.mob=='pirate_bosun' then P.letter() if first or rnd()<.5 then P.chart() end
    elseif m.mob=='pirate_gunner' and rnd()<.16 then P.chart()
    elseif m.mob=='dead_mate' then f.captain_mate=true G.say('The mate lies down for good. The chest is yours.',warn) end
  end)
  local slow=0
  G.on('update',function(dt)
    local h=G.hero
    local f=flags()
    camp(dt) burn(dt) toll()
    if raid then invade(dt) end
    if keg then rolls(dt) end
    -- The captain stays on her knees until the hero decides.
    if P.fateT and P.fateT<G.time then P.fateT=nil if not f.captain_won then G.open('captain_fate') end end
    local m=P.leaves
    if m and m.goesT<G.time then P.leaves=nil if not m.dead then G.burst(m.x,m.y,m.z+10,14,230,226,240,1.6) leave(m) G.sound('splash') G.say('Red Orla Marr takes a small boat and rows away. She does not look back.',warn) end end
    -- The captive walks to the pier and waits for a ship.
    m=P.freed
    if m then
      if m.dead or m.gone then P.freed=nil
      elseif go(m,474.9,436,dt,2.6,1) or (m.walkT or 0)>14 then P.freed=nil leave(m) if f.captain_won then P.sign(gull(),1) else G.say('Ysolde Vane hides below the pier. She joins your crew when you have a ship.',good) end
      else m.walkT=(m.walkT or 0)+dt end
    end
    slow=slow-dt
    if slow>0 then return end
    slow=.5
    guest()
    if not raid and harbour(26) and not h.shade and not h.ship and not h.wings and not G.raidOn then
      if P.news then G.say(P.news,bad) P.news=nil end
      -- The first raid comes soon after the hero knows the harbour. Later ones need 3 days.
      if not f.captain_next then f.captain_next=max(h.play+70,420) end
      if h.play>=f.captain_next and not G.boss then G.raidT=max(G.raidT,260) P.raid() end
    end
    for i=1,#S.list do local s=S.list[i] if s.style=='gull' then if s.sunk then if s.sunk>.8 and not s.swum then swim(s) end elseif s.mine then tend(s,.5) end end end
  end)
  G.on('scene',scene,.2)
end
function P.state() return raid,keg,fuse end

-- The boats of the raid, the ropes above the deck, and the barrel.
local function sprite(draw,name,x,y,z,depth) local e=draw.temp() e.x,e.y,e.z,e.sprite,e.depth2=x,y,z,name,depth draw.push(e) return e end
-- The names of the pictures of a boat, one time for each direction, so that no frame joins a string.
local hulls,sides,oars={},{},{}
for a=0,7 do hulls[a],sides[a],oars[a]='longboat_'..a,'longboat_'..a..'_side',{} for d=0,1 do oars[a][d]={} for b=0,1 do oars[a][d][b]='oar_'..a..'_'..d..'_'..b end end end
local doubt,sure,quiet={255,216,96},{255,90,80},{90,80,100}
local iron,steel={128,134,156},{206,212,228}
-- The hook of the bosun flies along its line and arrives at the blow. Then it comes back with the chain, and with the hero when it caught him.
local BACK=.36
local function chain(draw,ids,q)
  local m,h=q.source,G.hero
  if not m or m.dead then return end
  local far
  if q.t>0 then
    if q.t>HOOK then return end
    -- The general picture of a line shows its shot after the blow. This one is earlier, so it takes that name away.
    q.hook,q.streak=q.r,nil
    far=q.r*(1-q.t/HOOK)
  else
    if q.age>BACK then return end
    if not q.bit then
      local a,b=h.x-q.x,h.y-q.y
      local p=a*q.dx+b*q.dy
      q.bit=true
      q.caught=p>-.3 and p<q.r+.3 and abs(a*q.dy-b*q.dx)<q.half+.3 and (h.roll or 0)<=0 and not h.shade
    end
    far=q.hook*(1-q.age/BACK)
  end
  local x,y,z=m.x+q.dx*.45,m.y+q.dy*.45,m.z+15
  local tx,ty=q.x+q.dx*far,q.y+q.dy*far
  if q.caught then tx,ty=h.x,h.y end
  local dx,dy=tx-x,ty-y
  local l=sqrt(dx*dx+dy*dy)
  local n=min(34,floor(l*5))
  local slack=q.t>0 and 1 or q.caught and 0 or min(5,l)
  for k=0,n do
    local u=k/max(1,n)
    local e=sprite(draw,ids.white,x+dx*u,y+dy*u,z-u*3-sin(u*pi)*slack,nil) e.tint=k%2==0 and iron or steel e.scale=k%2==0 and .8 or .5
  end
  sprite(draw,ids.shot_hook,tx,ty,z-3,tx+ty+.4)
end
function P.paint(sc,draw,ids)
  local t=G.time
  if raid then
    for i=1,#raid.boats do
      local b=raid.boats[i]
      if b.state~='done' and draw.visible(b) then
        -- The directions 5 to 7 are the pictures of 3 to 1, turned around.
        local a=(7+floor(atan2(b.fy,b.fx)/(pi/4)+.5))%8
        local flip=a>4 or nil
        if flip then a=8-a end
        local z=World.z(b.x,b.y)+sin(t*2+b.phase*6)*.8
        local alpha=b.state=='sink' and 255*max(0,b.a or 1) or nil
        local e=sprite(draw,ids[hulls[a]],b.x,b.y,z,b.x+b.y-1) e.shadow,e.alpha,e.flip=3,alpha,flip
        e=sprite(draw,ids[sides[a]],b.x,b.y,z,b.x+b.y+1) e.alpha,e.flip=alpha,flip
        local beat=(b.state=='row' or b.state=='home') and b.phase%1<.5 and 1 or 0
        for d=0,1 do for i=-.4,.4,.8 do
          local near=(d*2-1)*sin(a*pi/4)>.05
          e=sprite(draw,ids[oars[a][d][beat]],b.x+b.fx*i,b.y+b.fy*i,z,b.x+b.y+(near and 1.02 or -.98)) e.alpha,e.flip=alpha,flip
        end end
        for k=1,min(3,b.goods) do sprite(draw,ids.i_town_goods,b.x-b.fx*(k*.45-.9),b.y-b.fy*(k*.45-.9),z+5,b.x+b.y+.2).scale=.8 end
      end
    end
  end
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.rope and m.ship and draw.visible(m) then
      -- The rope hangs from the yard above the middle of the deck.
      local s=m.ship
      local lift=(m.air or 0)+(m.hop or 0)
      local z=m.z+lift+25
      for k=0,25 do
        local q=k/25
        sprite(draw,ids.rope_bit,m.x+(s.x-m.x)*q,m.y+(s.y-m.y)*q,z+(S.SEA+128-z)*q,m.x+m.y+(k==0 and .02 or -.02)+q*.2)
      end
    end
    if m.mob=='orla_marr' and guise.look>.04 and m.side=='calm' and not m.yields then
      local n=ceil(guise.look*6)
      for k=1,6 do local e=sprite(draw,ids.white,m.x+(k-3.5)*.1,m.y-(k-3.5)*.1,m.z+44,m.x+m.y+3) e.scale=k<=n and 1.5 or .9 e.tint=k<=n and (guise.look>.6 and sure or doubt) or quiet end
    end
  end
  for i=1,#G.zones do local q=G.zones[i] if q.hook or q.streak=='shot_hook' then chain(draw,ids,q) end end
  for i=1,#G.traces do local q=G.traces[i] if q.hook then chain(draw,ids,q) end end
  local k=keg
  if k and k.x and not k.over then
    local e=sprite(draw,ids.powderkeg,k.x,k.y,k.z,k.x+k.y+.05) e.shadow=1
    if not k.wet then draw.lamp(k.x,k.y,k.z+16,moon) end
  end
  if fuse then draw.lamp(fuse.x+1,fuse.y+1.6,World.z(fuse.x,fuse.y)+4,moon) end
end

-- What the hero does with the action button ----------------------------------------------------------------
function P.deeds(M,kit)
  local A,deny,labels,work=M.do_,kit.deny,kit.labels,kit.work
  local none={}
  local function here(kind,label,x,y,o) o=o or {} o.kind,o.label,o.x,o.y=kind,label,x,y return o end
  G.on('focus',function(h,offer)
    if h.shade or h.cross or (h.air or 0)>0 or h.y>=D.LAND then return end
    local f=flags()
    local function near(x,y,r) local d=(h.x-x)^2+(h.y-y)^2 return d<r*r and sqrt(d) end
    local d=near(town.bell[1]+.5,town.bell[2]+.5,1.9)
    if d then offer(d,town.bell[1]+.5,town.bell[2]+.5,here('captain_bell','Ring the bell',town.bell[1]+.5,town.bell[2]+.5)) end
    if raid and P.masked() and (raid.stage=='land' or raid.stage=='leave') then
      for _,b in ipairs(raid.boats) do if b.state=='beach' and not P.rider and not h.boat then d=near(b.land[1],b.land[2],2.2) if d then offer(d-.8,b.land[1],b.land[2],here('captain_join','Sit down in the boat',b.land[1],b.land[2],{boat=b})) end end end
    end
    for i,b in ipairs(P.bottles) do if not f['captain_bottle_'..i] then d=near(b[1],b[2],1.8) if d then offer(d-.3,b[1],b[2],here('captain_bottle','Open the bottle',b[1],b[2],{n=i})) end end end
    -- The islets.
    local w=islets.keelbreak.wreck
    if not f.captain_wreck then d=near(w[1]+2,w[2]+1,3.6) if d then offer(d-1.6,w[1]+2,w[2]+1,here('captain_wreck','Search the wreck',w[1]+2,w[2]+1)) end end
    if h.ship then
      local k=keg
      if k and k.ship==h.ship and not k.over and k.x then d=near(k.x,k.y,1.7) if d then offer(d-2,k.x,k.y,here('captain_push','Push the barrel',k.x,k.y)) end end
      if h.ship.camp and P.masked() and not f.captain_wet and h.u<-1.2 then offer(1.4,h.x+h.fx,h.y+h.fy,here('captain_wet','Pour water on the powder',h.x+h.fx*.6,h.y+h.fy*.6)) end
      -- The wheel of the new ship comes before each other thing beside it, until the hero takes it for the first time.
      local s=h.ship
      if s.mine and s.style=='gull' and not s.sunk and not f.captain_wheel and (h.u-S.HELM)^2+h.v^2<1.3 then local x,y=S.world(s,S.WHEEL,0) offer(-2,x,y,here('helm','Take the wheel',x,y,{ship=s})) end
      for _,m in ipairs(h.ship.deck or none) do if m.mob=='orla_marr' and m.yields and not f.captain_won then d=near(m.x,m.y,2.2) if d then offer(d-4,m.x,m.y,here('captain_fate','Speak with Red Orla',m.x,m.y)) end end end
      return
    end
    -- The cove.
    if not P.camp then return end
    local c=cove.dice
    if P.masked() or f.captain_won then
      d=near(c[1]+.5,c[2]+.5,1.9)
      if d then offer(d-.6,c[1]+.5,c[2]+.5,here('captain_dice','Play dice',c[1]+.5,c[2]+.5)) end
      for _,m in ipairs(P.camp.mobs) do if m.side=='calm' and not m.dead and not m.perch and not m.post.dice then d=near(m.x,m.y,1.9) if d then offer(d-(m.post.haul and -.6 or .3),m.x,m.y,here('captain_talk','Talk',m.x,m.y,{mob=m,name=m.name})) end end end
    end
    c=cove.cage
    if not f.captain_free then d=near(c[1]+.5,c[2]+.5,2) if d then offer(d-.9,c[1]+.5,c[2]+.5,here('captain_cage','Open the cage',c[1]+.5,c[2]+.5)) end end
    c=cove.powder
    if not f.captain_blast and not fuse then d=near(c[1]+1,c[2]+1,2.4) if d then offer(d-.9,c[1]+1,c[2]+1,here('captain_fuse','Light the fuse',c[1]+1,c[2]+1)) end end
    c=cove.loot
    if (f.captain_goods or 0)>0 or not f.captain_loot then d=near(c[1]+1,c[2]+.5,2) if d then offer(d-.9,c[1]+1,c[2]+.5,here('captain_loot',(f.captain_goods or 0)>0 and 'Take back the goods' or 'Search the pile',c[1]+1,c[2]+.5)) end end
    c=cove.plank
    if not f.captain_blast or true then d=near(c[1]+.5,c[2]+.5,1.5) if d then offer(d-.2,c[1]+.5,c[2]+.5,here('captain_plank','Slip through the loose plank',c[1]+.5,c[2]+.5)) end end
  end)
  -- Quiet work does not end the careful steps of the hero.
  local function quiet(...) local s=G.hero.sneak work(...) G.hero.sneak=s end
  -- A pirate who stands near and looks sees what the hero does.
  local function caught(r)
    local h=G.hero
    if not P.camp then return end
    if h.sneak then r=r*(.6-min(.45,h.skills.stealth*.005)) end
    for _,m in ipairs(P.camp.mobs) do
      if not m.dead and m.side=='calm' and not m.free and not m.perch and not (m.post and m.post.haul) and m.hold~='sit' and (m.x-G.hero.x)^2+(m.y-G.hero.y)^2<r*r and World.sight(m.x,m.y,G.hero.x,G.hero.y) then unmask('Hey! What do you do there?',m) return true end
    end
  end
  function A.captain_bell() G.act(G.hero,'chop',.5) P.ring(true) end
  function A.captain_talk(f) local m=f.mob G.face(m,G.hero.x,G.hero.y) m.idleT=6 G.speak(m,pick(m.free and X.talk.pirate_free or X.talk.pirate)) end
  function A.captain_dice() G.open('captain_dice',{who='a deckhand'}) end
  function A.captain_fate() G.open('captain_fate') end
  function A.captain_join(f) P.rider=f.boat G.hero.x,G.hero.y=f.boat.x,f.boat.y G.say('You sit down between two crates and look at your boots.',good) raid.t=raid.stage=='land' and max(raid.t,60) or 14 raid.crates=max(1,raid.goods) f.boat.rider=true G.hero.hold='sit' end
  function A.captain_bottle(f)
    local q=notes[f.n]
    flags()['captain_bottle_'..f.n]=true
    G.sound('page')
    local l={} for i,s in ipairs(q) do l[i]=s end
    G.open('say',{who='A message in a bottle',text=l,done=function() if q.chart then if not P.chart() then G.hero.gold=G.hero.gold+60 G.say('60 gold lie in the bottle.',warn) end elseif q.give then G.give(q.give) G.say('You find: '..X.items[q.give].name..'.',good) end end})
  end
  function A.captain_wreck()
    work(1,function(a)
      a.n=(a.n or 0)+1
      G.sound('chop') G.burst(G.hero.x+G.hero.fx*.7,G.hero.y+G.hero.fy*.7,G.hero.z+8,6,140,104,70,1.5)
      if a.n<3 then return true end
      flags().captain_wreck=true
      G.say('The cabin of the wreck is dry. Somebody left in a hurry.',warn)
      G.bodies[#G.bodies+1]={body=true,x=G.hero.x+G.hero.fx*.6,y=G.hero.y+G.hero.fy*.6,z=G.hero.z,thing='crate',name='Sea chest of the wreck',items={G.item('gold',rnd(90,150)),G.item('lead_shot',12),G.item('cutlass',1,{q=1}),G.item('fish_stew',1)},t=500,lift=0,tall=-8}
      P.piece(2)
      return false
    end)
  end
  function A.captain_push(f)
    local h,k=G.hero,keg
    if not k or not h.ship then return end
    -- The barrel rolls away from the hands of the hero, toward the closer rail when he stands almost in line with the ship.
    local du,dv=k.u-h.u,k.v-h.v
    local l=max(.05,sqrt(du*du+dv*dv))
    du,dv=du/l,dv/l
    if abs(dv)<.35 then dv=(k.v>=0 and 1 or -1)*.5 end
    k.du,k.dv=k.du+du*2.3,k.dv+dv*3.3
    G.face(h,k.x,k.y) G.act(h,'heavy',.34) G.sound('ship_plank',h,.8) G.train('hafted',10,.2)
  end
  function A.captain_wet()
    quiet(1.6,function()
      if caught(3.2) then return false end
      flags().captain_wet=true
      G.sound('splash') G.say('The powder of the Black Gull is wet now. Nobody saw it.',good)
      return false
    end,{still=true})
  end
  function A.captain_cage()
    local picks=G.count('lockpick')>0
    quiet(picks and .9 or 1.1,function(a)
      a.n=(a.n or 0)+1
      G.sound('captain_cage',G.hero,picks and .5 or 1)
      if caught(5) then return false end
      if a.n<(picks and 2 or 4) then return true end
      if not picks and P.camp and not P.masked() then P.alarm(G.hero.x,G.hero.y,9) end
      local f,m=flags(),P.captive
      f.captain_free=true
      G.hero.honour=G.hero.honour+15
      G.train('locks',30,1.4)
      if m and not m.dead then
        m.caged=nil m.x,m.y=G.place(cove.cage[1]-.4,cove.cage[2]+.5,m.r) m.z=World.z(m.x,m.y) m.hx,m.hy=m.x,m.y
        P.captive,P.freed=nil,m
        G.speak(m,'Free! I drew this for them. Now it is yours.') G.act(m,'cheer',1.2)
      end
      if not P.chart() then G.give('pearl') end
      return false
    end,{still=true})
    if not picks then G.say('You have no lockpick. You strike the lock.') end
  end
  function A.captain_fuse()
    quiet(1.1,function() if caught(4) then return false end P.light() return false end,{still=true})
  end
  function A.captain_loot()
    local f=flags()
    local n=f.captain_goods or 0
    if n>0 then
      -- In disguise, the hero carries one crate like all the others.
      local k=P.masked() and 1 or n
      if not G.give('town_goods',k) then return deny('Your pack is full.') end
      f.captain_goods=n-k
      G.sound('chest') G.say(k==1 and 'You take a crate of Gullhaven.' or 'You take '..k..' crates of Gullhaven.',good)
      return
    end
    if caught(4.5) then return end
    f.captain_loot=true
    G.sound('chest')
    local b={body=true,x=G.hero.x,y=G.hero.y,z=G.hero.z,name='Goods of the pirates',items={G.item('gold',rnd(220,340)),G.loot(4,1),G.loot(3,1),G.item('lead_shot',20),G.item('pearl',1),G.item('roast',3)},t=500,hidden=true,lift=0}
    G.bodies[#G.bodies+1]=b
    G.open('loot',b)
  end
  function A.captain_plank()
    local h=G.hero
    if h.mount then return deny('The gap is too narrow for a rider.') end
    local q=cove.plank
    h.x=h.x<q[1]+.5 and q[1]+1.55 or q[1]-.55
    h.y=q[2]+.5 h.z=World.z(h.x,h.y)
    G.jump=true G.sound('ship_creak',h) G.focusT=0
  end
  -- The dead mate and his chest.
  local chest=A.chest
  function A.chest(f)
    local q=islets.saltbone.chest
    if f.tx~=q[1] or f.ty~=q[2] or flags().captain_mate or flags().captain_paidmate then return chest(f) end
    if find('dead_mate') then return deny('The mate does not let you near his chest.') end
    G.open('captain_choice',{who='The Dead Mate',text='The bones beside the chest sit up. "They never gave me my pay. Forty gold, and I sleep. Touch the chest without it, and you stay here with me."',rows={
      {text='Pay him 40 gold',right='40',fn=function()
        local h=G.hero
        if h.gold<40 then return deny('You need 40 gold.') end
        h.gold,h.honour=h.gold-40,h.honour+8 flags().captain_paidmate=true G.sound('coin') G.say('"At last." The bones lie down, and the lock of the chest falls open.',good)
        for _,c in ipairs(PL.chests) do if c.x==q[1] and c.y==q[2] then c.open=true end end
      end},
      {text='Take the chest by force',fn=function()
        local x,y=G.place(q[1]+1.5,q[2]+1.2)
        local m=G.spawn('dead_mate',x,y,{target=G.hero,alert=30}) m.name='The Dead Mate' G.act(m,'raise',1) G.speak(m,'Then sit with me. Forever.') G.sound('triumph',m,.3) G.burst(x,y,m.z+8,16,170,220,200,2)
      end},
      {text='Leave him in peace',fn=function() end}}})
  end
  -- People with a word of their own.
  local talk=A.talk
  function A.talk(f)
    local m,h=f.mob,G.hero
    local n=m.npc
    if n and not h.shade then
      -- A letter comes first.
      for _,q in ipairs(h.quests) do if q.kind=='deliver' and q.to==n.name then return talk(f) end end
      if raid and raid.rung and raid.stage~='away' and n.town==gulls() and not X.shops[n.role] and P.alarms[n.role] then G.face(m,h.x,h.y) cry(m) return end
      if n.role=='captain' then G.face(m,h.x,h.y) G.speak(m,pick(X.talk.orla)) G.open('shop',{mob=m,role='captain'}) return end
      if n.role=='salt' then G.face(m,h.x,h.y) G.open('captain_salt',m) return end
      if n.role=='captive' then G.face(m,h.x,h.y) G.speak(m,m.caged and pick{'The lock is older than the bosun. Try it.','A plank in the east wall is loose. I heard it at night.','One spark in that store, and half the wall flies.'} or 'I wait at the pier.') return end
      if m.crew and m.crew.mine and m.crew.style=='gull' then G.face(m,h.x,h.y) m.ai=5 G.speak(m,pick(X.talk[n.talk] or X.talk.gull)) G.open('captain_crew',m.crew) return end
      if n.role=='goods' and n.town==gulls() and G.count('town_goods')>0 then
        local k=G.count('town_goods')
        local pay=k*55
        G.take('town_goods',k) h.gold,h.fame,h.honour=h.gold+pay,h.fame+k*4,h.honour+k*5
        flags().captain_returned=(flags().captain_returned or 0)+k
        G.sound('coin') G.speak(m,'Our goods! Gullhaven does not forget this.') G.say('The merchant pays you '..pay..' gold for '..k..(k==1 and ' crate.' or ' crates.'),warn)
        return
      end
    end
    return talk(f)
  end
  -- A share of the pirates is larger than a common treasure.
  local treasure=A.treasure
  function A.treasure(f)
    local h=G.hero
    local n=P.chartOf(h.dig)
    treasure(f)
    if not n or not h.gather or not h.gather.fn then return end
    local fn=h.gather.fn
    h.gather.fn=function(a)
      local more=fn(a)
      if not more then
        local fl=flags()
        local b=G.bodies[#G.bodies]
        if not fl['captain_share_'..n] and b and b.items then
          fl['captain_share_'..n]=true
          b.name='Share of a pirate'
          b.items[#b.items+1]=G.item('gold',200+n*40) b.items[#b.items+1]=G.item('pearl',rnd(1,2)) b.items[#b.items+1]=G.prize(min(6,3+floor(n/2)),2)
          local all=true for k=1,#charts do if not fl['captain_share_'..k] then all=false end end
          if all then h.fame=h.fame+120 G.say('You found all eight shares. The sea has no more secrets of the Black Gull.',warn) end
        end
      end
      return more
    end
  end
  -- The first time at the wheel of the Black Gull.
  local helm=A.helm
  function A.helm(f)
    local s=f.ship
    helm(f)
    if s.style=='gull' and s.mine and not flags().captain_wheel then
      flags().captain_wheel=true
      P.salute=G.time+1.1
      P.saluteShip=s
    end
  end
  G.on('update',function()
    local q=P.toast
    if q and q.t<G.time then P.toast=nil if q[1] and not q[1].dead then G.speak(q[1],'Three cheers for the captain!') end if q[2] and not q[2].dead then G.speak(q[2],'Where to?') end end
    if not P.salute or P.salute>G.time then return end
    local s=P.saluteShip
    P.salute=nil
    if not s or s.sunk or G.hero.ship~=s then return end
    -- The cannons of the free side greet the new captain, and the crew cheers.
    local _,v=S.localOf(s,cove.x,cove.y)
    S.fire(s,v>0 and -1 or 1)
    for _,m in ipairs(s.crew) do G.act(m,'cheer',1.8) end
    local l=mates(s)
    P.toast={t=G.time+2.6,l[4],l[2]}
    P.banner={name=s.name,line='Your ship',t=G.time} G.whereT=nil
    G.hero.cheer=true
    G.sound('triumph') G.sound('horn',s)
    G.say('The '..s.name..' is yours. The whole sea lies before her bow.',warn)
  end)
end

-- Windows ---------------------------------------------------------------------------------------------
-- The dice game. Each player has three dice and may throw some of them again, once. A pair counts 4 more, and three equal dice win at once.
function P.score(d) local a,b,c=d[1],d[2],d[3] local n=a+b+c if a==b and b==c then return 100+a end if a==b or b==c or a==c then n=n+4 end return n end
-- The other player keeps a pair and each die above 3.
function P.keeps(d) local k={} for i=1,3 do k[i]=d[i]>3 for j=1,3 do if i~=j and d[i]==d[j] then k[i]=true end end end return k end
local letters={
  captain_letter={title='To the bosun of the Salt Wolf','Take what shines, and leave the houses. A burned town pays nothing next year.','Bring the goods to Marrow Cove. Your part of the map lies in this letter, because you forget the way when you drink.','One part went down with a ship at Keelbreak, the islet east of Gullhaven. Old Barnaby Reef in the inn of Gullhaven has the third one. He owes me a song, so let him live.','Wear a red sash and a tricorn, or my own gate stops you again.','O. M.'},
  captain_map_1={title='A torn map, part 1','A shore with palms. The edge is torn.'},captain_map_2={title='A torn map, part 2','A pier, and a drawing of a white gull.'},captain_map_3={title='A torn map, part 3','A cross beside the words: the gate looks south, the loose plank looks east.'},
}
function P.ui(U,kit)
  local make,g=U.make,love.graphics
  local color,text,hint,panel,width,wrap,bar=kit.color,kit.text,kit.hint,kit.panel,kit.width,kit.wrap,kit.bar
  local M,H=require 'deeds',require 'hero'
  local gold,white,dim,green,red='ffdb87','fff3ce','c7b599','aade78','ff9582'
  -- The hero wears the hat with three corners and the sash. A pack with clothes of its own draws them itself.
  local options=H.options
  function H.options(h,mount,fallen)
    local o=options(h,mount,fallen)
    local gear=h.gear or {}
    if gear.head and gear.head.id=='tricorn' and not o.cocked and not o.hat and o.helm==nil then o.cocked,o.rim=0x2c2430,0xf0b93a end
    for _,it in pairs(gear) do if it.id=='pirate_sash' then o.cloak,o.girdle=nil,0xc8343c end end
    local w=gear.weapon and X.items[gear.weapon.id]
    if w and w.shoots then o.quiver=nil end
    return o
  end
  -- Dark ink without an outline, for paper.
  local dark=kit.dark
  local function write(t,x,y,align) if align=='c' then x=x-floor(width(t)/2) end dark(t,x,y) end
  -- A sheet of old paper with an uneven edge.
  local function paper(x,y,w,h)
    color('2a1a12',.5) g.rectangle('fill',x+3,y+4,w,h)
    color('b98f54') g.rectangle('fill',x,y,w,h)
    color('d9b87c') g.rectangle('fill',x+1,y+1,w-2,h-2)
    color('e6cb94') g.rectangle('fill',x+4,y+4,w-8,h-8)
    for i=0,floor(w/9) do local a=(i*7919)%5 color('8a6236',.5) g.rectangle('fill',x+i*9,y,3+a%3,1+a%2) g.rectangle('fill',x+i*9+4,y+h-1-a%2,4,1+a%2) end
    for i=0,floor(h/9) do local a=(i*5233)%5 color('8a6236',.5) g.rectangle('fill',x,y+i*9,1+a%2,4) g.rectangle('fill',x+w-1-a%2,y+i*9+3,1+a%2,4) end
  end
  -- Small pictures of ink for the things on a chart. Each letter is a color.
  local ink={['#']=0x4a2a1c,g=0x4a6a34,w=0xf4e8c4,o=0xd8762a,b=0x3f7a96,r=0xa8402a,s=0x8a7660}
  local signs={
    palm={'..g.g..','.ggggg.','gg.#.gg','g..#..g','...#...','...#...','..##...'},
    deadtree={'#..#..#','.#.#.#.','..###..','...#...','...#...','..###..'},
    boulder={'..###..','.#ww##.','#wwss##','#######'},
    candles={'..o.o..','..w.w.o','o.w.w.w','w.w.w.w','w.w.w.w','#######'},
    pillar={'#######','.#wws#.','.#wws#.','.#wws#.','.#wws#.','.#wws#.','#######'},
    giantcap={'..###..','.#bbb#.','#bbwbb#','#######','..#w#..','..#w#..','..###..'},
    bones={'#.#.#.#','w.w.w.w','w.w.w.w','#######'},
    grave={'.####.','#wwww#','#wssw#','#wwww#','#wwww#','######'},
    ghostlamp={'.###..','#...#.','#..bbb','#..bbb','#.....','##....'},
    logs={'.###.','#w#w#','#####'},rubble={'.#..#.','#s##s#'},
    house={'...#...','..#r#..','.#rrr#.','#rrrrr#','.#w#w#.','.#w#w#.'},
    serpent={'...............##..','..............#gg#.','..............#gwg#','......##......#gg##','##...#gg#....#gg#..','gg#.#gggg#..#gg#...','.gg#gg..gg##gg#....','..ggg....gggg......'},
  }
  local pages={}
  -- Draw a coast as it lies in the world, in the view of the game. cx,cy is the cross, and ox,oy moves it away from the middle.
  -- near is a list of things beside the cross, which the chart shows larger. With whole, the picture is a sheet of paper, and a letter 0 in it leaves a torn part away.
  local function coast(key,cx,cy,w,h,ox,oy,near,whole)
    key=key..w..(whole or '')
    local p=pages[key]
    if p then return p end
    local data=love.image.newImageData(w,h)
    local W=D.W
    local K=3.1
    local function at(px,py)
      local u,v=(px-w/2-ox)/K,(py-h/2-oy)/K*2
      return floor(cx+.5+(u+v)/2),floor(cy+.5+(v-u)/2)
    end
    local water=D.t.water
    local function land(x,y) if x<1 or y<1 or x>=W-1 or y>=D.LAND-1 then return false end local i=y*W+x return World.terrain[i]~=water or World.floor[i]>0 end
    local function put(x,y,c,k) if x>=0 and y>=0 and x<w and y<h then local r,gr,b=floor(c/65536)/255,floor(c/256)%256/255,c%256/255 if k then local a,q,z=data:getPixel(x,y) r,gr,b=a+(r-a)*k,q+(gr-q)*k,z+(b-z)*k end data:setPixel(x,y,r,gr,b,1) end end
    local function noise(a,b) local n=sin(a*12.9898+b*78.233)*43758.5453 return n-floor(n) end
    local function sign(name,x,y,flip)
      local l=signs[name]
      if not l then return end
      local n=#l[1]
      for j=1,#l do for i=1,n do local c=ink[l[j]:sub(i,i)] if c then put(x-floor(n/2)+(flip and n-i or i-1),y-#l+j,c) end end end
    end
    local wet={0,0,0,0}
    for py=0,h-1 do for px=0,w-1 do
      local x,y=at(px,py)
      local on=land(x,y)
      -- The paper is darker at its edge.
      local rim=max(0,1-min(px,py,w-1-px,h-1-py)/14)
      local c=0xe8d09c
      if on then
        c=0xd6b272
        local a,b=at(px-1,py) local e,f=at(px+1,py) local q,r=at(px,py-1) local s,t=at(px,py+1)
        if not (land(a,b) and land(e,f) and land(q,r) and land(s,t)) then c=0x4a2a1c
        else
          -- Short strokes shade the land behind its coast.
          local m,n=at(px,py+4) local u,v=at(px+5,py)
          if not (land(m,n) and land(u,v)) then c=(px+py)%3==0 and 0xa87a44 or 0xcaa262
          elseif World.build[y*W+x]>0 then c=0xc48a5a
          elseif noise(px,py)>.88 then c=0xc49e5e end
        end
      else
        local k=(px<w/2 and 0 or 1)+(py<h/2 and 1 or 3)
        wet[k]=wet[k]+1
        -- Three thin lines of waves follow the coast.
        local m,n=at(px,py-3) local s,t=at(px,py+3) local a,b=at(px,py-7) local e,f=at(px,py+7)
        if land(m,n) or land(s,t) then c=0xb8935c elseif (land(a,b) or land(e,f)) and px%4<2 then c=0xcfb27c
        elseif py%11==5 and floor(px/7+noise(floor(px/21),py)*4)%6==0 then c=0xc8a874 end
      end
      put(px,py,c)
      if rim>0 then put(px,py,0xb98f54,rim*.45) end
    end end
    local function spot(x,y) return floor(w/2+ox+((x-cx)-(y-cy))*K),floor(h/2+oy+((x-cx)+(y-cy))*K/2) end
    local beside={} for _,m in ipairs(near or {}) do beside[(floor(cy)+m[2])*W+floor(cx)+m[1]]=true end
    -- Hills, trees, walls and houses, from the far side to the near side.
    local home={}
    for d=-76,76 do for e=-76,76 do if (d+e)%2==0 then
      local x,y=floor(cx)+(d+e)/2,floor(cy)+(d-e)/2
      if x>4 and y>4 and x<W-4 and y<D.LAND-4 and land(x,y) then
        local i=y*W+x
        local th=World.thing[i]
        local px,py=spot(x,y)
        local n=noise(x,y)
        local b=World.build[i]
        if b>0 then
          if not home[b] then home[b]=true sign('house',px,py+6) end
        elseif beside[i] then
        elseif th>0 then
          local q=D.things[th]
          if q.wall then put(px,py,0x4a2a1c) put(px+1,py,0x4a2a1c) put(px,py-1,0x4a2a1c) put(px+1,py-1,0x6a4630)
          elseif q.use=='chop' and n>.5 then
            if q.name=='palm' then sign('palm',px,py) elseif q.name=='deadtree' then sign('deadtree',px,py)
            else for k=0,3 do for j=-floor(k*.8),floor(k*.8) do put(px+j,py-6+k,j<0 and 0x5f7f40 or 0x43602f) end end put(px,py-2,0x4a2a1c) put(px,py-1,0x4a2a1c) end
          elseif q.name=='boulder' and n>.7 then sign('boulder',px,py) end
        elseif World.height[i]>26 and n>.95 then
          for k=0,5 do put(px-k,py-6+k,0x4a2a1c) put(px+k,py-6+k,0x4a2a1c) if k>1 then for j=1,k-1 do put(px+j,py-6+k,0xb08a54) end end end
        end
      end
    end end end
    -- A rose of the winds and a serpent fill the two emptiest corners of the sea.
    local first,second for i=1,4 do if not first or wet[i]>wet[first] then first,second=i,first elseif not second or wet[i]>wet[second] then second=i end end
    local function corner(i,a,b) return i%2==1 and a or w-1-a,i<3 and b or h-1-b end
    if wet[first]>w*h/9 then
      local x,y=corner(first,24,22)
      for a=0,7 do local q=a*pi/4 local n=a%2==0 and 15 or 8 for k=2,n do local r=(1-k/n)*2.6 for j=-floor(r),floor(r) do put(floor(x+cos(q)*k-sin(q)*j+.5),floor(y+sin(q)*k*.8+cos(q)*j*.8+.5),j>0 and 0xe8d09c or a%2==0 and 0x7a2a1c or 0x6a4630) end end end
      put(x,y,0x4a2a1c)
    end
    if second then
      local x,y=corner(second,30,24)
      local free=true for j=-12,3,3 do for i=-16,16,4 do local a,b=at(x+i,y+j) if land(a,b) then free=false end end end
      if free then sign('serpent',x,y,second%2==0) end
    end
    -- The things beside the cross stand a little farther away than in the world, so that each one can be read.
    local X0,Y0=spot(cx,cy)
    local l={}
    for _,m in ipairs(near or {}) do l[#l+1]={X0+floor((m[1]-m[2])*K*1.9),Y0+floor((m[1]+m[2])*K*.95)+3,m[3]} end
    table.sort(l,function(a,b) return a[2]<b[2] end)
    for _,q in ipairs(l) do for j=-1,1 do for i=-4,4 do put(q[1]+i,q[2]+j,0xd6b272,.6) end end sign(q[3],q[1],q[2]) end
    for k=-4,4 do for j=0,1 do put(X0+k+j,Y0+k,0xb8281e) put(X0+k+j,Y0-k,0xb8281e) end end
    -- A row of steps leads to the cross from the edge of the paper.
    for k=1,11 do local q=(k+.6)/12 local px,py=floor(X0*(1-q)+(w*.93)*q),floor(Y0*(1-q)+(h*.92)*q-sin(q*3)*10) for j=0,2 do put(px+j,py,0x9a3a22) end put(px,py+1,0x9a3a22) end
    if whole then
      for y=0,h-1 do
        for x=0,w-1 do
          -- Each part has a torn edge of its own.
          local k,edge=1
          for i=1,2 do local e=w*i/3+sin(y*.21+i)*4+sin(y*.73+i*2)*2+noise(floor(y/2),i)*3 if x>e then k=i+1 end if abs(x-e)<1.5 then edge=true end end
          if whole:sub(k,k)=='0' then data:setPixel(x,y,0,0,0,0)
          elseif edge and whole~='111' then put(x,y,0x8a6236) elseif edge then put(x,y,0x8a6236,.5) end
        end
      end
    end
    p=g.newImage(data)
    p:setFilter('nearest','nearest')
    pages[key]=p
    return p
  end
  make.captain_chart=function(it)
    local n=P.chartOf(it) or 1
    local c=charts[n]
    local q=PL.digs[it.dig]
    return {press=function(b) if b=='a' or b=='b' then U.close() end return true end,draw=function()
      local pw,ph=min(U.w-10,322),min(U.h-10,212)
      local x,y=floor((U.w-pw)/2),floor((U.h-ph)/2)
      paper(x,y,pw,ph)
      local l=wrap(c.line,pw-28)
      local iw,ih=floor(pw-20),floor(ph-46-#l*11)
      local p=coast('chart'..n,q[1],q[2],iw,ih,((n*37)%5-2)*14,((n*53)%3-1)*9,c.marks)
      color('8a6236') g.rectangle('fill',x+9,y+19,iw+2,ih+2)
      g.setColor(1,1,1,1) g.draw(p,x+10,y+20)
      write(c.land,x+pw/2,y+6,'c')
      for i,s in ipairs(l) do write(s,x+pw/2,y+ih+13+i*11,'c') end
      hint('b','Close',x+9,y+ph-13)
    end}
  end
  make.captain_page=function(o)
    local l=letters[o.id]
    return {press=function(b) if b=='a' or b=='b' then U.close() end return true end,draw=function()
      if o.id=='captain_map' or o.id:find('^captain_map_') then
        local f=flags()
        local have='' for n=1,3 do have=have..((f.captain_map or f['captain_piece_'..n]) and '1' or '0') end
        local pw,ph=min(U.w-10,322),min(U.h-40,176)
        local x,y=floor((U.w-pw)/2),floor((U.h-ph)/2)-4
        g.setColor(0,0,0,.45) g.rectangle('fill',0,0,U.w,U.h)
        g.setColor(1,1,1,1) g.draw(coast('cove',cove.x,cove.y-2,pw,ph,6,-4,nil,have),x,y)
        text(f.captain_map and 'The map of Marrow Cove' or 'A torn map',x+pw/2,y-13,gold,'c')
        text(f.captain_map and 'The gate looks south. The loose plank looks east.' or 'Three parts belong together.',x+pw/2,y+ph+4,white,'c')
        hint('b','Close',x+2,y+ph+17)
        return
      end
      local pw=min(U.w-14,330)
      local lines={}
      for _,s in ipairs(l) do for _,q in ipairs(wrap(s,pw-34)) do lines[#lines+1]=q end lines[#lines+1]='' end
      local ph=44+#lines*10
      local x,y=floor((U.w-pw)/2),floor((U.h-ph)/2)
      paper(x,y,pw,ph)
      write(l.title,x+16,y+10)
      color('8a3a2a') g.rectangle('fill',x+16,y+22,min(pw-40,width(l.title)),1)
      for i,s in ipairs(lines) do write(s,x+17,y+17+i*10) end
      -- The seal: a white gull on black wax.
      color('5a1a18') g.circle('fill',x+pw-24,y+ph-21,11) color('1c1a26') g.circle('fill',x+pw-24,y+ph-22,10) color('f4f0e4') g.setLineWidth(2) g.line(x+pw-31,y+ph-25,x+pw-27,y+ph-21,x+pw-24,y+ph-24,x+pw-21,y+ph-21,x+pw-17,y+ph-25) g.setLineWidth(1)
      hint('b','Close',x+9,y+ph-14)
    end}
  end
  -- A person and a choice.
  make.captain_choice=function(o)
    local n=1
    return {press=function(b)
      if b=='up' then n=(n-2)%#o.rows+1 G.sound('move') elseif b=='down' then n=n%#o.rows+1 G.sound('move')
      elseif b=='a' then local r=o.rows[n] U.close() r.fn() elseif b=='b' and not o.must then U.close() end
      return true
    end,draw=function()
      local pw=min(U.w-12,360)
      local l=wrap(o.text,pw-24)
      local ph=30+#l*11+#o.rows*13+6
      local x,y=floor((U.w-pw)/2),U.h-ph-8
      panel(x,y,pw,ph) text(o.who,x+9,y+6,gold)
      for i,s in ipairs(l) do text(s,x+12,y+8+i*11,'f0e8f8') end
      for i,r in ipairs(o.rows) do
        local ry=y+12+#l*11+i*13
        if i==n then color('ffdb87',.22) g.rectangle('fill',x+7,ry-2,pw-14,13) end
        text(r.text,x+16,ry,i==n and white or dim) if r.right then text(r.right,x+pw-12,ry,gold,'r') end
      end
      hint('a','Choose',x+pw-60,y+5)
    end}
  end
  make.captain_fate=function()
    if flags().captain_won then return end
    return make.captain_choice{must=true,who='Red Orla Marr',text='She kneels on her own deck, and the green bird sits on the rail. "Sixteen years, and never a scratch on her. Do it, or do not. Only leave me no long speech."',rows={
      {text='Spare her. She leaves the sea to you.',fn=function() P.win('spared') end},
      {text='End it here.',fn=function() P.win('killed') end}}}
  end
  -- The old sailor in the inn.
  make.captain_salt=function(m)
    local f=flags()
    local function say(l,done) G.open('say',{who=m.name,text=l,done=done}) end
    local rows={{text='Ask about the Black Gull',fn=function() say(f.captain_won and {'You sail her now? Listen, I knew each plank of that ship.','Give her a dry sail and a kind word. In that order.'} or {'She lies in Marrow Cove, behind a wall of ship wood. Red Orla Marr calls it home.','The gate looks south, and a lookout sits above it. A deckhand only looks at the hat and the sash.','The captain looks at the face. Do not stand near her for long.'}) end}}
    if not f.captain_piece_3 then rows[#rows+1]={text='Ask for his part of the map',right='80',fn=function()
      G.open('captain_choice',{who=m.name,text='"A map? I use it below a short table leg. Eighty gold for the table, or win it from me at dice."',rows={{text='Pay 80 gold',right='80',fn=function() local h=G.hero if h.gold<80 then G.say('You need 80 gold.',bad) G.sound('deny') return end h.gold=h.gold-80 G.sound('coin') P.piece(3) end},{text='Play for it',fn=function() G.open('captain_dice',{who=m.name,mob=m,map=true}) end},{text='Later',fn=function() end}}})
    end} end
    rows[#rows+1]={text='Play dice',fn=function() G.open('captain_dice',{who=m.name,mob=m,map=not f.captain_piece_3}) end}
    rows[#rows+1]={text='Trade',fn=function() G.open('shop',{mob=m,role='salt'}) end}
    rows[#rows+1]={text='Leave',fn=function() end}
    return make.captain_choice{who=m.name,text=pick(X.talk.salt),rows=rows}
  end
  -- The crew of the hero.
  local roles={['Ysolde Vane']={'Navigator','With her on board, the ship sails 10 percent faster.'},['Dorran Flint']={'Gunner','The cannons load a third faster.'},['Pip Barrowby']={'Cook','His soup heals you slowly while you are on board.'}}
  local function crewRows(s)
    local l={}
    local cost,n=P.wages(s)
    local mood,days=P.mood()
    if n>0 then l[1]={text=days==0 and 'The crew has its pay' or 'Pay the crew',right=days>0 and ''..cost or nil,rc=G.hero.gold>=cost and gold or red,c=days==0 and dim or nil,id='pay',lines={{'Pay the crew',white},{'Each of them wants '..P.WAGE..' gold a day.'},{days==0 and 'Nobody waits for gold today.' or 'They wait for the gold of '..days..(days==1 and ' day.' or ' days.'),days>3 and red or nil},{mood=='glad' and 'The crew is in a good mood.' or mood=='sour' and 'The crew grumbles.' or 'The crew works slowly without pay.',mood=='glad' and green or red}}} end
    for _,m in ipairs(s.crew) do if m.npc then local r=roles[m.npc.name] or {'Sailor',''} l[#l+1]={text=m.npc.name,right=r[1],rc=dim,mob=m,lines={{m.npc.name,white},{r[1],gold},{r[2]}}} end end
    return l
  end
  make.captain_crew=function(s)
    local w={title='Crew of the '..s.name,width=310,height=150,split=.46,empty='Nobody serves on this ship.'}
    w.status=function() return G.hero.gold..' gold' end
    w.rows=function() return crewRows(s) end
    w.detail=function(r) return r.lines end
    w.hints=function(r) return {{'a',r and r.id=='pay' and 'Pay' or 'Talk'},{'b','Close'}} end
    w.act=function(r,b) if b~='a' then return end if r.id=='pay' then if not P.pay(s) then G.sound('move') end elseif r.mob then G.speak(r.mob,pick(X.talk[r.mob.talk] or X.talk.gull)) G.sound('move') return 'close' end end
    return w
  end
  local cabin=make.cabin
  if cabin then make.cabin=function(s)
    local w=cabin(s)
    if s.style~='gull' then return w end
    local rows,act=w.rows,w.act
    w.rows=function(...) local l=rows(...) local mood,n=P.mood() l[#l+1]={text='Crew',right=mood=='glad' and 'Glad' or mood=='sour' and 'Sour' or 'Angry',rc=mood=='glad' and green or red,id='crew',lines={{'The crew',white},{'Pay and talk.'},{n>0 and 'They wait for the gold of '..n..(n==1 and ' day.' or ' days.') or 'They have their pay.'}}} return l end
    w.act=function(r,b,...) if r.id=='crew' then if b=='a' then G.open('captain_crew',s) end return end return act(r,b,...) end
    return w
  end end
  -- The shipwright looks after a ship at the pier, and Red Orla sells secrets.
  local shop=make.shop
  local secrets={'Keelbreak lies east of the pier of Gullhaven. My first ship lies there too.','The mate on Saltbone Rock wants forty gold. I owe it to him. You could pay.','Six candles burn on Candle Key. We never paid the seventh man, so he took his candle home.','A gunner cannot turn while he aims. Walk around him.','The kelp hides more than fish. Look for a bottle at each shore.'}
  make.shop=function(arg)
    local w=shop(arg)
    if arg.role~='boat' and arg.role~='captain' then return w end
    local extra=arg.role=='boat' and 'Harbour' or 'Secrets'
    local tab=#w.tabs+1
    w.tabs[tab]=extra
    local rows,act,hints=w.rows,w.act,w.hints
    local function mine() local s=S.mine(true) local h=G.hero return s,s and (s.x-h.x)^2+(s.y-h.y)^2<26^2 end
    w.rows=function(q,t)
      if t~=tab then return rows(q,t) end
      local l={}
      if extra=='Harbour' then
        local s,near=mine()
        local f=flags()
        if f.captain_sunk then
          l[1]={text='Raise the '..(f.captain_sunk_name or 'Black Gull'),right=''..P.RAISE,rc=G.hero.gold>=P.RAISE and gold or red,job='raise',cost=P.RAISE,lines={{'Raise the '..(f.captain_sunk_name or 'Black Gull'),white},{'Divers bring her up from the ground of the sea. Her sea chest is empty.'}}}
          if not s then return l end
        end
        if not s then return {{text='No ship of yours lies here',c=dim,lines={{'You have no large ship.',white},{'A ship with a deck needs a captain first. They say that one lies at Pearl Cay.'}}}} end
        local cost=ceil((s.max-s.hp)*1.4)
        if near then
          l[#l+1]={text='Repair the hull',right=cost>0 and ''..cost or 'Sound',rc=G.hero.gold>=cost and gold or red,ship=s,job='mend',cost=cost,lines={{'Repair the '..s.name,white},{'Hull '..ceil(s.hp)..' of '..s.max..'.'},{'The work takes one night of the crew, and you do not wait for it.'}}}
          if not f.captain_hull then l[#l+1]={text='Oak for the hull',right='900',rc=G.hero.gold>=900 and gold or red,ship=s,job='oak',cost=900,lines={{'Oak for the hull',white},{'New ribs make the ship stronger by 80 for good.'}}} end
        end
        l[#l+1]={text='Bring the '..s.name..' here',right='',ship=s,job='call',cost=0,lines={{'Bring the '..s.name,white},{'Her place at this pier is free.'}}}
        -- A member of the crew who fell in a fight waits in this harbour again.
        if s.style=='gull' and f.captain_won then
          local on=mates(s)
          for n,q in ipairs(P.crewmen) do if not on[q.bit] and (n>1 or f.captain_free) then l[#l+1]={text='Hire '..q.name,right=''..P.HIRE,rc=G.hero.gold>=P.HIRE and gold or red,ship=s,job='hire',n=n,cost=P.HIRE,lines={{q.name..', '..q.title,white},{'Waits at the pier and wants a place on the '..s.name..'.'}}} end end
        end
        return l
      end
      l[1]={text='Buy a chart',right='160',rc=G.hero.gold>=160 and gold or red,job='chart',cost=160,lines={{'A chart of the crew',white},{'One dig place that you do not know yet.'}}}
      l[2]={text='Hear a secret',right='5',rc=gold,job='secret',cost=5,lines={{'Hear a secret',white},{'She tells it with a grin.'}}}
      return l
    end
    w.hints=function(r) if w.tab==tab then return {{'a','Pay'},{'b','Close'}} end return type(hints)=='function' and hints(r) or hints end
    w.act=function(r,b,...)
      if w.tab~=tab then return act(r,b,...) end
      if b~='a' or not r.job then return end
      local h=G.hero
      if h.gold<r.cost then G.say('You need '..r.cost..' gold.',red) G.sound('deny') return end
      local s=r.ship
      if r.job=='mend' then if s.hp>=s.max then G.say('The hull is sound.') return end h.gold=h.gold-r.cost S.mend(s,s.max) s.burn=0 G.sound('chop') G.say('The shipwright closes each hole.',green)
      elseif r.job=='oak' then h.gold=h.gold-r.cost flags().captain_hull=true s.max=s.max+80 S.mend(s,80) G.sound('chop') G.say('New oak ribs hold the hull.',green)
      elseif r.job=='raise' then
        local q=P.salvage()
        if not q then G.say('A ship blocks the harbour. Try it later.',red) return end
        h.gold=h.gold-r.cost G.sound('triumph') U.close() M.do_.hail{ship=q}
        return
      elseif r.job=='hire' then if P.sign(s,r.n) then h.gold=h.gold-r.cost G.sound('coin') G.say(P.crewmen[r.n].name..' goes aboard.',green) end
      elseif r.job=='call' then U.close() M.do_.hail{ship=s} return
      elseif r.job=='chart' then if P.chart() then h.gold=h.gold-r.cost G.sound('coin') else G.say('She has no other chart.',red) end
      elseif r.job=='secret' then h.gold=h.gold-5 G.sound('coin') G.open('say',{who='Red Orla Marr',text={pick(secrets)}}) end
    end
    return w
  end
  -- The dice.
  local pips={{{0,0}},{{-1,-1},{1,1}},{{-1,-1},{0,0},{1,1}},{{-1,-1},{1,-1},{-1,1},{1,1}},{{-1,-1},{1,-1},{0,0},{-1,1},{1,1}},{{-1,-1},{1,-1},{-1,0},{1,0},{-1,1},{1,1}}}
  local function die(x,y,n,held,spin,back)
    g.push() g.translate(x,y+(spin and -math.abs(sin(spin*9))*9 or 0)) if spin then g.rotate(sin(spin*13)*.7) end
    color('1c1018',.5) g.rectangle('fill',-9,-7,20,20,3)
    color(back and '9a5a4a' or 'c8b890') g.rectangle('fill',-11,-11,22,22,3) color(back and 'c87a62' or 'f8f0dc') g.rectangle('fill',-11,-11,21,20,3)
    color(back and 'fff3ce' or '2a1a20') for _,p in ipairs(pips[n]) do g.circle('fill',p[1]*6-.5,p[2]*6-1,2) end
    if held then color('ffdb87') g.setLineWidth(2) g.rectangle('line',-13,-13,26,26,4) g.setLineWidth(1) end
    g.pop()
  end
  make.captain_dice=function(o)
    local bets={10,25,50}
    local w={n=1,stage='bet',cur=1,t=0,mine={1,3,5},his={2,4,6},keep={},line='Three dice. You may throw some of them again, once.'}
    P.table=w
    local function throw(d,k) for i=1,3 do if not k[i] then d[i]=rnd(6) end end w.spin,w.free=.55,k G.sound('captain_dice') end
    local function pay()
      local a,b=P.score(w.mine),P.score(w.his)
      local h,bet=G.hero,w.bet
      if a>b then
        w.line=a>100 and 'Three of a kind. The table goes quiet.' or 'You win.'
        w.won=true
        if bet>0 then h.gold=h.gold+bet*2 G.sound('coin') end
        flags().captain_dice=(flags().captain_dice or 0)+1
        if o.map and not flags().captain_piece_3 then w.gives=true w.line='You win his part of the map.' end
      elseif a==b then w.line='Equal. Everybody takes the gold back.' h.gold=h.gold+bet
      else w.line=b>100 and 'Three of a kind. He grins.' or 'You lose.' G.sound('deny') end
      w.stage='done'
    end
    w.press=function(b)
      if w.spin then return true end
      if w.stage=='bet' then
        if b=='left' or b=='right' then w.n=(w.n-1+(b=='left' and -1 or 1))%#bets+1 G.sound('move')
        elseif b=='a' then
          local bet=bets[w.n]
          if G.hero.gold<bet then G.say('You need '..bet..' gold.',bad) G.sound('deny') return true end
          G.hero.gold=G.hero.gold-bet w.bet,w.won=bet,nil
          w.keep={} throw(w.his,{}) throw(w.mine,{}) w.stage='mine' w.cur=1 w.line='Keep the dice that you like. Then throw the others.'
        elseif b=='b' then U.close() end
      elseif w.stage=='mine' then
        if b=='left' or b=='right' then w.cur=(w.cur-1+(b=='left' and -1 or 1))%4+1 G.sound('move')
        elseif b=='x' or b=='a' and w.cur<4 then if w.cur<4 then w.keep[w.cur]=not w.keep[w.cur] or nil G.sound('move') end
        elseif b=='a' then
          local n=0 for i=1,3 do if w.keep[i] then n=n+1 end end
          if n<3 then throw(w.mine,w.keep) end
          w.stage='his' w.t=.9 w.line='He looks at his dice.'
        elseif b=='y' then w.stage='his' w.t=.6 end
      elseif w.stage=='done' then
        if b=='a' or b=='b' then
          if w.gives then U.close() P.piece(3) return true end
          if b=='b' then U.close() else w.stage='bet' w.line='Again?' end
        end
      end
      return true
    end
    w.lively=0
    w.update=function(dt)
      if w.spin then w.spin=w.spin-dt if w.spin<=0 then w.spin=nil end return end
      if w.stage=='his' then
        w.t=w.t-dt
        if w.t<=0 then
          if not w.again then
            w.again=true
            local k=P.keeps(w.his)
            local a=P.score(w.mine)
            if P.score(w.his)<=a then for i=1,3 do if a>100 then k[i]=false end end throw(w.his,k) w.hisFree=k w.t=.8 return end
            w.t=.3
          else w.again=nil pay() end
        end
      end
    end
    w.draw=function()
      local pw,ph=min(U.w-12,300),172
      local x,y=floor((U.w-pw)/2),floor((U.h-ph)/2)
      panel(x,y,pw,ph)
      text('Dice with '..o.who,x+9,y+6,gold) text(G.hero.gold..' gold',x+pw-9,y+6,'d8cce4','r')
      -- The lid of the barrel.
      color('3a2418') g.ellipse('fill',x+pw/2,y+77,112,50) color('7a5236') g.ellipse('fill',x+pw/2,y+75,110,48) color('8f6544') g.ellipse('fill',x+pw/2,y+74,104,44)
      color('6a4630') for k=-2,2 do g.rectangle('fill',x+pw/2-100,y+74+k*16,200,1) end
      for i=1,3 do
        die(x+pw/2-44+(i-1)*44,y+53,w.his[i],nil,w.spin and not (w.stage=='mine' and w.bet==nil) and (w.stage~='his' or w.again) and (not (w.stage=='his') or not (w.hisFree and w.hisFree[i])) and w.spin or nil,true)
        die(x+pw/2-44+(i-1)*44,y+95,w.mine[i],w.keep[i] and w.stage~='bet',w.spin and w.stage~='his' and not w.keep[i] and w.spin or w.spin and w.stage=='his' and not w.again and not w.keep[i] and w.spin or nil)
        if w.stage=='mine' and w.cur==i and not w.spin then color('ffdb87') g.polygon('fill',x+pw/2-48+(i-1)*44,y+120,x+pw/2-40+(i-1)*44,y+120,x+pw/2-44+(i-1)*44,y+114) end
      end
      local function points(d) local n=P.score(d) return n>100 and 'Three!' or ''..n end
      if w.stage~='bet' and not w.spin then text(points(w.his),x+pw/2+96,y+48,'ffb0a0','r') text(points(w.mine),x+pw/2+96,y+90,white,'r') end
      text(w.line,x+pw/2,y+131,w.stage=='done' and (w.won and green or red) or white,'c')
      local hy=y+ph-14
      if w.stage=='bet' then text('Bet  < '..bets[w.n]..' gold >',x+pw/2,y+143,gold,'c') hint('b','Leave',hint('a','Throw',x+9,hy),hy)
      elseif w.stage=='mine' then
        text('Throw',x+pw/2+66,y+143,w.cur==4 and gold or dim,'l') if w.cur==4 then color('ffdb87') g.polygon('fill',x+pw/2+58,y+144,x+pw/2+58,y+151,x+pw/2+63,y+147.5) end
        hint('y','Keep all',hint('a',w.cur==4 and 'Throw the rest' or w.keep[w.cur] and 'Let go' or 'Keep',x+9,hy),hy)
      elseif w.stage=='done' then hint('b','Leave',hint('a',w.gives and 'Take it' or 'Again',x+9,hy),hy) end
    end
    return w
  end
  -- The great name of the ship, when the hero takes her wheel for the first time.
  local hud=U.hud
  function U.hud(...)
    hud(...)
    local b=P.banner
    if not b then return end
    local t=G.time-b.t
    if t>4 or t<0 then P.banner=nil return end
    local a=min(1,4-t,t*2)
    g.push() g.scale(3) text(b.name,U.w/6,17,'ffe8a0','c',a) g.pop()
    text(b.line,U.w/2,88,'ffd8c8','c',a)
  end
  -- The trail on the map. The cross of a chart stays a riddle, so the map does not show it.
  local goals=U.goals
  function U.goals(...)
    local l=goals(...)
    local f,h=flags(),G.hero
    if P.chartOf(h.dig) then for i=#l,1,-1 do if l[i].name=='Treasure' then table.remove(l,i) end end end
    if raid then l[#l+1]={x=town.landing[1][1],y=town.landing[1][2],name='The raid',c='ff6a5a'} end
    if G.count('town_goods')>0 then for _,p in ipairs(PL.people) do if p.role=='goods' and p.town==gulls() then l[#l+1]={x=p.x,y=p.y,name='Bring back the goods',c=green} end end end
    if f.captain_sunk then for _,p in ipairs(PL.people) do if p.role=='boat' and p.town==gulls() then l[#l+1]={x=p.x,y=p.y,name='Raise your ship',c=green} end end end
    if f.captain_won then return l end
    if f.captain_map or (f.captain_goods or 0)>0 and f.captain_seen then l[#l+1]={x=475,y=460,name='Marrow Cove',c='ff9a5a'}
    elseif f.captain_letter then
      if not f.captain_piece_2 then l[#l+1]={x=islets.keelbreak.x,y=islets.keelbreak.y,name='The wreck of Keelbreak',c='ff9a5a'} end
      if not f.captain_piece_3 then l[#l+1]={x=370.5,y=386.5,name='Barnaby Reef',c='ff9a5a'} end
    end
    return l
  end
end

-- Trial scenes ------------------------------------------------------------------------------------------
function P.trial(T)
  T.scene('ship','two ships side by side, and 14 people fight on the decks',function()
    T.go(476.4,430) T.alone() T.hour(15)
    S.clear()
    local a=S.new('pirate',500,420,{a=0,name='Black Gull',style='gull',crew={'orla_marr','pirate_gunner','pirate_deckhand','pirate_deckhand','pirate_deckhand','pirate_deckhand','pirate_bosun'}})
    local b=S.new('own',500,425,{a=0,mine=true,name='Sea Briar',style='own'})
    if not a or not b then return function() end end
    for i=1,6 do local q=names[(i-1)%3+1] S.hire(b,{role='sailor',talk='gull',name=q.name,look=q.look}) end
    S.aboard(b,G.hero,0,0)
    S.board(a,b)
    P.orla=nil
    return function(t) G.hero.hp=G.hero.max for _,m in ipairs(G.mobs) do if m.ship then m.hp=m.max end end end
  end)
  T.scene('cove','the camp of the pirates at its fire',function()
    T.go(475,451) T.hour(20)
    G.hero.gear.head=G.item('tricorn') G.hero.gear.cloak=G.item('pirate_sash') G.recalc()
    return function() end
  end)
  T.scene('landing','a raid on Gullhaven',function()
    T.go(408,404) T.hour(17)
    P.raid()
    return function() G.hero.hp=G.hero.max end
  end)
end
return P
