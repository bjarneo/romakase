-- Helpers of the body plans in this folder.
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
return function(kit)
  local Rig,TAU=kit.Rig,kit.TAU
  local N,Z,joint,aim=Rig.N,Rig.Z,Rig.joint,Rig.aim
  local H={}

  -- Curves -----------------------------------------------------------------------
  -- A soft step from 0 to 1 between a and b, and a step that goes back to 0 between c and d.
  local function ease(a,b,u) u=(u-a)/(b-a) u=u<0 and 0 or u>1 and 1 or u return u*u*(3-2*u) end
  H.ease=ease
  function H.bump(a,b,c,d,u) return ease(a,b,u)*(1-ease(c,d,u)) end
  function H.mix(a,b,k) return a+(b-a)*k end
  -- A shake that fades: n swings between a and b.
  function H.ring(a,b,n,u) u=(u-a)/(b-a) return u<=0 and 0 or u>=1 and 0 or sin(TAU*n*u)*(1-u)*(1-u) end
  -- The rise, the blow and the way back of a movement. Without a moment in the rules, the blow takes its time from the progress.
  function H.swing(p)
    local w,h,f=p.wind,p.hit,p.follow
    if w+h+f>0 or (p.at or 1)<1 then return w,h,f end
    local u=p.u or 0
    local a,b,c=ease(0,.25,u),ease(.42,.5,u),ease(.56,.66,u)
    return a*(1-b),b*(1-c),c*(1-ease(.68,1,u))
  end

  -- Each figure has a pose table of its own, so a plan can keep a value there from one picture to the next one.
  -- Return the rise, the blow and the way back of a normal blow. It can start while the last movement fades, so it comes in as
  -- that movement goes out. The way back of a movement with a blow can last longer than the movement. It is not a normal blow.
  function H.blow(p)
    local w,h,f,k=p.wind,p.hit,p.follow,p.act and p.k or 0
    if p.act and (p.at or 1)<1 and p.u>p.at then p.own=true elseif w+h+f<=0 or w>0 and f<=0 then p.own=nil end
    if p.own then f=0 end
    k=1-k
    return w*k,h*k,f*k
  end
  -- Return true while a pose that stays is on its way out. Its weight alone does not tell the way in from the way out.
  function H.leaves(p)
    local k=p.k
    if k~=p.last then p.out,p.last=k<(p.last or 0),k end
    return p.out
  end
  -- Return the pose that stays in which a creature died, and nil for a living one. It falls from there and does not stand up first.
  function H.fell(p)
    if p.fall>0 then
      -- When nobody saw the start of the fall, the last picture is too old.
      if p.alive and p.fall>.3 then p.fell=nil end
      p.alive=false
      return p.fell
    end
    p.alive,p.fell=true,p.act and p.u==1 and p.k>.5 and p.act or nil
  end

  -- The compiler gains nothing from long pose code, so that code runs without it. See the end of models.lua.
  function H.plain(f) if jit then jit.off(f) end return f end

  -- Colours ----------------------------------------------------------------------
  function H.tone(c,k)
    local function f(v) return min(255,floor(v*k+.5)) end
    return f(floor(c/65536))*65536+f(floor(c/256)%256)*256+f(c%256)
  end
  -- A number between 0 and 1 that is always the same for i and seed.
  function H.chance(i,seed) local v=sin(i*12.9898+seed*78.233)*43758.5453 return v-floor(v) end

  -- Water ------------------------------------------------------------------------
  -- Foam on a ring with the radius 1 around a node. Each mark {from,to,parts} is a bent stroke with thin ends.
  function H.foam(s,node,marks,r)
    local function wide(u) return r*(.15+.85*sin(pi*u)) end
    s.node=node
    for _,q in ipairs(marks) do
      local n=s.n
      for i=0,q[3]-1 do
        local u,v=i/q[3],(i+1)/q[3]
        local a,b=q[1]+(q[2]-q[1])*u,q[1]+(q[2]-q[1])*v
        -- One number for all parts, so no ink divides the stroke.
        s.n=n
        Rig.limb(s,cos(a),sin(a),0,cos(b),sin(b),0,wide(u),wide(v),0x86b8c2,true)
      end
    end
  end
  -- The width of a ring that grows while v goes from 0 to 1: it comes quickly and gets thin.
  function H.fade(v) return v<.12 and v/.12 or 1-.75*(v-.12)/.88 end
  -- The water hides what is below it. The nodes from a to b get thinner below the height line, and before the depth r they are gone.
  function H.dive(a,b,line,r)
    local x,y,z=N[2],N[6],N[10]
    local k,o=1/(x*x+y*y+z*z),x*N[3]+y*N[7]+z*N[11]
    for n=a,b do
      local i=n*12
      local h=(x*N[i+3]+y*N[i+7]+z*N[i+11]-o)*k-line
      -- A limb with less than a third of its width is only a thin line, so it is gone.
      if h<0 then Z[n]=1+h/r>.33 and Z[n]*(1+h/r) or 0 end
    end
  end

  -- Key poses ----------------------------------------------------------------------
  -- A pose is a list of numbers with names. normal holds each name with its value at rest.
  -- Return three functions: make a pose from its differences, go a part of the way to a pose, and go back to normal.
  function H.poses(normal)
    local names={}
    for n in pairs(normal) do names[#names+1]=n end
    table.sort(names)
    local count=#names
    local function pose(t,base)
      local q={}
      for n,v in pairs(base or normal) do q[n]=v end
      for n,v in pairs(t or {}) do assert(q[n],n) q[n]=v end
      return q
    end
    local function to(q,r,w)
      if w<=0 then return end
      for i=1,count do local n=names[i] local v=q[n] q[n]=v+(r[n]-v)*w end
    end
    return pose,to,function(q) for i=1,count do local n=names[i] q[n]=normal[n] end end
  end

  -- A body on two feet with key poses. home holds the places of the feet at rest: x, the way to the outside and the height,
  -- first for the left foot and then for the right one. A pose can hold such a list in its field feet.
  -- Return the current pose, the current places, and three functions: make a pose, go back to rest, and go a part of the way to a pose.
  function H.actor(normal,home)
    local pose,to,reset=H.poses(normal)
    local q,feet=pose(),{0,0,0,0,0,0}
    return q,feet,pose,function() reset(q) for i=1,6 do feet[i]=home[i] end end,
      -- The feet follow one after the other, and each foot leaves the ground on its way. With stand=0 they stay with the walk.
      function(r,w,stand)
        if w<=0 then return end
        to(q,r,w)
        local f=r.feet
        if not f then return end
        for i=0,1 do
          local g=ease(.35*i,.65+.35*i,w)*stand
          local n=i*3
          local far=abs(f[n+1]-feet[n+1])+abs(f[n+2]-feet[n+2])
          for j=n+1,n+3 do feet[j]=feet[j]+(f[j]-feet[j])*g end
          feet[n+3]=feet[n+3]+2.4*min(1,far/3)*sin(pi*g)
        end
      end
  end
  -- One foot of a walk. v goes over the ground from 0 to duty, and through the air until 1. far is the length of the cycle.
  -- Return the place ahead of the hips, the height, and the turn of the foot.
  local function step(v,far,duty,high)
    if v<duty then
      local g=v/duty
      return far*(duty*.5-v),0,-.3*(1-ease(0,.18,g))+.5*ease(.72,1,g)
    end
    local h=(v-duty)/(1-duty)
    -- The foot leaves the ground and meets it again at the speed of the ground.
    local a,b,g=far*duty*.5,far*(1-duty),h*h
    return a*(-1+6*g-4*g*h)-b*(h-3*g+2*g*h),high*sin(pi*h),.5*(1-ease(0,.5,h))-.3*ease(.5,1,h)
  end
  H.step=step
  -- Move both feet of a walk with the weight gait. tread is the way from the middle to a foot in a turn on the spot,
  -- and fx,fy is the normal place of a foot. Return the turns of the left and the right foot.
  function H.steps(feet,p,gait,far,duty,high,tread,fx,fy)
    local turn=p.turn or 0
    local on,round=cos(turn),-sin(turn)/tread
    local l,r=0,0
    for i=0,1 do
      local d=1-2*i
      local v=p.step+i*.5
      v=v-floor(v)
      local x,z,f=step(v,far,duty,high)
      local n=i*3
      local c,g=cos(x*round),sin(x*round)
      feet[n+1]=feet[n+1]+(fx*c-d*fy*g+x*on-feet[n+1])*gait
      feet[n+2]=feet[n+2]+(d*(fx*g+d*fy*c)-feet[n+2])*gait
      feet[n+3]=feet[n+3]+z*gait
      if i==0 then l=f*gait else r=f*gait end
    end
    return l,r
  end

  -- The weight of the walk. The game shortens the steps of a slow turn on the spot, but not the ground that they cover.
  -- Full steps keep the feet in their places there.
  function H.gait(p) return p.pace+(min(1,3*p.pace)-p.pace)*abs(sin(p.turn or 0)) end

  -- Nodes --------------------------------------------------------------------------
  -- Place the end of a bone or the corner of a cloth. It has no axes, so this takes half the time of spot.
  function H.point(n,parent,x,y,z)
    n,parent=n*12,parent*12
    N[n+3]=N[parent]*x+N[parent+1]*y+N[parent+2]*z+N[parent+3]
    N[n+7]=N[parent+4]*x+N[parent+5]*y+N[parent+6]*z+N[parent+7]
    N[n+11]=N[parent+8]*x+N[parent+9]*y+N[parent+10]*z+N[parent+11]
  end
  -- A part of a body with its own axes. The first function places the node n in the axes of its parent.
  -- The second one turns a point of the node into a point of the parent.
  function H.frame(n,parent)
    local ox,oy,oz,cw,sw,cp,sp,cr,sr=0,0,0,1,0,1,0,1,0
    return function(x,y,z,yaw,pitch,roll)
      ox,oy,oz,cw,sw,cp,sp,cr,sr=x,y,z,cos(yaw),sin(yaw),cos(pitch),sin(pitch),cos(roll),sin(roll)
      joint(n,parent,x,y,z,yaw,pitch,roll)
    end,function(x,y,z)
      y,z=cr*y-sr*z,sr*y+cr*z
      local a=cp*x+sp*z
      return ox+cw*a-sw*y,oy+sw*a+cw*y,oz-sp*x+cp*z
    end
  end
  -- Bend the bones n and m with the lengths a and b from a joint to a point, in the axes of parent. The middle joint turns to
  -- px,py,pz. Return the places of the middle joint and of the end.
  function H.reach(parent,n,m,sx,sy,sz,x,y,z,a,b,px,py,pz)
    local vx,vy,vz=x-sx,y-sy,z-sz
    local D=max(.1,sqrt(vx*vx+vy*vy+vz*vz))
    local most=(a+b)*.998
    if D>most then local k=most/D vx,vy,vz,D=vx*k,vy*k,vz*k,most end
    local ux,uy,uz=vx/D,vy/D,vz/D
    local k=px*ux+py*uy+pz*uz
    px,py,pz=px-k*ux,py-k*uy,pz-k*uz
    local u=max(-a,min(a,(a*a-b*b+D*D)/(2*D)))
    local h=sqrt(a*a-u*u)/max(.05,sqrt(px*px+py*py+pz*pz))
    local ex,ey,ez=ux*u+px*h,uy*u+py*h,uz*u+pz*h
    aim(n,parent,sx,sy,sz,ex,ey,ez)
    aim(m,parent,sx+ex,sy+ey,sz+ez,vx-ex,vy-ey,vz-ez)
    return sx+ex,sy+ey,sz+ez,sx+vx,sy+vy,sz+vz
  end
  -- Let a part go from its place on the body to a place in the axes of parent. f goes from 0 to 1, and hop lifts it on its way.
  local SPARE=191
  function H.drop(n,f,parent,x,y,z,yaw,pitch,roll,hop)
    if f<=0 then return end
    joint(SPARE,parent,x,y,z+4*(hop or 0)*(1-f),yaw,pitch,roll)
    -- Numbers and not pointers, because a new pointer needs memory in code that the compiler does not see.
    local m,q=n*12,SPARE*12
    for i=0,11 do N[m+i]=N[m+i]+(N[q+i]-N[m+i])*f end
    if f>=1 then return end
    -- The mix of two turns is not a turn. Make its axes straight again.
    local k=sqrt(N[q]*N[q]+N[q+4]*N[q+4]+N[q+8]*N[q+8])
    local a,b,c,d,e,g=N[m],N[m+4],N[m+8],N[m+1],N[m+5],N[m+9]
    local l=1/max(.01,sqrt(a*a+b*b+c*c))
    a,b,c=a*l,b*l,c*l
    l=a*d+b*e+c*g
    d,e,g=d-a*l,e-b*l,g-c*l
    l=1/max(.01,sqrt(d*d+e*e+g*g))
    d,e,g=d*l,e*l,g*l
    N[m],N[m+4],N[m+8],N[m+1],N[m+5],N[m+9]=a*k,b*k,c*k,d*k,e*k,g*k
    -- The view axes are left-handed.
    N[m+2],N[m+6],N[m+10]=(c*e-b*g)*k,(a*g-c*d)*k,(b*d-a*e)*k
  end
  return H
end
