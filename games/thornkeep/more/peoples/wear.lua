-- The clothes, the hats, the hair and the weapons of the elves, the pirates and the Ashkai. clothes.lua and arms.lua explain the pens.
-- No shop sells these pieces and no person of another people wears them, so they are not in the lists of the forms and the weapons.
return function(K)
  local Clothes,Arms,Rig=K.Clothes,K.Arms,K.Rig
  local sin,cos,pi,max,min,abs=math.sin,math.cos,math.pi,math.max,math.min,math.abs
  local TAU=2*pi
  local SHEEN=Rig.SHEEN
  local hide,gold,linen=0x4a2c20,0xf0b93a,0xe8dfc8
  local function form(part,name,draw,o)
    Clothes.form(part,name,draw,o)
    local l=Clothes.order[part]
    if l[#l]==name then l[#l]=nil end
  end
  local function weapon(name,style,tip,line,draw,o)
    Arms.weapon(name,style,tip,line,draw,o)
    local l=Arms.order
    if l[#l]==name then l[#l]=nil end
  end
  -- A leaf on the node in work: from its stem at a over the middle b to its tip d. wide is a list with the way to its side.
  -- It has a light half and a dark half.
  local function leaf(p,a,b,d,wide,c1,c2,bias)
    local x,y,z=wide[1],wide[2],wide[3]
    p.flat({a[1],a[2],a[3],b[1]+x,b[2]+y,b[3]+z,d[1],d[2],d[3]},c1,bias or .5)
    p.flat({a[1],a[2],a[3],d[1],d[2],d[3],b[1]-x,b[2]-y,b[3]-z},c2 or c1,bias or .5)
  end
  K.leaf=leaf

  -- The elves --------------------------------------------------------------------------
  -- Wide sleeves hang from the lower arms. The cloth falls straight down when an arm goes up.
  local function sleeves(p,long,c,f)
    local L=p.s.m.arm
    p.pair(function(_,i)
      local a=p.tail{node=p.FORE+i,x=L*.2,y=0,z=0,len=long*.55,links=1,lift=.7}
      local b=p.tail{node=p.HAND+i,x=-.6,y=0,z=0,len=long,links=1,lift=.7}
      p.cloth(p.s,{L*.16,0,0,p.FORE+i},{-.5,0,0,p.HAND+i},{0,0,0,b+1},{0,0,0,a+1},c,p.W.fold1+p.W.wide,f,.3)
    end)
  end
  form('body','elfgown',function(p)
    -- A narrow gown with a long hem, a low belt and wide sleeves.
    local o,W=p.s.o,p.W
    p.skirt{r=3.25,z=2.4,rows={{.46,4.3},{1.02,6.9}},w=W.fold2+(o.weave and W[o.weave] or 0),e=W.wide}
    p.body(p.HIP) p.orb(0,0,2.8,3,3.4,1.5,p.c) p.orb(.15,0,1.5,3.45,3.95,.5,p.f) p.stud(3.7,0,1.5,o.gem or p.e,2,2)
    p.band({node=p.HIP,x=3.6*p.s.m.w/.88,y=0,z=1.1,len=8.6,links=2},.85,W.fold1,W.tips,p.f,p.f)
    p.body(p.CHEST)
    p.orb(.5,0,.75,2.7,2.9,1.5,o.skin)
    for y=-1,1,2 do p.bar(1.6,y*3,1.3,3.5,0,-2.2,.55,.45,p.f) end
    p.pair(function(_,i) p.on(p.ARM+i) p.orb(.4,0,0,2,1.95,1.95,p.c) end)
    if not o.short then sleeves(p,6.4,p.c,p.f) end
  end,{c=0x8fb8a0,f=0xe8c868,long=true,base=function(c,_,o) return {shirt=c,sleeve=c,fore=o.short and o.skin or c,neck=o.skin} end})
  form('body','elftunic',function(p)
    -- A tunic that closes on one side. Its hem is long behind and ends in points.
    local W=p.W
    p.skirt{r=3.6,z=2,from=.35,half=3,rows={{.34,4.6},{.66,5.8}},w=W.fold1,e=W.tips,seam=true}
    p.belt(hide,nil,2.2) p.body(p.HIP) leaf(p,{4,0,3.4},{4.3,0,2.1},{4.1,0,.4},{0,1.2,0},p.f,p.f)
    p.body(p.CHEST)
    p.bar(2.2,2,1.6,3.75,.2,-2,.5,.45,p.f) p.bar(3.75,.2,-2,3.4,-1.6,-6,.45,.45,p.f)
    p.orb(.2,0,1.9,2.4,2.7,.7,p.f)
    p.cuff(.6,.9,1.55,1.8,p.d,p.f)
  end,{c=0x4f8a4a,f=0xe8d08a,base=function(c,_,o) return {shirt=c,sleeve=o.sleeve or c,fore=o.sleeve or c} end})
  form('body','leafmail',function(p)
    -- Plates in the form of leaves on dark cloth. Each one has a light edge.
    local o,W=p.s.o,p.W
    p.skirt{r=3.7,z=2.1,half=3,rows={{.44,5.2}},w=W.fold1+W.leaf,e=W.tips}
    p.belt(hide,gold,2.3)
    p.body(p.CHEST)
    for i=-1,1 do
      local a=i*.74
      local x,y=cos(a),sin(a)
      p.flat({x*2.6-y*1.5,y*3.4+x*2,1.5,x*2.6+y*1.5,y*3.4-x*2,1.5,x*4.25,y*5.1,-6},i==0 and p.e or p.c,.5,SHEEN)
    end
    for y=-1,1,2 do p.flat({2.7,y*.5,.8,3.9,y*2.6,-2.4,3.8,y*1.1,-6.4},p.f,.7,SHEEN) end
    if not (o.mantle or o.cloak) then for i=-1,1 do local a=pi+i*.74 local x,y=cos(a),sin(a) p.flat({x*2.6-y*1.5,y*3.4+x*2,1.5,x*2.6+y*1.5,y*3.4-x*2,1.5,x*4.25,y*5.1,-6},p.c,.5,SHEEN) end end
    p.pair(function(y,i)
      p.on(p.ARM+i)
      p.orb(.3,0,0,2.3,2.35,2.35,p.c)
      leaf(p,{-1.4,y*1.2,0},{1.6,y*2.7,0},{5.2,y*2.4,0},{0,0,2.1},p.e,p.c,.7)
    end)
    p.cuff(.2,.86,1.75,1.6,p.c,p.f)
  end,{c=0xa8c4b0,f=0xe8c868,base=function(_,_,o) return {shirt=o.under or 0x2f5a44,sleeve=o.under or 0x2f5a44,fore=o.under or 0x2f5a44} end})
  form('feet','softboots',function(p)
    p.pair(function(_,i)
      if not p.s.m.robe then p.bond(p.s,p.SHIN+i,0,0,-1.6,p.FOOT+i,0,0,.4,1.7,1.35,p.c) p.s.node=p.SHIN+i p.egg(p.s,.1,0,-1.4,1.95,1.9,.9,p.f) end
      p.s.node=p.FOOT+i
      p.limb(p.s,.2,0,-.5,3.5,0,-.7,1.35,.5,p.c)
    end)
  end,{c=0x6a4a30,f=0x8a6a44,base=function(c,_,o) return {boots=o.legs or c,shin=o.legs or c} end})
  form('head','leafhelm',function(p)
    -- A narrow helm with a high leaf on it, and a leaf over each cheek. The ears are free.
    p.head()
    p.orb(-.45,0,1.5,3.05,2.85,2.55,p.c)
    leaf(p,{2.7,0,1.4},{.6,0,5},{-5.6,0,8.2},{0,.95,0},p.f,p.e,.6)
    leaf(p,{2.4,0,2},{-1.6,0,4.6},{-4.4,0,4.4},{0,1.3,0},p.c,p.d,.4)
    p.bar(2.55,-1.5,1.35,2.9,0,1.75,.45,.5,p.f) p.bar(2.55,1.5,1.35,2.9,0,1.75,.45,.5,p.f)
    for y=-1,1,2 do p.flat({1.6,y*2.5,1.6,-.2,y*2.95,1.2,1.7,y*2.05,-2.5},y>0 and p.e or p.c,.5,SHEEN) end
  end,{c=0xb8d0c0,f=0xe8c868,hair='low',up=4})
  form('head','branchcrown',function(p)
    -- A ring of silver twigs. Leaves grow on their ends.
    p.head()
    local g=p.s.o.leaves or 0x8fc06a
    p.orb(-.4,0,1.9,3.4,3.3,.55,p.c)
    for i=-2,2 do
      local a=i*.62
      local x,y,h=cos(a)*3.1-.4,sin(a)*3.1,({5.4,7.2,8.6,7.2,5.4})[i+3]
      local u,v=x*1.12-.6*(1-abs(i)*.3),y*1.35
      p.bar(x,y,2.1,u,v,h,.62,.22,p.c)
      if i~=0 then local q=i>0 and 1 or -1 p.bar((x+u)/2,(y+v)/2+q*.3,h*.66,(x+u)/2,(y+v)/2+q*2.3,h*.9,.95,.12,g) end
    end
    p.orb(2.95,0,2.3,.65,.8,1,p.s.o.gem or 0x9af4c4,true)
  end,{c=0xe4ecf4,f=0x8fc06a,hair='full',up=5})
  form('head','leafband',function(p)
    -- A thin band with a leaf at each side.
    p.head()
    p.orb(-.45,0,2.05,3.42,3.3,.5,p.c)
    for y=-1,1,2 do p.bar(1,y*3,2.3,-1,y*3.5,3.2,.9,1.05,p.f) p.bar(-1,y*3.5,3.2,-3.6,y*3.9,4.6,1.05,.12,p.f) end
    -- A rider has no room for the stone. The limit of the shapes counts each one.
    if not p.s.o.mount then p.stud(2.9,0,2.2,p.s.o.gem or p.e,2,2) end
  end,{c=0xe8c868,f=0x8fc06a,hair='full',up=2})

  -- The hair of the elves is long and smooth. It hangs behind the ears and swings in one piece.
  local cuts=Clothes.cuts
  local function sheet(p,o,y,long,wide,n)
    local s,k=p.s,p.s.m.brow
    local a,dark=p.strand(o.hair),p.strand(p.shade(o.hair,.22))
    local first=#s.limbs
    n=n or 3
    for j=1,n do
      local v=n==1 and 0 or (j-1)/(n-1)*2-1
      p.rope({node=p.HEAD,x=(-2.2+.25*v*v)*k,y=y+v*1.9*wide*k,z=(.2-.5*v*v)*k,len=(long-1.6*v*v)*k,links=3,lift=.75,off=.3},{1.9*k,2.05*k*wide,1.6*k*wide,.35*k},a)
    end
    K.join(s,first)
    if o.streak then p.rope({node=p.HEAD,x=-3.2*k,y=y,z=.6*k,len=(long-2.4)*k,links=2,lift=.75,off=.36},{1.1*k,1.05*k,.3*k},p.strand(o.streak)) end
    return a,dark
  end
  -- The hair lies close to the head and parts above the brow.
  local function crown(p,o,y,mode)
    local s,k=p.s,p.s.m.brow
    local a,b=p.strand(o.hair),p.strand(p.light(o.hair,.16))
    s.node=p.HEAD
    if mode~='front' then
      if mode=='full' then
        p.egg(s,-.75*k,y,1.25*k,2.95*k,2.85*k,2.6*k,a)
        for j=-1,1,2 do p.limb(s,1.9*k,y+j*.75*k,2.55*k,-.5*k,y+j*2.55*k,1.1*k,.85*k,.8*k,b) end
      else p.egg(s,-1*k,y,.2*k,2.7*k,2.85*k,2.3*k,a) end
    end
    return a,b,k
  end
  local function lock(p,o,y,j,x,z,len,r,col)
    local k=p.s.m.brow
    p.rope({node=p.HEAD,x=x*k,y=y+j*k,z=z*k,len=len*k,links=2,lift=.5},{r*k,r*.95*k,.25*k},col)
  end
  function cuts.flow(p,o,y,mode)
    local a,b=crown(p,o,y,mode)
    if mode=='front' then for j=-1,1,2 do lock(p,o,y,j*2.5,1.4,.4,9,.8,a) end return end
    sheet(p,o,y,o.long==true and 13 or tonumber(o.long) or 13,1)
    for j=-1,1,2 do lock(p,o,y,j*2.55,.9,.5,6.5,.62,b) end
  end
  -- Two thin braids go from the brow to the back of the head, above the long hair.
  function cuts.half(p,o,y,mode)
    local a,b,k=crown(p,o,y,mode)
    if mode=='front' then for j=-1,1,2 do lock(p,o,y,j*2.5,1.4,.4,9,.8,a) end return end
    sheet(p,o,y,tonumber(o.long) or 13,1)
    if mode=='full' then
      p.s.node=p.HEAD
      for j=-1,1,2 do p.limb(p.s,1.5*k,y+j*2.1*k,2.1*k,-3*k,y+j*.8*k,1.2*k,.55*k,.6*k,p.strand(p.shade(o.hair,.2))) end
      p.egg(p.s,-3.5*k,y,1*k,.9*k,1.1*k,1*k,o.ribbon or 0xe8c868)
      p.rope({node=p.HEAD,x=-3.7*k,y=y,z=.6*k,len=8*k,links=2,lift=.8,off=.4},{.7*k,.75*k,.3*k},b)
    end
  end
  -- A high tail for those who work and fight.
  function cuts.knot(p,o,y,mode)
    local a,b,k=crown(p,o,y,mode)
    if mode=='front' then return cuts.flow(p,o,y,mode) end
    p.s.node=p.HEAD
    if mode=='full' then p.egg(p.s,-2.9*k,y,2.7*k,1*k,1*k,1*k,o.ribbon or 0xe8c868) end
    p.rope({node=p.HEAD,x=-3.6*k,y=y,z=(mode=='full' and 2.9 or .4)*k,len=(tonumber(o.long) or 13)*k,links=3,lift=1.1,off=.42},{1*k,1.75*k,1.5*k,.3*k},a)
    for j=-1,1,2 do lock(p,o,y,j*2.4,1.1,.8,4.6,.5,b) end
  end
  -- One thick braid lies over the left shoulder. Leaves hold it.
  function cuts.plait(p,o,y,mode)
    local a,b,k=crown(p,o,y,mode)
    local s=p.s
    local dark=p.strand(p.shade(o.hair,.2))
    if mode~='front' then s.node=p.HEAD p.egg(s,-2*k,y,-.8*k,1.6*k,2.6*k,2*k,a) p.limb(s,-2.2*k,y+.6*k,-1.8*k,-.2*k,y+2.9*k,-2.4*k,1.35*k,1.2*k,b) end
    local n=p.tail{node=p.CHEST,x=2.2*s.m.w,y=3.5*s.m.w,z=.6,len=8.5,links=3,lift=.4}
    p.bond(s,p.HEAD,-.6*k,y+2.8*k,-2.3*k,n,0,0,0,1.3*k,1.25*k,b)
    for i=0,2 do p.bond(s,n+i,0,0,0,n+i+1,0,0,.5,(1.35-i*.12)*k,(1.15-i*.14)*k,i%2==0 and a or dark) end
    p.bond(s,n+3,0,0,.2,n+3,0,0,-1.8,.95*k,.25*k,a)
    s.node=n+3 p.egg(s,0,0,.5,.95*k,.95*k,.5*k,o.ribbon or 0xe8c868)
  end

  -- The bow of the elves is taller than those of other people. Its limbs bend with the string, so the plan of the elves moves their nodes.
  -- Here is only the grip, with a leaf before the hand.
  weapon('elf_bow','bow',12,{2.4,-10,2.4,10},function(p)
    p.bar(1.4,-2.2,1.4,2.2,1.1,1.1,hide) p.both(1.4,1.9,1.9,3.1,1.35,1.2,p.f)
  end,{stuff=0xb8874a})
  -- A living branch that grows around a light.
  weapon('elf_staff','staff',18.5,{11,0,17,0},function(p)
    local w=0xd8c49a
    p.rod(-11,7,.8,.85,w) p.bar(7,0,12,2.6,.85,.8,w) p.bar(12,2.6,17,2.2,.8,.65,w) p.bar(17,2.2,18.8,-.8,.65,.5,w) p.bar(18.8,-.8,16.4,-2.6,.5,.25,w)
    p.gem(14.6,0,1.5)
    p.bar(8.5,.6,11.4,-2.2,.9,.12,0x7ab85a) p.bar(16.6,2.4,20.6,4.6,1,.12,0x9ad06a) p.bar(3,.4,5.2,2.8,.8,.12,0x7ab85a)
    p.ring(-1.6,1.2,.5,p.f) p.ring(1.8,1.2,.5,p.f)
  end,{runes=true})
  -- A blade in the form of a leaf, with one long curve and a hilt of pale wood.
  weapon('leaf_blade','sword',21.5,{4,-.4,17,.6},function(p)
    p.sabre(.75,{2.4,.7,0,-.9,7,1,-.2,-1.9,14.5,1.7,.1,-1.5,21.5,2.8})
    p.bar(3.4,.3,14.6,1,.36,.22,p.d) p.bar(5,-.5,12,-.4,.3,.24,p.f,true)
    p.bar(1.9,.3,3.2,2.7,.8,.2,p.f) p.bar(1.9,-.3,.4,-2.7,.8,.2,p.f) p.ring(1.7,1.35,.7,p.f)
    p.grip(-4.6,1,.8,0xe8dcc0,1) p.bar(-4.8,0,-6.6,-.8,.95,.2,p.f)
  end,{streak=0xd8ffe4})

  -- The pirates ------------------------------------------------------------------------
  form('body','seashirt',function(p)
    -- A loose shirt with bands. It is open at the neck, and its sleeves are short.
    local o=p.s.o
    p.body(p.CHEST) p.orb(1.15,0,.55,2.6,2.2,1.9,o.skin)
    for i=0,2 do p.orb(0,0,-.9-i*2.3,({3.95,3.9,3.6})[i+1],({5.25,5.05,4.5})[i+1],.6,p.f) end
    p.body(p.HIP) p.orb(0,0,2.9,3.3,3.9,.55,p.f)
    p.pair(function(_,i) p.on(p.ARM+i) p.orb(p.s.m.arm*.45,0,0,.6,2.1,2.1,p.f) p.orb(p.s.m.arm*.86,0,0,.75,2.25,2.25,p.c) end)
  end,{c=0xf0ead8,f=0xb8323a,base=function(c,_,o) return {shirt=c,sleeve=c,fore=o.skin} end})
  form('body','openvest',function(p)
    -- A short vest that is open in front. The arms are bare.
    local W=p.W
    p.body(p.CHEST)
    p.orb(-.9,0,-1.2,3.5,5.3,4.6,p.c)
    for y=-1,1,2 do
      p.pane({2.7,y>0 and 1.7 or -4.4,1.6,2.7,y>0 and 4.4 or -1.7,1.6,3.6,y>0 and 4.7 or -2.3,-6.8,3.6,y>0 and 2.3 or -4.7,-6.8},p.c,W.hem+(y>0 and W.right or W.left),p.f,.9)
      p.bar(2.8,y*1.6,1.5,3.95,y*2.2,-6.8,.45,.45,p.f)
    end
  end,{c=0x7a3a2a,f=0xe0b04a,base=function(_,_,o) return {shirt=o.shirt or o.skin,sleeve=o.sleeve or o.skin,fore=o.skin} end})
  form('body','captaincoat',function(p)
    -- The coat of a captain. It is long and wide, with a high collar, broad lapels, gold lace and cuffs as wide as a cup.
    local o,W=p.s.o,p.W
    p.skirt{r=3.8,z=2.4,half=3,rows={{.42,5.8},{.98,8}},from=.42,seam=true,e=W.hem}
    p.body(p.CHEST) p.orb(1.1,0,-2.6,2.7,2.2,4.4,o.shirt or linen) p.orb(1.2,0,1.4,2.2,1.8,1,o.skin)
    p.collar(1.05,TAU-1.05,3,.6,3,2.9,4,p.c,W.hem,p.f)
    for y=-1,1,2 do
      p.bar(3,y*2.6,1,4,y*1.3,-6.4,.6,.5,p.f)
      if not o.plain then p.orb(-.1,y*5.4,.9,1.7,1.5,.6,p.f) end
    end
    p.cuff(.42,.88,2.1,3,p.d,p.f)
  end,{c=0xa02030,f=0xf0c040,coat=true,base=function(c) return {shirt=c,sleeve=c,fore=c} end})
  form('shins','slops',function(p)
    -- Short and wide trousers with a torn hem.
    local o=p.s.o
    p.body(p.HIP) p.orb(0,0,.4,3.7,4.5,2.6,p.c)
    p.pair(function(_,i)
      if i==1 and o.peg then p.bond(p.s,p.THIGH+i,0,0,-.2,p.SHIN+i,0,0,.2,2.9,2.7,p.c) p.s.node=p.SHIN+i p.egg(p.s,0,0,.2,2.8,2.8,.7,p.f) return end
      p.bond(p.s,p.THIGH+i,0,0,-.2,p.SHIN+i,0,0,0,3,2.9,p.c) p.bond(p.s,p.SHIN+i,0,0,.3,p.SHIN+i,0,0,-1.6,2.8,3,p.c) p.s.node=p.SHIN+i p.egg(p.s,0,0,-2.2,2.95,2.95,.55,p.f)
    end)
  end,{c=0xe0d6bc,f=0x3a5a8a,base=function(c,_,o) return {legs=c,thigh=true} end})
  form('feet','seaboots',function(p)
    -- High boots. Their tops fold down and stand out like a cup. Below a long coat they are narrow.
    local coat=p.s.o.armor=='captaincoat'
    p.pair(function(_,i)
      if i==1 and p.s.o.peg then return end
      p.bond(p.s,p.SHIN+i,0,0,-1.4,p.FOOT+i,0,0,.4,2.15,1.8,p.c)
      p.bond(p.s,p.SHIN+i,0,0,-2,p.SHIN+i,0,0,0,2.2,coat and 2.5 or 3.1,p.d)
      if not coat then p.s.node=p.SHIN+i p.egg(p.s,0,0,.5,3.05,3.05,.5,p.f) end
      p.s.node=p.FOOT+i p.egg(p.s,1.3,0,-.5,2.9,1.85,1.6,p.c)
      if not coat then p.stud(2.6,0,.9,gold,2,1) end
    end)
  end,{c=0x4a2e20,f=0x8a5a38,base=function(c) return {boots=c,calf=true} end})
  form('head','captainhat',function(p)
    -- A large hat with three corners, gold lace and a long feather that swings.
    local o,W=p.s.o,p.W
    p.head()
    p.orb(-.2,0,3,2.95,2.95,2.1,p.c)
    local corner={{6.6,0,2.5,3.2,0,1.6},{1.6,4.4,5.9,1.1,2.8,1.8},{-4.4,5.2,3.6,-2,2.8,1.8},{-4.2,0,6,-3.1,0,1.8},{-4.4,-5.2,3.6,-2,-2.8,1.8},{1.6,-4.4,5.9,1.1,-2.8,1.8}}
    for i=1,6 do
      local a,b=corner[i],corner[i%6+1]
      p.pane({b[4],b[5],b[6],a[4],a[5],a[6],a[1],a[2],a[3],b[1],b[2],b[3]},p.c,W.hem,p.f)
      p.bar(a[1],a[2],a[3],b[1],b[2],b[3],.46,.46,p.f)
    end
    if o.plume then
      local t={node=p.HEAD,x=-.4,y=4.6,z=6,len=8.6,links=3,lift=1.5,off=1}
      p.bond(p.s,p.HEAD,1.1,4.2,4.4,p.HEAD,-.4,4.6,6,.5,1,o.plume)
      p.rope(t,{1.1,1.7,1.35,.25},o.plume)
    end
    if o.badge then p.stud(3.3,0,4.3,o.badge,3,3) end
  end,{c=0x241c2a,f=0xf0c040,hair='low',up=4})
  -- One thick braid down the back, with ribbons.
  function cuts.rope(p,o,y,mode)
    local a,b,k=crown(p,o,y,mode)
    local s=p.s
    local dark=p.strand(p.shade(o.hair,.22))
    if mode~='front' then s.node=p.HEAD p.egg(s,-2.1*k,y,-.7*k,1.7*k,2.8*k,2.2*k,a) for j=-1,1,2 do p.limb(s,1.5*k,y+j*2.4*k,.4*k,.4*k,y+j*2.7*k,-2.2*k,.8*k,.5*k,b) end end
    local n=p.tail{node=p.HEAD,x=-3.4*k,y=y,z=-1.2*k,len=tonumber(o.long) or 13,links=4,lift=.8,off=.42}
    for i=0,3 do p.bond(s,n+i,0,0,0,n+i+1,0,0,.4,(1.9-i*.16)*k,(1.65-i*.16)*k,i%2==0 and a or dark) end
    s.node=n+4 p.egg(s,0,0,.2,1.15*k,1.15*k,.6*k,o.ribbon or gold) p.limb(s,0,0,-.4,0,0,-2.6,1.1*k,.2*k,a)
  end
  -- A beard in two braids with rings. The hair falls in wild locks.
  function cuts.locks(p,o,y,mode)
    local a,b,k=crown(p,o,y,mode)
    local s=p.s
    if mode~='front' then s.node=p.HEAD p.egg(s,-1.8*k,y,-.8*k,1.8*k,2.8*k,2.2*k,a) end
    for j=-2,2 do p.rope({node=p.HEAD,x=(-2.6+.55*j*j)*k,y=y+j*1.35*k,z=(-1-.1*j*j)*k,len=(9-1.1*j*j)*k,links=2,lift=.8,off=.35},{1.1*k,1.05*k,.35*k},j%2==0 and a or b) end
  end

  -- The Ashkai -------------------------------------------------------------------------
  local white,ochre,blue,shell,reed,clay=0xf4eedc,0xe0a040,0x3f86c8,0xe8dcd0,0xc8a858,0x9a5a34
  K.paint={white,ochre,blue}
  form('shins','reedskirt',function(p)
    -- A long wrap of woven grass with a painted pattern. Its hem has a fringe of reed, and a painted cloth hangs in front.
    local o,W=p.s.o,p.W
    p.skirt{r=3.6,z=2,rows={{.42,4.9},{o.short and .6 or .84,6.1}},w=W.fold1+W[o.weave or 'motif'],e=W.fringe}
    p.body(p.HIP) p.orb(.1,0,2.1,3.65,4.15,.95,p.s.o.sash or p.f) p.orb(.15,0,2.9,3.5,4,.35,white)
    p.band({node=p.HIP,x=3.9,y=1.2,z=1.8,len=8,links=2},1.3,W.bands,W.fringe,o.flap or p.f,white)
  end,{c=0x34689c,f=0xf0dca0,base=function(c) return {legs=c,hip=c} end})
  form('shins','leafkilt',function(p)
    -- Plates of leather in the form of lily leaves.
    local W=p.W
    p.skirt{r=3.7,z=2.1,rows={{.3,4.9},{.54,5.7}},w=W.fold1+W.leaf,e=W.tips}
    p.body(p.HIP) p.orb(.1,0,2.2,3.65,4.15,.85,p.f) p.stud(3.8,0,2.2,white,3,2)
  end,{c=0xa8683a,f=blue,base=function() return {} end})
  form('body','grasswrap',function(p)
    -- A tunic of woven grass that leaves the right shoulder bare. Its edge has a painted border.
    local o=p.s.o
    p.body(p.CHEST)
    p.orb(.3,-3.1,.1,3.1,2.5,2.3,o.skin) p.orb(.2,-1,1.5,2.5,2.6,1.6,o.skin)
    for x=-1,1,2 do
      p.bar(x*2.4,2.6,1.5,x*3.5,-.4,-1.2,.75,.8,p.f) p.bar(x*3.5,-.4,-1.2,x*3.1,-4.4,-3,.8,.75,p.f)
    end
    p.orb(.1,0,-4.8,3.75,4.75,.55,p.f)
    p.skirt{r=3.6,z=2.2,rows={{.3,5}},w=p.W.fold1,e=p.W.hem}
  end,{c=0xd8c48a,f=blue,base=function(c,_,o) return {shirt=c,sleeve=o.skin,fore=o.skin,neck=c} end})
  form('body','grasstop',function(p)
    -- A tunic with a wide neck and short sleeves. Painted borders go around the breast.
    local o=p.s.o
    p.body(p.CHEST)
    p.orb(.55,0,1,2.6,3.2,1.5,o.skin)
    p.orb(.3,0,-.7,3.95,5,.5,p.f) p.orb(.15,0,-4.2,3.6,4.5,.5,p.f)
    p.pair(function(_,i) p.on(p.ARM+i) p.orb(.8,0,0,2.2,2.05,2.05,p.c) p.orb(2.5,0,0,.6,2.1,2.1,p.f) end)
    p.skirt{r=3.6,z=2.2,rows={{.3,5}},w=p.W.fold1,e=p.W.hem}
  end,{c=0xd8c48a,f=blue,base=function(c,_,o) return {shirt=c,sleeve=o.skin,fore=o.skin,neck=o.skin} end})
  form('over','shellguard',function(p)
    -- A collar of pale shells, and one large shell on the left shoulder.
    p.body(p.CHEST)
    for i=-2,2 do local a=i*.52 p.orb(cos(a)*3.6,sin(a)*4.3,-.9+.35*abs(i),.8,1.15,1.25,i%2==0 and p.c or p.f) end
    p.on(p.ARM)
    p.orb(.2,.5,0,2.7,2.5,2.7,p.c)
    for i=-1,1 do p.bar(-1.2,1.6,i*.5,2,2.2,i*1.7,.55,.75,p.f) end
  end,{c=shell,f=0xb8cce0})
  form('feet','reedwraps',function(p)
    -- Bands of grass around the calves. The feet are bare.
    p.pair(function(_,i) for j=0,1 do p.s.node=p.SHIN+i p.egg(p.s,0,0,-1.6-j*1.5,1.95-j*.1,1.95-j*.1,.55,j==0 and p.c or p.f) end end)
  end,{c=reed,f=blue,base=function() return {} end})
  form('mantle','reedcloak',function(p)
    -- A cloak of long reeds that hides its owner between the plants of the shore.
    local W=p.W
    p.cape{long=17.5,wide=5.6,flare=2.8,rows={0,.36,.7,1},w=W.fold2+W.straw,e=W.fringe}
    p.body(p.CHEST)
    for i=-3,3 do local a=pi+i*.62 p.bar(cos(a)*1.8,sin(a)*2.6,1.9,cos(a)*4.6,sin(a)*6.6,-.8,1.25,.3,i%2==0 and p.f or p.c) end
  end,{c=0xa89a50,f=0x7a8a44})
  -- The crowns and the masks. Each one tells the role of its owner from far away.
  form('head','beetlecrown',function(p)
    -- The shell of a large beetle covers the head. Its two wing cases shine, its horn rises over the brow, and its thin wings hang behind.
    p.head()
    local light=p.s.o.wing2 or 0x7ff0e0
    for y=-1,1,2 do
      p.bar(-3,y*1.1,2.6,-6.4,y*3.2,-3.6,1.5,.7,p.f)
      p.orb(-1.3,y*1.5,2.9,3.4,2.25,2.5,p.c) p.bar(.2,y*2.1,4.6,-2.6,y*2.4,4.7,.55,.4,light)
      p.bar(4.6,0,8.4,4,y*2.2,10.6,.85,.25,p.e)
    end
    p.orb(1.5,0,2.4,2,2.8,1.9,p.e)
    p.bar(3,0,3.2,5,0,6,1.15,1,p.e) p.bar(5,0,6,4.6,0,8.4,1,.9,p.e)
  end,{c=0x2f74dc,f=0xf0b858,e=0x2c3480,hair='low',up=6})
  form('head','fincap',function(p)
    -- A cap from the skin of a large fish of the lake. Its fin stands from the brow to the neck.
    local fin=p.s.o.fin or 0x4a90d0
    p.head()
    p.orb(-.5,0,1.7,3.2,3.15,2.5,p.c) p.orb(-.4,0,1.2,3.4,3.35,.55,p.f)
    local function at(i,l) local a=.5+i*.62 return -.5+cos(a)*l,1.2+sin(a)*l end
    local high={6.2,8.4,8.4,6.8,4.6}
    for i=0,3 do
      local ax,az=at(i,2.6)
      local bx,bz=at(i+1,2.6)
      local ux,uz=at(i,high[i+1])
      local vx,vz=at(i+1,high[i+2])
      p.pane({ux,0,uz,vx,0,vz,bx,0,bz,ax,0,az},i%2==0 and fin or p.shade(fin,.14),p.W.top,p.f,.3)
      p.bar(ax,0,az,ux,0,uz,.6,.4,p.shade(fin,.3))
    end
    for y=-1,1,2 do p.bar(-.4,y*2.9,1.2,-3,y*4.8,.2,1,.25,fin) p.orb(1.7,y*1.7,2.7,.8,.8,.8,ochre) end
  end,{c=0x4a7a8a,f=white,hair='low',up=5})
  form('head','lilycrown',function(p)
    -- Wide leaves of a water lily lie on each other, and one flower is open at the side.
    p.head()
    p.orb(-.4,0,2.7,5.2,4.9,.55,p.c) p.orb(-1,.5,3.5,3.9,3.6,.5,p.d) p.orb(-.5,-.2,4.2,2.6,2.6,.5,p.c)
    for i=0,4 do local a=i*TAU/5 p.bar(1.2+cos(a)*.5,2.4+sin(a)*.5,4.7,1.2+cos(a)*2,2.4+sin(a)*2,5.9,.75,.25,p.f) end
    p.orb(1.2,2.4,5.3,.7,.7,.7,0xf0c040)
  end,{c=0x5f9a4a,f=0xfff4f8,hair='low',up=4})
  form('head','reedcrown',function(p)
    -- Short stems of reed stand on a cap. Some of them have a brown head.
    p.head()
    p.orb(-.5,0,1.9,3.1,3.1,2,p.c) p.orb(-.4,0,1.5,3.35,3.3,.5,p.f)
    for i=-2,2 do
      local a=i*.8
      local x,y=-1+cos(a)*.6-abs(i)*.3,sin(a)*2.4
      p.bar(x,y,3.2,x-1,y*1.5,7-abs(i)*.7,.45,.35,0x8a9a4a) if i%2==0 then p.bar(x-.8,y*1.4,5.8-abs(i)*.6,x-1.1,y*1.55,8-abs(i)*.7,.75,.65,0x7a4426) end
    end
  end,{c=reed,f=blue,hair='low',up=4})
  form('head','shellcap',function(p)
    -- A cap of leather with one large snail shell.
    p.head()
    p.orb(-.5,0,1.8,3.15,3.15,2.2,p.f)
    p.orb(-.6,0,4,2.3,2.3,1.9,p.c) p.orb(-.2,.2,5.6,1.6,1.6,1.3,p.d) p.orb(-.5,0,6.7,1,1,1,p.c)
    for i=-1,1 do p.orb(2.5-abs(i)*.5,i*1.6,2.2,.55,.8,.9,white) end
  end,{c=shell,f=clay,hair='low',up=3})
  form('head','heronmask',function(p)
    -- A white mask with the long beak of a heron. Three dark plumes of grass lie behind it.
    p.head()
    p.orb(.35,0,.5,3,2.95,3.1,p.c)
    p.bar(2.4,0,.2,6.2,0,-.9,1.3,.95,p.f) p.bar(6.2,0,-.9,11.4,0,-2.9,.95,.12,p.f) p.bar(3,0,-.7,8.4,0,-2.4,.55,.15,p.d)
    for y=-1,1,2 do
      p.bar(2.6,y*1.2,1.4,-2,y*2.7,2.4,.75,.5,blue)
      p.orb(2.5,y*1.65,.8,.7,.8,.8,ochre) p.stud(3.1,y*1.9,.8,0x1a1026,2,2)
    end
    for i=-1,1 do p.bar(-1.6,i*1,2.8,-6,i*2,5.4-abs(i)*.8,.8,.55,i==0 and blue or 0x34405c) p.bar(-6,i*2,5.4-abs(i)*.8,-10,i*3,4.2-abs(i)*1.4,.55,.12,i==0 and blue or 0x34405c) end
  end,{c=0xf0ece0,f=ochre,hair='none',up=3})
  form('head','rootmask',function(p)
    -- A long mask of pale root wood. Two branches grow from it, and strings with shells hang from them.
    p.head()
    p.orb(.9,0,.1,2.6,2.85,3.7,p.c) p.orb(-.8,0,.6,2.9,3,2.9,p.d)
    p.bar(3.2,0,2.4,3.6,0,-1.4,.55,.75,p.f)
    for y=-1,1,2 do
      p.stud(3.4,y*1.15,.5,0x1a1026,3,2) p.bar(3,y*.4,1.9,2.2,y*2.4,1.5,.5,.45,blue) p.bar(3,y*.5,-1.8,2.2,y*2.1,-1.1,.42,.42,p.f)
      p.bar(-.2,y*1.6,3,-.8,y*4,6,.95,.8,p.c) p.bar(-.8,y*4,6,-1.8,y*5,10.6,.8,.3,p.c) p.bar(-.8,y*4,6,.8,y*7,8,.65,.2,p.c) p.bar(-1.3,y*4.5,8.4,-2.8,y*7,11,.5,.15,p.c)
      p.rope({node=p.HEAD,x=.6,y=y*6.4,z=7.6,len=4.2,links=2,lift=1.2,off=.2},{.22,.24,.85},shell)
    end
  end,{c=0xdcc496,f=ochre,hair='none',up=6})
  form('head','lizardmask',function(p)
    -- A wide mask like the head of a ridge lizard, with round eyes on top and a frill of leaves.
    p.head()
    p.orb(.6,0,.9,3.3,3.7,2.7,p.c) p.orb(2.8,0,-.2,2.6,3.6,1.35,p.c) p.orb(3,0,-1.3,2.1,3.1,.7,0x3a2024)
    for i=-1,1 do p.bar(4.9-abs(i)*.5,i*1.6,-.9,5-abs(i)*.5,i*1.7,-2.1,.5,.12,white) end
    p.bar(1.4,0,3,4.8,0,.7,.8,.6,p.f)
    for y=-1,1,2 do
      p.orb(1.7,y*1.8,2.8,1.35,1.35,1.35,ochre) p.stud(2.9,y*2,2.9,0x1a1026,2,2)
      for i=0,2 do p.bar(-.4,y*2.7,1.8-i*1.4,-1.8+i*.2,y*(6.2+(i==1 and .8 or 0)),4.2-i*3,1.35,.3,i==1 and blue or p.d) end
      p.bar(4,y*1.2,.6,2.3,y*3.3,.8,.5,.42,white)
    end
  end,{c=0x5fa07a,f=white,hair='none',up=4})
  -- Hair: a round cloud, locks with shells at their ends, a ridge that ends in a tail, and two long braids in front.
  function cuts.cloud(p,o,y,mode)
    local k,a=p.s.m.brow,p.strand(o.hair)
    p.s.node=p.HEAD
    if mode=='full' then p.egg(p.s,-1.7*k,y,2*k,3.6*k,4*k,3.3*k,a) for j=-1,1,2 do p.egg(p.s,-1.5*k,y+j*2.7*k,.3*k,2.1*k,1.7*k,2.4*k,p.strand(p.shade(o.hair,.12))) end
    elseif mode~='front' then p.egg(p.s,-1.6*k,y,-.2*k,2.9*k,3.9*k,2.4*k,a) end
  end
  function cuts.shells(p,o,y,mode)
    local k,a=p.s.m.brow,p.strand(o.hair)
    local b=p.strand(p.light(o.hair,.14))
    p.s.node=p.HEAD
    if mode~='front' then p.egg(p.s,-.7*k,y,(mode=='full' and 1 or .2)*k,3*k,3*k,(mode=='full' and 2.7 or 2.2)*k,a) end
    for j=-2,2 do
      local n=p.rope({node=p.HEAD,x=(-2.3+.6*j*j)*k,y=y+j*1.5*k,z=(.2-.1*j*j)*k,len=(8-1*j*j)*k,links=2,lift=.75,off=.35},{1*k,.95*k,.7*k},j%2==0 and a or b)
      p.s.node=n+2 p.egg(p.s,0,0,-.2,.8*k,.8*k,.7*k,j%2==0 and white or ochre)
    end
  end
  function cuts.ridge(p,o,y,mode)
    local k,a=p.s.m.brow,p.strand(o.hair)
    p.s.node=p.HEAD
    if mode=='full' then p.limb(p.s,1.8*k,y,2.5*k,-1.2*k,y,3.6*k,.9*k,1.2*k,a) p.limb(p.s,-1.2*k,y,3.6*k,-3.2*k,y,1.2*k,1.2*k,1.1*k,a) end
    p.egg(p.s,-3.4*k,y,.9*k,.8*k,1.1*k,.9*k,o.ribbon or blue)
    p.rope({node=p.HEAD,x=-3.7*k,y=y,z=.7*k,len=8*k,links=3,lift=.9,off=.4},{1*k,1.15*k,.9*k,.3*k},a)
  end
  function cuts.pair(p,o,y,mode)
    local s,k,a=p.s,p.s.m.brow,p.strand(o.hair)
    local b=p.strand(p.shade(o.hair,.16))
    s.node=p.HEAD
    if mode~='front' then p.egg(s,-.7*k,y,(mode=='full' and 1 or .2)*k,3*k,3*k,(mode=='full' and 2.7 or 2.2)*k,a) end
    for j=-1,1,2 do
      local n=p.tail{node=p.CHEST,x=2.4*s.m.w,y=j*3.1*s.m.w,z=.4,len=8,links=2,lift=.35}
      p.bond(s,p.HEAD,.2*k,y+j*2.7*k,-1*k,n,0,0,0,1.05*k,1.05*k,a) p.bond(s,n,0,0,0,n+1,0,0,0,1.1*k,1*k,b) p.bond(s,n+1,0,0,0,n+2,0,0,0,1*k,.8*k,a)
      s.node=n+2 p.egg(s,0,0,-.2,.95*k,.95*k,.7*k,o.ribbon or blue)
    end
  end

  -- A light spear for a throw: a head of dark stone, blue cord and two shells.
  weapon('reed_spear','spear',23,{15,0,21.6,0},function(p)
    p.rod(-13,14.6,.78,.74,0xb8904e) p.rod(12.6,15.6,1.05,1.15,blue) p.ring(12.2,1.15,.4,white) p.ring(-1,1,2.6,hide) p.ring(-8,1,.5,ochre)
    p.plate({15,-1.1,17.6,-2,23.4,0,17.6,2,15,1.1},.6,p.c) p.bar(16,0,21,0,.4,.2,p.e)
    p.bar(12.4,-.6,10,-2,.3,.85,shell)
  end,{stuff=0x5a6478})
  weapon('reed_bow','bow',10,{2,-8,2,8},function(p) p.bar(1.3,-2.2,1.3,2.2,1.15,1.15,blue) p.both(1.4,1.9,1.7,2.9,1.3,1.2,white) end,{stuff=0xa8743a})
  -- A long tube. The hand holds it near its end.
  weapon('blowpipe','staff',18,{4,0,14,0},function(p)
    p.rod(-7,17,.72,.72,0xd0b060) for i=0,3 do p.ring(-4+i*5.6,1,.45,i%2==0 and blue or white) end p.rod(-7.4,-6.4,1.05,.9,clay) p.rod(16.4,17.6,.95,1.05,clay)
  end)
  -- A carved staff. A heron stands on it, and shells hang below the bird.
  weapon('heron_staff','staff',18,{9,0,16,0},function(p)
    p.rod(-12,9,.85,.9,0x8a5a34) for i=0,2 do p.ring(-6+i*4,1.15,.55,({white,ochre,blue})[i+1]) end
    p.bar(9,0,12.4,1,1.2,1.7,p.c) p.bar(12.4,1,15.4,-.4,1.2,.85,p.c) p.bar(15.4,-.4,17.2,-1.2,1.15,1,p.c) p.bar(17,-1.8,16.4,-6,.7,.12,ochre) Rig.dot(p.s,17.6,.5,-1.6,0x1a1026,2,2,3)
    p.bar(11.6,1.4,9.2,4.2,1,.2,blue) p.bar(9,-1,6.4,-1.8,.3,.8,shell) p.bar(9,1,5.6,1.6,.3,.8,0xb8cce0)
  end,{stuff=0xf0ece0})
  -- A throwing rope in a coil, with a weight at its end.
  weapon('throw_rope','knife',7,{1,-3,5,-3},function(p)
    local c=0xe0c078
    for k=0,1 do local o=k*.9 p.bar(0,0,3,-3+o,.6,.6,c) p.bar(3,-3+o,2.4,-7+o,.6,.6,c) p.bar(2.4,-7+o,-1,-7.4+o,.6,.6,c) p.bar(-1,-7.4+o,-2.4,-3.4+o,.6,.6,c) p.bar(-2.4,-3.4+o,0,0,.6,.6,c) end
    p.ring(.4,1.1,1,blue)
  end)
  weapon('big_spoon','staff',15,{9,0,15,0},function(p) p.rod(-6,10,.65,.7,0x8a5a34) p.egg(p.s,12.6,0,0,3,1,2.1,0xb07a44) p.ring(8.6,1.1,.5,blue) end)
  weapon('carving_adze','axe',9,{6,-3,9,-3},function(p) p.rod(-3.4,8,.72,.72,0x8a5a34) p.bar(7,0,7.6,-3,1.1,1,0x8a5a34) p.plate({6.2,-2.6,8.8,-2.8,9.4,-5.4,7,-5.6},.4,p.c) p.ring(5,1.05,.6,blue) end,{stuff=0x5a6478})
end
