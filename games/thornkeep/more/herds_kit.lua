-- Tools for the bodies of the pack herds: curves, places on the skeleton, legs that keep their feet on the ground,
-- and a body that takes parts from two other plans. herds.lua loads this file once and gives it the helpers of models.lua.
return function(M,kit)
local ffi=require 'ffi'
local Rig,ROOT,bend=kit.Rig,kit.ROOT,kit.bend
local joint,N,Z=Rig.joint,Rig.N,Rig.Z
local max,min,sin,sqrt,atan2=math.max,math.min,math.sin,math.sqrt,math.atan2
local H={}

-- Curves -------------------------------------------------------------------------
-- A soft step from 0 to 1 between a and b, and a step that goes back to 0 between c and d.
local function ease(a,b,u) u=(u-a)/(b-a) return u<=0 and 0 or u>=1 and 1 or u*u*(3-2*u) end
local function hump(a,b,c,d,u) return ease(a,b,u)*(1-ease(c,d,u)) end
H.ease,H.hump=ease,hump
-- The weights of the rise, the blow and the way back. Without a moment of the rules, the progress u gives them.
-- The rise gains its last part in the time until the blow, so the body never stands still at its top.
-- The fourth number is the weight for the plan below: it shares a blow between the movement and a light blow, and the light blow gets
-- nothing when the weights come from u.
function H.stroke(p,u)
  local w,h,f=p.wind,p.hit,p.follow
  if p.free or w+h+f<=0 then
    w,h,f=hump(0,.34,.5,.6,u),u<.6 and ease(.5,.6,u) or 1-ease(.63,.73,u),hump(.63,.73,.73,1,u)
    return w*(.86+.14*ease(.1,.52,u)),h,f,p.k
  end
  return w*(.86+.14*ease(.2,.95,u/max(.05,p.at or 1))),h,f,1
end
-- Mix two numbers.
function H.mix(a,b,k) return a+(b-a)*k end

-- Poses --------------------------------------------------------------------------
-- A plan holds its pose in one table of numbers. This returns two functions: pose{...} makes a key pose from the numbers that it
-- changes, and to(q,key,w) brings the table closer to it.
function H.poses(normal)
  local function pose(t)
    local c={n=0}
    for k,v in pairs(t) do assert(normal[k],k) c[c.n+1],c[c.n+2]=k,v c.n=c.n+2 end
    return c
  end
  local function to(q,c,w)
    if w<=0 then return end
    for i=1,c.n,2 do local k=c[i] local v=q[k] q[k]=v+(c[i+1]-v)*w end
  end
  -- Mix with the rise, the blow and the way back at the same time.
  local function three(q,t,w,h,f)
    if w>0 then to(q,t[1],h+f<1 and min(1,w/(1-h-f)) or 0) end
    if h>0 then to(q,t[2],f<1 and min(1,h/(1-f)) or 0) end
    if f>0 then to(q,t[3],f) end
  end
  return pose,to,three
end

-- Places -------------------------------------------------------------------------
-- Return the place of a point of the node n in the axes of another node, which is the root when it is absent.
function H.at(n,x,y,z,base)
  local m,b=N+n*12,N+(base or ROOT)*12
  local u,v,w=m[0]*x+m[1]*y+m[2]*z+m[3]-b[3],m[4]*x+m[5]*y+m[6]*z+m[7]-b[7],m[8]*x+m[9]*y+m[10]*z+m[11]-b[11]
  local k=1/max(1e-9,b[0]*b[0]+b[4]*b[4]+b[8]*b[8])
  return (b[0]*u+b[4]*v+b[8]*w)*k,(b[1]*u+b[5]*v+b[9]*w)*k,(b[2]*u+b[6]*v+b[10]*w)*k
end
local at=H.at
function H.copy(to,from) ffi.copy(N+to*12,N+from*12,48) end
-- Move the node n up by z on the axes of the node base.
local function rise(n,base,z)
  local a,b=N+n*12,N+base*12
  a[3],a[7],a[11]=a[3]+b[2]*z,a[7]+b[6]*z,a[11]+b[10]*z
