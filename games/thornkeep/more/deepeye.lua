-- The Deep Eye: a large eye in a shell of broken stone that floats. Roots and crystals hang below it, and small stones circle around it.
-- twofolk.lua loads this file once. F is folk.lua, which has the curves and the soft parts.
return function(M,kit,F)
local Rig,ROOT,TAU=kit.Rig,kit.ROOT,kit.TAU
local limb,ball,egg,tri,quad,dot,bond=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond
local joint,spot,stretch,Z=Rig.joint,Rig.spot,Rig.stretch,Rig.Z
local sin,cos,max,min,abs=math.sin,math.cos,math.max,math.min,math.abs
local ease,hump,stroke,to,pose,three=F.ease,F.hump,F.stroke,F.to,F.pose,F.three

-- Nodes. BODY is the middle of the eye. BALL turns with the look. UPPER and LOWER are the lids, PUPIL is the slit, and SHINE the bright ring.
-- PART is one of the five pieces of the shell, and FLAP its front. They lie around the eye like the leaves of a bud.
local BODY,BALL,IRIS,PUPIL,UPPER,LOWER,CORE,HINGE,SHINE=1,2,3,4,5,6,7,8,9
local PART,FLAP,ROOTS,STONE,RAY,PIVOT,CRYSTAL=10,15,20,40,46,52,60
local PARTS,STRINGS,LINKS,STONES,RAYS=5,5,3,4,4
local R=7.4                                  -- The radius of the eye.

-- A piece of the shell runs from the back over the side to its point at the front: {x, radius, half of its width}.
-- The flap begins at the third row.
local rows={{-10,0,0},{-4.8,9.5,.64},{2.4,10.6,.63},{7.4,9.4,.3}}
-- The rock is uneven: each piece has other sizes in its rows, and another length of its point.
local rough={{1,1.05,1,2.6},{.95,.98,.94,3.4},{1.06,1.02,1.06,5.2},{1.03,.98,1,4},{.94,1.04,1,4.2}}
-- The place and the turns of each piece on the ground after the fall: forward, to the left and up, then yaw, pitch and roll.
-- One piece leans on the eye, and one lies on its back.
local ruin={{17,5,3.8,.7,.1,.2},{3,19,4.6,2.3,.06,2.95},{-13,11,1.9,-.7,.62,.1},{-15,-12,5.4,1.9,-.1,-.25},{9,-17,3.6,-1.1,.12,.3}}
-- Where a root grows on the shell, and the length of one link.
local strings={{-1,0,4.4},{3.4,3.4,3.6},{3,-3.8,3.9},{-5,3.6,3.5},{-5.4,-3.2,4.1}}

