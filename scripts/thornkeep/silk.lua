-- The offline part of The Silk Deeps: its floors, walls and pictures, its four levels on the map, and its rules test.
local T={}
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi

-- Floors -----------------------------------------------------------------------
-- A floor repeats after four tiles. x and y are the place in tiles.
-- The distance from x,y to a line. The pattern repeats, so the line shows on all sides.
local function line(x,y,q)
  local best=9
  for i=-4,4,4 do for j=-4,4,4 do
    local ax,ay,bx,by=q[1]+i,q[2]+j,q[3]+i,q[4]+j
    local dx,dy=bx-ax,by-ay
    local u=max(0,min(1,((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy)))
    best=min(best,(x-ax-dx*u)^2+(y-ay-dy*u)^2)
  end end
  return sqrt(best)
end
-- Lines of a flat web around cx,cy: spokes and rings. Return a number below 1 on a thread.
local function orb(x,y,cx,cy,r,spokes,rings,thick)
  local dx,dy=x-cx,y-cy
  local d=sqrt(dx*dx+dy*dy)
  if d>r then return 9 end
  local a=math.atan2(dy,dx)/(2*pi)*spokes
  local f=a-floor(a+.5)
  local best=abs(f)*2*pi*d/spokes
  -- The threads of a ring hang a little to the middle between two spokes.
  local ring=d*(1+.13*(1-4*f*f))/r*rings
  best=min(best,abs(ring-floor(ring+.5))*r/rings)
  return best/thick
end
T.orb=orb
function T.floors(kit)
  local tiles,tones,slabs,hash,mix,mul,grain=kit.floorTiles,kit.tones,kit.slabs,kit.hash,kit.mix,kit.mul,kit.grain
  local function some(n,seed,long)
    local l={}
    for i=1,n do local x,y,a=hash(i,seed,1)*4,hash(i,seed,2)*4,hash(i,seed,3)*2*pi local r=long*(.5+hash(i,seed,4)) l[i]={x,y,x+cos(a)*r,y+sin(a)*r} end
    return l
  end
  local function near(x,y,list) local d=9 for _,q in ipairs(list) do d=min(d,line(x,y,q)) end return d end
  -- Dust with straw, seeds and old strands.
  local dust=tones({0x52402e,0x614b34,0x72593d,0x826748,0x8f7350},801,5,18)
  local straw,strand=some(26,802,.3),some(9,803,1.1)
  local function dry(x,y,gx,gy)
    local d=near(x,y,strand)
    if d<.017 then return hash(gx,gy,4)>.25 and 0xd9ccb4 or 0xa8987e end
    if near(x,y,straw)<.022 then return hash(gx,gy,5)>.5 and 0xb99a5c or 0x9a7c46 end
    local c=dust(x,y,gx,gy)
    if d<.05 then return mul(c,.8) end
    local r=hash(gx%128,gy%64,8)
    return r>.988 and 0xb8a686 or r<.012 and 0x3a2c20 or c
  end
  tiles('nestdust',dry,2)
  -- The same dust below a large web. The web covers four by four tiles.
  tiles('nestorb',function(x,y,gx,gy)
    local d=orb(x,y,2,2,1.96,11,6,.026)
    if d<1 then return hash(gx,gy,6)>.12 and 0xefe9f4 or 0xc4bccc end
    local c=dry(x,y,gx,gy)
    return d<2.4 and mul(c,.74) or c
  end,2)
  -- Blue stone with cracks. Frost sits at the cracks.
  local pts={}
  for i=0,63 do pts[i]={i%8+.5+(hash(i,1,811)-.5)*.8,floor(i/8)+.5+(hash(i,2,811)-.5)*.8,hash(i,3,811)} end
  local cold=tones({0x36425a,0x3f4d68,0x4a5a77,0x546687},812,7,21)
  tiles('gorgestone',function(x,y,gx,gy)
    local a,b,r=9,9,0
    local u,v=x*2,y*2
    for j=-1,1 do for i=-1,1 do
      local p=pts[(floor(u)+i)%8+(floor(v)+j)%8*8]
      local dx,dy=u-(p[1]+floor((floor(u)+i)/8)*8),v-(p[2]+floor((floor(v)+j)/8)*8)
      local d=sqrt(dx*dx+dy*dy)
      if d<a then a,b,r=d,a,p[3] elseif d<b then b=d end
    end end
    local e=b-a+(grain(x,y)-.5)*.1
    if e<.05 then return 0x1f2738 end
    local c=mul(cold(x,y,gx,gy),.82+.36*r)
    if e<.15 and r>.42 then return mix(c,0xb4d2ec,.42+.4*hash(gx,gy,3)) end
    return c
  end,2)
  -- A bridge of silk. The path in its middle is thick, and the net beside it shows the dark below.
  local knots,loose=some(26,821,.22),some(16,822,1.5)
  tiles('silkbridge',function(x,y,gx,gy)
    local a,b=near(x,y,loose),grain(x,y)
    if a<.03 then return 0xf6f2fc end
    -- Bands cross over and under each other, as in a basket.
    local u,v=x*3%1,y*3%1
    local over=(floor(x*3)+floor(y*3))%2==0
    local k=over and u or v
    if k<.1 or k>.92 then return b<.5 and 0x56506e or 0x6a6484 end
    local c=mix(0xa9a3c0,0xdcd6ea,sin(k*pi)*(.55+.45*b))
    return a<.06 and mul(c,.76) or near(x,y,knots)<.05 and 0xf0ecf8 or c
  end,2)
  tiles('silknet',function(x,y,gx,gy)
    local a=near(x,y,loose)
    if a<.026 then return 0xe8e4f4 end
    if near(x,y,knots)<.04 then return 0xcac6dc end
    -- The threads of the net are not straight, because the spiders mend it each night.
    local p,q=(x+y)*2.5+.1*sin(y*pi*1.5),(x-y)*2.5+.1*sin(x*pi*1.5)
    local d=min(abs(p-floor(p+.5)),abs(q-floor(q+.5)))
    if d<.085 then return mix(0xbeb9d2,0x8c87a6,grain(x,y)) end
    return false
  end,2)
  -- Stones of the old weavers. Bands go over and under each other, and each fourth stone has a sign.
  tiles('weavefloor',function(x,y,gx,gy)
    local i,j=floor(x),floor(y)
    local u,v=x%1,y%1
    if u<.045 or v<.045 then return 0x24151d end
    if u<.085 or v<.085 then return 0x8f6570 end
    local n=grain(x,y)
    if (i+j*2)%4==1 then
      -- A spindle in a round of bone.
      local a,b=u-.54,v-.54
      local d=sqrt(a*a+b*b)
      if d>.31 and d<.37 then return mix(0xb49a78,0xd8c39c,n) end
      if d<.31 then
        local along,side=(a-b)*.707,abs(a+b)*.707
        if side<.025 and abs(along)<.27 or side<.1*(1-abs(along)/.18) then return mix(0xb49a78,0xdcc8a4,n) end
        return mix(0x43242f,0x532d3a,n)
      end
      return mix(0x583541,0x6a4350,n)
    end
    local p,q=floor(u*4),floor(v*4)
    local over=(p+q)%2==0
    local a=(over and u or v)*4%1
    local c=over and mix(0x5d3a45,0x714a56,n) or mix(0x4e2f3a,0x603d49,n)
    return mul(c,a<.16 and .6 or a>.84 and .74 or 1.02+.16*sin(a*pi))
  end,2)
  -- Dark stone, polished by many feet, with thin lines of silver.
  local night=tones({0x282540,0x302c4b,0x383457,0x413c63},841,5,15)
  local vein=some(7,842,1.4)
  local function dark(x,y,gx,gy)
    local u,v=x%2,y%2
    if u<.04 or v<.04 then return 0x15122a end
    local d=near(x,y,vein)
    if d<.014 then return 0x6a6596 end
    local c=night(x,y,gx,gy)
    return u<.09 and mul(c,1.3) or v<.09 and mul(c,1.2) or c
  end
  tiles('loomfloor',dark,2)
  -- Old silk lies on the stone in a thick mat.
  tiles('silkfelt',function(x,y,gx,gy)
    local n=grain(x*.7,y*.7)
    local a=sin((x*7+y*3)+sin(y*5)*1.3)+sin((x*2-y*8)+sin(x*4)*1.5)
    local c=a>1.15 and 0xf0ebf8 or a>.35 and 0xcfc8dc or a>-.6 and 0xb0a9c2 or 0x8e87a4
    return n<.3 and mul(c,.84) or c
  end,2)
  -- The floor of the loom hall is one round picture of 12 by 12 tiles. A web of silver and gold lies around the sign of the spider.
  -- It needs nine floors, and each one is unique.
  -- The sign in its middle is a spider that looks to the stair. Each leg goes from the body to a knee and to a foot.
  local legs={}
  for d=-1,1,2 do for _,q in ipairs{{.42,.95,.5},{1.15,1.38,1.1},{1.95,1.8,2.06},{2.7,2.24,2.62}} do
    local function at(a,r) return cos(pi/4+a*d)*r,sin(pi/4+a*d)*r end
    local a,b=at(q[1],.45) local c,e=at(q[2],1.3) local f,g=at(q[3],2.16)
    legs[#legs+1]={a,b,c,e,.1,.1} legs[#legs+1]={c,e,f,g,.095,.045}
  end end
  local function sign(x,y)
    -- u points to the head, and v to its side.
    local u,v=(x+y)*.7071,(x-y)*.7071
    if ((u-.62)/.3)^2+(v/.27)^2<1 then return abs(v)>.06 and abs(v)<.17 and u>.66 and u<.8 and 2 or 1 end
    if (u/.42)^2+(v/.34)^2<1 then return 1 end
    if ((u+.72)/.62)^2+(v/.52)^2<1 then return abs(v)<.24*abs(u+.72)/.4 and abs(u+.72)<.36 and 2 or 1 end
    for _,q in ipairs(legs) do
      local dx,dy=q[3]-q[1],q[4]-q[2]
      local t=max(0,min(1,((x-q[1])*dx+(y-q[2])*dy)/(dx*dx+dy*dy)))
      if (x-q[1]-dx*t)^2+(y-q[2]-dy*t)^2<(q[5]+(q[6]-q[5])*t)^2 then return 1 end
    end
  end
  local function rose(x,y,gx,gy)
    local dx,dy=x-6,y-6
    local d,a=sqrt(dx*dx+dy*dy),math.atan2(dy,dx)
    local n=hash(gx,gy,5)
    local c=dark(x%4,y%4,gx,gy)
    if d>5.9 then return c end
    if d>5.55 then return (floor(a/(2*pi)*96)%2==0) and mix(0xc8a45a,0xe4c47c,n) or 0x4c3c44 end
    if d>5.42 then return 0x141026 end
    if d<2.35 then
      local k=sign(dx,dy)
      if k then return k==2 and 0x7a2440 or mix(0xc8a45a,0xe8c880,n) end
      -- A dark edge lifts the sign from its ground.
      return (sign(dx+.09,dy+.09) or sign(dx-.09,dy-.09)) and 0x1c1430 or mix(0x3a2c4e,0x453459,n)
    end
    if d<2.5 then return mix(0xb8b2d0,0xd8d2ea,n) end
    if orb(x,y,6,6,5.42,16,7,.05)<1 then return mix(0xa8a2c4,0xd4cee8,n) end
    return mul(c,1.12)
  end
  for j=0,2 do for i=0,2 do tiles('loomrose'..(j*3+i+1),function(x,y,gx,gy) return rose(x+i*4,y+j*4,gx,gy) end) end end
end

-- Walls ------------------------------------------------------------------------
-- A block in fine pixels. face(u,v,side,k) gives the colour of a face: u runs from 0 to 31 and v from 0 at the top to 59.
-- roof(x,y) gives the colour of its top, and x and y are the place in tiles.
-- The cave has no doors, so its walls have a tall form and a low form only.
function T.walls(kit)
  local S,put,world,grain,hash,mix,mul,WH=kit.S,kit.put,kit.world,kit.grain,kit.hash,kit.mix,kit.mul,kit.WH
  local function wall(name,face,roof,many)
    kit.styles[name]={top=0x504858,whole=function(H,_,variant)
      local h=H*2
      local s=S.new(64,32+h,32,h+16) s.density=2
      for x=0,63 do
        local side,u=x<32 and 1 or 2,x%32
        local ridge=floor(min(x,63-x)/2)
        for y=15-ridge,16+ridge do
          local px,py=world((x-31.5)/2,(y+.5)/2)
          local edge=min(px,py,1-px,1-py)
          put(s,x,y,mul(roof(px,py,x,y),(edge<.05 and .55 or .9)+hash(x,y,3)*.2))
        end
        for v=0,h-1 do
          -- A low wall shows the foot of the face.
          local c=face(u,H<WH and v+(WH-H)*2 or v,side,variant or 1)
          local l=side==1 and .98 or .66
          l=l*(v<2 and 1.25 or v<5 and .8 or v>h-7 and .62 or 1)*(.86+hash(u,v,21+side)*.26)
          put(s,x,16+ridge+v,side==2 and mul(c,l,l*1.02,l*1.14) or mul(c,l))
        end
      end
      return s
    end}
  end
  -- Return the colour of a thread that passes u,v, or nil. Each row is u0,v0,u1,v1 and its width.
  local function thread(u,v,list,c)
    for _,q in ipairs(list) do
      local dx,dy=q[3]-q[1],q[4]-q[2]
      local t=max(0,min(1,((u-q[1])*dx+(v-q[2])*dy)/(dx*dx+dy*dy)))
      -- A thread hangs down between its ends.
      local d=sqrt((u-q[1]-dx*t)^2+(v-q[2]-dy*t-sin(t*pi)*(q[6] or 0))^2)
      if d<(q[5] or .8) then return c end
    end
  end
  -- A cobweb in the upper corner of a face.
  local function cobweb(u,v,r,c)
    local d=sqrt(u*u+v*v*.8)
    if d>r then return end
    local a=math.atan2(v,u+.01)/(pi/2)*5
    if abs(a-floor(a+.5))*d*.3<.42 then return c end
    local q=d*(1+.1*(1-4*(a-floor(a+.5))^2))/4.6
    if abs(q-floor(q+.5))<.11 then return c end
  end
  -- Earth full of roots. The nest is dry, so its webs are the colour of dust.
  local roots={{{2,0,9,30,1.7},{9,30,5,60,1.3},{26,0,22,24,1.2},{22,24,30,44,.9}},{{14,0,18,26,1.9},{18,26,10,58,1.4},{0,20,12,34,.9}},{{6,0,3,22,1.3},{3,22,14,46,1.1},{30,8,20,34,1.5},{20,34,24,60,1.1}}}
  wall('nestwall',function(u,v,side,k)
    if side==2 then u=31-u end
    if k==2 then local c=cobweb(u,v,27,0xcfc4b0) if c then return c end
    elseif k==3 then local c=thread(u,v,{{0,14,31,20,.7,9},{0,26,31,24,.6,12},{10,0,14,34,.5},{22,0,20,40,.5}},0xc4b8a2) if c then return c end end
    local c=thread(u,v,roots[k],0x8d6a48) if c then return mul(c,.8+.35*hash(floor(u),floor(v/3),k)) end
    if thread(u-1,v-1,roots[k],1) then return 0x2c1f16 end
    local n=sin(v*.33+sin(u*.21+k)*2.2+k)
    if hash(floor(u/5),floor(v/4),k+side*7)>.93 then return 0x8b7a66 end
    return n>.82 and 0x3f2e20 or mix(0x5a4330,0x71563c,hash(floor(u/3),floor((v+n*2)/3),side+k))
  end,function(x,y) return mix(0x4c3a2a,0x65503a,grain(x,y)) end)
  -- Cold slate in leaning layers, with ice at the top.
  wall('gorgewall',function(u,v,side,k)
    local w=side==1 and u or 31-u
    if k==2 then
      -- Icicles.
      local n=floor(w/5) local long=6+hash(n,k,5)*19 local r=abs(w%5-2)
      if v<long*(1-r*.42) then return r<1 and 0xe2f4ff or 0x9cc8ea end
    elseif k==3 then local c=thread(w,v,{{0,8,31,16,.8,13},{0,18,31,30,.7,9},{12,0,18,44,.6},{24,0,8,36,.6}},0xc9cfe6) if c then return c end end
    local n=v+w*.45+sin(w*.4+k*2)*1.6
    local layer=floor(n/7)
    local e=n%7
    if e<1 then return 0x1e2638 end
    local c=mix(0x3d4a64,0x586a8a,hash(layer,k,side*3))
    if e<2.2 then return mix(c,0xa2c0de,hash(floor(w/4),layer,k)>.4 and .6 or .15) end
    return mul(c,.88+.2*hash(floor(w/3),layer,9))
  end,function(x,y) return mix(0x46546e,0x6c80a0,grain(x,y)) end)
  -- Dressed stone of the weavers, with a band of woven signs. Some blocks carry a cloth.
  wall('weavewall',function(u,v,side,k)
    local w=side==1 and u or 31-u
    if k==3 and w>5 and w<27 and v>8 and v<50+sin(w*.9)*2.5+(w>18 and -5 or 0) then
      -- The red cloth has a hem of gold and a row of spindles.
      if w<7 or w>25 or v<11 then return 0xc09a4c end
      local q=(v-14)%12
      if abs(w-16)<(q<6 and q*.5 or (12-q)*.5) then return 0xd8b46a end
      return mix(0x7a2034,0x92304a,hash(w,floor(v/2),4))
    end
    if v>=20 and v<34 then
      if v<22 or v>31 then return 0x9c7c6c end
      local p=(w+(v-22))%8 local q=(w-(v-22))%8
      return p<2 and 0xcbb08c or q<2 and 0x9f7f68 or 0x36202a
    end
    local row=v<20 and 0 or 1
    local y=row==0 and v or v-34
    local x=(w+row*11)%22
    if x<1 or y<1 or y>24 then return 0x28161f end
    local c=mix(0x573641,0x6f4955,hash(floor((w+row*11)/22),row,k+side*5))
    if k==2 and row==1 and abs(w-16)<7 and y>4 then
      -- A niche with a small spindle of bone.
      if abs(w-16)<1 and y<24 or abs(w-16)<4-abs(y-14)*.5 then return 0xe0cca6 end
      return 0x1c0f18
    end
    return (x<2 or y<2) and mul(c,1.3) or mul(c,.92+.16*hash(w,v,8))
  end,function(x,y) return mix(0x5e3d49,0x7a5562,grain(x,y)) end)
  -- Dark stone behind long strings of silk.
  wall('loomwall',function(u,v,side,k)
    local w=side==1 and u or 31-u
    if v<8 then return v<2 and 0xd6b878 or v<6 and (w%8<2 and 0x7c6238 or 0xb59450) or 0x1c1730 end
    if v>52 then return v<54 and 0xb59450 or 0x2c2745 end
    if w<4 then return w==0 and 0x15112a or mix(0x443f68,0x565080,hash(1,floor(v/7),k)) end
    if k==2 then
      -- A round relief: the eye of the spinner.
      local d=sqrt((w-18)^2+(v-29)^2)
      if d<3 then return 0xf4d890 elseif d<5 then return 0x191430 elseif d<8 then return 0xb59450 elseif d<9.4 then return 0x191430 end
    end
    if (w-4)%(k==3 and 4 or 7)==2 then return v%9<6 and 0xe2dcf4 or 0xb0a8d0 end
    if (w-4)%(k==3 and 4 or 7)==3 then return 0x18142c end
    return mix(0x2a2546,0x353058,hash(floor(w/6),floor(v/10),k+side))
  end,function(x,y) return mix(0x34305a,0x4a4478,grain(x,y)) end)
  -- The hidden wall. Dust runs from the cracks, and the web on it moves in the draft.
  wall('nestcrack',function(u,v,side,k)
    local w=side==1 and u or 31-u
    local c=thread(w,v,{{17,2,13,16,1.3},{13,16,19,30,1.7},{19,30,14,58,2},{13,16,4,24,.8},{19,30,27,40,.9},{16,44,7,52,.8}},0x120c0c) if c then return c end
    c=thread(w-1.6,v,{{17,2,13,16,1.2},{13,16,19,30,1.2},{19,30,14,58,1.2}},0xc9a672) if c then return c end
    c=thread(w,v,{{0,10,31,13,.7,7},{2,22,30,20,.6,8},{0,36,31,34,.6,6}},0xd8ccb6) if c then return c end
    return hash(floor(w/4),floor(v/4),side)>.9 and 0x8b7a66 or mix(0x5a4330,0x71563c,hash(floor(w/3),floor(v/3),side))
  end,function(x,y) return mix(0x4c3a2a,0x65503a,grain(x,y)) end)
end

-- Things ----------------------------------------------------------------------------
-- x points down to the right on the screen, y up to the right and z to the top. One tile is 22.6 units.
function T.art(kit)
  local S,D,thing,icon,keep,put,hash,mul,mix,ink=kit.S,kit.D,kit.thing,kit.icon,kit.keep,kit.put,kit.hash,kit.mul,kit.mix,kit.ink
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local silk,silk2,bone,wood,wood2,stone=0xece7f5,0xb7b0c8,0xe8dcc0,0x5a3f30,0x7a5840,0x8d8896
  -- A thread between two points that hangs down by sag.
  local function thread(s,x1,y1,z1,x2,y2,z2,sag,r,c,n)
    n=n or 5
    local x,y,z=x1,y1,z1
    for k=1,n do
      local u=k/n
      local a,b,d=x1+(x2-x1)*u,y1+(y2-y1)*u,z1+(z2-z1)*u-sin(u*pi)*sag
      limb(s,x,y,z,a,b,d,r,r,c) x,y,z=a,b,d
    end
  end
  local function skull(s,x,y,z,k,c) egg(s,x,y,z,2.6*k,2.4*k,2.5*k,c or bone) for d=-1,1,2 do dot(s,x+2.1*k,y+d*1*k,z,0x1a1026,1.5,2,2) end limb(s,x+1.6*k,y-.8*k,z-2*k,x+1.6*k,y+.8*k,z-2*k,.7*k,.7*k,c or bone) end
  -- The door in Webwood: a hollow in the stump of a giant tree. Webs close it, and the hero cuts them.
  -- A place on the stump: the angle a is 0 on the side of the viewer, and r is the distance from the middle.
  local function at(a,r) return sin(a+pi/4)*r,sin(a-pi/4)*r end
  for _,name in ipairs{'silk_gate','silk_mouth'} do thing(name,150,132,function(s)
    local closed=name=='silk_gate'
    local bark,bark2,bark3=0x4a3a30,0x66503e,0x3a2c26
    -- The wall of the stump. Lightning broke its top, and the side of the viewer has a hollow.
    for i=0,23 do
      local a=i*2*pi/24
      local u=a>pi and 2*pi-a or a
      local x,y=at(a,15.5)
      local p,q=at(a,14.4+hash(i,2,9)*1.4)
      local low=u<.62 and 25+3*cos(u*4) or 0
      -- The break leans: one side of the trunk stands higher.
      local top=45+12*cos(a-2.5)+hash(i,5,3)*9+(i%5==0 and 6 or 0)
      limb(s,x*1.12,y*1.12,low,p,q,top-9,3.7,3,i%3==0 and bark2 or i%3==1 and bark or bark3) limb(s,p,q,top-9,p*.95,q*.95,top-2-hash(i,6,4)*5,3,1.1+hash(i,7,4)*1.2,i%2==0 and 0x8a6c4c or bark2)
    end
    egg(s,0,0,33,11.6,11.6,6,0x120d14,true)
    for i=0,5 do local a=1.9+i*.5 local x,y=at(a,9.6) limb(s,x,y,30,x*1.05,y*1.05,44+hash(i,8,1)*6,2.2,.5,0x2c211e) end
    -- The dark way down.
    do local x,y=at(0,9.4) egg(s,x,y,8,9.2,9.2,16,0x0b0812) x,y=at(0,10.6) egg(s,x,y,2,7.6,7.6,9,0x0b0812) end
    -- Roots grip the ground. Two of them frame the hollow, and one hangs over it.
    for i,q in ipairs{{.78,38,5.2,24},{-.78,36,5.2,24},{1.45,37,4.8,20},{-1.5,39,4.8,20},{2.2,34,4.4,18},{-2.2,33,4.4,18},{2.9,28,4,16},{.52,29,3.3,29},{-.5,27,3,31}} do
      local x0,y0=at(q[1],13)
      local px,py,pz=x0,y0,q[4]
      for k=1,10 do
        local u=k/10
        local r=13+(q[2]-13)*u^1.15
        local x,y=at(q[1]+.13*sin(k*1.1+i*2)*u,r)
        local z=q[4]*(1-u)^1.35+5*sin(u*pi)*(1-u*.4)+1.2
        limb(s,px,py,pz,x,y,z,q[3]*(1-(k-1)*.072),q[3]*(1-k*.072),mul(i%2==0 and bark2 or bark,.86+hash(k,i,2)*.32)) px,py,pz=x,y,z
      end
    end
    -- Moss lies on the roots and on the shoulder of the stump.
    for i=0,16 do local a=i*2.4+.6 local r=16+i%4*3.4 local x,y=at(a,r) if abs((a+pi)%(2*pi)-pi)>.75 then egg(s,x,y,17-(r-16)*1.05+i%3,3.4,3.2,1.5,i%2==0 and 0x5f7438 or 0x7c9244) end end
    -- The sign of the old weavers hangs above the hollow: a spindle of bone with red thread.
    do
      local x,y=at(0,20.5)
      thread(s,x*.72,y*.72,31,x,y,27,0,.45,silk2,2)
      limb(s,x,y,28,x,y,12,.6,.3,0xe4d4ac) limb(s,x,y,25.4,x,y,24,2.7,2.5,0xe4d4ac) limb(s,x,y,23.4,x,y,20.4,1.1,2.6,0xb83252) limb(s,x,y,20.4,x,y,15.6,2.6,.8,0xb83252)
    end
    -- A place in the hollow: u goes to the right, v up, and d to the viewer.
    local function hole(u,v,d) local x,y=at(0,d) return x+u*.707,y+u*.707,max(.4,v) end
    if closed then
      -- An orb closes the hollow, and thick strands hold it at the roots.
      local n=15
      local function spoke(i,r) local a=i*2*pi/n+hash(i%n,2,3)*.16 return cos(a)*r*.86,12.4+sin(a)*r end
      for i=0,n-1 do local u,v=spoke(i,15.6) local p,q=spoke(i,.8) local x,y,z=hole(p,q,18.6) local b,c,d=hole(u,v,17.4) limb(s,x,y,z,b,c,d,.52,.66,silk) end
      for r=1,6 do for i=0,n-1 do
        local u,v=spoke(i,r*2.4) local p,q=spoke(i+1,r*2.4)
        local x,y,z=hole(u,v,18.6) local b,c,d=hole((u+p)*.46,12.4+((v+q)/2-12.4)*.92,18.6) local e,f,g=hole(p,q,18.6)
        limb(s,x,y,z,b,c,d,.4,.4,r%2==0 and silk or silk2) limb(s,b,c,d,e,f,g,.4,.4,r%2==0 and silk or silk2)
      end end
      for i=0,5 do local x,y,z=hole(-8+i*3.2,1.6+i%2*1.2,19.4) egg(s,x,y,z,3.2,2,2.2,i%2==0 and 0xdad4e4 or 0xbcb5cc) end
    else
      -- What is left of the web hangs from the edge.
      for i=0,10 do local a=.25+i*.27 local u,v=cos(a)*11.6,12.4+sin(a)*13 local x,y,z=hole(u,v,17.6) local b,c,d=hole(u*.9+sin(i*2)*1.2,v-4-hash(i,4,4)*8,18.6) limb(s,x,y,z,b,c,d,.58,.2,i%2==0 and silk or silk2) end
      for d=-1,1,2 do local x,y=hole(d*10.6,1,19) egg(s,x,y,1.4,4.2,3.4,2,0xcac3d7) x,y=hole(d*8.6,1,21.6) egg(s,x,y,.8,3,2.4,1.2,0xaea6c0) end
    end
    for _,q in ipairs{{-15,17,21,-7,24,17,4},{15,18,22,7,25,17,4},{-18,9,27,-10,14,18,2.4},{18,10,26,10,13,18,2.4},{-12,4,30,-9,9,19,1}} do local x,y,z=hole(q[1],q[2],q[3]) local b,c,d=hole(q[4],q[5],q[6]) thread(s,x,y,z,b,c,d,q[7],.44,silk2) end
    -- Two small animals in silk hang at the side, as a warning.
    for d=-1,1,2 do local x,y,z=hole(d*21,27,13) local w=d<0 and 9 or 14 thread(s,x*.8,y*.8,30,x,y,z-w*.3,0,.36,silk2,2) limb(s,x,y,z-w*.3,x,y,z-w*.3-5,1.1,2.3,0xc6bfd4) limb(s,x,y,z-w*.3-5,x,y,z-w*.3-9,2.3,.9,0xd8d2e4) end
  end,{foot=30,density=2,grain=140}) end
  -- A web that lies on the ground. Its middle stands up a little on dust and small bones.
  for v=1,3 do thing('silk_web_'..v,58,40,function(s)
    local n=9+v
    local function at(i,r) local a=i*2*pi/n+hash(i%n,v,6)*.3 local d=r*(.84+hash(i%n,v,7)*.3) return cos(a)*d,sin(a)*d,.5+3*max(0,1-r/11) end
    if v==1 then egg(s,5,-3,1.4,3.6,2.4,2,0xcfc8dc) limb(s,3,-4,2.4,7,-2,2.4,.4,.4,silk) elseif v==3 then skull(s,-4,3,2,.8,0xd8cbb0) limb(s,-7,-2,1,-1,-6,1,.6,.6,bone) end
    for i=0,n-1 do local x,y,z=at(i,18) local a,b,c=at(i,1) limb(s,a,b,c,x,y,.4,.42,.34,silk) end
    for r=1,5 do for i=0,n-1 do local x,y,z=at(i,r*3.2) local a,b,c=at(i+1,r*3.2) limb(s,x,y,z,(x+a)/2*.93,(y+b)/2*.93,(z+c)/2,.33,.33,r%2==0 and silk2 or silk) limb(s,(x+a)/2*.93,(y+b)/2*.93,(z+c)/2,a,b,c,.33,.33,r%2==0 and silk2 or silk) end end
  end,{foot=17,density=2,outline=false}) end
  -- A curtain of webs in a tunnel. It hangs from the roof.
  for v=1,2 do thing('silk_veil_'..v,48,74,function(s)
    for i=0,13 do
      local x,y=(hash(i,v,1)-.5)*19,(hash(i,v,2)-.5)*19
      local low=2+hash(i,v,3)*15
      local px,py,pz=x*.8,y*.8,60
      for k=1,7 do local u=k/7 local a,b,z=x*(.8+.2*u)+sin(k+i*2)*1.1,y*(.8+.2*u)+cos(k*1.2+i)*1.1,60+(low-60)*u limb(s,px,py,pz,a,b,z,.62-.05*k,.57-.05*k,i%3==0 and silk or i%3==1 and 0xd2ccdf or silk2) px,py,pz=a,b,z end
      if i%3==1 then egg(s,x,y,low+13,1.5,1.4,2.6,0xddd7e8) end
      if i>0 then local a,b=(hash(i-1,v,1)-.5)*18,(hash(i-1,v,2)-.5)*18 thread(s,x*.9,y*.9,26+i%4*8,a*.9,b*.9,22+i%5*7,5,.34,i%2==0 and silk2 or silk,4) end
    end
  end,{foot=12,density=2,outline=false}) end
  -- A pillar of the weavers. Silk covers its foot and hangs from its head.
  for v=1,3 do thing('silk_pillar_'..v,58,104,function(s)
    local c,c2=0x8a6f78,0xa98c94
    box(s,0,0,2.4,18,18,4.8,0x6c545e) box(s,0,0,6,15,15,2.6,c2)
    -- The shaft turns like a thread.
    for i=0,21 do local z=8+i*2.6 limb(s,0,0,z,0,0,z+1,5.7,5.7,i%2==0 and c or c2) for k=0,3 do local a=i*.24+k*pi/2 ball(s,cos(a)*4.7,sin(a)*4.7,z+.6,1.7,mul(c2,1.14)) end end
    box(s,0,0,66.6,13,13,2.2,0xb89a54) box(s,0,0,69.6,17,17,4,c2) box(s,0,0,72.6,20,20,2.4,0x7a626c)
    if v<3 then
      for i=0,10 do local a=i*2.4+v local r=8.6-(i%4)*.8 egg(s,cos(a)*r,sin(a)*r,2.4+i%3*2.2,3.8,3.2,2.6,i%2==0 and 0xd8d2e2 or 0xb6afc6) end
      for i=0,6 do local a=i*.9+v limb(s,cos(a)*7,sin(a)*7,8+i%3*3,cos(a+.7)*5.8,sin(a+.7)*5.8,26+i*5,.55,.5,i%2==0 and silk or silk2) end
      for i=0,7 do local a=i*pi/4 local x,y=cos(a)*9.6,sin(a)*9.6 limb(s,x,y,70,x*1.05,y*1.05,60-hash(i,v,2)*18,.5,.2,i%2==0 and silk or silk2) end
      if v==1 then thread(s,9,-3,68,-3,9,40,5,.42,silk) thread(s,9,-6,56,4,-9,68,5,.42,silk) end
    end
  end,{foot=15,density=2,grain=153}) end
  -- A great orb between two rocks of the gorge. The bones of a bird of prey hang in the first one. The second one is small.
  for v=1,2 do thing('silk_orb_'..v,190,170,function(s)
    local n,k=17,v==1 and 1 or .62
    -- The web stands in one plane that goes from the left to the right on the screen.
    local function at(i,r) local a=i*2*pi/n+hash(i%n,v,6)*.14 local d=r*k*(.93+hash(i%n,v,7)*.14) return cos(a)*d*.75,cos(a)*d*.75,66+sin(a)*d*.92 end
    for i=0,n-1 do local x,y,z=at(i,i%3==0 and 76 or 64) local a,b,c=at(i,2) limb(s,a,b,c,x,y,z,.5,.4,0x8f9cc0) end
    for r=1,9 do for i=0,n-1 do if hash(i,r,v+3)>.12 then
      local x,y,z=at(i,r*6.4) local a,b,c=at(i+1,r*6.4)
      local p,q,w=(x+a)*.473,(y+b)*.473,66+((z+c)/2-66)*.945
      local tone=mix(0xb8c8ea,0x5a6a94,r/9)
      limb(s,x,y,z,p,q,w,.36,.36,tone) limb(s,p,q,w,a,b,c,.36,.36,tone)
    end end end
    if v==1 then
      -- The bird: a skull, a breast bone and two wings.
      for d=-1,1,2 do local x,y,z=d*3,d*3,64 for k=1,3 do local a,b,c=d*(3+k*6),d*(3+k*6),64+(k==1 and 10 or k==2 and 6 or -4) limb(s,x,y,z,a,b,c,1.1,.9,0xc8c6d0) if k>1 then for q=0,2 do limb(s,a,b,c,a-d*q*2.4,b-d*q*2.4,c-12-q*2,.6,.2,0x9c9cb2) end end x,y,z=a,b,c end end
      for q=0,4 do limb(s,-2.4,-2.4,62-q*3,2.4,2.4,62-q*3,.8,.8,0xc8c6d0) end skull(s,1,-1,72,1.5,0xd8d6de) limb(s,3,-3,70,7,-7,66,1.2,.3,0xb8a47c)
    else for i=0,5 do local a=i*2.4 egg(s,cos(a)*12,cos(a)*12,66+sin(a)*15,1.6,1.6,2.4,0x9aa4c4) end end
  end,{foot=14,density=2,outline=false}) end
  -- An egg sac that opened long ago.
  for v=1,2 do thing('sac_husk_'..v,40,30,function(s)
    local c=v==1 and 0xa8929e or 0x978594
    egg(s,0,0,1.6,7.4,6.8,3,c) egg(s,.4,0,4,5,4.6,2,0x2c1c26)
    for i=0,7 do local a=i*pi/4+v local h=5+hash(i,v,2)*6 tri(s,{cos(a-.42)*6.4,sin(a-.42)*6,2.6},{cos(a+.42)*6.4,sin(a+.42)*6,2.6},{cos(a)*7.4,sin(a)*7,h},i%2==0 and c or mul(c,1.18),1) end
    for i=0,5 do local a=i*1.05+v limb(s,cos(a)*6,sin(a)*6,1.6,cos(a)*(10+i%2*2),sin(a)*(10+i%2*2),0,.42,.22,silk2) end
  end,{foot=11,density=2,grain=141}) end
  -- What the brood left: a heap of bones under old webs.
  for v=1,2 do thing('bone_heap_'..v,58,42,function(s)
    egg(s,0,0,1,13,12,4.4,0x7a6a58)
    for i=0,21 do
      local a,r=i*2.4+v,sqrt(i/22)*11.5
      local x,y,z=cos(a)*r,sin(a)*r,6.4-r*.42+hash(i,v,1)*2
      local b,l=hash(i,v,2)*pi,3+hash(i,v,3)*3.6
      local c=mul(bone,.72+hash(i,v,4)*.34)
      limb(s,x-cos(b)*l,y-sin(b)*l,z,x+cos(b)*l,y+sin(b)*l,z+hash(i,v,5)*2,.75,.7,c) ball(s,x-cos(b)*l,y-sin(b)*l,z,1.1,c)
    end
    -- The ribs of a large animal.
    if v==1 then for i=0,4 do local x=-7+i*3.2 for d=-1,1,2 do local h=9.6-abs(i-2)*1.4 limb(s,x,0,7,x+.4,d*4.6,h+4,.8,.7,bone) limb(s,x+.4,d*4.6,h+4,x+1,d*3.4,h+9,.7,.3,bone) end end limb(s,-9,0,7.4,7,0,7.4,1.1,1,bone) end
    skull(s,7,-5,5.4,1) skull(s,-3,-9,4,.86,0xd8cbae) if v==2 then skull(s,1,3,9.4,1.15,0xf1e6c8) limb(s,-1,1,11,-6,-5,15,.9,.3,0xd8c49a) limb(s,-1,5,11,-4,10,15,.9,.3,0xd8c49a) end
    thread(s,-11,4,2,6,-8,8,-2,.36,silk2) thread(s,-6,-10,2,9,6,4,-5,.36,silk) thread(s,-12,-3,1,2,9,6,-3,.36,silk2)
  end,{foot=15,density=2,grain=142}) end
  -- The winch of the weavers. Its lever stands up, or it lies down after the rope is gone.
  for _,name in ipairs{'silk_lever','silk_lever_down'} do thing(name,56,84,function(s)
    local down=name=='silk_lever_down'
    box(s,0,0,1.4,20,15,2.8,0x6f5d66) box(s,0,0,3.2,17,12,1,0x8d7680)
    for d=-1,1,2 do limb(s,d*7.4,3.4,3,d*7.4,.6,19,1.5,1.3,wood2) limb(s,d*7.4,-4,3,d*7.4,.6,19,1.5,1.3,wood) box(s,d*7.4,.4,13,2.6,4.6,3.6,0xb08c4a) end
    limb(s,-7.6,.4,13,7.6,.4,13,1.6,1.6,wood)
    if not down then for i=-3,3 do limb(s,i*1.6-.8,.4,13,i*1.6+.8,.4,13,3.4,3.4,i%2==0 and 0xd6b478 or 0xb18e54) end limb(s,2,1.8,16,2,3,66,.8,.6,0xc8a466)
    else limb(s,-5,.4,13,5,.4,13,2,2,0x7d5f45) end
    -- The lever with a knob of brass.
    if down then limb(s,8.8,.4,13,15,-9,5.6,1.1,.9,0x8a93a6) ball(s,15,-9,5.6,2,0xe0b04a) else limb(s,8.8,.4,13,13,2.6,28,1.1,.9,0x8a93a6) ball(s,13,2.6,28.6,2.1,0xe0b04a) end
    ball(s,8.8,.4,13,2.2,0x5e667a)
    thread(s,-8,3,17,-2,-5,4,4,.36,silk2) thread(s,-8,-2,10,-9,7,2,2,.36,silk)
  end,{foot=16,density=2,grain=143}) end
  -- The lower end of a shaft. Leaves fell through it, and the end of an old rope hangs far too high.
  thing('silk_hole',40,112,function(s)
    egg(s,0,0,.3,10,10,.6,0x86806f) egg(s,-1,1,.7,7,6.6,.6,0xa39a80)
    for i=0,13 do local a,r=i*2.4,sqrt(i/14)*9.4 egg(s,cos(a)*r,sin(a)*r,1,1.5,.9,.4,({0xb8742c,0xd0983a,0x8a9a44,0x9c5a2a})[i%4+1]) end
    for i=0,4 do local z=78+i*5 limb(s,sin(i)*.5,0,z,sin(i+1)*.5,0,z+5,1.2,1.2,mul(i%2==0 and 0xd8b478 or 0xb48c52,1-i*.16)) end
    for i=-1,1 do limb(s,0,0,78,i*1.6,i*.6,73+abs(i),.6,.15,0xc8a066) end
    thread(s,-4,3,80,0,0,84,2,.34,silk2,3)
  end,{foot=13,density=2,grain=144})
  -- An old loom. Half of its cloth is still there.
  thing('silk_loom',66,66,function(s)
    for d=-1,1,2 do
      limb(s,d*11.5,5,0,d*11.5,5,33,1.7,1.5,wood) limb(s,d*11.5,-6,0,d*11.5,-6,15,1.6,1.5,wood) limb(s,d*11.5,-6,14.6,d*11.5,5,14.6,1.2,1.2,wood2) limb(s,d*11.5,-6,3,d*11.5,5,3,1.1,1.1,wood)
      ball(s,d*11.5,5,34.6,2.1,0xb08c4a)
    end
    limb(s,-13,5,30,13,5,30,1.8,1.8,wood2) limb(s,-13,-6,15,13,-6,15,1.9,1.9,wood2)
    -- The cloth with its bands, and the threads above it.
    for i=0,4 do local a,b=i/9,(i+1)/9 local function p(x,u) return {x,-6+u*11,15.6+u*14} end quad(s,p(-9,a),p(9-i*i*.2,a),p(9-(i+1)^2*.24,b),p(-9,b),i%2==0 and 0x9c2c4a or i==1 and 0xd8b060 or 0x5a3a86) end
    for i=0,9 do local x=-9+i*2 limb(s,x,-6+11*.5,15.6+7,x*.98,5,29.6,.3,.3,i%4==3 and 0x8f7f94 or silk) end
    limb(s,-10,.4,23.4,10,.4,23.4,.8,.8,0xd8c8a0)
    thread(s,-13,5,31,-13,-6,16,4,.4,silk2) thread(s,13,5,33,20,-4,0,3,.4,silk) thread(s,4,5,31,13,-6,16,5,.36,silk2)
  end,{foot=16,density=2,grain=145})
  -- Large spools of coloured thread.
  for v=1,2 do thing('silk_spool_'..v,44,46,function(s)
    local c=v==1 and 0xa22c4c or 0x4a3a9c
    egg(s,0,0,1.4,10,10,1.5,wood) egg(s,0,0,2.6,9.4,9.4,.8,wood2)
    for i=0,6 do egg(s,0,0,4.4+i*2.2,7.6+sin(i*pi/6)*1.2,7.6+sin(i*pi/6)*1.2,1.5,i%2==0 and c or mul(c,1.22)) end
    egg(s,0,0,20.4,10,10,1.4,wood2) egg(s,0,0,21.6,9,9,.8,wood) egg(s,0,0,22.4,2.6,2.6,.7,0x1c1218)
    limb(s,8,-3,12,13,-9,.6,.55,.5,c) limb(s,13,-9,.6,17,-4,.5,.5,.4,c)
    if v==2 then thread(s,-9,2,21,2,-10,3,3,.36,silk2) end
  end,{foot=14,density=2,grain=146}) end
  -- The strings of the great loom rise from a low stone into the dark. Burnt ones are short and black.
  for _,name in ipairs{'silk_harp','silk_harp_burnt'} do thing(name,64,150,function(s)
    local burnt=name=='silk_harp_burnt'
    box(s,0,0,2.2,30,10,4.4,0x3a3460,pi/4) box(s,0,0,5,26,7,1.6,burnt and 0x6d5c4a or 0xb59450,pi/4)
    -- A post at each end carries the knob of a spindle.
    for d=-1,1,2 do local x=d*9.4 limb(s,x,x,4,x,x,burnt and 12 or 19,1.9,1.5,burnt and 0x3c3230 or 0x5a4f8a) if not burnt then ball(s,x,x,21,2.5,0xe0b858) limb(s,x,x,22,x,x,26,.9,.2,0xe0b858) end end
    for i=0,8 do
      local u=(i-4)*1.72
      ball(s,u,u,6.4,1,burnt and 0x4a4038 or 0xf0cc78)
      if burnt then
        limb(s,u,u,6,u+sin(i*2)*1.8,u+cos(i*3)*1.8,9+i%4*2.6,.5,.2,0x2a2024) if i%2==0 then ball(s,u+sin(i*2)*1.8,u+cos(i*3)*1.8,9+i%4*2.6,.8,0xff7a2a,true) end
      else
        -- The strings lean together at the top, and their light fades there.
        for k=0,23 do local a,b=k/24,(k+1)/24 local p,q=u*(1-a*.42),u*(1-b*.42) limb(s,p,p,6+a*118,q,q,6+b*118,.46,.46,mix(0xf8f2ff,0x3a3466,a^.8),k<12) end
        ball(s,u*.9,u*.9,20+i*7%23*2,.9,0xffffff,true)
      end
    end
  end,{foot=16,density=2,grain=147,outline=name~='silk_harp' and nil or false}) end
  -- Tubs of the dyers. The colour never dried.
  for v=1,2 do thing('dye_vat_'..v,46,42,function(s)
    local c=v==1 and 0xc02a56 or 0x6a4ad8
    for i=0,15 do local a=i*pi/8 box(s,cos(a)*8.4,sin(a)*8.4,5.4,3.6,1.9,10.8,i%2==0 and wood2 or 0x8a664a,a+pi/2) end
    for i=0,1 do for k=0,15 do local a,b=k*pi/8,(k+1)*pi/8 limb(s,cos(a)*9.4,sin(a)*9.4,3+i*5.4,cos(b)*9.4,sin(b)*9.4,3+i*5.4,.55,.55,0x5e667a) end end
    egg(s,0,0,9.6,7.6,7.6,.9,c) egg(s,-1.6,1.4,10.2,4,3.6,.5,mul(c,1.35))
    limb(s,3,-2,9,8,5,21,.8,.7,0xb09a78) limb(s,7,-7,10,8.6,-8.6,3,.9,.5,c) egg(s,10,-10,.5,4.6,3.6,.6,mul(c,.8))
  end,{foot=14,density=2,grain=148}) end
  -- Light of the gorge: drops that glow on long threads.
  for v=1,2 do thing('silk_glow_'..v,36,112,function(s)
    for i=0,3 do
      local a=i*1.7+v
      local x,y,low=cos(a)*(3+i),sin(a)*(3+i),22+hash(i,v,3)*26
      for k=0,6 do local z=96+(low-96)*k/7 local w=96+(low-96)*(k+1)/7 limb(s,x+sin(k+i),y,z,x+sin(k+1+i),y,w,.34,.34,mix(0x3a4a68,0xcfe4ff,k/6)) end
      for k=0,2 do ball(s,x+sin(7+i-k*.6),y,low+k*7.5,1.5-k*.35,k==0 and 0xc8f6ff or 0x7cd8ff,true) end
    end
  end,{foot=12,density=2,outline=false}) end
  -- The lamp of the hall: a glowing sac in a stand of bone.
  thing('silk_lamp',34,56,function(s)
    for i=0,2 do local a=i*2.1+.4 limb(s,cos(a)*6,sin(a)*6,0,cos(a)*1.4,sin(a)*1.4,17,1.2,.9,0xcbb896) limb(s,cos(a)*1.4,sin(a)*1.4,17,cos(a)*5.4,sin(a)*5.4,27,.9,.4,0xe8dcc0) end
    egg(s,0,0,18,2.4,2.4,1.6,0xb08c4a) egg(s,0,0,24.6,4.8,4.7,5.6,0xff9ad0,true) egg(s,.4,-.6,24,2.7,2.6,3.2,0xffe4f2,true)
    thread(s,-5,2,27,4,-3,28,-4,.4,silk) thread(s,2,5,26,-3,-5,27,-5,.4,silk2)
  end,{foot=11,density=2,grain=150})
  -- A place where daylight falls through the roof: moss, ferns and small flowers.
  thing('silk_sun',52,34,function(s)
    egg(s,0,0,.4,13,12,1.2,0x5c6e38) egg(s,-2,2,1,9,8.4,1.2,0x7a9244)
    for i=0,30 do local a,r=i*2.4,sqrt(i/31)*11.6 local x,y=cos(a)*r,sin(a)*r limb(s,x,y,.6,x+cos(a)*1.6,y+sin(a)*1.6,3+hash(i,1,1)*4.6,.5,.15,i%3==0 and 0xb8d060 or 0x86a848) end
    for i=0,8 do local a,r=i*2.4+1,2+i*1.1 local x,y,z=cos(a)*r,sin(a)*r,4+hash(i,2,2)*3 limb(s,x,y,0,x,y,z,.35,.3,0x5f8233) ball(s,x,y,z+.4,1,i%3==0 and 0xfff2c4 or i%3==1 and 0xf0b84a or 0xe07a9a) end
    egg(s,8,6,1.6,2.6,2.2,1.8,0x8a7d6c) egg(s,-9,-5,1.2,2.2,1.9,1.5,0x9a8c78)
  end,{foot=15,density=2,grain=151})
  -- Bundles that hang from the roof: a man, two hares and a stag.
  for v=1,3 do thing('silk_bundle_'..v,40,112,function(s)
    local function bag(x,y,top,long,r,c)
      limb(s,x,y,98,x,y,top,.4,.42,silk2) limb(s,x,y,top,x,y,top-long*.45,r*.4,r,c) limb(s,x,y,top-long*.45,x,y,top-long,r,r*.5,mul(c,.93))
      for k=0,3 do local z=top-long*(.2+k*.2) limb(s,x-r*.7,y-r*.7,z,x+r*.7,y-r*.5,z-1.6,.5,.45,silk) limb(s,x+r*.2,y-r*.95,z-2,x+r*.9,y+r*.2,z-.6,.45,.4,silk) end
    end
    if v==1 then bag(0,0,44,34,5.4,0xc9c2d6) for d=-1,1,2 do limb(s,.5,d*1.4,45,2.6,d*1.6,48,1.4,1.1,0x4a3222) end
    elseif v==2 then bag(-5,3,58,17,3.2,0xc2bacf) bag(5,-3,40,16,3.4,0xd2ccde) for d=-1,1,2 do limb(s,5,-3+d*.8,24,5.4,-3+d*1.4,18.6,.7,.4,0xb89a78) end
    else bag(0,0,50,28,6.4,0xbcb4c8) for d=-1,1,2 do limb(s,0,d*2,22,1,d*6,15,.9,.6,0xd8c49a) limb(s,1,d*6,15,3,d*8.6,17,.6,.3,0xd8c49a) limb(s,.4,d*4,18.6,3,d*4.6,13,.6,.3,0xd8c49a) end end
  end,{foot=9,density=2,grain=152}) end
  -- The fires of the great loom stand on three spindles of bone. A kick sends the coals over the floor.
  thing('silk_fire',34,50,function(s)
    for i=0,2 do
      local a=i*2.094+.5
      local x,y=cos(a),sin(a)
      limb(s,x*7,y*7,0,x*4.6,y*4.6,7,.5,1.5,0xd8c8a4) limb(s,x*4.6,y*4.6,7,x*3.2,y*3.2,14.4,1.5,.6,0xd8c8a4)
      for k=0,2 do limb(s,x*(5.4-k*.5),y*(5.4-k*.5),4.8+k*1.8,x*(5.1-k*.5),y*(5.1-k*.5),5.8+k*1.8,1.8,1.8,k%2==0 and 0xa22c4c or 0xc84a68) end
    end
    egg(s,0,0,16,7.2,7.2,3.2,0x9a7434) egg(s,0,0,18,7.6,7.6,1.1,0xd0a04c) egg(s,0,0,18.6,6.4,6.4,1,0x2a1820)
    for i=0,8 do local a,r=i*2.4,sqrt(i/9)*5 ball(s,cos(a)*r,sin(a)*r,19,1.4,i%3==0 and 0xffd060 or i%3==1 and 0xff7a20 or 0xc83a12,true) end
  end,{foot=12,density=2,grain=154})
  thing('silk_fire_down',52,38,function(s)
    for i=0,2 do local a=i*2.094+1.1 limb(s,-5+cos(a)*2,3+sin(a)*2,3,-9+cos(a)*7,7+sin(a)*6,2.4+i*3.4,1.3,.5,0xd8c8a4) end
    egg(s,-1,0,5.4,5.4,7.2,5.6,0x9a7434) egg(s,1.8,-1.8,5.4,4.6,6.2,5,0x2a1820)
    for i=0,17 do local a,r=-.785+(hash(i,3,1)-.5)*1.5,5+hash(i,3,2)*12 ball(s,cos(a)*r,sin(a)*r,.8,1.3-hash(i,3,3)*.6,i%4==0 and 0xff9a30 or i%4==1 and 0xd8481a or 0x4a2c2a,i%4<2) end
  end,{foot=13,density=2,grain=155})
  -- The chest of the Eye: black wood, three bands of silk and eight small stones around a lock.
  for _,name in ipairs{'silk_chest','silk_chest_open'} do thing(name,48,46,function(s)
    local open=name=='silk_chest_open'
    box(s,0,0,1.2,21,16,2.4,0x584a62) box(s,0,0,6.4,17,12,8.4,0x2f2638) box(s,0,-6.1,6.4,17.4,.8,1.4,0x8a6cc0) for d=-1,1,2 do box(s,d*8,0,6.6,1.6,12.8,9,0x8a7448) end
    if open then
      box(s,0,6.6,14.6,17,3,9,0x3a2f46) box(s,0,0,10.7,14.6,9.6,.5,0x120c1a) egg(s,0,0,11,4,3,.6,0x5a3a8a,true)
      thread(s,-7,-5,10,5,-8,1,3,.4,silk) thread(s,6,5,17,10,-3,2,3,.4,silk2)
    else
      for i=0,6 do local y=-6+i*2 box(s,0,y,11+3.4*sin((i+.5)*pi/7),17,2.1,1.6,i%2==0 and 0x3a2f46 or 0x463a54) end
      for d=-1,1,2 do for i=0,6 do box(s,d*8,-6+i*2,11.8+3.4*sin((i+.5)*pi/7),1.7,2.1,1.5,0xa08a54) end end
      -- The eye on the lock, and eight stones around it.
      ball(s,0,-6.6,9.4,2.2,0xd8d0e8) ball(s,0,-8.2,9.4,1.3,0x9a4aff,true) dot(s,0,-9.6,9.4,0x140a20,3,1,2)
      for i=0,7 do local a=i*pi/4 ball(s,cos(a)*3.7,-6.6,9.4+sin(a)*3.2,.62,0xb890ff,true) end
      for i=0,2 do local x=-5+i*5 for k=0,6 do local a,b=k/7*pi,(k+1)/7*pi limb(s,x+i*.6,-6.6*cos(a),9+6.4*sin(a),x-.8+i*.6,-6.6*cos(b),9+6.4*sin(b),.4,.4,silk) end end
    end
    for i=0,7 do local a=i*2.4 egg(s,cos(a)*11,sin(a)*9,.8,2.8,2,1,i%2==0 and silk2 or silk) end
  end,{foot=14,density=2,grain=156}) end
  -- A snare: a tight thread close to the ground, with small bones that rattle.
  thing('silk_snare',66,40,function(s)
    for d=-1,1,2 do limb(s,d*15,d*15,0,d*14.4,d*14.4,5,1.3,.5,0x9a8a6e) thread(s,d*15,d*15,4.4,d*19,d*10,.4,.5,.3,silk2,3) end
    limb(s,-14.6,-14.6,4,14.6,14.6,4,.46,.46,0xffffff)
    for i=-2,2 do if i~=0 then limb(s,i*5,i*5,3.8,i*5+.3,i*5-.3,1.2,.55,.4,bone) ball(s,i*5+.3,i*5-.3,1.1,.8,bone) end end
    skull(s,.6,-.8,2,.55,0xe8dcc0)
  end,{foot=18,density=2,grain=157,outline=false})
  -- The scene draws these pictures, and the map does not hold them: the thread of a spinner, a falling bag of bones and the sign of the Eye.
  thing('silk_strand',14,150,function(s)
    for i=0,29 do local a,b=i/30,(i+1)/30 limb(s,sin(a*9)*.5,0,20+a*138,sin(b*9)*.5,0,20+b*138,.36,.36,mix(0xf4f0ff,0x3a3452,a)) end
    ball(s,0,0,18.6,1.2,0xf6f2ff) ball(s,0,0,20.6,.7,0xffffff) ball(s,.2,0,44,.7,0xe8e2f8) ball(s,.3,0,83,.6,0xb8b0cc)
  end,{foot=6,density=2,outline=false})
  thing('silk_bag',40,62,function(s)
    limb(s,0,0,58,0,0,33,.4,.6,silk) egg(s,0,0,13,10,10,11,0x9a9088) egg(s,0,0,24,6.4,6.4,8,0xb0a69c) limb(s,0,0,30,0,0,35,3,1,0xc8bfb4)
    for i=0,9 do local a,z=i*2.4,5+i*2.1 local r=9.4-abs(z-13)*.32 limb(s,cos(a)*r,sin(a)*r,z,cos(a+.7)*(r+.6),sin(a+.7)*(r+.6),z+5,1,.8,bone) end
    skull(s,6.4,-6.4,14,1.1) skull(s,-4,-8,7,.9,0xd8cbae)
    for i=0,4 do local z=4+i*5.4 local r=9.6-abs(z-13)*.36 for k=0,7 do local a,b=k*pi/4,(k+1)*pi/4 limb(s,cos(a)*r,sin(a)*r,z+k%2*2,cos(b)*r,sin(b)*r,z+(k+1)%2*2,.42,.42,silk) end end
  end,{foot=12,density=2,grain=158})
  thing('silk_eye',26,20,function(s)
    S.face(s,0)
    for i=0,15 do local a,b=i*pi/8,(i+1)*pi/8 limb(s,0,cos(a)*7,8+sin(a)*3.6,0,cos(b)*7,8+sin(b)*3.6,.7,.7,0xd8a8ff,true) end
    ball(s,0,0,8,2.7,0x9a4aff,true) ball(s,1.4,0,8,1.2,0xffffff,true)
    for d=-1,1,2 do for k=0,1 do limb(s,0,d*(3+k*2.6),11.6-k,0,d*(4+k*3.4),14.4-k*1.4,.5,.2,0xd8a8ff,true) end end
  end,{foot=4,density=2,outline=false})
  -- A shaft of light. Alpha values 1 to 12 hold its falloff, and the game gives it the colour of the hour.
  do
    local w,h=168,380
    local s=S.new(w,h,w/2,h-26) s.density=2
    for y=0,h-1 do for x=0,w-1 do
      -- The beam leans, and it is wider at its foot.
      local v=y/h
      local mid=w*(.70-.20*v)
      local half=w*(.10+.17*v)
      local d=abs(x+.5-mid)/half
      -- The foot of the beam is round.
      local foot=(y-(h-26))/22
      if foot>0 then d=sqrt(d*d+foot*foot) end
      if d<1 then
        local streak=.72+.28*sin((x-mid)/half*7+1.3)*sin((x-mid)/half*3)
        local a=12*(1-d*d)*streak*(.25+.75*min(1,v*1.7))
        a=floor(a+hash(x,y,9))
        if a>=1 then put(s,x,y,0xffffff,min(12,a)) end
      end
    end end
    keep('silk_beam',s)
  end
  -- Long strands over the gorge, along the two axes of the map.
  for v=1,2 do thing('silk_span_'..v,150,104,function(s)
    local d=v==1 and 1 or -1
    for i=0,2 do
      local px,py,pz=0,i*3-3,3+i*5
      for k=1,16 do
        local u=k/16
        local a,b,z=u*104,i*3-3+sin(i*2)*8*u,3+i*5+(6-i*4)*u-sin(u*pi)*(9+i*5)
        if v==1 then limb(s,px-50,py,pz,a-50,b,z,.4,.4,i==1 and silk or silk2) else limb(s,py,50-px,pz,b,50-a,z,.4,.4,i==1 and silk or silk2) end
        if i<2 and k%3==1 then if v==1 then limb(s,a-50,b,z,a-49,b+2.6,z+4,.3,.3,silk2) else limb(s,b,50-a,z,b+2.6,49-a,z+4,.3,.3,silk2) end end
        px,py,pz=a,b,z
      end
    end
    egg(s,v==1 and 6 or 1,v==1 and 1 or -6,-3,3.2,2.2,2.4,0xc4bdd2)
  end,{foot=44,density=2,outline=false}) end

  -- Icons -------------------------------------------------------------------------
  -- The first ember: a coal that never goes out, in a cage of silver.
  icon('ember_1',function(s)
    ball(s,0,0,-1,4.4,0xff8a2a,true) ball(s,1.4,-.8,.4,2.6,0xffe89a,true)
    for i=0,3 do local a=i*pi/2+.5 limb(s,0,0,6.4,cos(a)*5.6,sin(a)*5.6,1,.7,.7,0xb8c4dc) limb(s,cos(a)*5.6,sin(a)*5.6,1,0,0,-7,.7,.6,0xb8c4dc) end ball(s,0,0,7.2,1.3,0xe4ecff)
  end)
  icon('spindle_silk',function(s)
    S.face(s,math.rad(20)) limb(s,0,-6.4,-6.4,0,6.6,6.6,.75,.5,0xd8c8a4)
    limb(s,0,-3.4,-3.4,0,-.2,-.2,1.4,4,0xdcd2f4) limb(s,0,-.2,-.2,0,3.6,3.6,4,.9,0xf2ecff) for i=0,2 do limb(s,2.6,-3+i*1.7,-1.4+i*1.5,2.6,-.4+i*1.4,-3.6+i*1.5,.6,.6,0xa89cd0) end
  end)
  icon('web_cloak',function(s)
    S.face(s,0)
    for i=0,6 do egg(s,0,0,5.4-i*1.95,1.6,2.4+i*.76,1.7,i%2==0 and 0x4a4468 or 0x575078) end
    for d=-1,1 do limb(s,1.8,d*.9,5,1.9,d*5.4,-7,.42,.42,0xe8e2f8) end
    for k=1,3 do for d=-1,1,2 do limb(s,2,0,5-k*3.6,2,d*k*1.5,5.6-k*3.7,.38,.38,0xe8e2f8) end end
    ball(s,1.6,0,6,1.5,0xe8dcc0)
  end)
  icon('ninth_eye',function(s)
    S.face(s,0) for i=0,9 do local a=i*.628 ball(s,0,cos(a)*4.4,3.6+sin(a)*3.6,.75,0x8a93a6) end
    egg(s,.4,0,-3,2.4,5,3.6,0x2a2036) egg(s,1.6,0,-3,2,3,2.6,0xffb03a,true) dot(s,4,0,-3,0x1a1026,3,1,3)
    for d=-1,1,2 do for k=0,2 do limb(s,.6,d*3.6,-2-k*1.4,.6,d*(6.6+k*.3),-.6-k*2.6,.55,.3,0x3a3044) end end
  end)
  -- The way back: a coil of rope below a hook.
  icon('silk_rope',function(s)
    S.face(s,0)
    for k=0,2 do for i=0,11 do local a,b=i*pi/6,(i+1)*pi/6 limb(s,k*.9,cos(a)*(5.4-k*.7),-1.6+sin(a)*(5-k*.7),k*.9,cos(b)*(5.4-k*.7),-1.6+sin(b)*(5-k*.7),.95,.95,(i+k)%2==0 and 0xd8b478 or 0xa8844c) end end
    limb(s,.4,0,3,.4,0,8,.8,.8,0xc89c5c) limb(s,2.6,-2.4,2.4,2.6,3.4,-8.4,.9,.5,0xd8b478)
  end)
end

-- The map -----------------------------------------------------------------------------
-- The four plans. Each one draws the same rooms in each build of the map, and only the edge of the rock changes.
-- x goes to the right and down on the screen, y to the left and down.
local GROUND,POOL=1,2
-- rough makes the edge uneven, 0 to 1.
local function round(b,cx,cy,r,v,rough)
  for y=floor(cy-r-2),floor(cy+r+2) do for x=floor(cx-r-2),floor(cx+r+2) do
    local k=r*(1+(b.noise(x*.4+cx,y*.4+cy)-.5)*(rough or 0))
    if (x+.5-cx)^2+(y+.5-cy)^2<k*k then b.set(x,y,v or GROUND) end
  end end
end
local function room(b,x,y,rx,ry,kind) b.rooms[#b.rooms+1]={x=x,y=y,rx=rx,ry=ry,kind=kind} end
local function own(b,name,...) for _,q in ipairs{...} do b.own[#b.own+1]={q[1],q[2],name} end end
local function clamp(v) return max(0,min(1,v)) end
-- Level 1. The hero comes to a balcony and looks down into the nest. Two ways go around it and down to its floor.
local NEST=18
function T.nest(b)
  b.turn=false
  local cx,cy,r=35,35,8.6
  b.lift(function(x,y)
    local dx,dy=x-cx,y-cy
    local d=sqrt(dx*dx+dy*dy)
    if dx>0 and abs(dy)<=2.1 then return NEST*clamp((dx-4.8)/6) end
    if dy>0 and abs(dx)<=2.1 then return NEST*clamp((dy-4.8)/6) end
    return d>r and NEST or 0
  end)
  round(b,cx,cy,r+.7)
  -- The door chamber and the balcony.
  b.area(18.5,18.5,4.8,4.8,GROUND,true) b.way({{19,19},{23,23},{27,27}},4) b.area(26.5,26.5,3.6,3.6,GROUND,true)
  b.up,b.look,b.guard,b.down={19,19},{27,27},{31,30},{34,34}
  -- The way in the east and the way in the south.
  b.way({{22,19},{33,14},{45,17},{52,28},{47,35},{42,35}},3.6)
  b.way({{19,22},{14,33},{17,45},{28,52},{35,47},{35,42}},3.6)
  b.room(37,7,4.4,3.8,'side') b.way({{37,8},{36,15}},3)
  b.room(55,18,3.8,4.6,'camp') b.way({{55,19},{50,24}},3)
  b.room(51,50,5,5,'side') b.way({{51,49},{51,41},{50,33}},3) b.way({{50,51},{42,54},{30,52}},3)
  b.room(8,42,4,4.6,'side') b.way({{9,42},{15,41}},3)
  b.room(20,56,4.6,3.4,'camp') b.way({{21,55},{24,50}},3)
  room(b,52,29,3,3,'camp') room(b,14,32,3,3,'camp')
  own(b,'silk_sun',{17,20},{36,36},{53,52},{38,8})
  own(b,'bone_heap',{29,35},{41,38},{34,41},{7,43},{54,48}) own(b,'silk_bundle',{30,39},{41,31},{39,40},{23,57},{55,16},{25,24})
  b.far=40
end
-- Level 2. Pillars of rock stand in a deep gap, and bridges of silk join them. The stair stands on the pillar in the middle.
function T.gorge(b)
  b.turn=false
  round(b,31,31,20.5,POOL,.3)
  local function pillar(x,y,r) round(b,x+.5,y+.5,r,GROUND,.3) end
  -- A spur of rock reaches out from the first ledge, and another one from the pillar of the stair.
  pillar(46,46,7.4) round(b,41.5,41.5,2.8) pillar(31,31,5.4) round(b,34.6,34.6,2.2)
  pillar(18,46,4.6) pillar(14,30,4.6) pillar(46,18,4.6) pillar(30,14,4.6)
  b.bridge({{42,46.5},{20,46.5}},3) b.bridge({{16.5,45},{16.5,32}},3) b.bridge({{16,31.5},{28,31.5}},3)
  b.bridge({{46.5,42},{46.5,20}},3) b.bridge({{45,16.5},{32,16.5}},3) b.bridge({{31.5,16},{31.5,28}},3)
  b.up,b.look,b.guard,b.down={48,48},{40,40},{35,35},{32,31}
  -- The cold cave, and the rooms behind the rim.
  b.room(55,8,5,4.6,'side') b.way({{54,9},{52,14},{46,18}},3.4)
  b.room(7,54,4.4,4.6,'side') b.way({{8,53},{12,49},{18,46}},3)
  b.room(6,22,3.6,4.6,'side') b.way({{6,23},{9,28},{14,30}},3)
  b.room(22,6,4.6,3.6,'camp') b.way({{23,6},{28,9},{30,14}},3)
  -- A tunnel behind the rim joins the two halves of the gorge.
  b.way({{6,22},{7,13},{13,7},{22,6}},3)
  room(b,18,46,2,2,'camp') room(b,46,18,2,2,'camp')
  b.far=45
end
-- Level 3. A straight hall of the old weavers with pillars. The guard stands behind the basin of the dyers.
function T.hall(b)
  b.turn=false
  local function rect(x0,y0,x1,y1,v) for y=y0,y1 do for x=x0,x1 do b.set(x,y,v or GROUND) end end end
  rect(6,27,13,37) rect(14,27,17,37,POOL) rect(18,27,57,37)
  b.up,b.look,b.guard,b.down={8,32},{13,32},{19,32},{23,32}
  -- The aisles in the north and in the south.
  rect(7,13,9,27) rect(7,13,52,17) rect(50,17,52,27)
  rect(7,37,9,51) rect(7,47,52,51) rect(50,37,52,47)
  -- Two passages cross the pillars.
  rect(35,17,37,27) rect(35,37,37,47)
  rect(16,4,26,9) rect(20,9,21,13) room(b,21,6,5,3,'side')
  rect(36,4,46,9) rect(41,9,42,13) room(b,41,6,5,3,'camp')
  rect(55,8,60,16) rect(52,14,55,15) room(b,57,12,2,4,'side')
  rect(13,55,25,60) rect(18,51,19,55) room(b,19,57,6,2,'side')
  rect(33,55,43,60) rect(38,51,39,55) room(b,38,57,5,2,'camp')
  rect(55,48,60,57) rect(52,49,55,50) room(b,57,53,2,4,'side')
  room(b,28,15,2,2,'camp') room(b,28,49,2,2,'camp') room(b,44,32,3,3,'camp')
  for x=26,54,4 do b.cover[#b.cover+1]={x,29} b.cover[#b.cover+1]={x,35} end
  for x=12,48,6 do b.cover[#b.cover+1]={x,13} b.cover[#b.cover+1]={x,51} end
  -- Rows of eggs that opened long ago, looms and the tubs of the dyers.
  for x=24,56,2 do own(b,'sac_husk',{x,28},{x,36}) end
  for x=14,46,3 do own(b,'sac_husk',{x,16},{x,48}) end
  own(b,'silk_loom',{18,5},{22,5},{38,5},{43,5}) own(b,'silk_spool',{16,8},{26,8},{36,8},{46,8},{33,59})
  own(b,'dye_vat',{14,56},{17,56},{21,56},{24,56},{14,59},{34,56},{42,56})
  own(b,'silk_bundle',{20,30},{28,33},{44,30},{52,34},{30,15},{44,49},{58,55},{57,11})
  b.far=60
end
-- Level 4. A round hall. The hero sees it from a balcony, and two ways go around it and down.
local LOOM=14
function T.loom(b)
  b.turn=false
  local cx,cy,r=30,30,11.6
  b.lift(function(x,y)
    -- The two ways go down in their last part. The rooms behind the hall are as low as the hall.
    if x<25 and y>32 then return y>43 and x<14 and LOOM or LOOM*clamp((y-41)/7) end
    if y<25 and x>32 then return x>43 and y<14 and LOOM or LOOM*clamp((x-41)/7) end
    return sqrt((x-cx)^2+(y-cy)^2)>r+.3 and x+y>cx+cy and LOOM or 0
  end)
  round(b,cx,cy,r)
  b.area(50.5,50.5,5,5,GROUND) b.way({{50,50},{43,43}},5)
  round(b,41.4,41.4,5.2)
  b.up,b.look,b.guard,b.boss={49,49},{41,41},{34,34},{34,34}
  b.hall={29,29,r}
  local function rect(x0,y0,x1,y1) for y=y0,y1 do for x=x0,x1 do b.set(x,y,GROUND) end end end
  -- The west way and the east way.
  rect(18,49,47,52) rect(17,35,21,52) rect(49,18,52,47) rect(35,17,52,21)
  rect(30,55,42,60) rect(35,52,37,55) room(b,36,57,6,2,'side')
  rect(55,30,60,42) rect(52,35,55,37) room(b,57,36,2,6,'side')
  rect(7,44,12,55) rect(12,49,18,51) room(b,9,50,2,5,'camp')
  rect(44,7,55,12) rect(49,12,51,18) room(b,50,9,5,2,'camp')
  -- The treasure lies behind the hall.
  rect(18,18,21,21) rect(15,15,18,18) rect(7,7,15,15)
  b.vault={11,11}
  -- Strings stand around the hall, and four fires burn between them.
  for k=0,11 do local a=k*pi/6+pi/12 own(b,'silk_harp',{floor(cx+cos(a)*10.2),floor(cy+sin(a)*10.2)}) end
  for k=0,3 do local a=k*pi/2 own(b,'silk_fire',{floor(cx+cos(a)*8.2),floor(cy+sin(a)*8.2)}) end
  own(b,'silk_loom',{33,57},{57,33},{39,56}) own(b,'silk_spool',{31,57},{57,31},{9,46},{46,9},{8,53},{53,8})
  b.far=50
end
-- The decoration of the levels ------------------------------------------------------
-- Return the tools for one level. Their coordinates start at the corner of the level.
local function tools(kit,c)
  local t={}
  local x0,y0=c.x0,c.y0
  function t.at(x,y) return kit.at(x0+x,y0+y) end
  function t.free(x,y) return kit.free(x0+x,y0+y) end
  function t.name(x,y) local d=kit.K[kit.things[t.at(x,y)]] return d and d.name end
  function t.floor(x,y,name,only) local i=t.at(x,y) if kit.floors[i]>0 and (not only or kit.floors[i]==kit.F[only]) then kit.floors[i]=kit.F[name] end end
  -- A thing on a free tile without another thing.
  function t.put(x,y,name) if t.free(x,y) and kit.things[t.at(x,y)]==0 then kit.put(x0+x,y0+y,name) return true end end
  -- A thing that must stand there. It takes the place of loose decoration.
  function t.must(x,y,name)
    local d=kit.K[kit.things[t.at(x,y)]]
    if d and (d.wall or d.use) or kit.floors[t.at(x,y)]==0 then error(('No place for %s at %d,%d.'):format(name,x,y),2) end
    kit.put(x0+x,y0+y,name)
    return {x0+x,y0+y}
  end
  function t.clear(x,y) kit.put(x0+x,y0+y,0) end
  function t.spawn(k,x,y,n,o)
    o=o or {} o.t,o.r=o.t or 300,o.r or 1
    -- A stone can lie there. The next free tile is good too.
    for _,q in ipairs{{0,0},{1,0},{0,1},{-1,0},{0,-1},{1,1},{-1,-1},{1,-1},{-1,1}} do
      if t.free(x+q[1],y+q[2]) then return kit.spawn(k,x0+x+q[1],y0+y+q[2],n or 1,o) end
    end
    error(('%s stands in a wall at %d,%d.'):format(k,x,y),2)
  end
  -- A curtain closes a tunnel from wall to wall.
  function t.curtain(x,y,dx,dy)
    for d=-1,1,2 do
      local k=d<0 and 1 or 0
      while k<6 and t.free(x+dx*d*k,y+dy*d*k) do t.put(x+dx*d*k,y+dy*d*k,'silk_veil') k=k+1 end
    end
  end
  return t
end
-- The path of a bridge has its thick band in the middle and open nets beside it.
local function bridges(kit,c)
  local F=kit.F
  local net,walk=F.silknet,F.silkbridge
  local edge={}
  for y=1,62 do for x=1,62 do
    local i=kit.at(c.x0+x,c.y0+y)
    if kit.floors[i]==walk then for _,q in ipairs{1,-1,kit.D.W,-kit.D.W} do if kit.floors[i+q]==0 then edge[#edge+1]=i break end end end
  end end
  for _,i in ipairs(edge) do kit.floors[i]=net end
end
-- The decoration, the secrets, the traps and the creatures of the four levels.
function T.dress(kit,cave)
  local F,D=kit.F,kit.D
  local row=cave.row
  -- The pack finds its places here: the harps, the light from above, the hidden wall, the lever, the chest and the traps.
  local q={harps={},suns={},traps={}}
  row.secret,row.silk='silk_door',q
  local function scan(c,name,list) for y=0,63 do for x=0,63 do if kit.things[kit.at(c.x0+x,c.y0+y)]==D.things[name].id then list[#list+1]={c.x0+x,c.y0+y} end end end end
  -- A snare. dx and dy are the length and the direction of a strand that cuts.
  local function snare(t,x,y,kind,dx,dy) local p=t.must(x,y,'silk_snare') q.traps[#q.traps+1]={p[1],p[2],kind,dx,dy} end
  -- People come back into the webs after an hour of play time.
  local people={t=3600,r=0}

  -- 1. The Dry Nest. Webs lie on the floor, and each one covers four by four tiles.
  local c=cave.levels[1]
  local room=kit.room{cave=row.name,level=1,rx=2,ry=2,way=1,long=5,x=c.x0+47,y=c.y0+9,name='The Hidden Nest'}
  local t=tools(kit,c)
  for _,w in ipairs{{36,32},{28,36},{16,16},{48,28},{52,48},{12,36},{36,8},{20,48},{40,16},{32,52}} do
    for y=w[2],w[2]+3 do for x=w[1],w[1]+3 do t.floor(x,y,'nestorb','nestdust') end end
  end
  scan(c,'silk_sun',q.suns)
  -- The room behind the wall of webs belonged to the weavers.
  local hx,hy=room.x-c.x0,room.y-c.y0
  for _,w in ipairs{{-2,-2},{2,-2},{-2,2},{2,2}} do kit.put(room.x+w[1],room.y+w[2],'wall_nestwall') end
  kit.put(room.door[1],room.door[2],'wall_nestcrack') q.wall=room.door
  kit.chest(room.x,room.y-2,3) kit.skip(room.x,room.y-2,'the hidden nest')
  -- The entry in the west stays free.
  t.must(hx-2,hy+1,'silk_spool') t.must(hx-1,hy-2,'candles') t.must(hx+1,hy-2,'candles')
  t.spawn('silk_dead',hx+1,hy+1,1,people)
  for y=-2,2 do for x=-2,2 do if abs(x)+abs(y)<4 then t.floor(hx+x,hy+y,'silkfelt') end end end
  t.curtain(14,41,0,1) t.curtain(37,11,1,0) t.curtain(50,44,1,0)
  snare(t,29,15,'bag') snare(t,15,37,'bag') snare(t,50,40,'bag')
  t.clear(25,24)
  t.spawn('silk_dead',25,24,1,people) t.spawn('silk_victim',54,20,1,people) t.spawn('silk_brood',39,40,1,{t=900,r=0})
  t.spawn('rat',34,15,2) t.spawn('rat',16,44,3) t.spawn('rat',20,55,3)
  t.spawn('spider',38,8,2) t.spawn('spiderling',52,29,4) t.spawn('spider',52,28,1) t.spawn('spider',14,32,2)
  t.spawn('spider',8,42,2) t.spawn('spiderling',9,44,3) t.spawn('spider',55,17,1) t.spawn('widow',51,51,1,{t=600}) t.spawn('spiderling',50,49,4)
  t.spawn('spiderling',36,37,4) t.spawn('spider',38,33,1)

  -- 2. The Web Gorge. The cold cave has its own floor and walls.
  c=cave.levels[2]
  t=tools(kit,c)
  bridges(kit,c)
  for y=2,16 do for x=48,62 do
    local i=t.at(x,y)
    if (x-55)^2+(y-8)^2<66 then
      if kit.things[i]==D.things.wall_gorgewall.id then kit.put(c.x0+x,c.y0+y,'wall_frostwall') end
      if kit.floors[i]>0 then kit.floors[i]=F.frost end
    end
  end end
  for _,w in ipairs(kit.places.chests) do if w.x>=c.x0+48 and w.x<c.x0+63 and w.y>=c.y0 and w.y<c.y0+16 then w.tier=4 end end
  -- Great webs hang between the bridges.
  local function hang(x,y,name) if kit.floors[t.at(x,y)]==0 and kit.things[t.at(x,y)]==0 then kit.put(c.x0+x,c.y0+y,name) else error(('No gap for %s at %d,%d.'):format(name,x,y)) end end
  hang(24,38,'silk_orb') hang(38,24,'silk_orb') hang(24,24,'silk_orb')
  hang(36,43,'silk_span_1') hang(22,43,'silk_span_2') hang(43,36,'silk_span_1') hang(43,24,'silk_span_2')
  snare(t,31,46,'strand',13,0) snare(t,46,30,'strand',0,13) snare(t,31,22,'strand',0,8)
  t.curtain(12,49,0,1) t.curtain(9,28,0,1) t.curtain(51,14,0,1)
  t.spawn('silk_dead',43,50,1,people) t.spawn('silk_victim',8,24,1,people) t.spawn('silk_dead',9,55,1,people)
  t.spawn('spider',18,47,2) t.spawn('spiderling',14,30,4) t.spawn('frost_spinner',46,17,1) t.spawn('spider',30,14,2) t.spawn('spiderling',29,12,2)
  t.spawn('widow',22,6,1,{t=600}) t.spawn('spiderling',21,7,3) t.spawn('spider',7,54,2) t.spawn('spiderling',8,53,3) t.spawn('spider',6,21,2)
  t.spawn('frost_spinner',55,8,3,{t=480}) t.spawn('frost_spinner',53,12,1)

  -- 3. The Egg Hall. Live sacs hang between the old husks.
  c=cave.levels[3]
  t=tools(kit,c)
  for _,w in ipairs{{32,28},{34,28},{36,28},{42,36},{44,36},{46,36},{50,28},{52,28},{54,28},{26,16},{29,16},{32,16},{29,48},{32,48},{35,48}} do t.clear(w[1],w[2]) t.spawn('egg_sac',w[1],w[2],1,{t=600,r=0}) end
  for _,w in ipairs{{36,21},{36,43},{8,20},{51,24},{8,44}} do t.clear(w[1],w[2]) t.spawn('venom_sac',w[1],w[2],1,{t=600,r=0}) end
  q.lever=t.must(21,27,'silk_lever')
  row.ropes[1].drop=true kit.put(row.ropes[1].x,row.ropes[1].y,'silk_hole')
  -- The Eye lies between candles at the end of the nave.
  q.chest=t.must(56,32,'silk_chest')
  for _,w in ipairs{{56,30},{56,34},{54,30},{54,34},{57,31},{57,33}} do t.clear(w[1],w[2]) t.must(w[1],w[2],'candles') end
  for y=30,34 do for x=54,57 do t.floor(x,y,'silkfelt') end end
  for _,w in ipairs{{58,50},{56,55},{59,56},{20,60}} do t.clear(w[1],w[2]) t.must(w[1],w[2],'nightiron_rock') end
  t.curtain(20,11,1,0) t.curtain(41,11,1,0) t.curtain(18,53,1,0) t.curtain(38,53,1,0) t.curtain(53,14,0,1) t.curtain(53,49,0,1)
  t.spawn('night_spinner',21,15,1,{t=600}) t.spawn('night_spinner',44,15,1,{t=600}) t.spawn('night_spinner',22,49,1,{t=600}) t.spawn('night_spinner',44,49,1,{t=600})
  t.spawn('spiderling',28,32,4) t.spawn('widow',45,32,1,{t=600}) t.spawn('spiderling',47,31,2) t.spawn('frost_spinner',57,12,2,{t=480}) t.spawn('widow',58,53,1,{t=600})
  t.spawn('spider',41,7,2) t.spawn('spider',39,57,2)
  t.spawn('silk_weaver',19,57,1,{t=60,r=0,on='silk_captive'}) t.spawn('silk_brood',40,6,1,{t=900,r=0}) t.spawn('silk_victim',21,7,1,people) t.spawn('silk_dead',57,9,1,people)

  -- 4. The Loom, with a picture in its floor.
  c=cave.levels[4]
  t=tools(kit,c)
  -- Nothing loose lies on the picture, because the fight needs the ground.
  for y=24,35 do for x=24,35 do local d=kit.K[kit.things[t.at(x,y)]] if d and (x-29.5)^2+(y-29.5)^2<36 and d.name~='silk_fire' then t.clear(x,y) end end end
  for j=0,2 do for i=0,2 do for y=0,3 do for x=0,3 do t.floor(24+i*4+x,24+j*4+y,'loomrose'..(j*3+i+1),'loomfloor') end end end end
  scan(c,'silk_harp',q.harps)
  q.hall={c.x0+30,c.y0+30}
  -- Places with a view of the next danger: x, y, the distance where the view begins and the way of the camera in pixels.
  local nest,gorge=cave.levels[1],cave.levels[2]
  q.views={{nest.x0+27,nest.y0+27,6,-46},{gorge.x0+40,gorge.y0+40,6,46},{c.x0+39,c.y0+39,8,56}}
  snare(t,19,44,'string',0,11) snare(t,44,19,'string',11,0)
  t.curtain(20,41,1,0) t.curtain(41,20,0,1) t.curtain(17,16,0,1)
  for _,w in ipairs{{9,13},{13,9},{41,58}} do t.clear(w[1],w[2]) t.must(w[1],w[2],'nightiron_rock') end
  t.spawn('spiderling',37,51,4) t.spawn('frost_spinner',20,50,2,{t=480}) t.spawn('night_spinner',51,31,1,{t=600}) t.spawn('spiderling',50,28,3)
  t.spawn('widow',36,57,1,{t=600}) t.spawn('spider',33,58,2) t.spawn('spider',57,34,2) t.spawn('frost_spinner',9,50,1,{t=480}) t.spawn('night_spinner',50,9,1,{t=600})
  t.spawn('spiderling',19,20,5) t.spawn('silk_victim',38,58,1,people) t.spawn('silk_brood',58,40,1,{t=900,r=0}) t.spawn('silk_dead',8,47,1,people)
end
-- The Frost Spinners live in the cold of the Rime Vault too, and the weaver has a loom in Rowanmere that stands empty at first.
function T.around(kit)
  for _,w in ipairs{{2,2},{3,1}} do
    local x,y=kit.spot('Rime Vault',w[1],nil,nil,9)
    kit.spawn('frost_spinner',x,y,w[2],{t=480,r=2})
  end
  local town=kit.places.towns[1]
  local x,y=town.x-8,town.y+8
  kit.late('The loom of Marit',x-2,y-3,x+3,y+2)
  for _,w in ipairs{{-1,-1,'silk_loom'},{1,-2,'silk_spool'},{-1,1,'silk_spool'},{2,-1,'crate'}} do
    if not kit.free(x+w[1],y+w[2]) or kit.things[kit.at(x+w[1],y+w[2])]>0 then error('The place of the weaver in Rowanmere is not free.') end
    kit.put(x+w[1],y+w[2],w[3])
  end
  local p=kit.person('silk_weaver','weaver_woman',x,y,{name='Marit',title='the weaver',town=1,roam=0})
  p.on='silk_weaver'
end
function T.world(kit)
  math.randomseed(8191)
  local wood
  for _,s in ipairs(kit.places.sites) do if s.name=='Webwood' then wood=s end end
  local cave=kit.dungeon{name='The Silk Deeps',title='The webs below Webwood',ex=wood.x+9,ey=wood.y-6,tier=3,tune='silk',boss='old_spindle',bossTime=1800,door='silk_gate',space=4,levels={
    {plan=T.nest,title='The Dry Nest',tier=2,mobs={},guard='widow',look={floor='nestdust',wall='nestwall',rim='nestdust',cliff='dirt',natural=true,pool='gorge',lamp='silk_sun',cover='stalagmite',decor={'bones','web','bone_heap','rubble','web','roots','silk_web'},features={{'web',n=10},{'silk_web',n=5,size=4}}},dark={.35,.28,.2},lampStep=19},
    {plan=T.gorge,title='The Web Gorge',mobs={},guard='night_spinner',look={floor='gorgestone',wall='gorgewall',rim='gorgestone',cliff='rock',bridge='silkbridge',natural=true,pool='gorge',lamp='silk_glow',cover='stalagmite',decor={'stalagmite','web','rubble','bones','silk_web'},features={{'web',n=6}}},dark={.17,.24,.39},lampStep=11},
    {plan=T.hall,title='The Egg Hall',mobs={},guard='night_spinner',rope=true,look={floor='weavefloor',wall='weavewall',rim=false,natural=false,pool='waterpool',lamp='silk_lamp',cover='silk_pillar',decor={'sac_husk','silk_spool','sac_husk','rubble','bones','silk_web'}},dark={.34,.18,.27},lampStep=14},
    {plan=T.loom,title='The Loom',tier=4,mobs={},look={floor='loomfloor',wall='loomwall',rim='loomfloor',cliff='rock',natural=false,pool='gorge',lamp='brazier',cover='silk_harp',decor={'silk_spool','sac_husk','bones','silk_loom'}},dark={.24,.21,.35},lampStep=16}
  }}
  T.dress(kit,cave)
  T.around(kit)
end

-- The weaver stands alone, so she can have more shapes than a person of a crowd.
-- The search for dense views also gets what the fight in the cave adds: 15 webs of Old Spindle, 4 threads, and the falling bags.
function T.limits(kit)
  kit.limits.weaver_woman=150
  local World=kit.World
  local list
  kit.dense[#kit.dense+1]=function(scene,x,y)
    if not list then
      list={}
      for i=1,21 do list[i]={sprite=require('render').sprites[i<16 and 'silk_web_1' or i<20 and 'silk_strand' or 'silk_bag']} scene.count=scene.count+1 scene.list[scene.count]=list[i] end
    end
    local d=World.level(x,y)
    local far=not (d and d.name=='The Silk Deeps')
    for i,e in ipairs(list) do
      -- Away from the cave they stand outside of the view, and the renderer leaves them out.
      e.x,e.y=x+cos(i*2.4)*(1+i*.2)+(far and 400 or 0),y+sin(i*2.4)*(1+i*.2)
      e.z,e.depth=World.z(x,y),e.x+e.y
    end
  end
end

-- The rules test. It walks through the whole cave, fights Old Spindle and proves that each mark can be left in time.
function T.test(kit)
  local G,M,X,D,P,World,check,run=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.run
  local ids,W,LAND=D.things,D.W,D.LAND
  local step=1/30
  local cave for _,d in ipairs(P.dungeons) do if d.name=='The Silk Deeps' then cave=d end end
  local S,rope=cave.silk,cave.ropes[1]
  local h
  local heard,said={},{}
  local sound,say=G.sound,G.say
  G.sound=function(id,...) heard[id]=(heard[id] or 0)+1 return sound(id,...) end
  G.say=function(s,...) said[#said+1]=s return say(s,...) end
  local opened local open=G.open G.open=function(id,m) opened=id return open(id,m) end
  local function told(s) for _,q in ipairs(said) do if q:find(s,1,true) then return true end end return false end
  local function name(x,y) return World.name(y*W+x) end
  local function origin(l) local v=cave.levels[l] return floor(v.ux/64)*64,LAND+floor((v.uy-LAND)/64)*64 end
  local function level() local d,l=World.level(h.x,h.y) return d==cave and l or nil end
  local function count(id) local n=0 for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead then n=n+1 end end return n end
  local function tick() G.update(step,0,0) M.update(step) end
  local function start(flags) kit.new() kit.strong() kit.clean() h=kit.hero() h.cool=0 for _,f in ipairs(flags or {}) do h.flags[f]=true end G.tell('load',h,{hero=h}) said={} end
  local function put(x,y) h.x,h.y=x,y h.z=World.z(x,y) h.root,h.slow,h.stun,h.poison=0,0,0,nil G.focus,G.focusT=nil,0 end
  -- Press the button at the thing of that kind.
  local function press(kind) G.findFocus() check('the button for '..kind,G.focus and G.focus.kind==kind,G.focus and G.focus.kind) h.cool=0 M.act(false) end
  -- Walk with the direction buttons. The way goes over free tiles, and a sharp eye keeps away from the snares.
  local function web(x,y) return ids[World.thing[y*W+x]] and ids[World.thing[y*W+x]] or none end
  local function way(gx,gy,near)
    local x0,y0=floor(h.x),floor(h.y)
    local from,list,i={[y0*W+x0]=-1},{y0*W+x0},1
    while list[i] do
      local k=list[i] i=i+1
      local x,y=k%W,floor(k/W)
      if abs(x-gx)+abs(y-gy)<=(near or 0) then
        local l={} while k>=0 do table.insert(l,1,{k%W+.5,floor(k/W)+.5}) k=from[k] end
        return l
      end
      for _,q in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do
        local u,v=x+q[1],y+q[2]
        local j=v*W+u
        if not from[j] and (abs(u-gx)+abs(v-gy)>0 or near==0) and World.clear(u+.5,v+.5,.26) and World.way(x+.5,y+.5,u+.5,v+.5,.26) and D.things[World.thing[j]]~=ids.silk_snare then from[j]=k list[#list+1]=j end
      end
    end
  end
  local function toward(x,y) local dx,dy=x-h.x,y-h.y return 16*(dx-dy),8*(dx+dy) end
  local walked=0
  local function walk(gx,gy,near)
    local l=way(gx,gy,near)
    check(('a way to %d,%d'):format(gx,gy),l)
    for _,q in ipairs(l) do
      local t=0
      while (h.x-q[1])^2+(h.y-q[2])^2>.04 do
        G.update(step,toward(q[1],q[2])) M.update(step)
        t=t+step
        if t>8 then error(('The hero cannot walk to %.1f,%.1f in level %s.'):format(q[1],q[2],tostring(level()))) end
      end
      walked=walked+t
    end
    G.focusT=0 tick()
  end
  -- Take a stair or a rope. A journey brings the creatures of the new place, and this walk goes without them.
  local function climb(kind) press(kind or 'enter') G.mobs,G.spawnT={},1e9 run(.6) end
  local function stair(x,y,l) walk(x,y,1) climb() check('the stair leads to level '..tostring(l),level()==l,level()) end

  -- The data ------------------------------------------------------------------------------------
  check('four levels below Webwood',#cave.levels==4 and cave.tier==3 and cave.secret=='silk_door')
  check('the queen and her days',X.creatures.old_spindle.hp==900 and X.creatures.old_spindle.boss.days==3)
  check('the brood',X.creatures.frost_spinner.hp==64 and X.creatures.night_spinner.hp==130 and X.creatures.spiderling.hp==12)
  check('what her silk makes',X.items.web_cloak.webwalk and X.items.web_cloak.climb and X.items.harp_bow.tie)
  do
    -- Each level has its own floor, wall, light and tune.
    local floors,walls,lamps={},{},{}
    for l=1,4 do
      local a,b=origin(l)
      local n,most={},nil
      for y=b,b+63 do for x=a,a+63 do
        local k=y*W+x
        local f,t=World.floor[k],World.thing[k]
        if World.clear(x+.5,y+.5,.26) then n[f]=(n[f] or 0)+1 if not most or n[f]>n[most] then most=f end end
        local w=t>0 and D.things[t].wall if w then walls[l]=walls[l] or w end
      end end
      check('the floor of level '..l..' is new',most and not floors[most]) floors[most]=true
      check('the wall of level '..l..' is new',walls[l] and not lamps[walls[l]]) lamps[walls[l]]=true
      check('the dark of level '..l,cave.levels[l].dark)
    end
    -- The new ore is in the levels 3 and 4 only.
    local ore={0,0,0,0} local all=0
    for k=0,W*D.H-1 do if World.thing[k]==ids.nightiron_rock.id then
      all=all+1
      local d,l=World.level(k%W+.5,floor(k/W)+.5) if d==cave then ore[l]=ore[l]+1 end
    end end
    check('nightiron below the webs',ore[1]==0 and ore[2]==0 and ore[3]>=2 and ore[4]>=2,table.concat(ore,' '))
    check('nightiron needs a skill',X.items.nightiron_ore.mining and X.items.nightiron_ore.mining>60)
    check('the Rime Vault has Frost Spinners',(function() for _,s in ipairs(P.spawns) do local d=World.level(s.x,s.y) if s.k=='frost_spinner' and d and d.name=='Rime Vault' then return true end end end)())
  end
  do
    -- One view of 320 by 240 pixels, with a border for creatures that come closer. A creature on the roof counts too.
    local most,where=0,nil
    for _,p in ipairs(P.spawns) do local d,l=World.level(p.x,p.y) if d==cave then
      local n=0
      for _,q in ipairs(P.spawns) do
        local dx,dy=q.x-p.x,q.y-p.y
        if abs(dx-dy)*16<170 and abs(dx+dy)*8<130 and World.level(q.x,q.y)==d then n=n+(q.n or 1) end
      end
      if n>most then most,where=n,l end
    end end
    check('at most 14 creatures in one view',most<=14,most..' in level '..tostring(where))
  end

  -- The door ------------------------------------------------------------------------------------
  local ex,ey=cave.ex,cave.ey
  start()
  local index for i,d in ipairs(P.dungeons) do if d==cave then index=i end end
  check('the webs are over the stair',name(ex,ey)=='silk_gate')
  put(ex+.5,ey+2.2) G.visit()
  check('the map does not tell the secret',not h.found[index])
  h.gear.weapon,h.gear.shield=G.item('mace'),nil h.pack={} G.recalc()
  press('silk_gate') run(3)
  check('a mace does not cut webs',not h.flags.silk_door and told'blade' and name(ex,ey)=='silk_gate')
  h.pack={G.item('hatchet')} press('silk_gate') run(.8) check('the first cut is not enough',not h.flags.silk_door) run(3)
  check('a hatchet opens the door',h.flags.silk_door and name(ex,ey)=='silk_mouth' and h.found[index])
  start() check('a new hero finds the door shut',name(ex,ey)=='silk_gate')
  G.mark('circle',ex+.5,ey+1,{r=1,time=.3,dmg=1,source=h,kind='fire'}) run(.6)
  check('fire opens the door',h.flags.silk_door and name(ex,ey)=='silk_mouth')

  -- From the door to the queen and back, without the rope -----------------------------------------
  local v=cave.levels
  local function down(l) stair(v[l].dx,v[l].dy,l+1) end
  local function up(l) stair(v[l].ux,v[l].uy,l>1 and l-1 or nil) end
  local far
  start() h.hp,h.max=1e6,1e6
  put(ex+.5,ey+3.5) walk(ex,ey,1) press('silk_gate') run(3) check('the door is open',h.flags.silk_door)
  walked=0
  stair(ex,ey,1) down(1) down(2) down(3)
  walk(v[4].bx,v[4].by,1) check('the hero stands before the loom',level()==4)
  local ahead=walked walked=0
  up(4) up(3) up(2) up(1)
  far=walked
  check('the hero is back in the wood',h.y<LAND and G.dist(h,{x=ex+.5,y=ey+.5})<5)
  check('the walk has a fair length',ahead>40 and ahead<240,('%.0f s'):format(ahead))
  -- The way back with the rope. Its lever is on the way to the last stair.
  start{'silk_door'} h.hp,h.max=1e6,1e6
  check('no rope yet',name(rope.x,rope.y)=='silk_hole' and name(rope.tx,rope.ty)=='shaft' and name(S.lever[1],S.lever[2])=='silk_lever')
  put(ex+.5,ey+2.5) stair(ex,ey,1) down(1) down(2)
  walk(rope.x,rope.y,1) press('silk_hole') check('the shaft has no rope',level()==3 and told'let it down')
  walk(S.lever[1],S.lever[2],1) press('silk_lever') run(.5)
  check('the lever lets the rope down',h.flags.silk_rope and h.ropes[rope.key] and name(rope.x,rope.y)=='rope' and name(rope.tx,rope.ty)=='shaft_open' and name(S.lever[1],S.lever[2])=='silk_lever_down')
  down(3) walk(v[4].bx,v[4].by,1)
  walked=0
  up(4) walk(rope.x,rope.y,1) climb(ids.rope.use)
  check('the rope leads out of the deep',level()~=3 and level()~=4)
  if level() then walk(v[1].ux,v[1].uy,1) climb() end
  check('the rope is a short way',h.y<LAND and walked<far*.7,('%.0f s and %.0f s'):format(walked,far))
  walk(rope.tx,rope.ty,1) climb(ids.shaft_open.use) check('the rope leads down too',level()==3)

  -- A save in the third level ----------------------------------------------------------------------
  do
    start{'silk_door','silk_wall'}
    put(v[3].ux+1.5,v[3].uy+.5) h.x,h.y=G.place(h.x,h.y) walk(S.lever[1],S.lever[2],1) press('silk_lever') run(.5)
    local x,y=h.x,h.y
    local text=M.pack()
    start() check('another hero has none of it',name(rope.x,rope.y)=='silk_hole' and name(S.wall[1],S.wall[2])=='wall_nestcrack' and name(ex,ey)=='silk_gate')
    M.unpack(assert(M.parse(text))) h=G.hero kit.clean() run(.5)
    check('the save keeps the place',level()==3 and abs(h.x-x)<.1 and abs(h.y-y)<.1)
    check('the save keeps the door, the wall and the rope',name(ex,ey)=='silk_mouth' and name(S.wall[1],S.wall[2])~='wall_nestcrack' and name(rope.x,rope.y)=='rope' and name(rope.tx,rope.ty)=='shaft_open' and name(S.lever[1],S.lever[2])=='silk_lever_down')
    h.hp,h.max=1e6,1e6
    down(3) check('the hero goes on after the load',level()==4) up(4) up(3) up(2) up(1) check('and comes out',h.y<LAND)
  end

  -- The hero can reach each thing with a use, and each creature.
  do
    start{'silk_door','silk_wall'}
    local n=0
    for l=1,4 do
      local a,b=origin(l)
      put(G.place(v[l].ux+.5,v[l].uy+.5))
      local seen,list,i={[floor(h.y)*W+floor(h.x)]=true},{floor(h.y)*W+floor(h.x)},1
      while list[i] do
        local k=list[i] i=i+1
        for _,j in ipairs{k+1,k-1,k+W,k-W} do if not seen[j] and World.way(k%W+.5,floor(k/W)+.5,j%W+.5,floor(j/W)+.5,.26) then seen[j]=true list[#list+1]=j end end
      end
      local function near(x,y) for q=-1,1 do for p=-1,1 do if seen[(y+q)*W+x+p] then return true end end end end
      for y=b,b+63 do for x=a,a+63 do local t=World.thing[y*W+x] if t>0 and D.things[t].use then n=n+1 check(('the hero can reach %s at %d,%d in level %d'):format(D.things[t].name,x-a,y-b,l),near(x,y)) end end end
      for _,q in ipairs(P.spawns) do if q.x>=a and q.x<a+64 and q.y>=b and q.y<b+64 then n=n+1 check(('the hero can reach %s at %d,%d in level %d'):format(q.k,q.x-a,q.y-b,l),near(q.x,q.y)) end end
    end
    check('the cave is full of things',n>100,n)
  end

  -- The hidden room and the Ninth Eye -----------------------------------------------------------------
  do
    start{'silk_door'} h.hp,h.max=1e6,1e6
    local a,b=origin(1)
    put(v[1].ux+.5,v[1].uy+1.5) h.x,h.y=G.place(h.x,h.y)
    check('the wall is shut',not World.clear(S.wall[1]+.5,S.wall[2]+.5,.2) and name(S.wall[1],S.wall[2])=='wall_nestcrack')
    walk(S.wall[1],S.wall[2],1) press('silk_wall') run(2)
    check('the wall opens',h.flags.silk_wall and World.clear(S.wall[1]+.5,S.wall[2]+.5,.2))
    walk(S.wall[1],S.wall[2],0)
    -- No other way leads to the room, and a chest stands in it.
    local chest for y=S.wall[2]-9,S.wall[2]+9 do for x=S.wall[1]-9,S.wall[1]+9 do if name(x,y)=='chest' and way(x,y,1) then
      World.set(S.wall[1],S.wall[2],'wall_nestcrack') h.x,h.y=v[1].ux+.5,v[1].uy+1.5 h.x,h.y=G.place(h.x,h.y) if not way(x,y,1) then chest=true end World.set(S.wall[1],S.wall[2],nil) h.x,h.y=S.wall[1]+.5,S.wall[2]+.5
    end end end
    check('a chest behind the wall',chest)
    -- The Eye hurts its owner until he stands in the light of the day.
    start{'silk_door'} local x,y=G.place(S.chest[1]+.5,S.chest[2]+1.5) put(x,y)
    if G.dist(h,{x=S.chest[1]+.5,y=S.chest[2]+.5})>1.6 then walk(S.chest[1],S.chest[2],1) end
    press('silk_chest') run(.2)
    check('the Eye is in the pack',G.count('ninth_eye')==1 and h.flags.silk_eye and name(S.chest[1],S.chest[2])=='silk_chest_open')
    local hp=h.hp run(7) check('the Eye hurts its owner',h.hp<hp-h.max*.02,('%.1f of %.0f'):format(hp-h.hp,h.max)) run(6) check('the Eye calls the brood',count('spiderling')>=2)
    G.mobs={} h.hp=h.max*.2 run(8) check('the Eye does not kill',not h.shade and h.hp>1)
    G.travel(ex+.5,ey+3.5) run(.5) kit.clean() h.hp=h.max*.5 check('the light ends the curse',h.flags.silk_curse) hp=h.hp run(7) check('no pain in the light',h.hp>=hp)
    local px,py=G.place(v[1].ux+.5,v[1].uy+1.5) put(px,py) hp=h.hp run(7) check('and no pain below again',h.hp>=hp)
    check('its curse makes it strong',X.items.ninth_eye.fixed.crit==8 and X.items.ninth_eye.sees)
    -- A hero who leaves the Eye in the cave finds it in its chest again.
    start{'silk_door','silk_eye'} G.travel(ex+.5,ey+3.5) G.visit() check('the Eye goes back to its chest',not h.flags.silk_eye and name(S.chest[1],S.chest[2])=='silk_chest')
  end

  -- Webs ------------------------------------------------------------------------------------------------
  local a,b=origin(4)
  local hx,hy=S.hall[1]+.5,S.hall[2]+.5
  -- The free middle of the hall is the ground for the next checks.
  local function field(flags) start(flags or {'silk_door'}) for y=floor(hy)-7,floor(hy)+7 do for x=floor(hx)-7,floor(hx)+7 do local n=name(x,y) if n=='silk_web' or n=='silk_curtain' then World.set(x,y,nil) end end end put(hx,hy) said={} end
  local function clear(x,y) return World.thing[floor(y)*W+floor(x)]==0 end
  do
    local curtain for i,t in ipairs(D.things) do if t.web and t.thick then curtain=t.name break end end
    check('a thick web',curtain)
    local function cross(thing,cloak)
      field() if cloak then h.gear.cloak=G.item('web_cloak') G.recalc() end
      if thing then World.set(floor(hx)+2,floor(hy),thing) end
      local t=0 while h.x<hx+4 and t<9 do G.update(step,toward(hx+6,hy)) M.update(step) t=t+step end
      local left=not clear(hx+2,hy) World.set(floor(hx)+2,floor(hy),nil)
      return t,left
    end
    local free=cross() local thin,left=cross('silk_web')
    check('a web slows the hero',thin>free+.12 and left and h.flags.silk_webs,('%.2f %.2f'):format(free,thin))
    local thick,still=cross(curtain) check('a curtain holds him',thick>free+.8 and not still,('%.2f %.2f'):format(free,thick))
    check('the Web Cloak walks through webs',abs(cross('silk_web',true)-free)<.05 and abs(cross(curtain,true)-free)<.05)
    field() World.set(floor(hx),floor(hy),curtain) h.air=30 run(.2) check('no web holds a flier',not clear(hx,hy) and (h.root or 0)<=0) h.air=nil World.set(floor(hx),floor(hy),nil)
    -- What removes a web.
    local function hit(id,o)
      field() h.gear.shield=nil h.gear.weapon=G.item(id,1,o) G.recalc() h.fx,h.fy,h.cool=1,0,0
      World.set(floor(hx)+1,floor(hy),'silk_web') G.attack() run(1.4)
      local gone=clear(hx+1,hy) World.set(floor(hx)+1,floor(hy),nil) return gone
    end
    check('a blade cuts a web',hit'longsword') check('an axe cuts a web',hit'greataxe') check('a mace does not',not hit'mace') check('a burning mace does',hit('mace',{mat='ember'}))
    -- Fire goes from one web to the next.
    field() for i=1,4 do World.set(floor(hx)+i,floor(hy)+2,'silk_web') end
    G.mark('circle',hx+1,hy+2,{r=.6,time=.2,dmg=1,source=h,kind='fire'}) run(.35) check('fire takes the first web',clear(hx+1,hy+2) and not clear(hx+4,hy+2)) run(1.2) check('and then the last one',clear(hx+4,hy+2))
    run(601) check('the webs grow again',not clear(hx+1,hy+2) and not clear(hx+4,hy+2)) for i=1,4 do World.set(floor(hx)+i,floor(hy)+2,nil) end
    -- Small creatures hang in it, and the brood walks over it.
    for _,q in ipairs{{'wolf',true},{'rat',true},{'spiderling',false},{'spider',false},{'troll',false}} do
      field() World.set(floor(hx)+3,floor(hy),'silk_web')
      local m=G.spawn(q[1],hx+3,hy) m.x,m.y,m.cool,m.ability=hx+3,hy,9,99 run(.3)
      check((q[2] and 'a web holds the ' or 'no web holds the ')..q[1],((m.root or 0)>1)==q[2]) World.set(floor(hx)+3,floor(hy),nil)
    end
  end

  -- The cloak, the bow and the loom ---------------------------------------------------------------------
  do
    start{'silk_door'} h.gear.cloak=G.item('web_cloak') G.recalc() check('the cloak makes a climber',h.climber)
    put(ex+.5,ey+2.5) local x,y=G.place(rope.tx+.5,rope.ty+1.2) put(x,y)
    if level()==nil or level()==1 then walk(rope.tx,rope.ty,1) climb(ids.shaft_open.use) check('the cloak goes down the shaft at once',level()==3) end
    h.gear.cloak=nil G.recalc() check('no cloak and no climb',not h.climber)
    -- The third arrow ties the foe.
    field() h.gear.shield=nil h.gear.weapon=G.item('harp_bow') h.pack={G.item('arrow',50)} G.recalc() h.skills.archery=100
    local m=G.spawn('troll',hx+4,hy) m.def=setmetatable({sight=0,regen=0,ar=-900},{__index=m.def}) m.hp,m.max,m.cool,m.ability=1e6,1e6,1e9,1e9
    local tied,shots=0,0
    for i=1,9 do local was=m.hp h.cool,h.stam=0,h.maxStam m.root=0 m.x,m.y,m.target=hx+4,hy,nil G.target=m G.attack() run(1.3) shots=shots+1 if (m.root or 0)>0 then tied=tied+1 check('only the third arrow ties',shots%3==0,shots) end end
    check('the Harp Bow ties a foe',tied>=2,tied)
    -- Marit makes both things from the silk.
    for _,id in ipairs{'web_cloak','harp_bow'} do
      start() local r for _,q in ipairs(X.recipes) do if q.id==id and q.station=='loom' then r=q end end
      check('the loom makes '..id,r and not M.canMake(r)) h.pack={} for _,q in ipairs(r.parts or r[5]) do h.pack[#h.pack+1]=G.item(q[1],q[2]) end
      h.skills.carpentry=0 check('no skill is necessary at the loom of '..id,M.canMake(r) and M.chance(r)>=.95,M.chance(r)) check('three spools for '..id,G.count('spindle_silk')==3)
    end
  end

  -- Sacs and bundles ----------------------------------------------------------------------------------------
  do
    local function bag(id,x) local m=G.spawn(id,hx+(x or 3),hy) m.x,m.y=hx+(x or 3),hy return m end
    field() local m=bag'egg_sac' h.x=hx-6 run(12) check('a sac sleeps without a hero',not m.dead and not m.ripe) h.x=hx run(7.5) check('a sac needs 8 seconds',not m.dead and (m.extra or 0)>.8) run(.8) check('and then 3 young hatch',m.dead and count'spiderling'==3,count'spiderling')
    field() m=bag'egg_sac' G.hurt(m,1,h) run(.2) check('a blow opens a sac',m.dead and count'spiderling'==3)
    field() m=bag'egg_sac' G.mark('circle',m.x,m.y,{r=1,time=.2,dmg=3,source=h,kind='fire'}) run(.5) check('fire destroys a sac',m.dead and count'spiderling'==0)
    field() for i=0,5 do local e=bag('egg_sac',2+i*.4) end for _,e in ipairs(G.mobs) do if e.mob=='egg_sac' then G.hurt(e,99,h,{pure=true}) end end local n=0 for _,e in ipairs(G.mobs) do if not e.dead then n=n+1 end end check('the young never pass 14',n<=14 and n>=12,n)
    -- A swollen sac hurts everyone, and the hero can walk away from it.
    field() m=bag('venom_sac',1.4) local w=G.spawn('wolf',m.x+1,m.y+.6) w.root,w.cool=99,99 local hp,wolf=h.hp,w.hp run(.3) check('a swollen sac wakes beside the hero',m.lit and not m.dead)
    for _=1,25 do G.update(step,toward(hx-9,hy)) M.update(step) end run(.4) check('the hero can leave the swollen sac',h.hp>=hp and m.dead) check('it does not spare its friends',w.dead or w.hp<wolf)
    -- The four bundles.
    field() m=bag('silk_dead',1.2) press('silk_cut') run(3) check('bones and their things',m.dead and #G.bodies==1 and #G.bodies[1].items>=2)
    field() m=bag('silk_brood',1.2) press('silk_cut') run(3) check('a brood in a bundle',m.dead and count'spiderling'>=3)
    field() m=bag('silk_brood',1.2) G.mark('circle',m.x,m.y,{r=1,time=.2,dmg=3,source=h,kind='fire'}) run(.5) check('fire ends the brood',m.dead and count'spiderling'==0)
    field() m=bag('silk_victim',1.2) local honour,gold=h.honour,h.gold press('silk_cut') run(3)
    local p for _,e in ipairs(G.mobs) do if e.npc and e.saved then p=e end end
    check('a person comes out',m.dead and p and h.honour>honour and p.side=='ally' or p and p.side~='foe')
    -- Some of them pay, and some of them ask for the way home.
    local paid,asked=0,0
    for i=1,30 do p.npc.asked,opened,h.quests=nil,nil,{} gold=h.gold M.roles.silk_saved(p) if opened=='escort' then asked=asked+1 elseif h.gold>gold then paid=paid+1 end end
    check('the saved ones pay or ask',paid>8 and asked>4 and paid+asked==30,paid..' '..asked)
    local job=M.escort(p) check('the way home is a job',job and job.kind=='escort' and P.towns[job.toTown])
    -- Marit is in the Egg Hall until the hero frees her. Then she is at her loom in Rowanmere.
    field() check('no weaver in the town yet',not G.gates.silk_weaver() and G.gates.silk_captive())
    m=bag('silk_weaver',1.2) press('silk_cut') run(3) check('Marit is free',h.flags.silk_weaver and G.gates.silk_weaver() and not G.gates.silk_captive())
    local loom for _,q in ipairs(P.people) do if q.role=='silk_weaver' then loom=q end end check('her loom is in Rowanmere',loom and loom.town==1 and loom.on=='silk_weaver')
    local function there() G.travel(loom.x,loom.y+3,true) G.populate(true) run(1) for _,e in ipairs(G.mobs) do if e.npc==loom then return e end end end
    p=there() check('she sits at her loom',p) opened=nil M.roles.silk_weaver(p) check('no silk and no work',opened~='craft') h.pack[#h.pack+1]=G.item('spindle_silk',3) M.roles.silk_weaver(p) check('she works with the silk',opened=='craft')
    start() check('without help she is not there',not there())
  end

  -- The spinners ------------------------------------------------------------------------------------------------
  -- Run away from a mark after .35 seconds, in one of 8 directions. A hero who stands still gets the blow.
  local function dodge(what,set,time,least)
    local saved=0
    for i=0,8 do
      math.randomseed(77) field() h.hp,h.max=5000,5000 set()
      local hp=h.hp local t=0
      while t<time do
        local x,y=0,0
        if i>0 and t>.35 then x,y=toward(h.x+cos(i*pi/4),h.y+sin(i*pi/4)) end
        G.update(step,x,y) M.update(step) t=t+step
      end
      local hurt=hp-h.hp
      if i==0 then check(what..' hits a hero who stands still',hurt>2,hurt) elseif hurt<1 then saved=saved+1 end
    end
    check('the hero can leave '..what..' in time',saved>=(least or 2),saved..' of 8')
  end
  do
    field() local m=G.spawn('frost_spinner',hx+1.5,hy) m.target,m.ability,m.cool=h,99,0 h.max,h.hp=1e6,1e6
    local bit for _=1,60 do local wind=m.wind tick() if m.jump then bit=true break end end check('its bite slows the hero',(h.slow or 0)>.3,h.slow) check('a Frost Spinner springs back after its bite',bit) run(.6) check('and it is away then',G.dist(m,h)>2.4,G.dist(m,h))
    field() m=G.spawn('frost_spinner',hx+3,hy) m.hp,m.max=1e5,1e5 G.hurt(m,1000,h,{pure=true}) local cold=1e5-m.hp m.hp=1e5 G.hurt(m,1000,h,{pure=true,fire=6}) check('fire hurts it most',1e5-m.hp>cold*1.2)
    -- A Night Spinner waits on the roof. Nobody can hit it there.
    field() h.hp,h.max=5000,5000 m=G.spawn('night_spinner',hx+3,hy) check('it waits on the roof',m.under and m.roof=='wait') local hp=m.hp G.hurt(m,50,h,{pure=true}) check('nobody reaches it there',m.hp==hp and G.aim(9)~=m)
    run(.2) check('a mark shows its fall',#G.zones==1 and abs(G.zones[1].r-1.7)<.3,G.zones[1] and G.zones[1].r) run(1.4) check('it comes down',not m.under and G.dist(m,h)<2.6) check('it does not stand on the hero',G.dist(m,h)>.75,G.dist(m,h)) for _=1,90 do if m.roof then tick() end end G.zones={} m.hp=m.max*.4 m.roofAt,m.target,m.wind=0,h,nil run(1) check('hurt, it climbs again',m.under or m.roof)
    dodge('the fall of a Night Spinner',function() local e=G.spawn('night_spinner',hx+2,hy) e.def=setmetatable({deeds={},time=1e9},{__index=e.def}) end,1.62)
  end

  -- Old Spindle ----------------------------------------------------------------------------------------------------
  do
    local function queen(dx,dy) local m=G.spawn('old_spindle',hx+(dx or 0),hy+(dy or 0),{boss=X.creatures.old_spindle.boss}) m.target,m.met=h,true return m end
    local function hold(m) m.cool,m.ability=99,99 end
    field() h.hp,h.max=1e6,1e6 put(hx+3,hy+3) local m=queen()
    check('the first phase',m.phase==1 and m.boss)
    local seen={}
    local function watch(t,fn) for _=1,t*30 do if m.deed then seen[m.deed.row.id]=true end if m.roof then seen[m.roof]=true end for _,e in ipairs(G.mobs) do if e.mob=='egg_sac' then seen.sac=true end end if fn then fn() end tick() end end
    watch(45,function() if m.hp<m.max*.8 then m.hp=m.max end end)
    check('she throws webs, leaps and spits',(seen.web and 1 or 0)+(seen.leap and 1 or 0)+(seen.spit and 1 or 0)+(seen.stab and 1 or 0)+(seen.sweep and 1 or 0)>=3 and not seen.climb and not seen.shake and not seen.strings)
    m.hp=m.max*.6 seen={} watch(14)
    check('the second phase begins with her words',m.phase==2 and told'climbs into the dark') check('she shakes the roof first and climbs then',seen.shake and seen.climb) check('she drops on marks',seen.drop) check('her sacs hatch',seen.sac)
    check('her harps do not burn yet',not m.dry)
    local n=0 for _,e in ipairs(G.mobs) do if not e.dead then n=n+1 end end check('at most 14 in the hall',n<=14,n)
    -- A harp only smokes while its strings are wet.
    local q=S.harps[1] local function fire(q) G.mark('circle',q[1]+.5,q[2]+.5,{r=1,time=.1,dmg=1,source=h,kind='fire'}) run(.3) end
    fire(q) check('the wet strings do not burn',name(q[1],q[2])=='silk_harp' and told'wet')
    m.hp=m.max*.3 seen={} watch(9) check('the third phase',m.phase==3 and m.dry and seen.strings and told'Fire takes them now')
    m.hp=m.max*.3 hold(m) local hp=m.hp fire(q) check('now they burn and hurt her',name(q[1],q[2])=='silk_harp_burnt' and m.hp<=hp-26) check('a burning harp stuns her',(m.stun or 0)>0 or m.roof)
    do
      local q=S.harps[2] local x,y for _,d in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do if World.clear(q[1]+.5+d[1],q[2]+.5+d[2],.26) then x,y=d[1],d[2] end end
      put(q[1]+.5+x,q[2]+.5+y) h.fx,h.fy,h.cool,h.gear.shield=-x,-y,0,nil h.gear.weapon=G.item('longsword',1,{mat='ember'}) G.recalc() m.x,m.y,m.stingT=hx,hy,nil G.target=nil
      G.attack() run(1.4) check('a burning blade lights the strings',name(q[1],q[2])=='silk_harp_burnt')
    end
    -- All the harps together do not kill her alone.
    check('the harps are a help and not a victory',#S.harps*26<900*.33 and #S.harps>=8,#S.harps)
    -- Her gifts.
    G.bodies={} G.kill(m,h) run(1) local function gift(id) local n=0 for _,o in ipairs(G.bodies) do for _,it in ipairs(o.items or {}) do if it.id==id then n=n+(it.n or 1) end end end return n+G.count(id) end
    check('the ember and her silk are certain',gift'ember_1'==1 and gift'spindle_silk'>=3,gift'ember_1'..' '..gift'spindle_silk')
    local when for _,k in pairs(h.bosses or {}) do if type(k)=='table' and k.n then when=k end end check('the realm remembers her fall',h.bosses.old_spindle and h.bosses.old_spindle.n==1)
    for i=1,12 do field() put(hx+3,hy+3) local e=queen() G.bodies={} G.kill(e,h) run(.2) check('each fall gives the ember and the silk',gift'ember_1'==1 and gift'spindle_silk'>=3) end
    h.pack={G.item('ember_1')} G.bodies={} G.mobs={} local e=queen() G.kill(e,h) run(.2) check('one ember is enough',gift'ember_1'==1)
    check('nobody sells the ember',X.items.ember_1.key)
    -- She is back after 3 days of play.
    start{'silk_door'} local place for _,s in ipairs(P.spawns) do if s.k=='old_spindle' then place=s end end
    local function home() put(G.place(place.x+6.5,place.y+6.5)) G.mobs,place.alive,place.ready={},0,nil G.populate(true) return count'old_spindle' end
    check('she is at her loom',home()==1) for _,e in ipairs(G.mobs) do if e.mob=='old_spindle' then G.kill(e,h) end end
    -- One second of play is 1.5 minutes.
    local day=G.DAY/1.5
    check('the end of her pause',abs(h.bosses.old_spindle.back-h.play-3*day)<2) h.play=h.play+2.9*day check('she is away for three days',home()==0) h.play=h.play+.2*day check('she always comes back',home()==1)
    -- Each blow from the roof can be left.
    dodge('her fall from the roof',function() h.x,h.y=hx+2,hy+2 local e=queen(-2,-2) hold(e) e.phase,e.hp,e.roofAt=2,e.max*.6,1e9 e.turns=nil e.roof,e.roofT,e.under,e.hold='wait',0,true,'hang' e.drops=2 end,1.78)
    -- The strings of the hall cross each other. The hero finds a place between them, and two strings hold him only once.
    local function row(id) for _,q in ipairs(X.creatures.old_spindle.deeds) do if q.id==id then return q end end end
    local function late(id,n) return function() h.gear.shield=nil G.recalc() h.hp,h.max=5000,5000 local e=queen(-3,-3) hold(e) e.phase,e.dry,e.roofAt,e.hp=n,n==3,1e9,e.max*(n==3 and .3 or .6) e.turns=nil G.startDeed(e,row(id),h,G.dist(e,h)) end end
    dodge('the strings of the hall',late('strings',3),2.1)
    field() late('strings',3)() check('three harps play with her',#G.zones==4,#G.zones)
    dodge('the shake of the roof',late('shake',2),2.4)
    field() h.hp,h.max=5000,5000 local e=queen(-3,-3) hold(e) G.floats={}
    for _=1,2 do G.mark('circle',h.x,h.y,{r=1,time=.6,dmg=1,source=e,kind='silk',hit={root=.5}}) end run(.8)
    local held=0 for _,q in ipairs(G.floats) do if q.s:find'Held' then held=held+1 end end check('two marks say one word',held==1,held)
    -- Her sacs come down on marks too, and a body below one of them can leave.
    field() put(hx,hy) e=queen(-3,-3) hold(e) e.phase,e.hp,e.roofAt=2,e.max*.6,0 e.turns=nil
    for _=1,120 do if count'egg_sac'==0 then tick() end end
    check('three sacs fall on marks',count'egg_sac'==3 and #G.zones>=3)
    for _,z in ipairs(G.zones) do if z.r==.8 then check('time to leave a falling sac',z.time>=1 and .35+(z.r+.26)/4.7<z.time,z.time) end end
  end

  -- Her hall. The hero can look at her from the balcony and leave the fight, but he cannot shoot her from outside without an answer.
  do
    start{'silk_door'} h.gear.shield=nil G.recalc() h.hp,h.max=1e6,1e6
    local bx,by=G.place(a+41.5,b+41.5)
    put(bx,by) local m=G.spawn('old_spindle',hx,hy,{boss=X.creatures.old_spindle.boss})
    local function home() return G.dist(m,{x=hx,y=hy})<12.7 and abs(World.z(m.x,m.y)-World.z(hx,hy))<14 end
    local wove for _=1,25*30 do tick() wove=wove or m.poseId=='weave' end
    check('she weaves while the hero looks at her',wove and not m.awake and h.hp==h.max and G.dist(m,{x=hx,y=hy})<2)
    put(hx-8,hy) run(.5) check('she wakes when he enters the hall',m.awake and m.target==h)
    put(bx,by) m.hp=m.max*.8 local out for _=1,45*30 do put(bx,by) tick() out=out or not home() end
    check('she stays in her hall, heals and weaves again',not out and m.hp==m.max and not m.awake,('%.0f'):format(m.hp))
    local came for i=1,14 do G.hurt(m,12,h,{pure=true}) for _=1,20 do tick() came=came or not m.under and not home() end end check('shots from the balcony bring her over the roof',came)
    for _=1,30*30 do tick() end check('she goes back to her loom',home() and not m.under)
    h.hp=0 G.die() check('the hero is a shade',h.shade) put(bx,by) for _=1,60*30 do h.hp=0 tick() end check('she heals when the hero is dead',m.hp==m.max and not m.awake,('%.0f'):format(m.hp))
    -- When she is whole again, the next fight starts from its beginning, and the burnt harps have strings.
    start{'silk_door'} h.gear.shield=nil G.recalc() h.hp,h.max=1e6,1e6 put(hx-8,hy) m=G.spawn('old_spindle',hx,hy,{boss=X.creatures.old_spindle.boss}) run(.5) m.hp=m.max*.3 run(.2)
    local q=S.harps[1] World.swap(q[1],q[2],'silk_harp_burnt',900) check('her last phase begins',m.phase==3 and m.dry)
    for _=1,60*30 do put(bx,by) tick() end
    check('the next fight starts from the beginning',m.hp==m.max and m.phase==1 and not (m.dry or m.roofAt or m.turns),m.phase) check('the burnt harp has strings again',name(q[1],q[2])=='silk_harp')
    World.swap(q[1],q[2],'silk_harp_burnt',900) kit.clean() G.spawn('old_spindle',hx,hy,{boss=X.creatures.old_spindle.boss}) check('a new queen finds all harps with strings',name(q[1],q[2])=='silk_harp')
  end
  -- The hero searches the body of the queen first, also when a small one lies closer.
  do
    start{'silk_door'} put(hx,hy) h.fx,h.fy=1,0 G.bodies={}
    G.bodies[1]={body=true,x=hx+.7,y=hy,z=h.z,name='Spiderling',items={G.item('gold',2)},t=99,age=9} G.bodies[2]={body=true,x=hx+1,y=hy,z=h.z,name='Old Spindle',prize='old_spindle',items={G.item('silk',2)},t=99,age=9}
    G.findFocus() check('the body of the queen comes first',G.focus and G.focus.body==G.bodies[2]) G.bodies[2].items={} G.findFocus() check('and then the small one',G.focus and G.focus.body==G.bodies[1]) G.bodies={}
  end
  -- At a view, the camera moves to the next danger, and it comes back.
  do
    local pack=require 'more.silk'
    for i,q in ipairs(S.views) do
      start{'silk_door'} local x,y=G.place(q[1]+.5,q[2]+.5) put(x,y)
      for _=1,90 do tick() pack.gaze() end check('the camera moves at view '..i,abs(G.lookUp-q[4])<4,G.lookUp) check('the hero stays in the picture',abs(q[4])<=60)
      G.travel(ex+.5,ey+3.5) pack.gaze() check('it returns after view '..i,G.lookUp==0)
    end
  end

  -- The snares ---------------------------------------------------------------------------------------------------------
  do
    check('8 snares',#S.traps==8)
    local kinds={}
    for i,q in ipairs(S.traps) do
      kinds[q[3]]=true
      local saved,still=0,false
      for k=0,8 do
        start{'silk_door'} h.hp,h.max=5000,5000 World.set(q[1],q[2],'silk_snare') put(q[1]+.5,q[2]+.5)
        local t=0
        while t<1.3 do local x,y=0,0 if k>0 and t>.35 then x,y=toward(h.x+cos(k*pi/4),h.y+sin(k*pi/4)) end G.update(step,x,y) M.update(step) t=t+step end
        if k==0 then still=h.hp<4999 elseif h.hp>=4999 then saved=saved+1 end
      end
      check('snare '..i..' hits a hero who stands still',still) check('the hero can leave snare '..i..' in time',saved>=2,saved)
      -- A cut takes the snare away without a blow.
      World.set(q[1],q[2],'silk_snare')
    end
    check('bags of bones and strands',kinds.bag and (kinds.string or kinds.strand))
    local q=S.traps[1] start{'silk_door'} World.set(q[1],q[2],'silk_snare') local x,y for _,d in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do if World.clear(q[1]+.5+d[1],q[2]+.5+d[2],.26) then x,y=d[1],d[2] end end
    put(q[1]+.5+x,q[2]+.5+y) h.fx,h.fy=-x,-y G.attack() run(1.2) check('a cut takes a snare away',World.thing[q[2]*W+q[1]]==0 and #G.zones==0 and h.hp==h.max)
  end
  -- The brazier that the hero tips over burns what stands before him.
  do
    local fx,fy for y=b,b+63 do for x=a,a+63 do if not fx and name(x,y)=='silk_fire' and World.clear(x-.5,y+.5,.26) then fx,fy=x,y end end end
    check('braziers of the weavers',fx) start{'silk_door'} put(fx-.5,fy+.5) local m=G.spawn('troll',fx+2.6,fy+.5) m.cool,m.root=99,99 local hp=m.hp h.fx,h.fy=1,0 press('silk_tip') run(1) check('the coals burn a foe',m.hp<hp and name(fx,fy)=='silk_fire_down')
  end
  -- The page in the Book of Deeds, the tune and the voices.
  do
    local page for _,q in ipairs(X.book) do if q.id=='silk' then page=q end end check('a page in the book',page and #page.rows==5)
    start{'silk_weaver','silk_wall'} local n=0 for _,r in ipairs(page.rows) do if r.have(h) then n=n+1 end end check('the book knows the deeds',n==2)
    for _,id in ipairs{'silk_gate','silk_lever','harp_note','harp_snap','sac_open','sac_burst','silk_thread','eye_open'} do check('the sound '..id,heard[id]) end
  end
  G.sound,G.say,G.open=sound,say,open
end
return T
