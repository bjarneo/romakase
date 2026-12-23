-- The world, the art and the rules test of the pirates of Pearl Cay.
local P={}
local floor,min,max,abs,sin,cos,pi,sqrt=math.floor,math.min,math.max,math.abs,math.sin,math.cos,math.pi,math.sqrt
local TAU=2*pi

-- Art -------------------------------------------------------------------------------
-- The planks of old ships make the walls of the hideout. Each plank has its own paint, and iron bolts hold it.
function P.walls(k)
  local hash,mix,mul,WH=k.hash,k.mix,k.mul,k.WH
  local paints={0x8a6a4c,0x7a5a40,0x96785a,0x6d5240,0x84664a,0x9a4238,0x3f6a78,0xc8b48e}
  -- The paint of a plank, by its place in the tile. Four of the planks in front keep the paint of an old hull.
  local hull={[3]=7,[7]=6,[12]=7,[13]=8}
  local function paint(i,j) return hull[j*4+i] or floor(hash(i,j,7)*5)+1 end
  local style={face=function(u,v,side)
    local x=u%4
    if x==0 then return 0x2c1c18 end
    local n=paint(side==1 and floor(u/4) or 3,side==1 and 3 or 3-floor(u/4))
    local c=paints[n]
    if n>5 and hash(u,floor(v/2),side+3)>.52 then c=0x7a5a40 end
    if v==9 or v==23 then return x==2 and 0xc0b8a8 or mul(0x4a3a34,.9+hash(u,v,side)*.3) end
    return mul(c,.8+.36*hash(u,floor(v/5),side)+(x==1 and .12 or x==3 and -.14 or 0))
  end,top=0x7a5a40}
  k.styles.shipwood=style
  -- A tile of the palisade is 16 round stakes with pointed ends. So the wall has a rough edge on each side, with every neighbour.
  local ROOM=14                              -- The points stand above the flat top of a normal wall.
  function style.block(S,put)
    local s=S.new(64,32+WH*2+ROOM,32,WH*2+16+ROOM)
    s.density=2
    local round={.42,.86,1.16,1.24,1.12,.95,.78,.6}
    for x=0,63 do
      local side=x<32 and 1 or 2
      local u=x%32
      local q=floor(u/8)
      local i,j=side==1 and q or 3,side==1 and 3 or 3-q
      local n=paint(i,j)
      local ridge=floor(min(x,63-x)/2)
      for v=0,WH*2-1 do
        local c=paints[n]
        -- The paint peels off, most of all near the ground.
        if n>5 and hash(floor(u/2),floor(v/5),side+3)+v/(WH*9)>.62 then c=0x7a5a40 end
        local l=round[u%8+1]*(.82+.3*hash(u,floor(v/7),side+11)+.1*hash(u,v,5))
        -- Two ropes hold the stakes together.
        local w=v-(u%8==0 and 1 or 0)
        if w>=17 and w<21 or w>=45 and w<49 then c,l=0xc8a468,(w%14==3 or w%14==6) and .5 or .72+.36*((u+w)%3==0 and 0 or 1) end
        if v>WH*2-11 and hash(floor(u/2),floor(v/2),5)>.42 then c=mix(c,0x4a6a3c,.55) end
        if v>WH*2-5 then l=l*.7 end
        c=mul(c,l)
        if side==2 then c=mul(c,.68,.69,.79) end
        put(s,x,ROOM+16+ridge+v,c)
      end
    end
    -- The points, from the far side to the near side. The axe left fresh wood at each of them.
    for d=0,6 do for i=0,3 do
      local j=d-i
      if j>=0 and j<4 then
        local cx,cy=32+(i-j)*8,ROOM+(i+j+1)*4
        local high=10+floor(hash(i,j,2)*5)
        local body=paints[paint(i,j)]
        for y=-high,4 do
          local half=y<0 and 7.6*(1+y/high)^.8 or sqrt(max(0,1-(y/4.4)^2))*7.6
          for x=-8,7 do
            local a=x+.5
            if abs(a)<=half+.3 then
              local cut=y<-high*.25
              local l=(a<0 and 1.18+a*.02 or .74-a*.02)*(.86+.24*hash(x+i*8,y+j*16,13))
              if abs(a)>half-1 then l=l*.5 end
              put(s,cx+x,cy+y,mul(cut and 0xc89a64 or body,l))
            end
          end
        end
      end
    end end
    return s
  end
