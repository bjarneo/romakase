-- What the figures of the north share. Each of them has a body of its own on the skeleton of a person.
-- M.human.move places this skeleton, so the figures walk, strike and fall with the movements of people. Then their own code changes the pose.
-- A movement of their own is a list of key poses, as in models.lua. The fields of a key pose stand there above the movements of people.
return function(M,kit)
  local K={}
  local Rig=kit.Rig
  local N,Z=Rig.N,Rig.Z
  local spot,joint=Rig.spot,Rig.joint
  local sin,cos,pi,max,min,abs,sqrt,atan2,asin=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.atan2,math.asin
  local floor=math.floor
  -- The nodes of a person. Nodes for a pair hold the left side first.
  K.HIP,K.GUT,K.CHEST,K.HEAD,K.THIGH,K.SHIN,K.FOOT,K.ARM,K.FORE,K.HAND,K.TOOL=1,2,3,4,6,8,10,12,14,16,18
  -- The open mouth of people. These figures have mouths of their own.
  local MOUTH=141
  -- This node keeps the axes of the ground: x forward, y to the left, z up. Its middle lies between the feet.
  local WORLD=191
  -- The first of the 18 nodes of the streak behind a weapon, as in models.lua.
  local TRAIL=110
  K.WORLD=WORLD
  local HIP,CHEST,HEAD,THIGH,SHIN,FOOT,HAND=K.HIP,K.CHEST,K.HEAD,K.THIGH,K.SHIN,K.FOOT,K.HAND

  -- Curves ---------------------------------------------------------------------
  local function ease(u) return u<=0 and 0 or u>=1 and 1 or u*u*(3-2*u) end
  -- Rise from a to b and fall from c to d.
  local function hump(u,a,b,c,d) return ease((u-a)/(b-a))*(1-ease((u-c)/(d-c))) end
  -- The three parts of a blow. Without a moment from the rules, the movement sets its own. With such a moment, p.at is below 1,
  -- and the three parts are 0 before the rise and after the end of the blow.
  local function stroke(u,p,f)
    local w,h,g=p.wind,p.hit,p.follow
    if p.free or w+h+g==0 and p.at==1 then w=hump(u,0,.35,.5,.6) h=u<.6 and ease((u-.5)/.1) or 1-ease((u-.63)/.1) g=hump(u,.63,.73,.73,1) end
    -- A raised weapon never stands still. It goes on a little until the blow, and a heavy one trembles.
    local top=w*ease((u/(p.free and .5 or max(.1,p.at))-.42)/.5)
    return w+.09*top,h,g,f.fast and sin(u*f.fast)*g*g+.3*top*sin(u*f.fast*2.3) or 0
  end
  K.ease,K.hump,K.stroke=ease,hump,stroke
  -- Swing from 1 to 0 with n half waves. A loose part moves like this after a blow or a step.
  function K.ring(u,n) return u<=0 and 0 or u>=1 and 0 or sin(u*n*pi)*(1-u)*(1-u) end

  -- Measures ---------------------------------------------------------------------
  -- Record a person without the shapes, and set the measures of this body. hip and sh are the heights of the hips and the shoulders,
  -- shin and arm are the lengths of a shin and an upper arm, and w is half of the width in parts of 5.3.
  function K.person(s,o,q)
    local m=s.m
    local scrap={m=m,n=0,node=0,limbs={},eggs={},faces={},dots={},trails={}}
    -- The plan of people reads only these options, so a new option there does not change the figures here.
    m.plain={tusk=o.tusk,lean=o.lean,k=o.k}
    M.human.build(scrap,m.plain)
    s.spare=scrap.spare
    m.hip,m.sh,m.shin,m.w,m.arm=q.hip,q.sh,q.shin,q.w,q.arm
    m.thigh=q.hip-1.8-q.shin+.05
    m.leg=(m.thigh+q.shin)/13.6
    m.idle=q.idle or false
    m.jaw,m.mouth,m.moves=nil,nil,{}
    m.r,m.l=q.r,q.l
    m.guard,m.both,m.heavy,m.thrust=false,q.both,q.both,false
    m.armed,m.long=q.long~=nil,q.long or 15
    return m
  end
  -- Write a key pose as a short list of changes, as models.lua does for people.
  local plain={'yaw','lean','turn','side','nod','gaze','cock','jaw','wing','pass','stone','flask','bare','slip'}
  function K.pose(m,t)
    local k,arm,wide=m.leg,2*m.arm,5.3*m.w
    local c={n=0}
    local function put(name,v) if v and v~=0 then c[c.n+1],c[c.n+2]=name,v c.n=c.n+2 end end
    for _,q in ipairs(plain) do put(q,t[q]) end
    for _,q in ipairs{'hip','fore','left'} do put(q,(t[q] or 0)*k) end
    for q,h in pairs{r=t.r or false,l=t.l or false} do
      if h then put(q..'w',h.w or 1) put(q..'a',h[1]) put(q..'q',h[2]*arm) put(q..'y',h[3]*wide) put(q..'u',h[4]) end
    end
    local h=t.tool
    if h then put('tw',h.w or 1) put('tb',h[1]) put('te',h[2]) put('to',h[3]) end
    if t.grip then put('gw',1) put('far',t.grip) end
    for i,f in ipairs{t.fl or false,t.fr or false} do
      if f then
        local x,y=(f[1] or 0)*k,(f[2] or 0)*k
        i=i*5-5
        put(i,x) put(i+1,y) put(i+2,(f[4] or 0)*k) put(i+3,f[3]) put(i+4,x*x+y*y)
      end
    end
    return c
  end
  -- Add a movement. f holds the curve and up to four key poses. The weapon cuts the air in three of them.
  local cuts={blow=true,heavy=true,sweep=true}
  function K.move(m,name,f)
    for i=1,4 do if f[i] then f[i]=K.pose(m,f[i]) end end
    f.blade=cuts[name]
    m.moves[name]=f
  end
  -- A strong creature leaves a faint streak behind its weapon. The engine writes the last places of the blow to p.past, and
  -- M.human.move sets them on two rows of 9 nodes. tip is the length of the weapon before the hand.
  function K.streak(s,tip)
    s.m.plain.tip,s.swing=tip,true
    for j=0,6,2 do
      local a,b,u,v=TRAIL+j*2,TRAIL+j*2+4,1-j/8,1-(j+2)/8
      Rig.streak(s,{0,0,0,a,12*u},{0,0,0,b,12*v},{0,0,0,b+1,4*v},0xffefcd)
      Rig.streak(s,{0,0,0,a,12*u},{0,0,0,b+1,4*v},{0,0,0,a+1,4*u},0xffefcd)
    end
  end

  -- Places ---------------------------------------------------------------------
  local size,back=1,1              -- The size of the view, and 1 divided by its square.
  local gx,gy,gz=0,0,1             -- The way up in the picture, for one pixel of the model.
  -- Call this first in each pose, before a figure turns its root.
  function K.begin()
    -- M.mouth of models.lua asks for a place without a picture. The size of the view is 0 then, and the axes have the length 1.
    size=Rig.k>0 and Rig.k or 1
    spot(WORLD,0,0,0,0)
    back=1/(size*size)
    gx,gy,gz=N[2],N[6],N[10]
  end
  -- Return the place of a point of a node on the axes of the ground.
  local function where(n,x,y,z)
    local m,w=N+n*12,N+WORLD*12
    local a,b,c=m[0]*x+m[1]*y+m[2]*z+m[3]-w[3],m[4]*x+m[5]*y+m[6]*z+m[7]-w[7],m[8]*x+m[9]*y+m[10]*z+m[11]-w[11]
    return (a*w[0]+b*w[4]+c*w[8])*back,(a*w[1]+b*w[5]+c*w[9])*back,(a*w[2]+b*w[6]+c*w[10])*back
  end
  K.where=where
  -- Return the way up on the axes of a node.
  function K.up(n)
    local m=N+n*12
    return (m[0]*gx+m[4]*gy+m[8]*gz)*back,(m[1]*gx+m[5]*gy+m[9]*gz)*back,(m[2]*gx+m[6]*gy+m[10]*gz)*back
  end
  -- Place a node on a parent with the axes of the picture: x to the right, y down and z to the player. near brings it closer.
  -- A star on it always shows its full form.
  function K.flat(n,parent,x,y,z,near)
    spot(n,parent,x,y,z)
    local m=N+n*12
    m[0],m[1],m[2],m[4],m[5],m[6],m[8],m[9],m[10],m[11]=size,0,0,0,size,0,0,0,size,m[11]+near*size
  end
  -- Return 1 for a node that points to the player, and -1 for one that points away.
  function K.toward(n) return N[n*12+8]/size end
  -- Place a node on a parent with the axes of another node.
  function K.like(n,parent,x,y,z,other)
    spot(n,parent,x,y,z)
    local m,q=N+n*12,N+other*12
    m[0],m[1],m[2],m[4],m[5],m[6],m[8],m[9],m[10]=q[0],q[1],q[2],q[4],q[5],q[6],q[8],q[9],q[10]
  end

  -- Turn a thing in the hand i up until its low points rest on the ground. M.human.move lifts only the middle line of a weapon, and
  -- the blade of an axe or the roots of a tree are wide. tips is a list of 4 numbers for each point: its place x,y,z on the
  -- axes of the thing, and the radius there. A left hand that holds the shaft follows it, and the streak of a blow does too.
  -- butt is the length of the shaft behind the hand. When this end is too low, the shaft slides up through the hand.
  function K.ground(m,n,i,tips,butt)
    local q,w=N+n*12,N+WORLD*12
    local px,py,pz=where(HAND+i,0,0,0)
    local gx,gy,gz=0,0,0
    local held=false
    local streak=i==1 and m.plain.tip and Z[TRAIL]>0
    local tx,ty,tz
    if streak then tx,ty,tz=where(n,m.plain.tip,0,0) end
    for pass=1,3 do
      -- The direction of the thing on the ground.
      local ex,ey=(q[0]*w[0]+q[4]*w[4]+q[8]*w[8])*back,(q[0]*w[1]+q[4]*w[5]+q[8]*w[9])*back
      local l=sqrt(ex*ex+ey*ey)
      if l<.02 then ex,ey,l=1,0,1 end
      ex,ey=ex/l,ey/l
      local turn=0
      for k=1,#tips,4 do
        local a,b,c=where(n,tips[k],tips[k+1],tips[k+2])
        local r=tips[k+3]
        if c<r then
          local far=(a-px)*ex+(b-py)*ey
          local rho=sqrt(far*far+(c-pz)*(c-pz))
          -- A point behind the hand goes up when the thing turns the other way, so only the points before the hand count.
          if far>0 and rho>1 then turn=max(turn,asin(max(-1,min(1,(r-pz)/rho)))-atan2(c-pz,far)) end
        end
      end
      if turn<.002 then break end
      if pass==1 and i==1 and m.long then
        -- The place of the left hand on the axes of the thing.
        local a,b,c=N[HAND*12+3]-q[3],N[HAND*12+7]-q[7],N[HAND*12+11]-q[11]
        gx,gy,gz=(a*q[0]+b*q[4]+c*q[8])*back,(a*q[1]+b*q[5]+c*q[9])*back,(a*q[2]+b*q[6]+c*q[10])*back
        held=gy*gy+gz*gz<6 and gx>-m.long and gx<m.long
      end
      local cs,sn=cos(turn),sin(turn)
      -- Turn the three axes and the middle of the thing around the hand.
      for k=0,3 do
        local a,b,c=q[k],q[k+4],q[k+8]
        if k==3 then a,b,c=a-w[3],b-w[7],c-w[11] end
        local x,y,z=(a*w[0]+b*w[4]+c*w[8])*back,(a*w[1]+b*w[5]+c*w[9])*back,(a*w[2]+b*w[6]+c*w[10])*back
        if k==3 then x,y,z=x-px,y-py,z-pz end
        local along,side=x*ex+y*ey,y*ex-x*ey
        along,z=along*cs-z*sn,along*sn+z*cs
        x,y=along*ex-side*ey,along*ey+side*ex
        if k==3 then x,y,z=x+px,y+py,z+pz end
        a,b,c=w[0]*x+w[1]*y+w[2]*z,w[4]*x+w[5]*y+w[6]*z,w[8]*x+w[9]*y+w[10]*z
        if k==3 then a,b,c=a+w[3],b+w[7],c+w[11] end
        q[k],q[k+4],q[k+8]=a,b,c
      end
    end
    if held then local x,y,z=where(n,gx,gy,gz) K.arm(m,0,x,y,z) end
    if butt then
      local _,_,c=where(n,-butt,0,0)
      local up=(q[0]*w[2]+q[4]*w[6]+q[8]*w[10])*back
      if c<1 and up>.2 then local d=min(4,(1-c)/up) q[3],q[7],q[11]=q[3]+q[0]*d,q[7]+q[4]*d,q[11]+q[8]*d end
    end
    if streak then
      local x,y,z=where(n,m.plain.tip,0,0)
      tx,ty,tz=x-tx,y-ty,z-tz
      for j=0,17 do
        local k=1-floor(j/2)/8
        x,y,z=where(TRAIL+j,0,0,0)
        spot(TRAIL+j,WORLD,x+tx*k,y+ty*k,max(1,z+tz*k))
      end
    end
  end

  -- Move a weapon from the hand to a place on the ground axes, where it lies flat with the direction yaw. f runs from 0 in the
  -- hand to 1 on the ground. The weapon turns on the way, so its long end does not jump. A pitch below 0 lifts the far end.
  function K.lay(n,x,y,z,yaw,f,pitch)
    if f<=0 then return end
    local m=N+n*12
    local a,b,c=where(n,0,0,0)
    local x1,x2,x3,y1,y2,y3=m[0],m[4],m[8],m[1],m[5],m[9]
    joint(n,WORLD,a+(x-a)*f,b+(y-b)*f,c+(z-c)*f,yaw,pitch or .05,0)
    x1,x2,x3=x1+(m[0]-x1)*f,x2+(m[4]-x2)*f,x3+(m[8]-x3)*f
    y1,y2,y3=y1+(m[1]-y1)*f,y2+(m[5]-y2)*f,y3+(m[9]-y3)*f
    -- The mix of two sets of axes is not square. The long axis keeps its direction, and the other two follow it.
    local l=1/sqrt(max(1e-9,x1*x1+x2*x2+x3*x3))
    x1,x2,x3=x1*l,x2*l,x3*l
    l=x1*y1+x2*y2+x3*y3
    y1,y2,y3=y1-l*x1,y2-l*x2,y3-l*x3
    l=1/sqrt(max(1e-9,y1*y1+y2*y2+y3*y3))
    y1,y2,y3=y1*l,y2*l,y3*l
    m[0],m[4],m[8],m[1],m[5],m[9]=x1*size,x2*size,x3*size,y1*size,y2*size,y3*size
    m[2],m[6],m[10]=(x3*y2-x2*y3)*size,(x1*y3-x3*y1)*size,(x2*y1-x1*y2)*size
  end

  -- Loose parts ------------------------------------------------------------------
  -- Hair, beards and cloth hang down from their place on the body. They lie on up to 6 balls, such as the chest and the belly.
  local bx,by,bz,br,balls={0,0,0,0,0,0},{0,0,0,0,0,0},{0,0,0,0,0,0},{0,0,0,0,0,0},0
  function K.clear() balls=0 end
  function K.ball(n,x,y,z,r)
    balls=balls+1
    bx[balls],by[balls],bz[balls]=where(n,x,y,z)
    br[balls]=r
  end
  -- Push a place out of the balls and above the ground.
  local function out(x,y,z,r)
    for i=1,balls do
      local a,b,c=x-bx[i],y-by[i],z-bz[i]
      local d,q=a*a+b*b+c*c,br[i]+r
      if d<q*q then d=q/sqrt(max(.01,d)) x,y,z=bx[i]+a*d,by[i]+b*d,bz[i]+c*d end
    end
    return x,y,z<r and r or z
  end
  K.out=out
  -- Hang a strand on the place x,y,z of the ground axes. Its parts are the nodes from n on, and each part has the length len.
  -- u and v push it forward and to the left, and each part follows more of this push than the part above it.
  function K.strand(n,parts,x,y,z,len,u,v,r)
    for i=1,parts do
      local a,b=u*(.4+.6*i/parts),v*(.4+.6*i/parts)
      local d=len/sqrt(1+a*a+b*b)
      x,y,z=out(x+a*d,y+b*d,z-d,r)
      spot(n+i-1,WORLD,x,y,z)
    end
    return x,y,z
  end

  -- Legs -----------------------------------------------------------------------
  local bend=kit.bend
  -- Place a leg from its hip to an ankle on the axes of the ground. The knee points forward.
  function K.leg(m,i,x,y,z,pitch,yaw)
    local d=1-2*i
    local hx,hy,hz=where(THIGH+i,0,0,0)
    local kx,kz
    kx,kz,x,z=bend(hx,hz,x,z,m.thigh,m.shin,1)
    spot(THIGH+i,WORLD,hx,hy,hz)
    joint(SHIN+i,WORLD,kx,hy+(y-hy)*.6+d*.15,kz,0,atan2(kx-x,kz-z),0)
    joint(FOOT+i,WORLD,x,y,z,d*.12+(yaw or 0),pitch,0)
  end

  -- Move a hand of a placed body to a place on the axes of the ground. up lifts the elbow.
  local reachOut=kit.reachOut
  function K.arm(m,i,x,y,z,up)
    local d=1-2*i
    local c,w=N+CHEST*12,N+WORLD*12
    local a,b,e=w[0]*x+w[1]*y+w[2]*z+w[3]-c[3],w[4]*x+w[5]*y+w[6]*z+w[7]-c[7],w[8]*x+w[9]*y+w[10]*z+w[11]-c[11]
    reachOut(i,d,d*5.3*m.w,(a*c[0]+b*c[4]+e*c[8])*back,(a*c[1]+b*c[5]+e*c[9])*back,(a*c[2]+b*c[6]+e*c[10])*back,m.arm,up or 0)
  end

  -- Movement ---------------------------------------------------------------------
  local human=M.human.move
  -- Place the skeleton of a person in the movement act at the progress u with the weight k. Without act, a blow of the rules
  -- shows the movement blow. The movements that a figure shows with code of its own are not in its list and move nothing here.
  -- A hard hit breaks off a normal blow. Then the blow leaves its last pose in the first half of the rise of k, and the movement
  -- comes in with the second half. p.b1 to p.b3 are the parts of the last blow, and p.cut tells that a movement broke it off.
  function K.human(s,p,act,u,k)
    local a,b,c,fall=p.act,p.u,p.k,p.fall
    local w1,w2,w3=p.wind,p.hit,p.follow
    if not act then p.b1,p.b2,p.b3,p.cut=w1,w2,w3,false
    elseif not p.cut and (p.b1 or 0)+(p.b2 or 0)+(p.b3 or 0)>0 then p.cut=true end
    if p.cut then
      if k<.5 then local g=1-2*k act,p.wind,p.hit,p.follow=nil,p.b1*g,p.b2*g,p.b3*g
      else
        p.b1,p.b2,p.b3=0,0,0
        if k==1 then p.cut=false else k=2*k-1 end
      end
    end
    local w=p.wind+p.hit+p.follow
    if not act and w>0 then act,u,k='blow',0,min(1,w*6) end
    local o=s.o
    p.act,p.u,p.k,p.fall=s.m.moves[act] and act,u,k,0
    s.o=s.m.plain
    human(s,p)
    s.o=o
    p.act,p.u,p.k,p.fall=a,b,c,fall
    p.wind,p.hit,p.follow=w1,w2,w3
    Z[MOUTH]=0
  end
  -- Return the movement, its progress, its weight and the part of the last fall for this picture. fall is the name of that fall.
  -- A body that dies in a movement or in a blow leaves its last pose in a quarter of a second. Then the fall comes in.
  -- The engine forgets the movement sooner, so the pose keeps the numbers of its last picture of life here.
  function K.now(s,p,fall)
    if p.fall==0 then
      p.a1,p.u1,p.k1,p.w1,p.h1,p.f1=p.act,p.u or 0,p.k or 0,p.wind,p.hit,p.follow
      return p.act,p.u1,p.k1,0
    end
    local from=0
    if p.a1 and p.k1>0 or (p.w1 or 0)+(p.h1 or 0)+(p.f1 or 0)>0 then
      from=.25/(s.falls or .6)
      if p.fall<from then
        local g=1-ease(p.fall/from)
        p.wind,p.hit,p.follow=p.w1*g,p.h1*g,p.f1*g
        return p.a1,p.u1,p.k1*g,0
      end
    end
    p.wind,p.hit,p.follow=0,0,0
    local v=(p.fall-from)/(1-from)
    return fall,v,from>0 and min(1,v*12) or 1,v
  end
  -- Nothing moves a body of stone back to its normal pose, so the weight k of petrify only grows. Call it after K.now.
  function K.harden(p,act,u,k)
    if act~='petrify' or p.fall>0 then p.hard=0 return k end
    k=max(k,p.hard or 0,u>.12 and u<1 and 1 or 0)
    p.hard,p.k1=k,k
    return k
  end
  -- A cloud is a group of up to 5 balls that touch each other. K.cloud places it on the ground axes. r is the radius of its first ball,
  -- and the group shrinks with it, so a cloud that fades stays in one piece. unit is the radius of the shape of a ball in build.
  local puffs={0,0,0,-.55,1.05,.25,-.5,-1.1,.1,.65,.5,-.7,.35,-.4,.85}
  -- The stretch of 0 puts both ends of a drop or of a flame on one point, so the renderer draws a ball.
  function K.cloud(n,count,x,y,z,r,unit)
    for i=0,count-1 do
      if r<.15 then Z[n+i]=0
      else
        spot(n+i,WORLD,x+puffs[i*3+1]*r,y+puffs[i*3+2]*r,z+puffs[i*3+3]*r) Rig.stretch(n+i,0,0,0)
        Z[n+i]=r*(1-.09*i)/unit
      end
    end
  end
  -- Snow and earth that a foot or a body throws up: a drop at a place on the ground whose point goes in the direction a and up.
  -- Its shape in build is a capsule from 0,0,0 with the radius 1 to 3,0,2 with a thin end.
  function K.splash(n,x,y,a,long,size)
    if size<.12 then Z[n]=0 return end
    joint(n,WORLD,x,y,.6*size,a,0,0)
    Rig.stretch(n,long,1,long)
    Z[n]=size
  end
  -- Give the capsules after the first one the number of this one, so no ink stands between them. Call it in build.
  function K.join(s,first) for i=first+2,#s.limbs do s.limbs[i].id=s.limbs[first+1].id end end
  -- Give a row of capsules another colour. first is the number of the first one, and s.limbs starts at 0.
  function K.paint(s,first,n,r,g,b)
    local l=s.limbs
    for i=first,first+n-1 do local q=l[i] q.r,q.g,q.b=r,g,b end
  end
  return K
end
