-- What the animals of the old tales share: the ground below a body that turns, loose strands, and a fall of their own.
local W={}
local max,sqrt,atan2=math.max,math.sqrt,math.atan2

function W.open(M,kit)
  if W.put then return W end
  local Rig=kit.Rig
  local N,joint=Rig.N,Rig.joint
  local T,B=M.beast.tools,M.beast.nodes
  local G=28*12
  -- The root turns with a body that spins or falls. This node keeps the axes of the ground.
  W.GROUND=28
  function W.ground() for i=0,11 do N[G+i]=N[i] end end
  -- Return the place of a point of a node in the axes of the ground.
  function W.where(n,x,y,z)
    local m=N+n*12
    local a=m[0]*x+m[1]*y+m[2]*z+m[3]-N[G+3]
    local b=m[4]*x+m[5]*y+m[6]*z+m[7]-N[G+7]
    local c=m[8]*x+m[9]*y+m[10]*z+m[11]-N[G+11]
    local k=1/(N[G]*N[G]+N[G+4]*N[G+4]+N[G+8]*N[G+8])
    return (N[G]*a+N[G+4]*b+N[G+8]*c)*k,(N[G+1]*a+N[G+5]*b+N[G+9]*c)*k,(N[G+2]*a+N[G+6]*b+N[G+10]*c)*k
  end
  -- Place the end of a strand. It has no axes, so shapes start at its zero point.
  function W.put(n,x,y,z)
    n=n*12
    N[n+3]=N[G]*x+N[G+1]*y+N[G+2]*z+N[G+3]
    N[n+7]=N[G+4]*x+N[G+5]*y+N[G+6]*z+N[G+7]
    N[n+11]=N[G+8]*x+N[G+9]*y+N[G+10]*z+N[G+11]
  end
  -- Lay a leg flat on the ground, as an animal with paws does when it lies. A front leg has its elbow behind the shoulder and its
  -- paw ahead. A hind leg has its knee ahead of the hip and its heel behind. l is the number of the leg, w its weight, and y brings
  -- the paw to the inside.
  function W.flat(m,l,w,y)
    if w<=0 then return end
    local U,L,P,R=B.upper+l,B.lower+l,B.paw+l,B.trunk*12
    local hx,hy,hz=W.where(U,0,0,0)
    local kx,ky,kz=W.where(L,0,0,0)
    local gx,gy,gz=W.where(P,0,0,0)
    -- The way ahead of the trunk on the ground.
    local a,b=N[G]*N[R]+N[G+4]*N[R+4]+N[G+8]*N[R+8],N[G+1]*N[R]+N[G+5]*N[R+4]+N[G+9]*N[R+8]
    local c=1/max(1e-6,sqrt(a*a+b*b))
    a,b=a*c,b*c
    local d=l%2==0 and 1 or -1
    local low,on,out,long=m.lr,-1,.4,m.upper
    if l<2 then low,on,out,long=m.lr*1.25,1,.9,m.thigh end
    local back=on*sqrt(max(0,long*long-(hz-low)*(hz-low)))*(l<2 and .9 or .6)
    local ex,ey=hx+a*back-b*d*out,hy+b*back+a*d*out
    local px,py=ex-on*a*m.lower+b*d*(y or 0),ey-on*b*m.lower-a*d*(y or 0)
    kx,ky,kz=kx+(ex-kx)*w,ky+(ey-ky)*w,kz+(low-kz)*w
    gx,gy,gz=gx+(px-gx)*w,gy+(py-gy)*w,gz+(m.foot-gz)*w
    local yaw=atan2(b,a)
    joint(U,W.GROUND,hx,hy,hz,yaw,atan2((hx-kx)*a+(hy-ky)*b,hz-kz),0)
    joint(L,W.GROUND,kx,ky,kz,yaw,atan2((kx-gx)*a+(ky-gy)*b,kz-gz),0)
    joint(P,W.GROUND,gx,gy,gz,yaw,0,0)
  end
  function W.quiet(f) if jit then jit.off(f) end return f end
  -- A plan on the body of a beast. names is its list of movements, and acts holds their functions. A name without a function there
  -- shows the movement of all animals. More fields:
  --   build(s,o,m)       adds the parts of its own.
  --   before(s,p)        runs before each pose, and after(s,p,q) places the nodes of its own.
  --   stance(m,k,gait,p) changes the controls for the way in which this animal stands and walks. A movement takes its place.
  --   die(m,k,f)         shapes the fall, which takes falls seconds.
  function W.plan(o)
    local before,after,stance,die=o.before,o.after,o.stance,o.die
    local acts,now={},nil
    for _,name in ipairs(o.names) do
      local f=assert(o.acts[name] or T.acts[name],name)
      acts[name]=stance and function(m,k,u,w,h,g,hop,gait)
        -- Some movements set a control and do not add to it, so the stance comes after them.
        f(m,k,u,w,h,g,hop,gait)
        if k<1 then stance(m,1-k,gait,now) end
      end or f
    end
    acts.die=die
    -- The pose without a movement. A normal blow comes on top of it.
    if stance then
      acts.stance=function(m,_,_,w,h,g,_,gait)
        stance(m,1,gait,now)
        if w+h+g>0 then T.blows[m.strike](m,w,h,g) end
      end
      W.quiet(stance)
    end
    for _,name in ipairs(o.names) do if o.acts[name] then W.quiet(o.acts[name]) end end
    local function build(s,q)
      q.acts=acts
      M.beast.build(s,q)
      if die then s.m.falls=o.falls or 1.4 end
      if o.build then o.build(s,q,s.m) end
    end
    local function move(s,p)
      W.ground()
      now=p
      -- A pose without a movement can come without a progress and a weight.
      p.u,p.k=p.u or 0,p.k or 0
      local fall,act,k,u,pace=p.fall,p.act,p.k,p.u,p.pace
      if before then before(s,p) end
      if die and fall>0 then p.fall,p.act,p.k,p.u,p.pace=0,'die',1,fall,pace*(1-fall)
      elseif stance and not act then p.act,p.k,p.u=fall==0 and 'stance' or nil,1,1 end
      M.beast.move(s,p)
      p.fall,p.act,p.k,p.u,p.pace=fall,act,k,u,pace
      if after then after(s,p,T.q) end
    end
    for _,f in pairs{move=move,before=before,after=after,die=die} do W.quiet(f) end
    return {build=build,move=move,acts=o.names,joins=o.joins,held=o.held}
  end
  return W
end
return W