end
H.rise=rise
-- Keep the node n at the height least, or higher, on the axes of the node base.
function H.above(n,base,least)
  local _,_,z=at(n,0,0,0,base)
  if z<least then rise(n,base,least-z) end
end
-- Move the root around a point at the height h: forward, to the left and up, then the turn, the pitch and the roll.
function H.tilt(h,x,y,z,yaw,pitch,roll)
  joint(ROOT,ROOT,x,y,h+z,yaw,pitch,roll)
  Rig.spot(ROOT,ROOT,0,0,-h)
end

-- Bend two bones of the lengths a and b from one point to another one. The middle joint turns to px,py,pz. Return the middle joint
-- and the end, which stays closer when the point is too far away.
function H.reach(sx,sy,sz,x,y,z,a,b,px,py,pz)
  local vx,vy,vz=x-sx,y-sy,z-sz
  local D=max(.1,sqrt(vx*vx+vy*vy+vz*vz))
  local most=(a+b)*.995
  if D>most then local k=most/D vx,vy,vz,D=vx*k,vy*k,vz*k,most end
  local ux,uy,uz=vx/D,vy/D,vz/D
  local k=px*ux+py*uy+pz*uz
  px,py,pz=px-k*ux,py-k*uy,pz-k*uz
  local u=max(-a,min(a,(a*a-b*b+D*D)/(2*D)))
  local h=sqrt(max(0,a*a-u*u))/max(.05,sqrt(px*px+py*py+pz*pz))
  return sx+ux*u+px*h,sy+uy*u+py*h,sz+uz*u+pz*h,sx+vx,sy+vy,sz+vz
end
-- Move the node n from the axes a to the same place on the axes b. Both are nodes without a stretch.
local function carry(n,a,b)
  local A,B,q=N+a*12,N+b*12,N+n*12
  local k=1/max(1e-9,A[0]*A[0]+A[4]*A[4]+A[8]*A[8])
  for c=0,3 do
    local x,y,z,o=q[c],q[4+c],q[8+c],0
    if c==3 then x,y,z,o=x-A[3],y-A[7],z-A[11],1 end
    local u,v,w=(A[0]*x+A[4]*y+A[8]*z)*k,(A[1]*x+A[5]*y+A[9]*z)*k,(A[2]*x+A[6]*y+A[10]*z)*k
    q[c],q[4+c],q[8+c]=B[0]*u+B[1]*v+B[2]*w+o*B[3],B[4]*u+B[5]*v+B[6]*w+o*B[7],B[8]*u+B[9]*v+B[10]*w+o*B[11]
  end
end
H.carry=carry
-- Turn the node b around its own place. The nodes of the list go with it.
local OLD=191
local function swing(b,yaw,pitch,roll,list)
  H.copy(OLD,b)
  joint(b,b,0,0,0,yaw,pitch,roll)
  for i=1,#list do carry(list[i],OLD,b) end
end
H.swing=swing

-- Legs of a beast ----------------------------------------------------------------
local UPPER,LOWER,PAW=8,12,16
-- The body moved with H.tilt, and its feet went along. Bring them back to the ground of the node base. step holds four numbers
-- for each leg: forward, outward, up and the turn of the toes. The legs are hind left, hind right, front left and front right.
function H.feet(m,base,step)
  local r=N+ROOT*12
  for l=0,3 do
    local i,d=l<2 and -1 or 1,l%2==0 and 1 or -1
    local hx,hy,hz=at(UPPER+l,0,0,0,base)
    local gx,gy,gz=at(PAW+l,0,0,0,ROOT)
    -- The turn of the foot in the axes of the body stays.
    local a=N+(PAW+l)*12
    local toes=atan2(-(a[0]*r[2]+a[4]*r[6]+a[8]*r[10]),a[0]*r[0]+a[4]*r[4]+a[8]*r[8])
    if step then gx,gy,gz,toes=gx+step[l*4],gy+d*step[l*4+1],gz+step[l*4+2],toes+step[l*4+3] end
    local kx,kz
    kx,kz,gx,gz=bend(hx,hz,gx,gz,l<2 and m.thigh or m.upper,m.lower,i)
    joint(UPPER+l,base,hx,hy,hz,0,atan2(hx-kx,hz-kz),0)
    joint(LOWER+l,base,kx,hy*.4+gy*.6,max(m.lr,kz),0,atan2(kx-gx,kz-gz),0)
    joint(PAW+l,base,gx,gy,gz,0,toes,0)
  end
