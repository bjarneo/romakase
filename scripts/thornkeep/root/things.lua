-- The things of The Hollow Root, the rock of the hydra, the garden linden, the icons and the large pictures.
-- P.big in games/thornkeep/more/root.lua holds the sizes and the tiles of the large pictures.
-- In a picture, x goes along the map and y goes against it, so the viewer stands at a high x and a low y.
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local U=22.627              -- One tile.
return function(k,B)
  local S,keep,put,thing,icon,hash,mix,mul,ink=k.S,k.keep,k.put,k.thing,k.icon,k.hash,k.mix,k.mul,k.ink
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local bark,bark2,bark3,moss=0x6e5238,0x8f6d49,0x4a3626,0x6d8a42
  local dead,dead2,dead3=0xd6cebe,0xf0eadb,0xa39a90
  local sap,sap2,sap3=0xffc24e,0xffe79a,0xd8871e
  local rope,rock,rock2,rock3=0xc9a66a,0x7a7684,0x96929e,0x55515f
  local ISO=math.rad(315)
  local function fine(name,w,h,fn,o) o=o or {} thing(name,w,h,fn,{density=2,foot=o.foot,grain=o.grain or 31,outline=o.outline,ink=o.ink}) end
  -- The upper rows of a picture that hangs from the roof get dark and thin, so nobody sees an end of the roots.
  local function dim(s,rows)
    for y=0,rows-1 do for x=0,s.w-1 do local i=(y*s.w+x)*4 if s.px[i+3]>0 then local k=y/rows local v=k*k*(3-2*k) for a=0,2 do s.px[i+a]=s.px[i+a]*(.25+.75*v) end s.px[i+3]=255*v end end end
  end
  local function big(name,fn,fade)
    local b=assert(B[name],name)
    local s=S.new(b.w*2,b.h*2,b.left*2,b.up*2) S.clear(s) S.face(s,ISO)
    s.k,s.density=2,2
    fn(s)
    for y=0,s.h-1 do for x=0,s.w-1 do local i=(y*s.w+x)*4 if s.px[i+3]>0 then local f=.84+.26*hash(x,y,17) for a=0,2 do s.px[i+a]=min(255,s.px[i+a]*f) end end end end
    S.outline(s,ink)
    if fade then dim(s,fade) end
    for c=1,b.w/16 do
      local q=S.new(32,b.h*2,b.left*2-(c-1)*32,b.up*2) q.density=2
      local any
      for y=0,b.h*2-1 do for x=0,31 do
        local i,j=(y*s.w+(c-1)*32+x)*4,(y*32+x)*4
        if s.px[i+3]>0 then any=true for a=0,3 do q.px[j+a]=s.px[i+a] end end
      end end
      if any then keep(name..'_'..c,q) end
    end
  end
  -- A bent row of limbs through the points of a list {x,y,z,r}. c is a colour, or a function of the way from 0 to 1.
  local function bend(s,p,c,n,glow)
    n=n or 6
    local ax,ay,az,ar
    for i=1,#p-1 do
      local a,b,d,e=p[max(1,i-1)],p[i],p[i+1],p[min(#p,i+2)]
      for j=0,n do
        local t=j/n
        local function m(q) return .5*(2*b[q]+(d[q]-a[q])*t+(2*a[q]-5*b[q]+4*d[q]-e[q])*t*t+(3*b[q]-a[q]-3*d[q]+e[q])*t*t*t) end
        local x,y,z,r=m(1),m(2),m(3),max(.3,b[4]+(d[4]-b[4])*t)
        if ax then limb(s,ax,ay,az,x,y,z,ar,r,type(c)=='function' and c((i-1+t)/(#p-1),j) or c,glow) end
        ax,ay,az,ar=x,y,z,r
      end
    end
  end
  -- A root with lighter ribs along its length.
  local function root(s,p,c,c2,n)
    bend(s,p,c,n)
    local q={}
    for i,v in ipairs(p) do q[i]={v[1]+v[4]*.42,v[2]-v[4]*.42,v[3]+v[4]*.5,max(.3,v[4]*.42)} end
    bend(s,q,c2,n)
  end
  do local s=S.new(2,2,1,1) s.density=1 keep('root_block',s) end

  -- 1. The cellar ------------------------------------------------------------------------------
  -- A curtain: thin and thick roots hang down from above and hold each other.
  for v=1,3 do fine('root_curtain_'..v,44,82,function(s)
    for i=0,8 do
      local h=hash(i,v,701)
      local x,y=(i%3-1)*7+h*3,(floor(i/3)-1)*7+hash(i,v,702)*3
      local w=(hash(i,v,703)-.5)*9
      root(s,{{x*.7,y*.7,66,2.6+h*1.4},{x+w,y,48,2.3+h},{x-w*.6,y+w*.4,26,2+h*.8},{x+w*.3,y,10,1.5},{x+w*.8,y-1,0,.7}},i%3==0 and bark3 or bark,i%2==0 and bark2 or 0x7d5e3f,5)
    end
    for i=0,3 do local z=14+i*13 local a=hash(i,v,704)*3 bend(s,{{cos(a)*11,sin(a)*11,z,1.3},{0,-3,z+4,1.7},{-cos(a)*11,-sin(a)*11,z+2,1.2}},i%2==0 and bark2 or bark,5) end
    for i=0,6 do local h=hash(i,v,705) egg(s,(h-.5)*20,(hash(i,v,706)-.5)*20-3,12+i*7,2.4,1.8,1.1,i%2==0 and moss or 0x86a850) end
  end,{foot=11}) end
  for v=1,2 do fine('root_stub_'..v,40,20,function(s)
    for i=0,6 do local a=i*.9+v local r=5+hash(i,v,711)*5 bend(s,{{cos(a)*r,sin(a)*r,0,1.6},{cos(a)*(r+2),sin(a)*(r+2),2.2,1.3},{cos(a)*(r+4.6),sin(a)*(r+4.6),1+hash(i,v,712)*3,.4}},i%2==0 and bark or bark2,3) end
  end,{foot=9}) end
  -- A mushroom of the deep. It sleeps with a closed cap, and its light is blue and green.
  for v=1,2 do for _,lit in ipairs{false,true} do fine((lit and 'root_cap_lit_' or 'root_cap_')..v,40,46,function(s)
    for i=0,3 do
      local a=i*1.9+v
      local r=i==0 and 0 or 7+i
      local x,y,h=cos(a)*r,sin(a)*r,i==0 and 19 or 6+hash(i,v,721)*7
      local w=(i==0 and 9.4 or 4+hash(i,v,722)*2)*(lit and 1.12 or .82)
      limb(s,x,y,0,x,y,h,i==0 and 3 or 1.5,i==0 and 2.2 or 1.1,lit and 0xd8fff0 or 0xb7b09c,lit)
      if lit then egg(s,x,y,h+.6,w,w,2.4,0x3fae96,true) egg(s,x,y,h+2.4,w*.92,w*.92,w*.42,0x5fe0bc,true) egg(s,x+w*.2,y-w*.2,h+3.4+w*.12,w*.5,w*.5,w*.3,0xc8fff0,true)
      else egg(s,x,y,h,w,w,w*.7,0x3d6b66) egg(s,x+w*.2,y-w*.2,h+w*.36,w*.55,w*.55,w*.34,0x5d9488) end
      if i==0 then for j=0,4 do local b=j*1.26 local q=w*.66 if lit then ball(s,x+cos(b)*q,y+sin(b)*q,h+3.6,1.05,0xf2fff8,true) else dot(s,x+cos(b)*q,y+sin(b)*q,h+3,0x8fc4b4,3,2,2) end end end
    end
  end,{foot=11}) end end
  -- A shelf between two roots, with jars, wheels of cheese and folded cloth.
  for v=1,3 do fine('root_shelf_'..v,44,54,function(s)
    for d=-1,1,2 do root(s,{{0,d*11,0,2.4},{-1,d*12,16,2},{0,d*11.4,32,1.6},{2,d*8,38,.6}},bark,bark2,4) end
    for i=0,2 do box(s,0,0,6+i*11,10,22,1.6,i==1 and 0x9a7448 or 0x8a653e) end
    for i=0,2 do for j=0,2 do
      local kind=floor(hash(i*3+j,v,731)*5)
      local y,z=(j-1)*7,7.4+i*11
      if kind==0 then egg(s,1,y,z+3,3,3,3.4,0x4f8a8a) egg(s,1,y,z+6.4,1.8,1.8,.8,0xd8c08a) elseif kind==1 then egg(s,1,y,z+1.6,3.6,3.6,1.8,0xecc65c) elseif kind==2 then box(s,1,y,z+2,6,5,4,({0x8a3f4e,0x4e6d8a,0x6f8a4e})[j+1])
      elseif kind==3 then egg(s,1,y,z+2.6,2.8,2.8,3,0xb85a3a) limb(s,1,y,z+5,1,y,z+7,.9,.8,0xd8c08a) else for q=0,2 do ball(s,1+q%2*2,y-2+q*2,z+1.4,1.5,0xc8503a) end end
    end end
  end,{foot=10}) end
  fine('root_ledger',36,40,function(s)
    root(s,{{0,0,0,3.4},{1,1,8,2.4},{0,0,17,2}},bark,bark2,5) for i=0,3 do local a=i*1.6 bend(s,{{cos(a)*2,sin(a)*2,2,1.4},{cos(a)*7,sin(a)*7,0,.6}},bark,3) end
    quad(s,{-5,8,17},{-5,-8,17},{5,-8,20},{5,8,20},0x5a3a2a) quad(s,{-4.4,7.4,18},{-4.4,0,18.6},{4.4,0,21.6},{4.4,7.4,21},0xf0e4c4) quad(s,{-4.4,0,18.6},{-4.4,-7.4,18},{4.4,-7.4,21},{4.4,0,21.6},0xe2d3ac)
    for i=0,3 do limb(s,-3+i*2,1.4,19.4+i*.7,-3+i*2,6,19+i*.7,.3,.3,0x6a5a4a) limb(s,-3+i*2,-1.4,19.4+i*.7,-3+i*2,-5,19+i*.7,.3,.3,0x6a5a4a) end
  end,{foot=9})
  -- The last verse: a flat stone that a root holds, with lines of golden light.
  fine('root_song',44,58,function(s)
    box(s,0,0,20,5,22,36,0x8f8a96,0) box(s,0,0,38,5.4,18,4,0xa5a0aa,0)
    for i=0,5 do local w=5+hash(i,2,741)*3 limb(s,3.2,-w,10+i*4.6,3.2,w*.7,10+i*4.6,.55,.55,sap,true) end
    root(s,{{2,13,0,3.6},{3,12,12,3},{4,8,27,2.4},{3,2,39,2},{2,-6,43,1.4},{3,-11,38,.5}},bark,bark2,5) root(s,{{2,-13,0,3},{4,-11,8,2.4},{4,-10,20,1.4},{3,-6,27,.4}},bark,bark2,5)
    for i=0,4 do egg(s,3,8-i*4,38+i*.8,2.6,2,1.2,i%2==0 and moss or 0x92b458) end
  end,{foot=10})

  -- 2. The well ------------------------------------------------------------------------------------
  -- Roots that carry sap. It shines through a crack and drips into a pool.
  for v=1,2 do fine('sap_root_'..v,48,72,function(s)
    egg(s,3,-3,.7,10,9,1.2,sap3,true) egg(s,4,-4,1.2,6.4,5.6,1,sap,true)
    local d=v==1 and 1 or -1
    root(s,{{-9,d*8,0,5},{-6,d*6,14,4.4},{-1,d*1,30,4},{4,-d*5,40,3.2},{8,-d*10,37,2},{10,-d*13,30,.7}},bark,bark2,6) root(s,{{-8,-d*7,0,4},{-6,-d*5,16,3.2},{-3,-d*1,34,2.6},{-5,d*4,48,1.6},{-3,d*8,56,.5}},bark3,bark,6)
    bend(s,{{-3,d*3-2,17,.8},{1.6,d*1-2.6,29,1.5},{5.6,-d*4-2,38,.9}},sap,5,true) bend(s,{{1.8,d*1-3,27,.7},{2,d*1-3.2,18,.9},{2.4,d*1-3.4,9,.5}},sap2,4,true)
    for i=0,3 do ball(s,3+i*.4,-3-i*.2,6+i*5,.9-.1*i,sap2,true) end
  end,{foot=12}) end
  for v=1,2 do fine('sap_drop_'..v,26,14,function(s) for i=0,3 do local a=i*1.7+v local r=2+i*1.7 egg(s,cos(a)*r,sin(a)*r,.4,2.6-i*.4,2.2-i*.3,.8,i%2==0 and sap3 or sap,true) ball(s,cos(a)*r+.6,sin(a)*r-.6,1.2,.5,0xfff6d0,true) end end,{foot=7}) end
  -- The spring: a cup of living roots with golden sap that comes up in the middle.
  big('root_well',function(s)
    local cx,cy=U,-U
    for i=0,13 do
      local a=i*pi*2/14
      local r,h=22+hash(i,1,751)*4,17+hash(i,2,751)*8
      root(s,{{cx+cos(a)*(r+11),cy+sin(a)*(r+11),0,2.2},{cx+cos(a)*(r+3),cy+sin(a)*(r+3),5,4.2},{cx+cos(a+.2)*(r-2),cy+sin(a+.2)*(r-2),h,3.6},{cx+cos(a+.34)*(r-7),cy+sin(a+.34)*(r-7),h+5,1.4}},i%2==0 and bark or 0x7d5c3e,bark2,5)
    end
    egg(s,cx,cy,13,20,20,2.4,sap3,true) egg(s,cx,cy,15,15,15,2.2,sap,true) egg(s,cx+2,cy-2,16.4,9,9,2,sap2,true)
    -- The jet, and roots of the linden that come from above and drink.
    bend(s,{{cx,cy,14,4.4},{cx+1,cy-1,30,2.6},{cx-1,cy+1,42,1.6},{cx,cy,49,.6}},sap2,6,true)
    for i=0,4 do local a=i*2*pi/5+.4 root(s,{{cx+cos(a)*27,cy+sin(a)*27,70,3.6},{cx+cos(a)*20,cy+sin(a)*20,54,3},{cx+cos(a)*13,cy+sin(a)*13,36,2},{cx+cos(a)*8,cy+sin(a)*8,20,.8}},i%2==0 and bark or bark3,bark2,6) end
    for i=0,8 do local a=i*2.4 egg(s,cx+cos(a)*25,cy+sin(a)*25,17+hash(i,3,751)*8,3,2.4,1.6,i%3==0 and 0x9cc060 or moss) end
  end,80)

  -- 3. The eaten hall --------------------------------------------------------------------------------
  for v=1,3 do fine('dead_root_'..v,46,74,function(s)
    local d=v==2 and -1 or 1
    root(s,{{-6,d*5,0,5.4},{-3,d*3,15,4.4},{2,-d*1,32,3.6},{1,-d*5,v==3 and 40 or 50,v==3 and 3.4 or 1.8},{6,-d*8,v==3 and 41 or 60,.6}},dead3,dead,6)
    root(s,{{7,-d*6,0,3.4},{5,-d*3,11,2.6},{3,0,22,1.6}},dead,dead2,5) if v~=2 then root(s,{{0,0,26,2.2},{-5,d*8,36,1.6},{-6,d*13,43,.4}},dead3,dead,5) end
    for i=0,7 do local z=6+i*5 dot(s,2+hash(i,v,761)*3,-3+hash(i,v,762)*3,z,0x3a343a,4,2,2) end
    -- The marks of teeth.
    for i=0,2 do limb(s,1.4,-6+i*2.6,20+i,3.6,-4+i*2.6,25+i,.6,.5,0x6e6466) end
  end,{foot=11}) end
  for v=1,2 do fine('dead_fungus_'..v,44,50,function(s)
    root(s,{{-4,5,0,4.6},{-2,3,13,3.8},{1,-1,26,3},{0,-4,36,.8}},dead3,dead,5)
    for i=0,4 do local z,y=6+i*6,4-i*2.2 local w=5.4-i*.6 egg(s,3.4-i*.3,y-2,z,w,w,1.3,i%2==0 and 0x7ab4e8 or 0x9ccff6,true) egg(s,4.2-i*.3,y-2.6,z+1,w*.6,w*.6,.8,0xe4f6ff,true) end
    for i=0,3 do local a=i*1.8+v ball(s,cos(a)*9,sin(a)*9,1,1.8,0x8ac0ee,true) end
  end,{foot=11}) end
  for v=1,3 do fine('dead_chip_'..v,34,18,function(s) for i=0,5 do local a=hash(i,v,771)*6.28 local r=hash(i,v,772)*9 local x,y=cos(a)*r,sin(a)*r limb(s,x-3,y-1,.8,x+3,y+2,1+hash(i,v,773)*2,1.2,.3,i%3==0 and dead2 or i%3==1 and dead or dead3) end end,{foot=8}) end
  -- A nest of cloth and splinters, where somebody lived.
  fine('root_nest',50,34,function(s)
    for i=0,21 do local a=i*2*pi/22 local r=12+hash(i,1,781)*3 limb(s,cos(a)*r,sin(a)*r,1,cos(a+.5)*r,sin(a+.5)*r,4+hash(i,2,781)*4,1.4,.5,i%3==0 and dead or i%3==1 and dead3 or bark2) end
    egg(s,0,0,1.6,11,11,2,0x5e4a6a) egg(s,2,-3,3,6,4,1.6,0x7a628a) box(s,-3,4,4,7,5,2.4,0x8a3f3a,.4) box(s,-3,4,5.4,6,4.2,.8,0xf0e4c4,.4) egg(s,5,3,3.6,2.4,2.4,2.6,0x4f8a8a)
  end,{foot=12})
  -- A wall of roots in the hall. These ones still live, and the sap in them shows.
  for v=1,3 do fine('nid_wall_'..v,48,74,function(s)
    for i=0,6 do
      local h=hash(i,v,791)
      local x,y=(i%3-1)*8+h*2,(floor(i/3)-1)*8+hash(i,v,792)*2
      local w=(hash(i,v,793)-.5)*10
      root(s,{{x*1.2,y*1.2,0,4.4},{x+w*.4,y,14,3.8},{x-w*.5,y+w*.3,30,3.2},{x+w*.6,y-1,44+h*8,2},{x+w,y-2,54+h*8,.6}},i%3==0 and bark3 or bark,i%2==0 and bark2 or 0xa07c52,5)
    end
    bend(s,{{-9,6,18,1.7},{2,-6,24,2.2},{11,-8,20,1.4}},bark2,5) bend(s,{{-8,9,34,1.6},{1,-3,37,2},{10,-9,32,1.2}},bark,5)
    bend(s,{{5,-7,6,.6},{6,-6,18,1},{4,-6,29,.5}},sap,4,true)
    for i=0,4 do egg(s,(hash(i,v,794)-.5)*18+3,(hash(i,v,795)-.5)*14-4,16+i*8,2.8,2,1.4,i%2==0 and moss or 0x92b458) end
  end,{foot=12}) end
  for v=1,3 do fine('nid_broken_'..v,46,28,function(s)
    for i=0,4 do local a=i*1.3+v local r=4+hash(i,v,801)*5 local x,y=cos(a)*r,sin(a)*r local h=4+hash(i,v,802)*8 limb(s,x,y,0,x*1.1,y*1.1,h,3.6,2.8,bark) for j=0,2 do limb(s,x+cos(j*2)*1.4,y+sin(j*2)*1.4,h,x+cos(j*2)*2,y+sin(j*2)*2,h+2+j,.9,.15,0xe2c592) end end
    for i=0,5 do local a=hash(i,v,803)*6.28 local r=8+hash(i,v,804)*6 local x,y=cos(a)*r,sin(a)*r limb(s,x-4,y,1,x+4,y+2,1.6,1.4,.5,i%2==0 and bark2 or 0xd8b888) end
    egg(s,4,-5,.5,4,3,.6,sap3,true)
  end,{foot=12}) end
  -- A basin of bark below a wound of the great root. Sap fills it, and it burns well.
  for _,lit in ipairs{false,true} do fine(lit and 'sap_bowl_lit' or 'sap_bowl',48,48,function(s)
    for i=0,4 do local a=i*2*pi/5+.3 bend(s,{{cos(a)*13,sin(a)*13,0,1.6},{cos(a)*7,sin(a)*7,6,2.2},{cos(a)*10,sin(a)*10,13,1.6},{cos(a)*14,sin(a)*14,20,.5}},i%2==0 and dead or dead3,4) end
    for i=0,5 do egg(s,0,0,8+i*1.2,6+i*1.3,6+i*1.3,1.2,i%2==0 and bark or bark2) end
    egg(s,0,0,15.6,11,11,1,lit and 0xe0602a or sap3,true) egg(s,1.4,-1.4,16.4,7.6,7.6,.9,lit and 0xffa63a or sap,true) egg(s,2.6,-2.6,17,3.8,3.8,.7,lit and 0xfff0a8 or 0xfff4c4,true)
  end,{foot=12}) end
  -- The great root. It comes down from the linden in the north corner. The upper part lives, and the lower part is white and eaten.
  big('root_great',function(s)
    local cx,cy=1.7*U,-1.7*U
    local function tone(a,b) return function(u) u=max(0,min(1,(u-.18)*1.9)) return mix(a,b,u) end end
    -- The arms spread over the ground.
    local arms={{4.7,.1,8.4},{4.4,1.7,7.6},{3.5,3.1,8.6},{1.9,4.3,7.6},{.2,4.8,8.2},{4.9,-.7,5.6},{-.7,4.9,5.8}}
    for i,a in ipairs(arms) do
      local x,y=a[1]*U,-a[2]*U
      local mx,my=(x+cx)/2,(y+cy)/2
      local lift=20+hash(i,1,811)*12
      root(s,{{cx,cy,74,a[3]+7},{cx+(mx-cx)*.6,cy+(my-cy)*.6,46,a[3]+4},{mx,my,lift,a[3]+1.4},{(mx+x)/2+4,(my+y)/2,lift*.34+3,a[3]*.8},{x,y,1.4,a[3]*.3}},tone(bark2,i%2==0 and dead or dead3),tone(0xa68458,dead2),7)
    end
    -- The trunk of the root, with ribs that twist.
    bend(s,{{cx-14,cy+14,176,27},{cx-8,cy+8,140,26},{cx-2,cy+2,104,25},{cx,cy,72,26},{cx,cy,40,29},{cx,cy,6,32}},function(u) return mix(bark,dead3,max(0,min(1,(u-.42)*3.2))) end,8)
    for i=0,9 do
      local a=i*2*pi/10
      local p={}
      for j=0,7 do local z=172-j*23 local b=a+j*.17 local r=24+max(0,j-4)*3 local o=(z-100)/76*8 if z<100 then o=0 end p[#p+1]={cx-o+cos(b)*r,cy+o+sin(b)*r,z,4.6-(j%2)*.9} end
      bend(s,p,function(u) return mix(i%2==0 and bark2 or 0x7b5b3c,i%2==0 and dead or dead2,max(0,min(1,(u-.4)*3))) end,5)
    end
    -- The wound: a deep hole with teeth marks, and sap that runs out of it.
    local wx,wy=cx+19,cy-19
    egg(s,wx,wy,52,15,15,25,0x241a1c) egg(s,wx+5,wy-5,52,11.5,11.5,20,0x3a2418) egg(s,wx+9,wy-9,49,8,8,14,sap3,true) egg(s,wx+12,wy-12,47,5.4,5.4,9.6,sap,true) egg(s,wx+14.4,wy-14.4,46,2.8,2.8,5.4,sap2,true)
    for i=0,13 do
      local a=i*2*pi/14
      local r=1+.12*sin(i*5)
      local x,y,z=wx+7+cos(a)*13*r,wy-7+cos(a)*13*r,52+sin(a)*25*r
      limb(s,x,y,z,x-cos(a)*5+3,y-cos(a)*5-3,z-sin(a)*7,2.6,.3,i%2==0 and dead2 or dead)
    end
-- One broad stream, three thin threads and two drops that stop on their way.
    for i,q in ipairs{{-8,.8,35,4},{-3.4,1.2,31,4},{1.4,2.5,36,3},{5.2,.9,30,4},{9.6,.8,37,17},{-11.6,.7,38,21}} do
      local d,r,z0,z1=q[1],q[2],q[3],q[4]
      local k=(33-z1)/29
      bend(s,{{wx+11+d*.7,wy-11+d*.7,z0,r},{wx+12.5+d*.8+sin(i*3)*1.2,wy-12.5+d*.7,(z0+z1)/2+4,r*.8},{wx+11+8*k+d*.95,wy-11-8*k+d*.95,z1,r*(z1>10 and 1.5 or 1.1)}},i%3==0 and sap or sap2,5,true)
    end
    -- The two threads that fill the basins.
    egg(s,wx+20,wy-20,1,13,13,1.6,sap3,true) egg(s,wx+21,wy-21,1.8,8,8,1.2,sap,true)
    for i=0,16 do local h=hash(i,5,811) local a=hash(i,6,811)*2*pi local z=96+h*74 local r=27 local o=(z-100)/76*8 egg(s,cx-max(0,o)+cos(a)*r,cy+max(0,o)+sin(a)*r,z,5,4,2.6,i%3==0 and 0x92b458 or moss) end
  end,150)

  -- The land ------------------------------------------------------------------------------------------
  -- Two dead trees lean together and hold a rock on ropes. The rock itself is a picture of its own.
  big('rock_frame',function(s)
    local cx,cy=1.5*U,-1.5*U
    local w1,w2,w3=0x5f5346,0x7d6d5a,0x453b34
    for d=-1,1,2 do
      local x,y=cx+d*U*1.05,cy+d*U*1.05
      root(s,{{x,y,0,5.6},{x-d*2,y-d*2,30,4.6},{x-d*7,y-d*7,62,3.8},{cx+d*2,cy+d*2,92,2.6},{cx-d*9,cy-d*9,98,1}},w1,w2,7)
      for i=0,4 do local a=i*1.3+d bend(s,{{x,y,5,2.6},{x+cos(a)*8,y+sin(a)*8,2,1.8},{x+cos(a)*15,y+sin(a)*15,0,.6}},i%2==0 and w1 or w3,3) end
      bend(s,{{x-d*4,y-d*4,46,1.8},{x+d*5,y+d*3,56,1.2},{x+d*8,y+d*8,66,.4}},w3,4)
      egg(s,x-d*1,y-d*1-3,20,4,3,1.8,moss)
    end
    limb(s,cx-11,cy-11,90,cx+11,cy+11,90,2.8,2.8,w2) for i=-1,1 do for j=0,2 do egg(s,cx+i*7,cy+i*7,87+j*2.6,3.3,3.3,.9,rope) end end
  end)
  -- The rock, its rope and what stays after the fall.
  fine('root_rock',58,64,function(s)
    for i=0,13 do local a=i*2.4 local z=15+13*sin(i*1.7) local r=13*sqrt(max(.1,1-((z-15)/19)^2)) box(s,cos(a)*r*.55,sin(a)*r*.55,z,13,12,12,i%3==0 and rock3 or i%3==1 and rock or rock2,a) end
    egg(s,3,-3,27,9,9,3,moss) egg(s,6,-6,28,5,4,2,0x92b458)
    for i=0,15 do local a=i*pi/8 limb(s,cos(a)*16.6,sin(a)*16.6,15,cos(a+pi/8)*16.6,sin(a+pi/8)*16.6,15,1,1,rope) end
    for i=0,3 do local a=i*pi/2+.6 bend(s,{{cos(a)*16,sin(a)*16,14,1},{cos(a)*11,sin(a)*11,29,1},{0,0,37,1.1}},rope,4) end
    limb(s,0,0,36,0,0,43,1.5,1.2,rope)
  end,{foot=14})
  for _,name in ipairs{'rope_post','rope_loose'} do fine(name,34,50,function(s)
    limb(s,0,0,0,0,0,30,3.6,3,0x6d5a48) egg(s,0,0,30.6,3.4,3.4,1.2,0x94806a)
    for i=0,3 do local a=i*1.7 limb(s,cos(a)*3,sin(a)*3,2,cos(a)*8,sin(a)*8,0,1.6,.8,0x5a4a3c) end
    limb(s,-3.4,3,24,3.4,-3,24,1,1,0x4a3a2e)
    if name=='rope_post' then
      for i=0,6 do egg(s,0,0,14+i*1.9,4.6,4.6,1,i%2==0 and rope or 0xa98650) end
      bend(s,{{3,-3,18,1},{7,-7,10,.9},{4,-9,3,1},{-3,-8,2,.9}},rope,5)
    else
      -- The rope is gone. One turn of it and its cut end stay.
      egg(s,0,0,15,4.6,4.6,1,rope) bend(s,{{3,-3,15,1},{6,-7,9,.9},{9,-8,2,.8}},rope,4) for i=0,4 do limb(s,2+i*2.2,-9+i*.6,.8,5+i*2,-11+i*1.4,.8,.8,.8,i%2==0 and rope or 0xa98650) end
    end
  end,{foot=9}) end
  -- A piece of the rope that holds a rock.
  fine('rope_line',8,18,function(s) limb(s,0,0,0,0,0,15,1.1,1.1,rope) for i=0,4 do limb(s,.8,-.9,i*3,.8,.9,i*3+1.6,.5,.5,0xa98650) end end,{foot=1})
  -- The barrel of the valley with wine in it. The lid leans on its side.
  fine('tub_wine',54,62,function(s)
    for i=0,15 do local a=i*pi/8 local x,y=cos(a),sin(a) local c=i%2==0 and 0x8d6239 or 0x9c7044 limb(s,x*8.6,y*8.6,1,x*10.6,y*10.6,14,2.3,2.4,c) limb(s,x*10.6,y*10.6,14,x*8.8,y*8.8,28,2.4,2.2,c) end
    for _,z in ipairs{4,12,17,25} do local r=(z==12 or z==17) and 13 or 11.4 for i=0,31 do local a=i*pi/16 limb(s,cos(a)*r,sin(a)*r,z,cos(a+pi/16)*r,sin(a+pi/16)*r,z,.75,.75,rope) end end
    egg(s,0,0,28.2,9.8,9.8,1.2,0x5e1024) egg(s,0,0,29.2,8.4,8.4,.8,0xa82444,true) egg(s,2,-2,29.8,4.4,3.6,.5,0xe06a80,true) egg(s,3.4,-3,30.1,1.6,1.2,.3,0xffd8dc,true)
    for i=-3,3 do local h=sqrt(max(1,11-abs(i)^2)) limb(s,10+h*.2,-10+i*2.6,4,14,-8+i*2.6,18-abs(i)*2,1.4,1.4,i%2==0 and 0xa87a4a or 0x956a3e) end
  end,{foot=13})
  -- The seed in the garden: a sprout, a young tree on the second day, and a small linden with a lantern on the third.
  local pale,pale2,leaf,leaf2,gold=0xcfc8b4,0xebe6d6,0x7fae4a,0xa8cf62,0xf0cf62
  local function ring(s,r,n) for i=0,n-1 do local a=i*2*pi/n local q=1.4+hash(i,3,821)*.8 egg(s,cos(a)*r,sin(a)*r,.8,q,q,q*.7,i%2==0 and 0xd2cdc0 or 0xece8dc) end end
  fine('garden_sprout',30,28,function(s) ring(s,8,9) egg(s,0,0,.7,5.4,5.4,1.2,0x5e4632) bend(s,{{0,0,0,.9},{.6,0,5,.8},{0,0,10,.5}},0x8fb85a,4) for d=-1,1,2 do egg(s,0,d*3,11,2,3.2,.9,d<0 and leaf2 or leaf) end ball(s,0,0,11.6,.9,gold,true) end,{foot=9})
  local function tree(name,w,h,z,n,lit)
    fine(name,w,h,function(s)
      ring(s,lit and 13 or 10,lit and 14 or 11)
      root(s,{{0,0,0,lit and 4.4 or 2.6},{.8,-.6,z*.3,lit and 3.2 or 1.8},{-.6,.6,z*.62,lit and 2.6 or 1.4},{0,0,z*.9,lit and 1.6 or .8}},pale,pale2,6)
      for i=0,3 do local a=i*pi/2+.5 bend(s,{{0,0,3,lit and 2 or 1.2},{cos(a)*(lit and 8 or 5),sin(a)*(lit and 8 or 5),0,.5}},pale,3) end
      for i=0,(lit and 4 or 2) do local a=i*2.1 bend(s,{{0,0,z*.5+i*2,1.3},{cos(a)*z*.2,sin(a)*z*.2,z*.72+i*2,1},{cos(a)*z*.3,sin(a)*z*.3,z*.86+i*2,.4}},pale,4) end
      for i=0,n-1 do
        local u=(i+.5)/n
        local a=i*2.39996
        local e=sin(u*pi)^.6
        local x,y,q=cos(a)*e*z*.4,sin(a)*e*z*.4,z*.66+u*z*.56
        local c=hash(i,1,822)
        egg(s,x,y,q,3.2+c*1.6,3.2+hash(i,2,822)*1.6,2.4,c<.2 and gold or c<.55 and leaf2 or c<.86 and leaf or 0x5f8f3c)
      end
      if lit then
        for i=0,15 do local a=i*2.4 local e=.36+.1*hash(i,4,822) ball(s,cos(a)*z*e,sin(a)*z*e,z*(.74+.4*hash(i,5,822)),1.1,i%3==0 and 0xfff6d8 or 0xffe08a,true) end
        limb(s,13,-9,z*.74,13,-9,z*.56,.35,.35,0x8a7a58) egg(s,13,-9,z*.5,2.4,2.4,3,0xffe08a,true) egg(s,13,-9,z*.55,2.6,2.6,.8,0x8a7a58)
      end
    end,{foot=lit and 16 or 12})
  end
  tree('garden_linden1',44,60,32,46,false)
  tree('garden_linden',76,104,56,118,true)
  -- What the scene draws on top: a blossom of the great linden in two sizes, a drop of sap, and the sign above a place that a blow opens.
  fine('root_bloom_1',14,14,function(s) S.face(s,0) for i=0,4 do local a=i*1.2566 egg(s,.4,cos(a)*2.6,sin(a)*2.6,.8,1.8,1.8,i%2==0 and 0xfff8e4 or 0xffe9b0) end ball(s,1.4,0,0,1.3,gold,true) end,{foot=7})
  -- A bunch of four flowers.
  fine('root_bloom_2',30,24,function(s) S.face(s,0) for n,c in ipairs{{-6,1.5,1.7},{1,4.5,1.6},{6.6,-.6,1.8},{-.6,-4,1.6}} do for i=0,4 do local a=i*1.2566+n egg(s,.4,c[1]+cos(a)*c[3]*1.35,c[2]+sin(a)*c[3]*1.35,.8,c[3],c[3],i%2==0 and 0xffffff or 0xffeec0) end ball(s,1.4,c[1],c[2],1.1,gold,true) end end,{foot=12})
  fine('root_leaflet',12,10,function(s) S.face(s,0) egg(s,0,0,0,.6,3.4,1.7,0x9ad060) limb(s,.5,-3.2,-.4,.5,3,.4,.35,.2,0xd8f0a0) end,{foot=5})
  -- Strings of sap that hold the feet of somebody.
  fine('sap_bind',44,30,function(s)
    S.face(s,0)
    egg(s,0,0,-9,.6,14,3.4,0xe08a20,true) egg(s,.3,0,-9,.6,11,2.4,0xffc24e,true)
    for i=0,6 do local y=-11+i*3.6 local h=5+(i*5)%4*1.5 bend(s,{{.6,y,-9,1.5},{.8,y*.72,-9+h*.45,.75},{1,y*.34,-9+h,.8}},i%2==0 and 0xffd46a or 0xf0a030,4,true) end
    for i=0,3 do ball(s,1.4,-8+i*5.2,-9.6+i%2*1.6,1,0xfff0b8,true) end
  end,{foot=9})
  -- The bark boat: a long shell with its ends turned up. It has eight directions, and the scene mirrors half of them.
  for a=0,4 do fine('bark_boat_'..a,64,50,function(s)
    S.face(s,ISO+a*pi/4-pi/2)
    for i=0,16 do
      local u=i/16
      local x=(u-.5)*36
      local w=8.4*sin(min(1,max(0,u*.92+.04))*pi)^.55
      local z=3+((u-.5)*2)^4*10
      for j=-3,3 do local v=j/3 egg(s,x,v*w,z+v*v*4.4,1.9,2,1.3,abs(j)==3 and bark2 or (i+j)%3==0 and 0x7a5a3c or bark) end
    end
    for d=-1,1 do local x=d*8 limb(s,x,-6.4,8,x,6.4,8,1.1,1.1,0xa07c52) end
    limb(s,17,0,15,20,0,20,1.4,.5,bark2) egg(s,20,0,20,1.6,1.6,1.6,moss)
    limb(s,-15,0,13,-15,0,23,.6,.5,bark3) egg(s,-15,0,24,2.4,2.4,2.8,sap,true) egg(s,-14.4,-.6,24.4,1.3,1.3,1.6,0xfff4c4,true)
  end,{foot=15}) end

  -- Icons -----------------------------------------------------------------------------------------------
  icon('rootwood_plate',function(s)
    S.face(s,math.rad(20))
    egg(s,0,0,0,3.6,6,7,dead3) for d=-1,1,2 do bend(s,{{2,d*1,-6,1.6},{3.4,d*3,-1,2},{3,d*4.4,4,1.8},{1,d*6.6,6.4,.8}},d<0 and dead2 or dead,4) egg(s,0,d*7,5,2.6,2.8,2.6,dead) bend(s,{{0,d*7,6,1.2},{0,d*9.4,8.6,.8},{0,d*9,11,.2}},dead2,3) end
    bend(s,{{3.8,0,-6,.5},{4.6,0,-1,1},{4,0,5,.5}},sap,4,true) for i=0,2 do limb(s,4,-3.4,-3+i*3,4,3.4,-3+i*3,.5,.4,dead3) end egg(s,3.4,2.6,5.4,1.6,1.2,1,0x92b458)
  end,{grain=831})
  icon('linden_seed',function(s) S.face(s,0) egg(s,0,0,-1.4,3.8,4.2,5,0x9a7240) egg(s,1.4,-1,-.4,2.6,2.6,3.4,0xc49a5c) bend(s,{{2,0,-5,.5},{3.6,.6,-1,.9},{2.4,.4,3,.5}},sap2,4,true) limb(s,0,0,3,0,.6,7,.8,.6,0x8fb85a) egg(s,0,-2.6,8,1,3,1.4,leaf2) egg(s,0,3.4,8.4,1,2.6,1.2,leaf) end,{grain=832})
  icon('nid_tooth',function(s) S.face(s,0) bend(s,{{0,-4.4,7,3.4},{0,-4,1,3},{0,-1,-5,2},{0,5,-9,.3}},0xf1e6c8,6) for i=0,2 do limb(s,3,-7+i*3.4,2+i*1.6,3.4,-1+i*3.6,-1.4+i*1.8,1,.2,i==1 and 0x8a6a48 or dead2) end end,{grain=833})
  icon('hydra_gall',function(s) S.face(s,0) egg(s,0,0,-1.6,4,5,5.4,0x5f8a2e) egg(s,1.6,-1.2,-.4,2.8,3,3.4,0xa8dc4a,true) ball(s,3,-2,1.6,1,0xf4ffc8,true) bend(s,{{0,0,3,1.6},{0,1.4,6,1.2},{0,.6,9,.8}},0x7a2a34,3) end,{grain=834})
  icon('golden_scale',function(s) S.face(s,math.rad(300)) for i=0,9 do local u=i/9 local w=(sin((u*.86+.12)*pi))^.7*6 limb(s,0,-w,6-u*12.5,0,w,6-u*12.5,1.1,1.1,i<2 and 0xfff4c0 or mix(0xffd860,0xa86a14,u)) end limb(s,1.6,0,5.4,1.6,0,-6,.6,.2,0xfff8d8) ball(s,1.4,0,1,1.5,0x9af06a,true) bend(s,{{0,-3,7,.5},{0,0,10,.5},{0,3,7,.5}},0x8a5a34,3) end,{grain=835})
end
