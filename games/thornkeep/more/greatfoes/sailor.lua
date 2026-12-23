-- The drowned sailors of the lost city. Water still runs out of them. The option kind gives the look: lantern has a cutlass and a lamp in
-- the hand, anchor has the anchor of his ship and a lamp on a bent pole over his head, and harpoon has a lamp below the head of the harpoon.
-- They walk as if a current pushes against them. Movements: sink is a pose that stays, in which only a wet place is there, and rise leads
-- out of it. grab is a hold with the free hand.
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
local TAU=2*pi
local HIP,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND,TOOL=1,3,4,6,8,10,12,14,16,18
local TAILS,WEED,LAMP,JAW,FINGER,EYE,DROP,POOL,HAIR,POLE,BUTT=24,36,46,48,50,56,60,68,70,78,80
local DROPS=6

return function(M,B,K)
  local W,ease,Rig=B.W,B.ease,B.kit.Rig
  local limb,ball,egg,quad,dot,bond,cloth=Rig.limb,Rig.ball,Rig.egg,Rig.quad,Rig.dot,Rig.bond,Rig.cloth
  local joint,aim,spot,stretch,Z,V=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.Z,Rig.weave
  local also,keep=K.also,K.keep
  local function draw(s,o,m)
    local arm,kind,w=m.arm,o.kind,m.w
    local skin,pale,rot=o.skin or 0x7fa896,o.pale or 0xa9cbb0,0x3c5a58
    local cloth1,cloth2,trim=o.shirt or 0xd8d6c0,o.stripe or 0x3a5f86,o.coat or 0x2c4152
    local legs,boot=o.legs or 0x4c4a5c,0x3a2e34
    local shell,coral,weed,bone=0xe8c8a0,0xe0705a,0x5c8f3c,0xf0e6cc
    local iron,rust,brass,ink=0x6c7886,0xa8643c,0xd0a048,0x141c22
    local glow,flame=0x6fe88a,0xe4ffd0
    -- One boot is left. The other foot is bare.
    for i=0,1 do
      bond(s,THIGH+i,0,0,0,SHIN+i,0,0,0,2.2*w,1.75*w,legs)
      bond(s,SHIN+i,0,0,0,FOOT+i,0,0,.4,i==0 and 1.8 or 1.45,i==0 and 1.6 or 1.05,i==0 and boot or skin)
      s.node=FOOT+i egg(s,1.2,0,-.5,2.7,1.5,1.25,i==0 and boot or pale)
    end
    s.node=SHIN+1 egg(s,0,0,-.4,2,2,1.1,legs) s.node=SHIN egg(s,0,0,-2,2.2,2.2,.8,K.tone(boot,1.3))
    -- The shirt with stripes. A hole goes through the side, and the ribs show in it.
    s.node=HIP egg(s,0,0,.6,3*w,3.9*w,2.8,legs) egg(s,.1,0,2.4,3.2*w,4.1*w,.8,rust)
    s.node=CHEST
    egg(s,-.2,0,-2.2,3.3*w,4.6*w,3.8,cloth1)
    K.block(s,{sides=6,seed=4,turn=0,rough=.05,c=cloth1,trim=cloth2,weave=V.bands,at={HIP,CHEST},rings={{2.2,.1,0,3.3*w,4.1*w},{-1.4,-.1,0,3.7*w,4.9*w}}})
    egg(s,2.7*w,-1.6*w,-4.4,1.3,1.7,1.9,rot) for j=0,1 do limb(s,3.6*w,-2.7*w,-3.9-j*1.3,3.9*w,-.5*w,-4.2-j*1.3,.42,.42,bone) end
    bond(s,CHEST,0,0,.6,HEAD,0,0,-2.4,1.5,1.4,skin)
    -- Torn cloth hangs from the belt, and a coat or a scarf from the shoulders.
    for i=0,2 do
      local y=(i-1)*2.6*w
      cloth(s,{-2.6*w,y+1.3*w,2.6,HIP},{-2.6*w,y-1.3*w,2.6,HIP},{0,0,0,TAILS+i*2+1},{0,0,0,TAILS+i*2},i==1 and trim or K.tone(trim,1.2),V.torn+V.lined,K.tone(trim,1.5),0)
    end
    -- Arms. The left sleeve is gone.
    for i=0,1 do
      local d=1-2*i
      s.node=ARM+i egg(s,0,0,0,2.1*w,2.1*w,2,i==0 and skin or cloth1)
      bond(s,ARM+i,.3,0,0,FORE+i,0,0,0,1.7*w,1.4*w,i==0 and skin or cloth1) bond(s,FORE+i,0,0,0,HAND+i,-.3,0,0,1.5*w,1.2*w,skin)
      s.node=FORE+i limb(s,arm*.1,0,0,arm*.34,0,0,1.7*w,1.8*w,i==0 and rust or cloth2)
      for j=0,1 do bond(s,FORE+i,arm+.5,(j-.5)*1.2,0,FINGER+i*2+j,0,0,0,.75,.5,pale) end
    end
    -- The head is swollen. One eye shines, and a shell sits on the other one.
    s.node=HEAD
    egg(s,-.1,0,.6,3.2,3,3.3,skin) egg(s,2.9,0,-.2,.9,.8,.9,pale)
    egg(s,2.4,1.3,.7,.9,1.05,.95,ink) egg(s,2.5,-1.4,.7,1.1,1.2,1.1,shell) dot(s,3.4,-1.4,.7,rust,2,2,1)
    s.node=EYE ball(s,0,0,0,.72,glow,true)
    s.node=JAW egg(s,1,0,-.2,2.1,2,1.25,skin) limb(s,2.7,-.9,.7,2.7,.9,.7,.4,.4,bone)
    for i=0,2 do bond(s,JAW,1.9,(i-1)*1.2,-.8,WEED+i*2,0,0,0,.7,.65,i==1 and 0x7fae48 or weed) bond(s,WEED+i*2,0,0,0,WEED+i*2+1,0,0,0,.65,.3,i==1 and 0x7fae48 or weed) end
    -- Shells and coral grow on the shoulders.
    s.node=CHEST egg(s,-.4,-3.6*w,1.4,1.5,1.4,1.2,shell) limb(s,-1.4,3.2*w,.6,-2,3.8*w,4,.7,.35,coral) limb(s,-1.7,3.5*w,2.2,-1,4.6*w,4.4,.5,.3,coral)
    s.node=THIGH egg(s,1.2,1,-2.4,1.1,1.1,1.1,shell)
    -- The lamp: a cage of brass around a green light.
    s.node=LAMP
    egg(s,0,0,-1.1,1.5,1.5,.75,brass) egg(s,0,0,-3.4,1.75,1.75,2,glow,true) ball(s,0,0,-3.5,1,flame,true) egg(s,0,0,-5.5,1.8,1.8,.7,brass)
    limb(s,1.6,0,-1.4,1.6,0,-5.2,.35,.35,brass) limb(s,-1.6,0,-1.4,-1.6,0,-5.2,.35,.35,brass)
    if kind=='lantern' then
      -- A scarf on the head and a cutlass.
      s.node=HEAD egg(s,-.5,0,2,3.3,3.2,2.3,coral) ball(s,-3.4,.8,1.2,1,coral) bond(s,HEAD,-3.6,.8,1.2,HAIR,0,0,0,.9,.6,coral)
      s.node=TOOL limb(s,-1.6,0,0,1.6,0,0,.8,.8,boot) egg(s,1.9,0,.9,.9,1,1.9,brass) quad(s,{2.2,0,-.9},{2.2,0,1},{9.4,0,2.8},{11.8,0,1.6},iron,.4) limb(s,2.2,0,1,9.4,0,2.9,.5,.5,0xb4c4c8) ball(s,7,.2,1.4,.6,rust)
      s.node=LAMP limb(s,1.5,0,-1.1,0,0,.7,.4,.4,brass) limb(s,-1.5,0,-1.1,0,0,.7,.4,.4,brass)
    elseif kind=='anchor' then
      -- A wide hat with weed, a big body and the anchor.
      s.node=HEAD egg(s,-.4,0,2.8,4.4,5.2,.9,trim) egg(s,-.5,0,3.9,2.9,2.9,1.9,trim) limb(s,2,-2.6,3.6,2,2.6,3.6,.6,.6,rust) bond(s,HEAD,-1.6,-3.4,3.2,HAIR,0,0,0,.8,.45,weed)
      s.node=TOOL bond(s,TOOL,13.4,0,0,BUTT,0,0,0,1.05,1.05,iron) s.node=BUTT+1 limb(s,1.6,0,-3.2,1.6,0,3.2,.85,.85,0x6b4a32) limb(s,-1.6,0,-1.1,-1.6,0,1.1,.7,.7,rust) s.node=TOOL
      for d=-1,1,2 do limb(s,13.6,0,0,11.6,0,d*4.6,1.2,.95,iron) limb(s,11.6,0,d*4.6,8,0,d*6.6,.95,.3,0x93a2ac) end egg(s,13.9,0,0,1.3,1.1,1.6,rust)
      bond(s,CHEST,-3.4,0,-2,POLE,0,0,0,.65,.6,0x6b4a32) bond(s,POLE,0,0,0,POLE+1,0,0,0,.6,.45,0x6b4a32) bond(s,POLE+1,0,0,0,LAMP,0,0,-.8,.35,.35,brass)
    else
      -- Long wet hair, and a harpoon with a rope.
      s.node=HEAD local hair=K.finish(o.hair or 0x5b6b4c,'strand') egg(s,-1,0,1.7,3,3.2,2.9,hair)
      for i=0,4 do local a=(i-2)*.95+pi bond(s,HEAD,-.6+cos(a)*2.2,sin(a)*2.7,2.4,HAIR+i,0,0,0,1.35,.55,hair) end
      limb(s,2.4,-2.2,2.4,2.4,2.2,2.4,.6,.6,coral) limb(s,2.4,-2.2,2.4,-2.6,-2.6,1.8,.6,.6,coral) limb(s,2.4,2.2,2.4,-2.6,2.6,1.8,.6,.6,coral)
      s.node=TOOL bond(s,TOOL,13,0,0,BUTT,0,0,0,.7,.7,0x7a5a3e) limb(s,12,0,0,17.4,0,0,.95,.2,iron) for d=-1,1,2 do limb(s,15,0,d*.3,13,0,d*2.1,.6,.25,iron) end limb(s,-1.6,0,0,2,0,0,1,1,shell)
      bond(s,TOOL,9.4,0,0,LAMP,0,0,-.8,.35,.35,brass)
    end
    s.node=POOL Rig.pool(s,0,0,.1,8,8,0x12262e)
    for i=0,DROPS-1 do s.node=DROP+i ball(s,0,0,0,.75,i%2==0 and 0x8fd6dc or 0x4f9fae,Rig.SHEEN) end
    s.m.lamps={{LAMP,0,0,-3.4,28,{140,245,150}}}
  end
  -- The ends of the anchor, the harpoon and the cutlass on the axes of the weapon.
  local ends={anchor={{13.9,0},{11.6,5.6},{11.6,-5.6}},harpoon={{17.4,0}},lantern={{11.8,1.6}}}
  -- Place one loose end: it hangs down, and the current lifts it. The function place sets the way of the chest and the current first.
  local X,Y,FLOW,SWING,TURN,CLOCK=1,0,0,0,0,0
  local function hang(n,x,y,z,long,back,side,phase,least)
    local wave=sin(CLOCK*.75+phase)
    local far=back+FLOW*long*.75+(.25+.5*FLOW)*wave-SWING
    side=side+TURN+.35*wave
    spot(n,0,x-X*far-Y*side,y-Y*far+X*side,z-long*(1-.45*min(1,FLOW))+.3*FLOW*sin(CLOCK*1.5+phase))
    B.above(n,least or .7)
  end
  local function place(s,p,C,D)
    local m,o=s.m,s.o
    local G=B.GROUND
    local arm,w,clock,step=m.arm,m.w,TAU*p.time,TAU*p.step
    local kind=o.kind
    local fall=p.fall
    local gait=min(1,p.pace)*(1-fall)
    -- The current pulls all loose things back while he walks.
    local pull=gait*(1+.5*min(1,p.run))+C[W.sail]
    s.fire=(1-ease((fall-.72)/.14))*(1+.1*sin(clock*2.5)+.06*sin(clock*4.25))
    local lid,jaw=keep(C[W.lid],0,1),max(0,C[W.jaw])
    spot(EYE,HEAD,3,1.3,.7) Z[EYE]=(lid>.8 or fall>.85) and 0 or 1+.25*max(0,C[W.flare])
    joint(JAW,HEAD,.6,0,-1.9-.8*jaw,0,.45*jaw,0)
    for i=0,1 do
      local close=keep(1+(i==0 and C[W.palm] or C[W.fist]),-.3,1)
      for j=0,1 do spot(FINGER+i*2+j,FORE+i,arm+3.2-1.6*close,(j-.5)*(2-.6*close),-1.5*close) end
    end
    local ux,uy=B.along(CHEST,0,0) local h=1/max(.3,sqrt(ux*ux+uy*uy)) ux,uy=ux*h,uy*h
    local swing=keep((D[W.lean]-C[W.lean])*3+(D[W.fore]-C[W.fore])*.2,-2,2)
    local turn=keep((D[W.turn]-C[W.turn]+D[W.yaw]-C[W.yaw])*4,-2.5,2.5)
    X,Y,FLOW,SWING,TURN,CLOCK=ux,uy,pull,swing,turn,clock
    local x,y,z=B.where(HIP)
    for i=0,2 do for j=0,1 do
      local side=((i-1)*2.6+(j==0 and 1.5 or -1.5))*w
      hang(TAILS+i*2+j,x-ux*2.6*w,y-uy*2.6*w,z+2,i==1 and 8.6 or 7.4,1.2,side,i*1.9+j*.7,.8)
    end end
    for i=0,2 do
      local a,b,c=B.where(JAW)
      local q=(i-1)*1.3
      hang(WEED+i*2,a+ux*1.9,b+uy*1.9,c-.8,2.8,-.3,q,i*1.4,.7) hang(WEED+i*2+1,a+ux*1.9,b+uy*1.9,c-.8,5.6-abs(i-1),0,q*1.1,i*1.4-.9,.7)
    end
    x,y,z=B.where(HEAD)
    if kind=='lantern' then hang(HAIR,x-ux*3.4,y-uy*3.4,z+1,4.2,1.4,.8,2)
    elseif kind=='anchor' then hang(HAIR,x-ux*1.6,y-uy*1.6,z+3,5,1,-3.8,2)
    else for i=0,4 do local a=(i-2)*.95+pi hang(HAIR+i,x-ux*.6,y-uy*.6,z+1,7.4-abs(i-2)*.7,-cos(a)*3.1,sin(a)*3.7,i*1.7) end end
    -- The weapon.
    if fall>0 then
      local a,b,c=B.where(TOOL,G)
      local u,v,q=B.along(TOOL,0,G)
      local k=ease((fall-.3)/.25)
      aim(TOOL,G,a+(4-a)*k,b+(-9-b)*k,c+(1-c)*k,u+(.8-u)*k,v+(-.6-v)*k,q*(1-k)+.02) joint(TOOL,TOOL,0,0,0,0,0,1.5*k)
    else
      B.raise(TOOL,ends[kind],.6-(p.act=='heavy' and B.landed() and 1.6*p.k or 0))
    end
    -- The lamp hangs down from the hand, the pole or the harpoon, and it swings.
    local lx,ly,lz
    if kind=='lantern' then lx,ly,lz=B.where(HAND)
      if fall>0 then local k=ease((fall-.42)/.16) lx,ly,lz=lx+(7-lx)*k,ly+(9.5-ly)*k,lz+(6.2-lz)*k end
    elseif kind=='anchor' then
      local a,b,c=B.where(CHEST)
      local tx,ty,tz=B.along(CHEST,2,0)
      local bow=.35*sin(clock*.5)
      spot(POLE,0,a-ux*3.4+tx*11,b-uy*3.4+ty*11,c+tz*11-1)
      spot(POLE+1,0,a+ux*(1.6-swing*.5)-uy*4.4+tx*18,b+uy*(1.6-swing*.5)+ux*4.4+ty*18+turn*.4,c+tz*18+bow)
      if fall>0 then B.above(POLE,1) B.above(POLE+1,1) end
      lx,ly,lz=B.where(POLE+1)
    else
      joint(LAMP,TOOL,9.4,0,0,0,0,0) lx,ly,lz=B.where(LAMP)
    end
    local sway=.12*sin(clock*.75)+.1*sin(step*2)*gait+.12*swing
    local side=.1*sin(clock*.5+1)+.08*turn
    local tilt=fall>0 and ease((fall-.5)/.2)*1.35 or 0
    joint(LAMP,0,lx,ly,lz-.7,0,-(sway+.35*pull)+tilt,side)
    B.above(LAMP,fall>0 and 6.4-4.4*min(1,tilt) or 6.6)
    -- The wet place below him, and the water that runs out of him.
    local pz=-C[W.pz]
    local wet=max(ease(pz/6),ease((fall-.45)/.35))
    spot(POOL,G,fall>0 and 4*wet or 0,0,.1) stretch(POOL,.2+wet,.2+wet,1) Z[POOL]=wet>.03 and 1 or 0
    local t,start,big,cx,cy=0,2,1,0,0
    if fall>0 then t,start,big,cx=(fall-.5)/.22,3,1.7,4
    elseif p.act=='rise' then t,start,big=(p.u-.12)/.4,3,1.5
    elseif p.act=='flinch' then t,big=(p.u-.08)/.5,1.1
    elseif p.act=='heavy' then t=K.after(p,.55,.2) local a,b=B.where(TOOL,G) local u,v=B.along(TOOL,0,G) cx,cy=a+u*11,b+v*11
    elseif p.act=='cough' then t,cx=(p.u-.4)/.3,6 end
    K.burst(DROP,DROPS,t,cx,cy,start,big,5)
    if t<=0 or t>=1 then
      -- At rest a drop falls from him now and then.
      for i=0,1 do
        local q=(p.time*.5+i*.5)%1
        local a,b,c=B.where(i==0 and FORE+1 or JAW)
        if q<.4 and fall==0 and pz<1 then spot(DROP+i,0,a,b,max(.4,c*(1-(q/.4)^2))) Z[DROP+i]=.7*min(1,q*20) end
      end
    end
    if pz>.3 then
      -- He goes into the wet place. Things that hang from him go with him.
      local cz=B.height(HEAD,0,0,3)
      local top,waist=ease((cz-2)/3),ease(B.height(HIP,0,0,0)/3)
      for n=WEED,WEED+5 do Z[n]=top end for n=HAIR,HAIR+4 do Z[n]=top end for n=TAILS,TAILS+5 do Z[n]=waist end
      Z[LAMP]=ease((kind=='anchor' and B.height(POLE,0,0,0) or kind=='harpoon' and cz or B.height(HAND,0,0,0))/4) s.fire=s.fire*Z[LAMP]
      B.bury(TOOL,TOOL,3) Z[TOOL]=Z[TOOL]*ease((B.height(HAND+1,0,0,0)-1)/4)
      B.bury(1,17,2.2) B.bury(JAW,EYE,1.6) B.bury(POLE,POLE+1,1.6)
      -- A part that is nearly gone would show as one dot.
      for n=1,POLE+1 do if Z[n]<.3 then Z[n]=0 end end
    end
    if kind~='lantern' then K.butt(BUTT,TOOL,kind=='anchor' and 5 or 12) end
  end
  -- Each kind stands in its own way.
  local bases={
    lantern={hip=-1,left=-.4,lean=.14,side=.05,nod=.04,cock=-.14,r={-1.05,.8,-1.4,.25},tool={.5,-.1,0},l={-.12,.66,.9,.35},fl={2,.4},fr={-2.2,.7}},
    anchor={hip=-1.6,left=.3,lean=.2,side=-.04,nod=-.06,cock=.1,r={-.62,.62,-1.05,.45},tool={2.35,-.1,.9},l={-1.25,.84,1.6,.2},palm=-.2,fl={2.2,.9},fr={-2.2,1}},
    harpoon={hip=-.6,left=.5,lean=.1,side=-.05,nod=.1,cock=.16,r={-.6,.72,-1.5,.4},tool={1.42,-.06,0},l={-1.2,.86,1.5,.25},palm=-.3,fl={1.8,.3},fr={-2.2,.8}}}
  local function moves(o)
    local long,big=o.kind=='harpoon',o.kind=='anchor'
    -- The words that keep the lamp of the lantern man before him.
    local lamp=o.kind=='lantern' and {-.2,.74,1,.35}
    local function l(...) return lamp or {...} end
    local carry=big and {r={-.62,.62,-1.05,.45},tool={2.35,-.1,.9}} or long and {r={-.7,.8,-1.4,.4},tool={.9,-.1}} or {r={-1.2,.86,-1.5,.3},tool={-.1,-.2}}
    -- He leans into the current, drags one foot after the other, and each step stops for a moment.
    local function wade(hip,side,arm,push) return also(carry,{hip=hip,fore=push,left=1.1*side,lean=.46+.06*push,nod=-.26,side=-.07*side,cock=.12*side,turn=.14*arm,l=lamp and {-.1+.1*arm,.82,.8,.35} or {-.35+.2*arm,.88,.9,.4},palm=-.6}) end
    local function haste(hip,side,arm) return also(carry,{hip=hip,fore=.6,left=.8*side,lean=.62,nod=-.4,turn=.18*arm,jaw=.5,l=lamp and {.1,.9,.7,.4} or {.05+.15*arm,.94,.5,.4},palm=-.9}) end
    local under={pz=big and -54 or -42,lean=.1,nod=-.2,r={-.2,.8,-1.2,.4},l={.5,.95,.9,.5},palm=-.8}
    local high=long and {.35,.5,-1.5,.8} or {1.5,.92,-.8,.8}
    return {
      rest={{0,{}},{.25,{hip=-1.5,side=.09,cock=-.05,lean=.16}},{.5,{gaze=.18,left=.5}},{.62,{jaw=.25,nod=.1}},{.75,{hip=-1.5,side=-.03,gaze=-.1}},{.9,{gaze=-.14}}},
      alert={{hip=-2,lean=.28,nod=-.16,jaw=.35,flare=1,r=long and {-.6,.66,-1.5,.5} or big and {-.4,.7,-1.4,.6} or {-.3,.72,-1.6,.5},tool=long and {.3,-.05} or big and {2,-.2} or {1.1,-.2},l=l(-.2,.8,1,.4),palm=-.8,fl={2.8,.6},fr={-2.6,1}}},
      walk={{0,wade(-2,0,-1,0)},{.18,wade(-1.2,.7,-.4,.8)},{.36,wade(-1.4,1,.7,-.3)},{.5,wade(-2,0,1,0)},{.68,wade(-1.2,-.7,.4,.8)},{.86,wade(-1.4,-1,-.7,-.3)}},
      run={{0,haste(-2,0,-1)},{1/4,haste(-.6,1,0)},{2/4,haste(-2,0,1)},{3/4,haste(-.6,-1,0)}},
      blow=long and {{
        {hip=-1,fore=-1.8,lean=.02,turn=-.7,yaw=-.2,jaw=.3,r={-.4,.4,-1.7,.7},tool={.05,.5},l={0,.85,.8,.4},palm=-.6,fl={2.8,.5},fr={-2.8,1}},
        {hip=-2.4,fore=3,lean=.38,turn=.5,yaw=.15,jaw=.9,r={.05,1,-.75,.3},tool={-.06,-.5},l={-1.1,.8,1.8,.35},fl={5,.6},fr={-3.4,1,.5}},
        {hip=-2,fore=2.2,lean=.32,turn=.42,yaw=.1,r={-.1,.92,-.75,.3},tool={-.02,-.4},l={-1.1,.8,1.8,.35},fl={4.6,.6},fr={-3.2,1,.4}}}} or {{
        {hip=-.8,fore=-1.2,lean=-.06,turn=-.55,yaw=-.15,jaw=.3,r={1.3,.86,-1.3,.8},tool={2.2,-.3},l=l(-.4,.8,1.1,.4),fl={2.8,.5},fr={-2.6,1}},
        {hip=-2.6,fore=2.4,lean=.46,turn=.45,yaw=.1,jaw=.9,r={-.4,1,-.3,.3},tool={-.3,.1},l=l(-1,.8,1.7,.35),fl={4.6,.6},fr={-3.2,1,.4}},
        {hip=-2.2,fore=1.8,lean=.4,turn=.6,yaw=.15,jaw=.4,r={-.8,.95,.4,.3},tool={-.4,.6},l=l(-1,.8,1.7,.35),fl={4.4,.6},fr={-3,1,.3}}},{
        {hip=-1,fore=-.8,lean=.04,turn=.7,yaw=.2,jaw=.3,r={-.3,.75,.5,.4},tool={.3,1.4},l=l(-.8,.7,1.6,.4),fl={2.8,.5},fr={-2.4,1}},
        {hip=-2.2,fore=1.8,lean=.34,turn=0,jaw=.8,r={-.3,1,-.6,.4},tool={-.05,-.1},l=l(-1,.8,1.8,.4),fl={4,.6},fr={-3,1,.3}},
        {hip=-1.8,fore=1.2,lean=.26,turn=-.55,yaw=-.15,r={-.3,.95,-1.8,.4},tool={.05,-1},l=l(-.8,.8,1.7,.4),fl={3.6,.6},fr={-2.8,1,.2}}}},
      heavy={up={{.6,{hip=0,fore=-1.4,lean=-.2,nod=-.05,jaw=.3,r=high,tool=long and {2,-.1} or {2.5,0},grip=long and 4 or big and -2.6 or nil,l=big and {1.3,.9,.6,.8} or l(.1,.7,1.2,.5),fl={2.8,.6},fr={-2.6,1}},0,0},{1,{hip=.6,fore=-2,lean=-.3,nod=-.05,jaw=.5,r=long and {.5,.5,-1.5,.9} or {1.75,.96,-.7,.8},tool=long and {2.2,-.1} or {2.9,0},grip=long and 4 or big and -2.6 or nil,l=big and {1.5,.92,.5,.8} or l(.2,.72,1.2,.5),fl={2.8,.6,.2},fr={-2.6,1,.4}}}},
        hit={hip=-4.6,fore=3,lean=.86,nod=-.3,jaw=1.1,r={-.7,1,-.3,.3},tool={-.5,0},grip=long and 4 or big and -2.6 or nil,l=big and {-.7,1,.4,.3} or l(-1,.85,1.6,.4),fl={5,1},fr={-3.8,1.1,.6}},
        back={{0,{hip=-5,fore=3,lean=.92,nod=-.3,jaw=.8,r={-.78,1,-.3,.3},tool={-.55,0},grip=long and 4 or big and -2.6 or nil,l=big and {-.78,1,.4,.3} or l(-1,.85,1.6,.4),fl={5,1},fr={-3.8,1.1,.6}},0,0},{.45,{hip=-4.2,fore=2.4,lean=.78,nod=-.2,jaw=.2,r={-.8,.96,-.4,.3},tool={-.5,0},l=l(-1,.85,1.3,.4),fl={4.6,.9},fr={-3.6,1.1,.5}},0,0},{.78,{hip=-2,lean=.3,r={-.9,.85,-1.2,.3},tool=big and {1,-.1} or {.4,-.1}}}}},
      sweep={up={{.6,{hip=-1.8,lean=.14,turn=-.95,yaw=-.45,jaw=.3,r={-.5,.9,-2.1,.4},tool={.05,-1.1},l=l(-.6,.7,.7,.4),fl={3,.7},fr={-2.6,1.1}},0,0},{1,{hip=-2.2,lean=.18,turn=-1.2,yaw=-.55,jaw=.4,r={-.5,.95,-2.2,.4},tool={.05,-1.3},l=l(-.6,.7,.6,.4),fl={3,.7},fr={-2.6,1.1}}}},
        hit={hip=-2.8,fore=1.2,lean=.32,turn=.05,jaw=.9,r={-.45,1,-.5,.4},tool={-.1,.05},l=l(-1,.85,1.9,.4),fl={3.8,.7},fr={-2.8,1.1,.3}},
        back={{0,{hip=-2.4,fore=1,lean=.26,turn=1.1,yaw=.5,jaw=.4,r={-.45,.96,.4,.4},tool={-.05,1.1},l=l(-1,.85,2.2,.4),fl={3.8,.7},fr={-2.8,1.1,.4}},0,0},{.45,{hip=-1.8,fore=.5,lean=.2,turn=.55,yaw=.25,r={-.7,.85,-.5,.35},tool={.3,.4},l=l(-1,.85,1.7,.35),fl={3,.6},fr={-2.6,1,.2}}}}},
      -- The free hand shoots out and pulls the foe to him.
      grab={mark=.5,{.24,{hip=-1.6,fore=-1.4,lean=.06,turn=.5,yaw=.15,jaw=.4,l={-.2,.42,1.4,.6},palm=-1,r={-1,.8,-1.7,.4},fl={2.4,.5},fr={-2.8,1}},0,0},{.5,{hip=-2.6,fore=3.2,lean=.5,turn=-.45,yaw=-.1,nod=-.2,jaw=1,l={-.05,1,.2,.3},palm=-1.1,r={-1.2,.8,-1.9,.4},fl={5,.7},fr={-3.4,1.1,.5}},1.8,0},{.58,{hip=-2.6,fore=3,lean=.48,turn=-.45,yaw=-.1,nod=-.2,jaw=.8,l={-.05,.98,.2,.3},palm=.1,r={-1.2,.8,-1.9,.4},fl={5,.7},fr={-3.4,1.1,.5}}},{.76,{hip=-2,fore=-.6,lean=.1,turn=.3,yaw=.1,jaw=.6,l={-.3,.5,1,.5},palm=.1,r={-1.1,.8,-1.7,.4},fl={3,.5},fr={-2.8,1}}}},
      sink={enter={{.3,{hip=-1,lean=.1,nod=-.2,jaw=.5,r={-.4,.8,-1.6,.5},l={-.1,.85,1.4,.5},palm=-.6},0,0},{1,under}},stay={{0,under},{.5,under}}},
      -- A hand comes out of the wet place first. He pulls himself up and shakes off the water.
      rise={{0,under,0,0},{.24,also(under,{pz=-26,l={1.1,1,.7,.7}})},{.4,also(under,{pz=-20,l={.2,.95,.9,.5},jaw=.4})},{.66,{hip=-1,pz=0,lean=.4,nod=.2,jaw=.6,r={-1,.9,-1.6,.4},l={-1,.9,1.5,.4},palm=-.4,fl={2.4,.6},fr={-2.2,.9}},0,0},{.8,{hip=-.4,lean=-.04,nod=-.3,jaw=.9,r={-.8,.9,-1.8,.4},l=l(-.8,.9,1.8,.5),palm=-.6}}},
      roar={{.2,{hip=-2.2,lean=.4,nod=.34,lid=.6,r={-.9,.7,-1.2,.4},l=l(-.8,.6,1,.4),fl={2.6,.6},fr={-2.4,1}},0,0},{.38,{hip=0,fore=.4,lean=-.2,nod=-.5,jaw=1.4,flare=2,r={-.2,.92,-2,.6},l=lamp and {1.2,.92,1,.8} or {.1,.92,2,.6},palm=-1,fl={2.6,.7},fr={-2.4,1}},1.7,0},{.8,{hip=-.2,fore=.5,lean=-.16,nod=-.44,jaw=1.3,flare=1.6,r={-.25,.92,-2,.6},l=lamp and {1.1,.92,1,.8} or {.05,.92,2,.6},palm=-1,fl={2.6,.7},fr={-2.4,1}},0,0},
        more=function(C,u,g) local k=g*ease((u-.36)/.05)*ease((.88-u)/.1) C[W.side]=C[W.side]+.05*k*sin(u*70) C[W.jaw]=C[W.jaw]-.2*k*(1+sin(u*92)) end},
      flinch={{.18,{hip=-1.4,fore=-2,lean=-.2,turn=.35,side=.12,nod=-.25,cock=.2,jaw=.7,lid=.6,r={-.6,.8,-1.9,.5},l=l(-.1,.8,1.7,.6),palm=-.6,fl={.8,.4,-.2,.8},fr={-3.4,1}},0,0},{.6,{hip=-1.6,fore=-.4,lean=.24,side=-.04,nod=.1}}},
      -- He coughs up sea water.
      cough={{.22,{hip=-1.6,lean=.3,nod=.2,jaw=.2,l=l(-.5,.5,.4,.5)},0,0},{.4,{hip=-2.4,lean=.6,nod=.3,jaw=1.1,l=l(-.5,.5,.3,.5)},1.6,0},{.5,{hip=-2,lean=.46,nod=.2,jaw=.4,l=l(-.5,.5,.3,.5)}},{.6,{hip=-2.4,lean=.58,nod=.3,jaw=1,l=l(-.5,.5,.3,.5)},1.4,0},{.78,{hip=-1.6,lean=.3,nod=.1,jaw=.2}}},
      -- He looks for the way with his lamp.
      search={{.2,{gaze=.6,turn=.25,lean=.24,nod=-.1,l=lamp and {.35,.9,1.7,.6} or {.3,.6,1.2,.8},palm=-.4},0,0},{.42,{gaze=.65,turn=.28,lean=.26,nod=-.1,flare=1,l=lamp and {.35,.92,1.8,.6} or {.3,.6,1.2,.8},palm=-.4},0,0},{.62,{gaze=-.6,turn=-.25,lean=.24,nod=-.1,l=lamp and {.35,.9,-.1,.6} or {.3,.6,.4,.8},palm=-.4},0,0},{.82,{gaze=-.65,turn=-.28,lean=.26,nod=-.1,flare=1,l=lamp and {.35,.92,-.2,.6} or {.3,.6,.4,.8},palm=-.4},0,0}},
      -- A slow current moves him to one side and back.
      sway={{.28,{left=2,side=.22,cock=-.26,hip=-1.8,l=l(-.8,.92,2.1,.4),palm=-.7,sail=.45},0,0},{.66,{left=-2,side=-.22,cock=.26,hip=-1.8,l=l(-.8,.92,1.3,.4),palm=-.7,sail=.45},0,0}},
      -- He goes down on his knees, the water runs out of him, and he falls on his face. The lamp burns a moment longer.
      fall={{0,{}},{.12,{hip=-1,fore=-1,lean=-.2,nod=-.4,jaw=1.1,r={-.4,.85,-1.7,.5},l=l(-.3,.85,1.6,.5),palm=-.6,fl={1.4,.5},fr={-2.4,.8}}},{.34,{hip=-6,fore=1,lean=.34,nod=.3,jaw=.7,r={-1.2,.9,-1.1,.3},l={-1.1,.8,1.2,.3},palm=-.4,fl={-1,.6,1.2},fr={-3.4,.8,1.3}},1.5,0},{.46,{hip=-6,fore=.6,lean=.12,nod=-.3,jaw=1.1,r={-1.1,.9,-1.5,.3},l={-.8,.85,1.6,.4},palm=-.6,fl={-1,.6,1.2},fr={-3.4,.8,1.3}},0,0},
        {.62,{hip=0,lean=.1,nod=-.3,pitch=1.5,px=-10,pz=3,jaw=.7,r={1.9,.9,-1.6,.6},l={2.2,.95,1.4,.6},palm=-.8,fist=-.8,fl={-1.4,.4,1.4,.6},fr={-2,.6,1.4,.4}},2.2,0},{.68,{hip=0,lean=.06,nod=-.2,pitch=1.46,px=-10,pz=3.8,jaw=.5,r={1.9,.9,-1.6,.6},l={2.2,.95,1.4,.6},palm=-.8,fist=-.8,fl={-1.4,.4,1.4,.6},fr={-2,.6,1.4,.4}}},{.76,{hip=0,lean=.08,nod=-.1,gaze=.3,pitch=1.52,px=-10,pz=2.9,lid=.4,jaw=.4,r={1.9,.9,-1.6,.6},l={2.2,.95,1.4,.6},palm=-.7,fist=-.7,fl={-1.4,.4,1.4,.4},fr={-2,.6,1.4,.3}},0,0},{1,{hip=0,lean=.08,nod=-.08,gaze=.34,pitch=1.53,px=-10,pz=2.8,lid=1,jaw=.35,r={1.9,.9,-1.6,.6},l={2.2,.95,1.4,.6},palm=-.6,fist=-.6,fl={-1.4,.4,1.4,.4},fr={-2,.6,1.4,.3}},0,0}}
    }
  end
  M.sailor=B.plan{acts={'flinch','roar','heavy','sweep','grab','rise','sink','cough','search','sway'},
    idle={{'search',3.6},{'cough',2.4},{'sway',4}},held=.8,joins={rise='sink'},
    base=function(o) return bases[o.kind] end,moves=moves,draw=draw,place=place,falls=2,anger=true,gait={18,46,1.5},fast=.6,face=.28,
    measure=function(m,o)
      if o.kind=='anchor' then return {step=.8,armed=true,long=18,hip=12,sh=23,shin=5,arm=6.4,w=1.24} end
      return {step=.8,armed=true,long=o.kind=='harpoon' and 18 or 12,hip=13,sh=23.6,shin=5.5,arm=6.1,w=.94} end}
end