end

-- Animals --------------------------------------------------------------------------
-- A plan that wraps the plan beast: an animal with habits of its own. def holds
--   look     The options of the plan beast that all looks of this plan share. A look can change each of them.
--   build    build(s,o,m) adds shapes and measures after the beast.
--   acts     The names of the movements in their order
--   moves    For each name: act is the movement of the beast below it, mid lets that one stay in its middle when the pose stays,
--            blow tells that it strikes, and body(k,u,w,h,f,p,m) changes the controls.
--   always   always(p,m,w,h,f) changes the controls in every pose, such as the slope of a back.
--   after    after(s,p,m) places the nodes of its own parts at the end.
-- The controls H.c change the pose of the beast:
--   x y z yaw pitch roll   the body: forward, to the left, up, and its turns. The feet stay on the ground.
--   neck side              the bend of the neck: down and to the left
--   face turn tilt jaw     the head: its pitch, its turn to the left, the left side up, and the mouth
--   tail wag               the tail: its lift, and its turn to the left
-- H.foot moves a foot: 0 and 1 are the hind feet, 2 and 3 the front feet, the left one first.
local TRUNK,RUMP,FRONT,NECK,SKULL,MANE,JAW,BRUSH,EYES,EAR,BASE=1,2,3,4,5,6,7,20,25,26,190
H.BASE=BASE
local c={}
H.c=c
local names={'x','y','z','yaw','pitch','roll','neck','side','face','turn','tilt','jaw','tail','wag'}
local step=ffi.new('float[16]')
local stepped
local function clear() for i=1,#names do c[names[i]]=0 end ffi.fill(step,64) stepped=false end
function H.foot(l,x,y,z,toes)
  l=l*4
  step[l],step[l+1],step[l+2],step[l+3]=step[l]+x,step[l+1]+y,step[l+2]+z,step[l+3]+(toes or 0)
  stepped=true