end
local U=22.627
function P.art(k)
  local S,hash,mul,mix,keep,put,icon,ink=k.S,k.hash,k.mul,k.mix,k.keep,k.put,k.icon,k.ink
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local wood,wood2,dark,iron,gold,rope=0x7a5236,0xa07448,0x4a3024,0x5a5a6a,0xf0b93a,0xcaa468
  -- An invisible body. The picture of a large thing lies over the tiles of its foot.
  keep('bulk',S.new(2,2,1,1))
  -- Draw one picture and cut it into upright strips, one for each tile at the front of its foot. So a person can stand before one part
  -- and behind another. fx and fy are the tiles of the foot along x and y. The origin is the middle of the foot.
  local function canvas(w,h,foot,fn,o)
    o=o or {}
    local s=S.new(w*2,h*2,w,(h-foot)*2) S.clear(s) S.face(s,o.face or k.ISO)
    s.k,s.density=2,2
    fn(s)
    local seed=o.grain or 31
    for y=0,s.h-1 do for x=0,s.w-1 do local i=(y*s.w+x)*4 if s.px[i+3]>0 then
      local f=.8+hash(x,y,seed)*.34
      for b=0,2 do s.px[i+b]=min(255,floor(s.px[i+b]*f)) end
    end end end
    S.outline(s,ink)
    return s
  end
  local function prop(name,fx,fy,w,h,foot,fn,o)
    local s=canvas(w,h,foot,fn,o)
    for n=1,fx+fy-1 do
      -- The corner tile holds the last strip of one side and the first strip of the other one.
      local a=n<=fx and (-fx/2+n-1-fy/2)*16 or (-fx/2+n-fy/2)*16
      local b=n<fx and (-fx/2+n-fy/2)*16 or (-fx/2+n+1-fy/2)*16
      local x0=n==1 and 0 or s.ox+floor(a*2)
      local x1=n==fx+fy-1 and s.w or s.ox+floor(b*2)
      local q=S.new(x1-x0,s.h,s.ox-x0,s.oy) q.density=2
      for y=0,s.h-1 do for x=x0,x1-1 do for c=0,3 do q.px[(y*q.w+x-x0)*4+c]=s.px[(y*s.w+x)*4+c] end end end
      keep(name..'_'..n,q)
    end
  end
  local function small(name,w,h,foot,fn,o) keep(name,canvas(w,h,foot,fn,o)) end
  -- A thing with a part that moves: the picture name holds the still thing, and each other picture holds only the pixels that differ.
  local function moving(name,count,w,h,foot,fn,o)
    local still=canvas(w,h,foot,function(s) fn(s) end,o)
    keep(name,still)
    for f=0,count-1 do
      local s=canvas(w,h,foot,function(s) fn(s,f) end,o)
      for i=0,s.w*s.h-1 do
        local same=true
        for c=i*4,i*4+3 do if s.px[c]~=still.px[c] then same=false end end
        if same then s.px[i*4+3]=0 end
      end
      keep(name..'_'..f,s)
    end
  end

  -- A hull that lies upside down on low posts. Its open stern is the door.
  local function hut(name,paint,band,sail)
    prop(name,3,2,124,86,30,function(s)
      local L,W,H=33,20,27
      local function half(x) return W*max(.12,1-max(0,(-x-6)/(L+3))^2.2) end
      local function high(x) return H*(1-.2*max(0,(-x-10)/L)) end
      -- Posts and stones under the edge.
      for i=0,4 do local x=-24+i*12.5 for d=-1,1,2 do limb(s,x,d*half(x)*.94,0,x,d*half(x)*.94,5,1.5,1.5,wood) ball(s,x+3,d*half(x+3)*.98,.8,1.9,0x8a8690) end end
      for d=-1,1,2 do
        for i=0,7 do
          local t=i/7*pi*.5
          local c=i%4==1 and band or i%2==0 and paint or mul(paint,.86)
          for j=0,8 do
            local x,u=-L+j*(2*L/9),-L+(j+1)*(2*L/9)
            local a,b=half(x)*cos(t),half(u)*cos(t)
            limb(s,x,d*a,5+high(x)*sin(t)^.86,u,d*b,5+high(u)*sin(t)^.86,2.35,2.35,hash(i,j,d+4)>.84 and mul(c,.72) or c)
          end
        end
        -- Iron straps.
        for _,x in ipairs{-16,2,20} do for i=0,6 do local t,g=i/7*pi*.5,(i+1)/7*pi*.5 limb(s,x,d*(half(x)*cos(t)+2),5+high(x)*sin(t)^.86+.6,x,d*(half(x)*cos(g)+2),5.6+high(x)*sin(g)^.86,.8,.8,dark) end end
      end
      -- The keel runs along the top and down the stem.
      for j=0,8 do local x,u=-L+j*(2*L/9),-L+(j+1)*(2*L/9) limb(s,x,0,8.4+high(x),u,0,8.4+high(u),2,2,dark) end
      limb(s,-L,0,8+high(-L),-L-5,0,5,2,1.6,dark)
      -- The stern: a dark room behind a curtain of sail cloth, with a lantern above it.
      for i=0,6 do local t=i/6*pi*.5 local y=W*cos(t) local z=5+H*sin(t)^.86 quad(s,{L+.6,-y,z},{L+.6,y,z},{L+.6,y,max(0,z-5)},{L+.6,-y,max(0,z-5)},0x1c1218) end
      for d=-1,1,2 do for i=0,6 do local t,g=i/7*pi*.5,(i+1)/7*pi*.5 limb(s,L+1,d*W*cos(t),5+H*sin(t)^.86,L+1,d*W*cos(g),5+H*sin(g)^.86,2.2,2.2,wood2) end limb(s,L+1,d*W,0,L+1,d*W,6,2.1,2.1,wood) end
      for i=0,4 do local y=-11+i*3.4 limb(s,L+1.6,y,20-abs(i-1)*.8,L+2.6+i%2*.8,y-1-i*.3,1.5,1.9,2.2,i%2==0 and sail or mul(sail,.86)) end
      limb(s,L+2,-13,21.4,L+2,6,21.4,1,1,rope)
      limb(s,L+1,8,20,L+4,8,20,.7,.7,iron) ball(s,L+4,8,16.4,2.2,0xffc860,true) limb(s,L+4,8,18.4,L+4,8,20,1.2,.6,iron)
    end)
  end
  hut('hut_red',0xa04438,0xe0d0a8,0xd8c8a0) hut('hut_blue',0x3f6f82,0xd8b060,0xb8453c) hut('hut_grey',0x84705c,0x5a7a52,0xc8d0d0)

  -- The watch tower stands on four masts. The front of its rail is a picture of its own, so that a person can stand inside.
  local function rail(s,front)
    local z,r=52,11.4
    for i=0,3 do
      local a={{r,-r},{r,r},{-r,r},{-r,-r}}
      local p,q=a[i+1],a[i%4+1==4 and 1 or i+2]
      local near=i==0 or i==3
      if near==front then
        for h=0,2 do limb(s,p[1],p[2],z+3+h*4,q[1],q[2],z+3+h*4,1.15,1.15,h==2 and wood2 or wood) end
        for j=0,3 do local x,y=p[1]+(q[1]-p[1])*j/3,p[2]+(q[2]-p[2])*j/3 limb(s,x,y,z,x,y,z+12,1,1,wood) end
        if front and i==0 then quad(s,{r+1.4,-r*.7,z+11},{r+1.4,r*.7,z+11},{r+1.4,r*.6,z-3},{r+1.4,-r*.5,z-1},0xb8323a) dot(s,r+2.2,0,z+5,0xf4ecd8,2,3,3) end
      end
    end
  end
  prop('tower',2,2,80,132,26,function(s)
    for d=-1,1,2 do for e=-1,1,2 do limb(s,d*14,e*14,0,d*10.6,e*10.6,52,2,1.7,wood) limb(s,d*10.6,e*10.6,52,d*10.6,e*10.6,86,1.2,1,wood) end end
    for i=0,2 do local z=6+i*15 local r=13.4-i*1.1 for d=-1,1,2 do limb(s,r,d*r,z,-r,d*r,z+13,1,1,wood2) limb(s,d*r,r,z,d*r,-r,z+13,1,1,wood2) end end
    for i=0,9 do limb(s,14.6-i*.35,-3,3+i*5,14.6-i*.35,3,3+i*5,.8,.8,rope) end
    limb(s,15.6,-3,0,11.6,-3,54,1,1,wood) limb(s,15.6,3,0,11.6,3,54,1,1,wood)
    box(s,0,0,51,26,26,2.4,wood2)
    rail(s,false)
    -- A roof of old sail cloth.
    for i=0,3 do
      local a={{14,-14},{14,14},{-14,14},{-14,-14}}
      local p,q=a[i+1],a[i%4+1==4 and 1 or i+2]
      tri(s,{p[1],p[2],82},{q[1],q[2],82},{0,0,96},i%2==0 and 0xe0d2ae or 0xc8b48c)
    end
    limb(s,0,0,94,0,0,106,.9,.7,wood)
  end)
  small('tower_rail',60,96,26,function(s) rail(s,true) end)

  -- The powder store: a low house of thick planks between stones, with kegs before the door and red signs.
  local function keg(s,x,y,z,r) limb(s,x,y,z+1,x,y,z+r*2.1,r,r,0x8a4a34) for i=0,1 do egg(s,x,y,z+1+i*r*1.6,r*1.12,r*1.12,.8,iron) end egg(s,x,y,z+r*2.6,r*.86,r*.86,.6,0x5a3024) end
  prop('powder_store',2,2,88,82,28,function(s)
    box(s,0,0,3,38,38,6,0x8a8690) box(s,0,0,14,34,34,18,wood)
    for i=-3,3 do limb(s,17.4,i*4.9,6,17.4,i*4.9,22,2.3,2.3,i%2==0 and wood or 0x6a4630) limb(s,i*4.9,-17.4,6,i*4.9,-17.4,22,2.3,2.3,i%2==0 and wood2 or wood) end
    for _,z in ipairs{9,19} do limb(s,18.6,-18,z,18.6,18,z,1,1,iron) limb(s,-18,-18.6,z,18.6,-18.6,z,1,1,iron) end
    quad(s,{-20,-20,23},{20,-20,23},{20,0,33},{-20,0,33},0xa04438) quad(s,{-20,20,23},{20,20,23},{20,0,33},{-20,0,33},0x8a3a30) tri(s,{18,-18,23},{18,18,23},{18,0,32},0x6a4630)
    for i=0,4 do limb(s,-20+i*10,-20.6,23,-20+i*10,0,33.6,.9,.9,0x6a2a26) end limb(s,-20,0,33.6,20.6,0,33.6,1.5,1.5,0x6a2a26)
    quad(s,{20.2,-6,20},{20.2,6,20},{20.2,6,4},{20.2,-6,4},0x241820) limb(s,20.6,-6.6,4,20.6,-6.6,21,1.2,1.2,wood2) limb(s,20.6,6.6,4,20.6,6.6,21,1.2,1.2,wood2) limb(s,20.6,-7,21,20.6,7,21,1.3,1.3,wood2)
    keg(s,25,-14,0,4.4) keg(s,25,13,0,4.4) keg(s,24,-5,0,3.6) keg(s,8,-25,0,4.4) keg(s,-2,-25.6,0,4)
    -- A red sign with a flame.
    box(s,3,-20.6,15,12,1.2,9,0xe8dcc0) for i=-1,1 do limb(s,3+i*2.4,-21.8,12,3+i*1.1,-21.8,17-abs(i)*2,1.3,.3,0xe0382a) end
  end)
  small('powder_ruin',96,50,24,function(s)
    egg(s,0,0,0,26,26,1.2,0x2a2024) egg(s,2,-2,.6,17,17,1.2,0x1a1418)
    for i=1,16 do local a,r=i*2.4,12+hash(i,3,1)*18 limb(s,cos(a)*r,sin(a)*r,1,cos(a+.5)*(r+4),sin(a+.5)*(r+4),1.5+hash(i,1,1)*7,1.6,.7,i%3==0 and 0x6a2a26 or 0x3a2822) end
    for i=1,7 do local a,r=i*.9,8+hash(i,7,1)*8 ball(s,cos(a)*r,sin(a)*r,1.4,1.8+hash(i,2,2)*1.6,0x6a6670) end
    for i=1,6 do local a=i*2.1 ball(s,cos(a)*7,sin(a)*7,1.4,1.1,i%2==0 and 0xff8a2a or 0xffc050,true) end
  end)
  -- The cage: the bars behind the captive, and the bars before the captive.
  local function cage(s,front,open)
    local r=11
    if not front then box(s,0,0,1.4,25,25,2.4,wood) for i=-2,2 do limb(s,-r,i*r/2,2,-r,i*r/2,34,.8,.8,iron) limb(s,i*r/2,r,2,i*r/2,r,34,.8,.8,iron) end end
    if front then
      for i=-2,2 do
        if not (open and i<2 and i>-2) then limb(s,r,i*r/2,2,r,i*r/2,34,.85,.85,iron) end
        limb(s,i*r/2,-r,2,i*r/2,-r,34,.85,.85,iron)
      end
      box(s,0,0,35.4,25,25,2.6,wood2) for i=-2,2 do limb(s,-12,i*5.4,37,12,i*5.4,37,.9,.9,dark) end
      if open then for i=0,4 do limb(s,r+1+i*2.1,r+1+i*.8,3,r+1+i*2.1,r+1+i*.8,31,.85,.85,iron) end else ball(s,r+1.4,2.6,17,2.4,gold) limb(s,r+1,0,17,r+1,5,17,1,1,iron) end
      limb(s,0,0,38,0,0,44,.6,.6,rope)
    end
  end
  small('cage_back',64,70,20,function(s) cage(s,false) end) small('cage_front',64,70,20,function(s) cage(s,true) end) small('cage_open',76,70,20,function(s) cage(s,true,true) end)

  -- Goods from the town: crates, casks, cloth, a bell of silver and a box of coins.
  prop('loot',2,1,84,60,22,function(s)
    box(s,-13,3,6.5,14,13,13,wood2) limb(s,-5.4,-3.4,1,-5.4,9,12.4,.7,.7,wood) limb(s,-19,-3.8,1,-7,-3.8,12.4,.7,.7,wood)
    box(s,-11,4,18,12,11,10,0x9a6c44) limb(s,-16.6,-1.8,13.8,-5.4,-1.8,22.4,.6,.6,wood)
    keg(s,4,4,0,5.4) keg(s,14,4,0,5) keg(s,9,4.6,11,4.4)
    egg(s,1,-7,4,5.4,4.6,4.6,0xcab088) limb(s,1,-7,8,1.4,-7,10.6,1.6,.9,0xcab088)
    limb(s,11,-7,2.6,20,-5,2.6,2.6,2.6,0x3a7a8a) limb(s,12,-9,6.4,20,-5,6.6,2.3,2.3,0xb8323a)
    box(s,-5,-10,3,9,6.4,6,0x8a5232) box(s,-5,-10,6.4,9.4,6.8,1.2,iron) for i=1,8 do ball(s,-5+cos(i*2.4)*3,-10+sin(i*2.4)*2,7.4,1.1,gold) end
  end)
  -- What is left of a trader that met a rock.
  prop('wreck',4,2,150,120,40,function(s)
    local L=44
    for j=0,7 do
      local x=-L+j*12
      local w=17*(1-max(0,(abs(x)-14)/50)^1.5)
      for d=-1,1,2 do
        local top=d>0 and 25-(j%3)*4 or 17-(j%3)*5
        for i=0,3 do local t,g=i/4,(i+1)/4 limb(s,x+3*t,d*(w*(.35+.75*t)),top*t^1.6,x+3*g,d*(w*(.35+.75*g)),top*g^1.6,1.7,1.5,dark) end
      end
      egg(s,x,0,.8,7,w*.5,1.4,0x4a3a30)
    end
    for d=-1,1,2 do for i=0,3 do for j=0,6 do
      if hash(i,j,d+7)>(d<0 and .42 or .24)+i*.09 then
        local x,u=-L+j*12,-L+(j+1)*12
        local function w(x) return 17*(1-max(0,(abs(x)-14)/50)^1.5)*(.55+i*.17)+1.4 end
        limb(s,x,d*w(x),3+i*5.2,u,d*w(u),3+i*5.2,2.4,2.4,i==2 and 0x9a4a3a or hash(i,j,2)>.5 and 0x84705c or 0x725e4c)
      end
    end end end
    limb(s,-6,2,2,4,8,62,2.7,2,wood) limb(s,1,-12,44,4,24,49,1.3,1,wood) for i=0,4 do limb(s,1.4+i*.5,-9+i*6.4,45+i*.9,2+i*.6,-9.6+i*6.4,31-hash(i,1,1)*9,2.6,1.4,i%2==0 and 0xd8ccae or 0xc0b290) end
    limb(s,4,8,62,30,-14,2,.4,.4,rope)
    keg(s,30,-24,0,4.4) box(s,-22,-24,4,9,9,8,wood2,.4)
    for i=1,9 do limb(s,-L+i*10,-19-hash(i,1,3)*4,0,-L+i*10+2,-19-hash(i,1,3)*4,3+hash(i,2,3)*5,.7,.3,0x5a8a4a) end
  end)

  -- A boat in 8 directions. The near side is a picture of its own, so that the crew sits between both sides.
  -- The game turns the pictures 1 to 3 around for the directions 7 to 5. An oar is a picture too, and each side has two of them.
  for a=0,4 do
    local function hull(s,front)
      local c,n=cos(a*pi/4),sin(a*pi/4)
      for j=0,9 do
        local x,u=-26+j*5.2,-26+(j+1)*5.2
        local function w(x) return 9.6*max(.05,1-(abs(x)/27.5)^3) end
        local function z(x) return 3.2+3.6*(abs(x)/26)^3 end
        for d=-1,1,2 do
          -- The y axis of the model points to the viewer when this number is above 0.
          local near=d*n>.05
          if near==front then for i=0,2 do limb(s,x,d*w(x)*(.72+i*.17),z(x)-1.6+i*3,u,d*w(u)*(.72+i*.17),z(u)-1.6+i*3,1.9,1.9,i==2 and 0xc8a060 or i==1 and 0x8a3a34 or wood) end end
        end
        if not front then egg(s,x+2.6,0,2,3.4,max(.6,w(x+2.6)*.8),1,0x5a3e2c) end
      end
      if not front then for i=-1,1 do box(s,i*12,0,5.4,3,15,1.2,wood2) end end
    end
    small('longboat_'..a,64,56,24,function(s) hull(s,false) end,{face=a*pi/4}) small('longboat_'..a..'_side',64,56,24,function(s) hull(s,true) end,{face=a*pi/4})
    -- In the second picture the blade lies behind. The first side is the one with the model axis y below 0.
    for d=0,1 do for b=0,1 do small('oar_'..a..'_'..d..'_'..b,70,60,26,function(s)
      local y,x=d*2-1,b>0 and -9 or 7
      limb(s,0,y*7,8.5,x,y*21,b>0 and 6 or 2,.7,.7,wood2) limb(s,x,y*21,b>0 and 6 or 2,x*1.25,y*24.6,b>0 and 5 or .8,1.3,1.1,0xc8a060)
    end,{face=a*pi/4}) end end
  end
  -- The black flag of the crew: a white gull over two blades.
  moving('gullflag',6,56,84,12,function(s,f)
    limb(s,0,0,0,0,0,70,1.3,1,wood) ball(s,0,0,71.4,1.7,gold)
    if not f then return end
    local function wave(i) return sin(i*.8-f*pi/3)*(.3+i*.32) end
    for i=0,6 do quad(s,{wave(i),-1-i*3.4,68},{wave(i+1),-4.4-i*3.4,68},{wave(i+1),-4.4-i*3.4,48+i*.4},{wave(i),-1-i*3.4,48+i*.4},i%2==0 and 0x1c1a26 or 0x262433,1.2,2) end
    local function at(y,z,w) return {wave((-y-1)/3.4)+1.5,y,z,w} end
    local function mark(y,z,u,v,r,q,c) local a,b=at(y,z),at(u,v) limb(s,a[1],y,z,b[1],u,v,r,q,c) end
    mark(-6,63,-12,59,1,1.2,0xf4f0e4) mark(-12,59,-18,63,1.2,.5,0xf4f0e4) mark(-12,59,-12.6,56,1.3,.9,0xf4f0e4) mark(-7,51,-16,55,.6,.6,0xc83a3a) mark(-16,51,-7,55,.6,.6,0xc83a3a)
  end,{grain=29})
  -- The bell at the pier swings when it rings.
  moving('bell',3,54,72,14,function(s,f)
    for d=-1,1,2 do limb(s,0,d*10,0,0,d*9,44,1.8,1.5,wood) limb(s,-5,d*10,0,0,d*9.6,18,1.1,1,wood) limb(s,5,d*10,0,0,d*9.6,18,1.1,1,wood) end
    limb(s,0,-13,45,0,13,45,1.9,1.9,wood2) quad(s,{-7,-14,46},{-7,14,46},{0,14,53},{0,-14,53},0x6a3a30) quad(s,{7,-14,46},{7,14,46},{0,14,53},{0,-14,53},0x9a4a38)
    if not f then return end
    local t=f==1 and .5 or f==2 and -.5 or 0
    local function place(r,z) local h=z-42 return sin(t)*h*-1,42+h*cos(t) end
    for i=0,5 do local x,z=place(0,40-i*2.6) egg(s,x,0,z,3+i*.72+(i==5 and 1.2 or 0),3+i*.72+(i==5 and 1.2 or 0),1.8,i==5 and 0xffd97a or 0xd8962e) end
    local x,z=place(0,22.6) ball(s,x,0,z,1.7,iron) limb(s,x,0,z,x*1.4,0,z-9,.5,.5,rope)
  end)
  small('dicebarrel',36,40,12,function(s)
    for i=0,8 do local u=i/8 egg(s,0,0,1.6+u*13,6+sin(u*pi)*1.5,6+sin(u*pi)*1.5,1.6,(i==2 or i==6) and iron or wood2) end egg(s,0,0,15.8,6.6,6.6,.9,0xb98048)
    box(s,2.4,-1.4,18,2.8,2.8,2.8,0xf8f0dc,.4) box(s,-1.6,2.6,18,2.8,2.8,2.8,0xf8f0dc,1) dot(s,2.4,-1.4,19.8,0x201418,2) dot(s,-1.6,2.6,19.8,0x201418,2) limb(s,-3,-3,16.6,-3,-3,20,1.7,2,0x8a5232) for i=0,4 do ball(s,4+i%2,2+i*.7,17,.8,gold) end
  end)
  small('powderkeg',30,34,10,function(s) keg(s,0,0,0,6) for i=-1,1 do limb(s,6.7,i*2.4,4,6.9,i*1,9-abs(i)*2,1.2,.3,0xf0e4c4) end limb(s,0,0,16,1.6,0,19,.6,.6,0xe8dcc0) limb(s,1.6,0,19,-.6,0,21,.6,.5,0xe8dcc0) end)
  -- A line of powder on the ground, in parts of a third of a tile.
  small('bottle',24,22,8,function(s) limb(s,-4,0,2.4,3,0,3,2.4,2.4,0x5aa88a) limb(s,3,0,3,7,0,4,1.2,1,0x5aa88a) limb(s,7,0,4,8.6,0,4.4,1.1,1,0xb98048) limb(s,-2.6,0,2.8,2,0,3.2,1.2,1.2,0xf4e8c8,true) end)
  for i=1,3 do small('deadcrew_'..i,48,40,14,function(s)
    -- Old bones lean on a chest or on a rock, with a hat that the birds did not want.
    ball(s,-6,2,3,5,0x7a7480) limb(s,-1,0,3,-3,0,12,1.6,1.9,0xe8dcc0) for j=0,2 do for d=-1,1,2 do limb(s,-2.4,d*.4,6+j*2,.6,d*3.2,5.4+j*2,.7,.6,0xe0d4b4) end end
    ball(s,-2,0,16,2.9,0xf0e6cc) dot(s,.7,-1.1,16.2,ink,2,2,2) dot(s,.7,1.1,16.2,ink,2,2,2) for d=-1,1,2 do limb(s,0,d*2,3,8,d*3,2,1,.9,0xe0d4b4) limb(s,8,d*3,2,13,d*2.4,1.4,.8,.9,0xe0d4b4) end
    if i==1 then egg(s,-2.4,0,18.4,3.4,3.4,2,0xb8323a) elseif i==2 then egg(s,-2.2,0,18.4,6,6,.8,0x2a2430) egg(s,-2.4,0,19.6,3,3,2,0x2a2430) else limb(s,3,-7,1,12,-11,1,.7,1.6,0xb0b8c8) end
  end) end

  -- What flies through the air: a ball, and the hook of the bosun.
  small('shot_ball',14,14,7,function(s) ball(s,0,0,0,2.5,0x3a3f50) dot(s,1.4,0,1.4,0xc8d0e0,3,1,1) end)
  small('shot_hook',26,26,13,function(s) limb(s,-3,0,0,2,0,1,1.2,1.2,0x9aa2b4) limb(s,2,0,1,5,0,-2,1.1,1,0x9aa2b4) limb(s,5,0,-2,2.6,0,-5,1,.6,0xc8d0dc) limb(s,-3,0,0,-7,0,2,.8,.8,0x5a5a6a) ball(s,-8,0,2.6,1.1,0x5a5a6a) end)
  small('rope_bit',8,8,4,function(s) ball(s,0,0,0,1,rope) end,{grain=3})
  -- Icons.
  icon('pirate_sash',function(s) for i=0,3 do limb(s,0,-6+i*4,3-abs(i-1.5)*1.2,0,-2+i*4,3-abs(i-.5)*1.2,2.4,2.4,i%2==0 and 0xc8343c or 0xa82a34) end ball(s,1.6,-4.4,1.4,2.2,0xd8484c) limb(s,2,-4.6,0,2,-6.4,-8,1.6,2.2,0xc8343c) limb(s,2,-3.6,0,2.4,-2.4,-6.4,1.4,1.9,0xa82a34) end)
  icon('lead_shot',function(s) for i=0,5 do ball(s,cos(i*1.1)*4*(i>0 and 1 or 0),sin(i*1.1)*4*(i>0 and 1 or 0),i==0 and 2 or -2,2.7,0x6a7084) end limb(s,3,-6,-3,4,-8,-1,1.5,.5,0x8a5232) end)
  icon('scrap',function(s) S.face(s,math.rad(270)) quad(s,{-7,0,6},{5,0,7},{7,0,-6},{-6,0,-7},0xe2cb96) for i=0,4 do limb(s,-5+i*2.2,-.6,2-i%2*2,-3.4+i*2.2,-.6,1-(i+1)%2*2,.4,.4,0x8a5a3a) end for d=-1,1,2 do limb(s,2,-.8,-3-d*2,5,-.8,-3+d*2,.7,.7,0xc8323a) end end)
  icon('sealed_letter',function(s) S.face(s,math.rad(270)) quad(s,{-7,0,5},{7,0,5},{7,0,-5},{-7,0,-5},0xeee0bc) limb(s,-7,-.4,5,0,-.4,-.6,.4,.4,0xa88a5a) limb(s,7,-.4,5,0,-.4,-.6,.4,.4,0xa88a5a) ball(s,0,-1,-.8,2.4,0x1c1a26) dot(s,0,-3.6,0,0xf4f0e4,2,3,2) end)
  icon('pirate_chart',function(s) S.face(s,math.rad(270)) quad(s,{-6,0,6},{6,0,6},{6,0,-6},{-6,0,-6},0xd8b87a) limb(s,-6.6,0,6,-6.6,0,-6,1.4,1.4,0xb98f54) limb(s,6.6,0,6,6.6,0,-6,1.4,1.4,0xb98f54) for i=0,3 do limb(s,-4+i*2,-.6,-3+i*1.6,-3+i*2,-.6,-2.4+i*1.6,.5,.5,0x6a4024) end for d=-1,1,2 do limb(s,3-1.4,-.8,3-d*1.4,3+1.4,-.8,3+d*1.4,.7,.7,0xc8323a) end end)
  icon('bottle_message',function(s) limb(s,-4,0,-4,1,0,1,3.4,3.4,0x5aa88a) limb(s,1,0,1,5,0,5,1.6,1.3,0x5aa88a) limb(s,5,0,5,6.6,0,6.6,1.5,1.4,0xb98048) limb(s,-3,-1,-3,.6,-1,.6,1.7,1.7,0xf4e8c8,true) end)
  icon('dice',function(s) box(s,-2,3,-3,6.6,6.6,6.6,0xf4ead0,.3) box(s,2,-4,-2,6.6,6.6,6.6,0xfff8e4,.9) for _,q in ipairs{{-2,3,.8},{2,-4,1.8},{1,-5.4,1.8},{3,-2.6,1.8}} do dot(s,q[1],q[2],q[3],0x2a1a20,3,2,2) end end)
  icon('town_goods',function(s) box(s,0,0,-2,11,10,9,0xa87448,.3) limb(s,-5,-5,2.6,5,-5,-6,.6,.6,wood) ball(s,1,1,4,2.4,gold) ball(s,-2,-1,3.6,2,0xb8323a) end)
  icon('gullflag',function(s) S.face(s,math.rad(270)) limb(s,-7,0,-8,-7,0,8,.9,.8,wood) quad(s,{-6,0,7},{7,0,6},{7,0,-3},{-6,0,-2},0x1c1a26,0,2) limb(s,-4,-1,4,0,-1,1.6,.9,1.1,0xf4f0e4) limb(s,0,-1,1.6,4.6,-1,4,1.1,.5,0xf4f0e4) end)
