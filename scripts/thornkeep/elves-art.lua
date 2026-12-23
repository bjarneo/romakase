-- The sprites of the pack elves: beds and saplings, the watch lamps, the snare, the lectern, the nest in the stable, and the icons.
-- scripts/thornkeep/elves.lua gives these functions to the art script. The brushes come from the pack alvey.
local A={}
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local S=require 'sculpt'
local Isle=dofile('scripts/thornkeep/alvey-art.lua')
local B,ramps=Isle.brushes,Isle.colours
local hash=B.hash
local bark,pale,gold,green,moss,silver=ramps.bark,ramps.pale,ramps.gold,ramps.green,ramps.moss,ramps.silver

-- x goes to the right of the picture and y goes away from the viewer, unless the picture turns itself.
local function small(k,name,w,h,foot,fn,rim)
  local s=S.new(w*2,h*2,w,(h-foot)*2)
  S.clear(s) S.face(s,-pi/2)
  s.k,s.density=2,2
  fn(s)
  B.rim(s,rim or .6)
  k.keep(name,s)
end
-- The place of a point of the model on the surface.
local function spot(s,x,y,z) return s.ox+(y*s.ca-x*s.sa)*2,s.oy+((x*s.ca+y*s.sa)*.5-z*.866)*2 end

local function beds(k)
  local soil=B.ramp(0x1c1210,0x33211a,0x4e3324,0x6e4a31,0x8e6442,0xb08656)
  -- A ring of white pebbles around dark earth.
  local function earth(s,seed)
    for r=0,13,.3 do for i=0,floor(r*22)+2 do
      local a=i/(floor(r*22)+2)*2*pi
      local lump=hash(floor(cos(a)*r*1.3),floor(sin(a)*r*1.3),seed)
      B.point(s,cos(a)*r,sin(a)*r,2.2*(1-(r/13)^2)+lump*.5,-20,soil(.36+.34*lump-.16*sin(a)*r/13+(hash(i,floor(r*3),seed)-.5)*.2))
    end end
    for i=0,13 do local a=i/14*2*pi+hash(i,2,seed)*.2 local r=1.5+hash(i,3,seed)*.8 S.egg(s,cos(a)*13.4,sin(a)*13.4,.9,r,r,r*.7,i%3==0 and 0xd2cdc0 or i%3==1 and 0xece8dc or 0xb4aea2) end
  end
  for v=1,2 do small(k,'seedbed_'..v,40,36,11,function(s)
    earth(s,v)
    -- A stick marks the bed.
    S.limb(s,-3,-3,1,-3.6,-3.2,17,.7,.5,0xb08656)
    local c=v==1 and 0xd8b04a or 0x7ab090
    S.tri(s,{-3.4,-3.2,16.8},{-3.2,-3.2,10.4},{5,-3,12.8},c,nil,true) S.limb(s,-3.4,-3.4,16.6,5,-3.2,12.8,.35,.2,0xf6ecc8,true)
  end) end
  small(k,'seedling',40,40,11,function(s)
    earth(s,3)
    B.bark(s,B.smooth({{0,0,1,.9},{.4,0,8,.7},{-.3,0,15,.45}},5),{ramp=pale,seed=2,rib=.4})
    for i=0,8 do
      local x,y=spot(s,-.2+(i%2)*.5,0,5+i*1.25)
      local side=i%2==0 and -1 or 1
      B.blade(s,x,y,side>0 and -.5-i*.05 or pi+.5+i*.05,9-i*.4,3.6,i%3==0 and gold or green,.66+.03*i,i)
    end
    local x,y=spot(s,-.3,0,16) B.blade(s,x,y,-pi/2,9,3.4,gold,.8,3)
  end)
  for v=1,2 do small(k,'younglinden_'..v,56,76,10,function(s)
    for i=0,9 do local a=i/10*2*pi local r=1.3+hash(i,3,v)*.6 S.egg(s,cos(a)*10,sin(a)*10,.8,r,r,r*.7,i%2==0 and 0xd2cdc0 or 0xece8dc) end
    B.bark(s,B.smooth({{0,0,0,2.7},{v==1 and .6 or -.6,0,5,1.8},{v==1 and 1.1 or -1.1,0,14,1.4},{0,0,24,1.1},{0,0,32,.7}},8),{ramp=pale,seed=v+4,rib=4})
    for i=0,3 do local a=i*pi/2+.5 B.bark(s,B.smooth({{cos(a)*.8,sin(a)*.8,3.4,1.1},{cos(a)*2.6,sin(a)*2.6,1,.8},{cos(a)*4.4,sin(a)*4.4,.2,.4}},4),{ramp=pale,seed=v+i,rib=3}) end
    for i=1,2 do local d=i*2-3 B.bark(s,B.smooth({{0,0,16+i*2,.9},{d*3,0,23,.7},{d*5.4,0,29+i,.4}},5),{ramp=pale,seed=v+i,rib=3}) end
    local all={}
    for i,c in ipairs(v==1 and {{0,45,9,7,-.03},{-9,36,8,6},{9,37,8,6,-.03},{-1,33,10,6,.03},{3,27,6,4}} or {{-2,46,8,7,-.03},{8,40,8,6},{-9,37,8,6,-.03},{1,34,10,6,.03},{-4,27,6,4}}) do all[i]={s.ox+c[1]*2,s.oy-c[2]*2,c[3]*2,c[4]*2,tone=c[5]} end
    B.leaves(s,all,{whole={s.ox,s.oy-38*2,19*2,15*2},ramps=function(i,n) return hash(i*.7,n,51)<.45 and green or gold end,ramp=gold,puff=5.5,many=2.6,seed=v*7})
  end) end