-- Movements ------------------------------------------------------------------
--   x y z yaw pitch roll   the whole eye: forward, to the left and up from its normal height, and its turns
--   look tilt              the pupil: to the left and down
--   upper lower            the lids: 0 is closed, 1 is normal and 1.5 is wide
--   slit wide              the pupil: 1 is normal, small numbers make a thin line, and wide makes the whole iris larger
--   open                   the shell: 0 is closed over the eye, 1 is normal, and 1.6 is spread
--   far spin lift          the circle of the stones: its radius, an extra turn, and its height
--   light                  the light in front of the pupil
--   rays beam              1 when light runs to the pupil from all sides, and 1 when it shoots out to the front
--   slack                  the roots: 0 is normal, and 1 pulls them up below the shell
local normal={x=0,y=0,z=0,yaw=0,pitch=0,roll=0,look=0,tilt=0,upper=1,lower=1,slit=1,wide=1,open=1,far=1,spin=0,lift=0,light=0,rays=0,beam=0,slack=0}
local names={}
for k in pairs(normal) do names[#names+1]=k end
table.sort(names)
local count=#names
local function both(t) return {pose(t[1]),pose(t[2]),pose(t[3])} end

local GAZE=both{{x=-2.4,z=2.4,pitch=-.34,upper=1.5,lower=1.45,slit=.4,wide=1.12,open=1.5,far=.72,lift=2,light=.42,rays=1},
  {x=2.6,z=.6,pitch=-.06,upper=1.6,lower=1.6,slit=.2,wide=1.22,open=1.75,far=1.25,light=1.15,beam=1},{x=1.6,z=.6,pitch=-.1,upper=1.5,lower=1.5,slit=.22,wide=1.16,open=1.6,far=1.15,light=.8,beam=.6}}
local BLOW=both{{x=-3.4,z=1.8,pitch=-.3,upper=.72,lower=.75,slit=.6,open=.72,far=.86},{x=9,z=-1.6,pitch=.24,upper=1.3,lower=1.3,slit=.4,open=.46,far=1.25,light=.5},{x=5,z=-.8,pitch=.1,upper=1.2,lower=1.2,slit=.6,open=.8,far=1.1}}
local HEAVY=both{{x=-1.6,z=12,pitch=-.24,upper=.5,lower=.5,open=.12,far=.72,lift=4},{x=3,z=-9.6,pitch=.12,upper=0,lower=0,open=0,far=1.5,lift=-6,slack=1},{x=3,z=-9.2,pitch=.1,roll=.1,upper=0,lower=0,open=.06,far=1.35,lift=-5,slack=.9}}
local ROAR={pose{x=-.6,z=-2,upper=.3,lower=.3,open=.4,far=.75},pose{x=-1.6,z=4,pitch=-.3,upper=1.6,lower=1.6,slit=1.7,wide=1.24,open=1.9,far=1.5,lift=3,light=.5}}
local FLINCH=pose{x=-6,z=1.4,pitch=-.42,roll=.3,upper=.08,lower=.1,open=.5,far=1.35}
local CALL=pose{x=-1,z=5,pitch=-.55,upper=1.4,lower=1.3,slit=1.5,wide=1.1,open=1.5,far=1.2,lift=11,light=.6,rays=1}
local SLEEP=pose{x=0,z=-7.6,pitch=.2,roll=.08,upper=0,lower=0,open=.2,far=1.06,lift=-9.5,slack=.72}

local moves={}
-- The stones make an extra turn in a movement. They end in places that look like the first ones, so they do not turn back.
local function circle(q,w,u,turns) q.spin=q.spin+turns*TAU*ease(0,1,u)*w end
function moves.gaze(q,w,u,p)
  -- A gaze that stays keeps its full light.
  if u>=1 then to(q,GAZE[2],w) q.light=q.light+.16*sin(TAU*p.time*2)*w return end
  local a,h,f=stroke(p,u)
  three(q,GAZE,a*w,h*w,f*w)
end
function moves.blink(q,w,u) local a=max(hump(0,.24,.3,.56,u),hump(.5,.68,.72,1,u))*w q.upper,q.lower=q.upper*(1-a),q.lower*(1-a) end
function moves.roar(q,w,u)
  local b=hump(.14,.28,.8,1,u)*w
  to(q,ROAR[1],hump(0,.13,.15,.3,u)*w) to(q,ROAR[2],b)
  local t=sin(u*TAU*9)
  q.x,q.y,q.roll=q.x+.4*t*b,q.y+.5*sin(u*TAU*11)*b,q.roll+.06*t*b
  circle(q,w,u,.5)
end
function moves.flinch(q,w,u) to(q,FLINCH,w*hump(0,.16,.42,1,u)) end
function moves.heavy(q,w,u,p)
  local a,h,f=stroke(p,u)
  three(q,HEAVY,a*w,h*w,f*w)
  circle(q,w,u,.5)
  -- It lies on the ground for a moment and rocks.
  q.roll=q.roll+.12*sin(f*20)*f*w
end
function moves.sleep(q,w,u,p) local a=ease(0,1,w) to(q,SLEEP,a) end
function moves.wake(q,w,u)
  -- The shell shakes, the lids open a little, and then the whole eye opens and rises.
  local a=1-ease(.42,.78,u)
  to(q,SLEEP,a*w)
  local b,c=hump(.12,.2,.34,.42,u)*w,hump(.5,.68,.8,1,u)*w
  q.upper,q.lower,q.roll=q.upper+.35*b,q.lower+.3*b,q.roll+.08*sin(u*TAU*9)*(b+.3*a*w)
  to(q,ROAR[2],.7*c)
end
function moves.call(q,w,u)
  local b=hump(.1,.34,.82,1,u)*w
  to(q,CALL,b)
  q.roll=q.roll+.08*sin(u*TAU*3)*b
  circle(q,w,u,1)
end
-- Small movements at rest.
function moves.look(q,w,u)
  q.look=q.look+(.8*hump(.04,.16,.36,.46,u)-.8*hump(.46,.6,.82,.96,u))*w
  q.tilt=q.tilt+(.2*hump(.1,.2,.34,.46,u)-.24*hump(.5,.62,.8,.96,u))*w
end
function moves.shake(q,w,u)
  local a=hump(0,.12,.6,1,u)*w
  q.yaw,q.roll,q.upper,q.lower,q.open=q.yaw+.18*sin(u*TAU*4)*a,q.roll+.1*sin(u*TAU*4+1)*a,q.upper-.45*a,q.lower-.4*a,q.open-.25*a
end

-- The pose of the present picture.
local q={}

-- The colours: rock rock2 edge for the shell, root crystal for the parts that hang, ball vein iris iris2 for the eye, lid, and ray for the light in front of the pupil.
M.deepeye={build=function(s,o)
  local m=s.m
  m.size,m.z=o.k or 1,o.tall or 23
  m.floats,m.flap,m.anger,m.falls,m.held=true,.34,true,1.5,.7
  m.idle={{'blink',.55},{'look',2.8},{'blink',.55},{'shake',1.3}}
  m.mouth={BALL,R+1.5,0,0}
  -- The eye: the ball, two rings of the iris, and the slit.
  s.node=BALL
  egg(s,0,0,0,R,R,R,o.ball)
  for i=0,2 do
    local a=i*2.2+.5
    limb(s,3.6,sin(a)*6.3,cos(a)*6.3,5.6,sin(a+.25)*4.7,cos(a+.25)*4.7,.45,.3,o.vein)
  end
  s.node=IRIS
  egg(s,5.2,0,0,2.1,4.8,4.8,o.iris2)
  s.node=SHINE egg(s,5.9,0,0,1.55,3.5,3.5,o.iris,true)
  s.node=PUPIL limb(s,6.9,0,-1.7,6.9,0,1.7,.95,.95,0x140a20) dot(s,6.4,1.9,2.4,0xffffff,2.6,2,2)
  s.node=UPPER egg(s,0,0,.9,R+.35,R+.35,R+.35,o.lid)
  s.node=LOWER egg(s,0,0,-.9,R+.35,R+.35,R+.35,o.lid2)
  -- The shell. Each piece has a ridge in its middle.
  for i=0,PARTS-1 do
    s.node=PART+i
    local g=rough[i+1]
    local function at(row,side)
      local b=rows[row]
      local r=b[2]*(row>1 and g[row-1] or 1)*(side==0 and 1.09 or 1)
      local a=side*b[3]
      local x,y,z=b[1]+(row==4 and side==0 and g[4] or 0),sin(a)*r,cos(a)*r
      -- A corner of the flap is relative to its hinge.
      if row==4 then return {x-rows[3][1],y,z-rows[3][2],FLAP+i} end
      return {x,y,z}
    end
    for d=-1,1,2 do
      local c,e=d>0 and o.rock or o.rock2,d>0 and o.rock2 or o.rock
      tri(s,at(1,0),at(2,0),at(2,d),c)
      quad(s,at(2,0),at(2,d),at(3,d),at(3,0),e)
      quad(s,at(3,0),at(3,d),at(4,d),at(4,0),o.edge)
    end
    -- A crystal grows from three of the pieces.
    if i<3 then
      local x,z=i==0 and -2 or -4,i==0 and 9.6 or 9
      s.node=CRYSTAL+i
      limb(s,x,0,z,x-1.6,(i-1)*1.4,z+(i==0 and 7 or 4.6),1.6,.15,o.crystal,true)
    end
  end
  -- The roots. Three of them end in a crystal.
  for i=0,STRINGS-1 do
    local n=ROOTS+i*LINKS
    bond(s,PIVOT+i,0,0,0,n,0,0,0,1.3,1.05,o.root) bond(s,n,0,0,0,n+1,0,0,0,1.05,.75,o.root)
    if i<3 then s.node=n+1 limb(s,0,0,.6,0,0,-1.6,.3,1.5,o.crystal,true) limb(s,0,0,-1.6,0,0,-5,1.5,.12,o.crystal,true)
    else bond(s,n+1,0,0,0,n+2,0,0,0,.75,.2,o.root) end
  end
  for i=0,STONES-1 do s.node=STONE+i egg(s,0,0,0,2.1-i%2*.4,1.6,1.8-i%2*.3,i%2==0 and o.rock or o.edge) end
  s.node=CORE ball(s,0,0,0,2.6,o.ray,true)
  for i=0,RAYS-1 do s.node=RAY+i limb(s,0,0,0,3.4,0,0,.95,.2,o.ray,true) end
end,move=function(s,p)
  local m=s.m
  local act,u,k=p.act,p.u or 0,p.k or 0
  local fall,pace,turn,anger=p.fall,p.pace,p.turn or 0,p.anger or 0
  local a=TAU*p.step
  local live=1-min(1,fall*5)
  for i=1,count do local n=names[i] q[n]=normal[n] end
  -- It hangs in the air and sways. In a move it leans forward, and its look goes ahead of its body in a turn.
  q.z,q.y,q.roll=(.95*sin(a))*live,.5*sin(a+1)*live,.05*sin(a+2)*live
  -- The view comes from above, so the eye looks up a little, and to the side of the viewer.
  local vx,vy=F.viewer()
  q.pitch,q.x=(-.2+.05*cos(a))*live+.26*pace,1.5*pace
  q.look,q.roll=.75*turn+.22*max(-1,min(1,vy*1.4))*max(0,vx+.4)*live,q.roll-.22*turn
  -- Without a foe the look wanders and the lids hang. With a foe the eye is open and the slit is thin.
  q.look,q.tilt=q.look+.2*sin(a)*(1-anger)*live,-.13*live+.1*sin(a+2.2)*(1-anger)*live
  q.upper,q.lower,q.slit,q.open=1+.3*anger,1+.25*anger,1.06-.42*anger,1.12+.2*anger
  if act then
    if act=='sleep' or act=='wake' then q.look,q.tilt=q.look*(1-k),q.tilt*(1-k) end
    moves[act](q,k,u,p)
  end
  local j=1-(act and k or 0)
  local wind,hit,follow=p.wind*j,p.hit*j,p.follow*j
  if wind+hit+follow>0 then three(q,BLOW,wind,hit,follow) end

  -- The death: the light flares, the shell bursts into five pieces, and the eye drops to the ground and goes dark.
  local flash,burst,drop,dark=0,0,0,0
  if fall>0 then
    flash,burst,drop,dark=hump(0,.12,.2,.34,fall),ease(.16,.24,fall),ease(.26,.5,fall),ease(.3,.62,fall)
    to(q,ROAR[2],flash) to(q,FLINCH,hump(0,.05,.08,.16,fall)*.7)
    local t=flash*sin(fall*150)
    q.x,q.roll=q.x*(1-drop)+.5*t,q.roll+.1*t
    q.upper,q.lower,q.slit,q.light=q.upper+(.8-q.upper)*dark,q.lower+(.9-q.lower)*dark,q.slit+(1.9-q.slit)*dark,(q.light+flash)*(1-dark)
    q.look,q.tilt,q.pitch=q.look+(.3-q.look)*dark,q.tilt*(1-dark),q.pitch+(-.78-q.pitch)*drop
    -- The eye bounces one time.
    q.z=q.z+(R-.6-m.z-q.z)*drop*drop+2.4*hump(.5,.58,.58,.68,fall)
    q.roll,q.slack=q.roll+(.5-q.roll)*drop,drop
  end

  local z=m.z+q.z
  joint(BODY,ROOT,q.x,q.y,z,q.yaw,q.pitch,q.roll)
  joint(BALL,BODY,0,0,0,q.look,q.tilt,0)
  joint(IRIS,BALL,0,0,0,0,0,0) stretch(IRIS,1,q.wide,q.wide)
  spot(SHINE,IRIS,0,0,0) Z[SHINE]=dark<.9 and 1 or 0
  joint(PUPIL,BALL,q.wide>1 and .1 or 0,0,0,0,0,0) stretch(PUPIL,1,1,1.12-.12*min(2,q.slit)+.25*max(0,1-q.slit))
  Z[PUPIL]=(q.upper+q.lower>.3) and max(.3,min(1.9,q.slit)) or 0
  -- A lid is an egg that covers a little more than one half of the eye. At 0 the two edges meet below the middle, and at 1 the
  -- edges stand 40 degrees above and 35 degrees below it.
  joint(UPPER,BODY,0,0,0,.35*q.look,-.08-.96*q.upper,0)
  joint(LOWER,BODY,0,0,0,.35*q.look,.45+.5*q.lower,0)

  -- The shell. A piece turns on a hinge at the back of the eye, and its flap folds over the front. In the fall each piece flies to
  -- its own place on the ground.
  for i=0,PARTS-1 do
    local g=i*TAU/PARTS
    local open=q.open+.05*sin(a+i*1.3)*live
    local swing=(1-open)*(open>1 and .34 or .15)
    joint(HINGE,BODY,-8,0,0,0,0,-g) joint(PART+i,HINGE,0,0,0,0,swing,0) spot(PART+i,PART+i,8,0,0)
    local t=burst>0 and max(0,min(1,(fall-.17-i*.012)/(.4+i*.03))) or 0
    if t>0 then
      -- The place now, and the place on the ground. The way between them is an arc.
      local b=ruin[i+1]
      local x,y,h=F.at(PART+i,0,0,0)
      local e=t*(2-t)
      joint(PART+i,ROOT,x+(b[1]*1.5-x)*e,y+(b[2]*1.35-y)*e,h+(b[3]-h)*t*t+31*t*(1-t)*(1-.3*(i%2)),b[4]*e,b[5]*e+3.5*t*(1-t),-g*(1-e)+b[6]*e)
      spot(PART+i,PART+i,0,0,-6*e)
    end
    -- A crystal breaks when the light goes out.
    if i<3 then spot(CRYSTAL+i,PART+i,0,0,0) Z[CRYSTAL+i]=max(0,1-1.1*dark) end
    joint(FLAP+i,PART+i,rows[3][1],0,rows[3][2],0,(1-open)*(open>1 and .7 or .8),0)
  end

  -- The roots hang from the lower side and swing after the body.
  for i=0,STRINGS-1 do
    local b=strings[i+1]
    local n=ROOTS+i*LINKS
    local x,y,h=F.at(BODY,b[1],b[2],-8.2+abs(b[1])*.35)
    if drop>0 then h=max(1,h) end
    spot(PIVOT+i,ROOT,x,y,h)
    local l=b[3]*(1-.5*q.slack)
    F.hang(n,LINKS,x,y,h,l,.12+.85*pace+(q.slack>0 and .9*q.slack*(i%2==0 and 1 or -1) or 0),.1,.08*(i-2)-.3*turn+.5*q.slack*(i-2)*.5,.12,a+i*1.7,1)
    if i<3 then Z[n+1]=max(0,1-1.1*dark) end
  end

  -- The stones circle around the eye. In one beat each stone goes to the place of the next equal one, so the circle has no jump.
  for i=0,STONES-1 do
    local g=a*.5+i*TAU/STONES+q.spin
    local r=16.5*q.far
    local x,y,h=q.x+cos(g)*r,q.y+sin(g)*r,z+q.lift-1+1.4*sin(g*2+i%2)
    if drop>0 then
      local b=g+.6
      x,y,h=x+(cos(b)*r*1.15-x)*drop,y+(sin(b)*r*1.15-y)*drop,h+(1.6-h)*drop*drop
    end
    joint(STONE+i,ROOT,x,y,max(1.6,h),g*2,g,0)
  end

  -- The light in front of the pupil. The rays run to it from all sides, or they shoot out to the front.
  Z[CORE]=q.light>.03 and q.light*(1+.08*sin(a*8)) or 0
  if q.light>.03 then spot(CORE,BALL,R+1.2+1.6*q.light,0,0) end
  local out=q.beam>.5
  for i=0,RAYS-1 do
    local w=max(q.rays,q.beam)
    if w<=.05 then Z[RAY+i]=0
    else
      local v=(u*(out and 9 or 5)+p.time*3+i*.27)%1
      local g=i*TAU/RAYS+.4
      if out then
        local r=1.2+1.6*v
        joint(HINGE,BALL,R+4+13*v,sin(g)*r,cos(g)*r,0,0,0)
      else
        local r=2+13*(1-v)
        joint(HINGE,BALL,R+1.5+3*(1-v),sin(g)*r,cos(g)*r,0,0,0)
      end
      -- The thick end of a ray is its front.
      local x,y,h=F.at(HINGE,0,0,0) local x2,y2,h2=F.at(BALL,out and -40 or R+2,0,0)
      Rig.aim(RAY+i,ROOT,x,y,h,out and x2-x or x-x2,out and y2-y or y-y2,out and h2-h or h-h2)
      stretch(RAY+i,out and 1.7 or 1,1,1)
      Z[RAY+i]=w*min(1,v*3,(1-v)*5+.2)
    end
  end
end,acts={'gaze','blink','roar','flinch','heavy','sleep','wake','call','look','shake'},joins={wake='sleep'}}
end
