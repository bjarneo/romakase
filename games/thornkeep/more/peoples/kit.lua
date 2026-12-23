-- What the elves, the pirates and the Ashkai share: the way to build a body in clothes, and the way to play its movements.
-- Each plan has the skeleton of a person and moves on the tracks of southfolk.lua, which explains poses and tracks.
-- clothes.lua gives the clothes and the hair, and arms.lua gives the weapons. Each people brings a body, a face and tracks of its own.
-- A rest, a walk and each movement are complete poses, so a people stands and walks in its own way and not like others.
return function(M,kit)
  local K={}
  local South,Clothes,Arms=require 'more.southfolk',require 'clothes',kit.Arms
  local B,W,sum=South.tools,South.W,South.sum
  local Rig,human=kit.Rig,M.human
  local N,Z=Rig.N,Rig.Z
  local joint,spot,aim=Rig.joint,Rig.spot,Rig.aim
  local limb,ball,egg,tri,quad,dot,bond,streak=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond,Rig.streak
  local sin,cos,pi,max,min,abs,floor,sqrt,atan2=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt,math.atan2
  local TAU=2*pi
  K.B,K.W,K.Rig,K.Clothes,K.Arms,K.human,K.M,K.kit=B,W,Rig,Clothes,Arms,human,M,kit
  -- The nodes of a person. A pair holds the left side first.
  K.HIP,K.GUT,K.CHEST,K.HEAD,K.THIGH,K.SHIN,K.FOOT,K.ARM,K.FORE,K.HAND,K.TOOL,K.GUARD,K.NOCK,K.WIRE,K.ARROW=1,2,3,4,6,8,10,12,14,16,18,19,20,21,187
  -- The nodes that these plans use for things of their own: 22 to 29 and 144 to 167. The clothes have those between them.
  K.OWN,K.MORE=22,144
  local HIP,GUT,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND,TOOL,ARROW,NOCK=1,2,3,4,6,8,10,12,14,16,18,187,20
  -- The first of the 18 nodes of the streak behind a blade, as in models.lua, and a node for the chest of a moment before.
  local TRAIL,PAST=110,167
  local ink=0x1a1026
  K.ink=ink

  -- Curves ---------------------------------------------------------------------------
  local ease=South.ease
  K.ease=ease
  function K.hump(u,a,b,c,d) return ease((u-a)/(b-a))*(1-ease((u-c)/(d-c))) end
  function K.mix(a,b,u) return a+(b-a)*u end
  -- Swap the left side and the right side of a pose.
  function K.mirror(t)
    local o={}
    for q,v in pairs(t) do o[q]=v end
    local function hand(h) return h and {h[1],h[2],-h[3],h[4]} end
    o.r,o.l,o.fl,o.fr=hand(t.l),hand(t.r),t.fr,t.fl
    for _,q in ipairs{'left','yaw','turn','side','gaze','cock','roll','spin'} do o[q]=t[q] and -t[q] end
    if t.tool then o.tool={t.tool[1],-(t.tool[2] or 0),-(t.tool[3] or 0)} end
    return o
  end
  -- Return a pose with the changes of another list.
  function K.with(t,more) local o={} for q,v in pairs(t) do o[q]=v end for q,v in pairs(more) do o[q]=v end return o end
  -- Make a loop of n keys from a function. It gets the sine and the cosine of the phase, and the phase.
  function K.loop(n,f)
    local t={}
    for i=0,n-1 do local a=TAU*i/n t[i+1]={i/n,f(sin(a),cos(a),i/n)} end
    return t
  end

  -- Bodies -----------------------------------------------------------------------------
  -- Set the measures. age is a list of factors for a child: the legs, the trunk and the arms. A child also has a large head.
  function K.measure(m,o,q)
    local a=q.age or {1,1,1}
    m.hip,m.shin=q.hip*a[1],q.shin*a[1]
    m.sh=m.hip+(q.sh-q.hip)*a[2]
    m.arm,m.w,m.size=q.arm*a[3],q.w*(o.wide or 1),o.k or 1
    m.thigh=m.hip-1.8-m.shin+.05
    m.leg=(m.thigh+m.shin)/13.6
    m.human=true
    -- How far the head stands above and before its place on a person.
    m.up,m.ahead=q.up or 0,q.ahead or 0
  end
  -- Record the trunk, the arms and the legs. t holds the colours that clothes.lua gives below the clothes, and q the radii.
  -- bare tells that the feet have no shoes.
  function K.body(s,o,t,q)
    local m=s.m
    local w,skin=m.w,o.skin
    local shirt,legs=t.shirt or o.shirt or skin,t.legs or o.legs or skin
    local boots=t.boots or o.boots or skin
    local shin=t.shin or o.shin or boots
    local sleeve=t.sleeve or o.sleeve or shirt
    local fore=t.fore or o.fore or sleeve
    for i=0,1 do
      if not (t.covered or t.thigh) then bond(s,THIGH+i,0,0,0,SHIN+i,0,0,0,q.thigh*w,q.knee,legs) end
      if not t.calf and not (o.peg and i==1) then bond(s,SHIN+i,0,0,0,FOOT+i,0,0,.2,q.knee*.98,q.ankle,shin) end
      s.node=FOOT+i
      if o.peg and i==1 then -- The plan draws the wooden leg.
      elseif boots==skin then
        limb(s,-.2,0,-.5,2.5,0,-.85,q.foot*.86,q.foot,skin)
      else egg(s,1.1,0,-.4,2.6,q.foot*1.3,1.45,boots) end
    end
    s.node=HIP
    egg(s,0,0,1,3.3*w,(q.hips or 4)*w,3,t.hip or legs)
    bond(s,HIP,0,0,2,CHEST,0,0,-1.6,(q.waist or 3)*w,3.8*w,shirt)
    s.node=CHEST
    egg(s,0,0,-1.9,3.8*w,(q.chest or 5.1)*w,3.8,shirt)
    if o.breast then egg(s,1.5*w,0,-2.3,2.7*w,3.7*w,2.1,shirt) end
    egg(s,0,0,1.5,2.5*w,2.9*w,1.9,t.neck or o.neck or shirt)
    bond(s,CHEST,0,0,1.8,HEAD,-.3,0,-1.6,q.neck,q.neck,skin)
    local ar=q.arms*(o.arm or 1)
    for i=0,1 do
      bond(s,ARM+i,0,0,0,FORE+i,0,0,0,ar*1.1,ar,sleeve)
      bond(s,FORE+i,0,0,0,HAND+i,0,0,0,ar,ar*.8,fore)
      s.node=HAND+i
      if not (o.hook and i==0) then ball(s,.2,0,0,ar*.98,t.glove or o.glove or skin) end
    end
  end

  -- Movement ---------------------------------------------------------------------------
  -- The plan of a person plays one movement with the full weight. It holds the sums of the tracks, and pass moves the weapon to the
  -- left hand of an archer.
  local person=South.person
  local record={n=(#person+11)*2}
  for i,q in ipairs(person) do record[i*2-1],record[i*2]=q,0 end
  for i=0,9 do record[(#person+i)*2+1],record[(#person+i)*2+2]=i,0 end
  local PASS=#record+2
  record[PASS-1],record[PASS]='pass',0
  local whole={record,own=false,curve=function() return 1 end}
  local C,D,E=South.sums(),South.sums(),South.sums()
  local GROUND=B.GROUND
  K.GROUND=GROUND
  -- The streak behind a blade. p.past holds the weights of the blow for the last moments. Each of them gives a pose, and the
  -- pose gives the place of the blade. The streak starts at the blade of this picture.
  local w0,h0,f0
  local above=B.above
  local function trail(s,p)
    local m,tip=s.m,s.m.tip
    if not (p.trail>0) or p.fall>0 then for j=0,16,2 do Z[TRAIL+j]=0 end return end
    w0,h0,f0=p.wind,p.hit,p.follow
    local T=m.sh-m.hip
    local dx,dy,dz,ex,ey,ez=0,0,0,0,0,0
    for j=0,8 do
      p.wind,p.hit,p.follow=p.past[j*3],p.past[j*3+1],p.past[j*3+2]
      sum(E,s,p,0)
      local lean,side=E[W.lean],E[W.side]
      local fx,hip=E[W.fore],m.hip+E[W.hip]
      joint(PAST,0,fx+T*sin(lean),E[W.left]-T*sin(side),hip+T*cos(lean),E[W.turn],lean,side)
      local h=m.lefty and 'l' or 'r'
      local a,q=E[W[h..'a']]+lean,E[W[h..'q']]
      local b,e=E[W.tb]+lean,E[W.te]
      local x,y,z=q*cos(a),E[W[h..'y']],q*sin(a)-.6
      local u,v,w=cos(e)*cos(b),sin(e),cos(e)*sin(b)
      local n=TRAIL+2*j
      spot(n,PAST,x+u*tip,y+v*tip,z+w*tip) spot(n+1,PAST,x+u*tip*.45,y+v*tip*.45,z+w*tip*.45)
      local q,g=N+n*12,N+TOOL*12
      if j==0 then
        dx,dy,dz=g[3]+g[0]*tip-q[3],g[7]+g[4]*tip-q[7],g[11]+g[8]*tip-q[11]
        ex,ey,ez=g[3]+g[0]*tip*.45-q[15],g[7]+g[4]*tip*.45-q[19],g[11]+g[8]*tip*.45-q[23]
      end
      local k=1-j/8
      q[3],q[7],q[11]=q[3]+dx*k,q[7]+dy*k,q[11]+dz*k
      q[15],q[19],q[23]=q[15]+ex*k,q[19]+ey*k,q[23]+ez*k
      above(n,.4) above(n+1,.4)
    end
    p.wind,p.hit,p.follow=w0,h0,f0
  end
  -- Record the streak of a look whose blade reaches tip units beyond the hand. few saves shapes.
  function K.streak(s,tip,c,few)
    s.m.tip,s.swing=tip,true
    -- The first parts of the streak are short, because the eye sees them best.
    local from=0
    for _,j in ipairs(few and {1,3,5,8} or {1,2,4,6,8}) do
      local a,b,u,v=TRAIL+from*2,TRAIL+j*2,1-from/8,1-j/8
      from=j
      streak(s,{0,0,0,a,12*u},{0,0,0,b,12*v},{0,0,0,b+1,4*v},c)
      streak(s,{0,0,0,a,12*u},{0,0,0,b+1,4*v},{0,0,0,a+1,4*u},c)
    end
  end
  -- Measure the weapon of a look: its length before the hand and behind it, and how far it goes down and up on the short axis.
  local function reach(s)
    local a,b,c,d=0,0,0,0
    local function point(n,x,z,r) if n==TOOL then a,b,c,d=max(a,x),max(b,-x),min(c,z-r),max(d,z+r) end end
    for _,q in ipairs(s.limbs) do point(q[9],q[1],q[3],q[4]) point(q[10],q[5],q[7],q[8]) end
    for _,q in ipairs(s.eggs) do point(q[7],q[1],q[3],q[6]) end
    for _,q in ipairs(s.faces) do point(q[11],q[1],q[3],0) point(q[12],q[4],q[6],0) point(q[13],q[7],q[9],0) end
    return a,b,c,d
  end
  local height=B.height
  -- Keep a long thing above the ground. It lies on the axis 0, 1 or 2 of the node n, from front before the node to rear behind it.
  -- fat is how far its shapes go down beside the axis. An upright shaft slides up through the hand, at most the way slide.
  -- Each other one turns around the hand until its low end lies on the ground. lay from 0 to 1 lets it drop flat on the ground.
  function K.clear(n,axis,front,rear,fat,slide,lay)
    local q,g=N+n*12,N+GROUND*12
    local kg=1/sqrt(g[2]*g[2]+g[6]*g[6]+g[10]*g[10])
    local kn=1/sqrt(q[axis]*q[axis]+q[axis+4]*q[axis+4]+q[axis+8]*q[axis+8])
    local ux,uy,uz=g[2]*kg,g[6]*kg,g[10]*kg
    local dx,dy,dz=q[axis]*kn,q[axis+4]*kn,q[axis+8]*kn
    local up=dx*ux+dy*uy+dz*uz
    local h=height(n,0,0,0)
    if lay==0 and h-fat>=max(-up*front,up*rear) then return end
    local steep=ease((abs(up)-.45)/.3)*slide*(1-lay)
    if steep>0 then
      local way=min(steep,(max(-up*front,up*rear)+fat-h)/abs(up))
      if way>0 then
        h=h+way*abs(up)
        local k=(up>0 and way or -way)/kg
        q[3],q[7],q[11]=q[3]+dx*k,q[7]+dy*k,q[11]+dz*k
      end
    end
    -- A hand that is very low lifts the weapon.
    local high=max(fat,h+(fat+.2-h)*lay)
    if high~=h then local k=(high-h)/kg h=high q[3],q[7],q[11]=q[3]+ux*k,q[7]+uy*k,q[11]+uz*k end
    local to=max(-(h-fat)/front,min((h-fat)/max(.1,rear),up*(1-lay)))
    if to==up then return end
    -- Turn all axes around the level line that is square to the weapon.
    local x,y,z=dx-ux*up,dy-uy*up,dz-uz*up
    local l=sqrt(x*x+y*y+z*z)
    if l<.01 then x,y,z,l=g[0],g[4],g[8],1/kg end
    x,y,z=x/l,y/l,z/l
    local ax,ay,az=y*uz-z*uy,z*ux-x*uz,x*uy-y*ux
    local turn=math.asin(max(-1,min(1,to)))-math.asin(max(-1,min(1,up)))
    local c,w=cos(turn),sin(turn)
    for i=0,2 do
      local a,b,d=q[i],q[i+4],q[i+8]
      local t=(ax*a+ay*b+az*d)*(1-c)
      q[i],q[i+4],q[i+8]=a*c+(ay*d-az*b)*w+ax*t,b*c+(az*a-ax*d)*w+ay*t,d*c+(ax*b-ay*a)*w+az*t
    end
  end
  -- Make a plan. q holds
  --   acts held joins shared   as in each other plan. idle is a function that returns the small movements of a look.
  --   measure draw             set the measures and record the body, the face and the things of a look
  --   base moves               return the pose that all others start from, and the tracks
  --   place                    moves the things that a person does not have
  --   alias                    the names of the tracks for movements whose names the tracks use for something else
  --   whirl flip               return the angle of a full turn around the axis of the body, or forward over the head
  --   gait                     the length of a step against the one of a person, the speeds of the first and the full run, and the most steps
  --   beats                    the poses that follow one clock for all figures, so dancers and singers keep the same time
  --   face                     how far a body that shows its side turns to the player
  function K.plan(q)
    local face=q.face or .28
    local plan={acts=q.acts,held=q.held or .3,joins=q.joins,shared=q.shared}
    function plan.build(s,o)
      local m=s.m
      m.plain={k=o.k,weapon=o.weapon,shape=o.shape,mount=o.mount}
      human.build({m=m,n=0,node=0,limbs={},eggs={},faces={},dots={},trails={},waves={},cloths={}},m.plain)
      for _,k in ipairs{'idle','guard','mouth','jaw','suit','thrust','heavy','both','coat','robe'} do m[k]=nil end
      -- The empty options, for the plan of a person. It then moves the body and nothing else.
      m.plain={k=o.k,mount=o.mount,steer=o.steer}
      m.armed,m.lefty,m.ranged=o.weapon~=nil,o.weapon=='bow',false
      q.measure(m,o)
      local t=Clothes.suit(o)
      -- The clothes stand in front of the body, and a face of the people stands above both.
      q.draw(s,o,m,t)
      m.front,m.rear,m.deep,m.high=reach(s)
      -- The hand can let a shaft slide, and it holds a hilt.
      m.slide=m.rear>7 and m.rear-2 or 0
      m.stride={27*m.leg*(q.gait[1] or 1),60*m.leg*(q.gait[1] or 1),q.gait[2],q.gait[3],q.gait[4]}
      m.moves={own=whole}
      m.falls,m.fine=q.falls or .8,nil
      local moves=q.moves(o,m)
      m.anger=moves.alert~=nil
      m.tracks=South.prepare(m,q.base(o,m),moves)
      m.idle=q.idle(o,m)
      -- A pose that stays moves with the slow clock. It gets this many pictures in one unit of the clock.
      s.quick,s.beats={},q.beats
      for _,name in ipairs(q.acts) do local f=moves[name] if f and (f.stay or f.again) then s.quick[name]=f.quick or 40 end end
    end
    function plan.move(s,p)
      local m,o=s.m,s.o
      local ride,fall=p.ride,p.fall
      -- The dead do not breathe.
      local clock,weight=p.time,p.k
      if fall>0 then p.time=0 end
      p.k=p.act and weight or 0
      -- A dead rider slides from the saddle, and the plan of a person shows it.
      if ride then p.fall=0 end
      local name=p.act
      local track=q.alias and name and q.alias[name] or name
      p.act=track
      sum(D,s,p,.07) sum(C,s,p,0)
      p.fall,p.act=fall,name
      -- Somebody who shows the side turns a little toward the camera. A rider turns only the head.
      local r=N[0]*N[0]+N[1]*N[1]
      local a=r>0 and Rig.k>0 and -N[0]/sqrt(r) or 0
      spot(GROUND,0,0,0,0)
      if not ride then
        local yaw,pitch=C[W.spin],C[W.pitch]
        if q.whirl then local u,g=q.whirl(s,p) yaw=yaw+(u<pi and u*g or TAU-(TAU-u)*g) end
        if q.flip then
          local u,g,high=q.flip(s,p)
          if g>0 then
            u=u<pi and u*g or TAU-(TAU-u)*g
            joint(0,0,C[W.px],C[W.py],C[W.pz]+high,yaw+face*a*a*a,u,0) spot(0,0,0,0,-high)
            yaw,pitch=nil,0
          end
        end
        if yaw then joint(0,0,C[W.px],C[W.py],C[W.pz],yaw+face*a*a*a,pitch,C[W.roll]) end
      end
      local n=#person
      for i=1,n do record[i*2]=C[i] end
      local f=W.f0
      for i=0,9 do record[(n+i)*2+2]=C[f+i] end
      -- The plan of a person makes the hips of a walker lower than the pose says. Here they stay as the pose says.
      local step=q.gait[1] or 1
      local gait=(fall>0 or ride) and 0 or p.pace*step
      record[2]=C[1]/max(.2,1-.6*gait)
      record[PASS]=m.lefty and 1 or 0
      local stand,act,u,wind,hit,follow,pace,run,past=p.stand,p.act,p.u,p.wind,p.hit,p.follow,p.pace,p.run,p.trail
      p.act,p.u,p.k,p.wind,p.hit,p.follow,p.trail,p.stand='own',0,1,0,0,0,0,1
      if ride then if fall>0 then p.act=nil end
      else p.fall=0 if fall>0 then p.pace=0 else p.pace=pace*step end end
      local loose,held=m.loose,m.held
      s.o,m.loose,m.held=m.plain,nil,nil
      human.move(s,p)
      s.o,m.loose,m.held=o,loose,held
      p.act,p.u,p.wind,p.hit,p.follow,p.trail,p.stand,p.fall,p.pace,p.run=act,u,wind,hit,follow,past,stand,fall,pace,run
      p.k=act and weight or 0
      Z[141]=0
      if m.up~=0 or m.ahead~=0 then B.shift(HEAD,CHEST,m.ahead,0,m.up) end
      if m.lefty then Z[NOCK]=0 end
      q.place(s,p,C,D)
      -- No weapon goes into the ground. An axe or a hook also has a head at one side of its shaft.
      if m.front>2 and not ride and Z[TOOL]>0 then
        local _,_,v=B.along(TOOL,2,GROUND)
        K.clear(TOOL,0,m.front,m.rear,max(.5,-m.deep*v,-m.high*v),m.slide,ease((fall-.35)/.4))
      end
      if held then Arms.move(s,p) end
      if m.tip then p.act=track trail(s,p) p.act=name end
      if q.last then q.last(s,p,C,D) end
      if loose then Clothes.move(s,p) end
      -- A braid or a band of somebody who falls comes to lie on the ground.
      if fall>.3 and m.tails then for i=1,#m.tails do local t=m.tails[i] for n=t.n,t.n+t.links do above(n,1.4) end end end
      p.time,p.k=clock,weight
    end
    if jit then jit.off(plan.move) jit.off(q.place) if q.last then jit.off(q.last) end end
    return plan
  end
  if jit then jit.off(trail) end
  -- A dance, a song and a drum follow the time of the game and not the clock of each figure.
  local Motion=require 'motion'
  local update=Motion.update
  function Motion.update(e,look,now,detail)
    local beats,a=look.beats,e.figure
    if beats and e.hold and beats[e.hold] and a and not e.body then a.time=now*Motion.clocks[look.model]%4 end
    return update(e,look,now,detail)
  end

  -- Bows ---------------------------------------------------------------------------------
  -- The two limbs of a bow bend with the string, so each one has a node in its middle and a node at its tip: LIMB and TIP.
  -- q holds mid and tip, the places of these nodes as x and z, and the radius r of a limb.
  local LIMB,TIP,WIRE=22,24,21
  function K.bow(s,o,q,ends)
    local c,m=o.metal or 0xb8874a,s.m
    m.bow=q
    for i=0,1 do
      local d=1-2*i
      bond(s,TOOL,1.6,0,d*2.8,LIMB+i,0,0,0,q.r,q.r*.95,c) bond(s,LIMB+i,0,0,0,TIP+i,0,0,0,q.r*.95,q.r*.55,c)
      s.node=TIP+i ends(d)
      bond(s,TIP+i,-.3,0,0,WIRE,0,0,0,.28,.28,0xfffbe8)
    end
    -- The arrow has white feathers and a head in the form of a leaf.
    bond(s,NOCK,.6,0,0,ARROW,0,0,0,.42,.42,0xf4e4c0) bond(s,NOCK,.4,0,0,NOCK,3.2,0,0,1,.5,q.feather or 0xffffff)
    s.node=ARROW limb(s,-.2,0,0,1.2,0,0,.45,1.05,0xdfeaf4) limb(s,1.2,0,0,4.6,0,0,1.05,.1,0xdfeaf4)
  end
  -- Place the bow in the left hand. The word pull draws the string to the right hand, and rock shows the arrow.
  function K.draw(s,p,C)
    local q=s.m.bow
    local pull,shown=C[W.pull],C[W.rock]
    -- With a string that is drawn, the bow looks along the line of the two hands.
    local lx,ly,lz=B.where(HAND,CHEST)
    local rx,ry,rz=B.where(HAND+1,CHEST)
    local lean=C[W.lean]
    local b,e=C[W.tb]+lean,C[W.te]
    local dx,dy,dz=cos(e)*cos(b),sin(e),cos(e)*sin(b)
    local k=min(1,pull*1.6)
    if k>0 then
      local x,y,z=lx-rx,ly-ry,lz-rz
      local l=1/max(.1,sqrt(x*x+y*y+z*z))
      dx,dy,dz=dx+(x*l-dx)*k,dy+(y*l-dy)*k,dz+(z*l-dz)*k
    end
    aim(TOOL,CHEST,lx,ly,lz,dx,dy,dz)
    if C[W.to]~=0 then joint(TOOL,TOOL,0,0,0,0,0,C[W.to]) end
    local lay=ease((p.fall-.35)/.4)
    K.clear(TOOL,2,q.tip[2]+3,q.tip[2]+3,.6+2*lay,0,lay)
    -- After the shot, the limbs and the string swing for a moment.
    local ring=p.hit>.5 and p.wind==0 and .25 or p.follow>0 and .18*sin(p.follow*22)*p.follow or 0
    local x0=q.tip[1]
    for i=0,1 do
      local g=1-2*i
      spot(LIMB+i,TOOL,q.mid[1]-1.1*k+ring,0,g*(q.mid[2]-.5*k)) spot(TIP+i,TOOL,x0-3.4*k+ring*2.4,0,g*(q.tip[2]-2.1*k))
    end
    if k>.02 then
      local x,y,z=B.where(HAND+1,TOOL)
      spot(WIRE,TOOL,x0+(x-x0)*k,y*k,z*k)
    else spot(WIRE,TOOL,x0-ring*3,0,0) end
    -- The arrow lies between the string and the hand of the bow. Before the draw the right hand brings it.
    local a=shown>.5 and p.act~='cast' and 1 or 0
    Z[NOCK],Z[ARROW]=a,a
    if a>0 then
      if k>.02 then spot(NOCK,TOOL,B.where(WIRE,TOOL)) spot(ARROW,TOOL,5.4,0,0)
      else spot(NOCK,HAND+1,.2,0,0) spot(ARROW,NOCK,9,0,2) end
    end
  end

  -- Tools for the things in the hands ---------------------------------------------------
  -- Return the weight of a movement in this pose. A pose that stays has the full weight between its way in and its way out.
  function K.on(p,name) return p.act==name and p.k or 0 end
  -- Hang a strand of links from a point of a node: a chain, a rope or a cloth. ux,uy lead it away, and each link follows more.
  function K.hang(n,links,parent,x,y,z,len,ux,uy)
    spot(n,parent,x,y,z)
    local a,b,c=B.where(n,GROUND)
    local l=len/links
    for i=1,links do
      local g=i/links
      local u,v=ux*g,uy*g
      local d=l/sqrt(1+u*u+v*v)
      a,b,c=a+u*d,b+v*d,max(.6,c-d)
      spot(n+i,GROUND,a,b,c)
    end
  end
  -- Give a row of capsules one number, so no ink divides them. first is the count of the capsules before the row.
  function K.join(s,first) local l=s.limbs local id=l[first+1] and l[first+1].id for i=first+2,#l do l[i].id=id end end
  return K
end
