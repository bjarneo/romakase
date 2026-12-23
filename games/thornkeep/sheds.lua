-- What a blow knocks from a body: drops of blood, chips of stone, splinters and leaves, bones, slime, sparks, ice or mist.
-- The field sheds in the row of a creature names its kind. sheds={'slime',0x6a8a78} also gives the colour.
-- A creature without the field takes the kind of its body plan or of its nature. A pack can add kinds and plans to the lists.
local ffi=require 'ffi'
local S={}
local min,max,floor,cos=math.min,math.max,math.floor,math.cos
local rnd=math.random
-- A piece is a row of numbers in one small block of memory. A large fight moves 220 of them in each frame, and the tables of Lua
-- would need ten times the memory. form is 0 for a plain particle, down is 1 for a piece on the ground, and slim is 0 for a normal leaf.
ffi.cdef 'typedef struct { double x,y,z,vx,vy,vz,t,life,fall,a,r,g,b,size,floor,stay,slim,spin,turn; int32_t form,down; } tk_piece;'
S.piece=ffi.typeof 'tk_piece'
-- The forms of a piece. render.lua draws them.
local DROP,CHIP,SPLINTER,LEAF,MIST,SPARK=1,2,3,4,5,6
S.forms={drop=DROP,chip=CHIP,splinter=SPLINTER,leaf=LEAF,mist=MIST,spark=SPARK}
-- How each form flies. power is its speed in tiles per second, up and fall are in pixels per second, and stay is the time on the ground.
-- A part of a kind can have the same fields with other values, high for a place above the blow, and slim for a narrow leaf.
local flight={
  [DROP]={power=3.5,up=76,fall=310,life=.9,stay=.7},[CHIP]={power=3.9,up=90,fall=370,life=1.1,stay=.9},
  [SPLINTER]={power=3.9,up=90,fall=350,life=1.1,stay=.9},[LEAF]={power=2.6,up=40,fall=60,life=1.9,stay=.6},
  [MIST]={power=1,up=14,fall=-6,life=.8,stay=0},[SPARK]={power=5.2,up=106,fall=90,life=.55,stay=0}}
-- Each kind is a list of parts: the form, its share of the pieces, the largest size in pixels and the colours.
-- A small number is a part of the colour of the body: 1 is the colour, 1.3 is lighter and .7 is darker. A part with leaf uses the colour
-- of the leaves in the look, and leaf is the colour of a look that names none.
S.kinds={
  blood={{DROP,5,2.1,{0xc81e2c,0xa8141f,0x8a0f1c}},{DROP,2,3,{0xb01824},power=2.4}},
  -- The blood of a creature of fire glows and throws sparks.
  fire={{DROP,3,2.4,{0xf0601c,0xd8381a,0xffa030}},{SPARK,5,1.4,{0xffe08a,0xffb03c,0xff7a24}}},
  -- The blood of a creature of frost freezes at once.
  frost={{DROP,2,2,{0xb8303e,0x8f2433}},{CHIP,4,3.4,{0xe8f8ff,0xaee2f8,0x7cc4e8}},{MIST,1,.5,{0xd4eefc}}},
  stone={{CHIP,6,4.4,{1.35,1,.72}},{MIST,2,.7,{1.3}}},
  ember={{CHIP,4,4.2,{1.3,.9}},{SPARK,5,1.5,{0xffe49a,0xffb03c,0xf06a24}}},
  ice={{CHIP,6,4.6,{0xf4fcff,0xbfe8fb,0x86c8ea}},{MIST,2,.7,{0xd0ecfa}}},
  wood={{SPLINTER,4,3.6,{0xe0bc84,0xb88a54,0x7a5636}},{LEAF,4,3.2,{1.25,1,.8},high=20,leaf=0x6f9a40}},
  bone={{CHIP,3,3.4,{0xf4ead0,0xd8caa4,0xb4a47e}},{SPLINTER,2,2.6,{0xf0e4c4,0xcabb94}},{MIST,1,.45,{0xcfc4a8}}},
  mist={{MIST,5,.5,{1.25,1,1.5},power=2.4,up=26,fall=-30,life=1},{SPARK,3,1,{0xe8f8ff},power=2.7,up=58,fall=-20}},
  -- The dark mist of a cursed body, with the red light that holds it together.
  shade={{MIST,4,.6,{0x4a3c66,0x2c2440,0x6a4a7a},power=2,up=24,fall=-26,life=1.1},{SPARK,3,1.3,{0xff5a74,0xff9aa8,0xd02c4c}}},
  -- The gloom of the deep: a violet mist with pale sparks.
  gloom={{MIST,4,.6,{0x3c2a78,0x241a4c,0x5a3c9a},power=2.2,up=24,fall=-26,life=1.1},{SPARK,4,1.4,{0xe0b8ff,0xb07cff,0x8a5cf0}}},
  ichor={{DROP,5,2.7,{0x9ad83c,0x6cac24,0xc4ee7a},stay=.9}},
  ink={{DROP,5,2.9,{0x2c3c6e,0x44588e,0x1c2448},stay=.9}},
  slime={{DROP,4,3.6,{1,1.25,.75},stay=1.1},{DROP,3,1.9,{1.4,1.1},power=4.4,up=100}},
  -- A blow on a bird takes a feather with it.
  feather={{DROP,4,1.8,{0xc81e2c,0xa8141f}},{LEAF,3,3.6,{1.2,1,.8},slim=.42}},
  light={{SPARK,5,1.6,{0xffffff,1.3,1},power=3.4,up=44,fall=-30,life=.8},{MIST,2,.5,{1.2}}},
  metal={{SPARK,5,1.4,{0xfff4d0,0xffd070,0xdfe8fa},power=6,up=86,fall=210,life=.4}}}