end

-- A lamp of the watch: a white stone with a bowl of glass that a branch holds. The lit one has a flame.
local function lamps(k)
  for _,lit in ipairs{false,true} do small(k,lit and 'watchlamp_lit' or 'watchlamp',30,56,8,function(s)
    S.face(s,math.rad(315))
    S.egg(s,0,0,1.4,7,7,2.4,0x8e8a80) S.box(s,0,0,2,8.6,8.6,4,0xc9c4b6,.3) S.box(s,0,0,6,6.4,6.4,3,0xded9cc,.8)
    for i=0,5 do local a=i*2.4 local x,y=spot(s,cos(a)*7,sin(a)*7,1) B.blade(s,x,y,-pi/2+(hash(i,1,3)-.5)*1.4,8,2.6,green,.5+.2*hash(i,2,3),i) end
    B.bark(s,B.smooth({{0,0,8,2.2},{-3,1,17,1.7},{-4.4,0,27,1.4},{-1,0,35,1.1},{4.6,0,36,.8}},8),{ramp=bark,seed=6,rib=.7,moss=moss,dry=.02})
    B.bark(s,B.smooth({{0,0,8,1.9},{3.6,-1,17,1.3},{5.4,0,24,.9}},6),{ramp=bark,seed=9,rib=.5})
    local c=lit and 0xffd678 or 0x6f97a8
    S.limb(s,4.6,0,36,4.6,0,33,.4,.4,0xd8b45a) S.egg(s,4.6,0,28.4,4.2,4.2,5,c,lit) S.egg(s,3.6,-1.4,30,1.6,1.4,2.2,lit and 0xfff6d0 or 0xbcd8e0,lit)
    S.egg(s,4.6,0,33,2.2,2.2,.9,0xd8b45a) S.egg(s,4.6,0,23.6,2.6,2.6,1.1,0xb8913e)
    if lit then S.limb(s,4.6,0,26,4.6,0,31,1.7,.2,0xffffff,true) end
  end) end
end

