-- The thunder ox. It has the body of a great ox without horns, a hide like wet blue stone, a mane of sparks, eyes like lamps, and one
-- thick leg in the middle. It moves in jumps: the leg bends, the body flies, and the whole weight lands on one broad hoof.
local O={}
local sin,cos,pi,max,min,abs,sqrt,floor,atan2=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor,math.atan2
local TAU=2*pi

function O.models(M,kit)
  local W=require('more.wildtales.body').open(M,kit)
  local Rig,ROOT,bend=kit.Rig,kit.ROOT,kit.bend
  local bond,limb,egg,dot=Rig.bond,Rig.limb,Rig.egg,Rig.dot
  local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
  local T=M.beast.tools
  local ease,swell,parts=T.ease,T.swell,T.parts
  local where,GROUND=W.where,W.GROUND
  local BODY,CHEST,RUMP,NECK,SKULL,JAW,EYES,EAR,THIGH,SHANK,CANNON,HOOF=1,2,3,4,5,6,7,8,10,11,12,13
  -- The tail has four links. SPIKE are the sparks of the mane, LOOSE the ones that jump out of it, BOLT the lightning around the body,
  -- FOAM the ring of a swimmer, and VEIN the light in the cracks of the hide on the chest, the body and the rump. FRINGE are the loose
  -- locks of the mane on the left, on the right and below the neck.
  local TAIL,SPIKE,SPIKES,LOOSE,LOOSES,BOLT,BOLTS,FOAM,RING,VEIN,FRINGE=14,30,16,46,8,54,7,61,12,75,78
  -- The height of the body at rest, the parts of the leg with the hoof, and the size of the head.
  local STAND,A,B,C,HEEL,HR=15,5.5,5.3,3.8,1.9,3.5
  -- The ground that two jumps cover in a walk and in a run. motion.lua and the leg use the same numbers, so the hoof does not slide.
  local WALK,RUN=36,72

  -- The controls of the body. x, y, z shift it, and up is its own height in a jump. pitch, yaw and roll turn it. neck, side, long, face,
  -- turn and tilt move the head. hx and hz shift the hoof. jaw, ear and shut go from 0 to 1. tail lifts the tail, and wag turns it.
  -- glow is the size of the mane, run the place of a wave of light in it, lamp the size of the eyes, bolt the strength of the lightning,
  -- strike the way of the lightning to the ground, burst the progress of the sparks below the hoof, press the weight on the body, deep
  -- the depth in the water and lie the way to the ground.
  -- hang swings the locks of the mane to the back, and sway swings them to the side.
  local c={}
  local function clear()
    c.x,c.y,c.z,c.up,c.pitch,c.yaw,c.roll,c.neck,c.side,c.long,c.face,c.turn,c.tilt,c.hx,c.hz=0,0,0,0,0,0,0,0,0,1,0,0,0,0,0
    c.jaw,c.ear,c.shut,c.tail,c.wag,c.glow,c.run,c.lamp,c.bolt,c.strike,c.burst,c.press,c.deep,c.lie,c.hang,c.sway=0,0,0,0,0,1,-1,1,0,0,-1,0,0,0,0,0
  end

  local acts={}
  function acts.flinch(k,u)
    local a=k*(1-ease((u-.3)/.7))
    c.pitch,c.x,c.neck,c.face,c.side=c.pitch-.2*a,c.x-2.4*a,c.neck-.5*a,c.face-.45*a,c.side+.4*a
    c.up=c.up+1.8*sin(pi*min(1,u/.4))*k
    c.jaw,c.ear,c.glow,c.hang=.6*a,a,c.glow+.7*a,-.6*sin(u*TAU*1.5)*k*(1-u)
  end
  -- Thunder. The body stretches up on its leg, and the light runs over the mane from the head to the back.
  function acts.roar(k,u)
    local a,b=k*swell(u,.2,.8),k*(1-ease((u-.12)/.1))
    local s=sin(u*TAU*12)*a
    c.pitch,c.z,c.x=c.pitch-.24*a+.1*b,c.z+2*a-1.6*b,c.x-.8*a
    c.neck,c.face,c.long=c.neck-.42*a+.34*b,c.face-.62*a+.05*s+.2*b,c.long+.14*a
    c.jaw,c.ear,c.y,c.tail=a*(.92+.08*s),a,c.y+.12*s,c.tail+.9*a
    c.glow,c.run,c.lamp=c.glow+.5*a,a>.2 and (u*3.2)%1 or -1,c.lamp+.3*a
    c.bolt,c.hang,c.sway=.55*a,.24*a+.06*s,.3*s
  end
  -- It leans back on its leg, and then it throws its bare forehead forward and down.
  function acts.heavy(k,u,w,h,f)
    w,h,f=parts(u,w,h,f)
    w,h,f=w*k,h*k,f*k
    c.pitch=c.pitch-.52*w+.42*h+.16*f
    c.x,c.z=c.x-3.4*w+6*h+2.4*f,c.z-1.6*w-2.6*h-1.8*f
    c.neck,c.face,c.long=c.neck+.42*w+.5*h+.3*f,c.face+.1*w+.86*h+.4*f,c.long-.06*w+.22*h
    c.ear,c.jaw,c.tail=max(w,h),.3*w+.35*f,c.tail+1.1*w-.3*h
    c.side=c.side+.05*sin(u*TAU*5)*w
    c.glow,c.lamp=c.glow+.5*w+.9*h,c.lamp+.25*w
    c.bolt,c.press,c.hang=max(c.bolt,.9*h),.7*h,-.3*w+.8*h-.35*f
    if u>.3 and f>0 then c.burst=min(1,(1-f/k)*1.4) end
  end
  -- A very high jump. The rules lift the figure, and air is 1 while it is above the ground.
  function acts.leap(k,u,w,h,f,air,_,p)
    w,h,f=parts(u,w,h,f)
    w,h,f=w*k,h*k,f*k
    local g=w*(1-air)
    local at=(p.at or 1)<1 and p.at or .45
    local down=ease((u/at-.62)/.3)
    local a=(w+h)*air
    c.z=c.z-6*g+1.6*a*(1-down)-5.6*h*(1-air)-3.6*f
    c.pitch=c.pitch+.12*g+(-.42*(1-down)+.26*down)*a+.12*h+.05*f
    c.x=c.x-1.2*g
    c.neck,c.face=c.neck+.42*g-.2*a+.3*h+.25*f,c.face+.2*g+(-.3+.7*down)*a+.35*h+.2*f
    -- The leg pushes off, folds below the belly and reaches for the ground again.
    c.hx,c.hz=c.hx+(-3*(1-down)+2.6*down)*a,c.hz+4.4*sin(pi*max(0,min(1,u/at*1.5-.42)))*a
    c.ear,c.jaw,c.tail=max(w,h),.4*a+.5*f,c.tail+.4*g+(-.6+2.2*down)*a
    c.glow,c.lamp=c.glow+.4*g+.8*a+.4*h,c.lamp+.2*w
    c.press,c.hang=h,.3*g+(.7*(1-down)-.8*down)*a+.5*h
    c.side=c.side+.05*sin(u*TAU*5)*g
    if u>=at and f+h>0 then c.burst=min(1,(u-at)/(1-at)*1.5) end
  end
  -- The hoof strikes the ground with the whole weight. After a leap this is only the landing.
  function acts.slam(k,u,w,h,f,air,_,p)
    local at=(p.at or 1)<1 and p.at or .45
    if p.joined then u,at,w,h,f=.45+.55*u,.45,0,0,0 end
    w,h,f=parts(u,w,h,f)
    w,h,f=w*k,h*k,f*k
    local v=u/at
    -- A deep bend, a jump on the spot, and the blow.
    local g,j=w*ease(v/.2)*(1-ease((v-.34)/.16)),max(0,min(1,(v-.42)/.58))
    c.z=c.z-5.6*g-6.2*h-5.6*f
    c.up=c.up+(v<1 and 8*4*j*(1-j)*w or 0)
    c.hz,c.hx=c.hz+4.2*sin(pi*j)*w,c.hx+1.6*sin(pi*j)*w
    c.pitch=c.pitch-.1*g-.2*sin(pi*j)*w+.12*h+.08*f
    c.neck,c.face=c.neck+.2*g-.1*w*(1-g)+.5*h+.42*f,c.face-.1*w+.42*h+.3*f
    c.ear,c.jaw,c.tail=max(w,h),.3*w+.5*f,c.tail+1.4*j*w-.4*h
    c.glow,c.bolt,c.lamp,c.press=c.glow+.5*w+1.1*h+.2*f,max(c.bolt,h,.7*ease((f-.6)/.4)),c.lamp+.3*max(w,h),h+.5*f
    c.hang=.4*g-.6*sin(pi*j)*w+.7*h
    if u>=at and k>0 then c.burst=min(1,(u-at)/(1-at)*1.25) end
  end
  -- Three fast jumps with a low head. Before them it bends its leg and rocks, and after them it breathes hard.
  function acts.charge(k,u,w,h,f,_,gait)
    local still=u<1 and k*(1-gait) or 0
    local before,after=still*w,still*ease(f*8)
    k=k-after
    local beat=sin(u*TAU*6)
    c.pitch,c.neck,c.face=c.pitch+.1*k,c.neck+.42*k,c.face+.5*k
    c.ear,c.tail,c.long=k,c.tail+.6*k,c.long+.1*k
    c.z,c.x,c.pitch=c.z-(3.4+.7*beat)*before,c.x-(2+.6*beat)*before,c.pitch+.05*beat*before
    c.glow,c.lamp=c.glow+.7*k,c.lamp+.2*k
    if after>0 then
      local breath=sin(u*TAU*8)
      c.z,c.pitch,c.neck,c.face,c.jaw=c.z-1.8*after,c.pitch+.05*after,c.neck+(.6+.06*breath)*after,c.face+.4*after,(.6+.25*breath)*after
      c.press=.25*breath*after
    end
  end
  -- Lightning jumps from the mane to the ground on all sides.
  function acts.spark(k,u,w,h,f)
    w,h,f=parts(u,w,h,f)
    local a=k*max(h,min(1,f*1.8))
    w=w*k
    local s=sin(u*TAU*15)
    c.z,c.pitch=c.z-3.4*w+1.2*a,c.pitch+.08*w-.12*a
    c.neck,c.face=c.neck+.5*w-.3*a,c.face+.35*w-.4*a
    c.jaw,c.ear,c.tail=.8*a,max(w,a),c.tail+.8*(w+a)
    c.y,c.roll=c.y+.16*s*(w*.6+a),c.roll+.025*s*a
    c.glow,c.run=c.glow+.6*w+1.1*a,w>0 and (u*6)%1 or -1
    c.lamp,c.bolt,c.strike,c.hang,c.sway=c.lamp+.4*(w+a),max(.25*w,a),a,-.2*w+.3*a,.8*s*a
  end
  function acts.look(k,u)
    local a,b=max(-1,min(1,1.7*sin(u*TAU)))*k,k*swell(u,.2,.8)
    c.side,c.turn,c.neck,c.face,c.ear=c.side+.5*a,c.turn+.5*a,c.neck-.2*b,c.face-.08*b,-.3*b
    c.roll=c.roll+.05*a
  end
  -- The hide shakes from the head to the tail, and sparks fly.
  function acts.shake(k,u)
    local a=k*swell(u,.2,.8)
    local s=u*TAU*6
    c.tilt,c.turn,c.roll,c.y=c.tilt+.5*sin(s)*a,c.turn+.25*sin(s)*a,c.roll+.16*sin(s-1)*a,c.y+.4*sin(s-1)*a
    c.neck,c.face,c.z,c.ear=c.neck+.16*a,c.face+.16*a,c.z-.9*a,.5*a*(1+sin(s*2))
    c.wag,c.glow,c.sway=c.wag+.8*sin(s-2.4)*a,c.glow+.5*a,3*sin(s-1.8)*a
  end
  -- It loses its balance and saves itself with a small jump on the spot.
  function acts.skip(k,u)
    local a,j=sin(pi*min(1,u/.55)),max(0,min(1,(u-.4)/.3))
    c.roll,c.y=c.roll+.2*a*k,c.y-1.4*a*k
    c.side,c.tilt,c.wag=c.side-.24*a*k,c.tilt-.2*a*k,c.wag+.7*a*k
    c.up=c.up+3*4*j*(1-j)*k
    c.hz=c.hz+1.6*sin(pi*j)*k
    c.z=c.z-1.6*k*(sin(pi*max(0,min(1,(u-.2)/.2)))+sin(pi*max(0,min(1,(u-.7)/.24))))
    c.ear,c.sway=.4*a*k,1.6*sin(pi*min(1,max(0,u-.12)/.6))*k
  end
  -- It lies on its belly with the leg beside it. The lamps go out, and the mane glows weakly.
  function acts.sleep(k)
    k=ease(k)
    c.lie=k
    c.z=c.z+(5.7-STAND)*k
    c.neck,c.face,c.long,c.side,c.turn=c.neck+.84*k,c.face+.06*k,c.long+.1*k,c.side+.34*k,c.turn+.2*k
    c.ear,c.wag,c.glow,c.shut=.5*k,c.wag+.8*k,c.glow-.62*k,k
  end
  -- Only the back and the head with its two lights are above the water.
  function acts.swim(k)
    k=ease(k)
    c.deep=k
    c.neck,c.face,c.long=c.neck+.3*k,c.face-.12*k,c.long+.1*k
    c.lamp=c.lamp+.15*k
  end
  for _,f in pairs(acts) do W.quiet(f) end

  -- The body sways on its one leg and jumps one time to save itself. Then it falls to the side like a tree, and its lights go out.
  local function die(f)
    local a=min(1,f/.4)
    local b=max(0,min(1,(f-.36)/.32))
    b=b*b*b
    local d=f>.68 and sin(pi*min(1,(f-.68)/.16)) or 0
    local j=max(0,min(1,(f-.17)/.13))
    c.roll=c.roll+.17*sin(a*TAU*1.25)*(1-b)
    c.y=c.y+1.6*sin(a*TAU*1.25)*(1-b)
    c.up=c.up+2.6*4*j*(1-j)
    c.z=c.z-1.8*sin(pi*a)*(1-b)
    local g=1.42*b-.07*d
    joint(ROOT,ROOT,0,STAND*.52*b,5.1*sin(g)+.5*d,.16*b,0,g)
    c.neck,c.face=c.neck-.5*sin(pi*min(1,f*2.1))+.62*b,c.face-.45*sin(pi*min(1,f*2.1))+.15*b
    c.side,c.tilt=c.side-.3*b,c.tilt-.2*b
    c.hx,c.hz=c.hx+2.4*b,c.hz+1.4*b+.8*sin(max(0,f-.7)*26)*max(0,1-(f-.7)/.2)*(f>.7 and 1 or 0)
    c.jaw,c.ear=.75*sin(pi*min(1,f*1.3))+.2*b,.6
    c.tail=c.tail+.6*sin(pi*min(1,f*1.6))-.5*b
    c.glow=c.glow+.5*sin(pi*min(1,f*2.4))
  end
  W.quiet(die) W.quiet(clear)

  -- Where the sparks of the mane stand: on the head, down the neck and on the shoulders, with a tilt to the side.
  local mane={}
  -- The round shape of the chest, the body and the rump, and the crack in each of them. A crack has the form of a bolt, and it goes
  -- through points {x, angle from the top}.
  local skin={{6.1,5.5,6.3,.2,CHEST},{12,5.1,5.1,.2,BODY},{5.9,5,5.6,.4,RUMP}}
  local cracks={{.9,1.3,-1,1.58,.3,1.7,-.7,2.05},{1.3,.95,-.5,1.28,.7,1.42,-.9,1.95},{2.2,.6,-.3,1.02,1.3,1.18,-1.1,1.85}}
  local function build(s,o)
    local m=s.m
    m.size,m.stride,m.held,m.falls,m.tread=o.k or 1,{WALK,RUN,20,55,1.7},.6,2.2,nil
    m.mouth={SKULL,HR*2.1,0,-HR*.5}
    m.idle={{'look',3},{'skip',1.5},{'shake',1.3},{'look',2.6}}
    s.fine=true
    -- The trunk: a deep chest, a round croup, the wet light on the back and a pale belly.
    s.node=RUMP egg(s,0,0,.3,5.8,4.9,5.4,o.c) egg(s,.1,0,1.7,5.1,4,4.4,o.back) egg(s,-2.6,2.4,-.6,2.5,2.4,3,o.dark) egg(s,-2.6,-2.4,-.6,2.5,2.4,3,o.dark)
    bond(s,RUMP,.6,0,.2,CHEST,-.6,0,.1,4.9,5.1,o.c)
    s.node=CHEST egg(s,0,0,.2,6,5.4,6.2,o.c)
    for d=-1,1,2 do egg(s,1.2,d*2.9,-1.1,3.1,2.6,3.6,o.dark) end
    s.node=BODY egg(s,.3,0,-2.1,8.6,4.7,3.9,o.belly)
    s.node=CHEST egg(s,1.9,0,-2.2,4.6,4.3,4.1,o.belly)
    -- Cracks in the stone. Light runs through them when the ox gathers its strength.
    for d=-1,1,2 do for i,q in ipairs(cracks) do
      local r=skin[i]
      for j=1,#q-3,2 do
        local x1,a1,x2,a2=q[j],q[j+1],q[j+2],q[j+3]
        local e=j+3==#q and .12 or .44
        local f1,f2=sqrt(1-(x1/r[1])^2),sqrt(1-(x2/r[1])^2)
        local y1,z1,y2,z2=d*r[2]*f1*sin(a1),r[4]+r[3]*f1*cos(a1),d*r[2]*f2*sin(a2),r[4]+r[3]*f2*cos(a2)
        s.node=r[5] limb(s,x1,y1,z1,x2,y2,z2,.44,e,o.crack)
        s.node=VEIN+i-1 limb(s,x1,y1,z1,x2,y2,z2,.64,e+.16,o.spark2,true)
      end
    end end
    -- One leg, with the strength of four.
    s.node=THIGH egg(s,0,0,.2,4.6,4.2,3.9,o.c) limb(s,0,0,0,0,0,-A,3.6,2.8,o.c)
    s.node=SHANK egg(s,.3,0,-.1,2.9,2.7,2.8,o.back) limb(s,0,0,0,0,0,-B,2.7,2.2,o.dark)
    s.node=CANNON egg(s,-.2,0,0,2.3,2.2,2.4,o.c) limb(s,0,0,0,0,0,-C,2.1,2,o.dark)
    s.node=HOOF
    for i=-2,2 do local a=i*.8+pi limb(s,cos(a)*1.2,sin(a)*1.3,1.3,cos(a)*3.3,sin(a)*3,-1.1,1.2,.35,o.hair) end
    limb(s,0,0,.9,.4,0,.4,2.2,2.3,o.hoof) egg(s,.9,1.6,-1.05,3.6,2,.95,o.hoof) egg(s,.9,-1.6,-1.05,3.6,2,.95,o.hoof) egg(s,1.1,0,-1.25,4.1,3.6,.7,o.rim)
    -- The neck and the head: a broad plate of stone on the forehead, a pale ring around the mouth and a wet nose.
    bond(s,NECK,-1.4,0,-.4,SKULL,-.4,0,-.4,4.3,3.2,o.c)
    s.node=SKULL
    egg(s,HR*.1,0,0,HR*1.02,HR*1.02,HR*1,o.c) limb(s,HR*.62,0,-HR*.2,HR*1.5,0,-HR*.52,HR*.8,HR*.72,o.c)
    egg(s,HR*.6,0,HR*.46,HR*.7,HR*.88,HR*.58,o.back) egg(s,HR*1.7,0,-HR*.56,HR*.6,HR*.92,HR*.66,o.muzzle) egg(s,HR*1.96,0,-HR*.3,HR*.3,HR*.66,HR*.34,o.nose)
    for d=-1,1,2 do
      dot(s,HR*2.22,d*HR*.36,-HR*.32,o.muzzle,1.2,2,2)
      limb(s,HR*1.02,d*HR*.3,HR*.62,HR*.6,d*HR*1.02,HR*.52,HR*.26,HR*.18,o.dark)
      -- Closed lids. The lamps cover them.
      limb(s,HR*.98,d*HR*.56,HR*.14,HR*.72,d*HR*.9,HR*.1,HR*.18,HR*.14,o.crack)
    end
    s.node=JAW limb(s,0,0,0,HR*1.16,0,-HR*.32,HR*.46,HR*.42,o.muzzle) limb(s,HR*.3,0,HR*.12,HR*1.12,0,-HR*.12,HR*.38,HR*.32,0xa83a48)
    s.node=EYES
    for d=-1,1,2 do egg(s,HR*.92,d*HR*.74,HR*.16,HR*.32,HR*.34,HR*.32,o.lamp,true) dot(s,HR*1.12,d*HR*.8,HR*.2,0xfffbe6,2.6,3,3) end
    for i=0,1 do s.node=EAR+i egg(s,0,0,HR*.55,HR*.2,HR*.38,HR*.7,o.dark) egg(s,HR*.14,0,HR*.55,HR*.12,HR*.22,HR*.46,o.inner) end
    -- The tail ends in a spark.
    for i=0,3 do bond(s,i==0 and RUMP or TAIL+i-1,i==0 and -5 or 0,0,i==0 and 2 or 0,TAIL+i,0,0,0,1.15-.17*i,1-.17*i,o.dark) end
    s.node=TAIL+3 egg(s,-.4,0,0,1.5,1.2,1.2,o.hair) limb(s,-.6,0,0,-3,.5,.4,.8,.16,o.spark,true) limb(s,-.6,0,0,-2.2,-.9,-.6,.6,.14,o.spark2,true)
    -- The mane is dark like a storm cloud. It covers the hump and the neck and hangs down on both sides, and sparks stand in it.
    s.node=CHEST egg(s,-1.3,0,3.6,4.7,4,3.9,o.hair)
    s.node=NECK egg(s,.4,0,1.1,4.6,4.3,4.3,o.hair)
    for i=0,1 do
      local d=1-2*i
      s.node=FRINGE+i
      for j=0,2 do limb(s,-2.7+j*2.7,-.3*d,.4,-3.3+j*2.7,(1.5-.2*j)*d,-3.6-(j%2)*1.3,2,.6,o.hair) end
    end
    s.node=FRINGE+2
    for d=-1,1,2 do limb(s,-.6,d*2.8,2.2,-1.2,d*3.8,-1.8,2,.6,o.hair) end
    limb(s,0,0,.2,-.8,0,-4.8,2.3,.6,o.hair)
    s.node=SKULL egg(s,-HR*.3,0,HR*.62,HR*.74,HR*.8,HR*.6,o.hair) limb(s,-HR*.1,0,HR*.9,HR*.98,0,HR*.72,HR*.5,HR*.16,o.hair)
    for i=0,SPIKES-1 do
      local row,d=floor(i/4),(i%4-1.5)/1.5
      local q
      if row==0 then q={SKULL,-.8-abs(d)*.5,d*2.2,HR*1-abs(d)*1.1,d*.66,-.1,.9}
      elseif row==1 then q={NECK,2,d*3.1,4.2-abs(d)*2.2,d*.85,-.5,1.05}
      elseif row==2 then q={NECK,-1.6,d*3.5,4.6-abs(d)*2.3,d*.9,-.7,1.2}
      else q={CHEST,-2,d*3.6,6.6-abs(d)*2.6,d*.85,-.75,1.1} end
      mane[i+1]=q
      s.node=SPIKE+i
      local e=i%2==0 and 1 or -1
      local hue=i%3==1 and o.spark2 or o.spark
      limb(s,0,0,-.5,.4*e,.5,1.7,.95,.66,hue,true) limb(s,.4*e,.5,1.7,-.3*e,-.35,4.3,.68,.12,hue,true)
    end
    for i=0,LOOSES-1 do s.node=LOOSE+i limb(s,-.5,0,.3,.5,0,-.3,.5,.3,i%2==0 and o.spark or o.spark2,true) end
    for i=0,BOLTS-1 do
      s.node=BOLT+i
      local e=i%2==0 and 1 or -1
      local hue=i%3==2 and o.spark or o.spark2
      limb(s,0,0,0,3.4,1.1*e,.9,.62,.5,hue,true) limb(s,3.4,1.1*e,.9,6.2,-1.2*e,-.7,.52,.42,hue,true) limb(s,6.2,-1.2*e,-.7,10,.6*e,.2,.42,.12,hue,true)
    end
    for i=0,RING-1 do s.node=FOAM+i egg(s,0,0,0,1.8-(i%3)*.3,1.8-(i%3)*.3,.36,i%2==1 and 0x8fbfd2 or 0xc4e4ec) end
  end

  -- The lower side of a round part goes no deeper than one unit.
  local function float(n,z0,r)
    local _,_,z=where(n,0,0,z0)
    local t,b=z+r,z-r
    if b>=-.7 then return end
    if t<=.2 then Z[n]=0 return end
    local f=(t+.7)/(2*r)
    local i,d=n*12,(t-.7)*.5-z+z0*(1-f)
    N[i+3],N[i+7],N[i+11]=N[i+3]+N[GROUND*12+2]*d,N[i+7]+N[GROUND*12+6]*d,N[i+11]+N[GROUND*12+10]*d
    stretch(n,1,1,f)
  end
  local function move(s,p)
    W.ground()
    clear()
    local act,u,k,fall=p.act,p.u,p.k,p.fall
    local gait,run=p.pace*(1-fall),min(1,p.run)
    local rest,t=1-gait,TAU*p.time
    local w,h,f,air=p.wind,p.hit,p.follow,p.hop or 0
    -- The balance on one leg: the body never stands quite still.
    local still=rest*(1-fall)*(act=='sleep' and 1-.9*k or 1)
    c.z=.18*sin(t)*still
    c.roll,c.y=.028*sin(t*.5+.7)*still,.35*sin(t*.5+.7)*still
    c.pitch=.014*sin(t*.5)*still
    -- One jump: the hoof stands for the first part and moves back with the ground, and then the body flies.
    local v=(p.step*2)%1
    local stand,way=.42-.08*run,(WALK+(RUN-WALK)*run)*.5
    local land=-1
    if gait>0 then
      local high=4.6+3*run
      if v<stand then
        local x=v/stand
        c.z=c.z-high*4*stand/(pi*(1-stand))*sin(pi*x)*gait
        c.hx=way*(stand*.5-v)*gait
        c.pitch=c.pitch+(.13+.05*run)*cos(pi*x)*gait
        c.press=.8*sin(pi*min(1,x*1.5))*(1-x)*gait
        land=v
      else
        local x=(v-stand)/(1-stand)
        c.up=high*4*x*(1-x)*gait
        c.hx=way*stand*(ease(x)-.5)*gait
        c.hz=(2.2+1.6*run)*sin(pi*x)*gait
        c.pitch=c.pitch-(.13+.05*run)*cos(pi*x)*gait
      end
      -- The head, the ears and the tail follow the body a moment later. The body rolls to the other side in each jump.
      local a=TAU*v
      c.neck=c.neck+(.12*sin(a+.5)+.05*run)*gait
      c.face=c.face+(.1*sin(a+.2))*gait
      c.ear=c.ear+(.25+.45*sin(a-1.2))*gait
      c.tail=c.tail+(.25+.6*sin(a-2.4))*gait
      c.roll,c.hang,c.sway=c.roll+.05*sin(TAU*p.step)*gait,(.16+.4*sin(a-1.6))*gait,sin(TAU*p.step-1)*gait
      c.glow=c.glow+.35*max(0,cos(a))*gait
      if land>=0 then c.burst=min(1,v*2.2) end
    end
    local do_=act and acts[act]
    if do_ and fall==0 then
      do_(k,u,w,h,f,air,gait,p)
      -- A long warning is not still. The body sways above the hoof.
      if w>0 and act~='charge' and air==0 then local a=w*k c.roll,c.y=c.roll+.04*sin(u*TAU*5)*a,c.y+.4*sin(u*TAU*5)*a end
    elseif w+h+f>0 and fall==0 then
      -- The normal blow: a push with the forehead.
      c.x,c.z,c.pitch=c.x-2.6*w+4.4*h+1.8*f,c.z-1.8*w-1.4*h-.8*f,c.pitch-.14*w+.16*h+.05*f
      c.neck,c.face,c.long=c.neck+.5*w+.42*h+.12*f,c.face+.6*w+.62*h+.16*f,c.long+.16*h
      c.ear,c.glow,c.tail=max(w,h),c.glow+.3*w+.7*h,c.tail+.5*w
    end
    if fall>0 then die(fall) end

    local deep,lie=c.deep,c.lie
    local Z0=STAND+c.z+c.up
    if deep>0 then Z0=Z0+(-.2-Z0+.5*sin(t*.5)*rest)*deep end
    if fall==0 then Z0=max(Z0,5.6-6*deep) end
    joint(BODY,ROOT,c.x,c.y,Z0,c.yaw,c.pitch,c.roll)
    joint(CHEST,BODY,4.5,0,.3,c.side*.12,.02*c.press,0)
    joint(RUMP,BODY,-4.9,0,0,-c.side*.06-c.wag*.05,-.03*c.press,0)
    local sq=max(-1,min(1,c.press))
    if sq~=0 then for n=BODY,RUMP do stretch(n,1+.035*sq,1+.05*sq,1-.07*sq) end end
    local a=c.pitch+c.neck
    joint(NECK,CHEST,3.6,0,1.9,c.side,c.neck,0)
    -- The chin stays above the ground.
    local sx,sz=5.4*c.long,1.7*c.long
    local _,_,nz=where(NECK,sx,0,sz)
    local chin=nz-HR*2.25*sin(max(0,c.face))-HR*(1.05+.5*max(0,c.jaw))
    if chin<.3 and fall==0 and deep==0 then sx,sz=sx-(chin-.3)*-sin(a),sz-(chin-.3)*cos(a) end
    -- The loose locks hang down, and they swing after the body.
    local swing=c.hang
    for i=0,1 do joint(FRINGE+i,CHEST,-.7,(3.7)*(1-2*i),2.8,0,-c.pitch*.7+swing,c.roll*-.6+.05*sin(t*.5+i)*still+.12*c.sway) end
    joint(FRINGE+2,NECK,2.6,0,-1.6,0,-a*.8+swing*1.3,-c.roll*.6+.16*c.sway)
    joint(SKULL,NECK,sx,0,sz,c.turn,c.face-a,c.tilt)
    joint(JAW,SKULL,HR*.42,0,-HR*(.46+.1*c.jaw),0,.72*max(0,c.jaw)+.02,0)
    joint(EYES,SKULL,0,0,0,0,0,0)
    local lamp=max(0,c.lamp*(1+.07*sin(t*2))*(1-c.shut*1.3))*(1-ease((fall-.78)/.16))
    Z[EYES]=lamp>.25 and lamp or 0
    if c.shut>.5 then Z[CHEST]=1+.05*sin(t*.5)*k end
    for i=0,1 do local d=1-2*i joint(EAR+i,SKULL,-HR*.3,d*HR*.76,HR*.42,d*.3,-.3-.7*c.ear,-d*(1.55-.75*min(1,c.ear))*(1-.3*fall)) end
    -- The leg: the hoof stands on the ground, the heel moves back when the leg folds, and the knee comes forward.
    local hx,_,hz=where(BODY,0,0,-2.6)
    local gx,gz=c.x*(1-.8*max(w,h,f))+c.hx+(gait>0 and 0 or .2),HEEL+c.up+c.hz
    if act and (act=='heavy' or act=='flinch') then gx=c.hx+.2 end
    if lie>0 then gx,gz=gx+(7.4-gx)*lie,gz+(2.3-gz)*lie end
    -- In the water the leg hangs below the body.
    gz=gz-9*deep
    local gy=lie*4.6
    local d=sqrt((gx-hx)^2+(gz-hz)^2)
    local long=A+B+C
    if d>long*.985 then local g=long*.985/d gx,gz,d=hx+(gx-hx)*g,hz+(gz-hz)*g,long*.985 end
    local lean=.08+1.25*(1-d/long)+atan2(hx-gx,hz-gz)*.4
    if lie>0 then lean=lean+(1.3-lean)*lie end
    local kx,kz=gx-C*sin(lean),gz+C*cos(lean)
    local mx,mz
    mx,mz,kx,kz=bend(hx,hz,kx,kz,A,B,1)
    if deep==0 then mz=max(mz,2.4) end
    joint(THIGH,ROOT,hx,gy*.3,hz,c.yaw,atan2(hx-mx,hz-mz),c.roll*.5)
    joint(SHANK,ROOT,mx,c.y*.5+gy*.6,mz,0,atan2(mx-kx,mz-kz),0)
    joint(CANNON,ROOT,kx,c.y*.2+gy,kz,0,atan2(kx-gx,kz-gz),0)
    -- In the air the hoof hangs, and it turns level again before it lands.
    local toe=min(1,(gz-HEEL)*.22)*(atan2(kx-gx,kz-gz)+.35)
    if gait>0 and v>stand then toe=toe*(1-ease((v-.86)/.12)) end
    joint(HOOF,ROOT,gx,gy,gz,0,max(-.6,min(1.2,toe))*(1-lie)+.12*lie,lie*.2)
    -- The tail starts at the croup. It lies on the ground behind a body that lies.
    local tx,ty,tz=where(RUMP,-5,0,2)
    local cx,cy=where(RUMP,-6,0,2)
    cx,cy=cx-tx,cy-ty
    local l=1/max(.05,sqrt(cx*cx+cy*cy))
    cx,cy=cx*l,cy*l
    for i=0,3 do
      local g=1.15-c.tail*(.55+.16*i)-i*.12+.1*sin(t*.5-i)*still
      if lie>0 then g=g+(1.5-i*.5-g)*lie end
      local b=(c.wag*.5+.22*sin(t*.5-i*.8)*still)*(1+i*.4)
      local x,y=cx*cos(b)-cy*sin(b),cy*cos(b)+cx*sin(b)
      local z=max(1,tz-sin(g)*3)
      local r=sqrt(max(0,9-(tz-z)*(tz-z)))
      tx,ty,tz=tx+x*r,ty+y*r,z
      joint(TAIL+i,GROUND,tx,ty,tz,atan2(-y,-x),g*.5,0)
    end

    -- The sparks of the mane. Their size flickers, and a wave of light runs from the head to the back.
    local power=c.glow
    local bright=1-ease((fall-.45)/.5)
    for i=0,SPIKES-1 do
      local q=mane[i+1]
      local g=.62+.3*sin(t*(2+i%3)+i*2.3)+.16*sin(t*4+i*4.1)
      if act and u<1 then g=g+.22*sin(u*TAU*(9+i%4)+i*2) end
      if c.run>=0 then local x=(i-i%4)/16+.1-c.run g=g+1.1*math.exp(-x*x*38) end
      g=g*power
      if fall>0 then g=g*max(0,min(1,(bright*1.6-(i*5%SPIKES)/SPIKES*.6))) end
      local n=SPIKE+i
      if g<.2 then Z[n]=0
      else
        joint(n,q[1],q[2],q[3],q[4],.5*sin(t*2+i*1.7),q[6]+.18*sin(t*3+i),-q[5]+.16*sin(t*2+i*2.6))
        stretch(n,1,1,q[7]*(.45+.62*g)) Z[n]=min(1.25,.55+.45*g)
      end
    end
    -- The light in the cracks.
    for i=0,2 do
      local g=(power-1.25)*1.1
      if c.run>=0 then local x=.3+i*.3-c.run g=g+1.3*math.exp(-x*x*26) end
      g=g*bright
      local n=VEIN+i
      if g>.3 then joint(n,i==0 and CHEST or i==1 and BODY or RUMP,0,0,0,0,0,0) Z[n]=min(1.25,.6+.5*g) else Z[n]=0 end
    end
    -- Loose sparks rise from the mane. Below a hoof that lands they fly to all sides.
    for i=0,LOOSES-1 do
      local n,g=LOOSE+i,0
      if c.burst>=0 and c.burst<1 then
        local x=c.burst
        local a,r=i*TAU/LOOSES+.3,3.4+(7+(i%3)*2.6)*sqrt(x)
        joint(n,GROUND,gx+cos(a)*r,gy+sin(a)*r,max(.4,.6+(3+i%3*1.6)*4*x*(1-x)*.6),a,x*5+i,0)
        g=1.6*(1-x)
      elseif fall<.5 and deep<.5 then
        local x=(p.time*(i%2==0 and 1 or 1.25)+i*.37)%1
        local q=mane[(i*5)%SPIKES+1]
        local px,py,pz=where(q[1],q[2],q[3],q[4]+2.5)
        joint(n,GROUND,px+sin(i*2.1+x*3)*1.5,py+q[5]*3*x,pz+4.5*x*power,i,x*6,0)
        g=(x<.12 and x/.12 or 1-(x-.12)/.88)*min(1.3,power)*(1-c.shut)
      end
      Z[n]=g>.25 and g or 0
    end
    -- The lightning starts on the back and goes to the ground on all sides. It is there for a moment, and then in another place.
    for i=0,BOLTS-1 do
      local n,g=BOLT+i,0
      if c.bolt>.1 then
        local x=u*22+i*2.7
        if x%3<1.7 then
          local r=floor(x/3)*2.4+i*TAU/BOLTS
          local px,py,pz=where(i%2==0 and CHEST or RUMP,cos(r)*(4.6+c.strike),sin(r)*(4.4+.6*c.strike),2.4-c.strike)
          -- The lightning of a strike meets the ground.
          local down=.45+.3*sin(i*3.1+r)
          down=down+(1.02+.12*sin(i*2.3)-down)*c.strike
          joint(n,GROUND,px,py,pz,r,down,r*3)
          stretch(n,.8+.35*c.bolt+(pz/(10*sin(down))-1.15)*c.strike,1+.25*c.strike,1+.25*c.strike)
          g=.6+.5*c.bolt+.3*c.strike
        end
      end
      Z[n]=g
    end
    -- In the water: the back floats, the leg is out of sight, and a ring of foam lies around the body.
    if deep>0 then
      for n=THIGH,HOOF do local _,_,z=where(n,0,0,0) local g=(z-1.2)/3 Z[n]=g>.4 and min(1,g) or 0 end
      for i=0,3 do if deep>.6 then Z[TAIL+i]=0 end end
      for i=0,2 do if deep>.5 then Z[FRINGE+i]=0 end end
      float(RUMP,.3,5.4) float(CHEST,1.6,6.9) float(BODY,-1.4,5)
      local x,y=where(BODY,.4,0,0)
      for i=0,RING-1 do
        local r=(i+.5*(i%2))/RING*TAU
        local far=(i%2==1 and 1.22 or 1)*(1+.05*sin(t*(i%2==0 and 1 or .5)+i*2.1))
        local px=cos(r)
        spot(FOAM+i,GROUND,x+px*11.4*far-gait*6*max(0,.5-px),y+sin(r)*6*far*(1+.4*gait*max(0,.5-px)),.1+(i%2)*.05)
        Z[FOAM+i]=ease((deep-.3)/.5)*(1+.14*sin(t+i*1.7))
      end
    else for i=0,RING-1 do Z[FOAM+i]=0 end end
  end
  M.thunderox={build=build,move=move,joins={slam='leap'},acts={'flinch','roar','heavy','leap','slam','charge','spark','swim','sleep','look','shake','skip'}}
end

function O.cast(add)
  add('thunder_ox','thunderox',{k=2,c=0x47769a,back=0x7fb0cc,dark=0x36597a,belly=0xdfe6da,crack=0x1c2f4c,muzzle=0xd2dcd6,nose=0x26324a,inner=0x9a7484,hoof=0x2b3448,rim=0x58697f,
    hair=0x26304e,spark=0xf2c22e,spark2=0x3fc4f0,lamp=0xf0c24a},150,130)
end
function O.motion(T) T.clocks.thunderox=.7 end
return O
