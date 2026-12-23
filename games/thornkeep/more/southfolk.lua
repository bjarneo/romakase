-- The people of the far south: men in bronze who grow from teeth, a giant with one eye, a man with the head of a bull,
-- and a giant whose face is on his chest.
-- Each body plan wraps the plan of a person in models.lua. The files southfolk_sown, southfolk_cyclops, southfolk_minotaur
-- and southfolk_giant hold the shapes and the movements. This file plays the movements.
--
-- A pose holds the words of the movements in models.lua (hip fore left yaw lean turn side nod gaze cock r l tool grip slip
-- bare fl fr) and the words in the list own below. Words that a pose leaves out come from the pose base of the creature.
-- A track is a list of keys {time, pose, speed before, speed after}. The body flows through a key. With the two speeds
-- it arrives and leaves at this part of the mean speed: 0,0 is a stop, and 2.4,0 is a blow that lands.
-- A creature has these tracks:
--   rest walk run      loops: four cycles of the slow clock, and one stride. A loop with another name has the field loop.
--   blow               the poses for the rise, the blow and the way back of a light blow. A list holds blows that take turns.
--   fall               the way to the ground
--   the names in acts  a movement with one of these forms:
--     {keys}           mark is the time of the key that meets the blow of the rules, when there is one. again plays it as a
--                      pose that stays, so many times in one cycle. whole is for a creature that is not there before it.
--                      more changes the pose by code, for example for a shake.
--     {up=,hit=,back=} the rise, the pose of the blow and the way back. The blow is as fast as each other blow.
--     {enter=,stay=}   a pose that stays. enter leads into it and out of it, stay is a loop of four cycles, and go is a stride.
--                      rate=1 plays the loop once in each cycle.
local P={}
local ffi=require 'ffi'
local pi,max,min,floor,sqrt=math.pi,math.max,math.min,math.floor,math.sqrt
local TAU=2*pi

-- Words ------------------------------------------------------------------------
-- The plan of a person reads the first list and the ten numbers of the feet.
local person={'hip','fore','left','yaw','lean','turn','side','nod','gaze','cock','rw','ra','rq','ry','ru','lw','la','lq','ly','lu','tw','tb','te','to','gw','far','slip','bare'}
local own={
  'px','py','pz','pitch','roll','spin',      -- the whole body: its place, and its turns around the point between the feet
  'sa','sb','sc',                            -- the shield: its turn to the left, the lean of its top and its roll
  'sag',                                     -- how far the shield hangs below the hand
  'jaw','smile','brow','lid','ex','ey',      -- the face: the mouth, its corners, the brows, the lids and the direction of the eyes
  'ear','tail','lift','fist','palm',         -- the ears, the tail to the side and up, and the closed right and left hand
  'point','stow',                            -- a finger that points, and a weapon that hangs on the back
  'puff','heave','rock','jar','earth','sink', -- steam, a deep breath, what the hands hold, loose earth, and the way into the ground
  'wing','flap','sail','stare','flare','pull','melt', -- the pack greatfoes: wings, snakes, light, the string of a bow, and a body of water
  'prop','rope'}                             -- the pack peoples: a thing in the hands, and the way of a rope
