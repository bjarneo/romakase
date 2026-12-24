-- The centaurs: the trunk, the arms and the weapons of a person rise from the front of the body of a horse.
-- herds.lua loads this file once. The horse comes from the plan beast and the trunk from the plan human. Each of the two keeps a record
-- of its own, m.horse and m.man, so the move functions of both plans place their part. This file joins the parts to one body.
return function(M,kit,H)
local Rig,ROOT,TAU,reachOut=kit.Rig,kit.ROOT,kit.TAU,kit.reachOut
local limb,ball,egg,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.dot,Rig.bond
local joint,aim,spot,stretch,N,Z=Rig.joint,Rig.aim,Rig.spot,Rig.stretch,Rig.N,Rig.Z
local ffi=require 'ffi'
local sin,cos,pi,max,min,abs,sqrt,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.floor
local ease,hump,at,copy,rise,above=H.ease,H.hump,H.at,H.copy,H.rise,H.above
local Arms=require 'arms'
local bone=0xf1e6c8

-- Nodes. The trunk keeps the numbers of the plan human. The nodes of the horse move up by HORSE. BASE keeps the axes of the ground
-- below the horse, and SIGHT the axes of the way that the figure looks.
-- LOCK holds the free ends of the mane, BRAID the links of two braids and JAR what the free hand holds. LOOSE to LOOSE+11 are for the
-- hair of the person. clothes.lua moves it.
local HIP,GUT,CHEST,HEAD,ARM,FORE,HAND,TOOL,WIRE=1,2,3,4,12,14,16,18,21
local MOUTH,FLASK=141,143
local HORSE=30
local TRUNK,RUMP,FRONT=31,32,33
-- The hips and the feet of the horse, before its nodes move up
local THIGH,PAW=8,16
local SIGHT,BASE,LOCK,BRAID,JAR,TROPHY,LOOSE=59,60,62,74,82,83,128

-- The young tree of the chief --------------------------------------------------------
-- He holds it at the crown, and the ball of roots is the head of the club. It is no weapon for the hero, so it has no icon.
Arms.weapons.young_tree={name='young_tree',style='mace',tip=25,line={16,0,24,0},wide=1,fat=3.4,deep=4,stuff=0x7a5a3c,draw=function(q)
  local s,rod,bar=q.s,q.rod,q.bar
  local bark,light,root,earth,leaf,leaf2=0x6a4a32,0x8a6644,0x7d5a3e,0x4e3a2c,0x5f9a3a,0x86bd4c
  rod(-6,8,1.05,1.35,bark) rod(8,18,1.35,1.95,bark) limb(s,3,.4,-.9,12,.5,-1.2,.45,.55,light)
  -- The ball of earth with stones, and the roots that hold it.
  egg(s,20.4,0,0,3.4,3.2,3.4,earth) egg(s,21.4,1.4,-1.4,1.5,1.3,1.4,0x8f8a80) egg(s,19.6,-1.8,1.2,1.3,1.2,1.3,0x9c968a)
  for i=0,5 do
    local a=i*pi/3+.3
    local y,z=cos(a),sin(a)
    limb(s,17,y*1.4,z*1.4,20.6,y*3.5,z*3.5,1.05,.85,root)
    limb(s,20.6,y*3.5,z*3.5,24.6+i%2*1.4,y*(2.6+i%3),z*(2.6+i%3),.85,.12,root)
  end
  -- Two broken branches, and the leaves behind the hand.
  limb(s,10.6,.6,.8,13,1.4,4.2,.7,.25,bark) limb(s,13.4,-.8,-1,16,-1.6,-4,.65,.2,bark)
  for i=0,5 do
    -- Long leaves with a point: three outer ones and three between them.
    local a,r,x=i*2.1+.4,i<3 and 1.7 or 1,i<3 and -6.8+i*.7 or -5.2-i*.5
    limb(s,x,cos(a)*r,sin(a)*r,x-3.6-i%2,cos(a)*(r+2.6),sin(a)*(r+2.6)-.6,1.75,.2,i%2==0 and leaf or leaf2)
  end
end}
-- A round shield of hide with a boss of copper and two tufts of horse hair. The spear carrier holds it.
Arms.shields.hide_shield={name='hide_shield',field=0x9a6238,ring={5.6,5.6,0},draw=function(q)
  local s=q.s
  egg(s,-.35,0,0,.55,5,5,0x4a3222) egg(s,0,0,0,.75,6.3,6.3,q.c) egg(s,.45,0,0,.95,5.5,5.5,q.p)
  egg(s,1.05,0,0,.7,3.4,3.4,q.f) ball(s,1.5,0,0,1.6,q.c)
  for k=-1,1,2 do limb(s,.6,k*2.4,-4.6,1.2,k*3.2,-9.4,.75,.55,k<0 and 0x4a2e24 or 0x33201c) end
end}

