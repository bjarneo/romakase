-- The pictures of the old tales. The model axes follow the tile grid, and one tile is 22.6 units:
-- x goes to the lower right of the screen, y to the upper right, and z up.
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local U=22.627
local CE,SE=cos(math.rad(30)),sin(math.rad(30))
return function(k)
  local S,thing,keep,put,hash,mix,mul,icon=k.S,k.thing,k.keep,k.put,k.hash,k.mix,k.mul,k.icon
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local B=require('more.greek').big
  local ground=dofile 'scripts/thornkeep/greek/ground.lua'
  local wave,meander=ground.wave,ground.meander
  local ISO=math.rad(315)
  local wood,wood2,dark=0x7d5735,0xa07548,0x4c3524
  local lime,lime2,lime3=0xb8a98a,0xd2c5a4,0x8a7c66
  local red,black,blue,gold=0xa83a28,0x2c2430,0x37668a,0xd8a03a
  local bronze,shine=0xc88838,0xffe6a0
  local clay,clay2,clay3=0xb8683c,0xd08650,0x7a4028
  local grey,grey2,grey3=0x8a8480,0xa8a29a,0x625c5e
  local bone,bone2=0xf4ead0,0xcfc09c
  local function fine(name,w,h,fn,o) o=o or {} o.density=2 return thing(name,w,h,fn,o) end
  -- Paint a finished picture by the place of each pixel in the model. fn(x,y,z,color) returns a new color or nil.
  local function skin(s,fn)
    local q=s.k
    for y=0,s.h-1 do for x=0,s.w-1 do
      local i=y*s.w+x
      if s.px[i*4+3]>0 then
        local sx,sy,d=(x+.5-s.ox)/q,(y+.5-s.oy)/q,s.z[i]/q
        local wy,z=sy*SE+d*CE,d*SE-sy*CE
        local c=fn(.70711*(wy+sx),.70711*(sx-wy),z,s.px[i*4]*65536+s.px[i*4+1]*256+s.px[i*4+2],x,y)
        if c then s.px[i*4],s.px[i*4+1],s.px[i*4+2]=S.rgb(c) end
      end
    end end
  end
  local function worn(s,seed) skin(s,function(x,y,z,c,px,py) return mul(c,.82+.3*hash(px,py,seed or 19)) end) end
  -- Draw a large picture and cut it into columns of one half tile.
  local function big(name,fn)
    local b=assert(B[name],name)
    local left=b.left or b.w/2
    local s=S.new(b.w*2,b.h*2,left*2,b.up*2) S.clear(s) S.face(s,ISO)
    s.k,s.density=2,2
    fn(s) worn(s,17)
    S.outline(s,0x1a1026)
    for c=1,b.w/16 do
      local q=S.new(32,b.h*2,left*2-(c-1)*32,b.up*2) q.density=2
      local any
      for y=0,b.h*2-1 do for x=0,31 do
        local i,j=(y*s.w+(c-1)*32+x)*4,(y*32+x)*4
        if s.px[i+3]>0 then any=true for a=0,3 do q.px[j+a]=s.px[i+a] end end
      end end
      if any then keep(name..'_'..c,q) end
    end
  end
  -- The shader reads the alpha of a pixel from 1 to 12 as a soft cover from 0 to 1. Noise between two steps hides the edges of the steps.
  local function soft(s,x,y,c,v,seed) local n=floor(min(1,v)*12+hash(x,y,seed)) if n>0 then put(s,x,y,c,min(12,n)) end end

  -- Columns, slabs and stones --------------------------------------------------------------
  -- A red column. It is wider at its top, as in the old palaces.
  local function drum(s,x,y,z0,z1,r0,r1,c) local n=max(2,floor((z1-z0)/3)) for i=0,n-1 do local u=i/n local r=r0+(r1-r0)*u egg(s,x,y,z0+(z1-z0)*u+1.5,r,r,2.4,c) end end
  for v=1,2 do fine('redcolumn_'..v,48,104,function(s)
    box(s,0,0,1.6,17,17,3.2,lime3) egg(s,0,0,4,7.6,7.6,1.8,lime2)
    local top=v==1 and 72 or 72
    limb(s,0,0,5,0,0,top,5.6,7.6,red)
    for i=0,11 do local a=i*pi/6 limb(s,cos(a)*5.5,sin(a)*5.5,6,cos(a)*7.5,sin(a)*7.5,top,.5,.6,i%2==0 and 0xbe4c34 or 0x8c2c20) end
    limb(s,0,0,top,0,0,top+2,7.8,7.8,gold) egg(s,0,0,top+5,10.4,10.4,3.8,black) egg(s,0,0,top+7.4,10.8,10.8,1.6,0x4a4050)
    box(s,0,0,top+11,20,20,4.4,lime2) box(s,0,0,top+13.6,21.6,21.6,1.2,red)
    if v==2 then for i=0,5 do ball(s,-6+i*2.4,-9+hash(i,1,2301)*3,top+14.6,1.4,i%2==0 and 0x6a7a44 or 0x55683a) end end
    worn(s) if v==2 then skin(s,function(x,y,z,c,px,py) if z<30+hash(floor(px/5),floor(py/5),2302)*16 and z>5 and hash(floor(px/4),floor(py/4),2303)>.6 then return mix(c,lime,.75) end end) end
  end) end
  for v=1,2 do fine('fallencolumn_'..v,56,34,function(s)
    local function lie(x0,y0,x1,y1,r0,r1)
      limb(s,x0,y0,r0,x1,y1,r1,r0,r1,red)
      for i=0,5 do local a=i*pi/5 local ca,sa=cos(a),sin(a) limb(s,x0-ca*r0*.2,y0-ca*r0*.98,r0+sa*r0,x1-ca*r1*.2,y1-ca*r1*.98,r1+sa*r1,.45,.45,i%2==0 and 0xbe4c34 or 0x8c2c20) end
    end
    if v==1 then lie(-11,2,8,-2,6.4,7) egg(s,11,-2.4,7,3,8,8,black) egg(s,-12,2.2,6.4,1.6,5.6,5.6,lime)
    else lie(-10,-3,0,0,5.8,6.2) egg(s,1.6,0,6.2,1.6,5.8,5.8,lime2) for i=0,7 do local a=i*2.4 egg(s,8+cos(a)*4.6,3+sin(a)*3.6,1.6,2.6,2.2,2,i%2==0 and red or lime) end end
    worn(s)
  end,{foot=12}) end
  -- A pillar of the maze: one stone, wider than a man.
  for v=1,2 do fine('mazepillar_'..v,52,104,function(s)
    box(s,0,0,2.4,22,22,4.8,0x5a5260) box(s,0,0,40,17.6,17.6,72,0x7c7482)
    box(s,0,0,74,20.4,20.4,5,0x8e8694) box(s,0,0,80,23,23,7,0x6c6472) box(s,0,0,84.4,21,21,2,0x9a92a0)
    worn(s,23)
    skin(s,function(x,y,z,c,px,py)
      if z>50 and z<66 then
        local side=x>abs(y)-.5 and y or x
        local w=(66-z)/16
        if w<.08 or w>.92 then return 0x2a2430 end
        return meander((side+8.8)/17.6,(w-.08)/.84) and mul(c,1.32) or mul(c,.5)
      end
      if z>6 and z<44 and (v==2 and abs(z-24-(x-y)*.5)<.7 or abs(z-14+(x+y)*.4)<.55) then return 0x2e2834 end
      if z<12 and hash(floor(px/4),floor(py/4),2304)>.7 then return mix(c,0x5a6a44,.4) end
    end)
  end,{foot=14}) end
  -- The head of a stone bull that fell from its place.
  fine('bullstone',50,40,function(s)
    egg(s,0,0,5.4,8.6,6.8,5.8,lime) limb(s,2,-2,5.4,9,-8,3.4,5.2,3.6,lime2) for d=-1,1,2 do ball(s,9+d*1.4,-9.2+d*1.4,4,.9,0x5a4e40) end
    limb(s,-3,4,8.6,-6,10,13,2.4,1.8,lime2) limb(s,-6,10,13,-2,13,19,1.8,.5,gold) limb(s,-1,-6,9,-6,-12,9,2.4,1.6,lime2) limb(s,-6,-12,9,-10,-12,14,1.6,.7,0xb08a3c)
    ball(s,4.4,-.6,8.8,1.6,0x4a3e34) ball(s,1,-5.6,7.8,1.5,0x4a3e34) for i=0,5 do egg(s,-9+i*3,9-i*.8-i%2*3,.8,1.8,1.6,1.2,i%2==0 and lime3 or lime) end
    worn(s)
  end,{foot=13})
  -- A slab with a story. Rows of small signs stand below a picture.
  fine('taleslab',40,56,function(s)
    for i=0,6 do local a=i*2.4 egg(s,cos(a)*7,sin(a)*5,.9,2.8,2.4,1.7,i%2==0 and lime3 or 0x7a8a50) end
    quad(s,{-3,8,0},{5,-8,0},{4.4,-8,30},{-2.4,7.4,31},lime3)
    local function at(u,z,o) return -2.8+u*7.6+(o or 1.4),8-u*16-(o or 1.4)*.4,z end
    for i=0,9 do local x,y=at(i/9*.94+.03,0,1) limb(s,x,y,1,x-.2,y,29+sin(i/9*pi)*3,1.5,1.4,i%3==1 and lime2 or lime) end
    for r=0,4 do for i=0,6 do if hash(r,i,2305)>.2 then local x,y=at(.14+i*.115,0,2.7) dot(s,x,y,15-r*2.7,0x5a4c3c,2,1.4+hash(i,r,2306)*1.6,1.4) end end end
    local x,y=at(.5,0,2.5) egg(s,x,y,23,1.6,3.6,2.8,0xb8452e) for d=-1,1,2 do local a,b=at(.5+d*.2,0,2.6) limb(s,x,y+d*-1,24.6,a,b,27.4,.7,.4,0xb8452e) end
    worn(s)
  end,{foot=12})
  -- The large jars. A man can sit in one.
  for v=1,3 do fine('pithos_'..v,48,58,function(s)
    local a0,c0,c1=1,clay,clay2 if v==2 then a0,c0,c1=1.1,0xa85a38,0xc8784a end
    local prof={{0,4.6},{3,6},{8,8.6},{14,10.4},{20,10.6},{25,9},{28.4,6.2}}
    if v==3 then
      -- A broken one. Its side is open.
      for i=1,4 do limb(s,0,0,prof[i][1]*1,0,0,prof[i+1][1],prof[i][2],prof[i+1][2],c0) end
      for i=0,8 do local a=i*pi*2/9 limb(s,cos(a)*9.4,sin(a)*9.4,18,cos(a)*9.6,sin(a)*9.6,20+hash(i,1,2307)*6,1.2,.7,c1) end
      egg(s,0,0,20,8.6,8.6,1.4,0x3a2420) quad(s,{12,-6,.6},{17,-4,.4},{16,2,1},{12.4,0,3},c1) quad(s,{6,-13,.4},{11,-12,.4},{10,-8,2.4},{6,-9,3},c0)
    else
      for i=1,#prof-1 do limb(s,0,0,prof[i][1]*a0,0,0,prof[i+1][1]*a0,prof[i][2],prof[i+1][2],c0) end
      egg(s,0,0,29.4*a0,7.4,7.4,1.6,c1) egg(s,0,0,30.6*a0,5.4,5.4,.9,v==1 and 0x3a2420 or wood2) if v==2 then ball(s,0,0,33.6,1.4,wood) end
      for i=0,5 do local a=i*pi/3+.5 local r=10 limb(s,cos(a)*r,sin(a)*r,21*a0,cos(a)*(r+1.6),sin(a)*(r+1.6),23.6*a0,1,1,c1) limb(s,cos(a)*(r+1.6),sin(a)*(r+1.6),23.6*a0,cos(a)*(r-1.8),sin(a)*(r-1.8),25.6*a0,1,1,c1) end
    end
    worn(s)
    skin(s,function(x,y,z,c,px,py)
      if v==3 and z>17 then return end
      local a=math.atan2(y,x)/(2*pi)
      if z>14 and z<19.4 then if z<14.8 or z>18.6 then return black end return wave(a*7,(18.6-z)/3.8) and 0x33342e or mix(c,0xe8d4a8,.72) end
      if z>6 and z<7 or z>9 and z<9.8 or z>25 and z<25.8 then return clay3 end
    end)
  end,{foot=13}) end
  fine('stoneheap',36,28,function(s)
    for i=0,23 do
      local a,r=i*2.39996,sqrt(i/23)*8.4
      local z=(1-r/9)*5.4+1
      local q=hash(i,1,2308)
      egg(s,cos(a)*r,sin(a)*r*.86,z,2+q,1.8+hash(i,2,2308),1.6+q*.5,q>.66 and 0xc4beb2 or q>.33 and 0xa49e94 or 0x827c76)
    end
    worn(s)
  end,{foot=12})
  -- The yarn of the old woman, in all the reds that she could find.
  fine('yarnbasket',40,40,function(s)
    for r=0,3 do for i=0,17 do local a=i*pi/9 local R=8+r*.8 limb(s,cos(a)*R,sin(a)*R,1+r*2.6,cos(a+pi/9)*R,sin(a+pi/9)*R,1+r*2.6,1.3,1.3,(i+r)%2==0 and 0xb08a54 or 0x8c6a3c) end end
    local function yarn(x,y,z,r,c) ball(s,x,y,z,r,c) for i=0,5 do local a=i*.52 for j=0,7 do local t,u=j*pi/8,(j+1)*pi/8 limb(s,x+cos(t)*r,y+sin(t)*cos(a)*r,z+sin(t)*sin(a)*r,x+cos(u)*r,y+sin(u)*cos(a)*r,z+sin(u)*sin(a)*r,.4,.4,mul(c,1.32)) end end end
    yarn(-2,2,11,5,0xb82c2c) yarn(3.4,-3.4,11,4.4,0xd8443a) yarn(3,4.6,10.4,3.8,0x8c2028) yarn(-4.4,-4.4,10,3.8,0xc83a30) yarn(.6,-.4,15.4,4,0xe0503c)
    limb(s,-9,-3,16,7,2,20,.5,.4,0xe8dcc0) limb(s,-7,-6,15,8,-2,21,.5,.4,0xe8dcc0)
    limb(s,9,-6,1,13,-11,.6,.6,.6,0xd8443a) limb(s,13,-11,.6,10,-15,.6,.6,.6,0xd8443a)
  end,{foot=13})
  -- A nest of branches, bones and shiny things.
  fine('harpynest',60,40,function(s)
    for i=0,69 do
      local a=i*2.39996
      local r=10+hash(i,1,2309)*4
      local z=1+hash(i,2,2309)*7
      local b=a+.5+hash(i,3,2309)*.8
      local q=hash(i,4,2309)
      limb(s,cos(a)*r,sin(a)*r,z,cos(b)*(r+hash(i,5,2309)*3-1.4),sin(b)*(r+hash(i,6,2309)*3-1.4),z+hash(i,7,2309)*3-.6,.9,.5,q>.9 and bone2 or q>.6 and 0x9a744a or q>.3 and 0x7a5836 or 0x5c4028)
    end
    egg(s,0,0,2.4,9.6,9.6,1.8,0x6a5036)
    for i=0,11 do local a,r=i*2.4,sqrt(i/11)*8 limb(s,cos(a)*r,sin(a)*r,4,cos(a+.7)*(r+3),sin(a+.7)*(r+3),4.8,.8,.3,i%3==0 and 0xe8e0d0 or 0x8a6242) end
    egg(s,-2.4,2.6,6.6,2.8,2.8,3.7,0xe6d8bc) egg(s,3.2,3,6.4,2.7,2.7,3.6,0xdccba8) egg(s,1.4,-2.4,6.4,2.7,2.7,3.6,0xeee2c8)
    for i=0,4 do ball(s,-5+i*1.6,-5.4+i%2*1.4,5,1,i%2==0 and gold or shine) end limb(s,6,-5,4.6,10,-9,8.4,.6,.5,0xc8d0dc) ball(s,-6.4,-1.4,5.2,1.3,0x46b0e0)
    worn(s)
  end,{foot=16})
  fine('cheeserack',48,60,function(s)
    for d=-1,1,2 do for e=-1,1,2 do limb(s,d*9,e*4.4,0,d*9,e*4.4,36,1.1,1,wood) end limb(s,d*9,-4.4,35,d*9,4.4,35,.9,.9,dark) end
    for j=0,2 do
      local z=8+j*11
      for i=-2,2 do limb(s,-10.5,i*2,z,10.5,i*2,z,1.1,1.1,i%2==0 and wood2 or 0x90683f) end
      for i=-1,1 do
        local q=hash(i+2,j,2310)
        if q>.1 then local c=q>.7 and 0xf0e0b0 or q>.4 and 0xe4c078 or 0xd8a860 for t=0,2 do egg(s,i*6.6,-.4,z+2.4+t*1.3,3.4,3.6,1.2,c) end egg(s,i*6.6,-.4,z+5.8,2.6,2.8,.6,mul(c,1.1)) end
      end
    end
    limb(s,-10.4,-4.8,18,-10.4,-5.4,12,1,2.6,0xe8dcc0) limb(s,-10.4,-4.8,20,-10.4,-4.8,18,.4,.6,0xcdb078)
    worn(s)
  end,{foot=13})
  -- The stones of the drum ring. Hands put dots of ash on them.
  for v=1,3 do fine('ringstone_'..v,46,84,function(s)
    local h=({54,42,60})[v]
    local lean=({3,-4,1})[v]
    for i=0,8 do local a=i*2.4 egg(s,cos(a)*8,sin(a)*7,.8,3,2.6,1.8,i%2==0 and 0x7a6a50 or grey3) end
    -- One tall stone with flat sides. Its corners are not the same.
    local rows={{0,6.6,7.6},{h*.2,6.4,8},{h*.55,5.4,7},{h*.85,4.2,5.2},{h,2.2,2.8}}
    local function at(i,c) local q=rows[i] local l=lean*q[1]/h local a=({{1,-1},{1,1},{-1,1},{-1,-1}})[c] return {l+a[1]*q[2]+(hash(i,c,v+2311)-.5)*2.2,a[2]*q[3]+(hash(i,c,v+2331)-.5)*2.2,q[1]+(hash(i,c,v+2341)-.5)*(i==5 and 7 or 2)} end
    for i=1,4 do for c=1,4 do local e=c%4+1 local t=mix(grey3,grey2,.25+hash(i,c,2312+v)*.55) tri(s,at(i,c),at(i,e),at(i+1,e),t) tri(s,at(i,c),at(i+1,e),at(i+1,c),mul(t,1.08)) end end
    quad(s,at(5,1),at(5,2),at(5,3),at(5,4),grey2)
    worn(s,27)
    skin(s,function(x,y,z,c,px,py)
      local d=(z-h*.62)^2/14
      local q=(x-lean*.6)*.6-y
      if d<1.4 and abs((d+((q-1)/4.4)^2)-.72)<.17 then return 0x3a3036 end
      if abs(q-1)<.8 and abs(z-h*.62)<1 then return red end
      if z<h*.42 and z>h*.42-2 and floor(q)%3==0 then return 0xd8ccb4 end
    end)
  end,{foot=13}) end

  -- What moves ------------------------------------------------------------------------------------
  local function tooth(s,x,y,h,w) limb(s,x,y,-1,x+.4,y,h*.55,w,w*.86,bone) limb(s,x+.4,y,h*.55,x+1.2,y-.3,h,w*.84,.2,bone) limb(s,x-.3,y-.5,0,x+.2,y-.5,h*.5,w*.5,.3,0xffffff) end
  for v=1,3 do fine('greek_teeth_'..v,30,28,function(s)
    egg(s,0,0,0,5.2,4.6,1.5,0x6a4c34) for i=0,8 do local a=i*2.4 ball(s,cos(a)*4.6,sin(a)*4,.5,1.2+hash(i,v,2314)*.8,i%2==0 and 0x8a6444 or 0x55392a) end
    if v==3 then tooth(s,0,0,12.4,3) else tooth(s,0,0,v==1 and 8.4 or 7.2,2.1) end
  end,{foot=10}) end
  -- The thread lies on the stone and never lies quite straight. A dark line below it makes it clear on each floor.
  for v=1,6 do
    local s=S.new(80,44,40,22) s.density=2
    local pts={}
    for i=0,60 do
      local u=i/60
      local a,b
      if v==1 then a,b=u-.5,.06*sin(u*2*pi) elseif v==2 then a,b=.06*sin(u*2*pi),u-.5
      else
        local q=v-3
        local cx,cy=({.5,-.5,-.5,.5})[q+1],({.5,.5,-.5,-.5})[q+1]
        local t=u*pi/2
        a,b=cx-(cx>0 and 1 or -1)*.5*cos(t),cy-(cy>0 and 1 or -1)*.5*sin(t)
      end
      pts[#pts+1]={39.5+(a-b)*32,21.5+(a+b)*16}
    end
    for pass=1,2 do for i,p in ipairs(pts) do
      local x,y=floor(p[1]+.5),floor(p[2]+.5)
      if pass==1 then for d=0,1 do put(s,x+d,y+2,0x1c1018,150) end put(s,x,y+1,0x5a1420)
      else local c=floor(i/3)%2==0 and 0xff5a48 or 0xc82a2e put(s,x,y,c) put(s,x+1,y,mul(c,.86)) put(s,x,y-1,mul(c,1.2)) end
    end end
    keep('greek_thread_'..v,s)
  end
  fine('greek_yarn',14,14,function(s) ball(s,0,0,3,3.2,0xc83232) for i=0,3 do local a=i*.8 for j=0,5 do local t,u=j*pi/6,(j+1)*pi/6 limb(s,cos(t)*3.1,sin(t)*cos(a)*3.1,3+sin(t)*sin(a)*3.1,cos(u)*3.1,sin(u)*cos(a)*3.1,3+sin(u)*sin(a)*3.1,.35,.35,0xff7a5c) end end end,{foot=4})
  fine('greek_stone',14,14,function(s) egg(s,0,0,3,3,2.6,2.2,0xb4aea2) egg(s,.8,-.8,3.8,1.8,1.6,1.2,0xd8d2c6) end,{foot=4})
  local function jar(s,x,c,c2)
    limb(s,x,0,0,x,0,3,3,4.6,c) limb(s,x,0,3,x,0,8.4,4.6,5,c) limb(s,x,0,8.4,x,0,12.6,5,2,c) limb(s,x,0,12.6,x,0,15,1.8,2.6,c2)
    for d=-1,1,2 do limb(s,x+d*1.6,-d*1.6,13.4,x+d*4.2,-d*4.2,12.4,.7,.7,c2) limb(s,x+d*4.2,-d*4.2,12.4,x+d*3.8,-d*3.8,8.4,.7,.7,c2) end
  end
  fine('greek_jar',26,34,function(s) jar(s,0,0x9c4a34,clay2) egg(s,0,0,15.6,2,2,.6,0x6a1430) dot(s,3.4,-3.4,7.4,0xe8d4a8,2,4,2) dot(s,3.4,-3.4,5.4,0x5a1a2c,2,6,1.4) end,{foot=8})
  fine('greek_jar_out',32,20,function(s) limb(s,-6,1,3.4,3,-1,4,3.6,4.6,0x9c4a34) limb(s,3,-1,4,7.4,-2,3.4,4.4,2,0x9c4a34) limb(s,7.4,-2,3.4,9.6,-2.4,3.2,1.8,2.4,clay2) egg(s,12,-6,.2,4,3,.4,0x6a1430) egg(s,10,-8,.2,2,2,.4,0x6a1430) end,{foot=8})
  -- The rock at the door. A body as high as two men.
  for f=1,2 do fine('greek_doorrock_'..f,92,96,function(s)
    local r=26
    ball(s,0,0,r,r,grey)
    for i=0,54 do
      local t=i*2.39996+(f-1)*.9
      local z=1-2*(i+.5)/55
      local q=sqrt(1-z*z)
      local x,y,h=cos(t)*q,sin(t)*q,z
      local n=hash(i,1,2315)
      egg(s,x*r*.88,y*r*.88,r+h*r*.86,5+n*5,5+hash(i,2,2315)*5,4+hash(i,3,2315)*4,mix(0x7a7470,0xaaa49a,n))
    end
    worn(s,29)
    skin(s,function(x,y,z,c,px,py) if hash(floor(px/7),floor(py/6),2316)>.86 then return mix(c,0x6a7a4a,.45) end end)
  end,{foot=16}) end
  -- The rock from the hand of the shepherd, in eight steps of its turn.
  for f=1,8 do fine('greek_rock_'..f,40,40,function(s)
    local a=(f-1)*pi/4
    local ca,sa=cos(a),sin(a)
    local R=10.3
    local function lump(x,y,z,p,q,h,c) egg(s,(x*ca-z*sa)*R,y*R,3+(x*sa+z*ca)*R,p*R,q*R,h*R,c) end
    lump(0,0,0,1.1,1.05,.95,0x8c8678) lump(.3,.25,.4,.72,.7,.62,0xaaa494) lump(-.35,-.3,-.25,.75,.72,.66,0x726c62) lump(.5,-.3,-.35,.5,.5,.45,0x9a9486)
    worn(s,31)
  end,{foot=20}) end
  -- The light of an open eye: a star with four points.
  do
    local s=S.new(48,48,24,24) s.density=2
    for y=0,47 do for x=0,47 do
      local a,b=abs(x-23.5)/23,abs(y-23.5)/23
      local d=sqrt(a*a+b*b)
      local v=max(0,1-d)*(.04/(.04+a*b*3))
      if d<.16 then put(s,x,y,0xfff8dc) elseif v>.06 then soft(s,x,y,0xffe08a,v*1.3,2317) end
    end end
    keep('greek_glint',s)
  end
  -- The sign over the ram: an arrow that points down, in the pale colour of the wool.
  do
    local s=S.new(36,32,18,30) s.density=2
    for y=0,31 do for x=0,35 do
      local a=abs(x-17.5)
      local d=max(a*.8+y*.72-19.6,2-y+0,a-15.5)
      if y<12 then d=min(max(a-5.6,1.4-y),max(a*.8+y*.72-19.6,9.6-y)) end
      if d<=0 then put(s,x,y,d>-1.6 and 0x1a1026 or y<8 and 0xfff6dc or a<5 and 0xffe8b0 or 0xe8c070) end
    end end
    keep('greek_here',s)
  end
  -- The beat of the drum: a ring of dust that runs over the ground. The last one has the size of the turn.
  for f=1,4 do
    local R=({16,34,52,66})[f]
    local s=S.new(R*4+12,R*2+8,R*2+6,R+4) s.density=2
    local cx,cy=R*2+5.5,R+3.5
    for y=0,s.h-1 do for x=0,s.w-1 do
      local a,b=(x-cx)/(R*2),(y-cy)/R
      local d=sqrt(a*a+b*b)
      local v=max(0,1-abs(d-.9)/.1)*(.55+.45*hash(floor(math.atan2(b,a)*9),f,2318))
      if v>.05 then soft(s,x,y,v>.6 and 0xffe8b8 or 0xd8a868,v,2319) end
    end end
    keep('greek_pulse_'..f,s)
  end
  -- A dot of white ash. A ring of them shows where the dance begins.
  do
    local s=S.new(24,14,12,7) s.density=2
    for y=0,13 do for x=0,23 do local d=((x-11.5)/10)^2+((y-6.5)/5)^2 if d<1 then soft(s,x,y,0xf2e6cc,(1-d)*1.3*(.6+hash(x,y,2323)*.5),2324) end end end
    keep('greek_ash',s)
  end
  do -- What the horns leave in a pillar.
    local s=S.new(44,44,22,22) s.density=2
    for i=1,9 do
      local a=i*2.4
      local x,y=21.5,21.5
      for j=1,12 do
        put(s,floor(x),floor(y),0x1c1620) if j<6 then put(s,floor(x)+1,floor(y),0x1c1620) put(s,floor(x),floor(y)+1,0xc8c0c8) end
        x,y=x+cos(a)*1.5,y+sin(a)*1.3 a=a+(hash(i,j,2320)-.5)*1.4
      end
    end
    for d=-1,1,2 do for y=-3,3 do for x=-3,3 do if x*x+y*y<11 then put(s,21+d*7+x,21+y,0x140f18) end end end end
    keep('greek_crack',s)
  end

  -- Large pictures ------------------------------------------------------------------
  -- The gate of the court: two red columns, a beam with waves, and the head of a bull that looks down.
  big('bullgate',function(s)
    local y=-U/2
    for d=0,1 do
      local x=(d==0 and .5 or 4.5)*U
      box(s,x,y,3,24,24,6,lime3) box(s,x,y,40,19,19,70,lime) box(s,x,y,76,23,23,4,lime2)
      -- A half column stands before each pier.
      limb(s,x,y-10.6,8,x,y-10.6,66,4.4,5.6,red) egg(s,x,y-10.6,69,7,6,3,black) egg(s,x,y-10.6,8,6,6,1.6,lime2)
    end
    box(s,2.5*U,y,83,5*U+8,21,11,lime2) box(s,2.5*U,y,90,5*U+12,24,3.4,red) box(s,2.5*U,y,76.4,3.1*U,17,3,black)
    -- The dark behind the opening.
    quad(s,{U,1,0},{4*U,1,0},{4*U,1,76},{U,1,76},0x1c1620)
    -- The bull.
    local bx,by,bz=2.5*U,y-12,92
    egg(s,bx,by+3,bz+8,13,10,12,0x8a4a30) egg(s,bx,by-3,bz+2,8.4,8.4,10,0x9c5638) egg(s,bx,by-7,bz-5,6.8,6.4,5.8,0xc89a78)
    for d=-1,1,2 do
      ball(s,bx+d*2.8,by-12,bz-5,1.4,0x2c1a18) egg(s,bx+d*7,by-6,bz+9,2.6,2.2,2.2,0xffd870,true) egg(s,bx+d*7.2,by-7.8,bz+9,1.1,.9,1.5,0x2c1a18)
      limb(s,bx+d*7,by-5,bz+12.6,bx+d*11,by-5,bz+11,1.8,1.4,0x5a2c20)
      limb(s,bx+d*11,by+2,bz+13,bx+d*20,by+1,bz+9,3,2,0x8a4a30)
      -- The horns.
      local pts={{9,16},{19,18},{27,24},{30,34},{27,43}}
      for i=1,4 do local p,q=pts[i],pts[i+1] limb(s,bx+d*p[1],by+2,bz+p[2],bx+d*q[1],by+2,bz+q[2],5.4-i*.95,4.5-i*.95,i<3 and bone2 or i==3 and gold or shine) end
    end
    for i=0,6 do local a=i*2.4 egg(s,bx+cos(a)*4,by-4+sin(a)*2,bz+17+i*.3,3,2.6,2.2,i%2==0 and 0x5a2c20 or 0x6e3a28) end
    limb(s,bx-3,by-12.6,bz-8.6,bx+3,by-12.6,bz-8.6,.9,.9,gold)
    -- The waves on the beam.
    skin(s,function(x,wy,z,c) if z>78.6 and z<87.4 and wy<-20 and x>-2 and x<5*U+2 then return wave(x/15,(87.4-z)/8.8) and blue or 0xe6d9b6 end
      if z<70 and z>6 and hash(floor(x/6),floor(z/7),2321)>.8 then return mul(c,.86) end end)
    for i=0,9 do local a=i*2.4 egg(s,.4*U+cos(a)*9,-U*1.1+sin(a)*5,1.6,3.4,2.8,2.4,i%2==0 and lime3 or lime) end
  end)
  -- The great drum. Its skin has the sign of the dancer: two eyes and a mouth without a head.
  big('greatdrum',function(s)
    local c=U
    for d=-1,1,2 do
      limb(s,c+d*17,-c+5,0,c+d*15,-c+2,52,2.4,2,wood) limb(s,c+d*17,-c-9,0,c+d*15,-c,34,2.2,1.8,dark)
      limb(s,c+d*17,-c+5,.8,c+d*17,-c-9,.8,1.8,1.8,dark)
    end
    limb(s,c-18,-c+2,52,c+18,-c+2,52,2.4,2.4,wood2) for d=-1,1,2 do ball(s,c+d*19,-c+2,52,3,red) end
    -- The body lies on its side, so that its skin looks to the ring.
    for i=0,7 do local t=i/7 local r=17+sin(t*pi)*2.4 for j=0,27 do local a=j*pi/14 ball(s,c+cos(a)*r,-c-7+t*16,27+sin(a)*r,1.9,(j%7==0) and gold or i%7==0 and 0x7a2018 or red) end end
    for j=0,40 do local r=16.4*sqrt(j/40) local a=j*2.4 egg(s,c+cos(a)*r,-c-7.4,27+sin(a)*r,3.4,.9,3.4,0xe4d2a8) end
    for j=0,19 do local a=j*pi/10 ball(s,c+cos(a)*17.4,-c-8.4,27+sin(a)*17.4,1.2,black) end
    skin(s,function(x,y,z,col)
      if y<-c-6.6 and (x-c)^2+(z-27)^2<240 then
        local p,q=x-c,z-27
        for d=-1,1,2 do local e=((p-d*6)/4.4)^2+((q-3.4)/3)^2 if e<.16 then return 0xffd870 elseif e<1 and e>.55 then return black elseif e<=.55 then return red end end
        if q<-3 and abs(q+5+((p/9)^2)*-3.4+0)<1.3 and abs(p)<10 then return black end
        if q<-3 and q>-9 and abs(p)<7 and abs(q+6)<.6+1.2*(1-abs(p)/7) then return red end
      end
    end)
    limb(s,c+22,-c-6,.8,c+30,-c-14,1,1.2,1.2,wood2) ball(s,c+31,-c-15,1.8,3,0xe4d2a8)
  end)
  if require('more.greek').blocker then local s=S.new(2,2,1,1) s.density=2 put(s,0,0,0x000000,1) keep('blocker',s,true) end

  -- Icons ------------------------------------------------------------------------------
  icon('strong_wine',function(s) s.k=1.9 local z=-8 limb(s,0,0,z,0,0,z+3,3,4.6,0x9c4a34) limb(s,0,0,z+3,0,0,z+8.4,4.6,5,0x9c4a34) limb(s,0,0,z+8.4,0,0,z+12.6,5,2,0x9c4a34) limb(s,0,0,z+12.6,0,0,z+15,1.8,2.6,clay2)
    for d=-1,1,2 do limb(s,d*1.4,-d*1.4,z+13.4,d*4,-d*4,z+12.4,.7,.7,clay2) limb(s,d*4,-d*4,z+12.4,d*3.7,-d*3.7,z+8.4,.7,.7,clay2) end egg(s,0,0,z+15.6,2,2,.6,0xb02848) end)
  icon('goat_cheese',function(s) for t=0,3 do egg(s,0,0,-3+t*1.6,7.6,7.6,1.6,0xe8cc88) end egg(s,0,0,3,6.6,6.6,.9,0xf8eac0) tri(s,{0,0,4},{9,-3,4.2},{4,-9,4.2},0xd8a860) for i=0,4 do dot(s,cos(i*2.4)*4,sin(i*2.4)*4,4,0xc89a54,2,2,1.4) end end)
  icon('sown_tooth',function(s) S.face(s,0) limb(s,0,-1,5,0,-2,-1,4.6,3.6,bone) limb(s,0,-2,-1,0,2.4,-8.4,3.4,.3,bone) for d=-1,1,2 do limb(s,.6,-1+d*2.4,5,.4,-1+d*3.2,8.6,2,1,bone2) end limb(s,3.4,-3,4,2.6,-2.6,-1,.9,.4,0xffffff) end)
  icon('tooth_bag',function(s) S.face(s,math.rad(20)) egg(s,0,0,-3,5.4,6.6,5.8,0x8a5a34) limb(s,0,0,1.4,0,0,4,4,2.4,0x9c6a3e) limb(s,0,0,4,0,0,7,2.2,4,0x9c6a3e) for i=0,7 do local a=i*pi/4 ball(s,cos(a)*2.5,sin(a)*2.5,4,.8,red) end
    for i=-1,1 do limb(s,1,i*2.4,6,1.6,i*3,10.4-abs(i),1.3,.2,bone) end limb(s,5.4,-1,-2,5.6,-1,-6.4,1.7,.2,bone) end)
  icon('bull_horn',function(s) S.face(s,0) local p={{-7,-6,3.8},{-3,-7.4,3.4},{2,-5.4,2.7},{5.6,-.6,1.9},{6,4.6,1.1},{3.8,8.6,.3}} for i=1,5 do local a,b=p[i],p[i+1] limb(s,0,a[1],a[2],0,b[1],b[2],a[3],b[3],i<4 and 0xd8c8a0 or 0x4a3a34) end
    limb(s,0,-8,-5.6,0,-6.6,-6.2,4.3,4.2,gold) limb(s,0,1,-6.2,0,2.6,-4.8,3.1,2.9,gold) limb(s,1,-6,-9,1,4,-9.4,.5,.5,red) limb(s,1,4,-9.4,1,6.4,2,.5,.5,red) end)
  icon('ram_fleece',function(s) S.face(s,math.rad(16)) for i=0,40 do local a,r=i*2.39996,sqrt(i/40) local x,z=cos(a)*r*7.4,sin(a)*r*7.6 egg(s,(1-r)*2.4,x,z-.4,1.8,2.2,2,hash(i,1,2322)>.6 and 0xfff6e2 or hash(i,2,2322)>.4 and 0xeadfc6 or 0xd0c2a2) end for d=-1,1,2 do for i=0,6 do local a=i*.72 local r=3.4-i*.36 ball(s,3.4,d*4.4+cos(a)*r*d,8+sin(a)*r,1.3-i*.12,0xb89a68) end end end)
  icon('thread_ring',function(s) S.face(s,math.rad(28)) for i=0,23 do local a,b=i*pi/12,(i+1)*pi/12 limb(s,0,cos(a)*5.6,sin(a)*5.6-1,0,cos(b)*5.6,sin(b)*5.6-1,1.8,1.8,i%2==0 and 0xd8382e or 0x9c2024) limb(s,1.3,cos(a)*5.8,sin(a)*5.8-1,1,cos(b)*4.8,sin(b)*4.8-1,.6,.6,0xff8a68) end limb(s,1,1,4.6,1.4,3.6,9,.7,.5,0xff5a48) limb(s,1,-1,4.6,1.4,-3.4,8.4,.7,.5,0xd8382e) ball(s,1.2,0,5,1.9,gold) end)
  icon('harpy_comb',function(s) S.face(s,math.rad(8)) limb(s,0,-6.6,3.4,0,6.6,3.4,1.9,1.9,gold) for i=-4,4 do limb(s,.2,i*1.5,2.4,.4,i*1.6,-7+abs(i)*.4,.62,.35,i%2==0 and shine or gold) end egg(s,.4,0,6.6,1.6,4.6,2.6,bronze) ball(s,1.8,0,6.4,1.7,0x46b0e0) for d=-1,1,2 do ball(s,1.4,d*3.4,5.6,1,0xd8304a) limb(s,.4,d*4,7,0,d*8,9.4,1.3,.3,0x8a6242) end end)
end