local W,names={},{}
for _,list in ipairs{person,{'f0','f1','f2','f3','f4','f5','f6','f7','f8','f9'},own} do for _,q in ipairs(list) do names[#names+1]=q W[q]=#names end end
local COUNT=#names+1
local groups={r=true,l=true,tool=true,grip=true,fl=true,fr=true,shield=true}
P.W=W
function P.sums() return ffi.new('double[?]',COUNT) end

local function ease(u) return u<=0 and 0 or u>=1 and 1 or u*u*(3-2*u) end
P.ease=ease
-- Turn a pose into a list of places and numbers. m holds the measures of the look.
local function compile(m,base,t)
  local leg,arm,wide=m.leg,2*m.arm,5.3*m.w
  local v=P.sums()
  local function word(q) local x=t[q] if x==nil then x=base[q] end return x end
  for q in pairs(t) do assert(W[q] or groups[q],'No pose has the word '..tostring(q)) end
  for q in pairs(base) do assert(W[q] or groups[q],'No pose has the word '..tostring(q)) end
  for _,q in ipairs(names) do v[W[q]]=word(q) or 0 end
  for _,q in ipairs{'hip','fore','left','px','py','pz'} do v[W[q]]=v[W[q]]*leg end
  for _,q in ipairs{'r','l'} do
    local h=word(q)
    if h then v[W[q..'w']],v[W[q..'a']],v[W[q..'q']],v[W[q..'y']],v[W[q..'u']]=1,h[1],h[2]*arm,h[3]*wide,h[4] or 0 end
  end
  local h=word'tool'
  if h then v[W.tw],v[W.tb],v[W.te],v[W.to]=1,h[1],h[2] or 0,h[3] or 0 end
  h=word'grip' if h then v[W.gw],v[W.far]=1,h end
  h=word'shield' if h then v[W.sa],v[W.sb],v[W.sc]=h[1],h[2] or 0,h[3] or 0 end
  for i,q in ipairs{'fl','fr'} do
    local f=word(q)
    if f then
      local x,y,k=(f[1] or 0)*leg,(f[2] or 0)*leg,W.f0+i*5-5
      v[k],v[k+1],v[k+2],v[k+3],v[k+4]=x,y,(f[4] or 0)*leg,f[3] or 0,x*x+y*y
    end
  end
  local n=0
  for i=1,COUNT-1 do if v[i]~=0 then n=n+1 end end
  local c={n=n,i=ffi.new('int32_t[?]',n+1),v=ffi.new('double[?]',n+1)}
  n=0
  for i=1,COUNT-1 do if v[i]~=0 then c.i[n],c.v[n]=i,v[i] n=n+1 end end
  return c
end
local function add(C,c,w)
  local i,v=c.i,c.v
  for j=0,c.n-1 do local k=i[j] C[k]=C[k]+v[j]*w end
end
P.add=add

-- Tracks -----------------------------------------------------------------------
local FLOW=-99
local function track(m,base,keys,loop)
  local n=#keys
  local f={n=n,loop=loop,t=ffi.new('double[?]',n+3),before=ffi.new('double[?]',n+3),after=ffi.new('double[?]',n+3)}
  for i,k in ipairs(keys) do
    f[i]=compile(m,base,k[2])
    f.t[i]=k[1]
    f.before[i],f.after[i]=k[3] or FLOW,k[4] or k[3] or FLOW
  end
  if loop then
    assert(keys[1][1]==0,'A loop starts at 0')
    f[0],f[n+1],f[n+2]=f[n],f[1],f[2] or f[1]
    f.t[0],f.t[n+1],f.t[n+2]=f.t[n]-1,1,1+(n>1 and f.t[2] or 1)
    f.before[n+1]=f.before[1]
  else
    f[0],f[n+1]=f[1],f[n]
    f.t[0],f.t[n+1]=f.t[1]-1,f.t[n]+1
    if f.after[1]==FLOW then f.after[1]=0 end
    if f.before[n]==FLOW then f.before[n]=0 end
  end
  return f
end
-- Add the pose of a track at the time t with the weight w.
local function play(C,f,t,w)
  local n,T=f.n,f.t
  if f.loop then t=t-floor(t)
  elseif t<=T[1] then return add(C,f[1],w)
  elseif t>=T[n] then return add(C,f[n],w) end
  local i,last=1,f.loop and n or n-1
  while i<last and T[i+1]<=t do i=i+1 end
  local h=T[i+1]-T[i]
  local u=(t-T[i])/h
  local u2=u*u
  local u3=u2*u
  local x,y=u3-2*u2+u,u3-u2
  local a,b,c,d=0,2*u3-3*u2+1,3*u2-2*u3,0
  local v=f.after[i]
  if v==FLOW then v=h/(T[i+1]-T[i-1]) a,c=-x*v,c+x*v else b,c=b-x*v,c+x*v end
  v=f.before[i+1]
  if v==FLOW then v=h/(T[i+2]-T[i]) b,d=b-y*v,y*v else b,c=b-y*v,c+y*v end
  if a~=0 then add(C,f[i-1],a*w) end
  add(C,f[i],b*w) add(C,f[i+1],c*w)
  if d~=0 then add(C,f[i+2],d*w) end
end
P.play=play
-- Compile the movements of a look. A track that begins or ends beside the normal pose gets a key there.
local function prepare(m,base,moves)
  local T={}
  local rest=compile(m,base,{})
  local function row(keys,first,last)
    local list={}
    if first and keys[1][1]>0 then list[1]={0,{},0,0} end
    for _,k in ipairs(keys) do list[#list+1]=k end
    if last and list[#list][1]<1 then list[#list+1]={1,{},0,0} end
    return track(m,base,list)
  end
  for name,q in pairs(moves) do
    local f
    if name=='rest' or name=='walk' or name=='run' or q.loop then f=track(m,base,q,true)
    elseif q.up then f={up=row(q.up,true),hit=compile(m,base,q.hit),back=row(q.back,false,true)}
    elseif q.enter or q.stay then
      f={enter=row(q.enter,true),stay=q.stay and track(m,base,q.stay,true),go=q.go and track(m,base,q.go,true)}
      f.rate=q.rate or .25
      if q.blow then f.blow={} for i,b in ipairs(q.blow) do f.blow[i]=compile(m,base,b) end end
    elseif type(q[1][1])=='number' then f=row(q,true,true)
    elseif type(q[1][1])=='table' then f={} for i,b in ipairs(q) do f[i]={} for j,c in ipairs(b) do f[i][j]=compile(m,base,c) end end
    else f=compile(m,base,q[1]) end
    f.mark,f.at,f.more,f.again,f.whole=q.mark,q.at,q.more,q.again,q.whole
    T[name]=f
  end
  T.base=rest
  return T
end

-- One pose ----------------------------------------------------------------------
-- The poses of a light blow. A creature with more than one form changes it with each blow.
local function strike(C,b,k,p,w,h,f)
  if w>0 then add(C,b[1],w*k) end
  if h>0 then add(C,b[2],h*k) end
  if f>0 then add(C,b[3],f*k) end
end
-- The steps, the rest and the stance of a creature with a foe. set names the tracks for the present state of the body.
-- Its field acts names the movements that this state changes, and lid is the least that the eye is shut.
local function stand(C,T,p,k,lag,set)
  local rest,walk,run,alert=T.rest,T.walk,T.run,T.alert
  if set then rest,walk,run,alert=T[set.rest],T[set.walk],T[set.run],T[set.alert] end
  local pace,fast=min(1,p.pace),min(1,p.run)
  if pace<1 then play(C,rest,(p.time-lag)/4,k*(1-pace)) end
  if pace>0 then
    if fast<1 then play(C,walk,p.step-lag,k*pace*(1-fast)) end
    if fast>0 then play(C,run,p.step-lag,k*pace*fast) end
  end
  local a=(p.anger or 0)*(1-.5*pace)
  if a>0 and alert then add(C,alert,k*a) add(C,T.base,-k*a) end
end
-- Sum up the pose of a creature. lag is more than 0 for the pose a moment ago, which moves the loose parts.
-- landed is true from the moment of a blow on. The function place of a creature asks it, for example to let go of a stone.
local landed=false
function P.landed() return landed end
local function sum(C,s,p,lag)
  ffi.fill(C,COUNT*8)
  landed=p.follow>0 or p.hit>.6
  local m=s.m
  local T=m.tracks
  local set=m.state and m.state(p,T)
  local left=1
  if p.fall>0 then
    -- The body leaves its last pose in the first moment of the fall.
    local g=ease(p.fall*m.falls/.3)
    play(C,T.fall,max(0,p.fall-lag*.5),g)
    left=1-g
    if left<=0 then return end
  end
  local w,h,f=p.wind,p.hit,p.follow
  -- A state of the body can have its own form of a movement.
  local act=p.act
  local q=act and T[set and set.acts[act] or act]
  if q then
    local k,u=p.k or 0,p.u or 0
    if q.enter then
      -- The weight leads along the way into the pose, so a slow way in has more than two poses.
      local g,v=ease(k*5)*left,u<1 and min(1,u*4,(1-u)*4)*k or k
      local part=1-w-h-f
      local e=q.stay and ease((v-.7)/.3) or 0
      local pace=q.go and min(1,p.pace)*e or 0
      if e<1 then play(C,q.enter,v,g*part*(1-e)) end
      if e>pace then play(C,q.stay,(p.time-lag)*q.rate,g*part*(e-pace)) end
      if e>pace and q.more then q.more(C,((p.time-lag)*q.rate)%1,g*part*(e-pace),p) end
      if pace>0 then play(C,q.go,p.step-lag,g*part*pace) end
      strike(C,q.blow or T.blow[(p.blows or 0)%#T.blow+1],g,p,w,h,f)
      left=left-g
    else
      -- A creature that comes out of the ground is not there before its movement, so it has the full weight at once.
      local g=ease(q.whole and u<.5 and 1 or k)*left
      local at=p.at or 1
      local given=at<1 and not p.free
      u=max(0,u-lag*.6)
      -- The blow of the rules stays in w, h and f. A light blow that this movement breaks off fades with them.
      if q.up then
        local hit=h
        if not given then
          at=q.at or .55
          hit=u<at and ease((u-at+.1)/.1) or 1-ease((u-at-.03)/.08)
        end
        landed=u>=at-.02
        if u<at then play(C,q.up,u/at,g*(1-hit)) else play(C,q.back,(u-at)/(1-at),g*(1-hit)) end
        if hit>0 then add(C,q.hit,g*hit) end
      else
        local mark=q.mark
        -- A movement that a rule uses as a pose that stays plays again and again.
        if q.again and p.u>=1 then u=(p.time*q.again-lag)%1 end
        if mark and given then u=u<at and u/at*mark or mark+(u-at)/(1-at)*(1-mark) end
        play(C,q,u,g)
        if q.more then q.more(C,u,g,p) end
        if mark then landed=u>=mark end
      end
      left=left-g
    end
  end
  if left>0 then
    strike(C,T.blow[(p.blows or 0)%#T.blow+1],left,p,w,h,f)
    stand(C,T,p,left*(1-w-h-f),lag,set)
  end
  if set then C[W.lid]=max(C[W.lid],set.lid) end
end

-- more/peoples plays its movements with the same tracks.
P.person,P.prepare,P.sum=person,prepare,sum

function P.models(M,kit)
  local Rig=kit.Rig
  local N,Z,joint,spot=Rig.N,Rig.Z,Rig.joint,Rig.spot
  local human=M.human
  -- The plan of a person plays one movement with the weight 1. It holds the sums of this file.
  local record={n=76}
  for i,q in ipairs(person) do record[i*2-1],record[i*2]=q,0 end
  for i=0,9 do record[i*2+57],record[i*2+58]=i,0 end
  local whole={record,own=true,curve=function() return 1 end}
  local B={W=W,ease=ease,human=human,kit=kit,M=M,landed=P.landed}
  local C,D=P.sums(),P.sums()
  local GROUND=5                             -- The place of the feet before the body turns or goes into the ground.
  B.GROUND=GROUND
  -- Return the place of a node in the axes of the body, or in the axes of the node b, in units of the figure.
  function B.where(n,b)
    n,b=n*12,(b or 0)*12
    local x,y,z=N[n+3]-N[b+3],N[n+7]-N[b+7],N[n+11]-N[b+11]
    local k=1/(N[b]*N[b]+N[b+4]*N[b+4]+N[b+8]*N[b+8])
    return (N[b]*x+N[b+4]*y+N[b+8]*z)*k,(N[b+1]*x+N[b+5]*y+N[b+9]*z)*k,(N[b+2]*x+N[b+6]*y+N[b+10]*z)*k
  end
  -- Return the direction of the axis 0, 1 or 2 of a node in the axes of the node b.
  function B.along(n,axis,b)
    n,b=n*12+axis,(b or 0)*12
    local x,y,z=N[n],N[n+4],N[n+8]
    local k=1/(N[b]*N[b]+N[b+4]*N[b+4]+N[b+8]*N[b+8])
    return (N[b]*x+N[b+4]*y+N[b+8]*z)*k,(N[b+1]*x+N[b+5]*y+N[b+9]*z)*k,(N[b+2]*x+N[b+6]*y+N[b+10]*z)*k
  end
  -- The nodes from a to b come out of the ground. A node below it moves up to its surface and hides its shapes.
  function B.bury(a,b,deep)
    local g=GROUND*12
    local k=1/(N[g+2]*N[g+2]+N[g+6]*N[g+6]+N[g+10]*N[g+10])
    for n=a,b do
      local q=n*12
      local z=(N[g+2]*(N[q+3]-N[g+3])+N[g+6]*(N[q+7]-N[g+7])+N[g+10]*(N[q+11]-N[g+11]))*k
      if z<0 then
        N[q+3],N[q+7],N[q+11]=N[q+3]-N[g+2]*z,N[q+7]-N[g+6]*z,N[q+11]-N[g+10]*z
        Z[n]=Z[n]*max(0,1+z/(deep or 2.5))
      end
    end
  end
  -- Return the height of a point of a node above the ground.
  local function height(n,x,y,z)
    local g,q=GROUND*12,n*12
    local a,b,c=N[g+2],N[g+6],N[g+10]
    return (a*(N[q]*x+N[q+1]*y+N[q+2]*z+N[q+3]-N[g+3])+b*(N[q+4]*x+N[q+5]*y+N[q+6]*z+N[q+7]-N[g+7])+c*(N[q+8]*x+N[q+9]*y+N[q+10]*z+N[q+11]-N[g+11]))/(a*a+b*b+c*c)
  end
  B.height=height
  -- Keep a node at least at this height above the ground.
  function B.above(n,least)
    local g,q=GROUND*12,n*12
    local z=least-height(n,0,0,0)
    if z>0 then N[q+3],N[q+7],N[q+11]=N[q+3]+N[g+2]*z,N[q+7]+N[g+6]*z,N[q+11]+N[g+10]*z end
  end
  -- Turn a weapon around the hand until its end is above the ground. Each row of ends holds a point x,z on the axes of the weapon.
  function B.raise(n,ends,least)
    local _,_,ay=B.along(n,0,GROUND) local _,_,uy=B.along(n,1,GROUND) local _,_,uz=B.along(n,2,GROUND)
    local flat=max(.35,sqrt(max(0,1-ay*ay)))
    local turn=0
    for i=1,#ends do
      local e=ends[i]
      local z=least-height(n,e[1],0,e[2])
      if z>0 then turn=max(turn,z/(e[1]*flat)) end
    end
    if turn>0 then
      local l=1/max(.05,sqrt(uy*uy+uz*uz))
      joint(n,n,0,0,0,turn*uy*l,-turn*uz*l,0)
    end
    return turn
  end
  -- Move a node along the axes of the node b.
  function B.shift(n,b,x,y,z)
    n,b=n*12,b*12
    for i=0,8,4 do N[n+i+3]=N[n+i+3]+N[b+i]*x+N[b+i+1]*y+N[b+i+2]*z end
  end
  -- Record a cloud of steam: one ball for each of the nodes from first on. The balls share one number, so no ink divides the cloud.
  function B.cloud(s,first,count,c)
    local id
    for n=first,first+count-1 do
      s.node=n Rig.ball(s,0,0,0,1,c)
      local q=s.limbs[#s.limbs]
      id=id or q.id q.id=id
    end
  end
  -- Make a body plan. q holds the acts, the small movements, the function draw with the shapes, and the function place that
  -- moves the parts which a person does not have. The function whirl gives the angle of a full turn of the body. Such a turn
  -- ends where it begins, so it does not go back when the movement fades.
  function B.plan(q)
    local face=q.face or .28
    local plan={acts=q.acts,idle=q.idle,held=q.held,joins=q.joins}
    function plan.build(s,o)
      human.build(s,o)
      -- The measures come from the plan of a person. All shapes come from this pack.
      for _,k in ipairs{'limbs','eggs','faces','dots','trails','waves','cloths'} do s[k]={} end
      s.n,s.spare=0,nil
      local m=s.m
      m.idle,m.guard,m.mouth,m.jaw,m.loose,m.suit=nil,nil,nil,nil,nil,nil
      for k,v in pairs(q.measure and q.measure(m,o) or {}) do m[k]=v end
      m.thigh=m.hip-1.8-m.shin+.05
      m.leg=(m.thigh+m.shin)/13.6
      m.moves={own=whole}
      m.falls,m.anger,m.fine=q.falls,q.anger,q.fine
      local k=m.step or 1
      -- A heavy body does not run like a person. fast is the part of a run in its steps.
      m.fast=q.fast or 1
      m.stride={27*m.leg*k,(27+33*m.fast)*m.leg*k,q.gait[1],q.gait[2],q.gait[3]}
      m.state=q.state
      q.draw(s,o,m)
      -- base can be a function of the options, for a body with more than one stance.
      m.tracks=prepare(m,type(q.base)=='function' and q.base(o) or q.base,q.moves(o))
    end
    function plan.move(s,p)
      local m=s.m
      -- The dead do not breathe.
      local clock,weight=p.time,p.k
      if p.fall>0 then p.time=0 end
      p.k=p.act and weight or 0
      sum(D,s,p,.07) sum(C,s,p,0)
      -- A person who shows the side turns a little toward the camera.
      local r=N[0]*N[0]+N[1]*N[1]
      local a=r>0 and Rig.k>0 and -N[0]/sqrt(r) or 0
      spot(GROUND,0,0,0,0)
      local yaw=C[W.spin]
      if q.whirl then
        local u=q.whirl(p)
        yaw=yaw+(u<pi and u*(u<0 and 1 or p.k) or TAU-(TAU-u)*p.k)
      end
      joint(0,0,C[W.px],C[W.py],C[W.pz],yaw+face*a*a*a,C[W.pitch],C[W.roll])
      for i=1,38 do record[i*2]=C[i] end
      -- The plan of a person makes the hips of a walker lower than the pose says. Here they stay as the pose says.
      local gait=p.fall>0 and 0 or p.pace*(m.step or 1)
      record[2]=C[1]/max(.2,1-.6*gait)
      local stood=p.stand
      p.stand=stood or 1-min(1,p.pace)
      local act,u,k,wind,hit,follow,fall,pace,run,trail,gaze=p.act,p.u,p.k,p.wind,p.hit,p.follow,p.fall,p.pace,p.run,p.trail,p.gaze
      p.act,p.u,p.k,p.wind,p.hit,p.follow,p.fall,p.trail,p.gaze='own',0,1,0,0,0,0,0,0
      if fall>0 then p.pace=0 else p.pace=pace*(m.step or 1) end
      p.run=run*m.fast
      human.move(s,p)
      p.act,p.u,p.k,p.wind,p.hit,p.follow,p.fall,p.pace,p.run,p.trail,p.gaze=act,u,k,wind,hit,follow,fall,pace,run,trail,gaze
      p.stand=stood
      q.place(s,p,C,D)
      p.time,p.k=clock,weight
    end
    if jit then jit.off(plan.move) jit.off(q.place) end
    return plan
  end
  for _,name in ipairs{'sown','cyclops','minotaur','giant'} do require('more.southfolk_'..name)(M,B) end
  -- A later pack takes these tools for bodies of its own. It adds its words to the list own.
  P.kit,P.tools=B,B
end

function P.cast(add)
  add('sown_man','sown',{k=1.06},60,64)
  add('sown_captain','sown',{captain=true,k=1.14},64,68)
  add('cyclops','cyclops',{k=1.95},120,120)
  add('minotaur','minotaur',{k=1.65},120,112)
  add('headless_giant','headless',{k=1.95},128,120)
  -- The shadow and the rings follow the hips of these bodies, also in a deep step and on the ground.
  local trunks=require'models'.trunks
  if trunks then for _,plan in ipairs{'sown','cyclops','minotaur','headless'} do trunks[plan]=1 end end
end

function P.motion(T)
  T.clocks.sown,T.clocks.cyclops,T.clocks.minotaur,T.clocks.headless=1,1,1,1
end
return P