-- Roots from below that hold a leg. The stag stands behind it.
local function snare(k)
  small(k,'snare',48,34,13,function(s)
    S.face(s,math.rad(20))
    local dark=B.ramp(0x100a12,0x1e1420,0x33222e,0x4c323c,0x6a4850,0x8a6468)
    for i=0,6 do
      local a=i/7*2*pi+.4
      local r=9+hash(i,1,5)*7
      B.bark(s,B.smooth({{cos(a)*r,sin(a)*r,0,1.4},{cos(a+.5)*r*.8,sin(a+.5)*r*.8,5+hash(i,2,5)*7,1.9},{cos(a+1.2)*5,sin(a+1.2)*5,9+hash(i,3,5)*4,1.6},{cos(a+2)*3,sin(a+2)*3,4,1.1}},9),{ramp=dark,seed=i+3,rib=.9})
      local u=.5+hash(i,4,5)*.4
      S.limb(s,cos(a+.5)*r*.8,sin(a+.5)*r*.8,6+hash(i,2,5)*7,cos(a+.5)*r*(.8+u*.3),sin(a+.5)*r*(.8+u*.3),11+hash(i,2,5)*7,.7,.12,0x8a6468)
    end
    for i=0,5 do local a=i*1.1 S.ball(s,cos(a)*8,sin(a)*8,2+i%3*2.6,.7,0xb06aff,true) end
  end)
end

-- The lectern of the library. An open book as wide as a table lies on two roots, and its page shines a little.
local function lectern(k)
  small(k,'namebook',46,54,10,function(s)
    S.face(s,math.rad(315))
    for d=-1,1,2 do B.bark(s,B.smooth({{-1,d*8,0,2.6},{0,d*5,8,2},{0,d*2,15,1.9},{0,d*4,22,1.6},{1,d*8,25,1.1}},8),{ramp=bark,seed=5+d,rib=.8,moss=moss,dry=.02}) end
    S.box(s,0,0,22.6,13,22,1.6,0x8a6844,.5)
    -- The two halves of the book fall from the middle to the sides.
    for y=-11.4,11.4,.25 do for x=-7,7,.25 do
      local a=abs(y)/11.4
      local z=26.4+sin(min(1,a*1.25)*pi)*1.5-a*1.1
      local edge=abs(x)>6.4 or abs(y)>11
      if edge then B.point(s,x,y,z-1.2,0,96,58,38) B.point(s,x,y,z-.6,0,216,200,164) end
      local line=floor((x+7)/1.1)%2==0 and abs(y)>1.5 and abs(y)<9.6 and abs(x)<5.4 and hash(floor(y*2),floor(x+20),4)>.2
      local r,g,b=248,240,214
      if y>1.6 and x<-.6 and x>-5.6 then line=false if (x+3)^2+((y-5.4)*.8)^2<5 and hash(floor(x*2),floor(y*2),8)>.3 then r,g,b=108,150,196 end end
      if line then r,g,b=128,96,84 end
      if abs(y)<.5 then r,g,b=176,150,112 end
      B.point(s,x,y,z,0,r,g,b)
    end end
    -- A ribbon and a clasp of gold.
    S.limb(s,6.6,1.4,25.8,8,2,20,.8,.7,0x4f9a6a) S.limb(s,8,2,20,7.4,1.4,16.6,.7,.2,0x4f9a6a)
    for d=-1,1,2 do S.ball(s,6.6,d*10.6,25.6,1,0xe8c868) S.ball(s,-6.6,d*10.6,25.6,1,0xe8c868) end
    S.ball(s,1,8.8,28.6,1.3,0x9ae0ff,true)
  end)
end
-- A bed of hay and branches for a young beast.
local function nest(k)
  small(k,'foalnest',60,34,15,function(s)
    S.face(s,math.rad(10))
    for i=0,90 do
      local a=i*2.4 local r=20-hash(i,1,7)*4
      local b=a+.5+hash(i,2,7)*.4
      local z=2+hash(i,3,7)*6
      S.limb(s,cos(a)*r,sin(a)*r,z,cos(b)*r,sin(b)*r,z+hash(i,4,7)*3-1,.7,.5,({0xd8b45a,0xb89040,0x8a6844,0xe8cc7a,0x9a7650})[i%5+1])
    end
    for i=0,70 do local a,r=i*2.4,sqrt(i/70)*15 local b=hash(i,5,7)*6.3 S.limb(s,cos(a)*r,sin(a)*r,2.4,cos(a)*r+cos(b)*5,sin(a)*r+sin(b)*5,3,.5,.4,i%3==0 and 0xf0d88a or i%3==1 and 0xd8b45a or 0xc09a48) end
    for i=0,4 do local a=i*1.4+.4 S.limb(s,cos(a)*13,sin(a)*13,5,cos(a+.4)*17,sin(a+.4)*17,8,1.1,.2,i%2==0 and 0xdfdcd6 or 0x7a7775) end
  end)
