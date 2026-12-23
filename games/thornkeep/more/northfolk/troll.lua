-- The troll with three heads. Head 1 on his left side shouts, head 2 in the middle is old and throws stones, and head 3 smells the hero.
-- e.which is the head that acts next: it turns to the foe, and its nose becomes red and shines. Without it, no nose is red.
-- shout belongs to head 1, throw to head 2 and sniff to head 3. The sun turns him into stone with petrify, and then the rules
-- give him the look three_troll_stone. The moss, the mushrooms and the pines on his back stay green.
return function(M,kit,K)
  local Stone=require 'stone'
  local Rig=kit.Rig
  local limb,ball,egg,bond=Rig.limb,Rig.ball,Rig.egg,Rig.bond
  local joint,spot,stretch,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.Z
  local sin,cos,pi,max,min,abs,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor
  local TAU=2*pi
  local ease,hump,stroke,ring,where,strand=K.ease,K.hump,K.stroke,K.ring,K.where,K.strand
  local HIP,GUT,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND,TOOL,WORLD=K.HIP,K.GUT,K.CHEST,K.HEAD,K.THIGH,K.SHIN,K.FOOT,K.ARM,K.FORE,K.HAND,K.TOOL,K.WORLD
  -- Nodes of his own. The parts of the heads have three nodes each, for the heads 1 to 3.
  local SKULL,JAW,NOSE,EYES,BEARD,LOIN,PINE,DUST,ROCK,FRINGE,STAR,WAVE=27,30,33,36,40,48,54,60,66,68,74,78
  local LOINS,DUSTS,STARS,WAVES=5,5,3,3
  local ink,tooth=0x1a1026,0xf0e6c8
  -- The place of each head on the chest.
  local PX,PY,PZ={3.2,-.6,3.8},{9.8,.2,-9.6},{2.8,9.4,2.2}
  -- Each head looks around in its own time. The numbers are whole parts of the slow clock, so the loop has no jump.
  local SLOW,FAST,SHIFT={1,-1,2},{3,2,-3},{.4,.7,4.4}
  -- The way to a foe who stands before him, and the fields of the pose that keep the last place of each head.
  local INWARD,YAW,PITCH,RED={-.2,0,.2},{'yaw1','yaw2','yaw3'},{'pitch1','pitch2','pitch3'},{'red1','red2','red3'}
  -- The number of capsules in each nose, which become red, and the part of his last fall in which each head dies.
  local NOSES,DIES={2,2,3},{.14,.22,.06}
  -- The offsets of one picture: turn, nod, roll, forward, to the left, up, the open mouth.
  local dy,dp,dr,fx,fy,fz,mouth={0,0,0},{0,0,0},{0,0,0},{0,0,0},{0,0,0},{0,0,0},{0,0,0}

  -- Movements ---------------------------------------------------------------------
  local function movements(m)
    local function move(name,f) K.move(m,name,f) end
    local function edge(u,p) return p.wind,p.hit,p.follow end
    move('blow',{own=true,curve=edge,
      {hip=.6,fore=-2,lean=-.16,turn=-.55,yaw=-.2,r={2.05,.9,-1.25,.7},l={-.5,.8,1.2,.2},tool={2.8,-.35},fl={3,.3},fr={-3.4,.4,.3}},
      {hip=-3,fore=3.6,lean=.42,turn=.42,yaw=.1,r={-.4,.98,-.3},l={-1.5,.85,1.7},tool={-.46,.1},fl={4,.3},fr={-3.8,.4,.6}},
      {hip=-3.8,fore=3.6,lean=.54,turn=.66,yaw=.2,r={-.92,.92,.2},l={-1.7,.85,1.8},tool={-.6,.35},fl={4,.3},fr={-3.8,.4,.6}}})
    move('heavy',{own=true,curve=stroke,fast=38,
      {hip=1.6,fore=-2.6,lean=-.3,turn=-.12,r={1.95,.98,-.35,.7},tool={3.3,0},grip=6,slip=2,fl={3.4,.4,.3},fr={-3.4,.4,.5}},
      {hip=-5.6,fore=2.6,lean=.7,turn=.06,r={-.46,.95,-.2},tool={-.6,0},grip=6,slip=1.4,fl={3.8,.5},fr={-5.6,.5,.7}},
      {hip=-6.6,fore=2.6,lean=.83,turn=.06,r={-.84,.92,-.15},tool={-.4,0},grip=6,slip=1.4,fl={3.8,.5},fr={-5.6,.5,.7}},
      {hip=1.2,lean=-.07}})
    move('sweep',{own=true,curve=stroke,fast=42,
      {hip=-2,lean=.08,turn=-1.25,yaw=-.65,gaze=-.4,r={-.45,.86,-1.25,.4},l={-.5,.85,.9},tool={-.02,-1,1.5},slip=2,fl={3.6,.2},fr={-3.2,.7,.3}},
      {hip=-4,lean=.24,r={-.38,.98,-.5},l={-1.1,.85,1.6},tool={-.08,0,1.5},slip=2,fl={.6,.8},fr={.6,.8}},
      {hip=-3,lean=.16,turn=1.25,yaw=.65,gaze=.4,r={-.45,.9,.4},l={-1.6,.85,1.9},tool={-.02,1,1.5},slip=2,fl={-3.2,.7,.2},fr={4.2,.2}}})
    move('stomp',{own=true,curve=stroke,fast=38,
      {hip=1.4,left=4,lean=-.2,side=-.26,r={.3,.92,-1.9,.4},l={.2,.92,1.9,.4},tool={1.1,-.6},fl={.6,-1},fr={6.4,3.4,-.3,11.5}},
      {hip=-5,left=-1,lean=.36,r={-1.2,.92,-1.8},l={-1.2,.92,1.8},tool={.4,-.6},fl={-2.4,1},fr={5.6,1.6}},
      {hip=-4,lean=.3,r={-1.2,.92,-1.8},l={-1.2,.92,1.8},tool={.35,-.6},fl={-2.4,1},fr={5.6,1.6}},
      {hip=1.6,lean=-.08}})
    -- Head 1 shouts. The chest fills first, the left hand goes beside the mouth, and then the whole body goes behind the voice.
    move('shout',{own=true,curve=function(u,p) local w,h,g=stroke(u,p,m) h=min(1,h+g) return w,h,0,h*sin(u*130) end,
      {hip=-1.6,fore=-3,lean=-.36,turn=-.3,r={-1.1,.85,-1.6},l={.1,.55,1.75,.7},tool={-.9,-.5},fl={2.8,.6,.2},fr={-3,.6,.3}},
      {hip=-3.4,fore=4,lean=.36,turn=-.2,r={-1.8,.92,-1.9},l={-.06,.66,1.7,.8},tool={-1.1,-.7},fl={5,.6},fr={-4,.6,.6}},nil,
      {side=.02,lean=.012}})
    -- Head 2 throws. The left hand digs a stone out of the ground.
    move('throw',{own=true,curve=function(u,p,f)
        local w,h,g=stroke(u,p,f)
        local v=p.free and u/.55 or u/max(.1,p.at)
        return w*ease((v-.48)/.28),h,g,h+g>0 and 0 or hump(v,0,.32,.5,.76) end,
      {hip=1.4,fore=-2.6,lean=-.28,turn=.45,yaw=.15,l={1.95,.98,.9,.7},r={-1.1,.88,-1.6},tool={-.8,-.6},fr={3.4,.6},fl={-4,.6,.4}},
      {hip=-2,fore=3.8,lean=.3,turn=-.45,l={.45,1,.6},r={-1.4,.85,-1.7},tool={-.7,-.7},fr={4.4,.6},fl={-4,.6,.7}},
      {hip=-3.4,fore=4.2,lean=.56,turn=-.8,yaw=-.2,l={-.9,.95,-.2},r={-1.6,.85,-1.8},tool={-.6,-.7},fr={4.4,.6},fl={-4,.6,.8}},
      {hip=-8,fore=3.4,lean=.78,turn=-.4,l={-1,.98,.5},r={-1.3,.88,-1.6},tool={-.5,-.6},fr={4.4,1},fl={-3.4,1,.4}}})
    -- Head 3 smells. The body follows the nose from side to side.
    move('sniff',{own=true,curve=function(u,p)
        local v=p.free and u/.62 or u/max(.1,p.at)
        local e=hump(u,0,.2,.78,.96)
        return e,e*ease((v-.86)/.12),0,e*sin(v*15)*(1-ease((v-.66)/.2)) end,
      {hip=-3,fore=1.6,lean=.24,r={-1.05,.86,-1.5},l={-1,.9,1.5},tool={-1,-.3},fl={3,.6},fr={-3,.6,.2}},
      {hip=-1,fore=2.2,lean=.12,l={-1.5,.9,1.7}},nil,
      {turn=.34,left=1.4,side=.05}})
    -- Three voices, one after the other.
    move('roar',{curve=function(u) return hump(u,0,.08,.1,.2),ease((u-.1)/.12),0,u>.16 and sin(u*96)*ease((u-.16)/.1) or 0 end,
      {hip=-4,lean=.42,r={-.9,.7,-.9},l={-.9,.7,.9},tool={1,-.4},fl={1,1},fr={-1,1}},
      {hip=-1,fore=1.4,lean=-.2,r={.1,.95,-2.2,.3},l={.1,.95,2.2,.3},tool={.9,-.7},fl={1.6,1.8},fr={-1.6,1.8}},nil,
      {side=.025,lean=.02}})
    move('flinch',{curve=function(u) return 1.15-.3*u,ease((u-.35)/.4) end,
      {hip=-2,fore=-3,lean=-.26,turn=.35,side=.1,r={-1.4,.9,-1.8},l={.3,.88,1.2,.4},fl={2.6,.4},fr={-3.6,.8}},
      {lean=.12}})
    -- The bell hurts. The hands cover the two outer ears, and nobody covers the ears of the middle head.
    move('cover',{own=true,curve=function(u,p) return u<1 and hump(u,0,.16,.84,1) or 1,0,0,sin((u<1 and u*4 or p.time)*TAU*6) end,
      {bed=true,hip=-5.4,fore=-1,lean=.34,r={1.55,.42,-1.42,1},l={1.55,.42,1.42,1},fl={2.6,1.4},fr={-2.6,1.4,.2}},nil,nil,
      {side=.03,left=.4}})
    -- He looks at the sun and lifts one arm before the eyes. The feet stop first.
    move('petrify',{own=true,curve=function(u) local e=ease(u/.28) return e,0,0,sin(u*44)*hump(u,.05,.14,.28,.6) end,
      {hip=-2.4,fore=-1.8,lean=-.2,turn=.3,side=.05,r={-.8,.9,-1.7,.2},l={1.02,.94,.95,.5},tool={-.2,-.8},fl={3.6,.8},fr={-3.4,.8}},
      nil,nil,{turn=.16,lean=.1,left=1.2}})
    -- His last fall: he goes down on his knees, and then he tips on his face like a hill that slides.
    move('slide',{own=true,curve=function(u)
        local a,b=ease((u-.12)/.2),max(0,min(1,(u-.5)/.22))
        b=b*b
        return a*(1-b),b,0,ring((u-.32)/.14,2)*(1-b)+ring((u-.72)/.28,3)*b end,
      {bed=true,hip=(m.thigh+2.6-m.hip)/m.leg,fore=.6,lean=.22,side=.05,r={-1,.9,-1.6},l={-1,.9,1.6},tool={-.6,-.6},fl={-6,.6,1.35},fr={-6.4,.6,1.35}},
      {bed=true,hip=(7.4-m.hip)/m.leg,fore=6,lean=1.32,turn=.1,r={.18,.97,-1.6},l={.05,.9,1.8},tool={.3,-.6},fl={-13,1.2,1.4},fr={-13,1.2,1.4}},nil,
      {hip=1.4,lean=.06}})
    m.idle={{'argue',3.4},{'knock',2.6},{'scratch',2.8}}
    move('argue',{curve=function(u) local e=hump(u,0,.12,.88,1) return e,0,0,e*max(-1,min(1,2.4*sin(u*TAU*3))) end,
      {l={-.45,.74,1.25,.4},lean=.04},nil,nil,{l={w=0,.3,.04,.1},left=-.5,side=-.035,turn=.05}})
    move('knock',{curve=function(u) return hump(u,0,.2,.26,.36),K.ring((u-.34)/.4,3) end,{left=1.2,side=-.05},{side=.05,lean=.03}})
    -- He scratches his back with the roots of his tree.
    move('scratch',{curve=function(u) local a=hump(u,0,.2,.8,1) return a,a*sin(u*44) end,
      {hip=-1,lean=.1,turn=.22,side=.06,r={2.35,.66,-.95,1},l={-1.1,.8,1.3},tool={4.35,.35},fl={1,1},fr={-1,.6}},
      {hip=.5,side=.04,r={w=0,.1,.1,.05},tool={w=0,.16,0}}})
  end

  -- Shapes ---------------------------------------------------------------------
  local function mushroom(s,x,y,z,k,o,red)
    limb(s,x,y,z,x-.2*k,y,z+2*k,.7*k,.6*k,o.stem)
    egg(s,x-.2*k,y,z+2.5*k,1.9*k,1.9*k,1.1*k,red and o.cap or o.cap2)
  end
  local function build(s,o)
    local m=K.person(s,o,{hip=12.6,sh=26,shin=5.5,w=1.9,arm=8.8,long=22,
      r={x=6.4,y=-12,z=-9.4,dx=.55,dy=-.1,dz=-.83},l={x=3.4,y=12.4,z=-16.6}})
    m.size=o.k or 2.1
    m.anger,m.falls=true,2.3
    m.stride={27*m.leg,60*m.leg,40,80,1.4}
    -- The voice of head 1 starts here.
    m.mouth={SKULL,4.6,0,-2.6}
    -- The low points of the tree, for K.ground: the earth between the roots and the ends of the roots.
    m.tips={18.6,.2,0,3.4,23,4.8,0,.5,23,-4.8,0,.5,23,0,4.8,.5,23,0,-4.8,.5}
    -- The heads turn at rest, so the slow clock needs more pictures.
    s.quick={all=24,cover=32}
    m.high,m.top=m.hip,m.sh
    m.alive={[o.moss]=true,[o.moss2]=true,[o.pine]=true,[o.pine2]=true,[o.cap]=true}
    local skin,pale,dark,moss,moss2=o.skin,o.pale,o.dark,o.moss,o.moss2
    -- Short legs and wide feet.
    for i=0,1 do
      bond(s,THIGH+i,0,0,0,SHIN+i,0,0,0,4.9,4,skin)
      bond(s,SHIN+i,0,0,0,FOOT+i,0,0,0,3.9,3.3,skin)
      s.node=FOOT+i
      egg(s,1.8,0,0,4.6,3.5,2.1,skin)
      for j=-1,1 do ball(s,5.8-abs(j)*.6,j*2,-.6,1.35,pale) end
    end
    -- Body: a large belly that hangs, and a round back.
    s.node=HIP egg(s,-.6,0,.4,6.6,8.4,4.6,skin)
    s.node=GUT
    egg(s,2.6,0,-.4,8.2,9.2,7.6,skin)
    egg(s,4.6,0,-.2,6.7,7.2,6.2,pale)
    s.node=CHEST
    egg(s,-.4,0,-2.2,7,10.6,7.2,skin)
    egg(s,-4.6,0,1,6.4,9.4,6.2,dark)
    s.node=GUT egg(s,11,0,-1.4,.7,1,1.2,dark) ball(s,8.6,5.4,2.6,.9,dark) ball(s,9.4,-4.6,-3.4,.7,dark)
    -- A cloth of old hides on a rope, with the skull of a boar.
    s.node=HIP egg(s,1,0,-1.6,8.4,9.4,1.3,o.rope)
    for i=0,LOINS-1 do local a=(i-2)*.62 bond(s,HIP,cos(a)*6,sin(a)*7.4,-2,LOIN+i,0,0,0,3.4,2,i%2==0 and o.hide or o.hide2) end
    limb(s,8.6,-3.4,-2.6,10.6,-3.6,-5.2,1.9,1,tooth)
    for d=-1,1,2 do ball(s,10,-3.5+d*1.1,-2.6,.6,ink) limb(s,10.4,-3.6+d*.9,-5.2,11.2,-3.6+d*2,-4,.5,.2,tooth) end
    -- Long arms and large hands with four fingers.
    for i=0,1 do
      local d=1-2*i
      bond(s,ARM+i,0,0,0,FORE+i,0,0,0,4.6,3.7,skin)
      bond(s,FORE+i,0,0,0,HAND+i,0,0,0,3.8,3.2,skin)
      s.node=HAND+i
      ball(s,0,0,0,3.7,pale)
      for j=-1,1 do limb(s,2.2,j*1.8,-1,4.6,j*2.1,-1.6,1.35,1,pale) end
      -- Moss hangs from the arms.
      bond(s,ARM+i,4,d*1.6,2.6,FRINGE+i,0,0,0,1.8,.5,moss)
      bond(s,FORE+i,2.4,0,0,FRINGE+2+i,0,0,0,2.2,.4,moss2)
      s.node=ARM+i egg(s,.4,d*.8,2.4,4.1,4.3,3.2,i==0 and moss or moss2)
    end
    -- Moss and mushrooms on the back.
    s.node=CHEST
    egg(s,-5.4,3.8,5,4.6,5,2.6,moss) egg(s,-5.2,-4.6,4.6,4.4,4.8,2.6,moss2) egg(s,-9,0,2,2.8,5,4,moss)
    egg(s,-8.4,4.4,-3,2.4,3.4,2.8,moss2)
    mushroom(s,-4.4,9.6,5,1.25,o,true) mushroom(s,-2.6,11.4,4.4,.8,o,false)
    mushroom(s,-6.6,-1,6.4,1.1,o,false) mushroom(s,-3.8,-10.4,4.6,1,o,true) mushroom(s,-9.6,-4,3.4,.9,o,true)
    -- Two small pines.
    for i=0,1 do
      s.node=PINE+i
      local k=i==0 and 1.35 or 1.05
      limb(s,0,0,-1,0,0,3*k,.9*k,.8*k,o.bark)
      for j=0,2 do limb(s,0,0,(2.6+j*2.7)*k,0,0,(6.4+j*2.7)*k,(3.1-j*.75)*k,.3,j%2==0 and o.pine or o.pine2) end
    end
    -- The heads. m.nose holds the first shape of each nose.
    m.nose={}
    local function start(h) m.nose[h]=#s.limbs s.node=NOSE+h-1 end
    local function face(h,x,y,z,r) s.node=EYES+h-1 for d=-1,1,2 do ball(s,x,d*y,z,r,o.eye,true) end s.node=SKULL+h-1 end
    for h=1,3 do bond(s,CHEST,PX[h]*.2-1,PY[h]*.62,h==2 and 2 or -.6,SKULL+h-1,-1.4,0,-1.4,4.7,3.8,h==2 and dark or skin) end
    -- Head 1: a wide mouth with tusks, and wild hair.
    s.node=SKULL
    egg(s,-.6,0,1.2,4.6,4.7,4.3,skin)
    limb(s,2.4,-2.8,3,2.4,2.8,2.9,1.5,1.5,dark)
    egg(s,2.2,0,-2.4,3,3.8,1.5,ink)
    limb(s,4.2,-2,-1.5,4.2,2,-1.5,.65,.65,tooth)
    for d=-1,1,2 do
      egg(s,3.3,d*2,1.4,1.1,1.3,.9,ink)
      limb(s,-.8,d*4,1.4,-2.4,d*8,4.2,2.1,.7,pale)
      limb(s,-1.6,d*2,4,-3.6,d*4,9.4,1.8,.3,o.hair)
    end
    limb(s,-.6,0,4.6,-1.2,.4,10.8,2,.3,o.hair)
    ball(s,2.6,3.6,.2,.8,dark)
    face(1,4.1,2,1.5,.72)
    s.node=JAW
    egg(s,1.8,0,-4,4.1,4.7,2.1,skin)
    for d=-1,1,2 do limb(s,4.7,d*2.6,-3.4,5.3,d*3.1,-.4,1,.3,tooth) end
    start(1)
    limb(s,0,0,.4,4.6,0,-.8,1.6,2.1,o.nose) limb(s,4.2,-1.3,-1.5,4.2,1.3,-1.5,1.75,1.75,o.nose)
    -- Head 2: old, with a beard and brows of moss, and a nose that hangs.
    s.node=SKULL+1
    egg(s,-.6,0,1.5,4.7,4.4,4.8,pale)
    egg(s,2,0,-2.6,2.4,2.4,1.1,ink)
    for d=-1,1,2 do
      egg(s,3.6,d*2,1.6,1,1.2,.8,ink)
      limb(s,3.6,d*.9,3.1,2.2,d*4.6,2.4,1.5,.7,o.beard)
      limb(s,-.8,d*3.9,1.2,-2.2,d*7,-1.2,1.8,.9,skin)
      limb(s,4,d*.6,-1.4,2.8,d*3.8,-3.4,1.4,.5,o.beard)
    end
    mushroom(s,-1.4,1.6,5.8,1.2,o,true) mushroom(s,-2.6,-1.4,5.4,.8,o,false)
    face(2,4.3,2,1.5,.62)
    s.node=JAW+1
    egg(s,1.4,0,-3.8,3.3,3.5,1.9,pale)
    limb(s,4.2,1.1,-3,4.6,1.4,-1.2,.8,.4,tooth)
    egg(s,2,0,-4.8,3.2,4,2.4,o.beard2)
    for i=0,2 do
      bond(s,JAW+1,3.4-abs(i-1)*1.2,(i-1)*2.6,-5,BEARD+i*2,0,0,0,2.7,2.3,i==1 and o.beard or o.beard2)
      bond(s,BEARD+i*2,0,0,0,BEARD+i*2+1,0,0,0,2.3,.5,i==1 and o.beard or o.beard2)
    end
    start(2)
    limb(s,0,0,.2,4.8,0,-.6,1.8,1.7,o.nose) limb(s,4.8,0,-.6,6,0,-5.2,1.7,.5,o.nose)
    ball(s,2.6,1.1,1.5,.75,dark)
    -- Head 3: the longest nose, large ears and a small chin.
    s.node=SKULL+2
    egg(s,-.6,0,1,4.2,4.1,4.2,skin)
    limb(s,2.4,-1.9,2.8,2.4,1.9,2.8,1.2,1.2,dark)
    egg(s,1.8,0,-2.4,2.2,2,1,ink)
    limb(s,3.6,-.5,-1.7,3.8,-.5,-2.8,.75,.6,tooth)
    for d=-1,1,2 do
      egg(s,3.1,d*1.6,1.3,1,1,.8,ink)
      limb(s,-.8,d*3.6,1.2,-2.6,d*9,5,2.4,.8,pale)
      limb(s,-3,d*1.4,3.6,-6.4,d*2.4,1.6,1.6,.3,o.hair)
    end
    face(3,3.9,1.6,1.4,.62)
    s.node=JAW+2 egg(s,1,0,-3.3,2.7,2.8,1.7,skin)
    start(3)
    limb(s,0,0,0,5.4,0,.9,2,1.8,o.nose) limb(s,5.4,0,.9,10.4,0,-.7,1.8,1.4,o.nose) limb(s,10.4,0,-.7,12,0,-4,1.4,.45,o.nose)
    for d=-1,1,2 do egg(s,8.8,d*1.25,-1.2,1.1,.6,.7,ink) end
    ball(s,4.4,-1.2,2,.8,dark)
    -- The club: a young tree with its roots.
    s.node=TOOL
    limb(s,-6,0,0,6,0,0,1.2,1.6,o.bark)
    limb(s,6,0,0,17,.4,0,1.7,2.7,o.bark)
    ball(s,-6.6,.9,.8,1.6,o.pine) ball(s,-7,-.7,-.4,1.8,o.pine2)
    egg(s,18.6,.2,0,3.4,3.6,3.6,o.earth)
    for i=0,5 do local a=i*1.05 limb(s,18,cos(a)*1.6,sin(a)*1.6,22.6+i%2*1.6,cos(a)*(5.4-i%2),sin(a)*(5.4-i%2),1.4,.3,i%2==0 and o.bark or o.root) end
    egg(s,12,.4,1.8,2.8,1.8,1,moss)
    K.streak(s,23)
    -- A stone from the ground with grass on it.
    s.node=ROCK
    egg(s,0,0,0,5.4,4.8,4.4,o.stone) egg(s,2.2,1.6,.6,3.4,3.6,3.2,o.stone2) egg(s,-.4,-.2,3.4,4,3.6,1.5,moss2)
    local first=#s.limbs
    for i=0,DUSTS-1 do s.node=DUST+i limb(s,0,0,0,3,0,2,1,.15,o.dust,true) end
    K.join(s,first)
    -- The voice of head 1: bows that lie flat in the air and become larger.
    for i=0,WAVES-1 do
      s.node=WAVE+i
      for j=-2,1 do local a,b=j*.36,(j+1)*.36 limb(s,cos(a),sin(a),0,cos(b),sin(b),0,1.3-.27*j*j,1.3-.27*(j+1)*(j+1),0xfff0cc,true) end
    end
    -- Stars, for two heads that hit each other.
    for i=0,STARS-1 do s.node=STAR+i for d=-1,1,2 do limb(s,0,-.8,d*.8,0,.8,-d*.8,.55,.55,0xffe25a,true) end ball(s,0,0,0,.8,0xfff6c0,true) end
    movements(m)
  end

  -- Movement ---------------------------------------------------------------------
  -- Move a value of the last picture to its place in this one, at most by step. So a head never jumps.
  local function follow(p,name,v,step)
    local old=p[name]
    if old then v=old+max(-step,min(step,v-old)) end
    p[name]=v
    return v
  end
  -- Add a turn to a head: to the left, down and to the side. Also add a way forward, to the left and up, and an open mouth.
  local function put(h,yaw,pitch,roll,x,y,z,open)
    dy[h],dp[h],dr[h]=dy[h]+yaw,dp[h]+pitch,dr[h]+roll
    fx[h],fy[h],fz[h],mouth[h]=fx[h]+x,fy[h]+y,fz[h]+z,mouth[h]+open
  end
  -- Write the offsets of the heads for this picture, and return the head with the red nose.
  -- The heads leave their rest as the weight k of a movement grows, so no head jumps at the start or at the end.
  local function turnHeads(p,act,u,k,v,fall,jolt)
    local time,wind,hit,back,anger=p.time,p.wind,p.hit,p.follow,p.anger or 0
    local which=p.which or 0
    if wind+hit+back>0 and not act and (p.striker or 0)>0 then which=p.striker end
    local e=1-k
    local calm,aim=(1-.8*anger)*e,max(anger,min(1,wind+hit+back))*e
    for h=1,3 do
      local a=TAU*time/4
      dy[h]=calm*(.5*sin(a*SLOW[h]+SHIFT[h])+.22*sin(a*FAST[h]+SHIFT[h]*2))+aim*INWARD[h]
      dp[h]=calm*.12*sin(a*FAST[h]+SHIFT[h])+aim*.08+.06*jolt
      dr[h]=calm*.08*sin(a*2*SLOW[h]+SHIFT[h])
      fx[h],fy[h],fz[h],mouth[h]=0,0,.15*sin(a*4+h),.06
      if which==h and fall==0 then
        -- The head that acts next comes forward and looks at the foe.
        dy[h],dp[h]=dy[h]*k+INWARD[h]*e,.1*e+dp[h]*k
        fx[h],mouth[h]=1.8*e,.06+(.14+.3*wind+.5*hit)*e
      end
    end
    if act=='shout' then
      local e,w=min(1,hit+back)*k,wind*k
      put(1,-.1*k,-.42*w-.62*e,.05*sin(u*150)*e,4.4*e-1.6*w,0,1.4*w+2*e,.35*w+1.25*e)
      -- The other heads turn away from the noise.
      put(2,-.7*e,.12*e,-.3*e,0,-1.2*e,0,0)
      put(3,-.9*e,.22*e,-.2*e,0,-1.6*e,0,0)
      return 1
    elseif act=='throw' then
      local e=(.42*hump(v,0,.3,.48,.72)-.1*wind)*k
      put(1,-.3*k,e,0,0,0,0,0)
      put(2,0,e,0,2*(hit+back)*k,0,0,(.3*wind+.9*hit+.4*back)*k)
      put(3,.3*k,e,0,0,0,0,0)
      return 2
    elseif act=='sniff' then
      -- The nose goes up and swings from side to side. It stops at the place that it looks for.
      local f=ease((v-.84)/.1)
      local g=p.goal
      local y=g and math.atan2(g[2],g[1]) or 0
      local e=1-ease((v-.66)/.2)
      put(3,(.95*sin(v*15)*e+max(-1.2,min(1.2,y))*(1-e))*k,(-.42*ease(v/.14)*(1-.75*f)+.05*sin(v*70)*(1-f))*k,0,
        (1.6+3.4*f)*k,0,(2.2*(1-f)-.6*f)*k,(.06+.5*f)*k)
      -- The others watch the nose.
      put(1,(-.45+.2*sin(v*15-.8)*e)*k,.05*k,0,0,0,0,0)
      put(2,(-.35+.3*sin(v*15-.5)*e)*k,.08*k,0,0,0,0,0)
      return f>0 and 3 or 0
    elseif act=='roar' then
      for h=1,3 do
        local e=hump(u,.14+.2*(h-1),.22+.2*(h-1),.36+.22*(h-1),.52+.22*(h-1))*k
        put(h,INWARD[h]*-1.6*e,-.5*e+.12*k*(1-e),.05*sin(u*170)*e,1.4*e,0,1.8*e,.04*k+1.15*e)
      end
    elseif act=='argue' then
      -- Heads 1 and 2 shout at each other in turn. One head goes at the other, which bends away, so their noses do not meet.
      -- Head 3 looks away.
      local e=hump(u,.02,.1,.88,.98)*k
      local q=max(-1,min(1,2.4*sin(u*TAU*3)))
      local a,b=max(0,q)*e,max(0,-q)*e
      local shake=sin(u*107)
      put(1,-.95*a+.4*b,-.2*a+.24*b+.05*shake*a,-.1*a+.34*b,2.4*a-1*b,-1.2*a+2.2*b,2.6*a-1.8*b,1.1*a)
      put(2,.85*b-.4*a,.26*b-.26*a+.05*shake*b,.1*b-.34*a,3*b-.8*a,.4*b-2*a,1.4*b+.8*a,1*b)
      put(3,-.8*e,-.34*e,.16*sin(u*TAU*2)*e,0,0,0,0)
    elseif act=='knock' then
      -- Heads 2 and 3 swing apart, and then they hit each other. Head 1 laughs.
      local a,b,c=hump(u,0,.2,.28,.34)*k,hump(u,.28,.34,.36,.46)*k,hump(u,.36,.46,.84,1)*k
      put(1,-.55*c,(-.2+.1*sin(u*56))*c,0,0,0,0,.04*k+.4*c*(1+sin(u*56)))
      put(2,.25*b-.35*a+.2*c*cos(u*26),0,.34*a-.42*b+.2*c*sin(u*26),0,3.4*a-1.8*b,.6*a-1.2*b,.04*k+.6*b+.2*c)
      put(3,.35*a-.3*b+.2*c*sin(u*26),0,-.36*a+.46*b+.2*c*cos(u*26),0,-3*a+2.2*b,1.4*a+1.8*b,.04*k+.5*b+.2*c)
    elseif act=='scratch' then
      -- This feels good.
      for h=1,3 do put(h,INWARD[h]*-1.2*k,-.3*k,.09*sin(u*44+h)*k,0,0,0,(.29+.15*sin(u*44))*k) end
    elseif act=='cover' then
      local q=sin((u<1 and u*4 or time)*TAU*6)*k
      for h=1,3 do
        local middle=h==2
        put(h,INWARD[h]*k+.08*q,(middle and .42 or .3)*k,(middle and -.09 or .09)*q,0,(h-2)*k,(middle and -2.8 or -1.4)*k,(middle and .84 or .44)*k)
      end
    elseif act=='petrify' then
      -- All heads look at the sun.
      local e=ease(u/.24)*k
      put(1,.25*e,-.4*e,.12*e,0,0,0,.94*e)
      put(2,.2*e,-.34*e,0,0,0,0,.34*e)
      put(3,.1*e,-.5*e,-.1*e,0,0,0,.49*e)
    elseif fall>0 then
      -- The heads die one after the other.
      for h=1,3 do
        local e,g=ease((fall-DIES[h]+.02)/.16),ease((fall-.52)/.2)
        put(h,(h-2)*-.35*g,.55*e-.75*g,(h-2)*-.3*e,0,0,0,(.45*(1-e)+.19)*k)
      end
    else
      if act=='flinch' then for h=1,3 do put(h,0,-.28*k,(h-2)*.2*k,0,0,0,.54*k) end
      elseif act then for h=1,3 do put(h,INWARD[h]*k,(.12*hit-.12*wind)*k,0,0,0,0,(.25*wind+.8*hit+.3*back)*k) end end
      return which
    end
    return 0
  end
  -- Place the heads. The nose of the head which is red.
  local function placeHeads(s,p,act,u,k,fall,jolt,which)
    local m,time=s.m,p.time
    local c=s.o.nose
    local R,G,B=floor(c/65536),floor(c/256)%256,c%256
    for h=1,3 do
      local n=h-1
      local yaw,pitch=follow(p,YAW[h],dy[h],.3),follow(p,PITCH[h],dp[h],.3)
      K.like(SKULL+n,CHEST,PX[h]+fx[h],PY[h]+fy[h],PZ[h]+fz[h],HEAD)
      joint(SKULL+n,SKULL+n,0,0,0,yaw,pitch,dr[h])
      joint(JAW+n,SKULL+n,0,0,-.5*mouth[h],0,.62*mouth[h],0)
      -- The noses swing a little. The nose of head 3 moves while it smells, and a loud voice lifts the nose from the mouth.
      local up=act=='sniff' and h==3 and (-.2+.1*sin(u*110))*k or mouth[h]>.6 and .5*(.6-mouth[h]) or 0
      joint(NOSE+n,SKULL+n,h==3 and 3 or 3.4,0,h==2 and 1 or .8,0,up+.05*jolt,0)
      spot(EYES+n,SKULL+n,0,0,0)
      Z[EYES+n]=fall>0 and 1-ease((fall-DIES[h])/.12) or (act=='cover' or act=='scratch') and 1-.65*k or 1
      local red=follow(p,RED[h],which==h and 1 or 0,.2)
      if red>0 or m.warm then
        local f=red*(.85+.15*sin(u*60+TAU*time*2))
        for i=m.nose[h],m.nose[h]+NOSES[h]-1 do
          local q=s.limbs[i]
          q.r,q.g,q.b,q.a=R+(255-R)*f,G+(62-G)*f,B+(40-B)*f,red>.5 and 16 or 0
        end
      end
    end
    m.warm=p.red1+p.red2+p.red3>0
    if act=='cover' and k>0 then
      -- The hands cover the outer ears of the outer heads, and they follow the heads.
      for i=0,1 do
        local d=1-2*i
        local x,y,z=where(HAND+i,0,0,0)
        local a,b,c=where(SKULL+i*2,.2,d*5.5,2)
        K.arm(m,i,x+(a-x)*k,y+(b-y)*k,z+(c-z)*k,.7)
      end
    end
  end

  -- Beard, cloth, moss and pines follow the body late.
  local function loose(p,k,fall,beat)
    local t,time,pace,hit,back=p.step,p.time,p.pace,p.hit,p.follow
    -- The beard lies on the front of the chest, so the balls below it are large and flat.
    K.clear()
    K.ball(CHEST,-7.4,0,-2.2,14)
    K.ball(GUT,-5,0,-.4,15.6)
    local swing=.3*ring(max(0,beat-.05),3)*pace-.2*pace-.7*hit+.5*back
    local sway=.2*sin(TAU*t-1.2)*pace
    -- It lies on the ground before him after his last fall.
    local flat=3*ease((fall-.55)/.2)
    for i=0,2 do
      local x,y,z=where(JAW+1,3.6-abs(i-1)*1.2,(i-1)*2.8,-5.6)
      strand(BEARD+i*2,2,x,y,z,i==1 and 5.4 or 4,swing+flat+.05*sin(TAU*time+i),sway+(i-1)*.14+.04*sin(TAU*time*.5+i*2),1.4)
    end
    for i=0,LOINS-1 do
      local a=(i-2)*.62
      local x,y,z=where(HIP,cos(a)*8.6,sin(a)*9.4,-9.2+(i%2)*1.6)
      local l=y>0 and 0 or 1
      local kx,_,kz=where(SHIN+l,0,0,0)
      local hx,_,hz=where(THIGH+l,0,0,0)
      if fall<.5 then x,z=max(x,hx+(kx-hx)*.8+4.2),max(z,hz+(kz-hz)*.8+2.2) end
      spot(LOIN+i,WORLD,x+swing*2,y+sway*2,max(1.6,z))
    end
    for i=0,3 do
      local x,y,z=where(i<2 and ARM+i or FORE+i-2,i<2 and 4.6 or 3.4,0,0)
      local d=i%2==0 and 1 or -1
      spot(FRINGE+i,WORLD,x-1+swing*2,y+d*(i<2 and 4.4 or 1)+sway*2,max(.8,z-(i<2 and 5.6 or 6.6)))
    end
    for i=0,1 do
      local x,y,z=i==0 and -7 or -2.6,i==0 and 1.6 or -10.8,i==0 and 5.4 or 4.6
      local a=.05*sin(TAU*time*.5+i*2)-.5*swing
      joint(PINE+i,CHEST,x,y,z,0,(i==0 and -.35 or -.18)+a-.3*p.wind*k+.2*hit*k,(i==0 and .1 or .22)+.6*sway)
    end
  end

  -- Dust of a step, of a blow of the foot and of his fall, and the wind of a shout. The stars turn above two heads.
  local function extras(p,act,u,k,v,fall,beat)
    local pace,hit,back=p.pace,p.hit,p.follow
    local loud=act=='shout' and min(1,hit+back)*k or 0
    for i=0,WAVES-1 do
      Z[WAVE+i]=0
      if loud>0 then
        -- One bow after the other leaves the mouth.
        local q=(u-(p.free and .55 or p.at))*4.4-i*.3
        if q>0 and q<1 then
          local x,y,z=where(SKULL,1,0,-2.6)
          spot(WAVE+i,WORLD,x,y,z-3*q)
          stretch(WAVE+i,7+25*q,7+25*q,1)
          Z[WAVE+i]=min(1,.5+q*4)*min(1,.4+(1-q)*2)
        end
      end
    end
    for i=0,DUSTS-1 do
      -- Earth splashes away from a foot, from the stone or from the body. e is the direction of a drop.
      local size,x,y,e,far,long=0,0,0,0,0,1
      if act=='stomp' and hit+back>0 then
        e,far,long=(i-2)*.95,5.4+8*(1-hit),1+1.5*(1-hit)
        x,y=where(FOOT+1,2,0,0)
        size=3*k*(hit*.8+back)
      elseif act=='heavy' and hit+back>0 then
        -- The depth of a picture has a limit, so the drop that goes away from the body is absent.
        e,far,long=.8+i*1.17,5+7*(1-hit),1+1.2*(1-hit)
        x,y=where(TOOL,18.6,0,0)
        size=2.7*k*(hit*.7+back)*(1-ease((u-.72)/.16))
      elseif act=='throw' and v>.18 and v<.66 then
        local q=(v-.18)/.48
        e,far,long=i*1.26,4.4+q*4,.8+1.4*q
        x,y=where(HAND,0,0,0)
        x,y,size=x+4,y-1,2.4*sin(q*pi)*k
      elseif fall>.32 and fall<.5 or fall>.72 then
        local q=fall>.72 and (fall-.72)/.28 or (fall-.32)/.18
        e,x,far,long=i*1.26,fall>.72 and 4 or 2,11+q*8,1+1.8*q
        size=3.2*(1-q)*min(1,q*8)
      elseif pace>0 and beat<.5 and i<4 and not act then
        e,far,long=(i%2*2-1)*(i<2 and .7 or 1.8),4.4+7*beat,.6+1.5*beat
        x,y=where(FOOT+(p.step<.5 and 0 or 1),1.5,0,0)
        size=1.7*pace*(1-2*beat)*min(1,beat*12)
      end
      K.splash(DUST+i,x+cos(e)*far,y+sin(e)*far,e,long,size)
    end
    local dizzy=act=='knock' and hump(u,.33,.38,.82,.96)*k or 0
    for i=0,STARS-1 do
      Z[STAR+i]=dizzy
      if dizzy>0 then
        local a=u*17+i*TAU/STARS
        local x,y,z=where(SKULL+1,0,0,0)
        local b,c,d=where(SKULL+2,0,0,0)
        spot(STAR+i,WORLD,.5*(x+b)+3+cos(a)*5,.5*(y+c)+sin(a)*8.5,max(z,d)+9.4+.8*sin(a*2))
      end
    end
  end

  local function move(s,p)
    local m=s.m
    Stone.wash(s)
    K.begin()
    local anger=p.anger or 0
    local act,u,k,fall=K.now(s,p,'slide')
    k=K.harden(p,act,u,k)
    -- v runs from 0 to 1 until the blow of a movement.
    local v=p.free and u/.6 or u/max(.1,p.at or 1)
    -- He leans on his tree. With a foe in view he swings it up before him, and it lies on his shoulder.
    local r=m.r
    local a=-.98+3.13*anger
    r.x,r.y,r.z=6.4+1.4*anger,-12+.6*anger,-9.4+1.6*anger
    r.dx,r.dy,r.dz=cos(a),-.1-.3*anger,sin(a)
    -- Each step shakes him, and the belly follows late.
    local beat=2*p.step%1
    local jolt=ring(beat,3)*p.pace
    m.hip,m.sh=m.high-1.2*jolt,m.top-1.2*jolt
    if fall>.5 then joint(0,0,-9*ease((fall-.5)/.22),0,0,0,0,0) end
    -- He rocks from side to side on his short legs.
    if p.pace>0 then local q=sin(TAU*p.step)*p.pace joint(0,0,0,.6*q,0,0,0,.05*q) end
    K.human(s,p,act,u,k)
    m.hip,m.sh=m.high,m.top
    K.ground(m,TOOL,1,m.tips)
    joint(GUT,GUT,0,0,-1.1*ring(max(0,beat-.08),3)*p.pace+.25*sin(TAU*p.time),0,0,0)
    placeHeads(s,p,act,u,k,fall,jolt,turnHeads(p,act,u,k,v,fall,jolt))
    loose(p,k,fall,beat)
    -- The stone comes out of the ground, and the left hand carries it to the blow.
    Z[ROCK]=0
    if act=='throw' and v>.2 and v<1 and p.hit==0 then
      local x,y,z=where(HAND,0,0,0)
      local f=ease((v-.46)/.24)
      local a,b,c=where(HAND,3,0,0)
      local gx,gy,gz=x+4.4,y-1.6,-3.4+7.4*ease((v-.22)/.28)+.6*sin(v*90)*(1-f)
      joint(ROCK,WORLD,gx+(a+1.6-gx)*f,gy+(b-gy)*f,gz+(c+5-gz)*f,.3,.5*f,.2*f)
      local g=min(1,(v-.2)*8)*k
      stretch(ROCK,g,g,g)
      Z[ROCK]=g
    end
    -- The tree lies on the ground while both hands cover the ears.
    if act=='cover' then K.lay(TOOL,7,-17,3,.35,(u<1 and hump(u,0,.18,.8,.98) or 1)*k,-.12) end
    extras(p,act,u,k,v,fall,beat)
    -- A body that dies while the stone climbs becomes stone on its way to the ground.
    if act=='petrify' or p.fall>0 and p.a1=='petrify' then Stone.climb(s,46*max(0,((p.fall>0 and p.u1 or u)-.22)/.62)) end
  end
  M.three_troll={build=build,move=move,held=.5,
    acts={'flinch','roar','heavy','sweep','stomp','shout','throw','sniff','cover','petrify','argue','knock','scratch'}}
end