-- Shapes ---------------------------------------------------------------------------
-- The options of a look:
--   horse man       The options of the two parts, see the plans beast and human. up is the size of the trunk.
--   mane mane2      The colours of the mane that goes down the back. manek is the length of its locks.
--   leather copper  The straps and their discs. strap=true lays one over the chest, girth=true one around the horse.
--   chestk          Lighter skin on the muscles of the chest
--   top trim        The colour of a tunic without sleeves instead, and of its hem and its neck
--   spots spotk     The colour of the dapples on the coat and their size
--   collar rings    A collar of teeth and rings on the arms
--   braids          The colour of two braids with a ring at their ends
--   trophy          A skull on the belt
--   paint paint2    The colours of the clay on the flank, and on the chest and the face
--   mohawk plait    The colour of a stiff crest on the head, and true for a beard with a plait
--   tuft            The colour of the wild hair of a foal
--   wreath wreath2  The colours of a wreath of leaves around the head
--   askew           The angle between the horse and the trunk of a centaur that looks at the camera. With a number above 0, the hind
--                   part goes to its right side.
local function build(s,o)
  local m=s.m
  local ho={kind='horse',len=10.2,girth=4,leg=12,lr=1.16,head=.1,snout=1,neck=1,neckz=1,nr=.5}
  for k,v in pairs(o.horse) do ho[k]=v end
  -- The plan beast shows its controls to this function. The trunk follows them.
  ho.moves=function(_,_,q) m.q=q end
  local mo={wide=1.3,arm=1.25,belly=ho.c}
  for k,v in pairs(o.man) do mo[k]=v end
  mo.shirt,mo.sleeve,mo.legs=o.top or mo.skin,mo.sleeve or mo.skin,ho.c
  local up=o.up or 1
  local horse,man=H.part(s,M.beast,ho),H.part(s,M.human,mo,LOOSE)
  local hm,mm=horse.m,man.m
  m.horse,m.man,m.up,m.loose,m.face=horse,man,up,mm.loose,mm.face
  -- The plan of the horse gives the measures that the module of the motion reads.
  m.size,m.H,m.z,m.foot,m.tread=o.k or 1,hm.H,hm.z,hm.foot,hm.tread
  -- The game reads the weapon here for the look of an arrow. The seconds of a pose that stays are in the row of the plan.
  m.held,m.often,m.falls=mm.held,true,1.5
  local R,w,c=hm.R,mm.w,ho.c
  -- The chest of the horse, its trunk and the waist have one number, so no line of ink divides them.
  local chest=H.find(horse.eggs,3)
  local coat=chest.id
  for _,q in ipairs{H.find(horse.limbs,2,3),H.find(man.eggs,HIP)} do q.id=coat end
  local function coated() local l=s.limbs l[#l].id=coat end
  H.join(s,horse,function(n) return (n<4 or n>7 and n<25) and n+HORSE or nil end,1)
  H.join(s,man,function(n) return (n<6 or n>11) and n or nil end,up)
  -- The place of the waist on the chest of the horse. rest is its height above the ground.
  m.sx,m.sz=o.sx or R*.42,o.sz or R*1.34
  m.rest=hm.z+m.sz
  -- The neck of the horse becomes the belly of the person.
  bond(s,FRONT,R*.12,0,R*.3,HIP,-.1,0,1,R*1.02,3.5*w*up,c) coated()
  bond(s,FRONT,-R*.55,0,R*.45,GUT,-.9*w,0,-1.2,R*.8,2.5*w*up,c) coated()
  -- The two muscles of the breast.
  for d=-1,1,2 do s.node=FRONT egg(s,R*.62,d*R*.42,-R*.06,R*.62,R*.5,R*.82,c) end
  -- The edge of the coat goes up in tufts, highest at the front and at the back.
  for i=0,7 do
    local a=i*TAU/8
    local x,y=cos(a),sin(a)
    local top=i%4==0 and 5.6 or i%2==0 and 3.4 or 4.4
    s.node=HIP
    limb(s,x*2.8*w,y*3.5*w,1.4,x*3*w,y*3.55*w,top,1.05*up,.2*up,c) coated()
  end
  -- The chest.
  if o.top then
    -- A tunic from the shoulders to the belt, with a light hem and a cord at the neck.
    local trim=o.trim or 0xf1e6c8
    s.node=CHEST
    if o.braids then for d=-1,1,2 do egg(s,1.7*w,d*1.9*w,-1.9,2.1*w,2.2*w,2.1,o.top) end end
    for d=-1,1,2 do limb(s,1.6*w,d*3.7*w,1.6,3.3*w,d*.3*w,-.7,.6*up,.55*up,trim) end
    s.node=HIP
    for i=0,7 do local a=i*TAU/8 limb(s,cos(a)*2.9*w,sin(a)*3.5*w,4.2,cos(a)*3.4*w,sin(a)*4*w,2,1.2*up,.75*up,i%2==0 and o.top or trim) end
  elseif o.chestk then
    s.node=CHEST
    for d=-1,1,2 do egg(s,2.35*w,d*2.05*w,-1.2,1.85*w,2.2*w,1.7,o.chestk) end
    s.node=GUT egg(s,1.6*w,0,.6,1.6*w,2*w,2.7,o.chestk)
  end
  -- The mane goes from the head down the back to the withers. Each lock hangs from a place on a node.
  local mk=o.manek or 1
  local a,b=o.mane,o.mane2 or o.mane
  m.mane={}
  local line={{HEAD,-2,0,1.6},{CHEST,-2.7*w,0,1.2},{CHEST,-3.7*w,0,-2.6},{GUT,-3*w,0,1.4},{HIP,-3.1*w,0,1.2},{FRONT,-R*.95,0,R*1.05},{TRUNK,R*.35,0,R*.92}}
  for i=1,#line-1 do
    local p,q=line[i],line[i+1]
    bond(s,p[1],p[2],p[3],p[4],q[1],q[2],q[3],q[4],1.15*up,1.1*up,i%2==0 and b or a)
  end
  for i=0,(o.locks or 9)-1 do
    local u=i/((o.locks or 9)-1)*(#line-1)
    local j=min(#line-1,floor(u)+1)
    local p,q,v=line[j],line[j+1],u-j+1
    -- A lock starts on the node that is closer.
    local near=v<.5 and p or q
    local d=i%2==0 and 1 or -1
    m.mane[i]={n=near[1],x=near[2],y=d*.5,z=near[4]+(p[1]==q[1] and (v<.5 and v or v-1)*(q[4]-p[4]) or 0),l=(5.6-.28*i)*mk,side=d*(1+.16*i),t=i*.7}
    bond(s,near[1],near[2],d*.5,m.mane[i].z,LOCK+i,0,0,0,1.25*up,.24,i%3==1 and b or a)
  end
  -- Leather and copper.
  local leather,copper=o.leather or 0x5c3522,o.copper or 0xd08a4a
  local arm=1.75*(mo.arm or 1)
  if o.strap then
    s.node=CHEST
    limb(s,.4,4.5*w,1,3.4*w,1.6*w,-.4,.75*up,.75*up,leather) limb(s,3.4*w,1.6*w,-.4,3.3*w,-2.4*w,-5,.75*up,.75*up,leather)
    limb(s,.4,4.5*w,1,-3.4*w,1.4*w,-1,.75*up,.75*up,leather) limb(s,-3.4*w,1.4*w,-1,-2.6*w,-2.6*w,-5.6,.75*up,.75*up,leather)
    egg(s,4*w,.4*w,-1.9,.6,1.25,1.25,copper)
  end
  if o.belt then
    s.node=HIP
    egg(s,.1,0,3.7,3.35*w,4*w,.8,leather)
    for i=-1,1 do egg(s,(3.4-abs(i)*.5)*w,i*2.1*w,3.7,.6,.95,1,copper) end
  end
  if o.girth then
    s.node=FRONT
    egg(s,-R*1.02,0,-.1,.75,R*1.05,R*1.1,leather)
    for d=-1,1,2 do egg(s,-R*1.02,d*R*1.02,R*.3,1.1,.6,1.1,copper) end
  end
  if o.collar then
    s.node=CHEST
    for i=-2,2 do local y,x,z=i*1.35,(4.1-.2*i*i)*w,-.9+.32*i*i limb(s,x-.4,y,z+.5,x+.35,y*1.1,z-1.6,.72*up,.15,o.collar) end
  end
  if o.rings then for i=0,1 do s.node=ARM+i egg(s,mm.arm*.45,0,0,.6,arm*1.3,arm*1.3,o.rings) end end
  if o.wreath then
    -- The leaves point back from the brow on both sides, and each second one stands up.
    local k=mo.head or 1
    s.node=HEAD
    egg(s,-.2,0,1.3,2.9*k,2.85*k,.5,o.wreath)
    for d=-1,1,2 do for i=0,2 do
      local a,b=.5+i*.75,.95+i*.75
      limb(s,(-.2+2.9*cos(a))*k,d*2.85*sin(a)*k,1.3,(-.2+3.7*cos(b))*k,d*3.6*sin(b)*k,2+i%2*.9,.8*up,.2,i%2==0 and o.wreath2 or o.wreath)
    end end
  end
  if o.mohawk then
    -- A stiff crest goes from the brow over the head to the back.
    s.node=HEAD
    for i=0,4 do local a=.95-i*.62 limb(s,-.9+2.5*sin(a),0,1.3+2.5*cos(a),-1.5+(4.9+i%2*.7)*sin(a-.35),0,1.4+(5.1+i%2*.7)*cos(a-.35),1.15,.3,i%2==0 and o.mohawk or b) end
  end
  if o.tuft then
    -- Short locks stand up at the brow, on top and behind the ears.
    local k=mo.head or 1
    s.node=HEAD
    for i,q in ipairs{{1.7,.5,2.6,3.1,.9,4},{.6,-.7,3.2,1.5,-1.3,5.1},{-.7,.4,3.3,-1.1,.9,5.4},{-1.9,-.5,2.6,-3.4,-1,4.4},{-2.3,.6,1.4,-4.2,1.2,2.3}} do limb(s,q[1]*k,q[2]*k,q[3]*k,q[4]*k,q[5]*k,q[6]*k,1.15*k*up,.25,i%2==0 and b or o.tuft) end
  end
  if o.plait then
    -- The beard ends in a plait with a ring.
    s.node=HEAD
    limb(s,2.6,0,-2.6,3.9,0,-5.4,1.25,.95,mo.beard) egg(s,3.9,0,-5.4,1.1,1.1,.6,copper) limb(s,3.9,0,-5.6,4.1,0,-7.6,.85,.25,mo.beard)
  end
  if o.braids then
    m.braids=true
    for i=0,1 do
      local d=1-2*i
      bond(s,HEAD,-.4,d*2.3,.6,BRAID+i*3,0,0,0,1.15*up,1.05*up,o.braids) bond(s,BRAID+i*3,0,0,0,BRAID+i*3+1,0,0,0,1.05*up,.9*up,b)
      bond(s,BRAID+i*3+1,0,0,0,BRAID+i*3+2,0,0,0,.75*up,.6*up,o.braids) s.node=BRAID+i*3+1 ball(s,0,0,0,1.15*up,copper)
    end
  end
  if o.spots then
    -- The dapples lie on the haunches, the flanks and the shoulders.
    local k=o.spotk or 1
    for d=-1,1,2 do
      for i,q in ipairs{{RUMP,1.2,.7,.52},{RUMP,-2,.66,.5},{RUMP,-.4,.84,-.12},{TRUNK,1.4,.62,.36},{TRUNK,-1.6,.7,-.1},{FRONT,-1.6,.6,.62},{RUMP,-3.4,.6,-.05}} do
        s.node=q[1] egg(s,q[2],d*q[3]*R,q[4]*R,(1.6-i%3*.25)*k,1.05,(1.35-i%2*.25)*k,o.spots)
      end
    end
  end
  if o.paint then
    for d=-1,1,2 do
      s.node=RUMP for i=0,2 do limb(s,1.6-i*1.5,d*R*.86,R*.62,.9-i*1.5,d*R*1.0,-R*.3,.52,.4,o.paint) end
      if o.paint2 then
        s.node=CHEST for i=0,1 do limb(s,(4-i*.5)*w,d*(1.5+i*1.5)*w,-.2,(4-i*.5)*w,d*(1.2+i*1.5)*w,-3.4,.55*up,.45*up,o.paint2) end
        s.node=HEAD limb(s,2.3*(mo.head or 1),d*1.2,-.45,1.5*(mo.head or 1),d*2.3,-.7,.42,.35,o.paint2)
      end
    end
  end
  if o.trophy then
    -- The skull hangs on a strap at the front of the belt, on the left side, where no arm hides it.
    m.trophy=true
    bond(s,HIP,3.2*w,1.7*w,3.6,TROPHY,0,0,1.8,.5,.5,leather)
    s.node=TROPHY
    egg(s,0,0,-.3,2.2,2.1,2.3,bone) egg(s,1.1,0,-2.2,1.2,1.4,1.1,0xd8c49a)
    for d=-1,1,2 do dot(s,1.9,d*1.05,-.5,0x1a1026,1.6,3,3) end
  end
  -- The jar shows in the hand of a centaur that drinks.
  s.node=JAR
  egg(s,0,0,-.4,2.5,2.5,2.8,o.jar or 0x3f7f92) egg(s,0,0,.3,2.62,2.62,.7,0xecdcb4) limb(s,0,0,2.2,0,0,3.7,1.05,1.35,o.jar or 0x3f7f92)
  for d=-1,1,2 do limb(s,0,d*1.9,1,0,d*1.1,2.9,.42,.42,0x7c4428) end
  m.shake=0
  s.spare,s.swing,s.fine=man.spare,man.swing,man.fine
  -- The place of the mouth for a breath: a node, and a place on it.
  m.mouth={HEAD,mm.mouth[1],0,mm.mouth[2]}
  m.idle=o.idle or {{'look',2.8},{'shift',3.4,.21,.81},{'shake',1.3}}
  if o.carry then for k,v in pairs(o.carry) do mm.r[k]=v end end
  if o.both then mm.heavy=true end
  local tool=mo.weapon and Arms.weapons[mo.shape or mo.weapon]
  -- The ends of the weapon: the tip of a shaft with half its thickness, its lower end, and an end of a bow above and below the hand.
  m.butt,m.tip,m.fat=11.6,tool and tool.tip or 1,tool and (tool.fat or 0)*.7 or 0
  m.bow=mm.ranged and tool and (tool.string or 9)+2.6
  m.askew=o.askew or .66
end

-- Movements --------------------------------------------------------------------------
-- c holds the changes that a movement makes:
--   x y z yaw pitch roll   the body of the horse: forward, to the left, up and its turns. The feet stay on the ground.
--   lean side twist        the trunk of the person: forward, the left side up and to the left. ty moves the waist to the left.
--   nod gaze cock jaw      the head, and the open mouth
--   fw fx fy fz fu         the free hand: the weight, the place on the axes of the chest and the elbow up
--   jar gulp rest          1 shows the jar in the free hand, 1 turns it over at the mouth, and 1 lays the weapon beside the body
--   blow                   the locks and the braids fly
local c={}
local names={'x','y','z','yaw','pitch','roll','lean','side','twist','ty','nod','gaze','cock','jaw','fw','fx','fy','fz','fu','jar','gulp','rest','blow'}
local step=ffi.new('float[16]')
local stepped
local function clear() for i=1,#names do c[names[i]]=0 end ffi.fill(step,64) stepped=false end
-- Move a foot: 0 and 1 are the hind feet and 2 and 3 the front feet, the left one first.
local function foot(l,x,y,z,toes)
  l=l*4
  step[l],step[l+1],step[l+2],step[l+3]=step[l]+x,step[l+1]+y,step[l+2]+z,step[l+3]+(toes or 0)
  stepped=true
end
local function free(w,x,y,z,up) c.fw,c.fx,c.fy,c.fz,c.fu=w,x,y,z,up or 0 end
-- Each movement names the movement of the horse, the one of the person with its weight, and a function for the rest.
-- blow tells that it strikes, so both parts get the same weights.
local moves={}
moves.flinch={horse='flinch',man='flinch',body=function(k,u)
  local a=k*(1-ease(.3,1,u))
  c.lean,c.twist,c.blow=-.12*a,.1*a,.5*a
end}
moves.roar={horse='roar',man='roar',body=function(k,u)
  local a=k*hump(.12,.26,.82,1,u)
  c.lean,c.blow=-.1*a,.4*a
end}
-- Up on the hind legs with the weapon above the head, and then everything comes down.
moves.heavy={horse='stomp',man='heavy',blow=true,body=function(k,u,w,h,f)
  c.lean,c.jaw=(.2*w+.12*h)*k,h*k
end}
-- The whole body turns under the blow.
moves.sweep={man='sweep',blow=true,body=function(k,u,w,h,f)
  c.x,c.yaw,c.roll=(-1.2*w+1.8*h+.8*f)*k,(-.3*w+.12*h+.26*f)*k,(.05*w-.05*h)*k
  c.z=(-.9*w-.4*h)*k
  foot(3,(-1.4*w+1.6*h+1.2*f)*k,(.6*w+.8*h)*k,2.6*h*(1-h)*k) foot(2,(1*w-.4*h)*k,.8*w*k,1.6*w*(1-w)*k)
end}
moves.throw={man='throw',blow=true,body=function(k,u,w,h,f)
  c.x,c.yaw,c.pitch=(-1.8*w+2.2*h+1.4*f)*k,(-.2*w+.1*h+.08*f)*k,(-.1*w+.07*h+.04*f)*k
  foot(2,(2.2*w+2.4*h+2*f)*k,0,3.4*w*(1-w)*k)
end}
-- One hoof scrapes the ground three times. The weapon points at the foe.
moves.scrape={horse='scratch',man='charge',part=.62,body=function(k,u)
  local a=k*hump(0,.14,.86,1,u)
  local beat=sin(u*3.5*TAU)
  c.lean,c.nod,c.side=(.1+.04*beat)*a,-.12*a,.02*beat*a
  c.blow=.25*a*(.5+.5*beat)
end}
moves.charge={horse='charge',man='charge',body=function(k,u,w,h,f,p)
  c.lean,c.jaw,c.blow=.1*k,.7*k*min(1,p.pace),.5*k
end}
moves.rear={horse='rear',man='raise',body=function(k,u)
  local a=k*hump(0,.24,.7,1,u)
  c.lean,c.twist,c.jaw=.42*a,.12*sin(u*TAU*2)*a,.9*a
  c.blow=.5*a
end}
-- He looks back over his shoulder while the hind legs strike.
moves.kick={horse='kick',blow=true,body=function(k,u,w,h,f)
  local a=min(1,w+h+f)*k
  c.lean,c.twist,c.gaze=(.3*w-.24*h-.1*f)*k,.5*a,1.05*a
  free(a*.9,1,8.6,-4.6,.4)
end}
moves.leap={horse='leap',man='leap',blow=true,body=function(k,u,w,h,f,p)
  c.lean=(.1*w*(1-(p.hop or 0))+.2*w*(p.hop or 0))*k
  c.blow=.6*(p.hop or 0)*k
end}
moves.drink={man='drink',body=function(k,u)
  local a=k*hump(.18,.36,.74,.9,u)
  c.jar,c.gulp=k,a*(1+.05*sin(u*TAU*7)) c.lean=-.06*a c.pitch=-.03*a c.z=-.3*a
end}
-- Strong wine. The body leans from side to side above legs that stand wide, and one foot catches the weight. The jar goes to the
-- mouth once in each round of the slow clock.
moves.sway={body=function(k,u,w,h,f,p)
  local a=ease(0,1,k)
  local t=TAU*p.time*.5
  local s,q=sin(t),sin(t-.7)
  c.y,c.roll,c.yaw,c.z=2.1*s*a,-.075*q*a,.07*sin(t*2+.4)*a,-.9*a-.35*a*abs(s)
  c.pitch=.03*sin(t*2)*a
  for l=0,3 do foot(l,(l==3 and 1.1 or l==0 and -1 or .2)*a,(1.5+(l%2==0 and 1 or -1)*.3)*a,0) end
  -- The foot on the side of the weight comes up for a moment and sets down again.
  local up=max(0,sin(t*2-1.2))
  foot(s>0 and 3 or 2,.9*up*a,.4*up*a,1.5*up*up*a,.4*up*a)
  local gulp=hump(.56,.68,.86,.97,(p.time*.25)%1)*a
  c.side,c.lean,c.twist=.2*sin(t-1.3)*a,(.1+.09*sin(t*2+1))*a-.34*gulp,.16*sin(t-.4)*a
  c.cock,c.nod,c.gaze=.3*sin(t-1.9)*a,(.24+.12*sin(t*2))*a-.62*gulp,.24*sin(t-1)*a*(1-gulp)
  c.jar,c.gulp=a,gulp
  free(a,2.4+3*gulp,5.6-4.2*gulp+.8*s,-10.4+9.6*gulp,.1+.6*gulp)
end}
moves.cheer={man='cheer',body=function(k,u)
  -- The front feet dance: the body goes up two times and lands with a stamp.
  local a=k*hump(0,.1,.88,1,u)
  local v=u*3
  local b=max(0,sin(v*TAU-.6))
  c.pitch,c.z,c.x=-.2*b*a,.8*b*a,-.6*b*a
  foot(2,1.6*b*a,0,(5.2*b)*a,.5*b*a) foot(3,.4*b*a,0,(3.4*max(0,sin(v*TAU-1.1)))*a,.5*b*a)
  c.jaw,c.blow,c.lean=.8*a,.4*b*a,.06*b*a
end}
-- The fist on the chest, and a bow with one front leg ahead.
moves.greet={body=function(k,u)
  local a,b=k*hump(0,.2,.8,1,u),k*hump(.3,.48,.66,.86,u)
  free(a,4.9,.6,-2.4,.45)
  c.lean,c.nod=.1*a+.22*b,-.05*a+.3*b
  c.pitch,c.z,c.x=.05*b,-.5*b,-.5*b
  foot(3,2.4*b,0,2.4*b*(1-b))
end}
moves.sit={horse='sit',body=function(k,u,w,h,f,p)
  local a=ease(0,1,k)
  c.lean,c.nod=.05*a,.04*a
  c.rest=a
  free(a*.92,3.4,4.4,-8.6,.1)
end}
moves.look={man='look'}
moves.shake={horse='shake',body=function(k,u)
  local a=k*hump(0,.2,.6,.95,u)
  c.gaze,c.cock,c.nod,c.blow=.4*sin(u*TAU*5)*a,.22*sin(u*TAU*5-.8)*a,.12*a,.5*a
  c.twist=.1*sin(u*TAU*5-1.2)*a
end}
-- One hind leg rests on the tip of its hoof, and the weight goes to the other side.
moves.shift={body=function(k,u)
  local a=k*hump(0,.2,.82,1,u)
  c.roll,c.y,c.z=-.045*a,-.6*a,-.25*a
  foot(0,1.5*a,-.2*a,.7*a,.75*a)
  c.side,c.twist,c.gaze=.05*a,.14*a,.28*a
end}
moves.fold={man='fold',body=function(k,u) c.lean=-.04*k*hump(0,.16,.84,1,u) end}
local acts={'flinch','roar','heavy','sweep','throw','scrape','charge','rear','kick','drink','sway','cheer','greet','sit','leap','look','shake','shift','fold'}

-- Places ----------------------------------------------------------------------------
-- Move the nodes of the person in the axes of the root. slide runs in the interpreter. push is a function of its own, so LuaJIT
-- compiles its loop.
local function push(from,to,a,b,d) for n=from*12,to*12,12 do N[n+3],N[n+7],N[n+11]=N[n+3]+a,N[n+7]+b,N[n+11]+d end end
local function slide(x,y,z)
  local a,b,d=N[0]*x+N[1]*y+N[2]*z,N[4]*x+N[5]*y+N[6]*z,N[8]*x+N[9]*y+N[10]*z
  push(1,21,a,b,d) push(110,143,a,b,d) push(168,187,a,b,d)
end
-- The free ends of the hair follow a head that turned after clothes.lua placed them.
local function tow(tails)
  for _,t in ipairs(tails) do
    local v,q=N+t.node*12,N+t.n*12
    local a,b,d=v[0]*t.x+v[1]*t.y+v[2]*t.z+v[3]-q[3],v[4]*t.x+v[5]*t.y+v[6]*t.z+v[7]-q[7],v[8]*t.x+v[9]*t.y+v[10]*t.z+v[11]-q[11]
    for i=0,t.links do local l=q+i*12 l[3],l[7],l[11]=l[3]+a,l[7]+b,l[11]+d end
  end
end
-- Bring a hand from its place to another one. The numbers are a place on the axes of the chest.
local function hand(mm,i,w,x,y,z,lift)
  if w<=0 then return end
  local a,b,d=at(HAND+i,0,0,0,CHEST)
  local side=1-2*i
  reachOut(i,side,side*5.3*mm.w,a+(x-a)*w,b+(y-b)*w,d+(z-d)*w,mm.arm,(lift or 0)*w)
end
local function lerp(a,b,k) return a+(b-a)*k end
-- No end of the weapon goes into the ground. When the tip is too low, a shaft turns up around the hand. When the lower end is too low,
-- the weapon goes up as a whole, so a spear stands beside a centaur that lies.
local function dry(m,up)
  if m.bow then
    local _,_,a=at(TOOL,-1.4,0,m.bow,BASE)
    local _,_,b=at(TOOL,-1.4,0,-m.bow,BASE)
    local z=.6-min(a,b)
    if z>0 then rise(TOOL,BASE,z) rise(WIRE,BASE,z) end
    return
  end
  local least=.6+m.fat*up
  local _,_,e=at(TOOL,-m.butt,0,0,BASE)
  if e<.6 then rise(TOOL,BASE,.6-e) end
  local a,b,d=at(TOOL,0,0,0,BASE)
  local x,y,z=at(TOOL,m.tip,0,0,BASE)
  if z>=least or d<=least then return end
  x,y=x-a,y-b
  local v=max(-.98,(least-d)/(m.tip*up))
  local r=sqrt(max(.01,1-v*v))/max(.01,sqrt(x*x+y*y))
  aim(TOOL,BASE,a,b,d,x*r,y*r,v)
  if up~=1 then stretch(TOOL,up,up,up) end
end

local function move(s,p)
  local m=s.m
  local horse,man=m.horse,m.man
  local hm,mm=horse.m,man.m
  local act,k,u,wind,hit,follow,free0=p.act,p.k or 0,p.u or 0,p.wind,p.hit,p.follow,p.free
  local pace,run,fall,turn,low,gaze,ride=p.pace,p.run,p.fall,p.turn or 0,p.low,p.gaze,p.ride
  local scale=Rig.k
  -- A person who shows the side turns the head to the camera, so the face stays in view.
  local side=-N[0]/scale
  -- From the front, the trunk hides the horse. A centaur turns its hind part to one side there, and the trunk still looks ahead.
  local askew=m.askew*ease(.72,.97,N[1]/scale)*(1-.35*min(1,pace))*(1-ease(0,.3,fall))
  copy(SIGHT,ROOT)
  if askew~=0 then joint(ROOT,ROOT,0,0,0,askew,0,0) end
  clear()
  local row=act and moves[act]
  local w,h,f,a=wind,hit,follow,1
  if row then
    if row.blow then w,h,f,a=H.stroke(p,u) end
    if row.body then row.body(k,u,w,h,f,p) end
    w,h,f=w*a,h*a,f*a
  elseif w+h+f>0 then
    -- The horse goes with the blow of the hands.
    if mm.ranged then c.lean,c.x,c.z=-.05*w,-.7*w,-.4*w
    else
      c.x,c.z,c.pitch=-1.5*w+2.4*h+1.6*f,-.5*w-.6*h-.3*f,-.05*w+.06*h+.03*f
      foot(3,1.8*h+1.5*f,0,2.6*h*(1-h)+1.2*w*(1-w))
    end
  end
  p.wind,p.hit,p.follow,p.free,p.low=w,h,f,nil,0
  -- The fall: the front legs give way, the body falls on its side, and the trunk falls last.
  local down,drop=0,0
  if fall>0 then
    down,drop=ease(.3,.74,fall),ease(.36,.88,fall)
    local shock,buckle=hump(0,.1,.2,.45,fall),ease(.06,.36,fall)*(1-down)
    c.lean=-.5*shock+.3*buckle
    c.nod,c.jaw,c.blow=-.4*shock+.5*buckle,shock,.5*shock
    p.act,p.k,p.fall='kneel',.8*buckle,down
  else p.act=row and row.horse end
  if not p.act then p.wind,p.hit,p.follow=0,0,0 end

  -- The horse.
  copy(BASE,ROOT)
  local moved=c.x~=0 or c.y~=0 or c.z~=0 or c.yaw~=0 or c.pitch~=0 or c.roll~=0
  if moved then H.tilt(hm.z,c.x,c.y,c.z,c.yaw,c.pitch,c.roll) end
  M.beast.move(horse,p)
  if askew~=0 and pace>0 then
    -- The horse does not look the way that it goes. Each step turns back to the way ahead, so no foot slides.
    local e,g=cos(askew)-1,-sin(askew)
    for l=0,3 do
      local x=at(PAW+l,0,0,0,BASE)-at(THIGH+l,0,0,0,BASE)
      foot(l,x*e,(1-l%2*2)*x*g,0)
    end
  end
  if moved or stepped then H.feet(hm,BASE,stepped and step or nil) end
  local q=m.q
  -- The axes of the waist: the ground, or the body that lies on it.
  local from=fall>0 and ROOT or BASE
  local x,y,z=at(3,m.sx,0,m.sz,from)
  ffi.copy(N+(HORSE+1)*12,N+12,24*48)
  for n=1,24 do Z[HORSE+n]=Z[n] Z[n]=1 end
  if from==ROOT then copy(BASE+1,ROOT) else copy(BASE+1,BASE) end

  -- The person. The trunk stays calm above the wild legs: it keeps a part of the turns, and it takes the lowest and the highest
  -- places of a run out of its way.
  local fast=pace*min(1,run*.6)
  local pitch,roll,yaw=q.pitch+c.pitch,q.roll+c.roll,q.yaw+c.yaw
  z=z+(m.rest-z)*.42*min(1,fast)
  local keep=abs(pitch)>.3 and .36 or .3
  local lean=c.lean+pitch*keep+.13*fast*(1-min(1,k))
  local round=turn~=0 and -sin(turn)*min(1,pace) or 0
  joint(ROOT,BASE+1,x,y+c.ty,z,yaw*.75-askew+c.twist+.22*round+(1.25-c.twist)*drop,lean*(1-drop)+.12*drop,(roll*.35+c.side)*(1-drop)-.05*drop)
  local up=m.up
  if up~=1 then stretch(ROOT,up,up,up) end
  spot(ROOT,ROOT,0,0,-mm.hip)
  Rig.k=scale*up
  p.act=fall==0 and row and row.man or nil
  p.k=row and row.part and k*row.part or k
  if act and not (row and row.man) or fall>0 then p.wind,p.hit,p.follow=0,0,0 else p.wind,p.hit,p.follow=w,h,f end
  -- In a gallop the weapon comes down to the front.
  if not act and w+h+f==0 and fast>.5 and fall==0 and not mm.ranged then p.act,p.k,p.u='charge',(fast-.5)*.9,1 end
  p.pace,p.run,p.fall,p.turn,p.ride=.32*pace*(1-.4*min(1,run)),0,0,0,false
  p.gaze=.3*side*side*side*(1-drop)+c.gaze*(1-drop)
  M.human.move(man,p)
  -- The waist stays on the horse. A person on two legs would bend the knees here.
  local hx,hy,hz=at(HIP,0,0,0)
  slide(-.85*hx,-.7*hy,(mm.hip-hz)*.75)
  if c.nod~=0 or c.cock~=0 then
    joint(HEAD,HEAD,0,0,0,0,c.nod,c.cock)
    if mm.tails then tow(mm.tails) end
  end
  if c.jaw>0 then
    local a=mm.mouth
    spot(MOUTH,HEAD,a[1],0,a[2]) stretch(MOUTH,a[3],a[4],a[5])
    Z[MOUTH],mm.more=max(Z[MOUTH],min(1,c.jaw*1.2)),true
  end
  -- The free hand. A bow is in the left hand, so the right one is free. An empty right hand is free too.
  local i=mm.ranged and 1 or 0
  if c.fw>0 then hand(mm,i,c.fw,c.fx,(1-2*i)*c.fy,c.fz,c.fu) end
  if c.jar>0 then
    -- The jar takes the place of the flask, or it hangs in the hand with its neck up.
    -- When the centaur drinks, the jar turns over: its neck points to the mouth, and its belly goes ahead and up.
    local v,g=N+JAR*12,c.gulp
    if act=='drink' then
      copy(JAR,FLASK) Z[JAR],Z[FLASK]=Z[FLASK],0
      mm.more=Z[MOUTH]>0 and mm.more
    else
      joint(JAR,HAND+i,.4,0,-1.4+2*g,0,0,0)
      Z[JAR]=c.jar
    end
    local a,b,d=v[3],v[7],v[11]
    joint(JAR,CHEST,0,0,0,0,-1.9*g,act=='drink' and 0 or .2*sin(TAU*p.time*.5))
    if act=='drink' then a,b,d=a-v[2]*2.8*g,b-v[6]*2.8*g,d-v[10]*2.8*g end
    v[3],v[7],v[11]=a,b,d
  else Z[JAR]=0 end
  -- A centaur that lies holds the bow flat above the ground.
  if c.rest>0 and mm.ranged then joint(TOOL,TOOL,0,0,0,0,0,1.45*c.rest) spot(WIRE,TOOL,-1.6,0,0) end
  if drop>0 then
    -- The arms fall to both sides of the trunk, and the weapon falls out of the hand.
    hand(mm,0,drop,-2.6,10.5,-1.5) hand(mm,1,drop,-2.6,-10,-6)
    for i=0,1 do above(FORE+i,BASE,1.6*up) above(HAND+i,BASE,1.4*up) end
    if mm.armed or mm.ranged then
      local a,b,d=at(HAND+(mm.ranged and 0 or 1),0,0,0,CHEST)
      local e=mm.ranged and 1 or -1
      aim(TOOL,CHEST,a-.8*drop,b+e*2*drop,d,lerp(.3,-.02,drop),lerp(0,e*.45,drop),lerp(.9,mm.ranged and .1 or -1,drop))
      if mm.ranged then joint(TOOL,TOOL,0,0,0,0,1.35*drop,0) spot(WIRE,TOOL,-1.6,0,0) end
      above(TOOL,BASE,(1+m.fat)*up)
    end
  end
  if mm.armed or m.bow then dry(m,up) end
  s.m.more=mm.more
  copy(ROOT,SIGHT)
  Rig.k=scale

  -- Soft parts. The mane, the braids and the skull have a weight of their own.
  local flow=min(1,.1*pace*(1-min(1,run))+.45*pace*min(1,run)+.45*pace*max(0,run-1)+c.blow)*(1-drop)
  local wave=TAU*(p.step*(run>.5 and 2 or 1)*(pace>0 and 1 or 0)+p.time*(1-min(1,pace))*.5)
  for j=0,#m.mane do
    local a=m.mane[j]
    local x,y,z=at(a.n,a.x,a.y,a.z,BASE)
    if drop>0 then
      -- The hair lies on the ground beside the body.
      local l=a.l*.9
      spot(LOCK+j,BASE,x-l*.5,y-l*.4*drop,max(.6,z-l*(1-.4*drop)))
    else H.lock(LOCK+j,BASE,x,y,z,a.l*up,a.side,flow,wave+a.t) end
  end
  if m.braids then
    for i=0,1 do
      local d=1-2*i
      local x,y,z=at(HEAD,-.6,d*2.6,.2,BASE)
      for j=0,2 do
        local l=2.7*up
        local a=(.12+.95*flow)*(1+.2*j)+(.08+.3*flow)*sin(wave-j*.9+i)
        -- At rest they lie on the front of the shoulders.
        x,y,z=x-l*sin(a)+(j==0 and 2.1 or .5)*(1-flow)*up,y+d*(.75-.45*j)*up+.25*sin(wave*.5-j),max(.6,z-l*cos(a))
        spot(BRAID+i*3+j,BASE,x,y,z)
      end
    end
  end
  if m.trophy then
    local x,y,z=at(HIP,3.7*mm.w,1.8*mm.w,3.4,BASE)
    local a=(.25+.4*fast)*sin(wave)
    joint(TROPHY,BASE,x+.9-1.2*sin(.4*fast+a*.5),y+.6*a,max(2.6,z-3.6*up),.3,-.12+.4*fast+a*.4,a*.5)
    -- On a body that lies, the skull lies on the belly.
    if drop>0 then
      local v,n=N+TROPHY*12,N+BASE*12
      local e,g,t=at(HIP,5.4*mm.w,1.4*mm.w,1.6,BASE)
      x,y,z=at(TROPHY,0,0,0,BASE)
      x,y,z=lerp(x,e,drop),lerp(y,g,drop),max(2.2,lerp(z,t,drop))
      v[3],v[7],v[11]=n[3]+n[0]*x+n[1]*y+n[2]*z,n[7]+n[4]*x+n[5]*y+n[6]*z,n[11]+n[8]*x+n[9]*y+n[10]*z
    end
  end
  p.act,p.k,p.u,p.wind,p.hit,p.follow,p.free=act,k,u,wind,hit,follow,free0
  p.pace,p.run,p.fall,p.turn,p.low,p.gaze,p.ride=pace,run,fall,turn,low,gaze,ride
end
if jit then for _,q in pairs(moves) do if q.body then jit.off(q.body) end end for _,q in pairs{slide,tow,hand,dry,clear,foot} do jit.off(q) end end
M.centaur={build=build,move=move,acts=acts,held=.5}
end