end
-- The world --------------------------------------------------------------------------
-- The cove lies at the north-east shore of Pearl Cay. The coordinates stand in the file of the game.
function P.world(kit)
  local C=require 'more.captain'
  local cove,town,islets=C.cove,C.town,C.islets
  local at,put,K,T,F=kit.at,kit.put,kit.K,kit.T,kit.F
  local things,floors,terrain,keepout=kit.things,kit.floors,kit.terrain,kit.keepout
  local function clear(x,y) things[at(x,y)]=0 end
  local function bulk(x,y,w,h) for v=y,y+(h or 1)-1 do for u=x,x+(w or 1)-1 do put(u,v,'bulk') keepout[at(u,v)]=2 end end end
  local B=cove.box
  kit.field(cove.x+1,cove.y-1,10,{name='Marrow Cove',square=true,soft=9,ground='sand',height=10.6})
  kit.late('Marrow Cove',B[1]-12,cove.dock[2]-3,B[3]+12,B[4]+14)
  -- A wide bay lies on both sides of the pier, so that a large ship has room to turn there.
  for x=cove.dock[1]-9,B[3]+8 do for y=cove.dock[2]-2,floor(435.4+sin(x*.8)*.9) do
    local i=at(x,y)
    if not kit.wet(i) then terrain[i],kit.hf[i],things[i],floors[i]=T.water,8,0,0 end
  end end
  -- The yard keeps its flat ground, and trodden earth lies around the fire.
  for y=B[2]-2,B[4]+3 do for x=B[1]-1,B[3]+1 do
    clear(x,y) keepout[at(x,y)]=2
    local d=sqrt((x-cove.fire[1])^2+(y-cove.fire[2])^2)
    if d<3.4+sin(x*2.1+y*1.3)*.8 then terrain[at(x,y)]=T.dirt end
  end end
  for x=B[1],B[3] do
    if x<cove.beach[1] or x>cove.beach[2] then put(x,B[2],'wall_shipwood') end
    if x<cove.gate[1] or x>cove.gate[2] then put(x,B[4],'wall_shipwood') end
  end
  for y=B[2],B[4] do put(B[1],y,'wall_shipwood') put(B[3],y,'wall_shipwood') end
  for _,p in ipairs(cove.props) do bulk(p[2],p[3],p[4],p[5]) end
  bulk(cove.cage[1],cove.cage[2]) bulk(cove.dice[1],cove.dice[2])
  put(cove.fire[1],cove.fire[2],'campfire')
  for _,q in ipairs{{471,447,'logs'},{474,450,'logs'},{477,449,'cauldron'},{478,449,'table'},{480,451,'stall'},{476,441,'crate'},{480,442,'barrel'},{480,441,'crate'},{484,442,'barrel'},{483,441,'crate'},
    {470,441,'barrel'},{466,454,'crate'},{466,455,'barrel'},{467,455,'crate'},{484,455,'barrel'},{480,455,'hay'},{481,455,'hay'},{472,458,'brazier'},{477,458,'brazier'},{469,455,'bones'},{484,449,'crate'},{484,450,'barrel'},{473,438,'crate'},{476,438,'lamp'}} do put(q[1],q[2],q[3]) keepout[at(q[1],q[2])]=2 end
  -- The pier runs to the north, into deep water.
  for y=cove.dock[2],cove.dock[4] do for x=cove.dock[1],cove.dock[3] do local i=at(x,y) floors[i],things[i],keepout[i]=F.dock,0,2 end end
  for _,q in ipairs{{463,441,'palm'},{462,446,'palm'},{463,452,'palm'},{488,449,'palm'},{487,455,'palm'},{469,459,'palm'},{481,460,'palm'},{470,438,'palm'},{482,438,'palm'},{488,444,'bush'},{466,459,'bush'},{484,459,'bush'},{478,461,'bones'},{471,461,'rubble'}} do
    local x,y=q[1],q[2] if not kit.wet(at(x,y)) and kit.free(x,y) then put(x,y,q[3]) end
  end
  kit.path(474,460,{name='Marrow Cove',to={463,464},ground='dirt',wide=1.2})
  -- The bell of the harbour.
  kit.late('The bell of Gullhaven',town.bell[1],town.bell[2],town.bell[1],town.bell[2]) bulk(town.bell[1],town.bell[2])

  -- The islets.
  local function isle(q,r,shape) kit.isle{name=q.name,x=q.x,y=q.y,r=r,like='Pearl Cay',danger=2,ground='sand',mount=0,shape=shape,fauna={{'snake',1},{'slime',1},{'hen',1}},flora={palm=3,bush=3,tallgrass=4,flowers=2},density=.1} end
  local function blob(q,rx,ry,turn) return function(x,y)
    local dx,dy=x-q.x,y-q.y
    local a=math.atan2(dy,dx)
    return 1-sqrt((dx/rx)^2+(dy/ry)^2)+sin(a*3+turn)*.1+sin(a*5-turn)*.06
  end end
  local q=islets.keelbreak
  isle(q,7,blob(q,8,6.5,1))
  -- No tree stands before the wreck.
  local function bare(x0,y0,x1,y1) for y=y0,y1 do for x=x0,x1 do local t=things[at(x,y)] if t>0 then clear(x,y) end keepout[at(x,y)]=2 end end end
  bare(q.wreck[1]-2,q.wreck[2]-1,q.wreck[1]+6,q.wreck[2]+6)
  bulk(q.wreck[1],q.wreck[2],4,2) kit.chest(q.chest[1],q.chest[2],3)
  for _,p in ipairs{{458,394,'crate'},{459,390,'boulder'},{466,394,'barrel'},{464,396,'bones'},{457,391,'rubble'}} do if kit.free(p[1],p[2]) and not kit.wet(at(p[1],p[2])) then put(p[1],p[2],p[3]) keepout[at(p[1],p[2])]=2 end end
  q=islets.saltbone
  isle(q,7,blob(q,6.6,7.4,2.4))
  bare(q.chest[1]-1,q.chest[2]-1,q.chest[1]+4,q.chest[2]+4)
  kit.chest(q.chest[1],q.chest[2],4)
  for _,m in ipairs{{-2,-3,'boulder'},{3,-1,'boulder'},{-3,1,'grave'},{-1,3,'grave'},{2,3,'grave'},{4,-4,'deadtree'},{1,-4,'boulder'}} do local p={q.x+m[1],q.y+m[2],m[3]} if kit.free(p[1],p[2]) and not kit.wet(at(p[1],p[2])) then put(p[1],p[2],p[3]) keepout[at(p[1],p[2])]=2 end end
  q=islets.candle
  isle(q,7,blob(q,7.4,6.6,4))
  -- The dig places. Each one has its own things beside it, so that the riddle is fair.
  for n,c in ipairs(C.charts) do
    kit.late('A share of the pirates '..n,c.x-4,c.y-4,c.x+4,c.y+4)
    if not kit.free(c.x,c.y) then clear(c.x,c.y) end
    keepout[at(c.x,c.y)]=1
    for _,m in ipairs(c.marks) do
      local x,y=c.x+m[1],c.y+m[2]
      assert(not kit.wet(at(x,y)),'The mark '..m[3]..' of chart '..n..' stands in the water') clear(x,y) put(x,y,m[3]) keepout[at(x,y)]=1
    end
    kit.places.digs[#kit.places.digs+1]={c.x,c.y,max(2,kit.places.regions[kit.rid[at(c.x,c.y)]].danger),chart=n}
  end
  -- An old sailor sits in the inn of Gullhaven. He knows the crew.
  local n for i,t in ipairs(kit.places.towns) do if t.name=='Gullhaven' then n=i end end
  kit.person('salt','old_salt',370,386,{town=n,name='Barnaby Reef',roam=0,title='an old sailor'})
end
-- The captain is a boss with a coat, a hat and a bird. She may have more shapes than the people around her.
function P.limits(kit) kit.limits.orla_marr=260 end

-- The rules of the pack: the cove by force and by disguise, the captain, the ship of the hero, the raid in each of its ways, and the treasure.
function P.test(kit)
  local G,M,X,D,World,check,run=kit.G,kit.M,kit.X,kit.D,kit.World,kit.check,kit.run
  local C,S,PL=require 'more.captain',require 'ship',kit.P
  local cove,town=C.cove,C.town
  local h
  -- The game loads the land again for each new realm and for each save.
  local file=assert(io.open('games/thornkeep/world.bin','rb'))
  local land=file:read('*a') file:close()
  local function far(a,x,y) return sqrt((a.x-x)^2+(a.y-y)^2) end
  local function wait(limit,test,ix,iy,each) for i=1,limit*30 do if each then each() end run(1/30,ix,iy) if test() then return i/30 end end end
  local function start(x,y,o)
    o=o or {}
    if h and h.flags and h.flags.captain_blast then World.load(land) end
    h=kit.new() kit.strong() kit.clean() S.clear()
    h.flags=o.flags or {}
    h.flags.captain_next=h.flags.captain_next or 1e9
    h.x,h.y=G.place(x,y) h.z=World.z(h.x,h.y)
    if o.mask then h.gear.head,h.gear.cloak=G.item('tricorn'),G.item('pirate_sash') G.recalc() end
    G.clock=12*60
    run(.2)
    return h
  end
  local function heal() h.hp,h.stam,h.mana=h.max,h.maxStam,h.maxMana h.poison=nil end
  local function count(id) local n=0 for _,m in ipairs(G.mobs) do if not m.dead and (not id or m.mob==id) then n=n+1 end end return n end
  local function first(id) for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead then return m end end end
  local function focus(kind,x,y,fx,fy) if x then if h.ship then S.leave(h) end h.x,h.y=x,y h.z=World.z(x,y) h.fx,h.fy=fx or 0,fy or -1 end G.findFocus() return G.focus and G.focus.kind==kind and G.focus end
  local function work(f) M.do_[f.kind](f) check('the work of '..f.kind,h.gather) wait(9,function() return not h.gather end) end
  local function again() local t=M.parse(M.pack()) World.load(land) M.unpack(assert(t)) h=G.hero run(.3) return h end

  -- The places.
  for n,c in ipairs(C.charts) do
    local dig for i,q in ipairs(PL.digs) do if q.chart==n then dig=i check('the place of chart '..n,q[1]==c.x and q[2]==c.y and World.clear(c.x+.5,c.y+.5,.26)) end end
    check('chart '..n,dig and #c.line>20 and #c.marks>0)
    for _,m in ipairs(c.marks) do local th=D.things[World.thing[World.at(c.x+m[1],c.y+m[2])]] check('the mark '..m[3]..' of chart '..n,th and th.name==m[3]) end
  end
  for i,b in ipairs(C.bottles) do check('the ground of bottle '..i,World.clear(b[1],b[2],.26),b[1]..','..b[2]) check('the words of bottle '..i,C.notes[i]) end
  for i,q in ipairs(cove.posts) do if not q.tower then check('post '..i,World.clear(q[2],q[3],.2),q[2]..','..q[3]) end for _,w in ipairs(q.haul or q.round or {}) do check('the way of post '..i,World.clear(w[1],w[2],.2),w[1]..','..w[2]) end end
  for i,l in ipairs(town.landing) do check('landing '..i,World.clear(l[1]-1,l[2],.26)) end

  -- The cove without a disguise: the lookout calls everybody.
  start(475,469)
  check('the camp is there',C.camp and #C.camp.mobs==12 and C.gull() and C.gull().camp and C.orla)
  local s=C.gull()
  check('the captive waits',C.captive and C.captive.caged)
  check('nobody saw the hero',not wait(3,function() for _,m in ipairs(C.camp.mobs) do if m.awake then return true end end end))
  h.x,h.y=474.8,459.6
  check('a foe wakes the camp',wait(9,function() local n=0 for _,m in ipairs(C.camp.mobs) do if m.awake then n=n+1 end end return n>=9 end,0,0,heal))
  local look=first('pirate_lookout')
  check('the lookout comes down',wait(6,function() return not look.perch end,0,0,heal) and World.clear(look.x,look.y,.2))
  check('the camp fights',wait(20,function() local n=h.hp<h.max h.hp=h.max return n end))
  -- All fall. The camp stays empty for two days of the game.
  for _,m in ipairs(C.camp.mobs) do if not m.dead then G.hurt(m,1e6,h,{pure=true}) end end
  run(1) check('the camp fell',#C.camp.mobs==0 and h.flags.captain_dead==2^12-1 and h.flags.captain_letter and h.flags.captain_piece_1,h.flags.captain_dead)
  h.x,h.y=G.place(420,460) run(1) check('the camp rests without a hero',not C.camp and not C.gull())
  h.x,h.y=G.place(475,462) run(1) check('an empty camp',C.camp and #C.camp.mobs==0 and C.gull())
  h.x,h.y=G.place(420,460) run(1) h.play=h.play+3*G.DAYTIME h.x,h.y=G.place(475,466) run(1) check('new hands',C.camp and #C.camp.mobs==12)

  -- The disguise. Nobody fights a hero with the hat and the sash until a blow.
  start(475,466,{mask=true})
  check('the hero looks like a pirate',C.masked())
  h.x,h.y=475,454 local s=C.gull()
  check('the ship lies at the pier',far(s,cove.berth[1],cove.berth[2])<4 and wait(5,function() return s.plank and s.plank.t>=1 end),far(s,cove.berth[1],cove.berth[2]))
  for _,p in ipairs{{474.8,459},{474.9,455},{475,451.5},{478.5,452.5},{477,446},{475,441.4},{474.9,434}} do h.x,h.y=p[1],p[2] run(1.2) end
  local calm=true for _,m in ipairs(C.camp.mobs) do if m.side~='calm' or m.awake or m.target then calm=false end end
  check('the camp is calm',calm and h.hp==h.max)
  local talker=C.camp.mobs[1] h.x,h.y=talker.x-.2,talker.y+1 local f=focus('captain_talk') check('a talk at the fire',f) M.do_.captain_talk(f) check('the words of a pirate',f.mob.words)
  check('the dice',focus('captain_dice',470.6,452.2))
  -- The camp works: a deckhand carries goods over the pier.
  local hauler for _,m in ipairs(C.camp.mobs) do if m.post.haul then hauler=m end end
  h.x,h.y=475,452 check('a deckhand carries a load',wait(20,function() return hauler.load end) and wait(20,function() return not hauler.load end))
  G.hurt(talker,5,h) run(.6) check('a blow ends the disguise',not C.masked() and talker.side=='foe' and talker.awake)
  run(1) check('the clothes help again later',C.guise.blown>G.time+100) C.guise.blown=0 check('a second try',C.masked())

  -- The cage, the store and the loot, by stealth.
  start(481,452.6,{mask=true})
  for _,m in ipairs(C.camp.mobs) do if m.post.round then m.post={m.post[1],m.x,m.y,at={470,440}} end end
  G.give('lockpick',2) h.sneak=true
  local f=focus('captain_cage') check('the cage',f) work(f)
  check('the captive is free',h.flags.captain_free and not C.captive and h.flags.captain_chart_1 and G.count('pirate_chart')==1)
  f=focus('captain_loot',477.9,443) check('the goods of the camp',f) M.do_.captain_loot(f) check('a chest full of goods',h.flags.captain_loot)
  h.x,h.y=483,447 f=focus('captain_fuse') check('the powder store',f)
  local wall=World.block[World.at(cove.hole[1],443)]
  check('the wall stands',wall==1,wall)
  work(f) check('the powder burns',C.fuse)
  h.x,h.y=475,452 local hp=h.hp
  check('the blast',wait(8,function() return h.flags.captain_blast end) and h.hp==hp)
  check('a way through the wall',World.block[World.at(cove.hole[1],443)]==0 and World.clear(cove.hole[1]+.5,443.5,.26))
  again() check('the way stays open after the load',h.flags.captain_blast and World.block[World.at(cove.hole[1],443)]==0)
  h.x,h.y=483.3,447.5 check('no second store',not focus('captain_fuse'))
  start(490,455) check('a new realm has the wall',World.block[World.at(cove.hole[1],443)]==1)
  -- The loose plank leads through the east wall in both directions.
  f=focus('captain_plank',486.8,453.5) check('the loose plank',f) M.do_.captain_plank(f) check('inside',h.x<485 and h.x>483 and World.clear(h.x,h.y,.26),h.x) h.x=484.4 f=focus('captain_plank') check('the plank from the inside',f) M.do_.captain_plank(f) check('outside again',h.x>486)
  -- The blast hurts a hero who stays.
  start(483,447.2,{mask=true}) h.hp=h.max C.light() check('the store hurts',wait(8,function() return h.flags.captain_blast end) and h.hp<h.max*.8,h.hp)

  -- The captain looks closely.
  local function board(o) start(474.9,434,o) local s=C.gull() S.aboard(s,h,S.spot(s,-.6,0)) run(.2) return s,C.orla end
  local s,m=board{mask=true}
  h.flags.captain_dead=2^12-1
  check('a masked hero on her deck',h.ship==s and m.side=='calm' and not m.awake)
  S.aboard(s,h,m.u-1.2,m.v) check('she finds the hero',wait(12,function() return not C.masked() end) and m.side=='foe')
  -- The powder can be wet before the fight.
  s,m=board{mask=true} m.side='calm' local at for u=-2.2,-1.3,.1 do if not at and S.open(u,.2) then at=u end end S.aboard(s,h,at,.2) run(.1) m.u,m.v=1.6,0 for _,q in ipairs(s.crew) do if q~=m then q.dead=true end end
  h.sneak=true f=focus('captain_wet') check('the powder on her ship',f) work(f) check('wet powder',h.flags.captain_wet)

  -- The fight. Her crew falls first, then she climbs, calls three deckhands and lights the barrel.
  local function duel(o) s,m=board(o) S.aboard(s,h,.6,.2) check('she speaks before the fight',wait(2,function() return m.introT end) and not m.target) check('the fight starts',wait(6,function() return m.target==h or m.deed or m.wind end,0,0,heal)) for _,q in ipairs(s.crew) do if q~=m then G.hurt(q,1e6,h,{pure=true}) end end run(.2) return s,m end
  duel()
  check('the captain is a boss',m.boss and m.max==1140)
  G.hurt(m,m.hp-m.max*.6,h,{pure=true})
  check('three deckhands come down',wait(1,function() local n=0 for _,q in ipairs(G.mobs) do if q.mob=='pirate_deckhand' and q.ship==s and not q.dead then n=n+1 end end return n==3 end,0,0,heal))
  check('they land on the deck',wait(4,function() for _,q in ipairs(G.mobs) do if q.mob=='pirate_deckhand' and (q.air or 0)>0 then return false end end return true end,0,0,heal))
  for _,q in ipairs(G.mobs) do if q.mob=='pirate_deckhand' and q.ship==s then G.hurt(q,1e6,h,{pure=true}) end end
  check('she climbs the ropes',wait(30,function() m.hp=math.max(m.hp,m.max*.5) return m.up end,0,0,heal))
  local hp=m.hp G.hurt(m,60,h,{skill='blades'}) check('a blade does not reach her there',m.hp>=hp-1,m.hp-hp) hp=m.hp G.hurt(m,40,h,{skill='archery'}) check('an arrow reaches her',m.hp<hp)
  check('she comes down',wait(12,function() return not m.up end,0,0,heal) and wait(3,function() return (m.air or 0)<=0 and m.ship==s end,0,0,heal))
  check('she stays on her ship',m.ship==s and S.open(m.u,m.v))
  G.hurt(m,math.max(1,m.hp-m.max*.28),h,{pure=true}) check('she lights a barrel',wait(1,function() return C.keg end,0,0,heal) and not C.keg.wet)
  -- Pushes send it over the rail.
  local k=C.keg run(.1,0,0) local pushed
  for _=1,20 do if C.keg and not C.keg.over then S.aboard(s,h,S.spot(s,k.u-.5,k.v*.3)) heal() G.findFocus() if G.focus and G.focus.kind=='captain_push' then pushed=true M.do_.captain_push(G.focus) end run(.35) end end
  check('the hero pushes the barrel',pushed) hp=s.hp
  check('the sea takes the blast',wait(3,function() return not C.keg end,0,0,heal) and h.flags.captain_barrel and s.hp==hp)
  -- A barrel that stays on board hurts the ship and the hero.
  C.barrel(m) C.keg.t=.5 h.hp=h.max S.aboard(s,h,S.spot(s,C.keg.u-.7,C.keg.v)) hp=s.hp run(1) check('the blast on the deck',not C.keg and s.hp<hp-40 and h.hp<h.max*.75 and h.hp>0,h.hp/h.max) heal()
  G.hurt(m,1e5,h) check('she kneels',m.yields and not m.dead and m.hp>0 and m.side=='calm') run(3,0,0) check('the choice',not h.flags.captain_won)
  hp=m.hp G.hurt(m,1e5,h) check('nobody kills her on her knees',not m.dead)
  f=focus('captain_fate') if not f then S.aboard(s,h,S.spot(s,m.u-.8,m.v)) f=focus('captain_fate') end check('the hero can speak with her',f)

  -- The mercy of the hero. The ship is his, with a crew.
  C.win('spared') run(.5)
  check('the ship of the hero',s.mine and s.kind=='own' and s.style=='gull' and s.name=='Black Gull' and not s.camp and S.mine(true)==s and s.max==400)
  check('two sign on',#s.crew==2 and s.crew[1].npc and s.crew[2].npc,#s.crew)
  check('Gullbite',h.named.gullbite)
  check('she goes',wait(5,function() return m.dead or m.gone end))
  check('the camp is free',C.camp.mobs[1].side=='calm' and C.camp.mobs[1].free)
  -- The captive joins the crew after her cage opens.
  G.give('lockpick',1) f=focus('captain_cage',481.4,453.5) check('the cage after the victory',f) work(f) check('the navigator comes',wait(20,function() return #s.crew==3 end) and C.mates(s)[1])
  -- Sail, save, load, sleep, travel and a cave.
  local function whole(name) local s=S.mine(true) check('the ship after '..name,s and #S.list==1 and s.style=='gull' and s.name=='Black Gull' and s.hp>300 and #s.crew==3 and C.mates(s)[1] and C.mates(s)[2] and C.mates(s)[4],s and #s.crew) return s end
  -- A fallen pirate lies beside the wheel, and the first look still goes to the wheel.
  S.aboard(s,h,S.spot(s,S.HELM,.3)) run(.1) G.bodies[#G.bodies+1]={body=true,x=h.x,y=h.y,z=h.z,name='Deckhand',items={G.item'bread'},t=500,lift=0,look='pirate_deckhand'}
  G.findFocus() check('the wheel comes first',G.focus and G.focus.kind=='helm',G.focus and G.focus.kind) M.do_.helm(G.focus) run(.6) check('the first time at the wheel',h.steers and h.flags.captain_wheel and C.salute,('%s %s %s %s'):format(tostring(h.steers),tostring(h.flags.captain_wheel),tostring(C.salute),s.style))
  run(1) S.unhelm(h) S.aboard(s,h,S.spot(s,S.HELM,.3)) run(.1) G.findFocus() check('then the hero can search him',G.focus and G.focus.kind=='body',G.focus and G.focus.kind) table.remove(G.bodies)
  S.aboard(s,h,S.spot(s,S.HELM,.3)) S.helm(h) check('the hero at the wheel',h.steers) local x0,y0=s.x,s.y run(9,1,0) check('the ship sails',far(s,x0,y0)>6,far(s,x0,y0)) whole('a voyage')
  s=nil again() s=whole('a save and a load') check('the hero is still on board',h.ship==s) run(4,1,0) check('she sails after the load',s.v>1,s.v)
  M.sleep(true) run(1) whole('a sleep')
  S.leave(h) G.travel(262,270,true) run(2) s=whole('a voyage by an arch')
  local l=PL.dungeons[1].levels[1] G.travel(l.ux+1,l.uy+1,true) run(2) s=whole('a cave') again() s=whole('a load in a cave')
  h.x,h.y=G.place(413.5,399.5) run(2) check('the hero calls her to Gullhaven',S.call(h.x,h.y)) run(3) s=whole('a call') check('she lies at the pier',far(s,h.x,h.y)<14,far(s,h.x,h.y))
  -- The crew wants its pay.
  check('a paid crew is glad',C.mood()=='glad' or C.mood()=='sour') h.flags.captain_paid=math.floor(h.play/G.DAYTIME) check('no pay is due',not C.pay(s)) h.play=h.play+5*G.DAYTIME run(1) check('an angry crew',C.mood()=='angry' and s.top<S.kinds.own.top) h.gold=10 check('no gold',not C.pay(s)) h.gold=1000 check('the pay',C.pay(s) and h.gold==1000-5*3*C.WAGE and C.mood()=='glad') run(1) check('a glad crew with a navigator',s.top>S.kinds.own.top)
  -- Red Orla sits in the inn.
  h.x,h.y=G.place(368.5,390) run(1.5) check('the guest of the inn',C.guestm and C.guestm.npc.role=='captain' and World.clear(C.guestm.x,C.guestm.y,.2)) h.x,h.y=G.place(300,300) run(1.5) check('she stays there alone',not C.guestm)
  -- The cove stays free.
  h.x,h.y=G.place(475,452) run(1) check('no second captain',C.camp and #C.camp.mobs<=6 and not first('orla_marr') and #S.list==1) for _,q in ipairs(C.camp.mobs) do check('a free pirate',q.side=='calm') end

  -- The hero can end it. The body gives its goods, and the ship is his too.
  duel{flags={captain_wet=true}} G.hurt(m,math.max(1,m.hp-m.max*.28),h,{pure=true}) wait(1,function() return C.keg end,0,0,heal) check('the wet barrel',C.keg and C.keg.wet) hp=s.hp check('it only smokes',wait(9,function() return not C.keg end,0,0,heal) and s.hp==hp and (m.stun or 0)>0)
  G.hurt(m,1e5,h) run(.2) C.win('killed') run(.5) check('the end of the captain',m.dead and s.mine and h.flags.captain_won=='killed' and h.named.gullbite) h.x,h.y=G.place(368.5,390) run(1.5) check('nobody sits in the corner',not C.guestm)
  -- A hero who falls leaves her as she was.
  duel() h.hp=1 G.hurt(h,1e6,m,{pure=true}) run(2) check('the hero falls',h.shade) check('she waits for the next try',wait(70,function() return not m.awake or m.gone end))

  -- The raid. The first one starts by itself near the harbour, and the next one waits for 3 days.
  start(408,402) h.flags.captain_next=nil run(1.2) check('the day of the raid',h.flags.captain_next and h.flags.captain_next<=h.play+600) h.play=h.flags.captain_next+1
  local r=wait(2,function() return C.raiding() end) check('the raid comes',r) check('three days between two raids',h.flags.captain_next>=h.play+3*G.DAYTIME-5)
  local function hide() h.hp=h.max for _,m in ipairs(C.raiding() and C.raiding().mobs or {}) do m.target=nil end end
  local r=C.raiding() check('the ship of the raid',r.ship and r.ship.name=='Salt Wolf')
  local t=wait(30,function() return #r.boats==2 end,0,0,heal) check('two boats',t and #r.mobs>=6,t) t=wait(30,function() return r.stage=='land' end,0,0,heal) check('the boats land',t,t) check('the bell rings',r.rung)
  -- Stopped: the hero beats all of them.
  local gold,fame=h.gold,h.fame
  check('the raid is broken',wait(60,function() heal() for _,m in ipairs(r.mobs) do if not m.dead and m.state=='shore' then G.hurt(m,1e6,h,{pure=true}) end end return not C.raiding() end)) check('Gullhaven pays',C.last=='stopped' and h.gold>gold+100 and h.fame>fame and h.flags.captain_stopped)
  check('no boat stays',not C.raiding() and count('pirate_deckhand')==0,count('pirate_deckhand'))
  -- Lost: nobody stops them. The goods lie in the cove, and the hero brings them back.
  start(396,404) for i=#G.mobs,1,-1 do if G.mobs[i].npc and G.mobs[i].npc.role=='guard' then G.drop(G.mobs[i]) table.remove(G.mobs,i) end end G.populate=G.populate
  C.raid() r=C.raiding() local crates=r.crates
  local t=wait(200,function() h.hp=h.max h.x,h.y=G.place(389,400) for _,m in ipairs(G.mobs) do if m.npc and m.npc.role=='guard' then m.x,m.y,m.target=380,390,nil end end return not C.raiding() end) check('the pirates get away',t and C.last=='lost',tostring(t)..' '..tostring(C.last)) check('the goods lie in the cove',(h.flags.captain_goods or 0)>0,h.flags.captain_goods)
  local lost=h.flags.captain_goods
  h.x,h.y=477.9,443 run(.5) f=focus('captain_loot') check('the goods of the town',f and f.label=='Take back the goods') M.do_.captain_loot(f) check('the crates',G.count('town_goods')==lost and h.flags.captain_goods==0)
  local seller for _,p in ipairs(PL.people) do if p.role=='goods' and PL.towns[p.town].name=='Gullhaven' then seller=p end end check('a seller in Gullhaven',seller)
  gold=h.gold M.do_.talk{mob={npc=seller,name=seller.name,x=h.x+1,y=h.y}} check('the town pays for the goods',G.count('town_goods')==0 and h.gold==gold+55*lost)
  -- Followed: a masked hero sits down in a boat.
  start(396,404,{mask=true}) C.raid() r=C.raiding()
  check('the boats land for a masked hero',wait(60,function() return r.stage=='land' end,0,0,heal)) for _,m in ipairs(r.mobs) do check('a calm pirate',m.side=='calm') end
  local b=r.boats[1] f=focus('captain_join',b.land[1]-1,b.land[2]) check('a seat in the boat',f) M.do_.captain_join(f) check('the hero sits',h.hold=='sit' and C.rider==b)
  check('the hero comes to the cove',wait(90,function() return not C.raiding() end) and C.last=='followed' and far(h,476,438)<8 and World.clear(h.x,h.y,.26) and not h.hold,('%.1f %.1f %s'):format(h.x,h.y,tostring(C.last))) run(1) check('the camp does not count the hats',C.masked() and C.camp and C.camp.mobs[1].side=='calm')
  -- Late: the hero sits down when the pirates already run, and nobody stays behind on a seat.
  start(396,404,{mask=true}) C.raid() r=C.raiding() check('the pirates turn back',wait(120,function() return r.stage=='leave' end,0,0,heal)) wait(1,function() return false end,0,0,heal)
  b=r.boats[1].state=='beach' and r.boats[1] or r.boats[2] f=focus('captain_join',b.land[1]-1,b.land[2]) check('a late seat',f) M.do_.captain_join(f)
  check('the last boat takes the hero along',wait(40,function() return not C.raiding() end,0,0,heal) and C.last=='followed' and not h.hold and not C.rider,('%s %s'):format(tostring(C.last),tostring(h.hold)))
  -- The hero gets up again, and an empty boat takes nobody along.
  start(396,404,{mask=true}) C.raid() r=C.raiding() wait(60,function() return r.stage=='land' end,0,0,heal) b=r.boats[1]
  f=focus('captain_join',b.land[1]-1,b.land[2]) M.do_.captain_join(f) h.x,h.y=G.place(b.land[1]-4,b.land[2]) run(.1) check('the hero gets up',not C.rider and not h.hold and C.raiding())
  f=focus('captain_join',b.land[1]-1,b.land[2]) M.do_.captain_join(f) for _,m in ipairs(b.crew) do if not m.dead then G.hurt(m,1e5,nil,{pure=true}) end end r.t=80
  check('a boat without a crew',wait(5,function() return not C.rider end,0,0,heal) and not h.hold and World.clear(h.x,h.y,.26)) wait(100,function() return not C.raiding() end,0,0,heal) check('the raid still ends',not C.raiding(),r.stage)
  -- Missed: the hero leaves.
  start(408,402) C.raid() run(2) h.x,h.y=G.place(262,270) run(1) check('a raid without the hero',not C.raiding() and C.last=='missed' and h.flags.captain_goods>0 and not S.list[1],C.last) h.x,h.y=G.place(408,402) run(1.5) check('the town tells it',not C.news)
  -- A save in a raid, and a hero who falls in it.
  start(408,402) C.raid() wait(60,function() return C.raiding().stage=='land' end,0,0,heal) again() check('a load ends the raid',not C.raiding()) run(2)
  start(408,402) C.raid() wait(60,function() return C.raiding().stage=='land' end,0,0,heal) G.hurt(h,1e6,nil,{pure=true}) check('the hero falls in the raid',wait(200,function() return not C.raiding() end),C.last)
  -- The bell before the boats: more gold.
  start(408,404) G.spawnT=0 run(.3) C.raid() f=focus('captain_bell',409.6,403.4) check('the bell',f) M.do_.captain_bell(f) check('the hero rings first',C.raiding().mine and C.bellT>G.time) check('the guards come',wait(20,function() for _,m in ipairs(G.mobs) do if m.npc and m.npc.role=='guard' and not m.dead and far(m,413,405)<8 then return true end end end,0,0,heal))

  -- A ship that sinks is not lost. The shipwright raises the one of the hero, with her name, her sail and her crew.
  s,m=board() C.win('spared') run(6) s.name,s.sail,s.max='Red Hen',2,480 local hands={s.crew[1],s.crew[2]}
  S.hurt(s,1e6,nil) check('the ship goes down',s.sunk and h.flags.captain_sunk) run(14)
  check('the ship is on the ground',not C.gull() and not S.mine(true) and h.boat) check('the crew swims ashore',hands[1].dead and hands[2].dead and not hands[1].killed and not hands[2].killed)
  again() check('the save knows the wreck',h.flags.captain_sunk and h.flags.captain_sunk_name=='Red Hen' and h.flags.captain_sunk_crew==6,h.flags.captain_sunk_crew)
  h.boat=nil h.x,h.y=G.place(413.5,399.5) s=C.salvage()
  check('the divers raise her',s and s.mine and s.style=='gull' and s.name=='Red Hen' and s.sail==2 and s.max==480 and s.hp==480 and #s.crew==2,s and #s.crew)
  check('only once',not h.flags.captain_sunk and not C.salvage()) check('she comes to the pier',S.call(h.x,h.y)) run(2) check('one ship',#S.list==1)
  -- The pirates raise their own ship. Red Orla does not die at the pier without a fight.
  s,m=board() S.leave(h) h.x,h.y=G.place(475,452) run(.2) S.hurt(s,1e6,h) run(14)
  check('the captain swims ashore',m.dead and not m.killed and not C.orla and not h.flags.captain_won and not (h.bosses.orla_marr and h.bosses.orla_marr.n>0)) check('the berth is empty',not C.gull())
  h.x,h.y=G.place(420,460) run(1) h.x,h.y=G.place(475,466) run(1) check('the berth stays empty',C.camp and not C.gull())
  h.x,h.y=G.place(420,460) run(1) h.play=h.play+2.1*G.DAYTIME h.x,h.y=G.place(475,466) run(1) check('the Black Gull is back',C.gull() and C.orla and C.orla.hp==1140)
  -- A barrel and a fire do not sink the prize.
  s,m=board() m.awake=true s.hp=50 C.barrel(m) C.keg.t=.2 heal() run(1) check('the barrel leaves the hull afloat',not C.keg and not s.sunk and s.hp>0,s.hp) heal() m.side='foe' s.burn=1 G.hurt(m,1e5,h) check('the fire ends with the fight',m.yields and s.burn==0)

  -- Wrong values in a save do not stop the game.
  start(475,466) local t=M.parse(M.pack()) t.hero.flags={captain_dead='x',captain_goods=-4,captain_next=1e300,captain_back={},captain_paid=0/0,captain_won=true,captain_sunk=true,captain_sunk_name=7,captain_sunk_crew=1e9,captain_raised='soon'} M.unpack(t) h=G.hero run(1)
  local f0=h.flags check('a damaged save',not f0.captain_dead and not f0.captain_goods and f0.captain_next~=1e300 and not f0.captain_back and not f0.captain_paid and f0.captain_won=='spared' and not f0.captain_sunk_crew) check('a ship from a damaged save',C.salvage() and C.gull().name=='Black Gull') S.clear()

  -- The town talks about the raid, and each pirate at the fire holds a mug in place of a blade.
  start(406,403) G.spawnT=0 run(.3) C.raid() r=C.raiding() wait(60,function() return r.stage=='land' end,0,0,heal) local said,idle={},0
  for _,m in ipairs(G.mobs) do m.words=nil end
  wait(14,function() return C.raiding()~=r end,0,0,function() heal() for _,m in ipairs(G.mobs) do if m.npc and m.words and not said[m] then said[m]=m.words for _,l in pairs{X.talk.folk,X.talk.guard} do for _,w in ipairs(l) do if w==m.words then idle=idle+1 end end end end end end)
  check('nobody chats in a raid',next(said) and idle==0,idle) wait(200,function() return not C.raiding() end,0,0,heal)
  start(475,470) run(3) local mugs=0 for _,m in ipairs(C.camp.mobs) do if m.load=='mug' then mugs=mugs+1 end end check('four mugs at the fire',mugs==4,mugs)
  C.alarm() mugs=0 for _,m in ipairs(C.camp.mobs) do if m.load then mugs=mugs+1 end end check('blades at the alarm',mugs==0,mugs)
  -- After the blast, one pirate speaks at a time.
  start(478,470,{mask=true}) C.light() wait(8,function() return h.flags.captain_blast end,0,0,heal) local most=0
  wait(12,function() return false end,0,0,function() local n,seen=0,{} for _,m in ipairs(C.camp.mobs) do if (m.wordsT or 0)>0 and m.words then if seen[m.words] then n=n+1 end seen[m.words]=true end end most=math.max(most,n) heal() end) check('no line comes twice',most==0,most)

  -- The trail.
  start(410,402) C.letter() check('the letter',G.count('captain_letter')==1 and G.count('captain_map_1')==1) C.letter() check('one letter',G.count('captain_letter')==1)
  f=focus('captain_wreck',462,393.2) check('the wreck of Keelbreak',f) work(f) check('the second part',G.count('captain_map_2')==1) C.piece(3) check('the map',h.flags.captain_map and G.count('captain_map')==1 and G.count('captain_map_1')==0 and G.count('captain_map_2')==0)
  for _,id in ipairs{'captain_letter','captain_map'} do for _,it in ipairs(h.pack) do if it.id==id then check('read '..id,M.use(it)) end end end
  -- The charts lead to larger treasures.
  G.give('shovel',1) local seen={}
  for n=1,#C.charts do
    h.pack={} G.give('shovel',1) check('the chart comes',C.chart()==n) local it for _,q in ipairs(h.pack) do if q.id=='pirate_chart' then it=q end end check('look at chart '..n,M.use(it) and h.dig==it and C.chartOf(it)==n)
    local c=C.charts[n] kit.clean() f=focus('treasure',c.x+.5,c.y+.5) check('the place of the share',f,G.focus and G.focus.kind) M.do_.treasure(f) wait(20,function() return not h.gather end,0,0,heal)
    local b=G.bodies[#G.bodies] for i=1,#G.bodies do if G.bodies[i].name=='Share of a pirate' then b=G.bodies[i] end end check('the share '..n,b and b.name=='Share of a pirate' and h.flags['captain_share_'..n]) kit.clean()
  end
  check('no ninth chart',not C.chart())
  -- The bottles.
  for i,b in ipairs(C.bottles) do f=focus('captain_bottle',b[1]+.4,b[2]) check('bottle '..i,f and f.n==i,G.focus and G.focus.kind) M.do_.captain_bottle(f) check('an empty bottle',h.flags['captain_bottle_'..i]) end
  -- The mate and his chest.
  local q=C.islets.saltbone.chest start(q[1]+.5,q[2]+1.6) check('the chest of the mate',M.do_.chest) M.do_.chest{kind='chest',tx=q[1],ty=q[2],x=q[1]+.5,y=q[2]+.5} check('he does not open it',not (G.openChests or {})[q[2]*D.W+q[1]])
  h.flags.captain_mate=true M.do_.chest{kind='chest',tx=q[1],ty=q[2],x=q[1]+.5,y=q[2]+.5} wait(6,function() return not h.gather end)

  -- The dice.
  check('a pair counts more',C.score{3,3,1}==11 and C.score{6,5,4}==15 and C.score{2,2,2}==102 and C.score{1,1,1}>C.score{6,6,5}) local k=C.keeps{2,2,5} check('the other player keeps a pair',k[1] and k[2] and k[3]) k=C.keeps{1,3,6} check('he throws the low dice',not k[1] and not k[2] and k[3])
  -- A hero from an older save has no flags of the pack, and the ship of the camp never goes into a save.
  start(475,466) local t=M.parse(M.pack()) check('the ship of the camp is not in the save',#(t.ships or {})==0,#(t.ships or {})) t.hero.flags=nil M.unpack(t) h=G.hero run(1) check('an old save',C.camp and C.gull())
  s=C.gull() S.aboard(s,h,S.spot(s,0,0)) run(.1) again() check('a save on her deck',not h.ship and World.clear(h.x,h.y,.26),h.x) run(1)
  -- The weapons and the shots.
  start(475,466) h.gear.weapon,h.gear.shield=G.item('hand_cannon'),nil G.recalc() check('a hand cannon needs shot',G.weapon().id=='hand_cannon' and G.count('lead_shot')==0) G.give('lead_shot',3) G.shots={} h.fx,h.fy=0,1 h.cool,h.swing=0,nil G.attack() wait(4,function() return #G.shots>0 end) check('a shot flies',#G.shots==1 and G.count('lead_shot')==2)
end
return P
