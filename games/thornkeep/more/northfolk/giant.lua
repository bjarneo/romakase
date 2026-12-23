-- The rime giant: blue white skin, a beard of 7 icicles, a fur cloak with snow, and a club that is a frozen tree.
-- gaze starts with a low head and a full second in which the icicles rattle. Then the head goes up and both eyes shine white.
-- With e.hold='crushed' a pillar lies on his back. A hit shakes him there, and shrug throws the pillar off.
return function(M,kit,K)
  local Rig=kit.Rig
  local limb,ball,egg,bond=Rig.limb,Rig.ball,Rig.egg,Rig.bond
  local joint,spot,stretch,aim,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.aim,Rig.Z
  local sin,cos,pi,max,min,abs,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt
  local TAU=2*pi
  local ease,hump,stroke,ring,where=K.ease,K.hump,K.stroke,K.ring,K.where
  local HIP,GUT,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND,TOOL,WORLD=K.HIP,K.GUT,K.CHEST,K.HEAD,K.THIGH,K.SHIN,K.FOOT,K.ARM,K.FORE,K.HAND,K.TOOL,K.WORLD
  -- Nodes of his own.
  local JAW,GLINT,EYE,BEAM,ICE,KILT,CLOTH,MIST,BLOCK,PILLAR=5,26,28,29,30,40,48,80,86,88
  local ICES,KILTS,LOCKS,MISTS=7,6,5,5
  local ink,snow=0x1a1026,0xf4faff
  local cx,cy,cz={},{},{}
  -- The place of each icicle around the chin, and its length.
  local side,long={},{}
  for i=0,ICES-1 do side[i]=(i-3)*.47 long[i]=({[0]=5.4,7.6,9.2,10.4,8.6,8,5})[i] end

  -- Movements ---------------------------------------------------------------------
  local function movements(m)
    local function move(name,f) K.move(m,name,f) end
    local function edge(u,p) return p.wind,p.hit,p.follow end
    move('blow',{own=true,curve=edge,
      {hip=.8,fore=-1.8,lean=-.2,turn=-.55,yaw=-.2,nod=.05,r={2.1,.9,-1.35,.7},l={-.4,.8,1.2,.2},tool={2.85,-.35},fl={2.6,.4},fr={-3,.5,.3}},
      {hip=-3,fore=3.4,lean=.5,turn=.42,yaw=.1,nod=-.2,r={-.46,.98,-.3},l={-1.7,.8,1.9},tool={-.5,.1},fl={4,.4},fr={-3.6,.5,.6}},
      {hip=-3.8,fore=3.4,lean=.62,turn=.66,yaw=.2,nod=-.1,r={-1,.92,.3},l={-1.9,.8,2},tool={-.62,.35},fl={4,.4},fr={-3.6,.5,.6}}})
    move('heavy',{own=true,curve=stroke,fast=40,
      {hip=1.6,fore=-2.2,lean=-.36,turn=-.1,nod=.02,r={2.1,.95,-.3,.8},tool={3.45,0},grip=5.4,slip=2,fl={3,.5,.3},fr={-3,.5,.5}},
      {hip=-5,fore=4,lean=.84,turn=.08,nod=-.4,r={-.42,.98,-.15},tool={-.55,0},grip=5.4,slip=2,fl={5,.6},fr={-4.4,.6,.7}},
      {hip=-6,fore=4,lean=.98,turn=.08,nod=-.4,r={-.82,.95,-.1},tool={-.3,0},grip=5.4,slip=2,fl={5,.6},fr={-4.4,.6,.7}},
      {hip=1.2,lean=-.08}})
    move('sweep',{own=true,curve=stroke,fast=44,
      {hip=-2,lean=.1,turn=-1.25,yaw=-.65,nod=.05,r={-.5,.86,-1.3,.4},l={-.4,.8,.9},tool={-.05,-1,1.5},slip=2,fl={3.4,.2},fr={-3,.8,.3}},
      {hip=-4,lean=.28,nod=-.1,r={-.42,.98,-.5},l={-1.1,.8,1.8},tool={-.1,0,1.5},slip=2,fl={.6,.9},fr={.6,.9}},
      {hip=-3,lean=.18,turn=1.25,yaw=.65,r={-.5,.9,.4},l={-1.7,.8,2.2},tool={-.02,1,1.5},slip=2,fl={-3,.8,.2},fr={4,.2}}})
    move('stomp',{own=true,curve=stroke,fast=40,
      {hip=1.4,left=3.6,lean=-.24,side=-.24,cock=.16,nod=.12,r={.35,.92,-2.3,.45},l={.3,.92,2.2,.45},tool={1.2,-.6},fl={.6,-1},fr={6.4,2.4,-.35,12.5}},
      {hip=-5,left=-1,lean=.42,nod=-.2,r={-1.2,.92,-2.2},l={-1.2,.92,2.2},tool={.5,-.6},fl={-2.4,1.2},fr={6,1.4}},
      {hip=-4,lean=.34,nod=-.1,r={-1.2,.92,-2.1},l={-1.2,.92,2.1},tool={.4,-.6},fl={-2.4,1.2},fr={6,1.4}},
      {hip=1.6,lean=-.09}})
    -- He bends down, his left hand breaks a block of ice from the ground, and he throws it over his head.
    move('throw',{own=true,curve=function(u,p,f)
        local w,h,g=stroke(u,p,f)
        local v=p.free and u/.55 or u/max(.1,p.at)
        local low=hump(v,0,.32,.5,.76)
        return w*ease((v-.47)/.29),h,g,(h+g>0 and 0 or low) end,
      {hip=1.6,fore=-2.6,lean=-.34,turn=.4,yaw=.15,nod=0,l={2.05,.97,.75,.8},r={-1.1,.88,-1.9},tool={-.7,-.7},fr={3,.6},fl={-4,.6,.4}},
      {hip=-2,fore=3.6,lean=.34,turn=-.4,nod=-.2,l={.5,1,.7},r={-1.5,.8,-2},tool={-.6,-.8},fr={4,.6},fl={-4,.6,.7}},
      {hip=-3.4,fore=4,lean=.62,turn=-.75,yaw=-.2,nod=-.2,l={-.95,.95,-.2},r={-1.7,.8,-2.1},tool={-.5,-.8},fr={4,.6},fl={-4,.6,.8}},
      {hip=-8,fore=3,lean=.92,turn=-.35,nod=-.35,l={-.95,.98,.5},r={-1.5,.85,-1.8},tool={-.3,-.7},fr={4,1.2},fl={-3.4,1.2,.4}}})
    move('roar',{curve=function(u) return hump(u,0,.14,.16,.3),ease((u-.16)/.14),0,u>.24 and sin(u*78)*ease((u-.24)/.1) or 0 end,
      {hip=-4,fore=1,lean=.55,nod=.4,r={-.9,.7,-.8},l={-.9,.7,.8},tool={1,-.4},fl={1,1},fr={-1,1}},
      {hip=-1,fore=1.6,lean=-.36,nod=-.5,r={-.05,.94,-2.7,.35},l={-.05,.94,2.7,.35},tool={.6,-.9},fl={1.6,1.8},fr={-1.6,1.8}},nil,
      {side=.035,lean=.02,cock=.06}})
    move('flinch',{curve=function(u) return 1.15-.3*u,ease((u-.35)/.4) end,
      {hip=-2,fore=-2.6,lean=-.3,turn=.35,side=.1,nod=-.1,cock=.14,r={-1.5,.9,-2.1},l={.4,.85,1.2,.5},fl={2.4,.5},fr={-3.4,.9}},
      {lean=.12,nod=.3}})
    -- The look that breaks stone. The head is low while the icicles rattle, then it goes up.
    move('gaze',{own=true,curve=function(u,p)
        local v=p.free and u/.62 or u/max(.1,p.at)
        local up=ease((v-.88)/.1)
        return ease(v/.28)*(1-up),up*(1-ease((u-.9)/.1)*.4),0,v>.98 and sin(u*120)*.8*(1-u) or 0 end,
      {hip=-2.6,fore=.4,lean=.5,nod=.5,r={-1.15,.86,-1.7},l={-1.15,.86,1.6},tool={-.5,-.4},fl={1,1.2},fr={-1,1.2}},
      {hip=.4,fore=2.4,lean=.02,nod=-.12,r={-1.75,.92,-2.4,.2},l={-1.75,.92,2.4,.2},tool={-1,-.8},fl={3,1.4},fr={-3.4,1.4}},nil,
      {side=.03,nod=.03}})
    -- One knee is on the ground, and both hands push against the pillar on his back. The key pose 2 is the start of a push.
    local under={bed=true,hip=(m.thigh+2.4-m.hip)/m.leg,fore=1.4,lean=.8,nod=-.45,r={2.3,.8,-1.5,.75},l={2.3,.8,1.5,.75},fl={6.6,1.4},fr={-6,1,1.35}}
    move('crushed',{own=true,curve=function(u,p)
        local t=u<1 and u*4 or p.time*2
        local a=hump(t%1,.25,.45,.6,.8)
        return u<1 and hump(u,0,.2,.8,1) or 1,a,0,a*sin(t*TAU*9) end,
      under,{hip=1.8,lean=-.12,nod=.1,r={w=0,.1,.06,0},l={w=0,.1,.06,0}},nil,{side=.02,lean=.012}})
    move('shrug',{own=true,curve=function(u)
        local a=ease(u/.42)
        return 1-a,a*(1-ease((u-.56)/.3)),0,sin(u*110)*hump(u,0,.1,.24,.4) end,
      under,{hip=.8,fore=-.6,lean=-.42,nod=-.45,r={.5,.95,-2.6,.5},l={.5,.95,2.6,.5},fl={3,1.4},fr={-3,1.4}},nil,{side=.03,lean=.02}})
    -- A hit while the pillar lies on him.
    move('struck',{own=true,curve=function(u) return 1,0,0,sin(min(1,u*1.4)*pi)*(1+.4*sin(u*60)) end,
      under,nil,nil,{hip=-1.1,lean=.07,nod=.34,cock=.16}})
    -- He dies below the pillar: he pushes one more time, his arms give way, and he lies flat with the pillar on his back.
    move('buried',{own=true,curve=function(u)
        local a=max(0,min(1,(u-.16)/.2))
        a=a*a
        return 1-a,(1-a)*hump(u,0,.08,.12,.2)*.6,a,(1-a)*sin(u*190)*hump(u,0,.05,.14,.3)+a*ring((u-.36)/.4,3) end,
      under,{hip=1.8,lean=-.12,nod=.1,r={w=0,.1,.06,0},l={w=0,.1,.06,0}},
      {bed=true,hip=(5.6-m.hip)/m.leg,fore=-3,lean=1.42,nod=-.62,cock=.18,r={.1,.95,-1.5},l={-.05,.9,1.7},fl={-12,1.8,1.4},fr={-13,1.6,1.4}},
      {side=.03,lean=.02,hip=.5}})
    -- His last fall. He stays stiff, so the whole body tips. The arms fly out late.
    move('timber',{own=true,curve=function(u) return hump(u,0,.1,.2,.42),ease((u-.36)/.3),0,ring((u-.74)/.26,3) end,
      {hip=-2.6,fore=2.4,lean=.3,nod=.5,side=.1,cock=.2,r={-1.2,.9,-1.7},l={-.9,.7,.4,.3},tool={-.6,-.4},fr={-3,.4,.3}},
      {lean=-.05,nod=.1,cock=.3,r={1.75,.55,-2.7,.3},l={1.2,.3,2.7,.3},tool={1.9,-1},fl={0,.8,.3},fr={2,.8,.3}},nil,
      {lean=.05,nod=.12,fl={0,0,0,2.4},fr={0,0,0,1.6}}})
    m.idle={{'look',3.4},{'scratch',2.6},{'chime',2.4}}
    move('look',{curve=function(u) return hump(u,.04,.2,.4,.54),hump(u,.5,.66,.84,.97) end,
      {gaze=.7,turn=.2,nod=-.12,left=.6},{gaze=-.7,turn=-.2,nod=-.12,left=-.6}})
    -- He scratches his belly.
    move('scratch',{curve=function(u) local a=hump(u,0,.18,.84,1) return a,a*sin(u*66) end,
      {nod=.2,cock=.12,lean=-.08,l={-.82,.7,.3,.3}},{l={w=0,.12,.02,.12},nod=.03}})
    -- He strokes his beard, and the icicles ring.
    move('chime',{curve=function(u) return hump(u,0,.16,.72,.96),ease((u-.22)/.4) end,
      {nod=-.1,cock=-.1,l={-.12,.62,1.1,.6}},{l={w=0,.02,0,-.9},cock=.2}})
  end

  -- Shapes ---------------------------------------------------------------------
  local function build(s,o)
    local m=K.person(s,o,{hip=13.8,sh=25.6,shin=6.1,w=1.46,arm=7.5,long=22,
      r={x=3.6,y=-9.6,z=-13,dx=.86,dy=-.1,dz=-.42},l={x=3,y=9.8,z=-14}})
    m.size=o.k or 1.8
    m.anger,m.falls=true,1.8
    -- The mist from his mouth and his work below the pillar need more pictures than the slow clock gives.
    s.quick={all=32,crushed=64}
    m.stride={27*m.leg,60*m.leg,40,80,1.5}
    -- The look that breaks stone starts between the eyes.
    m.mouth={HEAD,5,0,1.3}
    -- The low points of the club, for K.ground.
    m.tips={21,0,-1.4,3.6,21.6,-1.2,2.2,2.9,26.4,.6,.6,.4,13,0,-1.6,2.6}
    m.high,m.top=m.hip,m.sh
    local w=m.w
    local skin,pale,fur,fur2,ice=o.skin,o.pale,o.fur,o.fur2,o.ice
    -- Legs, and bare feet with frost.
    for i=0,1 do
      bond(s,THIGH+i,0,0,0,SHIN+i,0,0,0,4.3,3.6,skin)
      bond(s,SHIN+i,0,0,0,FOOT+i,0,0,0,3.5,2.9,skin)
      s.node=SHIN+i egg(s,0,0,-2.4,4.1,4.1,1.7,fur2)
      s.node=FOOT+i
      egg(s,1.6,0,-.2,4,2.9,1.9,skin)
      for j=-1,1 do ball(s,5.1-abs(j)*.5,j*1.7,-.7,1.15,pale) end
      egg(s,.4,0,1.3,2.7,2.7,1.1,snow)
    end
    -- Body: a bare belly and chest.
    s.node=HIP egg(s,0,0,.6,4*w,4.4*w,3.4,fur2)
    s.node=GUT egg(s,1.7,0,.4,4.6*w,4.8*w,5.6,skin)
    s.node=CHEST
    egg(s,0,0,-1.8,4.1*w,5.5*w,4.9,skin)
    for d=-1,1,2 do egg(s,3.6,d*3,-1.8,2.9,3.4,2.5,pale) end
    -- The kilt of fur, and the belt with a large ring.
    for i=0,KILTS-1 do local a=(i-2.5)*TAU/6 bond(s,HIP,cos(a)*4.6,sin(a)*5,.4,KILT+i,0,0,0,3.1,2,i%2==0 and fur or fur2) end
    s.node=HIP
    egg(s,.8,0,1.4,4.6*w,5*w,1.3,o.belt)
    egg(s,7.4,0,1.2,1.2,2.9,2.9,o.gold)
    egg(s,8.2,0,1.2,.8,1.7,1.7,ink)
    -- Arms with bracers of ice.
    for i=0,1 do
      bond(s,ARM+i,0,0,0,FORE+i,0,0,0,3.7,3.1,skin)
      bond(s,FORE+i,0,0,0,HAND+i,0,0,0,3.1,2.7,skin)
      s.node=HAND+i ball(s,0,0,0,3.2,pale)
      s.node=FORE+i
      egg(s,4.2,0,0,1.5,3.6,3.6,ice)
      for j=0,1 do local a=pi/2+j*pi limb(s,4,cos(a)*3,sin(a)*3,1,cos(a)*5.6,sin(a)*5.6,1.1,.2,ice) end
    end
    -- Head: a heavy brow over dark eye holes, a large nose and a wide jaw.
    s.node=HEAD
    egg(s,-.5,0,1.6,4.7,4.4,4.8,skin)
    limb(s,2.6,-2.8,3.4,2.6,2.8,3.4,1.6,1.6,pale)
    egg(s,5,0,-.1,2,1.6,1.8,o.nose)
    egg(s,2.2,0,-2.6,2.6,2.6,1.3,ink)
    for d=-1,1,2 do
      egg(s,3.4,d*2.1,1.3,1.2,1.5,1.1,ink)
      limb(s,2.4,d*3,-1,3.5,d*1.5,-1.8,1.2,1,skin)
      limb(s,-.6,d*3.9,1.2,-1.8,d*6.4,2.6,1.5,.5,skin)
      -- The ends of a frozen moustache.
      limb(s,4.4,d*.8,-2,3,d*4.2,-4,1.15,.3,o.ice2)
    end
    s.node=JAW egg(s,1.5,0,-3.6,3.4,3.6,2,skin)
    m.eyes=#s.limbs
    s.node=EYE for d=-1,1,2 do ball(s,4.3,d*2.1,1.3,.9,0x82d6ff,true) end
    s.node=BEAM for d=-1,1,2 do limb(s,4.6,d*2.1,1.3,21,d*2.8,-1.3,1.7,.35,0xeafcff,true) end
    -- A star of light in each eye.
    for i=0,1 do
      s.node=GLINT+i
      for d=-1,1,2 do limb(s,0,0,0,d*6.2,0,0,1.5,.2,0xeafcff,true) limb(s,0,0,0,0,d*4.4,0,1.5,.2,0xeafcff,true) end
    end
    -- The beard of icicles, and frozen hair that points back.
    for i=0,ICES-1 do s.node=ICE+i limb(s,-.8,0,0,long[i],0,0,2.05,.25,i%2==0 and ice or o.ice2) end
    s.node=HEAD
    for i=0,4 do local a=pi+(i-2)*.66 limb(s,cos(a)*2.4-.4,sin(a)*2.8,4.4,cos(a)*8.4-.4,sin(a)*7.6,1.4+abs(i-2)*.9,2.1,.3,i%2==0 and o.ice2 or ice) end
    for d=-1,1,2 do limb(s,.6,d*1.2,5.2,-3.4,d*2.4,8.4,1.7,.3,ice) end
    -- The fur cloak with snow on the shoulders. It is made of rows of long locks.
    s.node=CHEST
    for i=0,6 do
      local a=pi+(i-3)*.62
      egg(s,cos(a)*4.8-.8,sin(a)*7.8,1.2-abs(i-3)*.1,3.5,3.7,3,i%2==0 and fur or fur2)
    end
    for d=-1,1,2 do egg(s,-.8,d*7.4,3.8,3.2,3.5,1.4,snow) end
    egg(s,-5.2,0,3.4,2.6,3.6,1.3,snow)
    -- The second row lies between the locks of the other two.
    for j=0,2 do for i=0,LOCKS-1-j%2 do
      local n=CLOTH+j*2*LOCKS+i
      bond(s,n,0,0,0,n+LOCKS,j<2 and -1.4 or -.4,0,j<2 and -2.6 or 0,j==2 and 3.1 or 3.5,j<2 and 1.3 or .7,o.locks[j+1])
    end end
    -- The club: a frozen tree with ice around it.
    s.node=TOOL
    limb(s,-6,0,0,8,0,0,1.4,1.7,o.bark)
    limb(s,8,0,0,21,0,.4,1.9,3,o.bark)
    limb(s,9,.6,1.2,10.8,2.8,4.6,1,.5,o.bark)
    limb(s,7.4,-1,-1,8.6,-4,-2.6,.9,.4,o.bark)
    limb(s,13,0,-1.6,21,0,-1.4,2.6,3.6,ice)
    limb(s,16,-1,2,21.6,-1.2,2.2,2,2.9,o.ice2)
    for i=0,3 do local a=.5+i*1.6 limb(s,19-i%2*3.4,cos(a)*2.4,sin(a)*2.4,21-i%2*3,cos(a)*7.2,sin(a)*7.2,1.6,.2,i%2==0 and ice or o.ice2) end
    limb(s,21,0,0,26.4,.6,.6,2,.25,ice)
    K.streak(s,26)
    -- Mist from his mouth, and the snow that his feet throw up.
    local first=#s.limbs
    for i=0,MISTS-1 do s.node=MIST+i limb(s,0,0,0,3,0,2,1,.15,0xd8eefc,true) end
    K.join(s,first)
    -- A block of ice from the ground. It has sharp corners, as the ice on his club.
    s.node=BLOCK
    limb(s,-2,-1.2,-1,2,1.2,.6,4.6,4,ice)
    limb(s,-1.4,2.2,1.4,1.4,-2.4,2,3.2,2.8,o.ice2)
    limb(s,1.6,2,0,5.6,5.6,1.6,2.4,.3,o.ice2)
    limb(s,-2,-2,1,-5.4,-6.2,2.6,2.3,.3,ice)
    limb(s,0,.4,2.4,1,1.4,8.6,2.5,.3,ice)
    limb(s,1,-2.4,-2,3.4,-5.4,-4.6,2.2,.3,ice)
    -- The pillar that lies on his back.
    s.node=PILLAR
    limb(s,0,-11,0,0,11,0,3.9,3.9,o.stone)
    -- Two discs at each end hide the round ends of the shaft.
    for d=-1,1,2 do egg(s,0,d*12.4,0,5.2,1.3,5.2,o.stone2) egg(s,0,d*14.8,0,6.8,1.7,6.8,o.stone) end
    movements(m)
  end

  -- Movement ---------------------------------------------------------------------
  -- Return the movement for a picture. The pillar stays on him while a hit comes between, and only shrug or the end of the pose
  -- takes it off. p.pin is the last weight of the pose, p.below tells that the pillar lies on him, and p.off that it rolls away.
  local function choose(s,p)
    local act,u,k,fall=K.now(s,p,'timber')
    if p.fall>0 then
      if p.below or p.a1=='crushed' and p.k1>.5 or p.a1=='shrug' and p.u1<.3 then
        -- A giant who gets up from below the pillar goes down again first.
        local e=p.a1=='shrug' and .12 or 0
        if p.fall<e then return 'shrug',p.u1*(1-ease(p.fall/e)),1,0 end
        fall=(p.fall-e)/(1-e)
        -- When the pillar is still on its way down, it lands before he pushes for the last time.
        local from=p.below and 1 or p.a1=='crushed' and p.k1 or 1
        return 'buried',fall,from+(1-from)*ease(fall/.12),fall
      end
      return act,u,k,fall
    end
    local was=p.pin or 0
    p.pin=0
    if act=='crushed' then
      p.pin=k
      -- A pose with a length comes in until u is .2.
      if k==1 and u>=.2 then p.below,p.off,p.ease=true,false,1
      elseif k>was or u<.2 then p.off,p.ease=false,1
      -- The weight falls slowly when nothing follows, and at the end of a movement with a length. Then the pillar rolls off.
      -- It falls fast when another movement follows, and when he dies.
      elseif k<was and (was-k<.07 or u>.8 and u<1) then
        -- After a hit, the weight of the pose can still be low. The way out starts from the full pose all the same.
        if p.below then p.ease=1/was end
        p.below,p.off=false,true
      end
      if p.below then return act,k==1 and u>=.2 and u or 1,1,0 end
      return act,u,min(1,k*(p.ease or 1)),0
    end
    if not act then p.below=false
    elseif p.below then
      -- He gets up from the full pose, also when a hit came just before.
      if act=='shrug' then p.below=k<1 return act,u,1,0 end
      if act=='flinch' then return 'struck',u,1,0 end
      return 'crushed',1,1,0
    end
    return act,u,k,0
  end
  local function move(s,p)
    local m,o=s.m,s.o
    K.begin()
    local w=m.w
    local act,u,k,fall=choose(s,p)
    local flat=act=='buried'
    -- The pillar lies on his back in these two movements.
    local under=act=='crushed' or act=='struck'
    local pace,wind,hit,follow=p.pace,p.wind,p.hit,p.follow
    local anger=p.anger or 0
    local t,time=p.step,p.time
    -- The club hangs low. With a foe in view he swings it up before him, and it lies ready on his shoulder.
    local r=m.r
    local a=-.46+2.64*anger
    r.x,r.y,r.z=3.6+1.8*anger,-9.6+.6*anger,-13+6.4*anger
    r.dx,r.dy,r.dz=cos(a),-.1-.1*anger,sin(a)
    -- Each step shakes him.
    local v=2*t%1
    local jolt=ring(v,3)*pace
    m.hip,m.sh=m.high-1.1*jolt,m.top-1.1*jolt
    -- He falls like a tree: he sways, then the whole body tips back around the heels and bounces. The feet slip forward, so the
    -- body lies around its place on the ground.
    local tip=0
    if fall>0 and not flat then
      local f=max(0,(fall-.2)/.54)
      -- He bends after the last hit, and then he tips slowly at first.
      tip=1.5*(f<1 and f*f*f*.66+f*f*.34 or 1-.07*ring((fall-.74)/.26,2))+.09*sin(min(1,fall/.34)*2*pi)*(fall<.34 and 1 or 0)
      joint(0,0,9*min(1,f*f),0,4.6*sin(min(pi/2,tip)),.16*min(1,f),-tip,0)
    end
    K.human(s,p,act,u,k)
    m.hip,m.sh=m.high,m.top
    K.ground(m,TOOL,1,m.tips)
    joint(GUT,GUT,0,0,-.9*ring(max(0,v-.08),3)*pace,0,0,0)
    joint(HEAD,HEAD,2,0,.5,0,-.08+.05*jolt,0)
    -- v2 is the part of gaze up to the look: 1 is the moment in which the eyes shine.
    local v2=act=='gaze' and (p.free and u/.62 or u/max(.1,p.at)) or 0
    local rattle=act=='gaze' and hump(v2,.1,.2,.86,.96)*k or 0
    local shine=act=='gaze' and ease((v2-.9)/.1)*(1-ease((u-.86)/.12))*k or 0
    local open=.12
    if act=='roar' then open=ease((u-.18)/.12) elseif act=='gaze' then open=.15+.6*shine
    elseif act=='heavy' or act=='sweep' or act=='throw' then open=.5*hit+.2*follow+.12
    elseif under or act=='shrug' then open=.5 elseif act=='flinch' or fall>0 then open=.6 end
    open=.12+(open-.12)*k
    joint(JAW,HEAD,0,0,-.6*open,0,.75*open,0)
    -- The eyes are pale, white in the look, and dark after his last fall.
    spot(EYE,HEAD,0,0,0)
    Z[EYE]=(1+1.5*shine)*(fall>0 and 1-ease((fall-.7)/.25) or 1)
    K.paint(s,m.eyes,2,130+125*shine,214+41*shine,255)
    -- Beams that point to the player are short, because they would cover the beard. The head hides the light when it points away.
    joint(BEAM,HEAD,0,0,0,0,.02,0)
    local front=K.toward(HEAD)
    stretch(BEAM,(.3+.7*shine)*(1-.8*abs(front)),1,.3+.7*shine)
    local seen=1-ease((-front-.3)/.3)
    Z[BEAM]=shine*seen*(.8+.25*sin(u*140))
    for i=0,1 do
      local g=shine*seen*(1+.2*sin(u*110+i*2))
      K.flat(GLINT+i,HEAD,4.6,2.1-4.2*i,1.3,1.6)
      stretch(GLINT+i,g,g,g)
      Z[GLINT+i]=min(1,g)
    end
    -- The icicles hang from the chin. They swing with each step, and in the rattle they hit each other.
    -- g is the part of the last fall in which he lies on his back, so the beard and the cloak lie on the body.
    local g=flat and min(1,fall*2) or ease((fall-.36)/.3)
    local swing,sway=.34*ring(max(0,v-.05),3)*pace-.12*pace-.7*hit+.5*follow,.2*sin(TAU*t-1.2)*pace
    if fall>.74 and not flat then swing=.6*ring((fall-.74)/.26,4) end
    for i=0,ICES-1 do
      local a=side[i]
      local x,y,z=where(JAW,1.5+3*cos(a),3.7*sin(a),-4+1.1*(1-cos(a)))
      local e=i%2==0 and 1 or -1
      local dx,dy=swing+.12*cos(a)+.03*sin(TAU*time+i),sway+.16*sin(a)+.03*sin(TAU*time*.5+i*2)
      if rattle>0 then dx,dy=dx+.12*sin(v2*47+i*1.7)*rattle,dy+e*.3*sin(v2*62)*rattle end
      if act=='roar' then dx,dy=dx+.1*sin(u*90+i)*k,dy+e*.14*sin(u*84)*k end
      if act=='chime' then dy=dy+(e*.12*sin(u*60)*hump(u,.3,.4,.7,1)-.55*hump((u-.2-(6-i)*.05)*3,0,.3,.4,1))*k end
      -- They lie on the chest when he lies on his back.
      local a,b,c=where(JAW,5+3*cos(a),5*sin(a),-11)
      aim(ICE+i,WORLD,x,y,z,dx+((a-x)*.15-dx)*g,dy+((b-y)*.15-dy)*g,-1+((c-z)*.15+1)*g)
    end
    -- The fur lies on the thighs.
    for i=0,KILTS-1 do
      local a=(i-2.5)*TAU/6
      local x,y,z=where(HIP,cos(a)*6.6,sin(a)*7.2,-6.4+(i%2)*1.2)
      if cos(a)>0 and fall==0 then
        local l=y>0 and 0 or 1
        local kx,_,kz=where(SHIN+l,0,0,0)
        local hx,_,hz=where(THIGH+l,0,0,0)
        x,z=max(x,hx+(kx-hx)*.8+3.6),max(z,hz+(kz-hz)*.8+2)
      end
      spot(KILT+i,WORLD,x+.8*jolt,y,max(2,z+.8*jolt))
    end
    -- The cloak hangs from the shoulders.
    K.clear()
    K.ball(CHEST,.4,0,-2,4.6*w)
    K.ball(GUT,1.4,0,0,4.9*w)
    local flow=min(1,.26*pace+.4*(hit+follow))
    for i=0,LOCKS-1 do
      local e=i-2
      local x,y,z=where(CHEST,-3.4*w+abs(e)*.9,e*3.5*w,.4)
      cx[i],cy[i],cz[i]=x,y,z
      for j=1,3 do
        local a=-.14-flow*.7+sin(2*TAU*t-1.2*j+i)*flow*.22-.16*jolt+sin(TAU*time-j+i*1.3)*.04
        local d=(j<3 and 5.4 or 7-abs(e)*.9)/sqrt(1+a*a)
        x,y,z=K.out(x+a*d,y+e*.35,z-d,2.2)
        if fall>0 then local u,v,q=where(CHEST,-5,e*3.8*w,.4-j*5.4) x,y,z=x+(u-x)*g,y+(v-y)*g,max(2,z+(q-z)*g) end
        cx[j*LOCKS+i],cy[j*LOCKS+i],cz[j*LOCKS+i]=x,y,z
      end
    end
    for j=0,2 do for q=0,1 do for i=0,LOCKS-1-j%2 do
      local n=(j+q)*LOCKS+i
      local x,y,z=cx[n],cy[n],cz[n]
      if j==1 then x,y,z=(x+cx[n+1])*.5,(y+cy[n+1])*.5,(z+cz[n+1])*.5 end
      spot(CLOTH+(j*2+q)*LOCKS+i,WORLD,x,y,z)
    end end end
    -- The block of ice breaks out of the ground, and the left hand carries it to the blow.
    Z[BLOCK],Z[PILLAR]=0,0
    if act=='throw' then
      local v=p.free and u/.55 or u/max(.1,p.at)
      if v>.2 and v<1 then
        local x,y,z=where(HAND,0,0,0)
        local f=ease((v-.45)/.24)
        local a,b,c=where(HAND,2.6,0,0)
        -- It shakes and grows out of the ground, then it hangs on the hand.
        local gx,gy,gz=x+4,y-1.6,-3.6+7*ease((v-.22)/.26)+.5*sin(v*90)*(1-f)
        joint(BLOCK,WORLD,gx+(a+1.6-gx)*f,gy+(b-gy)*f,gz+(c+4.6-gz)*f,.3,.5*f,.2*f)
        -- The whole block grows, because radii alone would show it as a thin star.
        local g=min(1,(v-.2)*8)*k
        stretch(BLOCK,g,g,g)
        Z[BLOCK]=g
      end
    end
    -- The club lies on the ground while he pushes the pillar.
    if under or act=='shrug' or flat then
      K.lay(TOOL,9,-13,5.6,.5,act=='crushed' and u<1 and hump(u,0,.2,.8,1)*k or act=='shrug' and (1-ease((u-.56)/.34))*k or k)
      local a,b,c=where(CHEST,-4.6,0,3.6)
      -- The pillar comes down as the weight of the pose grows. When the pose ends without shrug, it rolls off at once.
      if act~='shrug' and not (act=='crushed' and p.off) then
        joint(PILLAR,WORLD,a,b,c+3+14*(1-k)*(1-k),.12,0,.1+.02*sin(TAU*4*time)*(flat and 0 or 1))
        Z[PILLAR]=1
      else
        -- He straightens his back, and the pillar rolls off behind him.
        local q=act=='shrug' and ease((u-.2)/.2) or 1-k
        local d=act=='shrug' and max(0,(u-.34)/.3) or 1.4*(1-k)
        local h=max(4.4,c+3-60*d*d)
        if d>0 and h==4.4 then h=4.4+2*abs(ring((u-.5)/.2,2)) end
        joint(PILLAR,WORLD,a-9*q-16*min(1,d),b,h,.12+.3*q,-2.4*min(1,d),.1*(1-q))
        local f=act=='shrug' and 1-ease((u-.9)/.09) or ease(k*6)
        stretch(PILLAR,f,f,f)
        Z[PILLAR]=f
      end
    end
    -- Mist: the breath at rest, a cold cloud in a roar, and the snow of a step or of his fall.
    local breath=pace==0 and fall==0 and not act
    -- One small cloud comes with each cycle of the slow clock. In a roar, a large one follows the other.
    local q=act=='roar' and max(0,u-.22)*3.4%1 or breath and (time%1-.08)*2.4 or 0
    if q>0 and q<1 then
      local x,y,z=where(HEAD,5,0,-3.6)
      if act then K.cloud(MIST,MISTS,x+5+13*q,y,z-2-5*q,(2.6+1.7*q)*min(1,q*7,(1-q)*3.4)*hump(u,.22,.26,.86,.98)*k,1)
      else K.cloud(MIST,3,x+2+6*q,y+1+4*q,z+q,1.5*sin(q*pi),1) Z[MIST+3],Z[MIST+4]=0,0 end
    else for i=0,MISTS-1 do
      -- Snow splashes away from a foot or from the body. e is the direction of a drop.
      local size,x,y,e,far,long=0,0,0,0,0,1
      if pace>0 and v<.5 and i<4 then
        e,far,long=(i%2*2-1)*(i<2 and .7 or 1.8),3.6+6*v,.6+1.6*v
        x,y=where(FOOT+(t<.5 and 0 or 1),1.5,0,0)
        size=1.5*pace*(1-2*v)*min(1,v*12)
      elseif act=='stomp' and hit+follow>0 then
        e,far,long=(i-2)*.95,4.4+8*(1-hit),1+1.6*(1-hit)
        x,y=where(FOOT+1,2,0,0)
        size=2.6*k*(hit*.7+follow)
      elseif act=='heavy' and hit+follow>0 then
        e,far,long=i*1.26,4+9*(1-hit),1+1.6*(1-hit)
        x,y=where(TOOL,21,0,0)
        size=2.4*k*(hit*.7+follow)*(1-ease((u-.72)/.16))
      elseif flat and fall>.33 and fall<.7 then
        -- The body and the pillar push the snow away to all sides.
        local q=(fall-.33)/.37
        e,x,far,long=i*1.26+.5,6,15+q*9,1+2*q
        size=3*(1-q)*min(1,q*8)
      elseif fall>.74 and not flat then
        local q=(fall-.74)/.26
        e,x,far,long=(i%2*2-1)*(1.2+i*.1),-8-i*7,8+q*8,1+2*q
        size=2.8*(1-q)*min(1,q*8)
      end
      K.splash(MIST+i,x+cos(e)*far,y+sin(e)*far,e,long,size)
    end end
  end
  M.rime_giant={build=build,move=move,held=.6,joins={shrug='crushed'},
    acts={'flinch','roar','heavy','sweep','stomp','throw','gaze','crushed','shrug','look','scratch','chime'}}
end