-- The kind of each body plan. A plan that is not here has blood.
S.of={slime='slime',spider='ichor',ghost='mist',treant='wood',wisp='light',bird='feather',gryphon='feather',arm='ink',dome='ink'}
local none={}
-- The colour of a body when neither its row nor its look gives one.
local plain=0x8a8a92
-- Return the name of the kind of a creature, the colour of its body and the colour of its leaves.
function S.kind(c,look)
  local o,plan,own=look and look.o or none,look and look.model,c.sheds
  local kind,color=own,o.c or o.skin or plain
  if type(own)=='table' then kind,color=own[1],own[2] or color end
  if kind then return kind,color,o.leaf end
  if c.stone or plan=='golem' then kind=c.fire and 'ember' or c.cold and 'ice' or 'stone'
  elseif S.of[plan] then kind=S.of[plan]
  elseif c.ghost then kind='mist'
  elseif c.cold then kind=c.dead and 'ice' or 'frost'
  elseif c.dead then kind='bone'
  else kind=c.fire and 'fire' or 'blood' end
  return kind,color,o.leaf
end
-- Make the parts of a kind with their colours in red, green and blue.
local function parts(kind,color,leaf)
  local l={all=0}
  for i,q in ipairs(assert(S.kinds[kind],kind)) do
    local p={form=q[1],share=q[2],size=q[3],colors={}}
    for k,v in pairs(flight[p.form]) do p[k]=q[k] or v end
    p.high,p.slim=q.high or 0,q.slim
    for j,v in ipairs(q[4]) do
      local c,k=v,1
      if v<8 then c,k=q.leaf and (leaf or q.leaf) or color,v end
      p.colors[j]={min(255,floor(c/65536)*k),min(255,floor(c/256)%256*k),min(255,c%256*k)}
    end
    l[i],l.all=p,l.all+p.share
  end
  return l
end
-- Each kind of creature keeps its list. The hero and all others without a row have blood.
local made=setmetatable({},{__mode='k'})
local blood=parts('blood',plain)
S.metal=parts('metal',plain)
function S.parts(m)
  local c=m.def
  if not c then return blood end
  local l=made[c]
  if not l then l=parts(S.kind(c,type(m.look)=='table' and m.look or nil)) made[c]=l end
  return l
end
-- A part for G.burst, such as the splinters of a tree that the hero fells.
function S.part(form,size)
  local p={form=S.forms[form],size=size}
  for k,v in pairs(flight[p.form]) do p[k]=v end
  return p
end
-- Choose a part by its share, and one of its colours.
function S.pick(l)
  local r=rnd()*l.all
  for i=1,#l do
    local p=l[i]
    r=r-p.share
    if r<=0 or i==#l then return p,p.colors[rnd(#p.colors)] end
  end
end
-- Give a new piece its form. ground is the height of the land below it.
function S.shape(p,o,ground)
  p.form,p.floor,p.stay,p.slim=o.form,ground,o.stay or 0,o.slim or 0
  p.size=(o.size or 2)*(.55+.45*rnd())
  p.spin,p.turn=rnd()*6.283,(rnd()-.5)*26
  -- Mist grows out of nothing. The other pieces show from their first frame.
  p.a=p.form==MIST and 0 or 255
end
-- Move a piece. Drops, chips and splinters fall to the ground and stay there for a moment. full=true shortens this time in a large fight.
function S.move(p,dt,full)
  local form,left=p.form,p.life-p.t
  local k=max(0,1-(form==SPARK and 3.4 or 2.2)*dt)
  p.vx,p.vy=p.vx*k,p.vy*k
  if form==MIST then p.a=125*min(1,p.t*14)*min(1,left/p.life*1.4) return end
  p.spin=p.spin+p.turn*dt
  p.a=255*min(1,left*(form==SPARK and 6 or 4))
  if form==SPARK then return end
  if form==LEAF and p.vz<-16 then
    -- A leaf sinks slowly and swings from side to side.
    local side=cos(p.t*5+p.turn)*3*dt
    p.vx,p.vy,p.vz=p.vx+side,p.vy-side,-16
  end
  if p.down>0 or p.vz>=0 or p.z>p.floor then return end
  p.z=p.floor
  -- A hard piece jumps once more.
  if (form==CHIP or form==SPLINTER) and p.vz<-70 then p.vz,p.vx,p.vy,p.turn=-.34*p.vz,p.vx*.6,p.vy*.6,p.turn*.6 return end
  p.down,p.vx,p.vy,p.vz,p.fall,p.turn=1,0,0,0,0,0
  p.life=p.t+p.stay*(full and .3 or .6+.6*rnd())
end
return S
