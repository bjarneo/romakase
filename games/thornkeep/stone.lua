-- Bodies of stone. A creature that becomes stone gets a second look: the same body in shades of one grey, with small cracks
-- and moss, in the pose in which it stops. The rules only write this look into m.look.
--   Stone.look(add,id,base,still)
-- add is the function of cast.lua, and id is the name of the new look. base is the row of the living figure in cast.lua.
-- still holds the fields of the pose, such as {act='roar',u=.4}. Without it, a creature stops at the end of its movement petrify.
-- A person without this movement stops in fright with one arm up, and each other body stops as it stands.
-- A body plan names the colours of its plants in m.alive. They stay green.
-- When the rules break a figure of stone, it falls apart into a heap.
local ffi=require 'ffi'
local Rig=require 'rig'
local Stone={}
local N,Z=Rig.N,Rig.Z
local sin,cos,pi,max,min,abs,floor,sqrt=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.sqrt
local STILL=190              -- This node keeps the axes of the ground for the moss and the cracks.
local CRACK,MOSS,MOSS2=0x24242e,0x7d9a44,0x5f7d38
local names={[0]='limbs','eggs','faces','dots'}

-- Return the stone that belongs to a colour. Bright clothes give bright stone, so the parts of the body stay visible.
function Stone.shade(r,g,b)
  local v=66+.52*(.3*r+.55*g+.15*b)
  return floor(v*.98),floor(v*.98),floor(v*1.05)
end

-- Turn a living figure into stone from the feet up ----------------------------------------
-- The paint of a look is in its recorded shapes. This changes it for one picture, and Stone.wash brings the colours back.
local sizes={[0]='limbCount','eggCount','faceCount','dotCount'}
local function old(s)
  local m=s.m
  local q=m.paint
  if not q then
    q={alive=m.alive or {}}
    m.paint=q
    for k=0,3 do
      local list,n=s[names[k]],s[sizes[k]]
      local c=ffi.new('uint8_t[?]',n*4+1)
      q[k]=c
      for i=0,n-1 do local p=list[i] c[i*4],c[i*4+1],c[i*4+2],c[i*4+3]=p.r,p.g,p.b,p.a end
    end
  end
  return q
end
-- The way up in the picture and the height of the ground there, from the axes that the view gave to the figure.
local ux,uy,uz,ground=0,0,1,0
local function height(n,x,y,z)
  local m=N+n*12
  return ux*(m[0]*x+m[1]*y+m[2]*z+m[3])+uy*(m[4]*x+m[5]*y+m[6]*z+m[7])+uz*(m[8]*x+m[9]*y+m[10]*z+m[11])-ground
end
-- Paint a shape that has the height z. c holds the old paint of its kind, and i is its number there.
local function paint(p,c,i,kind,alive,z,level)
  local r,g,b,w=c[i*4],c[i*4+1],c[i*4+2],c[i*4+3]
  if z<level and not alive[r*65536+g*256+b] then
    r,g,b=Stone.shade(r,g,b)
    if z>level-2.4 then r,g,b=min(255,r+70),min(255,g+70),min(255,b+76) end
    w=kind*32
  end
  p.r,p.g,p.b,p.a=r,g,b,w
end
-- Give each shape below the height level the colour of stone. The heights count in pixels of the model above the ground.
-- The shapes at the border are bright, so the player sees how the stone climbs.
function Stone.climb(s,level)
  if s.m.stone then return end
  local q=old(s)
  local k=Rig.k>0 and Rig.k or 1
  ux,uy,uz=N[STILL*12+2]/(k*k),N[STILL*12+6]/(k*k),N[STILL*12+10]/(k*k)
  ground=ux*N[STILL*12+3]+uy*N[STILL*12+7]+uz*N[STILL*12+11]
  local alive=q.alive
  for i=0,s.limbCount-1 do local p=s.limbs[i] paint(p,q[0],i,0,alive,.5*(height(p.n1,p.x1,p.y1,p.z1)+height(p.n2,p.x2,p.y2,p.z2)),level) end
  for i=0,s.eggCount-1 do local p=s.eggs[i] paint(p,q[1],i,1,alive,height(p.n,p.x,p.y,p.z),level) end
  for i=0,s.faceCount-1 do local p=s.faces[i] paint(p,q[2],i,2,alive,(height(p.n1,p.x1,p.y1,p.z1)+height(p.n2,p.x2,p.y2,p.z2)+height(p.n3,p.x3,p.y3,p.z3))/3,level) end
  for i=0,s.dotCount-1 do local p=s.dots[i] paint(p,q[3],i,3,alive,height(p.n,p.x,p.y,p.z),level) end
  s.m.grey=true