end

local function icons(k)
  local C=require 'clothes'
  local function wear(name,part,o)
    for _,size in ipairs{32,48} do
      local q={} for key,v in pairs(o) do q[key]=v end
      k.keep('i_'..name..(size>32 and '_big' or ''),(C.picture(part,q,size)))
    end
  end
  wear('elf_gown','body',{armor='elfgown'}) wear('leaf_circlet','head',{helm='leafband'}) wear('leaf_cloak','mantle',{mantle='leafcloak'})
  k.arm('weapon','elven_bow','elf_bow') k.arm('weapon','leaf_blade') k.arm('weapon','moon_glaive')
  local function leaf(s,x,y,turn,long,wide,ramp,v,i) B.blade(s,s.ox+x*2,s.oy-y*2,turn,long*2,wide*2,ramp,v,i) end
  k.icon('leaf',function(s)
    S.face(s,0)
    -- A heart of gold with its veins and a stem.
    for j=-8,8,.25 do for i=-8,8,.25 do
      local y=j/6.7 local x=i/6.1
      local d=x*x+(y*1.02-.42*sqrt(abs(x)))^2
      if d<.86 then
        local vein=abs(x)<.05 or abs((abs(x)*1.15-y*.8)*5%1-.5)<.1
        B.point(s,0,i,j-1,2,gold(.6+.2*y-.16*x+(vein and .24 or 0)-(d>.74 and .2 or 0)))
      end
    end end
    S.limb(s,1,0,-6.6,1,2,-9,.6,.45,0xa87a1c)
  end,{grain=false})
  k.icon('sapling',function(s)
    S.face(s,0)
    S.egg(s,0,0,-4.6,3.6,3.6,2.8,0x6e4a31) S.limb(s,.4,-3.2,-3.2,.4,3.2,-3.2,.8,.8,0xc8b48a)
    S.limb(s,0,0,-2,0,.4,3.6,.6,.4,0xc8ae78)
    for i=0,5 do local d=i%2*2-1 leaf(s,.2*d,-.4+i*.95,d>0 and -.5 or pi+.5,4.6,2,i%3==0 and gold or green,.66+i*.03,i) end
    leaf(s,.3,4.4,-pi/2,3.6,1.9,gold,.85,8)
  end,{grain=false})
  k.icon('song_page',function(s)
    S.face(s,0)
    S.quad(s,{0,-6,-7},{0,5,-8},{0,7,6},{0,-4.6,7.4},0xefe4c4,nil,true)
    for i=0,3 do for j=0,2 do S.limb(s,.6,-4.6+i*.35,4.6-i*3.4-j*.7,.6,4.8+i*.35,3.8-i*3.4-j*.7,.16,.16,0xa89070) end end
    for i=0,6 do local y,z=-3.6+i*1.35,3.6-i%4*2.5 S.egg(s,1,y,z,.5,.8,.6,0x3a2a4a) S.limb(s,1,y+.6,z,1,y+.8,z+2.4,.2,.2,0x3a2a4a) end
    S.tri(s,{1,7,6},{1,4.4,6.2},{1.4,5,3.8},0xcdbb8a,nil,true)
  end,{grain=false})
  k.icon('honey_cake',function(s)
    S.egg(s,0,0,-3,6.6,6.6,2.4,0xc27a34) S.egg(s,0,0,-1,6.2,6.2,2.2,0xe0a04a) S.egg(s,0,0,.4,5.4,5.4,1.6,0xf8cc5a,true)
    for i=0,5 do local a=i*1.05 S.egg(s,cos(a)*3.4,sin(a)*3.4,2,1.4,.8,.7,0xfbeed0) end
    S.limb(s,4.6,-3,0,5.6,-3.6,-3.6,1,.7,0xf8b83a,true) S.ball(s,0,0,2.4,1.1,0xd8485a)
  end)
  k.icon('strong_wine',function(s)
    -- A round jar of clay with a wax seal and a cord.
    S.egg(s,0,0,-3,5.6,5.6,5.4,0x9a4a34) S.egg(s,.6,-.6,-1.2,4.6,4.6,3.8,0xb86044) S.limb(s,0,0,1.4,0,0,5.4,2.4,1.9,0xa85440) S.egg(s,0,0,5.8,2.6,2.6,1.2,0x7a1f3a)
    for d=-1,1,2 do S.limb(s,0,d*2,4.6,0,d*5,2.6,.8,.8,0x8a4030) S.limb(s,0,d*5,2.6,0,d*5.2,-.6,.8,.8,0x8a4030) end
    for i=0,7 do local a=i*.8 S.ball(s,cos(a)*5.2,sin(a)*5.2,-2.6,.7,0xf0dcae) end S.limb(s,2.2,1,5,3.4,1.6,1.4,.7,.3,0x7a1f3a)
  end)
  k.icon('red_beans',function(s)
    S.egg(s,-1,0,-3.6,6,6,3.6,0xb89a6a) S.egg(s,-1,0,-1.4,5,5,1.4,0x8a6a44)
    for i=0,10 do local a,r=i*2.4,sqrt(i/10)*4.6 S.egg(s,cos(a)*r-1,sin(a)*r,-.2+(1-r/5)*2.2,1.5,1,1,i%3==0 and 0xe85a4a or 0xb8242c) end
    S.egg(s,6,2,-5.6,1.5,1,1,0xc8303a) S.egg(s,5.4,-4,-5.8,1.5,1,1,0xe85a4a)
  end)
  -- The weaver of Lindenhall brings two dyes when no other pack has them.
  local function pot(name,c,d) if not k.have('i_'..name) then k.icon(name,function(s) S.egg(s,0,0,-3,5.6,5.6,4.2,0xb8a88e) S.egg(s,0,0,.4,5.2,5.2,1.3,0xd8c8a8) S.egg(s,0,0,1,4.4,4.4,.9,c,true) S.ball(s,1.4,-1,1.8,1.2,d,true) S.limb(s,3.6,2.4,.8,4.4,3,-3.4,1,.5,c,true) end) end end
  pot('dye_spring_green',0x8fd45a,0xd8ffa0) pot('dye_moon_silver',0xc8d4ea,0xffffff)
