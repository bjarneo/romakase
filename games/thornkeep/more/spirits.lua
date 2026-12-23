-- Four spirits of the elements. Earth moves on the skeleton of the golem, and ice and storm on the skeleton of the ghost.
-- Each one has shapes of its own and an effect of its own: stones that circle, shards and snow, a whirl with lightning.
-- Ember is a salamander with a body of its own, and its steps burn. twofolk.lua loads this file once. F is folk.lua.
return function(M,kit,F)
local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
local limb,ball,egg,tri,dot,bond,streak=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.dot,Rig.bond,Rig.streak
local joint,spot,stretch,N,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.N,Rig.Z
local sin,cos,max,min,abs,floor,sqrt=math.sin,math.cos,math.max,math.min,math.abs,math.floor,math.sqrt
local ease,hump,stroke=F.ease,F.hump,F.stroke

-- The base of a spirit is a plan of models.lua. Its movement places the nodes, and then the spirit adds its own ones.
-- A spirit has a long fall. short() gives the base the normal fall of a figure.
local function short(f,at) f=min(1,f/at) return f^1.8 end
local function list(base,...)
  local t={}
  for i,name in ipairs(base) do t[i]=name end
  for _,name in ipairs{...} do t[#t+1]=name end
  return t
end
-- The weights of a blow for the stones, the shards and the whirl. A roar and a call can have a moment of the rules too, but they are no blow.
local function strike(p,act,k)
  local j=(act=='roar' or act=='raise' or act=='bloom' or act=='flinch') and 1-k or 1
  return p.wind*j,p.hit*j,p.follow*j
end
-- The base shows a blow only from the weights of the rules. A movement without a moment of the rules gets the same weights from its
-- progress, and its blow lies at .56 of the movement. give() writes them into the pose, and back() writes the old numbers again.
local blows={heavy=true,sweep=true,reach=true,raise=true,cast=true,web=true,leap=true,stomp=true,throw=true}
local W,H,L,A=0,0,0,1
local function give(p)
  W,H,L,A=p.wind,p.hit,p.follow,p.at
  if blows[p.act] and p.free and W+H+L<=0 then p.wind,p.hit,p.follow=stroke(p,p.u) p.at=.56 end
end
local function back(p) p.wind,p.hit,p.follow,p.at=W,H,L,A end
-- A part flies from its place to a place on the ground. t goes from 0 to 1, and high is the top of its arc.
local function fly(n,t,x,y,z,yaw,pitch,roll,high)
  if t<=0 then return end
  local a,b,c=F.at(n,0,0,0)
  local e=t*(2-t)
  joint(n,ROOT,a+(x-a)*e,b+(y-b)*e,c+(z-c)*t*t+4*high*t*(1-t),yaw,pitch,roll)
end

-- Earth ------------------------------------------------------------------------------
-- A hill that walks: a back with grass and a tree, a head of old stone with a beard of roots, and fists like boulders.
do
local golem=M.golem
local BASE,UPPER,FACE,JAW,EYES,CORE,PAD,ARM,LEG,LUMP,GIRTH,BIT=1,2,3,4,5,6,7,10,16,22,23,30
local TREE,BEARD,RING,PETAL,FLOWER=60,64,72,80,88
local STONES,ROOTS,PETALS=6,5,6
M.earthspirit={build=function(s,o)
  local m=s.m
  m.size,m.tread,m.leg,m.falls=o.k or 1,10,2.22,1.5
  local soil,dark,rock,rock2,grass,grass2=o.c,o.dark,o.rock,o.rock2,o.grass,o.grass2
  s.node=BASE egg(s,0,0,-.8,5.4,6.8,4.4,dark)
  -- A light shines between the parts of the body.
  bond(s,GIRTH,0,0,3,GIRTH+1,.4,0,-7,3.6,3.6,o.core,true)
  s.node=UPPER
  egg(s,-.2,0,-2,7.2,9.2,7,soil) egg(s,-3.4,0,4.4,8.4,11.6,7.2,grass) egg(s,-1.4,-4.6,8.2,4.8,4.6,3,grass2)
  -- The grass hangs over the chest.
  for i=-2,2 do
    local w=abs(i)
    tri(s,{4.4-w*.9,i*3.6-2,7-w*.8},{4.4-w*.9,i*3.6+2,7-w*.8},{7.2-w*.9,i*3.7,.8-(i%2)*2},i%2==0 and grass2 or grass,.7)
  end
  -- Two mushrooms grow on the back.
  for i=0,1 do local y=5.4+i*2.6 limb(s,-6.6-i*2,y,9.4-i*2,-7.2-i*2.4,y+.6,12.4-i*2.4,.75,.7,0xe8dcc0) egg(s,-7.3-i*2.4,y+.7,12.8-i*2.4,2.2-i*.4,2.2-i*.4,1.2,o.cap) end
  s.node=CORE
  egg(s,-.3,0,0,1.6,3,3,0x1c1420) ball(s,0,0,0,1.9,o.core,true)
  for i=0,1 do
    local d=1-2*i
    s.node=PAD+i
    egg(s,0,0,.6,5.2,5,5,rock) egg(s,-.6,d*.4,4.4,4.4,4.2,1.9,i==0 and grass2 or grass)
    -- Boulders make the arms. They do not touch each other, and roots of light hold them.
    s.node=ARM+i limb(s,0,0,0,9.5,0,0,1.3,1.3,o.core,true) egg(s,4.8,0,0,3.5,3,3.2,soil)
    s.node=ARM+2+i limb(s,0,0,0,9.5,0,0,1.3,1.3,o.core,true) egg(s,4.6,0,0,4.2,3.9,4,rock2)
    s.node=ARM+4+i egg(s,.2,0,-4.6,5.2,5.2,4.9,rock)
    for j=-1,1 do egg(s,3.4,j*3,-6.6,2.2,1.7,2,rock2) end
    s.node=LEG+i egg(s,2.8,0,0,5.6,4.3,4.4,soil)
    s.node=LEG+2+i limb(s,0,0,0,6.6,0,0,3.3,3.5,dark)
    s.node=LEG+4+i egg(s,1,0,-1.7,5.9,4.7,3,rock2) egg(s,-.6,0,1.2,3.6,3.7,1.5,grass)
  end
  s.node=FACE
  egg(s,0,0,0,3.9,3.8,4.1,rock) limb(s,3,-2.7,1.7,3,2.7,1.7,1.35,1.35,rock2) egg(s,-.8,0,3.4,3.4,3.4,1.7,grass)
  egg(s,4,0,-.6,1.3,1.2,1.6,rock2)
  s.node=EYES
  for d=-1,1,2 do dot(s,3.9,d*1.9,.3,o.eye,2.2,3,2) end
  for i=0,ROOTS-1 do
    local y=(i-2)*1.35
    bond(s,JAW,2.4-abs(i-2)*.7,y,-2,BEARD+i,0,0,0,1.25,.3,i%2==0 and o.root or dark)
  end
  -- The tree stands on its own axes. Its crown swings after the body.
  bond(s,TREE,0,0,-1,TREE+1,0,0,0,1.8,1.2,o.root)
  s.node=TREE+1
  egg(s,0,0,3.2,5.4,5.6,4.4,o.leaf) egg(s,2.2,3,1.6,3.5,3.5,2.9,o.leaf2) egg(s,-1.4,-3.4,1.2,3.5,3.3,2.8,o.leaf2) egg(s,-.6,.2,6.8,3.5,3.7,2.4,o.leaf2)
  for i,q in ipairs{{4.4,-1.6,4.4},{4.6,2.6,2.6},{1.6,-4,3.6},{1,1.8,8.2},{-3.6,2.4,6}} do dot(s,q[1],q[2],q[3],i%2==0 and o.bloom2 or o.bloom,2.6,3,2) end
  for i=0,STONES-1 do s.node=RING+i egg(s,0,0,0,2.5-i%2*.5,1.9,2-i%2*.4,i%2==0 and rock or soil) end
  for i=0,PETALS-1 do s.node=PETAL+i egg(s,0,0,0,.8,.6,.45,i%2==0 and o.bloom or o.bloom2) end
  -- Large flowers, which open only in the movement bloom and at the end.
  s.node=FLOWER
  for i,q in ipairs{{4.6,-1.2,3.8},{2.4,4.6,2.6},{-.6,-4.6,3.2},{.8,.6,8.6},{-4.4,2.2,4.6},{4.4,3.4,.6}} do egg(s,q[1],q[2],q[3],2,2,1.7,i%2==0 and o.bloom2 or o.bloom) end
  s.node=LUMP egg(s,0,0,0,7,6.6,6,rock)
  for i=0,2 do s.node=BIT+i ball(s,0,0,0,1.6-i*.15,i%2==0 and soil or rock) end
end,move=function(s,p)
  local fall,act,u,k=p.fall,p.act,p.u or 0,p.k or 0
  give(p)
  p.fall=fall>0 and short(fall,.42) or 0
  local bloom=act=='bloom' and hump(.1,.4,.7,1,u)*k or 0
  -- It turns its head to its tree and looks at the flowers.
  if act=='bloom' then p.act,p.u,p.k='look',.25,bloom elseif act=='raise' then p.act='roar' end
  golem.move(s,p)
  p.fall,p.act,p.u,p.k=fall,act,u,k
  local a,slow=TAU*p.step,TAU*p.time
  local gait=p.pace*(1-min(1,fall*4))
  -- The tree. Each step shakes it, and it stays upright when the back bends.
  local shake=gait*sin(2*a-1)
  local bow=.1*sin(slow*.5)*(1-gait)+.12*shake-.16*p.wind+.26*p.hit-.12*p.follow
  local tilt=.07*sin(slow*.5+1.4)+.07*gait*cos(a-.6)
  local roar=(act=='roar' or act=='raise') and hump(.14,.3,.75,1,u)*k or 0
  if roar>0 then tilt=tilt+.14*sin(u*TAU*8)*roar end
  if act=='flinch' then bow=bow-.5*k end
  local x,y,z=F.at(UPPER,-5,2.4,10.4)
  local rest=ease(.1,.45,fall)
  joint(TREE,ROOT,x,y,z,0,bow+.35*rest,tilt+.3*rest)
  -- The dead spirit is a hill again, and the tree on it comes into flower.
  bloom=max(bloom,ease(.6,.95,fall))
  joint(TREE+1,TREE,0,0,7.4+1.6*bloom,0,bow*.9,tilt) stretch(TREE+1,1+.2*bloom,1+.2*bloom,1+.16*bloom)
  spot(FLOWER,TREE+1,0,0,0) stretch(FLOWER,1+.2*bloom,1+.2*bloom,1+.16*bloom) Z[FLOWER]=bloom>.06 and bloom or 0
  -- The beard of roots.
  for i=0,ROOTS-1 do
    local bx,by,bz=F.at(JAW,2.4-abs(i-2)*.7,(i-2)*1.35,-2)
    local w=sin(slow*.5-i*.8)*.5+gait*sin(2*a-1.6-i*.5)*1.1
    spot(BEARD+i,ROOT,bx+.6-1.2*gait+w*.6,by+(i-2)*.35+w*.5,max(.8,bz-(6.4-abs(i-2)*1.1)*(1-.6*rest)))
  end
  -- The stones circle around the body, one full turn for each round of the slow clock. They fly up in a call, gather before a blow
  -- and jump away from it. Around a hill that sleeps they float low.
  local turn=p.time*TAU/4
  if act=='roar' or act=='raise' then turn=turn+TAU*ease(.08,.96,u)*k end
  local wind,hit,follow=strike(p,act,k)
  if act=='heavy' or act=='stomp' or act=='throw' or act=='sweep' then wind,hit,follow=wind*1.3,hit*1.4,follow*1.2 end
  local sleep=act=='kneel' and k or act=='wake' and k*(1-ease(.3,.7,u)) or 0
  local cx,cy=F.at(BASE,0,0,0)
  for i=0,STONES-1 do
    local g=turn+i*TAU/STONES
    local r=19.5+1.4*sin(slow*.5+i*2)-5*wind+7*hit+4*follow+3*roar
    local h=21+3*sin(g*2+i)+1.6*sin(slow*.5+i*1.7)+9*wind-8*hit-3*follow+15*roar-3*bloom
    h=h+(4.6+1.4*sin(slow*.5+i*1.7)-h)*sleep
    local down=ease(.12+i*.03,.4+i*.03,fall)
    r,h=r+(17+i%3*2-r)*down,h+(1.6-h)*down*down
    joint(RING+i,ROOT,cx+cos(g)*r,cy+sin(g)*r,h,g*2+i,(slow*.5+i)*(1-down),0)
  end
  -- Petals fall from the tree.
  local tx,ty,tz=F.at(TREE+1,0,0,3)
  for i=0,PETALS-1 do
    local v=(p.time*.5+i/PETALS)%1
    local g=i*2.4+v*3
    local r=(4+5*v)*(1+.6*bloom)
    spot(PETAL+i,ROOT,tx+cos(g)*r-6*v*gait,ty+sin(g)*r,max(.5,tz*(1-v)))
    Z[PETAL+i]=min(1,v*5,(1-v)*5)*(1+.9*bloom)
  end
  back(p)
end,acts=list(golem.acts,'raise','bloom'),idle={{'look',2.8},{'bloom',3.6},{'knock',2}},held=golem.held,joins=golem.joins}
end

-- The skeleton of the ghost ---------------------------------------------------------------
-- UPPER is the chest, FACE the head, ARM the bones and the hands, and ORB the light of a spell. PUFF is a cloud that takes the
-- place of the body when it fades.
local ghost=M.ghost
local UPPER,FACE,ARM,ORB,PUFF=2,3,10,26,28
-- The base needs these measures. A robe without columns has no points.
local function hollow(s,o)
  local m=s.m
  m.size,m.cols,m.rows,m.long,m.lady=o.k or 1,0,3,15.5,false
  m.ca,m.sa,m.tip={},{},{}
end
local function cloud(s,c)
  local function q(i,level) return {0,0,0,PUFF+i,level} end
  for e=0,1 do
    streak(s,q(1,11),q(4+e,0),q(0,0),c) streak(s,q(1,11),q(6+e,0),q(4+e,0),c) streak(s,q(1,11),q(2,9),q(6+e,0),c)
    streak(s,q(2,9),q(8+e,0),q(6+e,0),c) streak(s,q(2,9),q(3,0),q(8+e,0),c)
  end
end
-- Let the ghost move. A hit does not turn a spirit into mist, its head goes away together with its body, and the fall is its own.
local function drift(s,p)
  local fall,u=p.fall,p.u
  p.fall=0
  if p.act=='flinch' then p.u=0 end
  ghost.move(s,p)
  Z[FACE]=Z[UPPER]
  p.fall,p.u=fall,u
end

-- Ice ----------------------------------------------------------------------------------
-- A tall figure of clear ice: a sharp mask, a crown and shoulders of crystal, long claws, and icicles instead of legs.
do
local TIP,CROWN,SHARD,FLAKE,MIST,HEART,EYES=60,72,80,90,96,97,98
local TIPS,SHARDS,FLAKES=7,5,5
-- The length of each icicle below the waist, its thickness, and its distance from the middle. The first one points forward.
local hang={15.5,2.5,3.6, 11.5,2.3,5.2, 16.5,2.6,4.4, 10.5,2.2,5.6, 10.5,2.2,5.6, 16.5,2.6,4.4, 11.5,2.3,5.2}
-- The places where the broken parts come to rest: the mask, the chest, the arms and the hands.
local rest={[FACE]={11,4,2.6,.6,-.9,.5},[UPPER]={2,-1,3.8,.3,1.4,.3},[ARM]={6,12,1.6,1.1,0,.2},[ARM+1]={-5,-13,1.6,-.8,0,.3},[ARM+2]={12,-5,1.5,-.4,0,1},[ARM+3]={-10,8,2.6,1.2,0,.7},[ARM+4]={16,8,1.6,.2,0,.4},[ARM+5]={4,-15,1.6,-1.7,0,.4}}
M.icespirit={build=function(s,o)
  local m=s.m
  hollow(s,o)
  m.falls=1.3
  local c,c2,deep,edge=o.c,o.c2,o.deep,o.edge
  s.node=UPPER
  -- The chest is one hewn crystal. A light burns in it.
  local front,back,low,behind={4.4,0,1.4},{-3.4,0,1},{2.6,0,-7},{-2.2,0,-6.8}
  for d=-1,1,2 do
    local side,neck={0,d*6.6,4},{.8,d*2,5.4}
    tri(s,neck,side,front,c) tri(s,side,low,front,d>0 and c or c2) tri(s,neck,side,back,c) tri(s,side,behind,back,c2) tri(s,side,low,behind,c2)
    -- Crystals grow from the shoulders.
    limb(s,.2,d*4.6,2.6,-1.8,d*10.6,11.4,2.6,.15,edge) limb(s,-1.2,d*3.4,2.4,-5,d*5.4,12.6,2,.15,c) limb(s,.8,d*5,2,1.2,d*12.2,5,1.9,.15,c2)
  end
  tri(s,{.8,-2,5.4},{.8,2,5.4},front,c)
  s.node=HEART egg(s,0,0,0,1.2,1.6,2.2,o.glow,true)
  s.node=FACE
  -- The head is a crystal too. Its face is a pale mask with a long chin. The mask shines a little, so it is clear in the shadow of the crown.
  local nose,chin,peak,nape={3.9,0,.9},{4.5,0,-5.4},{.4,0,5.6},{-3.4,0,.6}
  for d=-1,1,2 do
    local brow,cheek={2,d*2.5,2.9},{.2,d*3.3,.4}
    tri(s,peak,brow,nose,edge,.5) tri(s,brow,cheek,nose,o.mask,.5,true) tri(s,cheek,chin,nose,d>0 and o.mask2 or o.mask,.5,true)
    tri(s,peak,brow,cheek,c2) tri(s,peak,cheek,nape,d>0 and c2 or c) tri(s,cheek,chin,nape,c2)
    dot(s,2.7,d*1.45,.8,deep,1.5,4,3)
  end
  s.node=EYES for d=-1,1,2 do dot(s,2.7,d*1.45,.8,o.eye,2.3,2,2) end
  s.node=CROWN
  for i=-2,2 do
    local a,b=i*.56,abs(i)
    limb(s,.2-b*.5,sin(a)*2.2,2.4+cos(a)*.6,-1.6-b*.6,sin(a)*(10.4-b),2.2+cos(a)*(12.4-b*1.7),1.7-b*.15,.12,b%2==0 and edge or c)
  end
  for i=0,1 do
    s.node=ARM+i limb(s,0,0,0,6.5,0,0,1.8,1.4,c2)
    -- The forearm grows wide to the hand, like a sleeve of ice.
    s.node=ARM+2+i limb(s,0,0,0,6,0,0,1.4,2.5,c)
    limb(s,3.6,0,-1,1.6,0,-6.4,1.5,.12,edge)
    s.node=ARM+4+i
    for j=-1,1 do limb(s,-.6,j*1.3,0,7-abs(j),j*2.6,-1.4,1.35,.12,j==0 and edge or c) end
  end
  -- Icicles hang from the waist, and a light shines between them.
  for j=0,TIPS-1 do
    local a=j*TAU/TIPS
    bond(s,UPPER,cos(a)*2,sin(a)*2.6,-5.4,TIP+j,0,0,0,hang[j*3+2],.15,j%2==0 and edge or c)
  end
  bond(s,UPPER,0,0,-5,TIP+TIPS,0,0,0,2.2,.3,o.glow,true)
  for i=0,SHARDS-1 do s.node=SHARD+i limb(s,0,0,0,0,0,4.6,1.6,.12,edge) limb(s,0,0,0,0,0,-3.4,1.6,.12,c) end
  for i=0,FLAKES-1 do s.node=FLAKE+i ball(s,0,0,0,.62,0xffffff,true) end
  -- Cold mist lies on the ground.
  s.node=MIST
  for i=0,5 do local a,b=i*TAU/6,(i+1)*TAU/6 streak(s,{0,0,.6,MIST,7},{cos(a)*(13+i%2*4),sin(a)*(13+i%2*4),.4,MIST,0},{cos(b)*(17-i%2*4),sin(b)*(17-i%2*4),.4,MIST,0},o.mist) end
  s.node=ORB ball(s,0,0,0,2.4,o.glow,true)
  cloud(s,o.mist)
end,move=function(s,p)
  give(p)
  drift(s,p)
  local fall,act,u,k=p.fall,p.act,p.u or 0,p.k or 0
  local a,slow=TAU*p.step,TAU*p.time
  local gait,full=p.pace,Z[UPPER]
  local wind,hit,follow=strike(p,act,k)
  local roar=(act=='roar' or act=='raise') and hump(.12,.3,.78,1,u)*k or 0
  joint(CROWN,FACE,0,0,0,0,-.14*roar,0) stretch(CROWN,1,1+.16*roar,1+.12*roar) Z[CROWN]=Z[FACE]
  spot(EYES,FACE,0,0,0) Z[EYES]=fall<.3 and Z[FACE] or 0
  spot(HEART,UPPER,3.6,0,.2) Z[HEART]=full*(1+.18*sin(slow)+.7*wind+.5*roar)
  -- The icicles are stiff. The whole skirt swings back as one, and its points tremble.
  local x,y,z=F.at(UPPER,0,0,-5)
  local spread=1+.35*roar+.25*hit
  local quick=act=='roar' and .5*roar*sin(u*TAU*13) or 0
  for j=0,TIPS-1 do
    local g=j*TAU/TIPS
    local long,r=hang[j*3+1],hang[j*3+3]*spread
    local w=.35*sin(slow*.5+j*1.9)*(1-gait)+.5*gait*sin(a+j*1.3)+quick
    spot(TIP+j,ROOT,x+cos(g)*r-8*gait*(long/16)+w,y+sin(g)*r+w*.6,max(.7,z-long+2.4*gait))
    Z[TIP+j]=full
  end
  spot(TIP+TIPS,ROOT,x-5*gait,y,max(1.4,z-12)) Z[TIP+TIPS]=full
  -- The shards circle around the body, one full turn for each round of the slow clock, and they move up and down on their way.
  local turn=p.time*TAU/4
  for i=0,SHARDS-1 do
    local g=turn+i*TAU/SHARDS
    local r,h,e=17-6*wind+8*hit+5*follow+3*roar,19+2.6*sin(slow*.5+g)+6*wind-7*hit-2*follow+7*roar,.5*sin(slow*.5+g)
    if act=='cast' or act=='web' then e=e-1.2*k*(wind+hit) end
    joint(SHARD+i,ROOT,x*.6+cos(g)*r,y+sin(g)*r,h,g,e+.9*hit,.3)
    Z[SHARD+i]=1
  end
  for i=0,FLAKES-1 do
    local v=(p.time*.5+i/FLAKES)%1
    local g=i*2.5+v*2.4
    spot(FLAKE+i,ROOT,x+cos(g)*(9+2*v)-8*gait*v,y+sin(g)*(9+2*v),34*(1-v)+1)
    Z[FLAKE+i]=min(1,v*9,(1-v)*9)*(1-min(1,fall*3))
  end
  joint(MIST,ROOT,x*.5-4*gait,y*.5,0,.35*sin(slow*.25),0,0) stretch(MIST,1+.1*sin(slow*.5)+.3*roar,1+.1*sin(slow*.5)+.3*roar,1) Z[MIST]=1
  if fall>0 then
    -- The light flares, cracks run through the ice, and the figure bursts into pieces.
    local flare=hump(0,.12,.17,.24,fall)
    local shiver=.5*sin(fall*260)*hump(0,.05,.14,.18,fall)
    Z[HEART]=(1+1.6*flare)*(1-ease(.2,.45,fall)) Z[ORB]=0
    if shiver~=0 then N[UPPER*12+3],N[FACE*12+3],N[CROWN*12+3]=N[UPPER*12+3]+shiver*Rig.k,N[FACE*12+3]+shiver*Rig.k,N[CROWN*12+3]+shiver*Rig.k end
    local t=max(0,min(1,(fall-.16)/.44))
    if t>0 then
      -- Each part has its own way. The crown breaks from the head.
      for n,q in pairs(rest) do fly(n,min(1,t*(1.1+(n%3)*.12)),q[1]*1.15,q[2]*1.15,q[3],q[4],q[5],q[6],5+n%4) end
      fly(CROWN,min(1,t*1.15),-9,-5,1.4,2.2,1.5,.4,8)
      for j=0,TIPS-1 do
        local g=j*TAU/TIPS
        local r=9+j*3.7%8
        -- An icicle has its thick end at the chest, so this end goes with the chest, and the point goes to its own place.
        local bx,by,bz=F.at(TIP+j,0,0,0)
        local e=t*(2-t)
        spot(TIP+j,ROOT,bx+(2+cos(g)*r-bx)*e,by+(sin(g)*r-by)*e,bz+(.8-bz)*e)
      end
      local bx,by,bz=F.at(TIP+TIPS,0,0,0)
      spot(TIP+TIPS,ROOT,bx+(6-bx)*t,by*(1-t),bz+(1-bz)*t) Z[TIP+TIPS]=1-ease(.3,.8,t)
    end
    for i=0,SHARDS-1 do fly(SHARD+i,max(0,min(1,(fall-.1)/.4)),cos(i*1.256+.4)*(17+i%2*3),sin(i*1.256+.4)*(16+i%2*3),1.3,i*1.7,1.45,.3*i,3) end
  end
  back(p)
end,acts=ghost.acts,idle=ghost.idle}
end

-- Storm ------------------------------------------------------------------------------------
-- A giant of cloud on a whirl of wind: wide shoulders of cloud, hair and a beard of cloud, eyes of light, and lightning in the whirl.
do
local RING,BOLT,HAIR,RAIN,POOL,BEARD=60,72,90,96,104,105
local RINGS,BOLTS,DROPS,LIFT=8,3,5,4.5
-- The nodes of the ghost that carry the upper body. The storm lifts them, because its whirl is longer than the robe of a ghost.
local above={UPPER,FACE,ARM,ARM+1,ARM+2,ARM+3,ARM+4,ARM+5,ORB}
for i=0,9 do above[#above+1]=PUFF+i end
-- The radius of each ring of the whirl, from the belly to the ground.
local wide={6.2,7.7,7.1,6,4.9,3.9,3,2.1}
-- A bolt in the plane of the picture: the way to the side and the height of its four corners.
local zig={0,0, 3.4,-4.6, .8,-5.4, 5,-12.5}
-- Move a node up along the vertical axis of the body.
local function lift(n,z)
  local o=n*12
  N[o+3],N[o+7],N[o+11]=N[o+3]+N[2]*z,N[o+7]+N[6]*z,N[o+11]+N[10]*z
end
-- A part of the body sinks into the cloud and becomes thin.
local function sink(n,down,thin,far)
  local _,_,z=F.at(n,0,0,0)
  lift(n,max(1,z-down*(1+max(0,z-20)*.05))-z)
  Z[n]=thin>.05 and thin*(1-.5*far) or 0
end
M.stormspirit={build=function(s,o)
  local m=s.m
  hollow(s,o)
  m.falls=1.4
  local c,c2,light,bolt=o.c,o.c2,o.light,o.bolt
  s.node=UPPER
  egg(s,0,0,1.4,5.2,7.6,5,c) egg(s,.2,0,-4,4,5.2,4.2,c2)
  for d=-1,1,2 do egg(s,-.8,d*6.6,5,4.3,4,3.8,light) egg(s,-3.8,d*2.9,6.4,3.7,3.6,3.2,light) egg(s,-3.4,d*4.6,1.4,3.4,3.7,3.4,c) end
  -- Light runs over the chest.
  limb(s,5.2,3,3.4,5.5,-.6,1,.75,.65,bolt,true) limb(s,5.5,-.6,1,5,1.8,-1,.65,.6,bolt,true) limb(s,5,1.8,-1,4.4,-1.6,-5.4,.6,.2,bolt,true)
  s.node=FACE
  egg(s,.2,0,.2,3.2,3,3.6,c2)
  for d=-1,1,2 do limb(s,1.6,d*2.6,3,3.3,d*.6,1.8,1.1,.85,light) dot(s,3.6,d*1.4,.7,o.eye,2.4,3,2) end
  -- The beard and the hair are balls of cloud. Each one follows the last one.
  s.node=BEARD egg(s,0,0,0,2.5,3,2.6,light) s.node=BEARD+1 egg(s,0,0,0,2,2.3,2.4,c)
  s.node=HAIR egg(s,0,0,0,3.7,3.9,3,light) s.node=HAIR+1 egg(s,0,0,0,3.1,3.3,2.7,c) s.node=HAIR+2 egg(s,0,0,0,2.3,2.4,2,light)
  for i=0,1 do
    s.node=ARM+i limb(s,0,0,0,6.5,0,0,2.9,2.4,c)
    s.node=ARM+2+i limb(s,0,0,0,6,0,0,2.4,2.1,c2) egg(s,4.4,0,0,1.1,2.8,2.8,bolt)
    s.node=ARM+4+i egg(s,1.6,0,0,2.9,2.6,2.3,light) for j=-1,1 do limb(s,2.6,j*1.5,0,5.6,j*1.9,-1.4,1,.5,c) end
  end
  -- The whirl. A ring is a flat egg, and a puff on its edge shows how fast it turns.
  for i=0,RINGS-1 do
    s.node=RING+i
    local r=wide[i+1]
    egg(s,0,0,0,r,r,2,i%2==0 and c2 or c) egg(s,r*.7,0,.25,r*.36+.3,r*.62+.3,1.5,light)
  end
  for i=0,BOLTS-1 do local n=BOLT+i*4 for j=0,2 do bond(s,n+j,0,0,0,n+j+1,0,0,0,j==0 and 1 or .95,j==2 and .2 or .8,j==0 and 0xffffff or bolt,true) end end
  for i=0,DROPS-1 do s.node=RAIN+i limb(s,0,0,0,-.5,0,-2.8,.45,.32,o.rain) end
  -- The pool that stays after the storm.
  s.node=POOL egg(s,0,0,0,12,10,.5,o.pool) egg(s,1,-1,.35,7.4,5.6,.45,o.pool2)
  s.node=ORB ball(s,0,0,0,2.5,bolt,true)
  cloud(s,light)
end,move=function(s,p)
  give(p)
  drift(s,p)
  local fall,act,u,k=p.fall,p.act,p.u or 0,p.k or 0
  local a,slow=TAU*p.step,TAU*p.time
  local gait,full,turn=p.pace,Z[UPPER],p.time*.75
  local wind,hit,follow=strike(p,act,k)
  local roar=(act=='roar' or act=='raise') and hump(.12,.3,.78,1,u)*k or 0
  local calm=ease(.12,.5,fall)
  local up=LIFT*(1-calm)-2*wind*(1-gait)
  for i=1,#above do lift(above[i],up) end
  -- The hair of cloud flies back from the head, and the beard hangs from the chin.
  local x,y,z=F.at(FACE,-1.4,0,3)
  local w,flow=sin(slow*.5)*(1-gait),.3+.7*gait
  spot(HAIR,ROOT,x-1.6*flow,y,z+.6+.5*roar)
  spot(HAIR+1,ROOT,x-3.4-2.2*flow,y+.5*w,z-.4+1.2*flow+3*roar+.4*sin(slow*.5-1))
  spot(HAIR+2,ROOT,x-5.6-4.4*flow,y+w,z-2.4+2.4*flow+6*roar+.6*sin(slow*.5-2))
  local bx,by,bz=F.at(FACE,2,0,-3)
  spot(BEARD,ROOT,bx-.4*gait,by,bz) spot(BEARD+1,ROOT,bx-.4-1.6*gait+.3*w,by+.4*w,bz-3+.8*gait)
  for i=0,2 do Z[HAIR+i]=Z[FACE] end
  Z[BEARD],Z[BEARD+1]=Z[FACE],Z[FACE]
  -- The whirl goes from the belly to the ground. Its lower end stays behind in a move, and it bends like a rope.
  bx,by,bz=F.at(UPPER,0,0,-6)
  local big=1+.32*roar+.25*wind-.15*hit
  if act=='sweep' then big=big+.4*k*(hit+follow) end
  for i=0,RINGS-1 do
    local v=i/(RINGS-1)
    local g=slow*.75+a-i*1.05
    local h=max(1.4,bz*(1-v)+1.4*v)
    local sway=(.5+2.1*v)*(1-.4*calm)
    joint(RING+i,ROOT,bx-8*gait*v^1.4+cos(g)*sway,by+sin(g)*sway,h,TAU*turn*(i%2==0 and 1 or 2)+i*2.2,.13*cos(g),.13*sin(g))
    local r=big*(1+.1*sin(slow+i))
    stretch(RING+i,r,r,1)
    Z[RING+i]=full
  end
  -- Lightning jumps from the whirl to the ground. Each bolt shows for a moment, one after the other, and more often in anger.
  -- A bolt lies in the plane of the picture, so its zigzag shows from each side.
  local fast=act and act~='look' and act~='shiver' and (wind+hit+roar)>.2
  local vx,vy=F.viewer()
  local l=max(.01,sqrt(vx*vx+vy*vy))
  vx,vy=vx/l,vy/l
  for i=0,BOLTS-1 do
    local n=BOLT+i*4
    local v=(p.time*(fast and 1.5 or .5)+i/BOLTS)%1
    local on=v<(fast and .28 or .13) and full*(1-calm) or 0
    if fall>.03 and fall<.2 then on=1 end
    local d=(i+floor(p.time*1.5))%2*2-1
    local ex,ey,ez=F.at(RING+1+i,0,0,0)
    local r,high=(5.6-i*1.4)*big*d,(ez-.8)/12.5
    for j=0,3 do
      local e=r+zig[j*2+1]*d*(.8+.25*i)*big
      spot(n+j,ROOT,ex-vy*e+vx*3,ey+vx*e+vy*3,max(.7,ez+zig[j*2+2]*high))
      Z[n+j]=on
    end
  end
  -- Rain falls from the shoulders.
  for i=0,DROPS-1 do
    local v=(p.time+i*.37)%1
    local g=i*TAU/DROPS+.3
    spot(RAIN+i,ROOT,bx+cos(g)*8.6-3*gait*v,by+sin(g)*9.6,max(3,(bz+6)*(1-v)))
    Z[RAIN+i]=min(1,v*9,(1-v)*9)*(1-gait*.6)*full*(1-calm)
  end
  Z[POOL]=0
  if fall>0 then
    -- The wind stops. The whirl opens to a flat cloud, the giant sinks into it, and rain leaves a pool.
    local flat,thin=ease(.14,.62,fall),1-ease(.45,.95,fall)
    for i=0,RINGS-1 do
      local v=i/(RINGS-1)
      local rx,ry,rz=F.at(RING+i,0,0,0)
      local g=i*2.4
      joint(RING+i,ROOT,rx+(cos(g)*9*v-rx)*flat,ry+(sin(g)*9*v-ry)*flat,rz*(1-flat)+(1.4+(1-v)*2.4)*flat,TAU*turn*(1-flat)+g,0,0)
      local r=1+1.1*flat
      stretch(RING+i,r,r,1-.4*flat) Z[RING+i]=thin>.03 and thin or 0
    end
    local down=flat*18
    for i=1,#above do if above[i]<PUFF then sink(above[i],down,thin,flat) end end
    -- The arms dissolve first, because they hang lower than the cloud.
    local arms=1-ease(.2,.42,fall)
    for i=0,5 do Z[ARM+i]=arms>.05 and arms or 0 end
    for i=0,2 do sink(HAIR+i,down,thin,flat) end
    sink(BEARD,down,thin,flat) sink(BEARD+1,down,thin,flat)
    local pool=ease(.42,.9,fall)
    spot(POOL,ROOT,0,0,.4) stretch(POOL,pool,pool,1) Z[POOL]=pool>.04 and 1 or 0
    Z[ORB]=0
  end
  back(p)
end,acts=ghost.acts,idle=ghost.idle}
end
end
