-- The sprites of the isle Alvey: ground, trees, the great linden, the houses of Lindenhall, lamps, bridges and icons.
-- scripts/thornkeep/alvey.lua gives these functions to the art script. The brushes are in alvey-paint.lua.
local A={}
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local S=require 'sculpt'
local B=dofile('scripts/thornkeep/alvey-paint.lua')(S)
local hash,noise=B.hash,B.noise
local Pack=require 'more.alvey'

-- Colours from dark to light. The shadows lean to violet, and the lights lean to a warm yellow.
local gold=B.ramp(0x1c1018,0x2c2118,0x45401c,0x6f6c22,0xa5952a,0xd8b338,0xf5d660,0xfff2ac)
local green=B.ramp(0x18121a,0x24261c,0x36441f,0x556d28,0x80983a,0xb2bf4a,0xdede74,0xfaf6bc)
local amber=B.ramp(0x200f18,0x37201a,0x5c381a,0x8d5e20,0xc08a2a,0xe8b53c,0xfad868,0xfff2b4)
local bark=B.ramp(0x1a1014,0x33211f,0x573a2c,0x82603f,0xae8c5c,0xd6bb86,0xf4e4b8)
local pale=B.ramp(0x2a1c1c,0x54392c,0x85603f,0xb58d5c,0xdcbc86,0xf4dfb4,0xfff4d8)
local moss=B.ramp(0x1c2618,0x2f421e,0x4c6628,0x748c3a,0xa6b45a)
local silver=B.ramp(0x141a22,0x22322e,0x36544a,0x567c66,0x84a88a,0xb8cfae,0xe2ecd2,0xfbfdf2)
local copper=B.ramp(0x1e0e16,0x3e1a1c,0x6c2c1e,0x9c4722,0xc96c2e,0xe89848,0xf8c67c,0xffe9bc)
local violet=B.ramp(0x1a1022,0x30203e,0x503664,0x785490,0xa27cb8,0xc8a8da,0xe6d2f2,0xfaf2ff)
local birch=B.ramp(0x26222a,0x57525a,0x8e8a8a,0xbcb8b0,0xdedacf,0xf4f1e8,0xffffff)

-- Ground -----------------------------------------------------------------------
function A.ground(k)
  local hash=k.hash
  -- The spring grass of the isle, with small white and blue flowers and fallen petals.
  local t=k.texture(k.tones({0x335a3c,0x4b7a45,0x68994c,0x8bb556,0xb2cf68},301,4,23),2)
  k.tufts(t,302,150,0x28472b,0xdcf09c)
  k.scatter(t,303,34,function(x,y,r)
    local c=r<.42 and 0xf8f6ff or r<.74 and 0xb9c8ff or 0xffe48c
    t.set(x,y,c) t.set(x+1,y,c) t.set(x,y-1,c) t.set(x+1,y+1,0x39603a)
  end)
  k.scatter(t,304,44,function(x,y,r) local c=r<.6 and 0xf0d060 or 0xfff0b8 t.set(x,y,c) t.set(x+1,y,c) t.set(x+1,y+1,0x4f6a34) end)
  k.tiles('glade',t)
  -- Gold leaves cover the ground below the lindens.
  t=k.texture(k.tones({0x3d4a28,0x5c6a30,0x7f8436,0xa89c3c,0xcdb648},311,5,19),2)
  k.tufts(t,312,54,0x33401f,0xb8c860)
  k.scatter(t,313,330,function(x,y,r,i)
    local c=r<.2 and 0xa8752a or r<.55 and 0xd9a833 or r<.85 and 0xf2cf52 or 0xfff0a0
    t.set(x,y,c) t.set(x+1,y,c)
    if i%2==0 then t.set(x+1,y-1,c) else t.set(x+2,y,k.mul(c,.8)) end
    t.set(x+1,y+1,0x4c421f)
  end)
  k.tiles('goldfall',t)
  -- Flat pale stones with moss between them.
  local N=k.N
  local pts,count={},11
  for i=0,count*count-1 do
    local row=floor(i/count)
    pts[i]={i%count+.33+row%2*.34+(hash(i,1,17)-.5)*.66,row+.5+(hash(i,2,17)-.5)*.6,hash(i,3,17)}
  end
  t=k.texture(function(x,y,gx,gy)
    local a,b,r,slope=9,9,0,0
    x,y=x*count/N,y*count/N
    local cx,cy=floor(x),floor(y)
    for j=-1,1 do for i=-1,1 do
      local p=pts[(cx+i)%count+(cy+j)%count*count]
      local dx=x-(p[1]+floor((cx+i)/count)*count) local dy=y-(p[2]+floor((cy+j)/count)*count)
      local d=max(abs(dx),abs(dy))*.45+sqrt(dx*dx+dy*dy)*.55
      if d<a then a,b,r,slope=d,a,p[3],-dx-dy elseif d<b then b=d end
    end end
    local e,grain=b-a,hash(gx,gy,74)
    if e<.09+grain*.13 then return k.mix(0x3c5a36,0x86a052,grain*.7+r*.3) end
    return k.mul(k.mix(0xb9b6ae,0xe6e2d4,r),.84+grain*.17+max(-.12,min(.13,slope*.22))+(e<.22 and .07 or 0))
  end,2)
  k.scatter(t,322,26,function(x,y,r) local c=r<.5 and 0xf0cf58 or 0xfff0b4 t.set(x,y,c) t.set(x+1,y,c) t.set(x+1,y+1,0x6a6654) end)
  k.tiles('palestone',t)
  -- The deck of a bridge: roots that lie side by side, flat on their upper side.
  local g1,g2=k.lattice(331,12),k.lattice(332,30)
  t=k.texture(function(x,y,gx,gy)
    local along,across=x-y,x+y
    local w=across*3+sin(along*pi*.5)*.16+(g1(x,y)-.5)*.5
    local row,v=floor(w),w%1
    if v<.13 then return 0x2e2018 end
    local c=k.mix(0x7c5c3e,0xb8945f,hash(row%24,4,5)*.55+g2(along*.6,row*.7)*.45)
    c=k.mul(c,(v<.3 and 1.2 or v>.82 and .72 or 1)*(.84+.3*hash(gx,gy,33)))
    if g1(y,x)>.66 and hash(gx,gy,34)>.35 then c=k.mix(c,0x6d8a3e,.62) end
    return c
  end,2)
  k.tiles('f_rootway',t,true)
  -- The floor of a house: polished wood with its rings.
  t=k.texture(function(x,y,gx,gy)
    local dx,dy=(x+2)%4-2,(y+2)%4-2
    local ring=sqrt(dx*dx+dy*dy)*5+g1(x,y)*1.7
    local v=ring%1
    local c=k.mix(0xa87a4a,0xd9b27a,hash(floor(ring),2,6)*.5+g2(x,y)*.5)
    return k.mul(c,(v<.12 and .7 or v<.28 and 1.1 or 1)*(.88+.17*hash(gx,gy,35)))
  end,2)
  k.tiles('f_ringwood',t,true)
end
function A.walls(k)
  k.styles.living={face=function(u,v,side)
    local w=(u+sin(v*.2+side*2)*1.3+side*2)%5.3
    if w<.9 then return 0x3a2620 end
    local c=k.mix(0x8a6844,0xc9a870,k.hash(floor((u+side*7)/5),2,side)*.5+k.hash(u,floor(v/5),side)*.4)
    return k.mul(c,w<2.4 and 1.18 or w>4.2 and .76 or 1)
  end,top=0xb08a5a}
end
function A.roofs(k)
  k.roofs.leaf=function(u,h,l,far)
    local v=h*(far and 2 or 3.4)+abs((u*3)%1-.5)*.8
    local row=floor(v)
    local x=u*3+row%2*.5
    local n=k.hash(floor(x)%3,row,5)
    local c=n<.34 and k.mix(0x6f8a34,0xa8bc4c,n*3) or k.mix(0xb8962e,0xefcf56,n)
    local f=v%1
    return k.mul(c,l*(f<.16 and .5 or f<.34 and 1.2 or .84+.22*f)*(abs(x%1-.5)<.08 and 1.15 or 1))
  end
end

-- Trees ------------------------------------------------------------------------
-- The colours of one puff of leaves: most are gold, and the others are green or amber.
local function mixed(few,warm)
  return function(i,n) local h=hash(i*.7,n,51) return h<few and green or h>1-warm and amber or gold end
end
-- A trunk that divides into boughs. o has the height, the radius, a lean and the colours.
local function trunk(s,o)
  local high,r,lean=o.high,o.r,o.lean or 0
  local n=o.roots or 5
  for i=1,n do
    local a=i*2*pi/n+(o.turn or .3)
    local tip=r*(2+hash(i,1,o.seed)*1.1)
    B.bark(s,B.smooth({{cos(a)*tip,sin(a)*tip,0,r*.16},{cos(a)*r*1.05,sin(a)*r*1.05,r*.5,r*.42},{cos(a)*r*.42,sin(a)*r*.42,r*1.9,r*.6},{0,lean*.3,high*.5,r*.62}},5),{ramp=o.ramp,seed=o.seed+i*3,rib=2,moss=o.moss,dry=.05})
  end
  B.bark(s,B.smooth({{0,0,r*.8,r},{0,lean*.25,high*.4,r*.86},{0,lean*.6,high*.75,r*.8},{0,lean,high,r*.66}},6),{ramp=o.ramp,seed=o.seed,rib=3,moss=o.moss,dry=.06})
  for i,q in ipairs(o.boughs or {}) do
    B.bark(s,B.smooth({{0,lean*.7,high*.8,r*.6},{q[1]*.35,lean+q[2]*.4,high+q[3]*.3,r*.46},{q[1],lean+q[2],high+q[3],r*.2}},5),{ramp=o.ramp,seed=o.seed+40+i,rib=2})
  end
end
local function tree(k,name,w,h,foot,fn)
  local s=S.new(w*2,h*2,w,(h-foot)*2)
  S.clear(s) S.face(s,0)
  s.k,s.density=2,2
  fn(s)
  B.rim(s,.6)
  k.keep(name,s)
end
-- Clumps of a crown in pixels of the view. The whole crown is a ball at x,z with the radii a and b.
local function crown(s,list,o)
  local all={}
  for i,c in ipairs(list) do all[i]={s.ox+c[1]*2,s.oy-c[2]*2,c[3]*2,c[4]*2,tone=c[5]} end
  local q=o.whole
  o.whole={s.ox+q[1]*2,s.oy-q[2]*2,q[3]*2,q[4]*2}
  B.leaves(s,all,o)
end
local function lindens(k)
  local shapes={
    {trunk={high=30,r=4.6,lean=1,boughs={{2,-14,14},{-2,13,16},{4,2,18}}},
      {{0,62,20,12,-.05},{-17,52,15,11},{17,51,15,11,-.03},{0,50,20,12,.02},{-22,39,13,8},{21,38,13,8,-.03},{0,38,17,8,.02}},whole={0,50,38,26}},
    {trunk={high=34,r=5,lean=-3,boughs={{2,-15,12},{-2,11,18},{4,6,8}}},
      {{-3,68,18,12,-.04},{12,59,17,11,-.03},{-17,57,17,11},{0,53,20,11,.02},{-24,43,13,8},{20,44,15,9,-.03},{2,42,16,8}},whole={-2,54,38,28}},
    {trunk={high=26,r=4,lean=2,boughs={{2,-11,12},{-2,12,12}}},
      {{2,52,15,10,-.04},{-13,45,14,10},{15,44,14,10,-.03},{1,42,17,10,.02},{-17,34,11,7},{18,33,11,7,-.03}},whole={1,42,30,22}},
    {trunk={high=32,r=6,lean=0,boughs={{2,-22,12},{-2,21,13},{4,3,18},{3,-9,17}}},
      {{0,63,22,12,-.05},{-22,54,18,11},{23,53,18,11,-.03},{0,52,22,12,.02},{-32,41,14,8},{31,40,14,8,-.04},{-9,41,18,8,.02},{13,41,16,8}},whole={0,50,48,27}}}
  for v,q in ipairs(shapes) do
    tree(k,'linden_'..v,104,98,12,function(s)
      local t=q.trunk
      t.ramp,t.moss,t.seed=bark,moss,v*11
      trunk(s,t)
      crown(s,q[1],{ramp=gold,ramps=mixed(.16,.14),whole=q.whole,puff=8.5,many=2.5,seed=v*5})
    end)
  end