end
-- Call this at the start of each pose of a plan that uses climb.
function Stone.wash(s)
  local m=s.m
  ffi.copy(N+STILL*12,N,48)
  if m.stone then return end
  -- The first pose keeps the paint, before a plan changes a colour for one picture.
  if not m.paint then old(s) end
  if not m.grey then return end
  m.grey=nil
  for k=0,3 do
    local list,c=s[names[k]],m.paint[k]
    for i=0,s[sizes[k]]-1 do local p=list[i] p.r,p.g,p.b,p.a=c[i*4],c[i*4+1],c[i*4+2],c[i*4+3] end
  end
end

-- The look of stone ------------------------------------------------------------------------
-- The surface of a recorded body. All places are on the axes of the ground.
local function surface(s,to)
  local round,flat={},{}
  local function place(n,x,y,z)
    local m=N+n*12
    return to(m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11])
  end
  local function turn(n,x,y,z) local a,b,c=place(n,0,0,0) local d,e,f=place(n,x,y,z) return {d-a,e-b,f-c} end
  -- far is the square of the distance from the middle that no point of the shape passes.
  local function add(x,y,z,a,b,c,r,keep)
    local q={x,y,z,a[1],a[2],a[3],b[1],b[2],b[3],c[1],c[2],c[3],r=r,keep=keep,far=0}
    for i=4,10,3 do local l=q[i]*q[i]+q[i+1]*q[i+1]+q[i+2]*q[i+2] q.far,q[(i-4)/3+13]=max(q.far,l),l end
    round[#round+1]=q
  end
  for _,q in ipairs(s.limbs) do if Z[q[9]]>0 then
    local x,y,z=place(q[9],q[1],q[2],q[3])
    local u,v,w=place(q[10],q[5],q[6],q[7])
    for i=0,6 do local t=i/6 local r=q[4]*Z[q[9]]*(1-t)+q[8]*Z[q[10]]*t if r>.05 then add(x+(u-x)*t,y+(v-y)*t,z+(w-z)*t,{r,0,0},{0,r,0},{0,0,r},r,q.keep) end end
  end end
  for _,q in ipairs(s.eggs) do local k=Z[q[7]] if k>0 then
    local x,y,z=place(q[7],q[1],q[2],q[3])
    add(x,y,z,turn(q[7],q[4]*k,0,0),turn(q[7],0,q[5]*k,0),turn(q[7],0,0,q[6]*k),min(q[4],q[5],q[6])*k,q.keep)
  end end
  for _,q in ipairs(s.faces) do if Z[q[11]]>0 then
    local t={keep=q.keep}
    for i=0,2 do local x,y,z=place(q[11+i],q[i*3+1],q[i*3+2],q[i*3+3]) t[i*3+1],t[i*3+2],t[i*3+3]=x,y,z end
    flat[#flat+1]=t
  end end
  -- Follow a line until it meets the body. Return the place, the direction of the surface and the radius of the part there.
  return function(x,y,z,dx,dy,dz)
    local best,nx,ny,nz,r,keep,shape=1e9
    for i=1,#round do
      local q=round[i]
      local ox,oy,oz=x-q[1],y-q[2],z-q[3]
      local way=ox*dx+oy*dy+oz*dz
      -- Most shapes are far from the line. This keeps the time short, because a game records each look at its start.
      if ox*ox+oy*oy+oz*oz-way*way<=q.far then
        local a,b,c=0,0,-1
        for k=4,10,3 do
          local l=q[(k-4)/3+13]
          local o,d=(ox*q[k]+oy*q[k+1]+oz*q[k+2])/l,(dx*q[k]+dy*q[k+1]+dz*q[k+2])/l
          a,b,c=a+d*d,b+o*d,c+o*o
        end
        local e=b*b-a*c
        if e>0 then
          local t=(-b-sqrt(e))/a
          if t>0 and t<best then best,shape=t,q end
        end
      end
    end
    if shape then
      -- A long axis bends the surface less, so each axis counts with the inverse of its length.
      local q=shape
      r,keep,nx,ny,nz=q.r,q.keep,0,0,0
      for k=4,10,3 do
        local l=q[(k-4)/3+13]
        local v=(((x-q[1])+dx*best)*q[k]+((y-q[2])+dy*best)*q[k+1]+((z-q[3])+dz*best)*q[k+2])/(l*l)
        nx,ny,nz=nx+q[k]*v,ny+q[k+1]*v,nz+q[k+2]*v
      end
    end
    for _,q in ipairs(flat) do
      local ux,uy,uz,vx,vy,vz=q[4]-q[1],q[5]-q[2],q[6]-q[3],q[7]-q[1],q[8]-q[2],q[9]-q[3]
      local px,py,pz=dy*vz-dz*vy,dz*vx-dx*vz,dx*vy-dy*vx
      local det=ux*px+uy*py+uz*pz
      if abs(det)>1e-6 then
        local ox,oy,oz=x-q[1],y-q[2],z-q[3]
        local u=(ox*px+oy*py+oz*pz)/det
        local qx,qy,qz=oy*uz-oz*uy,oz*ux-ox*uz,ox*uy-oy*ux
        local v,t=(dx*qx+dy*qy+dz*qz)/det,(vx*qx+vy*qy+vz*qz)/det
        if u>=0 and v>=0 and u+v<=1 and t>0 and t<best then best,nx,ny,nz,r,keep=t,uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx,2,q.keep end
      end
    end
    if best>1e8 then return end
    local l=sqrt(nx*nx+ny*ny+nz*nz)
    if nx*dx+ny*dy+nz*dz>0 then l=-l end
    return x+dx*best,y+dy*best,z+dz*best,nx/l,ny/l,nz/l,r,keep
  end
end

-- Moss grows on the upper sides of the body. The highest wide places come first, and the patches stay apart.
local function moss(s,hit,most)
  local spots={}
  for i=-14,14 do for j=-14,14 do
    local x,y,z,_,_,nz,r,keep=hit(i*1.4+.3,j*1.4+.2,90,0,0,-1)
    if x and nz>.8 and r>1.5 and z>1 and not keep then spots[#spots+1]={x,y,z,r,z+min(r,4)*1.6+((i*7+j*13)%5)*.7} end
  end end
  table.sort(spots,function(a,b) if a[5]~=b[5] then return a[5]>b[5] end return a[1]*31+a[2]<b[1]*31+b[2] end)
  local got={}
  for _,q in ipairs(spots) do
    local free=#got<most
    for _,g in ipairs(got) do if (g[1]-q[1])^2+(g[2]-q[2])^2+(g[3]-q[3])^2<30 then free=false end end
    if free then
      got[#got+1]=q
      local r=min(2.7,q[4]*.72+.4)
      Rig.egg(s,q[1],q[2],q[3]-.35,r,r*(.8+#got%3*.12),.95,#got%2==1 and MOSS or MOSS2)
    end
  end
end
-- A crack is a line of three short parts with a branch. The large round parts of the body and its front come first, because the
-- player sees them best, and the cracks stay apart. top is the height of the body, and large bodies get larger cracks.
local ways={{0,0},{1,1.5},{-.7,3.1},{.5,4.7},{2.5,2.7}}
local function cracks(s,hit,top)
  local k=max(1,top/28)
  local most=k>1.3 and 9 or 6
  local spots,got={},{}
  for i=0,17 do for j=0,6 do
    local a,h=i*pi/9+.17,top*(.26+j*.1)
    local x,y,z,_,_,nz,r,keep=hit(cos(a)*60,sin(a)*60,h,-cos(a),-sin(a),0)
    if x and not keep and abs(nz)<.62 and r>1.4 then spots[#spots+1]={x,y,z,min(r,8)+(i*5+j*7)%6*.7+2*max(0,cos(a)),a,h} end
  end end
  table.sort(spots,function(a,b) if a[4]~=b[4] then return a[4]>b[4] end return a[5]*31+a[6]<b[5]*31+b[6] end)
  for _,q in ipairs(spots) do
    local free=#got<most
    for _,g in ipairs(got) do if (g[1]-q[1])^2+(g[2]-q[2])^2+(g[3]-q[3])^2<60*k*k then free=false end end
    if free then
      got[#got+1]=q
      -- The turn around the body that moves a point to the side by one unit.
      local turn=(#got%2*2-1)*1.1*k/max(2,sqrt(q[1]*q[1]+q[2]*q[2]))
      local spot={}
      for j,w in ipairs(ways) do
        local a=q[5]+w[1]*turn
        local x,y,z,nx,ny,nz=hit(cos(a)*60,sin(a)*60,q[6]-w[2]*k,-cos(a),-sin(a),0)
        spot[j]=x and {x+nx*.08,y+ny*.08,z+nz*.08} or false
        local p=spot[j==5 and 2 or j-1]
        if x and p and (x-p[1])^2+(y-p[2])^2+(z-p[3])^2<9*k*k then
          local r=.38*k*(j==5 and .75 or 1.2-j*.14)
          Rig.limb(s,p[1],p[2],p[3],spot[j][1],spot[j][2],spot[j][3],r,r*.7,CRACK)
        end
      end
    end
  end
end

-- A pose that never changes.
local function still(q)
  local p={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=false,fly=false,
    u=0,k=0,at=1,air=0,glide=0,bank=0,turn=0,hop=0,form=1,stand=1,gaze=0,ride=false,under=0}
  for k,v in pairs(q or {}) do p[k]=v end
  if p.act and p.k==0 then p.k=1 end
  return p
end
-- The pose in which a body stops when its row does not name one.
local function last(plan,name)
  for _,id in ipairs(plan.acts or {}) do if id=='petrify' then return {act=id,u=.99} end end
  if name=='human' then return {act='flinch',u=.12} end
end
-- A pack registers the body plan stone once. M is models.lua.
function Stone.models(M)
  local function build(s,o)
    local plan=M[o.of]
    plan.build(s,o.look)
    local m=s.m
    m.stone,m.idle,m.held,m.anger,m.falls=true,false,nil,nil,.9
    s.fine,s.quick,s.swing=nil,nil,nil
    local alive=m.alive or {}
    for k=0,3 do for _,q in ipairs(s[names[k]]) do
      if alive[q.r*65536+q.g*256+q.b] then q.keep=true else q.r,q.g,q.b=Stone.shade(q.r,q.g,q.b) q.a=k*32 end
    end end
    s.trails={}
    -- The open mouth of a person is one record for all people, so the mouth of stone is a shape of its own.
    if s.spare then s.spare,s.node=nil,141 Rig.egg(s,0,0,0,1,1,1,CRACK) end
    -- Place the body in its last pose, and look for places for the moss and the cracks.
    Rig.view(0,1)
    local w=ffi.new('float[12]') ffi.copy(w,N,48)
    o.pose=still(o.still or last(plan,o.of))
    -- A plan can paint its shapes in a pose. The lists here take this paint and lose it.
    local void=setmetatable({},{__index=function() return {} end})
    plan.move({m=m,o=o.look,model=o.of,size=m.size or 1,limbs=void,eggs=void,faces=void,dots=void},o.pose)
    local hit=surface(s,function(a,b,c) a,b,c=a-w[3],b-w[7],c-w[11] return a*w[0]+b*w[4]+c*w[8],a*w[1]+b*w[5]+c*w[9],a*w[2]+b*w[6]+c*w[10] end)
    local top=0
    for i=-10,10 do for j=-10,10 do local x,_,z,_,_,_,r=hit(i*1.5,j*1.5,90,0,0,-1) if x and r>1.5 then top=max(top,z) end end end
    s.node=STILL
    cracks(s,hit,top)
    if not next(alive) then moss(s,hit,6) end
    -- Each part of the body falls to the ground when the figure breaks. These are the nodes of the parts.
    local used={}
    for _,q in ipairs(s.limbs) do used[q[9]],used[q[10]]=true,true end
    for _,q in ipairs(s.eggs) do used[q[7]]=true end
    for _,q in ipairs(s.faces) do used[q[11]],used[q[12]],used[q[13]]=true,true,true end
    for _,q in ipairs(s.dots) do used[q[7]]=true end
    used[STILL]=nil
    m.parts={}
    for n=1,191 do if used[n] then m.parts[#m.parts+1]=n end end
  end
  local function move(s,p)
    local o,m=s.o,s.m
    -- A person who shows the side turns a little toward the camera, as in models.lua. The stone does the same, so it does not jump.
    -- M.mouth of models.lua asks for a place with a view of the size 0, and the axes have the length 1 then.
    local k=Rig.k>0 and Rig.k or 1
    if o.of=='human' then Rig.joint(0,0,0,0,0,(o.look.tusk and .37 or .28)*(-N[0]/k)^3,0,0) end
    ffi.copy(N+STILL*12,N,48)
    s.o=o.look
    M[o.of].move(s,o.pose)
    s.o=o
    m.more=false
    local f=p.fall
    if f<=0 then return end
    -- The heap: the lower parts land first, and each part rolls a little to its own side.
    local w=N+STILL*12
    local r=1/(k*k)
    for i,n in ipairs(m.parts) do
      local q=N+n*12
      local a,b,c=q[3]-w[3],q[7]-w[7],q[11]-w[11]
      local x,y,z=(a*w[0]+b*w[4]+c*w[8])*r,(a*w[1]+b*w[5]+c*w[9])*r,(a*w[2]+b*w[6]+c*w[10])*r
      local g=i*2.4
      local out=min(1,f*1.5)*(1+z*.14)
      local down=max(1.6+i%3*.5,z-46*f*f)
      if z<down then down=z end
      x,y=x*(1-.1*f)+cos(g)*out,y*(1-.1*f)+sin(g)*out
      Rig.joint(n,n,0,0,0,sin(g)*.7*min(1,f*1.6),cos(g*1.7)*.9*min(1,f*1.6),0)
      q[3],q[7],q[11]=w[0]*x+w[1]*y+w[2]*down+w[3],w[4]*x+w[5]*y+w[6]*down+w[7],w[8]*x+w[9]*y+w[10]*down+w[11]
    end
    if f>.12 then Z[STILL]=0 end
  end
  M.stone={build=build,move=move}
end
function Stone.look(add,id,base,pose)
  assert(base and base.model and not base.o.mount,'No figure for the stone '..tostring(id))
  add(id,'stone',{of=base.model,look=base.o,still=pose},base.w,base.h)
end
return Stone