end
-- The nodes that go with the neck and with the head. A plan adds the nodes of its own parts to m.onNeck and m.onHead.
local onNeck,onHead={SKULL,JAW,EYES,EAR,EAR+1},{JAW,EYES,EAR,EAR+1}
local tails={{},{},{},{},{}}
for n=1,5 do for i=1,n do tails[n][i]=BRUSH+i-1 end end
function H.animal(name,def)
  local moves=def.moves
  local function build(s,o)
    local q={}
    for k,v in pairs(def.look) do q[k]=v end
    for k,v in pairs(o) do q[k]=v end
    s.o=q
    M.beast.build(s,q)
    s.m.onNeck,s.m.onHead={},{}
    for i,n in ipairs(onNeck) do s.m.onNeck[i]=n end
    for i,n in ipairs(onHead) do s.m.onHead[i]=n end
    -- Only a beast with a mane of hair has a place for it.
    if s.m.hair then s.m.onNeck[#onNeck+1]=MANE end
    s.m.idle=q.idle or s.m.idle
    if def.build then def.build(s,q,s.m) end
  end
  local function move(s,p)
    local m=s.m
    local act,k,u,wind,hit,follow=p.act,p.k or 0,p.u or 0,p.wind,p.hit,p.follow
    local row=act and moves[act]
    local w,h,f=wind,hit,follow
    clear()
    -- now is the name of the movement that shows.
    m.now=act
    if row then
      local a=1
      if row.blow then w,h,f,a=H.stroke(p,u) end
      if row.body then row.body(k,u,w,h,f,p,m) end
      p.act=row.act
      if row.blow then p.wind,p.hit,p.follow=w*a,h*a,f*a end
      if row.mid and u>=1 then p.u=.5 end
    end
    if def.always then def.always(p,m,w,h,f) end
    H.copy(BASE,ROOT)
    local moved=c.x~=0 or c.y~=0 or c.z~=0 or c.yaw~=0 or c.pitch~=0 or c.roll~=0
    if moved then H.tilt(m.z,c.x,c.y,c.z,c.yaw,c.pitch,c.roll) end
    M.beast.move(s,p)
    if (moved or stepped) and p.fall<1 then H.feet(m,p.fall>0 and ROOT or BASE,stepped and step or nil) end
    if c.neck~=0 or c.side~=0 then swing(NECK,c.side,c.neck,0,m.onNeck) end
    if c.face~=0 or c.turn~=0 or c.tilt~=0 then swing(SKULL,c.turn,c.face,c.tilt,m.onHead) end
    if c.jaw~=0 then joint(JAW,JAW,0,0,0,0,m.gape*c.jaw,0) end
    if (c.tail~=0 or c.wag~=0) and m.links then
      joint(OLD-2,RUMP,m.tx,0,m.tz,0,0,0)
      swing(OLD-2,c.wag,-c.tail,0,tails[m.links])
    end
    if def.after then def.after(s,p,m) end
    H.copy(ROOT,BASE)
    p.act,p.u,p.wind,p.hit,p.follow=act,u,wind,hit,follow
  end
  if jit then for _,q in pairs(moves) do if q.body then jit.off(q.body) end end if def.always then jit.off(def.always) end if def.after then jit.off(def.after) end end
  M[name]={build=build,move=move,acts=def.acts,nodes=M.beast.nodes}
end
-- Lay a flat spot on the surface of an egg of the body. x and z are its place beside the middle of the egg in parts of its size.
function H.dapple(s,node,x,d,z,r,r2,col)
  local e=H.find(s.eggs,node)
  local y=e[5]*sqrt(max(.04,1-x*x-z*z))
  s.node=node
  Rig.egg(s,e[1]+x*e[4],d*(y-.28),e[3]+z*e[6],r,.62,r2,col)
end

-- Parts --------------------------------------------------------------------------
-- Record a part of a body with another plan. The part has measures of its own, so the move function of its plan can place it.
-- loose is the first node for hair and cloth that hang free on a person. Without it, clothes.lua starts at the node 30.
function H.part(s,plan,o,loose)
  local q={o=o,n=s.n,node=0,m={knots=loose},limbs={},eggs={},faces={},dots={},trails={}}
  plan.build(q,o)
  s.n=q.n
  return q
end
-- Add the shapes of a part to the body. map returns the new number of a node, or nil for a node without shapes. k is the size of
-- the part, because one number scales all limbs of a figure.
function H.join(s,q,map,k)
  for list,r in pairs{limbs={9,10},eggs={7,7},faces={11,13},dots={7,7},trails={11,13}} do
    local to=s[list]
    for _,row in ipairs(q[list]) do
      local keep=true
      for i=r[1],r[2] do if not map(row[i]) then keep=false end end
      if keep then
        for i=r[1],r[2] do row[i]=map(row[i]) end
        if list=='limbs' then row[4],row[8]=row[4]*k,row[8]*k end
        to[#to+1]=row
      end
    end
    q[list]={}
  end
end
-- Return the first row of a list on these nodes.
function H.find(list,...)
  local want={...}
  local from=#want==2 and 9 or 7
  for _,row in ipairs(list) do
    if row[from]==want[1] and (not want[2] or row[10]==want[2]) then return row end
  end
end

-- Hair and other soft parts --------------------------------------------------------
-- The free end of a lock: it hangs down from its place, and a run pulls it back. flow is 0 at rest and 1 in a gallop, and
-- t is the phase of its wave. No end goes below the ground of the node base.
function H.lock(n,base,x,y,z,l,side,flow,t)
  local w=(.16+.5*flow)*sin(t)
  local back,down=.42+.62*flow,.9-.66*flow+.3*w
  local k=l/sqrt(back*back+down*down)
  Rig.spot(n,base,x-back*k,y+side*(1-.4*flow)+l*.22*w,max(.5,z-down*k))
end
return H
end