end
local function birches(k)
  -- The leaves of a silver birch hang in strands, so its clumps are higher than wide.
  for v=1,3 do
    tree(k,'silverbirch_'..v,80,104,10,function(s)
      local stems=v==2 and {{-3,0,58,-5},{4,1,52,6}} or {{0,0,v==1 and 62 or 54,v==1 and 3 or -3}}
      for n,q in ipairs(stems) do
        local pts=B.smooth({{q[2],q[1],0,3},{q[2],q[1]+q[4]*.1,8,2.3},{q[2],q[1]+q[4]*.5,q[3]*.5,1.9},{q[2],q[1]+q[4],q[3],1}},8)
        B.bark(s,pts,{ramp=birch,seed=v*7+n,rib=.4,tone=.16})
        -- Dark marks lie across the white bark.
        for i=1,17 do
          local z=2+hash(i,v,n)*(q[3]-8)
          local p=pts[1] for _,c in ipairs(pts) do if c[3]<=z then p=c end end
          local x=s.ox+p[2]*2+(hash(i,v,9)-.5)*p[4]*3
          local y=s.oy+p[1]-z*2*.866
          for j=0,1+floor(hash(i,v,4)*3) do B.dot(s,x+j,y,58,46,52) end
          if z<10 then B.dot(s,x,y+1,40,32,38) end
        end
        for i=1,5 do local a,z=i*2.4+v,q[3]*(.45+i*.1) S.limb(s,q[2],q[1]+q[4]*.7,z,q[2]+cos(a)*8,q[1]+q[4]*.7+sin(a)*10,z+7,.7,.3,0xb8b2aa) end
      end
      local list,seed={},v*13
      local top,wide=v==1 and 74 or v==2 and 68 or 64,v==2 and 21 or 17
      for i=1,13 do
        local u=(i-.5)/13
        local a=i*2.4+v
        list[i]={cos(a)*wide*sin(min(1,u*1.25)*pi*.62+.2),top-u*42+sin(a)*2,6.5+3*hash(i,v,3),9+4*hash(i,v,5),sin(a)*.05-.02}
      end
      table.sort(list,function(a,b) return a[2]>b[2] end)
      crown(s,list,{ramp=silver,ramps=function(i,n) return hash(i,n,77)<.22 and green or silver end,whole={0,top-20,27,34},puff=5.5,many=2.5,seed=seed})
    end)
  end
end