end

-- The light of the pool in a hand, and a note that turns above the head of somebody with a job.
local function signs(k)
  small(k,'elf_light',18,18,9,function(s)
    S.face(s,0)
    for r=8,1,-.5 do local v=1-r/8.5 for i=0,floor(r*9) do local a=i/(floor(r*9)+1)*2*pi if r<5 or hash(i,floor(r*2),3)<.5-r*.03 then B.point(s,0,cos(a)*r,sin(a)*r,v*4,130+floor(120*v),190+floor(60*v),255) end end end
    S.ball(s,0,0,0,2.6,0xffffff,true)
  end)
  small(k,'elf_note',18,18,9,function(s)
    S.face(s,0)
    S.quad(s,{0,-4.6,-5.4},{0,4.4,-6.2},{0,5.2,5},{0,-4,5.8},0xf6eed2,nil,true)
    for i=0,2 do S.limb(s,.6,-2.8,2.8-i*2.6,.6,3.2,2.2-i*2.6,.35,.35,0x8a7050) end
    S.ball(s,.8,.4,5.4,1.5,0x6fbf5a,true)
  end)
end
function A.art(k)
  beds(k) lamps(k) snare(k) lectern(k) nest(k) signs(k) icons(k)
  -- The houses show their doors, so the closed tile of a door has an empty picture.
  local s=S.new(2,2,1,1) S.clear(s) k.keep('leafdoor',s)
end
return A
