-- The stone dwarfs: a miner with a long hot hammer, a guard with a mask, an axe and a square shield, and a smith with his anvil.
-- m.extra=1 gives them a smile, for a dwarf who trades. The sun turns them into stone with petrify. After it, the rules give
-- them the look with _stone at the end of its name.
-- The hammer glows red. It turns white in the rise of a heavy blow.
return function(M,kit,K)
  local Stone=require 'stone'
  local Rig=kit.Rig
  local limb,ball,egg,tri,quad,dot,bond,box=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond,Rig.box
  local joint,spot,stretch,aim,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.aim,Rig.Z
  local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
  local TAU=2*pi
  local ease,hump,stroke,where,strand=K.ease,K.hump,K.stroke,K.where,K.strand
  local HIP,GUT,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND,TOOL,WORLD=K.HIP,K.GUT,K.CHEST,K.HEAD,K.THIGH,K.SHIN,K.FOOT,K.ARM,K.FORE,K.HAND,K.TOOL,K.WORLD
  -- Nodes of their own.
  local BROW,LIP,SMILE,SHIELD,MASK,FACE,BRAID,HEM,COIN,MUG,TONGS,ANVIL,SPARK=28,30,32,33,34,35,40,50,60,64,66,68,70
  local ink=0x1a1026
  local hot={9.6,0,0,.8}         -- The end of the tongs with the hot iron.

  -- Movements ---------------------------------------------------------------------
  local function movements(m,o)
    local two,guard=o.weapon=='long',o.weapon=='axe'
    -- Both hands hold the long hammer, unless a pose names one for the right hand alone. The other weapons leave the left hand free for l.
    local function move(name,f)
      if two and f.own then for i=1,3 do local q=f[i] if q and q.tool and not q.one then q.grip,q.l,q.slip=5,nil,4 end end end
      K.move(m,name,f)
    end
    local function edge(u,p) return p.wind,p.hit,p.follow end
    move('blow',{own=true,curve=edge,
      {hip=1.4,fore=-2,lean=-.16,turn=-.5,yaw=-.2,nod=.05,r={2,.9,-1.2,.7},l={-.1,.7,.8},tool={2.9,-.3},fl={3.4,.4},fr={-3.4,.4,.4}},
      {hip=-3,fore=4,lean=.36,turn=.4,yaw=.1,nod=-.1,r={-.4,.98,-.2},l={-1.4,.7,1.7},tool={-.4,.1},fl={5,.4},fr={-4.4,.4,.6}},
      {hip=-4,fore=4,lean=.42,turn=.6,yaw=.2,r={-1,.92,.4},l={-1.6,.7,1.8},tool={-.6,.3},fl={5,.4},fr={-4.4,.4,.6}}})
    -- The hammer rests high behind him until it is white, then it comes straight down.
    move('heavy',{own=true,curve=stroke,fast=56,
      {hip=2.2,fore=-2.4,lean=-.3,turn=-.08,nod=.06,r={2.1,.96,-.35,.8},l={2.1,.92,.4,.8},tool={3.35,0},fl={3,.4,.4},fr={-3.4,.4,.6}},
      {hip=-6,fore=5,lean=.66,turn=.06,nod=-.25,r={-.42,.98,-.2},l={-.42,.95,.3},tool={-.55,0},fl={6.4,.6},fr={-5,.5,.8}},
      {hip=-7,fore=5,lean=.76,turn=.06,nod=-.2,r={-.8,.96,-.15},l={-.8,.95,.3},tool={-.35,0},fl={6.4,.6},fr={-5,.5,.8}},
      {hip=1.4,lean=-.06}})
    move('sweep',{own=true,curve=stroke,fast=56,
      {hip=-3,lean=.06,turn=-1.25,yaw=-.65,r={-.5,.8,-1.1,.3},l={-.4,.7,.8},tool={-.05,-.95,1.5},fl={5,.2},fr={-5,.8,.3}},
      {hip=-5,lean=.2,r={-.4,.98,-.4},l={-.9,.75,1.7},tool={-.05,0,1.5},fl={.8,.9},fr={.8,.9}},
      {hip=-4,lean=.12,turn=1.25,yaw=.65,r={-.5,.86,.4},l={-1.6,.7,2.2},tool={0,.95,1.5},fl={-4,.8,.3},fr={6,.2}}})
    -- He lifts one boot far to the side, as high as his belt, and he brings it down with his whole weight.
    move('stomp',{own=true,curve=stroke,fast=60,
      {one=true,hip=1.4,left=4.4,lean=-.12,side=-.4,cock=.22,r={.3,.9,-2.3,.45},l={-.25,.9,2.3,.45},tool={1.4,-.6},fl={1,-1.2},fr={1.4,11,-.25,9.5}},
      {one=true,hip=-5.4,left=-1.6,lean=.36,nod=-.1,r={-1.2,.9,-2.3},l={-1.2,.9,2.3},tool={.9,-.5},fl={-1.5,1.4},fr={2.4,3.4}},
      {one=true,hip=-4.4,left=-1,lean=.28,r={-1.2,.9,-2.2},l={-1.2,.9,2.2},tool={.9,-.5},fl={-1.5,1.4},fr={2.4,3.4}},
      {hip=1.8,lean=-.05}})
    -- A stone as large as his head flies from the left hand, and the weapon rests on the ground.
    move('throw',{own=true,size=2.5,curve=stroke,
      {one=true,hip=-2,fore=-3,lean=-.2,turn=.85,yaw=.3,side=-.1,l={2.2,.9,1.7,.7},r={-.75,.88,-1},fr={5,.3},fl={-4.4,.5,.3},tool={-1.1,-.4},stone=-1},
      {one=true,hip=-2,fore=3,lean=.24,turn=-.25,l={.62,1,.8},r={-1,.8,-1.7},fr={5,.3},fl={-4.4,.5,.6},tool={-.9,-.5}},
      {one=true,hip=-3,fore=4,lean=.44,turn=-.6,yaw=-.2,l={-.9,.92,-.5},r={-1.4,.8,-2},fr={5,.3},fl={-4.4,.5,.8},tool={-.7,-.6}}})
    -- The battle call: the weapon goes up, and the whole body hops with it.
    move('roar',{curve=function(u) return hump(u,0,.12,.14,.26),ease((u-.14)/.12),0,u>.22 and sin(u*52)*ease((u-.22)/.1) or 0 end,
      {hip=-5,lean=.36,nod=.2,r={-.8,.65,-.8},l={-.8,.65,.8},tool={1.2,-.2}},
      {hip=1,lean=-.2,nod=-.3,r={1.42,.98,-1.3,.7},l={.9,.85,1.9,.5},tool={1.5,-.12},fl={2.4,1.4},fr={-2.4,1.4}},nil,
      {hip=1.8,side=.04,r={w=0,.08,0,0}}})
    move('flinch',{curve=function(u) return 1.2-.35*u,ease((u-.35)/.4) end,
      {hip=-2.4,fore=-4,lean=-.34,turn=.3,side=.1,nod=.1,r={-1.4,.8,-2.2},l={.7,.75,.6,.6},fl={-5,.9},fr={0,.4,-.3}},
      {lean=.12,nod=.3}})
    -- He bends down and hides his face behind his arm. The guard holds his shield against the light. Both tremble.
    move('cover',{own=true,curve=function(u,p) return u<1 and hump(u,0,.18,.82,1) or 1,0,0,sin((u<1 and u*3 or p.time)*TAU*8) end,
      guard and {hip=-6,fore=-2.4,lean=.22,turn=-.3,nod=.4,cock=.1,r={-1.7,.8,-1.6},l={.62,.82,.5,.3},tool={-.6,-.6},fl={3,.8},fr={-4,.8,.3}}
        or {one=true,hip=-5,fore=-2,lean=.38,turn=-.5,side=.06,nod=.42,gaze=.3,cock=.2,r={-1.7,.8,-1.7},l={.66,.98,-.05,1},tool={two and 2.2 or -.9,-.5},fl={2.6,.8},fr={-3.4,.8,.3}},
      nil,nil,{hip=.3,lean=.018,l={w=0,.03,0,0}}})
    -- The feet stop first. He pulls at them, lifts one arm against the sun, and then the stone reaches him.
    move('petrify',{own=true,curve=function(u) local e=ease(u/.3) return e,0,0,sin(u*46)*hump(u,.04,.14,.3,.62) end,
      {one=true,hip=-3,fore=-1.4,lean=-.16,turn=-.2,side=.06,nod=-.16,gaze=-.12,cock=-.1,r={-1,.86,-2.1,.2},l={.78,.92,.62,.6},tool={two and .4 or .3,-.7},fl={3.4,.8},fr={-3.4,.8}},
      nil,nil,{turn=.22,lean=.12,left=1.4,nod=.1}})
    -- His last fall. The knees give in, he holds on to the weapon, and then he tips on his large belly and rocks there.
    move('topple',{own=true,curve=function(u)
        local a,b=ease(u/.26),ease((u-.38)/.26)
        return a*(1-b),b,0,b*K.ring((u-.62)/.38,3) end,
      {one=true,hip=(m.thigh+2.2-m.hip)/m.leg,fore=.6,lean=.24,nod=.4,cock=.16,r={-.3,.8,-.7},l={two and -.2 or -.9,.8,two and .1 or 1.1},tool={two and 1.4 or -.5,.1},fl={-6.4,.4,1.35},fr={-6.8,.4,1.35}},
      {one=true,hip=(6-m.hip)/m.leg,fore=3,lean=1.45,turn=.08,nod=-.25,gaze=.2,cock=.7,r={.12,.96,-1.5},l={.05,.9,1.7},tool={.24,-.55},fl={-13,1.2,1.4},fr={-13,1.2,1.4}},nil,
      {lean=.11,hip=.9,nod=.08,fl={0,0,.2,1.6},fr={0,0,.2,1.6}}})
    -- The beat of a smith: a high blow and a small one.
    move('forge',{own=true,curve=function(u,p)
        local a=u<1 and hump(u,0,.12,.88,1) or 1
        local t=(u<1 and u*4 or p.time*2)%1
        local h=t<.5 and .5-.5*cos(min(1,t/.38)*pi)*1 or 0
        if t>=.38 and t<.5 then h=1-ease((t-.38)/.12) elseif t>=.5 then h=.42*sin((t-.5)/.5*pi) end
        return a*(1-h),a*h,0,0 end,
      {one=true,hip=-3,fore=1,lean=.3,turn=.12,nod=.3,r={-.55,.57,-.35},l={-.62,.94,.75},tool={-.12,.1},fl={2,.9},fr={-1,1}},
      {one=true,hip=-1,lean=.1,turn=-.22,nod=.22,r={1.25,.9,-.95,.7},l={-.56,.96,.75},tool={2.1,-.1},fl={2,.9},fr={-1,1}}})
    -- He counts the gold on his palm.
    move('count',{curve=function(u) return hump(u,0,.14,.86,1),0,0,sin(u*40)*hump(u,.16,.24,.76,.84) end,
      {nod=.3,gaze=.42,cock=-.1,lean=.06,l={-.12,.72,.5,.25}},nil,nil,{nod=.05,gaze=.03,l={w=0,.03,0,0}}})
    move('drink',{curve=function(u) local a=hump(u,.2,.36,.76,.88) return (1-a)*hump(u,0,.12,.9,1),a,0,a*sin(u*44) end,
      {l={-.4,.66,.3},nod=.12},{hip=1,lean=-.2,nod=-.5,l={.52,.72,.18,.75},cock=-.05},nil,{nod=.04,l={w=0,.03,0,0}}})
    -- He sits with his boots far apart. The long hammer stands on its head beside his knee, and his hand rests on the shaft.
    move('sit',{curve=function(u) return u<1 and hump(u,0,.25,.75,.96) or 1 end,
      {hip=(3.6-m.hip)/m.leg,fore=-3,lean=.06,nod=.06,fl={13,2.4,-.2},fr={13,2.4,-.2},l={-.75,.8,1},r=two and {-.18,.86,-1.5} or {-.7,.8,-1.2},tool=two and {-1.45,-.1} or {-.1,.5}}})
    -- The fist goes to the heart, and the head bows.
    move('salute',{curve=function(u) return hump(u,0,.24,.74,1),hump(u,.26,.4,.6,.78) end,
      {hip=.8,lean=-.08,nod=-.05,l={-.28,.62,-.1,.6},r={-.3,.8,-1.1},tool={1.52,-.06},fl={0,-.6},fr={0,-.6}},
      {lean=.2,nod=.3,hip=-.8}})
    move('cheer',{curve=function(u) local a,b=hump(u,0,.1,.9,1),.5-.5*cos(u*TAU*3) return a*(1-b),a*b end,
      {hip=-3.4,lean=-.02,nod=-.1,r={.9,.78,-1.5,.6},l={.9,.78,1.5,.6},tool={1.4,-.2}},
      {hip=2.6,lean=-.14,nod=-.25,r={1.45,.98,-1.3,.8},l={1.45,.98,1.3,.8},tool={1.5,-.1},fl={0,0,.6,2.4},fr={0,0,.6,2.4}}})
    move('look',{curve=function(u) return hump(u,.04,.18,.38,.52),hump(u,.5,.64,.82,.96) end,
      {gaze=.75,turn=.14,left=.8},{gaze=-.75,turn=-.14,left=-.8}})
    -- He pulls his beard through his hand.
    move('stroke',{curve=function(u) local a=hump(u,0,.18,.84,1) local b=.5-.5*cos(max(0,min(1,(u-.18)/.66))*TAU*2) return a*(1-b),a*b end,
      {nod=-.1,cock=.08,gaze=-.12,l={.28,.66,-.2,.6}},{nod=.02,cock=.08,gaze=-.12,l={-.42,.6,-.2,.5}}})
    move('shift',{curve=function(u) return hump(u,0,.2,.8,1) end,{hip=-.8,left=3,side=-.09,cock=.06,fr={2,1.2,.3}}})
  end

  -- Shapes ---------------------------------------------------------------------
  local function build(s,o)
    local long,guard,smith=o.weapon=='long',o.weapon=='axe',o.weapon=='short'
    local m=K.person(s,o,{hip=8.8,sh=18,shin=3.5,w=1.32,arm=4.9,long=long and 15 or 11,
      r=long and {x=5,y=-5.6,z=-4.6,dx=-.74,dy=-.12,dz=.66} or guard and {x=4.6,y=-7.4,z=-6.8,dx=.35,dy=-.05,dz=.94} or {x=3.4,y=-7.8,z=-8.4,dx=.95,dy=-.05,dz=-.3},
      l=guard and {x=5.4,y=6,z=-6} or {x=2.6,y=7.6,z=-8.4}})
    m.size=o.k or 1
    m.anger,m.falls=true,1.1
    m.butt=long and 9 or guard and 6 or 3
    -- The beat of the hammer and a body that trembles need more pictures.
    s.quick={forge=40,cover=32}
    m.stride={27*m.leg,60*m.leg,18,62,3}
    m.mouth={HEAD,4.2,0,-2.4}
    -- The low points of the axe and of the hammers, for K.ground: the corners of the blade or of the head.
    if guard then m.tips={13.4,0,-6,.4,12.4,0,-7.6,.4,6.6,0,-7.6,.4,11.4,0,0,1.7,9.8,0,4,.5}
    else
      local a,b,c,d=long and 15.5 or 11.1,long and 10.5 or 6.9,long and 2.3 or 1.9,long and 4.5 or 3.5
      m.tips={a,c,d,.2,a,-c,d,.2,a,c,-d,.2,a,-c,-d,.2,b,c,d,.2,b,-c,d,.2,b,c,-d,.2,b,-c,-d,.2}
    end
    local w=m.w
    local skin,cloth,leather,iron,hair=o.skin,o.cloth,o.leather,o.iron,o.hair
    -- Legs in thick boots.
    for i=0,1 do
      bond(s,THIGH+i,0,0,0,SHIN+i,0,0,0,3.1,2.7,o.legs)
      bond(s,SHIN+i,0,0,.4,FOOT+i,0,0,0,2.7,2.8,o.boots)
      s.node=FOOT+i
      egg(s,1.5,0,-.1,4,2.8,2.1,o.boots)
      egg(s,3.6,0,-.4,2.1,2.4,1.5,iron)
      egg(s,0,0,2.6,3.1,3.2,1,o.cuff)
    end
    -- Body.
    s.node=HIP
    egg(s,0,0,.4,3.5*w,4*w,2.8,o.legs)
    s.node=GUT
    egg(s,.8,0,.6,4.1*w,4.6*w,4.4,cloth)
    s.node=CHEST
    egg(s,0,0,-1.8,3.9*w,5.2*w,3.9,cloth)
    s.node=HIP
    egg(s,.6,0,1.6,4.2*w,4.7*w,1.1,o.belt)
    egg(s,6,0,1.5,.8,1.7,1.5,o.gold)
    if smith then
      -- The apron.
      quad(s,{5.4,-3.6,-3,CHEST},{5.4,3.6,-3,CHEST},{6.6,4.6,.6,HIP},{6.6,-4.6,.6,HIP},o.apron,.5)
      quad(s,{6.4,-4.6,.6,HIP},{6.4,4.6,.6,HIP},{0,0,0,HEM+1},{0,0,0,HEM},o.apron,.9)
      for d=-1,1,2 do bond(s,CHEST,5,d*3.4,-3,CHEST,.6,d*3.2,1.8,.75,.75,o.apron) end
    else
      -- The skirt of the coat, and iron plates on the chest.
      for i=0,3 do local a=(i-1.5)*1.05 bond(s,HIP,cos(a)*3.6,sin(a)*4.4,.4,HEM+i,0,0,0,2.5,1.9,leather) end
      s.node=CHEST
      for i=0,1 do limb(s,4.4-i*.2,-2.6+i*.3,-1.4-i*2.6,4.4-i*.2,2.6-i*.3,-1.4-i*2.6,1.7,1.7,i==0 and iron or o.iron2) end
    end
    -- Arms and iron shoulders.
    local arm=smith and skin or cloth
    for i=0,1 do
      local d=1-2*i
      bond(s,ARM+i,0,0,0,FORE+i,0,0,0,2.8,2.4,arm)
      bond(s,FORE+i,0,0,0,HAND+i,0,0,0,2.4,2.1,o.bracer)
      s.node=HAND+i ball(s,0,0,0,2.3,o.glove or skin)
      if not smith then
        s.node=ARM+i
        egg(s,.6,d*.4,.4,3,3.5,3.4,iron)
        egg(s,2.2,d*.3,.2,1,3.6,3.5,o.gold)
      end
    end
    -- Head: a large nose, bushy brows, and a beard that starts at the ears.
    s.node=HEAD
    egg(s,-.3,0,.5,3.7,3.6,3.9,skin)
    s.node=FACE
    egg(s,4.1,0,.1,1.8,1.35,1.5,o.nose)
    for d=-1,1,2 do
      s.node=FACE
      dot(s,3.4,d*1.65,1.2,ink,2,2,2)
      s.node=HEAD
      if not guard then limb(s,-.3,d*3.2,.4,-1,d*4.5,1.2,1.3,.7,skin) end
      s.node=BROW+(d<0 and 1 or 0)
      limb(s,0,0,0,-.5,d*2.2,.1,1,.7,hair)
      s.node=LIP+(d<0 and 1 or 0)
      limb(s,0,0,0,-1.1,d*3.5,-1.5,1.25,.55,hair)
      s.node=HEAD
    end
    egg(s,1.1,0,-2.7,3.1,3.7,2.5,hair)
    s.node=SMILE
    egg(s,0,0,0,1,1.7,1,0x5a1a20)
    limb(s,.7,-1.05,.25,.7,1.05,.25,.42,.42,0xfff6e4)
    -- The beard: a thick middle and two braids with metal rings. The beard of the smith is short, because he works at a fire.
    bond(s,HEAD,1.8,0,-3.2,BRAID,0,0,0,2.9,2.4,hair)
    bond(s,BRAID,0,0,0,BRAID+1,0,0,0,2.4,smith and 1.3 or .7,hair)
    for i=0,1 do
      local n,d=BRAID+2+i*2,1-2*i
      bond(s,HEAD,1.6,d*2.6,-3,n,0,0,0,1.7,1.3,hair)
      bond(s,n,0,0,0,n+1,0,0,0,1.3,1,hair)
      s.node=n ball(s,0,0,0,1.65,o.gold)
      s.node=n+1 egg(s,0,0,-.5,1.2,1.2,1.5,hair)
    end
    -- What he wears on his head.
    s.node=HEAD
    if guard then
      egg(s,-.4,0,1.5,4.3,4.2,4,iron)
      egg(s,-.2,0,2.3,4.5,4.4,.8,o.gold)
      for i=0,2 do egg(s,1.4-i*2,0,5.4-i*i*.35,1.6,.8,1.5,o.gold) end
      -- The mask has the face of an angry dwarf. He pushes it up when he drinks or trades. Its hinge is above the ears.
      s.node=MASK
      egg(s,1.4,0,-2.7,3,3.4,3,o.iron2)
      limb(s,4.1,0,-1,4.9,0,-3.2,.8,1.2,iron)
      for d=-1,1,2 do
        egg(s,3.6,d*1.6,-1.6,.9,1.15,.8,ink)
        dot(s,4.4,d*1.6,-1.6,o.eye,2,2,2)
        limb(s,4.2,d*.6,-.5,2.9,d*3.1,0,.8,.7,o.gold)
        limb(s,4.5,d*.5,-4.3,3,d*3.2,-5,.9,.55,o.gold)
      end
    elseif smith then
      -- A bald head with a leather band.
      egg(s,-.3,0,1.9,3.95,3.85,.8,o.belt)
    else
      egg(s,-.5,0,2.3,4,3.9,3,o.cap)
      egg(s,-.4,0,1.7,4.2,4.1,.85,iron)
      egg(s,3.6,0,2,.8,1.1,1.1,o.gold)
    end
    -- What the hands hold.
    s.node=TOOL
    if guard then
      limb(s,-6,0,0,11.6,0,0,1,1,o.shaft)
      limb(s,8.2,0,0,11.4,0,0,1.7,1.7,o.iron2)
      local function p(x,z) return {x,0,z} end
      quad(s,p(8.6,-.8),p(11,-.8),p(13.4,-6),p(5.4,-6),iron,.6)
      quad(s,p(5.4,-6),p(13.4,-6),p(12.4,-7.6),p(6.6,-7.6),0xe6eaea,.7,true)
      limb(s,9.8,0,1.4,9.8,0,4,1.3,.5,o.iron2)
      -- The square shield with a mountain.
      s.node=SHIELD
      local function q(y,z,x) return {x or 0,y,z} end
      quad(s,q(-4.6,-5),q(4.6,-5),q(4.6,5.4),q(-4.6,5.4),o.shield)
      tri(s,q(-3.6,-3.2),q(3.6,-3.2),q(0,3.6),o.sign,.5)
      tri(s,q(-1.6,.6),q(1.6,.6),q(0,3.6),0xffffff,.8)
      for d=-1,1,2 do limb(s,0,d*4.6,-5,0,d*4.6,5.4,.95,.95,iron) limb(s,0,-4.6,d*5.2+.2,0,4.6,d*5.2+.2,.95,.95,iron) end
    else
      local a=long and 13 or 9
      limb(s,long and -9 or -3,0,0,a,0,0,1,1,o.shaft)
      limb(s,-2,0,0,2,0,0,1.3,1.3,o.belt)
      limb(s,a+2.4,0,0,a+3.4,0,0,1.2,1.2,iron)
      m.hot=#s.faces
      box(s,a,0,0,long and 5 or 4.2,long and 4.6 or 3.8,long and 9 or 7,0xd8401c,0,true)
      m.hotEnd=#s.faces-1
      if smith then
        -- The tongs hold a piece of hot iron.
        s.node=TONGS
        for d=-1,1,2 do limb(s,-2,d*.9,0,6.6,-d*.5,0,.6,.55,iron) end
        limb(s,6.4,0,0,9.6,0,0,1,.8,0xffa030,true)
        -- He carries his anvil on his back. For forge he puts it on the ground.
        s.node=ANVIL
        limb(s,-2.6,0,3.4,2.4,0,3.4,1.9,1.9,iron)
        limb(s,2.6,0,3.9,6.6,0,4.3,1.5,.4,iron)
        egg(s,0,0,1.4,1.7,1.6,2.4,o.iron2)
        egg(s,0,0,-.8,3.6,2.4,1.1,iron)
        for i=0,2 do s.node=SPARK+i ball(s,0,0,0,1.05,0xffd860,true) end
      end
    end
    -- Three coins for the palm, and a mug with foam.
    for i=0,2 do s.node=COIN+i egg(s,0,0,0,1.15,1.15,.55,0xffd040,true) end
    s.node=MUG
    limb(s,0,0,-1.6,0,0,.8,1.7,1.8,o.mug or 0x8a5a34)
    egg(s,0,0,1.9,1.8,1.8,1,0xfff6e0)
    -- Small movements at rest.
    m.idle=guard and {{'look',2.6},{'shift',3.2,.2,.8},{'stroke',3.4}} or smith and {{'look',2.6},{'stroke',3.4},{'drink',3.4}} or {{'stroke',3.4},{'count',4.6},{'look',2.6},{'shift',3.2,.2,.8}}
    m.smith,m.shielded=smith,guard
    m.top=27.5
    movements(m,o)
  end

  -- Movement ---------------------------------------------------------------------
  local function move(s,p)
    local m,o=s.m,s.o
    Stone.wash(s)
    K.begin()
    local w=m.w
    local act,u,k,fall=K.now(s,p,'topple')
    local pace,wind,hit,follow=p.pace,p.wind,p.hit,p.follow
    local anger=p.anger or 0
    k=K.harden(p,act,u,k)
    local t,time=p.step,p.time
    -- A long hammer lies on the shoulder. With a foe in view, both hands hold it ready.
    local r=m.r
    if o.weapon=='long' then
      local a=anger
      r.x,r.y,r.z=5+.6*a,-5.6+2*a,-4.6-3*a
      r.dx,r.dy,r.dz=-.74+1.24*a,-.12+.1*a,.66+.16*a
    end
    -- He rocks from side to side on his short legs.
    if pace>0 then joint(0,0,0,.5*sin(TAU*t)*pace,0,0,0,.055*sin(TAU*t)*pace) end
    K.human(s,p,act,u,k)
    K.ground(m,TOOL,1,m.tips,m.butt)
    joint(HEAD,HEAD,.4,0,-.9,0,.1,0)
    -- The left hand helps the right one on the long hammer.
    if o.weapon=='long' and anger>0 and not (act and s.m.moves[act] and s.m.moves[act].own) and wind+hit+follow==0 and k<1 then
      local a=anger*(1-k)
      local x,y,z=where(HAND,0,0,0)
      local u2,v2,w2=where(TOOL,-5,0,0)
      K.arm(m,0,x+(u2-x)*a,y+(v2-y)*a,z+(w2-z)*a)
    end
    -- The face. A smile lifts the brows and the ends of the moustache, and it shows the teeth.
    local open,smile,frown=0,p.extra==1 and 1 or 0,max(anger*.6,wind)
    if act=='count' or act=='salute' or act=='cheer' then smile=max(smile,k) end
    if act=='roar' then open=ease((u-.14)/.12)*k elseif act=='cheer' then open=.6*k elseif act=='cover' then open,frown=.4*k,k elseif act=='petrify' then open=.8
    elseif act=='flinch' then open=.7*k elseif act=='heavy' or act=='sweep' then open=.8*hit+.4*follow end
    if act then frown=frown*(1-k*(act=='count' and 1 or 0)) end
    if fall>0 then open=.6*k end
    if m.shielded then
      -- The mask is up while he drinks, counts or trades.
      local up=max(p.extra==1 and 1 or 0,(act=='drink' and hump(u,.02,.16,.88,.99) or act=='count' and hump(u,.02,.12,.9,.99) or 0)*k)
      joint(MASK,HEAD,.5,0,2.6,0,-1.5*up,0)
      for i=0,1 do Z[BROW+i],Z[LIP+i]=1,1 end
      spot(FACE,HEAD,0,0,0)
      m.shut=up<.25
    else spot(FACE,HEAD,0,0,0) end
    for i=0,1 do
      local d=1-2*i
      joint(BROW+i,HEAD,3.3,d*.7,2.2+.5*smile-.45*frown+.3*open,0,0,d*(.28*smile-.42*frown))
      joint(LIP+i,HEAD,3.6,d*.35,-1.1+.2*open,0,0,d*(.5*smile+.15*open))
    end
    joint(SMILE,HEAD,3.3,0,-2.3-.4*open,0,0,0)
    stretch(SMILE,1,1,.7*smile+1.5*open+.01)
    Z[SMILE]=min(1,2*max(smile,open))
    if m.shut then Z[SMILE],Z[FACE]=0,0 for i=0,1 do Z[BROW+i],Z[LIP+i]=0,0 end end
    -- The beard hangs over the chest and swings.
    K.clear()
    K.ball(CHEST,0,0,-1.8,4.4*w)
    K.ball(GUT,.8,0,.6,4.5*w)
    local sway=sin(2*TAU*t-1.1)*pace
    local side=sin(TAU*t-1.3)*pace
    local drag=-.35*pace+.3*sway-.8*hit+.6*follow
    local x,y,z=where(HEAD,2.2,0,-4)
    strand(BRAID,2,x,y,z,m.smith and 2.3 or 3.9,drag*.7+.04*sin(TAU*time),.22*side,1.1)
    for i=0,1 do
      local d=1-2*i
      x,y,z=where(HEAD,2,d*3,-3.4)
      strand(BRAID+2+i*2,2,x,y,z,m.smith and 2.5 or 3.7,drag+.06*sin(TAU*time+i),.3*side+d*.1+.04*sin(TAU*time*.5+i*2),1)
    end
    -- The skirt of the coat or the apron lies on the thighs.
    local n=m.smith and 2 or 4
    for i=0,n-1 do
      local a=m.smith and (i-.5)*1.5 or (i-1.5)*1.05
      x,y,z=where(HIP,cos(a)*4.8+(m.smith and 1.6 or 0),sin(a)*(m.smith and 6 or 5.8),-3.6)
      local l=y>0 and 0 or 1
      local kx,_,kz=where(SHIN+l,0,0,0)
      if cos(a)>.3 then x,z=max(x,kx+(m.smith and 3.2 or 1.6)),max(z,kz-(m.smith and 1.6 or .4)) end
      spot(HEM+i,WORLD,x+.4*sway*cos(a),y,max(m.smith and 1.4 or 2,z))
    end
    if m.shielded then
      -- The shield goes to his back while the left hand is busy.
      local f=(act=='drink' or act=='count' or act=='throw' or act=='stroke') and k or 0
      local x,y,z=where(HAND,0,0,0)
      local a,b,c=where(CHEST,-7.6,0,-2.4)
      K.like(SHIELD,WORLD,x+(a-x)*f,y+(b-y)*f+5*sin(f*pi),z+(c-z)*f,CHEST)
      local g=act=='cover' and k or 0
      joint(SHIELD,SHIELD,2.2*(1-f),.8*(1-f),.8,.42-.3*g+(pi-.42)*f,-.05-.4*g,0)
    end
    -- The hammer is red. In the rise of a heavy blow, it turns white.
    if m.hot and not m.stone then
      local h=act=='heavy' and (wind*ease((u-.12)/.3)+hit+follow*max(0,1-1.4*u))*k or act=='forge' and .25*k or .08*sin(TAU*time)
      if act=='petrify' then h=0 end
      h=max(0,min(1,h))
      local r,g,b=200+55*min(1,h*2),54+150*min(1,h*1.6)+46*max(0,h*2-1),26+40*min(1,h*2)+180*max(0,h*2-1)
      for i=m.hot,m.hotEnd do local q=s.faces[i] q.r,q.g,q.b=r,g,b end
    end
    -- The hand with the gold, and the mug.
    for i=0,3 do Z[COIN+i]=0 end
    Z[MUG]=0
    if act=='count' and k>0 then
      for i=0,2 do
        local x,y,z=where(HAND,.6+i%2*1.2,-1+i*1,2.2)
        -- One coin after the other jumps up from the palm.
        local v=(u*9+i/3)%1
        spot(COIN+i,WORLD,x,y,z+(v<.4 and sin(v/.4*pi)*2.8 or 0)+i*.25)
        Z[COIN+i]=k
      end
    elseif act=='drink' and k>0 then
      local x,y,z=where(HAND,1.6,-.8,1)
      local a=hump(u,.2,.36,.76,.88)
      joint(MUG,WORLD,x,y,z,0,-1.05*a,0)
      Z[MUG]=k
    end
    if m.smith then
      local f=act=='forge' and ease(k) or 0
      -- The tongs hang from the left hand. At the anvil they hold the iron on it.
      x,y,z=where(HAND,0,0,0)
      aim(TONGS,WORLD,x,y,z,.3+(15.9-x)*f+fall,(.4-y)*f+.5*fall,-1+(8.6-z)*f+.85*fall)
      K.ground(m,TONGS,0,hot)
      if act=='count' or act=='drink' or act=='salute' or act=='throw' then Z[TONGS]=1-k end
      -- He carries the anvil on his back. It comes over the shoulder to the ground.
      if f==0 then joint(ANVIL,CHEST,-7.4,-1,-4.6,pi/2,0,0)
      else
        local a,b,c=where(CHEST,-7.4,-1,-4.6)
        joint(ANVIL,WORLD,a+(16-a)*f,b+(.4-b)*f+7*sin(f*pi),c+(1.6-c)*f+9*sin(f*pi),pi/2*(1-f),0,0)
      end
      local beat=(u<1 and u*4 or time*2)%1
      for i=0,2 do
        local v=(beat-.5)*3
        local on=f==1 and v>0 and v<1
        spot(SPARK+i,WORLD,16+(1+i*1.6)*v*3.4,(i-1)*7*v,7.6+(9+i)*v-13*v*v)
        Z[SPARK+i]=on and 1.2-v or 0
      end
    end
    -- A body that dies while the stone climbs becomes stone on its way to the ground.
    if act=='petrify' or p.fall>0 and p.a1=='petrify' then Stone.climb(s,(m.top+8)*max(0,((p.fall>0 and p.u1 or u)-.2)/.62)) end
  end
  M.stone_dwarf={build=build,move=move,held=.3,
    acts={'flinch','roar','heavy','sweep','stomp','throw','cover','petrify','forge','count','drink','sit','salute','cheer','look','stroke','shift'}}
end