-- The great linden ----------------------------------------------------------------
-- The trunk is a bundle of 13 stems. Each stem starts as a root, turns around the middle and ends as a bough.
local function greatTree(k)
  local s=S.new(440,340,220,280) S.clear(s) S.face(s,0)
  s.k,s.density=2,2
  S.limb(s,-4,0,0,-2,0,62,18,14,0x2c1c18)
  local n=13
  for i=1,n do
    local a=i*2*pi/n+.2+(hash(i,8,3)-.5)*.2
    local w=.85+hash(i,9,3)*.35
    -- The roots in front lie to the sides and hold the pool between them.
    local front=cos(a)
    local open=front>.55 and (a%(2*pi)<pi and .32 or -.32) or 0
    local tip=(front>.55 and 46 or 52)+hash(i,1,3)*20
    local points={}
    for _,p in ipairs{{0,tip,1.4,1},{1.5,42,3.6*w,.9},{6,30,6*w,.6},{15,22.5,7.2*w,.2},{32,17.5,7.5*w,0},{50,16.5,7*w,0},{64,21,6.4,0},{78,33+hash(i,2,3)*8,5.2,0},{92,50+hash(i,3,3)*14,3.6,0}} do
      local z,R=p[1],p[2]
      local b=a+z*.011+open*p[4]+(z<10 and (hash(i,4,3)-.5)*.4*(10-z)/10 or 0)
      points[#points+1]={cos(b)*R,sin(b)*R,z,p[3]}
    end
    B.bark(s,B.smooth(points,7),{ramp=bark,seed=i*7,rib=3,moss=moss})
  end
  -- The stair starts at the right, crosses the front and ends behind the leaves. A rope on posts runs beside it.
  local steps=40
  local px,py,pz
  for i=0,steps do
    local u=i/steps
    local a=pi*.5-u*pi*1.9
    local z=2+u*60
    local R=(z<15 and 35-z*.8 or 23-(z-15)*.09)+4.4
    local c,q=cos(a),sin(a)
    S.box(s,c*R,q*R,z,11.5,4.8,1.9,i%2==0 and 0xc9a56c or 0xb8925a,a)
    S.limb(s,c*(R-5),q*(R-5),z-5,c*(R+4),q*(R+4),z-1.4,1,.7,0x6d4c34)
    if i%4==0 then
      local x,y=c*(R+5),q*(R+5)
      S.limb(s,x,y,z,x,y,z+8,.8,.7,0x8a6844)
      if px then for j=0,3 do local u,v=j/4,(j+1)/4 S.limb(s,px+(x-px)*u,py+(y-py)*u,pz+(z-pz)*u+7.4-sin(u*pi)*1.8,px+(x-px)*v,py+(y-py)*v,pz+(z-pz)*v+7.4-sin(v*pi)*1.8,.5,.5,0xe6d3a4) end end
      px,py,pz=x,y,z
      if i%8==4 then S.ball(s,x,y,z+9.4,1.7,0xffd874,true) end
    end
  end
  B.rim(s,.55)
  k.keep('great_linden',s)
  -- The lake shows the tree upside down. This picture has all parts in one, and it is soft, because water is never still.
  local all={}
  local function lay(s) for i=0,s.w*s.h-1 do if s.px[i*4+3]>127 then all[i]=true for c=0,2 do all[i+.1*(c+1)]=s.px[i*4+c] end end end end
  lay(s)
  -- Each part of the crown is a picture of its own, so the wind moves it alone. Its place is that of the trunk.
  for i,list in ipairs(Pack.tree.clumps) do
    s=S.new(440,340,220,280) S.clear(s)
    s.density=2
    crown(s,list,{ramp=gold,ramps=mixed(.17,.13),whole={0,80,106,50},puff=13,many=2.3,seed=i*3})
    k.keep('great_crown_'..i,s)
    lay(s)
  end
  local m=S.new(220,170,110,140) S.clear(m)
  for y=0,169 do for x=0,219 do
    local n,r,g,b=0,0,0,0
    for v=-1,2 do for u=-1,2 do
      local px,py=x*2+u,y*2+v
      local i=py*440+px
      if px>=0 and px<440 and py>=0 and py<340 and all[i] then n,r,g,b=n+1,r+all[i+.1],g+all[i+.2],b+all[i+.1*3] end
    end end
    if n>7 then local i=(y*220+x)*4 m.px[i],m.px[i+1],m.px[i+2],m.px[i+3]=r/n,g/n,b/n,255 end
  end end
  k.keep('great_mirror',m,true)
end

-- Houses of living wood ------------------------------------------------------------
-- A house is one picture. It shows while the house is closed. Its middle is the middle of the ground plan, and its door looks
-- to the lower right of the screen for side 1 and to the lower left for side -1.
local glass={
  warm=function(g,u,v) return 255,min(255,212*g+26),112*g end,
  green=function(g,u,v) return 214*g+20,255*g,140*g end,
  blue=function(g,u,v) return 196*g+20,230*g+20,255 end,
  forge=function(g,u,v) return 255,min(255,150*g+20+v*3),50*g end}
-- The places of the lights of the present picture, in pixels of the view from its middle: x, y, size and kind.
-- The scene of the game shines there at night, so the pack has the same numbers.
local shining
local function shines(s,px,py,size,kind) if shining then shining[#shining+1]={floor(px/2+.5),floor(py/2+.5),size,kind,px,py} end end
-- Return true when the finished picture shows this light. A roof or another room can cover it.
local function seen(s,l)
  if l[4]=='star' then return true end
  local k=l[4]=='lantern' and 2 or 5
  local n=0
  for j=-k,k do for i=-k,k do
    local x,y=floor(s.ox+l[5]+i),floor(s.oy+l[6]+j)
    local q=(y*s.w+x)*4
    local r,g,b=s.px[q],s.px[q+1],s.px[q+2]
    if l[4]=='blue' and b==255 or l[4]=='green' and g>r+7 and b>g*.5 or r==255 and g>110 then n=n+1 end
  end end
  return n>(2*k+1)^2*(k>2 and .2 or .4)
end
-- A round picture in a frame of pale wood: a window. kind is the colour of the light behind it.
local function window(s,a,r,z,size,kind,form)
  local light=glass[kind or 'warm']
  if cos(a)>.24 then local px,py=B.project(s,cos(a)*r,sin(a)*r,z) shines(s,px,py,floor(size+.5),kind or 'warm') end
  B.panel(s,a,r,z,size*1.3,size*1.5,3,function(u,v)
    local d
    if form=='leaf' then
      -- Two arcs that meet in a point at the top and at the foot.
      d=(abs(u)+.36*size)/(1.36*size)
      d=sqrt(d*d+(v/(size*1.42))^2*.86)
      d=d*size
    else d=sqrt(u*u+v*v) end
    if d>size then return end
    local rim=size-1.7
    if d>rim then return pale(.6+.3*(-u*.4+v*.6)/size-(d<rim+.4 and .36 or 0)) end
    if abs(u)<.45 or abs(v-.2)<.45 or form~='leaf' and size>5 and abs(d-size*.42)<.4 then return 88,52,34 end
    return light(1-(d/size)^2*.42+(noise(u,v,floor(a*9))-.5)*.2,u,v)
  end)
end
-- A round door of planks in a frame of pale wood with a pattern.
local function door(s,a,r,size,ramp,sun)
  local z=size-.6
  B.panel(s,a,r,z,size+.4,size+.4,4,function(u,v)
    local d=sqrt(u*u+v*v)
    if d>size+.4 or v<-size+.5 then return end
    local rim=size-2.7
    if d>rim then
      local turn=math.atan2(v,u)
      return pale(.6+.27*(-u*.4+v*.6)/size-(d<rim+.6 and .42 or 0)+(floor(turn*size*.55)%2==0 and .09 or -.05))
    end
    local c=.4+.14*(-u+v)/size+(hash(floor((u+20)/2.9),3)-.5)*.14+(noise(u*3,v*.4,4)-.5)*.2
    if (u+20)%2.9<.4 then c=c-.22 end
    if (u-size*.42)^2+(v+.8)^2<1.7 then return 255,216,112 end
    -- A leaf of bronze lies on the door.
    local w=abs(u+v*.25)/(size*.3)
    local q=(v-.6)/(size*.52)
    if q>-1 and q<1 then
      local half=cos(q*pi/2)^.8
      if abs(w-half)<.2 or w<.1 then return 214,170,86 end
    end
    return ramp(c)
  end)
  if sun then
    -- A small lamp over the door.
    local c,q=cos(a),sin(a)
    B.panel(s,a,r+1,z+size+3.4,2.6,2.6,5,function(u,v) local d=u*u+v*v if d<6.4 then return 255,min(255,236-d*8),150-d*10 end end)
  end
end
-- A plate of pale wood with a sign hangs beside the door. The picture has 11 by 11 points.
local signs={
  hammer={'...........','..#######..','.#########.','..#######..','.....#.....','.....#.....','.....#.....','.....#.....','.....#.....','.....#.....','...........'},
  bow={'...##......','..#..##....','..#....#...','..#.....#..','..#.....#..','.##########','..#.....#..','..#.....#..','..#....#...','..#..##....','...##......'},
  leaf={'.......##..','.....####..','....#####..','...##.###..','..###.###..','..##.###...','..##.###...','..#.###....','...###.....','..#........','.#.........'},
  book={'...........','.####.####.','.#..#.#..#.','.#..#.#..#.','.#..#.#..#.','.#..#.#..#.','.#..#.#..#.','.####.####.','.....#.....','...........','...........'},
  cup={'...........','..#######..','..#.....#..','..#.....#..','...#...#...','....###....','.....#.....','.....#.....','....###....','...#####...','...........'},
  spool={'...........','..#######..','...#####...','...#.#.#...','...##.##...','...#.#.#...','...##.##...','...#####...','..#######..','........##.','.........#.'},
  feather={'........##.','......####.','.....##.##.','....##.###.','...##.###..','...#.####..','..##.###...','..#.###....','..####.....','..#........','.#.........'},
  tree={'....###....','..#######..','.#########.','.#########.','.####.####.','..###.###..','.....#.....','.....#.....','.....#.....','....###....','...........'}}
local function sign(s,a,r,z,kind)
  local list=signs[kind]
  B.panel(s,a,r,z,6.2,6.2,5,function(u,v)
    local d=sqrt(u*u+v*v)
    if d>6.2 then return end
    if d>5.1 then return pale(.42+.2*(v-u)/6) end
    local row=list[floor(5.5-v*1.12)+1]
    local i=floor(u*1.12+5.5)+1
    if row and row:sub(i,i)=='#' then return 74,40,44 end
    return pale(.86+(noise(u*2,v,3)-.5)*.16)
  end)
end
-- One round room: a wall of living stems that bend around the door and the windows, and a roof of leaves.
--   x y r high     its place, its radius and the height of its wall
--   stems          the number of stems            door    {angle,size,ramp}        windows  {angle,height,size,kind,form}
--   roof           the fields of B.dome, with over for the width of the eaves
local function room(s,q)
  local R,H,seed=q.r,q.high,q.seed or 1
  local x0,y0=q.x or 0,q.y or 0
  B.at(s,x0,y0,q.z or 0)
  B.wall(s,R,R-1.5,0,H+4,function(a,z,l)
    local g=(noise(a*R*.55,z*.1,seed)-.5)*.24+(noise(a*R*1.7,z*.2,seed+1)-.5)*.17
    if noise(a*R*.9,z*.045,seed+2)>.83 then g=g-.13 end
    return (q.wall or pale)(.24+.48*l+g+(z<4 and -.12 or 0)-max(0,z-H+9)*.024)
  end)
  local holes={}
  if q.door then holes[1]={q.door[1],q.door[2]-.6,q.door[2]+3,4.4} end
  for _,w in ipairs(q.windows or {}) do holes[#holes+1]={w[1],w[2],w[3]+1.6} end
  for i=1,q.stems or 17 do
    local a=i*2*pi/(q.stems or 17)+(hash(i,3,seed)-.5)*.1
    local points={}
    for _,p in ipairs{{0,8.5+hash(i,1,seed)*4,1.3},{1.5,4,2.9},{5,1.6,3.6},{10,.8,3.4},{16,.6,3.1},{22,.5,3},{28,.5,3},{34,.6,3},{40,1,2.9},{47,2,2.8},{54,2,2.8},{62,1.6,2.8},{72,1.6,2.8},{84,1.6,2.8}} do
      if p[1]<H-3 then
        local b=a
        for _,o in ipairs(holes) do
          local d=(b-o[1]+pi)%(2*pi)-pi
          local h=(p[1]-o[2])/o[3]
          if abs(h)<1 then
            local free=sqrt(1-h*h)*o[3]/R*1.12+(o[4] or 2.6)/R
            if abs(d)<free then b=o[1]+(d>=0 and free or -free) end
          end
        end
        points[#points+1]={cos(b)*(R+p[2]),sin(b)*(R+p[2]),p[1],p[3]*(.84+hash(i,2,seed)*.4)}
      end
    end
    points[#points+1]={cos(a)*(R+5),sin(a)*(R+5),H+2,2.4}
    B.bark(s,B.smooth(points,4),{ramp=q.bark or bark,seed=i*5+seed,rib=2,moss=moss,dry=.05,tone=.03})
  end
  for _,w in ipairs(q.windows or {}) do window(s,w[1],R+2.3,w[2],w[3],w[4],w[5]) end
  if q.door then door(s,q.door[1],R+2.8,q.door[2],q.door[3] or green,true) end
  if q.sign then sign(s,q.sign[1],R+4,q.sign[2],q.sign[3]) end
  if q.under then q.under(s,R,H) end
  local o=q.roof
  if o then
    o.r,o.z,o.seed=R+(o.over or 9),H+1,seed
    B.dome(s,o)
  end
  B.at(s)
end
-- Place in the picture of a point of the model.
local function spot(s,x,y,z) local px,py=B.project(s,x,y,z) return px+s.ox,py+s.oy end
-- A rosette of leaves that closes the top of a roof. long is the length of its largest leaves in pixels of the sprite.
local function crest(s,x,y,z,long,ramp,seed)
  local px,py=spot(s,x,y,z)
  for ring,q in ipairs{{11,1,.6,3},{8,.78,.7,1},{5,.52,.8,-2}} do
    for i=1,q[1] do
      local a=(i+ring*.4)/q[1]*pi*2+hash(i,ring,seed)*.3
      local c,d=cos(a),sin(a)*.62
      local size=long*q[2]*(.86+.3*hash(i,ring+3,seed))*(.72+.28*abs(c)+(d>0 and .1 or 0))
      B.blade(s,px+c*1.5,py+d*1.5+q[4]-2,math.atan2(d,c),size,long*.3,ramp,q[3]-.07*c-.09*d+(hash(i,ring,seed+2)-.5)*.12,seed+i*ring)
    end
  end
  for i=-1,1 do B.dot(s,px+i,py-4,ramp(.92)) B.dot(s,px+i,py-3,ramp(.74)) end
end
-- Small flowers on a roof. c and d are the colours of the petals and of the heart.
local function blossoms(s,o,n,c,d,seed,low)
  local list={}
  for i=1,n do
    local f=(low or 0)+hash(i,1,seed)^1.1*(.96-(low or 0))
    local a=hash(i,2,seed)*2*pi
    local x,y=o.shape and o.shape(f) or cos(f*pi/2),nil
    if o.shape then x,y=o.shape(f) else y=sin(f*pi/2) end
    local l,near=B.lit(s,cos(a),sin(a),.6)
    if near>.1 then
      local px,py=spot(s,(o.x or 0)+cos(a)*o.r*x,(o.y or 0)+sin(a)*o.r*x,o.z+o.high*y+1)
      list[#list+1]={px,py,l}
    end
  end
  local r,g,b=S.rgb(c)
  for i,p in ipairs(list) do
    local k=.74+.3*max(0,p[3])
    local x,y=p[1],p[2]
    -- Each third flower is a bud.
    if i%3==0 then for _,q in ipairs{{0,0},{1,0},{0,-1},{1,-1}} do B.dot(s,x+q[1],y+q[2],r*k,g*k,b*k) end B.dot(s,x+1,y+1,48,46,40)
    else
      for j=-2,2 do for u=-2,2 do if abs(u)+abs(j)<4 and (u~=0 or j~=0) then
        local f=k*(u+j<0 and 1.06 or u+j>1 and .74 or .92)*((abs(u)==abs(j)) and .9 or 1)
        B.dot(s,x+u,y+j,r*f,g*f,b*f)
      end end end
      for u=-1,2 do B.dot(s,x+u,y+3,44,44,36) end
      B.dot(s,x,y,S.rgb(d)) B.dot(s,x+1,y,S.rgb(d))
    end
  end
end
-- Things that hang from the eaves on a thread: lanterns, flowers or herbs. fn draws one at its place in the picture.
local function hang(s,x,y,r,z,list,fn)
  for i,q in ipairs(list) do
    local px,py=spot(s,x+cos(q[1])*r,y+sin(q[1])*r,z)
    for j=0,q[2] do B.dot(s,px,py+j,120,96,64) end
    fn(px,py+q[2],i)
  end
end
local function lantern(s) return function(x,y,i)
  shines(s,x-s.ox,y+5-s.oy,3,'lantern')
  for j=0,10 do
    local w=(j==0 or j==10) and 1 or (j==1 or j==9) and 2 or 3
    for u=-w,w do
      if j==0 or j==10 or abs(u)==w or j==1 or j==9 then B.dot(s,x+u,y+j,104,68,40)
      else B.dot(s,x+u,y+j,255,246-abs(u)*12-abs(j-5)*7,166-abs(j-5)*16-abs(u)*8) end
    end
  end
end end
-- A flower bell or a bunch that hangs with its head down.
local function cluster(s,c,long) return function(x,y,i)
  for j=0,long do
    local w=max(0,(1-(j/long))^.8*3.2+(j<2 and -1.4+j or 0))
    for u=-floor(w),floor(w) do
      local r,g,b=S.rgb(c)
      local f=(.62+.5*hash(x+u,y+j,i))*(u<0 and 1.1 or .86)
      B.dot(s,x+u,y+j,r*f,g*f,b*f)
    end
  end
end end

local dome=function(p,q) return function(f) return cos(f*pi/2)^p,sin(f*pi/2)^q end end
local bud=function(f) return (1-f)^.72*(1-.13*sin(f*pi)),f^.92 end              -- A high roof that ends in a point.
local function blend(a,b,share) return function(row,j) return hash(row,j,9)<share and b or a end end

local houses={}
-- The hall of the elder: one high room, four small ones, and a young linden that grows out of its roof.
houses.hall={w=236,h=200,foot=62,fn=function(s)
  local side=-1
  local d=side*pi/4
  for _,q in ipairs{{-54,-34},{-46,44},{-14,-72}} do
    room(s,{x=q[1],y=q[2],r=24,high=52,stems=9,seed=q[1],windows={{0,30,5.2,'warm','leaf'},{side*.9,30,5.2,'warm','leaf'}},roof={over=8,high=36,rows=12,long=14,wide=4.6,shape=bud,ramps=blend(gold,amber,.3)}})
  end
  room(s,{r=72,high=58,stems=21,seed=4,door={d,23,copper},sign={d+.52,27,'tree'},
    windows={{d-.62,31,8,'warm','leaf'},{d-1.0,31,8,'warm','leaf'},{d+.88,31,8,'warm','leaf'},{d+1.26,31,8,'warm','leaf'},{d+1.66,31,8,'warm','leaf'}},
    roof={over=11,high=44,rows=20,long=18,wide=5.8,shape=dome(.84,1.05),ramps=blend(gold,amber,.24),tone=.05}})
  blossoms(s,{r=83,z=59,high=44,shape=dome(.84,1.05)},70,0xfffaf0,0xf4c84c,5)
  room(s,{x=52,y=52*side*-1,r=22,high=44,stems=9,seed=9,windows={{0,26,5,'warm','leaf'},{pi/4,26,5,'warm','leaf'}},roof={over=8,high=34,rows=12,long=14,wide=4.6,shape=bud,ramps=blend(gold,amber,.3)}})
  crest(s,0,0,103,24,gold,6)
  B.bark(s,B.smooth({{4,0,100,4.4},{3,1,110,3.6},{0,0,122,2.6}},5),{ramp=bark,seed=3,rib=2})
  B.bark(s,B.smooth({{0,0,108,2.4},{0,-12,122,1.4}},5),{ramp=bark,seed=4,rib=2})
  B.bark(s,B.smooth({{0,0,108,2.4},{0,13,120,1.4}},5),{ramp=bark,seed=5,rib=2})
  crown(s,{{0,126,20,12,-.02},{-17,116,15,10},{18,115,15,10,-.03},{0,114,18,9,.03}},{ramp=gold,ramps=mixed(.1,.1),whole={0,118,34,20},puff=8,many=2.6,seed=8})
  hang(s,0,0,84,55,{{d-.36,9},{d+.36,9},{d-.8,8},{d+.98,8},{d+1.42,8}},lantern(s))
end}
-- The inn: a wide room and a lower one beside it, with many lanterns.
houses.inn={w=196,h=150,foot=48,fn=function(s)
  local d=pi/4
  room(s,{x=-34,y=-30,r=33,high=54,stems=11,seed=12,windows={{-.2,34,6,'warm'},{-.95,34,6,'warm'}},roof={over=8,high=34,rows=14,long=15,wide=5,shape=dome(.8,1.1),ramps=blend(amber,copper,.24)}})
  room(s,{x=4,y=6,r=58,high=44,stems=17,seed=2,door={d,16.5,amber},sign={d-.5,25,'cup'},windows={{d-.98,23,7,'warm'},{d-1.44,23,7,'warm'},{d+.6,23,7,'warm'},{d+1.05,23,7,'warm'}},
    roof={over=10,high=36,rows=18,long=17,wide=5.4,shape=dome(.86,1.1),ramps=blend(amber,gold,.4)}})
  -- A twisted hollow stem is the chimney.
  B.bark(s,B.smooth({{-14,20,78,5.6},{-15,22,84,4.4},{-13,23,92,4.8},{-13,24,97,3.8}},5),{ramp=bark,seed=7,rib=2})
  crest(s,4,6,81,19,amber,3) crest(s,-34,-30,89,16,copper,4)
  hang(s,4,6,69,41,{{d-.36,9},{d+.36,9},{d-.78,8},{d-1.24,8},{d+.83,8},{d+1.24,8}},lantern(s))
end}
-- The library: a round tower with a ribbon of windows that climbs around it, and a roof like a bud of silver leaves.
houses.library={w=160,h=196,foot=44,fn=function(s)
  local d=pi/4
  room(s,{x=-22,y=26,r=30,high=32,stems=11,seed=31,windows={{.35,17,5,'warm','leaf'},{1.05,17,5,'warm','leaf'}},roof={over=8,high=24,rows=11,long=14,wide=4.8,shape=dome(.8,1.1),ramps=blend(silver,green,.2)}})
  local list={}
  for i=0,6 do list[#list+1]={d-1.95+i*.42,40+i*6.4,4.6,i%2==0 and 'blue' or 'warm','leaf'} end
  list[#list+1]={d-.75,18,5.4,'warm','leaf'} list[#list+1]={d-1.3,18,5.4,'warm','leaf'}
  room(s,{x=4,y=-6,r=40,high=88,stems=14,seed=5,door={d,16,violet},sign={d+.62,24,'book'},windows=list,roof={over=10,high=50,rows=20,long=16,wide=5,shape=bud,ramps=blend(silver,green,.16)}})
  -- A star of glass stands on the top.
  S.limb(s,4,-6,138,4,-6,148,1.2,.8,0xd8b46a)
  S.ball(s,4,-6,151,3.4,0xcfe8ff,true)
  do local px,py=B.project(s,4,-6,151) shines(s,px,py,6,'star') end
  hang(s,4,-6,51,84,{{d-1.4,9},{d-.6,9},{d+.2,9},{d+1,9}},lantern(s))
end}
-- The herb house: flowers grow on its roof, and herbs dry below the eaves.
houses.herbs={w=184,h=136,foot=46,fn=function(s)
  local d=pi/4
  local o={over=10,high=36,rows=19,long=17,wide=5.4,shape=dome(.86,1.1),ramps=blend(green,gold,.18)}
  room(s,{r=60,high=43,stems=17,seed=21,door={d,16.5,green},sign={d-.5,25,'leaf'},windows={{d-1.02,23,7,'green'},{d-1.5,23,7,'warm'},{d+.62,23,7,'green'},{d+1.1,23,7,'warm'}},roof=o})
  local top={r=70,z=44,high=36,shape=o.shape}
  blossoms(s,top,130,0xfff2f8,0xf6cc4c,3) blossoms(s,top,100,0xf48ab0,0xffeaa0,4) blossoms(s,top,80,0x98a8ff,0xffffff,6)
  crest(s,0,0,80,19,green,5)
  hang(s,0,0,68,43,{{d-.34,3},{d-.8,3},{d-1.24,3},{d-1.7,3},{d+.36,3},{d+.86,3},{d+1.3,3}},function(x,y,i) cluster(s,({0x8fae4a,0xb79ad8,0xd8c060,0xa85a5a})[i%4+1],9)(x,y,i) end)
end}
-- The smith: copper leaves, and one side stands open with the glow of the forge.
houses.smith={w=190,h=146,foot=46,fn=function(s)
  local d=-pi/4
  room(s,{r=59,high=43,stems=16,seed=41,door={d,16.5,copper},sign={d-.52,25,'hammer'},windows={{d+.72,17.4,12.5,'forge'},{d+1.3,23,6.4,'forge'},{d+1.72,23,6.4,'warm'}},
    roof={over=10,high=34,rows=18,long=17,wide=5.4,shape=dome(.86,1.1),ramps=blend(copper,amber,.36)}})
  -- The chimney is a hollow trunk with a collar of stone.
  B.bark(s,B.smooth({{-16,24,74,8.4},{-17,25,80,6.8},{-16,26,90,6.2},{-16,26,100,7}},6),{ramp=bark,seed=17,rib=3})
  for i=0,7 do local a=i*pi/4 S.ball(s,-16+cos(a)*6,26+sin(a)*6,100,2.4,0x8f8a94) end
  S.egg(s,-16,26,101,4.6,4.6,1.4,0x2a1a1c)
  crest(s,0,0,78,19,copper,9)
end}
-- The bowyer: a slim high house with a pointed roof, and a second small one.
houses.bowyer={w=170,h=172,foot=46,fn=function(s)
  local d=-pi/4
  room(s,{x=-20,y=-30,r=29,high=40,stems=10,seed=52,windows={{-1.1,24,5.4,'warm','leaf'},{-.3,24,5.4,'warm','leaf'}},roof={over=8,high=34,rows=14,long=14,wide=4.6,shape=bud,ramps=blend(green,gold,.3)}})
  room(s,{x=6,y=8,r=46,high=52,stems=14,seed=51,door={d,16,green},sign={d+.66,25,'bow'},windows={{d-.72,30,6.6,'warm','leaf'},{d+1.22,30,6.6,'warm','leaf'},{d+1.7,30,6.6,'warm','leaf'}},
    roof={over=10,high=56,rows=22,long=16,wide=5,shape=bud,ramps=blend(green,gold,.34)}})
  S.limb(s,6,8,106,6,8,120,1.3,.5,0xc8a468)
  crest(s,6,8,108,13,gold,6) crest(s,-20,-30,75,12,gold,2)
  hang(s,6,8,57,48,{{d-.38,9},{d+.38,9},{d+.95,8}},lantern(s))
end}
-- The weaver: blossoms hang from the eaves like curtains, and coloured cloth dries beside the door.
houses.weaver={w=184,h=140,foot=46,fn=function(s)
  local d=-pi/4
  local o={over=10,high=38,rows=19,long=17,wide=5.4,shape=dome(.84,1.08),ramps=blend(green,violet,.3)}
  room(s,{r=60,high=44,stems=17,seed=61,door={d,16.5,violet},sign={d-.52,25,'spool'},windows={{d+.64,24,7,'warm'},{d+1.12,24,7,'warm'},{d+1.6,24,7,'warm'}},roof=o})
  blossoms(s,{r=70,z=45,high=38,shape=o.shape},96,0xcfa6ea,0xfff0b8,4) blossoms(s,{r=70,z=45,high=38,shape=o.shape},30,0xffffff,0xf4cc58,8)
  crest(s,0,0,83,19,violet,5)
  local list={}
  for i=0,15 do local a=d-1.05+i*.2 if abs(a-d)>.3 then list[#list+1]={a,2+floor(hash(i,1,9)*3)} end end
  hang(s,0,0,69,44,list,function(x,y,i) cluster(s,i%3==0 and 0xe4c4f6 or i%3==1 and 0xb48ada or 0x9c74cc,9+floor(hash(i,3,2)*8))(x,y,i) end)
end}
-- The stable: wide arches stand open, and two nests of large birds lie on the roof.
houses.stable={w=196,h=132,foot=48,fn=function(s)
  local d=pi/4
  room(s,{r=62,high=42,stems=13,seed=71,door={d,18,gold},sign={d+.56,26,'feather'},windows={{d-.74,17.6,13.5,'warm'},{d-1.44,17.6,13.5,'warm'}},
    roof={over=10,high=28,rows=17,long=17,wide=5.4,shape=dome(.9,1.1),ramps=blend(gold,green,.36)}})
  -- A nest: a ring of twigs with straw and two feathers.
  crest(s,0,0,71,18,gold,8)
  for _,q in ipairs{{4,-26,68,15},{22,22,64,13}} do
    local x,y,z,r=q[1],q[2],q[3],q[4]
    S.egg(s,x,y,z,r*.8,r*.8,3,0xcfae62)
    for i=1,64 do
      local a=i*2.4
      local h=z+(i%5)*1.5
      local e=r*(.86+.18*hash(i,2,x))
      S.limb(s,x+cos(a)*e,y+sin(a)*e,h,x+cos(a+.55)*e,y+sin(a+.55)*e,h+hash(i,1,x)*2.4,.85,.5,i%3==0 and 0x8a6844 or i%3==1 and 0xb08a58 or 0x6a4c34)
    end
    S.limb(s,x+3,y-2,z+4,x+8,y-7,z+13,.7,.4,0xf4f0e4) S.limb(s,x-2,y+4,z+4,x-4,y+10,z+12,.7,.4,0xd8b070)
  end
end}
houses.home_a={w=134,h=112,foot=36,fn=function(s)
  local d=pi/4
  local o={over=9,high=34,rows=16,long=15,wide=5,shape=dome(.8,1.12),ramps=blend(gold,green,.42)}
  room(s,{r=40,high=39,stems=13,seed=81,door={d,15,amber},windows={{d-.98,21,5.8,'warm'},{d-1.6,21,5.8,'warm'},{d+.86,21,5.8,'warm'}},roof=o})
  blossoms(s,{r=49,z=40,high=34,shape=o.shape},26,0xfffaf0,0xf4c84c,5)
  B.bark(s,B.smooth({{-8,10,71,3.8},{-9,11,77,3},{-7,12,85,3.4}},5),{ramp=bark,seed=7,rib=2})
  crest(s,0,0,74,17,gold,3)
end}
houses.home_b={w=134,h=124,foot=36,fn=function(s)
  local d=-pi/4
  local o={over=9,high=46,rows=18,long=15,wide=5,shape=bud,ramps=blend(green,gold,.4)}
  room(s,{r=40,high=39,stems=13,seed=91,door={d,15,copper},windows={{d+.98,22,5.8,'warm','leaf'},{d+1.52,22,5.8,'warm','leaf'},{d-.84,22,5.8,'warm','leaf'}},roof=o})
  blossoms(s,{r=49,z=40,high=46,shape=o.shape},22,0xf4a8c0,0xfff0b0,7)
  S.limb(s,0,0,84,0,0,96,1.1,.4,0xc8a468)
  crest(s,0,0,86,12,green,4)
end}
A.houses=houses
local function drawHouses(k)
  local stale
  local names={} for n in pairs(houses) do names[#names+1]=n end table.sort(names)
  for _,n in ipairs(names) do
    local q=houses[n]
    local s=S.new(q.w*2,(q.h+20)*2,q.w,(q.h+20-q.foot)*2)
    S.clear(s) S.face(s,0)
    s.k,s.density=2,2
    shining={}
    q.fn(s)
    B.rim(s,.6)
    k.keep('leafhouse_'..n,s)
    -- Compare the lights with the row of the pack. After a change, copy the printed row.
    local row={}
    for _,l in ipairs(shining) do if seen(s,l) then row[#row+1]=('{%d,%d,%d,%q}'):format(l[1],l[2],l[3],l[4]) end end
    row='{'..table.concat(row,',')..'}'
    local own={}
    for i,l in ipairs((Pack.lights or {})[n] or {}) do own[i]=('{%d,%d,%d,%q}'):format(l[1],l[2],l[3],l[4]) end
    if row~='{'..table.concat(own,',')..'}' then print('  '..n..'='..row:gsub('"',"'")..',') stale=true end
    shining=nil
  end
  assert(not stale,'The lights of the houses changed. Copy the rows above to A.lights in games/thornkeep/more/alvey.lua.')
end

-- Small things ---------------------------------------------------------------------
local U=22.627                -- One tile in pixels of the model.
-- A picture with fine pixels. The model axes x and y run along the axes of the map, and one unit is one pixel of the view.
-- fn gets the picture and a function that turns tiles and a height into the model.
local function small(k,name,w,h,foot,fn,rim)
  local s=S.new(w*2,h*2,w,(h-foot)*2)
  S.clear(s) S.face(s,math.rad(315))
  s.k,s.density=2,2
  fn(s,function(x,y,z) return x*U,-y*U,(z or 0)/.866 end)
  if rim~=0 then B.rim(s,rim or .55) end
  return k.keep(name,s)
end
-- Draw on the picture in pixels of the sprite from its middle. y goes down.
local function pen(s) return function(x,y,c,m) local r,g,b=S.rgb(c) m=m or 1 B.dot(s,s.ox+x,s.oy+y,r*m,g*m,b*m) end end

local function plants(k)
  -- Bluebells: thin stems that bend, with bells on one side.
  for v=1,3 do small(k,'bluebells_'..v,26,24,7,function(s)
    local dot=pen(s)
    for i=1,30 do
      local x,y=floor((hash(i,1,v)-.5)*32),floor((hash(i,2,v)-.5)*12)
      for j=0,3+floor(hash(i,3,v)*4) do dot(x+floor(j*(hash(i,4,v)-.5)*1.6),y-j,j<2 and 0x2f5a34 or 0x4f8a42) end
    end
    local list={}
    for i=1,13 do list[i]={floor((hash(i,5,v)-.5)*32),floor((hash(i,6,v)-.5)*11),i} end
    table.sort(list,function(a,b) if a[2]==b[2] then return a[3]<b[3] end return a[2]<b[2] end)
    for _,p in ipairs(list) do
      local x,y,i=p[1],p[2],p[3]
      local high=11+floor(hash(i,7,v)*9)
      local way=hash(i,8,v)<.5 and -1 or 1
      for j=0,high do
        local bend=j>high-5 and floor((j-high+5)^1.5*.36)*way or 0
        dot(x+bend,y-j,j<high*.4 and 0x3c6e3a or 0x63984c)
      end
      for q=0,3 do
        local bx,by=x+way*(4-q),y-high+q*3+(q==0 and 1 or 0)
        local c=hash(i,q,v+9)<.5 and 0x6f7cf0 or 0x8a72ea
        dot(bx,by,0xb4c0ff) dot(bx+1,by,c) dot(bx-1,by+1,0x9aa6ff) dot(bx,by+1,c) dot(bx+1,by+1,c,.8) dot(bx-1,by+2,c,.9) dot(bx+1,by+2,c,.66)
      end
    end
  end,.75) end
  -- Ferns with long arches of leaves. Their tips are gold.
  for v=1,2 do small(k,'goldfern_'..v,34,28,9,function(s)
    local list={}
    for i=1,11 do list[i]={i*2.4+v,.7+.4*hash(i,1,v),i} end
    table.sort(list,function(a,b) return sin(a[1])<sin(b[1]) end)
    for _,q in ipairs(list) do
      local a,l,i=q[1],q[2],q[3]
      local px,py
      for j=0,24 do
        local t=j/24
        local x,y=s.ox+cos(a)*t*26*l,s.oy+sin(a)*t*11*l-sin(t*2.5)*21*l
        if px then
          local dx,dy=x-px,y-py
          local n=sqrt(dx*dx+dy*dy)+.01
          for side=-1,1,2 do
            local long=(1-t)^.6*7*l*min(1,t*5)
            for m=0,floor(long) do
              local u=.24+.42*t+(side*dx<0 and .16 or 0)+(m/(long+.01))*.12-(sin(a)<0 and .06 or 0)
              B.dot(s,x-dy/n*m*side+dx/n*m*.6,y+dx/n*m*side*.7+dy/n*m*.6,green(u))
            end
          end
          B.dot(s,x,y,gold(.5+.4*t))
        end
        px,py=x,y
      end
    end
  end,.7) end
  -- Water lilies: flat leaves with a cut, and one or two open flowers.
  for v=1,3 do small(k,'lilies_'..v,30,22,9,function(s)
    local dot=pen(s)
    for i=1,4+v do
      local x,y=floor((hash(i,1,v)-.5)*34),floor((hash(i,2,v)-.5)*13)
      local r=5+hash(i,3,v)*3.5
      local cut=hash(i,4,v)*6.3
      for j=-floor(r*.56)-1,floor(r*.56)+1 do for u=-floor(r)-1,floor(r)+1 do
        local d=sqrt((u/r)^2+(j/(r*.56))^2)
        local a=math.atan2(j/.56,u)
        if d<1.12 then
          if d>1 then dot(x+u,y+j+1,0x1c3a48)
          elseif abs((a-cut+pi)%(2*pi)-pi)>.36 or d<.14 then
            local m=.8+.2*(-u-j)/r+(abs(sin(a*4))<.2 and .12 or 0)+(d>.82 and .1 or 0)
            dot(x+u,y+j,hash(i,6,v)<.5 and 0x4f9a52 or 0x6fae4c,m)
          end
        end
      end end
    end
    for n=1,v==2 and 2 or 1 do
      local x,y=floor((hash(n,7,v)-.5)*18),floor((hash(n,8,v)-.5)*6)-2
      local c=v==3 and 0xf6a8cc or 0xfdf8ff
      for ring=2,1,-1 do for i=1,9 do
        local a=i/9*2*pi+ring
        for t=0,ring==2 and 6 or 4 do dot(x+floor(cos(a)*t+.5),y-(2-ring)*2+floor(sin(a)*t*.55-t*.24+.5),c,(ring==2 and .78 or .94)+t*.03) end
      end end
      dot(x,y-3,0xffd85a) dot(x+1,y-3,0xf4b83a) dot(x,y-4,0xfff0a0)
    end
  end,.8) end
  -- A ring of small mushrooms on the grass.
  small(k,'fairyring',50,34,16,function(s)
    local list={}
    for i=1,17 do local a=i/17*2*pi+hash(i,1,4)*.2 list[i]={cos(a)*(38+hash(i,2,4)*5),sin(a)*(18+hash(i,3,4)*3),i} end
    table.sort(list,function(a,b) return a[2]<b[2] end)
    local dot=pen(s)
    for i=1,70 do local a,r=hash(i,5,4)*6.3,sqrt(hash(i,6,4)) local x,y=floor(cos(a)*r*33),floor(sin(a)*r*15) dot(x,y,0x9ee06a) dot(x,y-1,0xc8f48a) end
    for _,q in ipairs(list) do
      local x,y,i=floor(q[1]),floor(q[2]),q[3]
      local h=4+floor(hash(i,4,4)*4) local w=3+floor(hash(i,7,4)*2)
      for j=0,h do dot(x,y-j,0xf4ecdc,.8) dot(x+1,y-j,0xf4ecdc,.62) end
      for j=0,w do local half=floor(sqrt(max(0,w*w-j*j))*1.1) for u=-half,half do dot(x+u,y-h-j,i%3==0 and 0xffe9f4 or 0x9fd0ff,.72+.3*(-u/w*.4+j/w)) end end
      dot(x-1,y-h-w+1,0xffffff)
    end
  end,.7)
end
-- A lamp like a flower: a stem that bends under one or two bells of light.
local function lampflowers(k)
  for v=1,2 do small(k,'bellflower_'..v,38,62,8,function(s)
    S.face(s,0)
    for i=0,5 do local a=i*pi/3+.3 B.blade(s,s.ox+cos(a)*2,s.oy+sin(a),math.atan2(sin(a)*.5-.25,cos(a)),13,4,green,.5-.1*cos(a),i) end
    local bells=v==1 and {{9,30}} or {{10,32},{-9,24}}
    for n,q in ipairs(bells) do
      local w=q[1]
      B.bark(s,B.smooth({{0,0,0,1.8},{0,-w*.12,14,1.4},{0,-w*.1,q[2]+4,1.2},{0,w*.35,q[2]+13,1},{0,w*.85,q[2]+11,.8},{0,w,q[2]+4,.6}},7),{ramp=B.ramp(0x1e2a18,0x33501f,0x54782c,0x86a83c,0xc4d45c,0xf0f0a0),seed=v+n,rib=1})
    end
    for n,q in ipairs(bells) do
      -- The bell opens to the ground. Its petals are thin, so the light shows through them.
      local px,py=spot(s,0,q[1],q[2]+5)
      for j=0,15 do
        local t=j/15
        local half=1.5+7.6*t^.62+(t>.8 and (t-.8)*9 or 0)
        for u=-floor(half),floor(half) do
          local e=u/half
          local petal=abs(sin((e*2.5+.5)*pi/2))
          if not (t>.86 and petal<.42) then
            local l=.62+.34*(1-e*e)-(petal<.24 and .2 or 0)+(e<0 and .05 or -.05)+t*.1
            B.dot(s,px+u,py+j,255*min(1,l+.1),(236-50*t)*l+16,(150-46*t)*l+30*(1-e*e))
          end
        end
      end
      for j=0,3 do B.dot(s,px-1+j%2,py+14+j,255,250,214) end
      for i=-3,3 do B.dot(s,px+i,py,120,150,66) B.dot(s,px+i*.7,py-1,150,180,84) end
    end
    for n=0,2 do B.blade(s,s.ox-1,s.oy-22-n*14,n%2==0 and -.5 or pi+.5,11-n,3.4,green,.6,n+9) end
  end,.6) end
end
-- One side of a bridge of roots: a beam on the water and an arch above it. It crosses 5 tiles along an axis of the map.
-- Each tile gets a strip of its own, because people walk in front of it and behind it.
local function rails(k)
  for axis=0,1 do
    local s=S.new(5*32+64,150,axis==0 and 32 or 5*32+32,54)
    S.clear(s) S.face(s,math.rad(315)) s.k,s.density=2,2
    local function at(t,off,z) if axis==0 then return {t*U,-off*U,z/.866} end return {off*U,-t*U,z/.866} end
    local function root(list,seed,rib) local points={} for i,q in ipairs(list) do local p=at(q[1],q[2],q[3]) p[4]=q[4] points[i]=p end B.bark(s,B.smooth(points,6),{ramp=bark,moss=moss,dry=.03,seed=seed,rib=rib or 2}) end
    -- The beam at the edge of the deck, with feet in the water.
    root({{-.35,0,-1,2.2},{.3,0,0,3.4},{1.5,.03,-.4,3},{2.5,0,.2,3.3},{3.5,.03,-.4,3},{4.7,0,0,3.4},{5.35,0,-1,2.2}},3+axis,3)
    for i=0,4 do local t=.5+i root({{t-.3,0,1,1.8},{t,axis==0 and .1 or .1,-3,1.6},{t+.12,.14,-8,1}},11+i) end
    -- Two stems turn around each other and make the arch.
    for n=0,1 do
      local list={}
      for i=0,16 do
        local u=i/16
        local z=1+17*sin(u*pi)^.8
        local turn=u*pi*5+n*pi
        list[#list+1]={-.1+u*5.2,cos(turn)*.055,z+sin(turn)*1.7,(n==0 and 2.3 or 1.7)-.5*sin(u*pi)}
      end
      root(list,21+n+axis,2)
    end
    -- Thin stems stand between the beam and the arch.
    for i=1,9 do
      local u=i/10
      local z=17*sin(u*pi)^.8
      root({{u*5+(i%2==0 and .1 or -.1),0,1,1.05},{u*5,.03,z*.5,.8},{u*5+(i%2==0 and -.08 or .08),0,z,.7}},31+i,1)
    end
    -- Leaves and small flowers grow on the arch.
    for i=1,44 do
      local u=hash(i,1,axis+3)
      local p=at(-.1+u*5.2,0,1+17*sin(u*pi)^.8+(hash(i,2,axis)-.3)*3)
      local x,y=spot(s,p[1],p[2],p[3])
      if i%6==0 then for _,q in ipairs{{-1,0},{1,0},{0,-1},{0,1}} do B.dot(s,x+q[1],y+q[2],255,246,250) end B.dot(s,x,y,250,206,90)
      else B.blade(s,x,y,hash(i,3,axis)*6.3,5+hash(i,4,axis)*3,2,i%3==0 and gold or green,.6,i) end
    end
    B.rim(s,.55)
    for i=0,4 do
      -- The strip of the tile i. The first and the last strip keep the ends of the roots.
      local a,b=i*32+32-(i==0 and 32 or 0),i*32+64+(i==4 and 32 or 0)
      local from=axis==0 and a or s.w-b
      local q=S.new(b-a,s.h,0,0) q.density=2
      S.clear(q)
      for y=0,s.h-1 do for x=0,b-a-1 do for c=0,3 do q.px[(y*q.w+x)*4+c]=s.px[(y*s.w+x+from)*4+c] end end end
      -- The origin is the middle of the tile side.
      local px,py=B.project(s,unpack(at(i+.5,0,0)))
      q.ox,q.oy=px+s.ox-from,py+s.oy
      k.keep('rootrail_'..(axis==0 and 'x' or 'y')..'_'..(i+1),q)
    end
  end
end
-- The Star Pool lies between the front roots of the great linden. Its water is as dark as the night, and stars shine in it by day.
local function pool(k)
  small(k,'star_pool',84,56,26,function(s)
    local list={}
    for i=1,26 do local a=i/26*2*pi list[i]={cos(a),sin(a),i} end
    table.sort(list,function(a,b) return a[2]<b[2] end)
    local function stones(from,to)
      for n=from,to do
        local c,q,i=list[n][1],list[n][2],list[n][3]
        local x,y=c*62,q*30
        local w,h=8+hash(i,1,6)*3,5+hash(i,2,6)*2
        local tone=hash(i,3,6)*.14
        for j=-floor(h),floor(h)+4 do for u=-floor(w),floor(w) do
          local d=(u/w)^2+(min(j,0)/h)^2+(j>0 and (j/(h+4))^2 or 0)
          if d<1 then
            local l=(j<h*.35 and .84 or .5)-.12*u/w+tone-.1*d+(noise((x+u)*.3,(y+j)*.4,6)-.5)*.2
            B.dot(s,s.ox+x+u,s.oy+y+j,S.rgb(0))
            local r,g,b=B.ramp(0x2c2838,0x5c5868,0x9a96a2,0xd2cfd0,0xf6f2ea)(l)
            B.dot(s,s.ox+x+u,s.oy+y+j,r,g,b)
          end
        end end
        -- A sign in the stone: a small star.
        if i%4==0 then for _,p in ipairs{{0,0},{-1,0},{1,0},{0,-1},{0,1},{0,-2},{0,2},{-2,0},{2,0}} do B.dot(s,s.ox+x+p[1],s.oy+y-1+p[2]*.7,120,196,255) end end
      end
    end
    stones(1,13)
    for j=-30,30 do for u=-62,62 do
      local d=sqrt((u/61)^2+(j/29)^2)
      if d<1 then
        local n=noise(u*.06,j*.12,4)
        local l=1-d
        local r,g,b=24+60*l+30*n,46+120*l+44*n,104+140*l+24*n
        -- The far side lies in the shadow of the stones.
        if j<-18 and d>.8 then r,g,b=r*.6,g*.6,b*.7 end
        if hash(u,j,9)>.975 then r,g,b=238,250,255 end
        B.dot(s,s.ox+u,s.oy+j,r,g,b)
      end
    end end
    stones(14,26)
    -- Two roots of the tree hold the pool.
    local at=function(x,y,z,r) return {x*U,-y*U,z/.866,r} end
    B.bark(s,B.smooth({at(-1.75,1.2,0,1.4),at(-1.1,1.6,3,3),at(0,1.86,2.4,2.6),at(.9,1.7,0,1.2)},8),{ramp=bark,moss=moss,dry=.03,seed=4,rib=2})
    B.bark(s,B.smooth({at(1.2,-1.75,0,1.4),at(1.6,-1.1,3,3),at(1.86,0,2.4,2.6),at(1.7,.9,0,1.2)},8),{ramp=bark,moss=moss,dry=.03,seed=5,rib=2})
  end,.6)
end
-- Pale standing stones with a spiral.
local function stones(k)
  local stone=B.ramp(0x2a2836,0x5a586a,0x94929e,0xc8c6c8,0xeeebe2,0xffffff)
  for v=1,3 do small(k,'whitestone_'..v,34,58,8,function(s)
    S.face(s,0)
    local high,wide=({40,31,46})[v],({9,10,8})[v]
    local lean=({.08,-.1,.03})[v]
    for z=0,high*2 do
      local t=z/(high*2)
      local half=max(.6,wide*2*(1-.42*t^2.2)*(t>.93 and sqrt(max(0,(1-t)/.07)) or 1)*(.93+.14*noise(z*.08,v,3)))
      local cx=s.ox+lean*z
      for u=-floor(half),floor(half) do
        local e=u/half
        local l=.62-.34*e+(noise(u*.14,z*.07,v)-.5)*.34+(hash(u,z,v)-.5)*.1-(t<.1 and .16 or 0)+(t>.9 and .14 or 0)
        if noise(u*.2+9,z*.05,v+5)>.8 then l=l-.16 end
        if noise(u*.1,z*.06+4,v+8)+(hash(u,z,v+3)-.5)*.34-t*.5>.52 then B.dot(s,cx+u,s.oy-z*.866+abs(e)*-1,moss(.3+l*.6)) else B.dot(s,cx+u,s.oy-z*.866+(1-e*e)*3,stone(l)) end
      end
    end
    -- The spiral has a blue shine.
    for i=0,90 do
      local a=i*.17 local r=.7+i*.075
      local x,y=s.ox+lean*high*1.15+cos(a)*r,s.oy-high*1.02+sin(a)*r*.95
      B.dot(s,x,y,126,176,232) if i%2==0 then B.dot(s,x+1,y+1,248,248,252) end
    end
    for i=1,16 do B.blade(s,s.ox+(hash(i,1,v)-.5)*wide*4.4,s.oy+3+hash(i,2,v)*4,-pi/2+(hash(i,3,v)-.5)*1.4,8+hash(i,4,v)*5,1.6,green,.52+.2*hash(i,5,v),i) end
  end,.6) end
end
-- The nest of a gryphon with one egg.
local function nest(k)
  small(k,'eyrie',72,50,20,function(s)
    S.face(s,0)
    S.egg(s,0,0,3,24,24,4,0xb99c62)
    for ring=0,2 do for i=1,46 do
      local a=i*2.4+ring*.7
      local r=(30-ring*2.2)*(.9+.2*hash(i,ring,1))
      local z=1+ring*4+hash(i,ring,2)*3
      local c=({0x8a6844,0xb08a58,0x6a4c34,0xcaa870})[i%4+1]
      S.limb(s,cos(a)*r,sin(a)*r,z,cos(a+.5)*r,sin(a+.5)*r,z+hash(i,ring,3)*5,1.5,.8,c)
    end end
    for i=1,40 do local a,r=i*2.4,sqrt(i/40)*21 S.limb(s,cos(a)*r,sin(a)*r,7,cos(a)*r+6*hash(i,1,1),sin(a)*r+5*hash(i,2,1),8,.8,.5,i%3==0 and 0xf0dc9c or 0xd8bc74) end
    S.egg(s,2,-5,13,7,7,9,0xe8dcc0) S.egg(s,-4,8,12,6.4,6.4,8.4,0xdccfb0)
    for i=1,14 do S.ball(s,2+cos(i*2.4)*6,-5+sin(i*2.4)*6,11+i%5*2.4,.8,0xb08a5a) end
    for i,q in ipairs{{22,12,.6},{-6,26,2.4},{12,-24,5.4}} do
      local c,d=cos(q[3]),sin(q[3])
      S.limb(s,q[1],q[2],12,q[1]+c*12,q[2]+d*12,20,1,.4,0xf6f2e8)
      for j=1,5 do S.limb(s,q[1]+c*j*2,q[2]+d*j*2,12+j*1.4,q[1]+c*j*2-d*3,q[2]+d*j*2+c*3,14+j*1.4,1,.5,j%2==0 and 0xfffaf0 or 0xd8b070) end
    end
  end,.6)
end
-- A white boat with a bow like the neck of a swan and a sail like a leaf. It lies along the axis x.
-- The white boat lies along the axis x. turn=1 has the bow at the lower right and turn=-1 at the upper left. With near set, the picture
-- holds only the side of the hull that is close to the viewer, so a figure can stand in the boat.
local function boat(k)
  local function ship(name,turn,near) small(k,name,112,112,34,function(s)
    local hull=B.ramp(0x3a3040,0x746a74,0xaaa2a0,0xd8d2c6,0xf4f0e4,0xffffff)
    local function point(x,...) B.point(s,x*turn,...) end
    -- The hull is a row of ribs from the stern to the bow. Its foot rises at both ends.
    local n=230
    for i=0,n do
      local t=i/n*2-1
      local x=t*45
      local half=13.5*max(0,1-abs(t)^2.6)^.75
      local top=9+34*max(0,abs(t)-.42)^1.5
      local low=30*max(0,abs(t)-.5)^1.45
      for j=near and (abs(x)<36 and 34 or 71) or 0,70 do
        local a=j/70*pi
        local y,z=cos(a)*half,top-sin(a)^.8*(top+2-low)
        local l=B.lit(s,0,cos(a),-sin(a)*.4)
        local red,gr,bl=hull(.5+.4*l-(z<2 and .16 or 0)-(floor((z-low*.6)/3)%2==0 and .04 or 0))
        if z>top-2.4 then red,gr,bl=222,178,84 end
        point(x,y,z,0,red,gr,bl) point(x+.2,y,z+.2,0,red,gr,bl)
      end
      -- The deck inside.
      if half>1.5 and not near then for y=-half+1,half-1,.3 do point(x,y,max(5,low+3),0,pale(.42+(floor((y+20)/2.6)%2==0 and .07 or 0)+(noise(x*.2,y,3)-.5)*.16)) end end
    end
    if near then return end
    for _,x in ipairs{-20,8} do for y=-11,11,.4 do for q=0,4,.4 do point(x+q,y,9,1,pale(.66-.06*q)) end end end
    -- The bow and the stern bend up.
    local function curl(list,seed) for _,q in ipairs(list) do q[1]=q[1]*turn end B.bark(s,B.smooth(list,8),{ramp=hull,seed=seed,rib=.5,tone=.2}) end
    curl({{38,0,17,2.4},{45,0,23,2.4},{49,0,31,2.1},{46,0,39,1.8},{39,0,40,1.5},{36,0,35,1}},1)
    curl({{-38,0,17,2.4},{-45,0,23,2},{-47,0,30,1.5},{-42,0,34,.8}},2)
    S.ball(s,36*turn,0,31,2.8,0xffdc80,true)
    -- The mast and the sail.
    S.limb(s,-4*turn,0,5,-4*turn,0,74,1.3,.8,0xcaa268)
    S.limb(s,-24*turn,0,16,30*turn,0,24,.8,.6,0xcaa268)
    for v=0,1,.006 do
      local z=20+v*52
      local a,b=-20*sin(pi*(.12+v*.88))^.7,33*sin(pi*(.12+v*.88))^.85*(1-v*.35)
      for x=a,b,.4 do
        local u=x<0 and x/a or x/b
        local belly=(1-u*u)*7*sin(v*pi)
        local rib=abs(((x*.6-v*18)%9)-4.5)<.35 or abs(x)<.6
        local l=.86-.2*u*(x<0 and -.5 or 1)-(rib and .16 or 0)+(noise(x*.1,v*6,2)-.5)*.08
        if u>.94 then point(x-4,-belly,z,0,214,176,86) else point(x-4,-belly,z,0,hull(l)) end
      end
    end
    local f=B.ramp(0x31603c,0x5a9048,0xa4c858,0xe8f0a0)
    for i=0,300 do
      -- A linden leaf is the sign on the sail.
      local v=i/300 local z=36+v*20
      local half=8*sin(pi*v^.7)
      for x=-half,half,.4 do local u=x/half point(x+1,-6.9*(1-(x/22)^2)-.6,z,1,f(abs(x)<.5 and .9 or .42-u*.2+v*.2)) end
    end
  end,near and 0 or .55) end
  ship('whiteboat',1) ship('whiteboat_near',1,true) ship('whiteboat_away',-1) ship('whiteboat_away_near',-1,true)
end
-- The top of a drowned bell tower: four posts, a small roof and a green bell just above the water.
local function bell(k)
  small(k,'drownedbell',56,64,14,function(s)
    local stone=B.ramp(0x22303a,0x4a5e66,0x82969a,0xbccaca,0xe8f0ea)
    local green2=B.ramp(0x0e2a2c,0x1f5450,0x3f8a7c,0x7cc4a8,0xd0f4d8)
    for _,q in ipairs{{-11,-11},{-11,11},{11,-11},{11,11}} do
      B.bark(s,{{q[1],q[2],-1,3.2},{q[1]*.96,q[2]*.96,14,3},{q[1]*.9,q[2]*.9,27,2.8}},{ramp=stone,seed=q[1]+q[2],rib=1,moss=moss,dry=.02})
    end
    -- The bell.
    for z=2,19,.25 do
      local t=(z-2)/17
      local r=9*(1-t^3*.62)*(t<.14 and 1.14-t or 1)
      for i=0,170 do local a=i/170*2*pi local l,near=B.lit(s,cos(a),sin(a),.2) if near>-.1 then B.point(s,cos(a)*r,sin(a)*r,z,0,green2(.34+.5*l+((z>5 and z<6) and .2 or 0)+(noise(a*3,z*.3,3)-.5)*.24)) end end
    end
    S.limb(s,0,-13,25,0,13,25,1.8,1.8,0x6a5a4a) S.limb(s,0,0,19,0,0,25,1.6,1.2,0x4f8a7a)
    for row=0,14 do
      local t=row/14 local r=19*(1-t)
      for i=0,floor(r*22)+3 do
        local a=i/(floor(r*22)+3)*2*pi
        local l=B.lit(s,cos(a)*.6,sin(a)*.6,.8)
        for q=-.6,1.6,.2 do B.point(s,cos(a)*(r-q*.6),sin(a)*(r-q*.6),27+t*15+q,0,stone(.24+.6*l+(row%3==0 and -.14 or 0)+(noise(a*4,row,5)-.5)*.2)) end
      end
    end
    S.limb(s,0,0,42,0,0,49,1.2,.6,0xd8b46a) S.ball(s,0,0,50,1.7,0xf0cc70)
    -- The water around each post is lighter.
    local dot=pen(s)
    for _,q in ipairs{{-11,-11},{-11,11},{11,-11},{11,11}} do
      local x,y=B.project(s,q[1],q[2],0)
      for i=0,40 do local a=i*.157 local u,v=x+cos(a)*10,y+3+sin(a)*4.4 if sin(a)>0 or not B.filled(s,s.ox+u,s.oy+v) then dot(u,v,0xd8f0ff,.96) end end
      for i=0,20 do local a=i*.157 local u,v=x+cos(a)*14,y+3+sin(a)*6.4 if i%3>0 and not B.filled(s,s.ox+u,s.oy+v) then dot(u,v,0xa8d0ec) end end
    end
  end,1)
end
-- The closed door below the great linden: a round stone with the sign of a tree in a frame of two roots.
local function hollow(k)
  small(k,'hollowdoor',60,56,10,function(s)
    S.face(s,math.rad(12))
    local stone=B.ramp(0x1c1a26,0x3e3c4c,0x6c6a78,0xa19fa6,0xd6d3d0)
    for v=-15,17,.2 do for u=-16,16,.2 do
      local d=sqrt(u*u+v*v)
      if d<16 and v>-14 then
        local l=.5-.012*u+.012*v+(noise(u*.4,v*.4,3)-.5)*.3+(hash(floor(u*2),floor(v*2),4)-.5)*.08
        if d>13.6 then l=l+(floor(math.atan2(v,u)*7)%2==0 and .1 or -.04) end
        if d>13 and d<13.7 then l=l-.26 end
        -- The tree in the stone has a shine of gold.
        local tree=abs(u)<.9 and v<3 and v>-10 or v>=-1 and abs(d-9.4)<.0 or (v>1 and abs(abs(u)-(v-1)*.8)<.8 and v<8) or v<-7 and abs(abs(u)-(-7-v)*1.3-.6)<.8 and v>-11 or v>3 and abs(sqrt(u*u+(v-4)^2)-7)<.7
        if tree then B.point(s,0,u,v+14,0,226,184,96) else B.point(s,0,u,v+14,0,stone(l)) end
      end
    end end
    local r=function(list,seed) B.bark(s,B.smooth(list,7),{ramp=bark,moss=moss,dry=.02,seed=seed,rib=3}) end
    r({{4,-25,0,5},{2,-20,8,5.4},{0,-18,20,5},{-2,-10,31,4.6},{-4,2,36,4},{-6,14,34,3}},3)
    r({{4,24,0,5},{2,20,9,5.2},{0,18,21,4.8},{-1,9,30,4},{0,-3,33,3},{1,-12,30,2}},8)
    r({{6,-22,1,3},{9,-10,1,2.6},{10,2,1,2.4},{8,16,1,2.8},{5,24,1,3}},5)
    for i=1,16 do local x,y=spot(s,2,-18+i*2.2,33-abs(i-8)*1.1) B.blade(s,x,y,pi/2+(hash(i,1,2)-.5)*1.3,8+hash(i,2,2)*7,2.6,i%3==0 and gold or green,.55,i) end
  end,.55)
end
-- Light in the air: a soft column for the pool and for the sun between the crowns, a round light, and a lantern that hangs from the great linden.
-- The scene adds the first two to the finished picture, so they are grey on black. A grey has 64 steps, and a low alpha has only 12.
local function lights(k)
  local function grey(name,w,h,ox,oy,f)
    local s=S.new(w,h,ox,oy) S.clear(s)
    for y=0,h-1 do for x=0,w-1 do local i,v=(y*w+x)*4,floor(255*max(0,min(1,f(x+.5,y+.5)))) s.px[i],s.px[i+1],s.px[i+2],s.px[i+3]=v,v,v,255 end end
    k.keep(name,s,true)
  end
  -- One cloud of the wall of mist: white, with soft lobes in its alpha. A pattern of 4 by 4 pixels hides the 12 steps.
  do
    local w,h=132,84
    local s=S.new(w,h,w/2,h/2)
    local dots={0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5}
    local lobes={{66,44,60,36,.9},{36,48,32,24,.5},{98,46,32,24,.5},{58,28,34,22,.45},{84,58,38,22,.45}}
    for y=0,h-1 do for x=0,w-1 do
      local a=0
      for _,q in ipairs(lobes) do local d=((x+.5-q[1])/q[3])^2+((y+.5-q[2])/q[4])^2 if d<1 then a=a+q[5]*(1-d)^2 end end
      local i=(y*w+x)*4
      s.px[i],s.px[i+1],s.px[i+2],s.px[i+3]=255,255,255,floor(min(1,a*.9)*11.4+dots[y%4*4+x%4+1]/16)
    end end
    k.keep('alvey_cloud',s,true)
  end
  grey('alvey_beam',48,120,24,119,function(x,y)
    local u,v=(x-24)/24,y/120
    return max(0,1-u*u)^2*(v*v*(3-2*v))^.8*min(1,(1-v)*6)
  end)
  grey('alvey_glow',56,56,28,28,function(x,y) local d=sqrt((x-28)^2+(y-28)^2)/28 local v=max(0,1-d) return (v*v*(3-2*v))^1.25 end)
  small(k,'crown_lantern',12,16,4,function(s)
    local dot=pen(s)
    for j=-22,-10 do dot(0,j,0x7a6236) end
    for j=-10,3 do
      local half=5.4*sqrt(max(0,1-((j+3.5)/7)^2))
      for u=-floor(half),floor(half) do
        local e=u/(half+.01)
        local l=1-.34*e*e-(abs(u)%3==2 and .16 or 0)
        dot(u,j,j<-8 and 0x9aa24a or 0xffe69a,l)
      end
    end
    dot(0,4,0xf6c04a) dot(0,5,0xf6c04a) dot(-1,-3,0xffffff) dot(0,-3,0xffffff) dot(0,-4,0xffffff)
  end,.5)
  -- A lantern on the lake: petals of paper stand on a leaf that floats.
  small(k,'lake_lantern',26,24,6,function(s)
    local dot=pen(s)
    for u=-11,11 do for v=-4,4 do
      local d=(u/11.4)^2+(v/4.4)^2
      if d<1 then dot(u,v+1,d>.72 and 0x2e5a30 or (u+v*2)%7==0 and 0x7fb457 or 0x4e8a42) end
    end end
    for _,q in ipairs{{-5,-.62,0xe88a5a},{5,.62,0xd8764c},{-3,-.3,0xf6b06a},{3,.3,0xf0a05c},{0,0,0xffd890}} do
      for j=0,11 do
        local t=j/11
        local half=3.1*sin(pi*(.16+t*.84))^.8
        for u=-floor(half),floor(half) do dot(q[1]*.8+u+q[2]*j*.9,1-j,q[3],1.04-.3*t+(u<0 and .06 or -.06)) end
      end
    end
    dot(0,-4,0xffffff) dot(0,-5,0xffffff) dot(0,-6,0xfff6d0) dot(-1,-4,0xfff2c0) dot(1,-4,0xfff2c0)
  end,.5)
end
-- A white swan on the lake. The game turns the picture for the other side.
local function swans(k)
  local white=B.ramp(0x4c5470,0x8a94b0,0xc2cadc,0xe6eaf2,0xfafbfd,0xffffff)
  for v,angle in ipairs{292,246} do small(k,'swan_'..v,34,32,8,function(s)
    S.face(s,math.rad(angle))
    -- The body is a row of rings that rises to the tail.
    B.bark(s,B.smooth({{8,0,2.6,1.6},{5,0,3,4.4},{0,0,3.2,5.4},{-5,0,4.4,4.6},{-10,0,7,2},{-12,0,8.4,.6}},8),{ramp=white,seed=2,rib=.4,tone=.1})
    -- The wings lie on the back and lift a little.
    for d=-1,1,2 do for i=0,4 do B.bark(s,B.smooth({{3-i*1.4,d*(4.2-i*.4),5.4+i*.7,2.2},{-4-i*1.5,d*(4-i*.6),7.6+i*.9,1.9},{-10-i*.8,d*(2.4-i*.4),9.4+i*.7,.5}},5),{ramp=white,seed=9+i,rib=.4,tone=i%2==0 and .16 or .02}) end end
    B.bark(s,B.smooth({{7,0,3.6,2.1},{11,0,7,1.6},{9.6,0,13,1.25},{8.4,0,18,1.15},{10.4,0,21.6,1.25},{13,0,21.2,1.5}},9),{ramp=white,seed=4,rib=.3,tone=.12})
    S.limb(s,14,0,21,17.4,0,19.6,1.15,.5,0xf09a3c) S.ball(s,14,0,21.9,.8,0x2a2430)
    for d=-1,1,2 do S.ball(s,13.6,d*1.25,21.8,.5,0x1c1822) end
    local dot=pen(s)
    for i=0,30 do local a=i/30*2*pi local x,y=floor(cos(a)*17),floor(sin(a)*5.4+3) if not B.filled(s,s.ox+x,s.oy+y) then dot(x,y,i%3==0 and 0xe8f4ff or 0x9cc4e4,.95) end end
  end,.7) end
end
local function furniture(k)
  small(k,'harp',34,58,9,function(s)
    S.face(s,math.rad(20))
    B.bark(s,B.smooth({{0,-10,2,2.6},{0,-12,16,2.2},{0,-13,32,2},{0,-9,44,1.8},{0,-1,45,1.8},{0,7,40,1.7},{0,12,42,1.4},{0,14,46,.8}},7),{ramp=pale,seed=3,rib=1,tone=.06})
    B.bark(s,B.smooth({{0,-10,2,2.8},{0,-2,14,2.6},{0,6,27,2.2},{0,11,41,1.8}},7),{ramp=pale,seed=5,rib=1})
    for i=0,8 do local t=i/9 S.limb(s,0,-8+i*2.05,7+i*3.4,0,-9.6+i*2.05+i*.1,36+sin(t*3)*7,.32,.32,i%3==0 and 0xffd86a or 0xf8f4e8,true) end
    S.egg(s,0,-9,1.4,6,6,1.8,0x8a6844) S.ball(s,.6,-13,34,1.8,0x9ae0ff,true)
  end)
  small(k,'elfloom',48,56,10,function(s)
    S.face(s,math.rad(315))
    for _,x in ipairs{-13,13} do B.bark(s,B.smooth({{x,0,0,2.2},{x+(x>0 and 1 or -1),0,20,1.9},{x*.9,0,42,1.7}},5),{ramp=bark,seed=x+20,rib=1}) end
    B.bark(s,{{-14,0,40,2},{14,0,40,2}},{ramp=pale,seed=4,rib=1}) B.bark(s,{{-13,0,9,1.7},{13,0,9,1.7}},{ramp=pale,seed=5,rib=1})
    for x=-11,11,.4 do for z=10,38,.4 do
      local done=z>21+sin(x)*.4
      local band=floor((z-21)/3.4)
      if done then local c=({0x8a66c4,0xd8b45a,0x4f8f6a,0xc8b4ec})[band%4+1] local r,g,b=S.rgb(c) local m=.8+.2*hash(floor(x*2),floor(z*2),3) if abs((x+20)%5.6-2.8)+abs((z-21)%3.4-1.7)*1.2<1.3 then r,g,b=250,240,206 end B.point(s,x,0,z,1,r*m,g*m,b*m)
      elseif floor(x/.8)%2==0 then B.point(s,x,0,z,0,232,224,206) end
    end end
    S.box(s,0,-7,7,22,6,1.6,0xa87c4c) for _,x in ipairs{-9,9} do S.limb(s,x,-7,0,x,-7,6,1.1,1.1,0x7a5a3a) end
    for i=0,3 do S.ball(s,-7+i*4.6,-7,10,2,({0x8a66c4,0xd8b45a,0x4f8f6a,0xe06a6a})[i+1]) end
  end)
  small(k,'leafbed',56,44,12,function(s)
    S.face(s,math.rad(315))
    for i=0,11 do local a=i/12*2*pi S.limb(s,cos(a)*17,sin(a)*10,1,cos(a+.55)*17,sin(a+.55)*10,4,2.2,2,i%2==0 and 0x8a6844 or 0x9a7650) end
    S.egg(s,0,0,5,16,9.4,3.6,0xf0ead8)
    for i=0,30 do local t=i/30 for y=-9,9,.4 do local x=-3+t*19 local e=1-(max(0,x)/17)^2-(y/9.6)^2 if e>0 then local z=7+sqrt(e)*3.4 local rib=abs(y)<.5 or abs((x*.8+abs(y))%5-2.5)<.4 for q=0,.5,.25 do B.point(s,x+q,y,z,1,green(rib and .82 or .56+.1*sqrt(e)-y*.012)) end end end end
    S.egg(s,-11,0,9.4,4,6.4,2.4,0xfffaf0)
    B.bark(s,B.smooth({{-15,-10,2,2.2},{-19,-6,16,1.8},{-20,0,20,1.6},{-19,6,16,1.8},{-15,10,2,2.2}},6),{ramp=bark,moss=moss,dry=.02,seed=3,rib=1})
    for i=0,6 do local x,y=spot(s,-19.5,-6+i*2,17+sin(i/6*pi)*4) B.blade(s,x,y,-pi/2+(i-3)*.24,9,3,i%2==0 and gold or green,.62,i) end
  end)
  small(k,'roundtable',44,36,10,function(s)
    S.face(s,0)
    for i=0,4 do local a=i*2*pi/5+.3 B.bark(s,B.smooth({{cos(a)*12,sin(a)*12,0,1.8},{cos(a)*5,sin(a)*5,4,2.4},{cos(a)*2,sin(a)*2,11,2.6}},5),{ramp=bark,seed=i,rib=1}) end
    for r=0,16,.25 do for i=0,floor(r*26)+2 do local a=i/(floor(r*26)+2)*2*pi local ring=noise(a*2,1,3)*1.4+r*.62 B.point(s,cos(a)*r,sin(a)*r,14,0,pale(.66+(ring%1<.2 and -.16 or 0)+(r>14.8 and -.2 or 0)-.004*sin(a)*r+(hash(i,floor(r*4),2)-.5)*.06)) end end
    for i=0,300 do local a=i/300*2*pi if cos(a)>-.2 then for z=11.6,14,.3 do B.point(s,cos(a)*16,sin(a)*16,z,0,bark(.52-.2*sin(a))) end end end
    S.egg(s,2,-4,15.4,4,4,1.6,0xb8c8d8) for i=0,3 do S.ball(s,2+cos(i*2)*1.8,-4+sin(i*2)*1.8,17,1.5,i%2==0 and 0xd8485a or 0xf0b040) end
    S.limb(s,-3,6,14.4,-3,6,19,1.7,1.9,0xe8dcc0) S.limb(s,6,5,14.4,6,5,18,.9,.8,0xffd86a,true)
  end)
  -- A seat of stone on the coast. Grass grows on it.
  small(k,'stoneseat',44,50,10,function(s)
    S.face(s,math.rad(330))
    S.box(s,0,0,0,19,22,8,0xd8d4ca) S.box(s,1,0,8,17,18,1.6,0xe8e4d8)
    for i=-11,11 do local h=27-(i/11)^2*7 S.limb(s,-9,i,6,-9,i,h,2.6,2.4,i%4==0 and 0xc4c0b4 or 0xd8d4ca) end
    S.box(s,1,-11,9,15,4,8,0xd0ccc0) S.box(s,1,11,9,15,4,8,0xd0ccc0) S.ball(s,8,-11,18,2.6,0xe4e0d4) S.ball(s,8,11,18,2.6,0xe4e0d4)
    for i=0,40 do local a,r=i*.32,.6+i*.13 B.point(s,-6.2,cos(a)*r,22+sin(a)*r,4,110,178,240) end
    for i=1,20 do local x,y=spot(s,9*cos(i*2.4),11*sin(i*2.4),0) B.blade(s,x,y+1,-pi/2+(hash(i,1,3)-.5),8+hash(i,2,3)*5,1.7,green,.5+.2*hash(i,3,3),i) end
    for i=1,9 do local x,y=spot(s,-2+hash(i,1,5)*8,-8+hash(i,2,5)*16,9.4) B.blade(s,x,y,hash(i,3,5)*6.3,5,2,i%3==0 and gold or green,.6,i) end
  end)
end
local function icons(k)
  k.icon('star_vial',function(s)
    S.face(s,0)
    S.egg(s,0,0,-2.6,3.4,4.2,4.6,0x2c4ca0) S.egg(s,.6,-.6,-2.2,3,3.2,3.4,0x4a86e8) S.limb(s,0,0,1.4,0,0,4.6,1.5,1.3,0xdcecff) S.limb(s,0,0,4.4,0,0,6.8,1.7,1.5,0xc89a4a)
    for i,q in ipairs{{-1.6,-1},{1.7,-3.4},{.2,-4.6},{-.4,-2.4},{2,-.6}} do S.ball(s,3.6,q[1],q[2],i==4 and .8 or .5,0xffffff,true) end
  end,{grain=false})
  k.icon('alvey_letter',function(s)
    S.face(s,0)
    S.quad(s,{0,-7,-5},{0,7,-5},{0,7,5},{0,-7,5},0xfff6dc)
    S.limb(s,.4,-7,5,.4,0,-.4,.4,.4,0xb8c4a0) S.limb(s,.4,7,5,.4,0,-.4,.4,.4,0xb8c4a0)
    S.egg(s,.8,0,.4,1,2.6,2.9,0xf0c23a) S.limb(s,1.6,0,-3.4,1.6,0,2.6,.35,.3,0xa87a1c)
  end,{grain=false})
end

function A.art(k)
  lindens(k) birches(k) greatTree(k) drawHouses(k)
  plants(k) lampflowers(k) rails(k) pool(k) stones(k) nest(k) boat(k) bell(k) hollow(k) lights(k) swans(k) furniture(k) icons(k)
  -- The scene draws the trunk and the pool, so their closed tiles have an empty picture.
  for _,name in ipairs{'trunk','starpool'} do local s=S.new(2,2,1,1) S.clear(s) k.keep(name,s) end
end
A.brushes,A.colours=B,{gold=gold,green=green,amber=amber,bark=bark,pale=pale,moss=moss,silver=silver,copper=copper,violet=violet}
return A
