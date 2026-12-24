-- Wyrms: a long body that follows its head.
-- The rules keep the way of the head as a list of points. Each of the 16 links behind the head lies on this way.
local ffi=require 'ffi'
local P={}
local sin,cos,pi,max,min,abs,floor,ceil,sqrt,atan2,exp=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor,math.ceil,math.sqrt,math.atan2,math.exp
local TAU=2*pi
local N=16                 -- The links behind the head. Link 0 is the head.
local GAP=11.5             -- The distance between two links at size 1, in pixels.
local SLACK=18             -- The neck is this much longer than the way below it, so it can bend and strike.
local function ease(u) u=max(0,min(1,u)) return u*u*(3-2*u) end

-- Measures ---------------------------------------------------------------------
-- The radius of a link. The neck is thinner than the body, and the tail ends in a point.
local function girth(o,i)
  local u,r=i/N,o.thick or 7
  local neck,from=o.neck or .78,o.taper or .4
  if u<.3 then return r*(neck+(1-neck)*ease(u/.3)) end
  if u<from then return r end
  return r*(1-.84*((u-from)/(1-from))^1.35)
end

-- Body ---------------------------------------------------------------------------
-- The state of one body, in pixels at size 1. w holds the way, t the direction toward the head and u the direction of the back.
-- g is the height of the ground, r the radius, and s the size of the shapes, which is 0 below the ground.
-- whip is the turn of the tail to the side, and shut is true while the eyes are closed. run is 1 at full speed and 0 in a slow glide.
-- lift is the height of a link that lies on another one. on is the number of the link below it, or 0. low is the lowest height of a link.
-- stretch is the largest part of its length that the neck covers.
-- daze is 1 while the wyrm is stunned.
-- lie is 1 while the wyrm lies on its side and shows its belly.
-- q holds the stance of the neck, in the order of the rows in stances. loose is 0 when the neck lies on the way too.
-- px and py lead from the end of the way to the place of the head.
-- d and o are the last t and the last u. past is true when they hold a picture, and alone is true for a figure without rules.
local fields={'x','y','z','tx','ty','tz','ux','uy','uz','dx','dy','dz','ox','oy','oz','wx','wy','wz','g','r','s','lift','on','low'}
local CLIMB=7              -- A link lies at most this much higher than the next one when the body climbs over itself, in pixels at size 1.
local function newBody()
  local b={gap=GAP,face=0,step=0,time=0,fall=0,lie=0,flank=0,pace=0,run=0,light=0,daze=0,loose=1,head=1,swing=20,stretch=1,whip=0,px=0,py=0,q=ffi.new('float[10]')}
  for _,k in ipairs(fields) do b[k]=ffi.new('float[?]',N+1) end
  return b
end
-- A stance: the first link that stays on the way, the place of the head in front, to the left and up,
-- the rise of the neck at the skull, the pitch, yaw and roll of the head, the open mouth, and the bend of the neck to both sides.
local stances={
  rest={6,0,0,24,.75,.12,0,0,0,0},glide={5,4,0,15,.5,.06,0,0,0,0},
  low={4,0,0,9,.35,.05,0,0,0,0},crawl={3,2,0,8,.25,.04,0,0,0,0},
  run={5,7,0,8,.12,-.02,0,0,.24,0},
  draw={8,-22,0,40,1.35,-.08,0,0,.6,5},bite={8,31,0,11,.08,.2,0,0,.12,0},follow={8,20,0,12,.2,.3,0,0,0,0},
  rear={9,-46,0,84,1.25,-.6,0,0,.9,4},slam={9,22,0,5,-.05,.05,0,0,.35,0},lie={9,20,0,6,.02,.1,0,0,.1,0},
  roar={8,-24,0,58,1.3,-.5,0,0,1,0},breath={7,-10,0,46,1.15,.3,0,0,.9,0},
  coil={6,-8,0,36,1.1,.22,0,0,0,3},rise={10,-64,0,92,.8,.2,0,0,0,0},
  sleep={5,8,6,3,0,.1,.3,.14,0,0},gnaw={7,23,0,9,.3,.42,0,0,.4,3},
  out={10,-28,42,20,.6,0,1.1,.3,.45,0},across={10,14,-33,7,.1,.08,-.95,-.3,.7,0},past={10,-24,-46,11,.25,.1,-1.45,-.15,.3,0},
  flinch={6,-13,0,33,1.1,-.35,0,.2,.6,6},daze={6,6,0,13,.45,.42,0,0,.4,3},dead={5,6,8,4,0,.12,.5,1.2,.45,0}
}
local function mix(q,s,w) if w>0 then for j=0,9 do q[j]=q[j]+(s[j+1]-q[j])*w end end end
-- The poses that stay and the seconds until they are reached.
local slow={coil=.5,rise=.85,sleep=1.1,gnaw=.4}
-- The coil watches the middle of a ring, the tower looks around, and a wyrm that eats tears at its food.
local function hold(b,name,k,a)
  local q=b.q
  mix(q,stances[name],k)
  if name=='coil' then q[6]=q[6]+.25*sin(a*.5)*k q[3]=q[3]+1.6*sin(a)*k
  elseif name=='rise' then q[6]=q[6]+.95*sin(a*.5)*k q[2]=q[2]+4*sin(a*.5+.6)*k q[3]=q[3]+1.5*sin(a)*k q[9]=q[9]+8*cos(a*.5+.4)*k
  elseif name=='gnaw' then local c=sin(a*6)*k q[8]=q[8]+.38*c q[1]=q[1]+3*c q[7]=q[7]+.4*sin(a*3)*k q[6]=q[6]+.25*sin(a*3+.5)*k
  else q[3]=q[3]+.8*sin(a*.5)*k b.shut=k>.6 end
end
-- Write the stance of the neck for a pose. held and rise come from the rules: the pose that stays and its weight.
local function stance(b,p)
  local q=b.q
  local rest,glide=b.o.low and stances.low or stances.rest,b.o.low and stances.crawl or stances.glide
  for j=0,9 do q[j]=rest[j+1] end
  local pace=min(1,p.pace)
  mix(q,glide,pace) mix(q,stances.run,pace*b.run)
  local a=TAU*p.time
  q[3]=q[3]+.9*sin(a)*(1-pace) q[2]=q[2]+1.2*sin(a*.5)*(1-pace)
  local act,u,k=p.act,p.u or 0,p.k or 0
  b.shut,b.whip=false,0
  if (p.rise or 0)>0 then hold(b,p.held,p.rise,a) end
  -- The head of a stunned wyrm hangs and sways.
  if b.daze>0 then
    local e=ease(b.daze)
    mix(q,stances.daze,e)
    q[2],q[6],q[7]=q[2]+9*sin(a*2.5)*e,q[6]+.45*sin(a*2.5-.6)*e,q[7]+.3*sin(a*2.5-1.2)*e
  end
  if act=='roar' then
    -- The head draws back, and then the cry shakes it.
    local e=k*ease(u/.2)*ease((1-u)/.16)
    mix(q,stances.roar,e)
    q[8]=q[8]*(.25+.75*ease((u-.12)/.12))
    q[2]=q[2]+1.4*sin(u*70)*e*ease((u-.2)/.1)*ease((.88-u)/.1) q[7]=q[7]+.1*sin(u*55)*e
  elseif act=='breath' then
    local e=k*ease(u/.2)*ease((1-u)/.14)
    mix(q,stances.breath,e)
    local side=sin((min(1,max(0,(u-.28)/.6))-.5)*pi)*e*ease((u-.1)/.15)
    q[6]=q[6]+.66*side q[2]=q[2]+8*side
    q[8]=q[8]*ease((u-.2)/.08)
  elseif slow[act] then if not p.rise then hold(b,act,k,a) end
  elseif act=='flinch' then local e=k*sin(min(1,u*1.25)*pi) mix(q,stances.flinch,e) q[7]=q[7]+.3*sin(u*18)*e
  elseif act=='look' then q[6]=q[6]+.8*sin(u*TAU)*k q[3]=q[3]+8*sin(u*pi)*k
  elseif act=='shake' then q[7]=q[7]+.35*sin(u*30)*k*sin(u*pi) q[6]=q[6]+.25*sin(u*30+1)*k*sin(u*pi)
  elseif act=='yawn' then local e=k*sin(u*pi) q[8]=q[8]+e*1.05 q[5]=q[5]-.4*e q[3]=q[3]+5*e
  elseif act=='burst' then q[8]=max(q[8],k*ease(u*8)*ease((.8-u)*3)) end
  -- The three parts of a blow. Their sum is at most 1.
  local w,h,f=p.wind,p.hit,p.follow
  if act=='roar' or act=='breath' then w,h,f=0,0,0 end
  -- The head of a wyrm that stands swings around a point behind it when it turns. In a hit, it goes straight to its target.
  -- In a glide, it stays above the way of the creature while the body swings to both sides.
  b.swing=20*(1-h)*(1-pace)
  b.stretch=.84+.12*h
  if w+h+f>0 then
    local s1,s2,s3=stances.draw,stances.bite,stances.follow
    if act=='heavy' then s1,s2,s3=stances.rear,stances.slam,stances.lie
    elseif act=='sweep' then s1,s2,s3=stances.out,stances.across,stances.past end
    for j=0,9 do q[j]=q[j]*(1-w-h-f)+s1[j+1]*w+s2[j+1]*h+s3[j+1]*f end
    if act=='sweep' then
      -- The head swings through an arc in front of the body, and the tail lashes to the other side.
      q[1],b.whip=q[1]+100*w*h,1.15*h+.95*f-.7*w
    -- The bite ends at the target when the rules know its place.
    elseif b.reach and act~='heavy' then q[1]=q[1]+(b.reach-s2[2])*h end
  end
  if b.gape then q[8]=max(q[8],b.gape) end
  -- The head rears up for the last time and drops.
  if b.fall>0 then
    mix(q,stances.dead,ease(b.fall*2.6-.7))
    q[3]=q[3]+34*sin(min(1,b.fall*2)*pi) q[8]=max(q[8],.95*sin(min(1,b.fall*1.5)*pi))
  end
end

-- A point of the way at the distance u, in links behind the head. A smooth curve joins the points of the way.
local function curve(c,u)
  if u<=0 then return c[0]+(c[0]-c[1])*-u end
  if u>=N then return c[N]+(c[N]-c[N-1])*(u-N) end
  local i=floor(u)
  u=u-i
  local a,b=c[i],c[i+1]
  local l,r=i>0 and c[i-1] or a*2-b,i<N-1 and c[i+2] or b*2-a
  return a+.5*u*(b-l+u*(2*l-5*a+4*b-r+u*(3*(a-b)+r-l)))
end
local STEPS=20
local cx,cy,cz,cl=ffi.new('float[?]',STEPS+1),ffi.new('float[?]',STEPS+1),ffi.new('float[?]',STEPS+1),ffi.new('float[?]',STEPS+1)
-- Draw a curve with four control points and return its length.
local function trail(ax,ay,az,bx,by,bz,ex,ey,ez,dx,dy,dz,n)
  local l,px,py,pz=0,ax,ay,az
  cx[0],cy[0],cz[0],cl[0]=ax,ay,az,0
  for i=1,n do
    local u=i/n
    local v=1-u
    local k0,k1,k2,k3=v*v*v,3*v*v*u,3*v*u*u,u*u*u
    local x,y,z=ax*k0+bx*k1+ex*k2+dx*k3,ay*k0+by*k1+ey*k2+dy*k3,az*k0+bz*k1+ez*k2+dz*k3
    l=l+sqrt((x-px)^2+(y-py)^2+(z-pz)^2)
    cx[i],cy[i],cz[i],cl[i]=x,y,z,l
    px,py,pz=x,y,z
  end
  return l
end
-- The body falls link by link. A last jerk runs from the head to the tail, and the belly turns to the viewer.
local function collapse(b)
  local z,low=b.z,b.low
  local ux,uy,uz,tx,ty,tz=b.ux,b.uy,b.uz,b.tx,b.ty,b.tz
  for i=0,N do
    local f=max(0,min(1,b.fall*2.1-1.1*i/N))
    local e=ease(f)
    z[i]=z[i]+(low[i]-z[i])*e+sin(f*pi)*9*(1-.5*i/N)
    local l=-tx[i]-.25*tz[i]
    local ax,ay,az=ux[i]*(1-e)+(-1-tx[i]*l)*e,uy[i]*(1-e)-ty[i]*l*e,uz[i]*(1-e)+(-.25-tz[i]*l)*e
    l=1/max(.05,sqrt(ax*ax+ay*ay+az*az))
    ux[i],uy[i],uz[i]=ax*l,ay*l,az*l
  end
end
-- A living body rolls to its side, so the belly shows. flank is the side, and it stays the same until the body stands again.
-- The neck and the tip of the tail turn less than the middle, and each breath moves the belly.
local function onside(b)
  local k=ease(b.lie)
  local z,low=b.z,b.low
  local ux,uy,uz,tx,ty,tz=b.ux,b.uy,b.uz,b.tx,b.ty,b.tz
  if b.flank==0 then
    -- The back turns away from the viewer.
    local away=0
    for i=1,N do away=away+ty[i]*uz[i]-tz[i]*uy[i] end
    b.flank=away>0 and -1 or 1
  end
  for i=1,N do
    local e=k*min(1,(i-.4)/3)*min(1,.55+(N-i)/6)
    if low[i]<z[i] then z[i]=z[i]+(low[i]-z[i])*e end
    local a=b.flank*e*(1.3+.05*sin(TAU*b.time*1.4-i*.3))
    local c,q=cos(a),sin(a)
    local x,y,v,ax,ay,az=ux[i],uy[i],uz[i],tx[i],ty[i],tz[i]
    ux[i],uy[i],uz[i]=x*c+(ay*v-az*y)*q,y*c+(az*x-ax*v)*q,v*c+(ax*y-ay*x)*q
  end
end
-- Links below the ground do not show. A link just below it waits at the ground line, so the body ends in the hole.
-- The scales are longer than a link, so that link stands a little higher when the body is upright.
-- dig is 'in' when the head goes into the ground and 'out' when it comes from there. The head shows only while its nose and its horns are above it.
local raw=ffi.new('float[?]',N+1)
local function clip(b)
  local x,y,z,s,tz,gap=b.x,b.y,b.z,b.s,b.tz,b.gap
  local deep=false
  for i=0,N do raw[i],s[i]=z[i],1 if z[i]<0 then deep=true end end
  b.deep=deep
  b.head=(b.dig=='in' and tz[0]<-.4 and z[0]<9 or b.dig=='out' and z[0]<12) and 0 or 1
  if not deep then return end
  if b.head==0 and b.dig=='out' then for i=0,N do s[i]=0 end return end
  for i=0,N do
    local low=(tz[i]>0 and 1.02 or -.6)*tz[i]*gap
    if raw[i]<0 then
      local n=i>0 and raw[i-1]>=0 and i-1 or i<N and raw[i+1]>=0 and i+1
      if n then
        local u=raw[i]/(raw[i]-raw[n])
        x[i],y[i],z[i],s[i]=x[i]+(x[n]-x[i])*u,y[i]+(y[n]-y[i])*u,low,.9
      else s[i]=0 end
    elseif z[i]<low and (i>0 and raw[i-1]<0 or i<N and raw[i+1]<0) then z[i]=low end
  end
  -- A hidden link lies at the ground line too, because the skin of a sail reaches to it.
  for i=1,N do if s[i]==0 and raw[i-1]<0 and s[i-1]>0 then x[i],y[i],z[i]=x[i-1],y[i-1],0 end end
  for i=N-1,0,-1 do if s[i]==0 and raw[i+1]<0 and s[i+1]>0 then x[i],y[i],z[i]=x[i+1],y[i+1],0 end end
end
-- Turn the back x,y,z of a link with the body from the direction a to the direction b.
local function carry(x,y,z,ax,ay,az,bx,by,bz)
  local l=(x*bx+y*by+z*bz)/max(.02,1+ax*bx+ay*by+az*bz)
  return x-(ax+bx)*l,y-(ay+by)*l,z-(az+bz)*l
end
local settleBack
do
  -- The back of each link of the neck settles between the links beside it, the sky and its own last direction. So its belly is down
  -- where it lies flat, and looks to the front where it stands. vx,vy,vz is the back of the head.
  local UPWARD,FRONT,STAY=.5,.35,1.2
  local ROLL=.6              -- The largest turn of a link around itself between two pictures, in radians.
  function settleBack(b,last,fx,fy,vx,vy,vz)
    local tx,ty,tz,ux,uy,uz,ox,oy,oz=b.tx,b.ty,b.tz,b.ux,b.uy,b.uz,b.ox,b.oy,b.oz
    -- A figure without a last picture needs more rounds.
    if b.past then for i=0,last do ux[i],uy[i],uz[i]=carry(ox[i],oy[i],oz[i],b.dx[i],b.dy[i],b.dz[i],tx[i],ty[i],tz[i]) end end
    for _=1,b.past and 3 or 24 do
      for i=last,0,-1 do
        local x,y,z=tx[i],ty[i],tz[i]
        local p,q=i+1,i-1
        local ax,ay,az=carry(ux[p],uy[p],uz[p],tx[p],ty[p],tz[p],x,y,z)
        local k=.5+.5*(tx[p]*x+ty[p]*y+tz[p]*z)
        local cx,cy,cz,h=vx,vy,vz,2.5
        if i>0 then cx,cy,cz=carry(ux[q],uy[q],uz[q],tx[q],ty[q],tz[q],x,y,z) h=.5+.5*(tx[q]*x+ty[q]*y+tz[q]*z) end
        ax=ux[i]*STAY+ax*k+cx*h-fx*FRONT
        ay=uy[i]*STAY+ay*k+cy*h-fy*FRONT
        az=uz[i]*STAY+az*k+cz*h+UPWARD
        local l=ax*x+ay*y+az*z
        ax,ay,az=ax-x*l,ay-y*l,az-z*l
        l=1/max(.001,sqrt(ax*ax+ay*ay+az*az))
        ux[i],uy[i],uz[i]=ax*l,ay*l,az*l
      end
    end
    if not b.past then return end
    -- A neck that bends sharply must not turn over in one picture. A link that turned right round has no last back to compare with.
    local most,part=cos(ROLL),sin(ROLL)
    for i=0,last do
      local x,y,z=carry(ox[i],oy[i],oz[i],b.dx[i],b.dy[i],b.dz[i],tx[i],ty[i],tz[i])
      local c=x*ux[i]+y*uy[i]+z*uz[i]
      if c<most and abs(x*x+y*y+z*z-1)<.01 then
        local ax,ay,az=ux[i]-x*c,uy[i]-y*c,uz[i]-z*c
        local l=sqrt(ax*ax+ay*ay+az*az)
        if l<.05 then ax,ay,az,l=ty[i]*z-tz[i]*y,tz[i]*x-tx[i]*z,tx[i]*y-ty[i]*x,1 end
        ux[i],uy[i],uz[i]=x*most+ax/l*part,y*most+ay/l*part,z*most+az/l*part
      end
    end
  end
end
local over
do
  -- A ball with the radius q at px,py must not go through the links from first to the tail. Return its new height and the link below it.
  -- h is its height, and ground is its lowest height. The ball starts to rise before it touches a link, so it goes up on a slope.
  -- A link that is high above the ball does not touch it, and a link in the air or below the ground does not carry it.
  -- Links that cross stand on the same ground, so only the heights above the ground count.
  local function rests(b,first,px,py,h,q,ground)
    local x,y,z,r,wz,lift=b.x,b.y,b.z,b.r,b.wz,b.lift
    local top,on=-1e9,0
    for j=first,N do
      local dx,dy,D=px-x[j],py-y[j],q+r[j]
      local u=1-(dx*dx+dy*dy)/(D*D*2)
      if u>0 and z[j]<h+D and wz[j]>-2 and wz[j]<lift[j]+2 then
        local t=ground+(z[j]+D*.86-ground)*u*u
        if t>top then top,on=t,j end
      end
    end
    return max(h,top),on
  end
  -- Lay the neck on the body and on itself where it crosses them, so the head can strike at a foe beside the tail.
  -- last is the last link of the neck. The links go up one after the other, from the body to the head.
  function over(b,last,yaw,pitch)
    local x,y,z,r,low,on=b.x,b.y,b.z,b.r,b.low,b.on
    local most=z[min(N,last+1)]
    for i=last,0,-1 do
      -- At its foot, the neck goes up on a slope too.
      most=most+CLIMB+1
      local h=z[i]
      local top,j=rests(b,i+4,x[i],y[i],h,r[i],low[i])
      -- The body can lie on itself at this place, so there is a second look from the new height.
      if top>h then top,j=rests(b,i+4,x[i],y[i],top,r[i],low[i]) end
      top=min(top,most)
      if top>h then z[i]=top low[i]=max(low[i],top) end
      on[i]=j
    end
    -- The head is long, so its middle and its nose count too.
    local k=b.o.big or 1
    local ahead,down=cos(pitch)*k,-sin(pitch)*k
    for d=9,20,11 do
      local h,q=z[0]+down*d,(8-d*.2)*k
      local top,j=rests(b,4,x[0]+cos(yaw)*ahead*d,y[0]+sin(yaw)*ahead*d,h,q,q*.74)
      top=min(top,most)
      if top>h then z[0]=z[0]+top-h low[0]=max(low[0],z[0]) end
      if j>0 then on[0]=j end
    end
    -- The neck goes up over more than one link, so no gap opens between two of them.
    for i=1,last do low[i]=max(low[i],low[i-1]-CLIMB) end
    for i=last-1,0,-1 do low[i]=max(low[i],low[i+1]-CLIMB) end
    for i=0,last do z[i]=max(z[i],low[i]) end
  end
end
-- Place all links. The body lies on the way, and the neck is a curve of a fixed length from the way to the head.
local function settle(b)
  local q,x,y,z,wx,wy,wz,g,r=b.q,b.x,b.y,b.z,b.wx,b.wy,b.wz,b.g,b.r
  local gap,A=b.gap,q[0]*b.loose
  local slack=SLACK/gap*ease(A/4)
  for i=0,N do
    local u=i-slack
    x[i],y[i],z[i],b.low[i]=curve(wx,u),curve(wy,u),curve(wz,u)+r[i]*.82,b.lift[i]+r[i]*.74
  end
  if b.whip~=0 then
    -- Each link of the tail turns a little more than the one before it.
    local px,py,nx,ny=x[7],y[7],x[7],y[7]
    for i=8,N do
      local dx,dy,a=x[i]-px,y[i]-py,b.whip*(i-7)/(N-7)
      local c,s=cos(a),sin(a)
      px,py,nx,ny=x[i],y[i],nx+dx*c-dy*s,ny+dx*s+dy*c
      x[i],y[i]=nx,ny
    end
  end
  -- The direction of the way at the head.
  local tx,ty=wx[0]-wx[2],wy[0]-wy[2]
  local l=1/max(.01,sqrt(tx*tx+ty*ty))
  tx,ty=tx*l,ty*l
  local yaw=b.face
  local fx,fy=cos(yaw),sin(yaw)
  local pitch,roll=q[5],q[7]
  if A>.5 then
    local u=A-slack
    local ax,ay,az=curve(wx,u),curve(wy,u),curve(wz,u)+girth(b.o,A)*.82
    local dx,dy,dz=curve(wx,u-.3)-curve(wx,u+.3),curve(wy,u-.3)-curve(wy,u+.3),curve(wz,u-.3)-curve(wz,u+.3)
    l=1/max(.01,sqrt(dx*dx+dy*dy+dz*dz))
    dx,dy,dz=dx*l,dy*l,dz*l
    local swing=b.swing
    local hx,hy=wx[0]+b.px-tx*swing+fx*(swing+q[1])-fy*q[2],wy[0]+b.py-ty*swing+fy*(swing+q[1])+fx*q[2]
    local hz=wz[0]+q[3]
    -- A neck without slack is as stiff as a pole. So the head stays closer to the body, and only a hit stretches the neck.
    local want=A*gap
    local s=want*.33
    local far=want*b.stretch
    hz=max(az-far*.98,min(hz,az+far*.98))
    local ox,oy,oz=hx-ax,hy-ay,hz-az
    l=sqrt((far*far-oz*oz)/max(1,ox*ox+oy*oy))
    if l<1 then hx,hy=ax+ox*l,ay+oy*l end
    local side=yaw+q[6]*.6
    local ex,ey,ez=cos(side)*cos(q[4]),sin(side)*cos(q[4]),sin(q[4])
    -- Find the control points that give the neck its length.
    for _=1,9 do
      l=trail(ax,ay,az,ax+dx*s,ay+dy*s,az+dz*s,hx-ex*s,hy-ey*s,hz-ez*s,hx,hy,hz,8)
      s=max(want*.1,min(want*.95,s+(want-l)*.62))
    end
    l=trail(ax,ay,az,ax+dx*s,ay+dy*s,az+dz*s,hx-ex*s,hy-ey*s,hz-ez*s,hx,hy,hz,STEPS)
    local j=0
    for i=min(N,floor(A)),0,-1 do
      local at=(A-i)/A*l
      while j<STEPS-1 and cl[j+1]<at do j=j+1 end
      local v=(at-cl[j])/max(.001,cl[j+1]-cl[j])
      local side=q[9]*sin(TAU*i/A)
      x[i],y[i],z[i]=cx[j]+(cx[j+1]-cx[j])*v-fy*side,cy[j]+(cy[j+1]-cy[j])*v+fx*side,max(cz[j]+(cz[j+1]-cz[j])*v,r[i]*.7)
    end
    yaw=yaw+q[6]
    for i=0,floor(A) do b.low[i]=r[i]*.74 end
    over(b,min(N,floor(A)),yaw,pitch)
  else
    -- The whole body is on the way, so the head looks along it.
    local dx,dy,dz=x[0]-x[1],y[0]-y[1],z[0]-z[1]
    yaw,pitch=atan2(dy,dx),-atan2(dz,max(.01,sqrt(dx*dx+dy*dy)))
  end
  b.yaw,b.pitch,b.roll,b.jaw,b.A=yaw,pitch+(b.o.tilt or 0),roll,q[8],A
  -- The frame of each link. The back turns with the body from the tail to the head and does not twist.
  local tx,ty,tz,ux,uy,uz=b.tx,b.ty,b.tz,b.ux,b.uy,b.uz
  local px,py,pz,ex,ey,ez=0,0,1
  for i=N,0,-1 do
    local p,n=max(0,i-1),min(N,i+1)
    local dx,dy,dz=x[p]-x[n],y[p]-y[n],z[p]+g[p]-z[n]-g[n]
    local l=1/max(.01,sqrt(dx*dx+dy*dy+dz*dz))
    dx,dy,dz=dx*l,dy*l,dz*l
    -- The back makes the same turn as the body between two links. A bend can be sharper than a right angle.
    if ex then px,py,pz=carry(px,py,pz,ex,ey,ez,dx,dy,dz) end
    if i>=A then pz=pz+.6 end
    l=px*dx+py*dy+pz*dz
    px,py,pz=px-dx*l,py-dy*l,pz-dz*l
    l=1/max(.001,sqrt(px*px+py*py+pz*pz))
    px,py,pz=px*l,py*l,pz*l
    tx[i],ty[i],tz[i],ux[i],uy[i],uz[i],ex,ey,ez=dx,dy,dz,px,py,pz,dx,dy,dz
  end
  -- Turn the neck so that its back meets the back of the head.
  if A>1 then
    local cy,sy,cp,sp,cr,sr=cos(yaw),sin(yaw),cos(pitch),sin(pitch),cos(roll),sin(roll)
    settleBack(b,min(N-1,floor(A)),fx,fy,carry(cy*sp*cr+sy*sr,sy*sp*cr-cy*sr,cp*cr,cy*cp,sy*cp,-sp,tx[0],ty[0],tz[0]))
  end
  if not b.alone then
    b.past=true
    for i=0,N do b.dx[i],b.dy[i],b.dz[i],b.ox[i],b.oy[i],b.oz[i]=tx[i],ty[i],tz[i],ux[i],uy[i],uz[i] end
  end
  if b.lie>0 then onside(b) else b.flank=0 end
  if b.fall>0 then collapse(b) end
  clip(b)
end

-- Plan ----------------------------------------------------------------------------
-- Each link has a node with its x axis toward the head and its z axis toward the back.
-- FEEL holds four nodes for each whisker or feeler. LEG holds a knee and a foot for each leg.
-- BACK has the same place as LINK, so the spikes can hide before the link does. SOFT and the node behind it move to the link that is weak.
local LINK,SKULL,JAW,MAW,LID,HAIR,FEEL,PINCER,EAR,LEG,SOFT,BACK=1,18,19,20,21,22,25,33,35,37,157,160
-- The first link of each part and the last link of the last one. A part ends with the link that starts the next part.
local CUTS={0,3,6,9,12,N}
local PARTS=#CUTS-1
local M,kit,Rig,limb,ball,egg,tri,quad,dot,bond,joint,spot,stretch,Z,NODE
local ink,bone=0x1a1026,0xf1e6c8
local LAP=104              -- One bend to the left and one to the right, in pixels along the body.
local SWING=1.2            -- The largest turn of a bend.
local WILD=.2              -- In a run, each bend is larger by this part.
-- The speeds at which the run begins and is complete, in pixels per second for a wyrm of size 1.
local SLOW,FAST=26,44
-- The ground that a figure without rules covers in one lap of a glide and of a run, and the most laps in one second.
local PATH,DASH,LAPS=LAP*.67,LAP*.545,2.4
-- Place a node from its place, its forward direction and its up direction.
local function frame(n,x,y,z,ax,ay,az,ux,uy,uz)
  local bx,by,bz=uy*az-uz*ay,uz*ax-ux*az,ux*ay-uy*ax
  local m,q=NODE+n*12,NODE
  for i=0,8,4 do
    local a,b,c=q[i],q[i+1],q[i+2]
    m[i],m[i+1],m[i+2],m[i+3]=a*ax+b*ay+c*az,a*bx+b*by+c*bz,a*ux+b*uy+c*uz,a*x+b*y+c*z+q[i+3]
  end
end
-- A crystal with three flat sides in the colours c. It starts at x,y,z and ends at the distance l along dx,dy,dz.
local function shard(s,x,y,z,dx,dy,dz,l,w,c)
  local k=1/sqrt(dx*dx+dy*dy+dz*dz)
  dx,dy,dz=dx*k,dy*k,dz*k
  local ax,ay=dy,-dx
  k=sqrt(ax*ax+ay*ay)
  if k<.01 then ax,ay,k=0,1,1 end
  ax,ay=ax/k,ay/k
  local bx,by,bz=ay*dz,-ax*dz,ax*dy-ay*dx
  local tip={x+dx*l,y+dy*l,z+dz*l}
  local function p(a) local u,v=cos(a)*w,sin(a)*w return {x+ax*u+bx*v,y+ay*u+by*v,z+bz*v} end
  -- The three sides share one number, so no ink line runs between them. Each side has its own shade.
  local n=s.n
  for i=0,2 do s.n=n tri(s,p(i*TAU/3+.5),p((i+1)*TAU/3+.5),tip,c[i+1],0,true) end
end
-- Return shape functions that multiply each number by h, the size of a head.
local function scaled(s,h,thin)
  return function(x,y,z,a,b,d,r,q,c,g) limb(s,x*h,y*h,z*h,a*h,b*h,d*h,r*h,q*h,c,g) end,
    function(x,y,z,a,b,d,c,g) egg(s,x*h,y*h,z*h,a*h,b*h,d*h,c,g) end,
    function(x,y,z,r,c,g) ball(s,x*h,y*h,z*h,r*h,c,g) end,
    function(x,y,z,c,b,w,q) dot(s,x*h,y*h,z*h,c,b,w,q) end,
    function(a,b,d,c) local function v(q) return {q[1]*h,q[2]*h,q[3]*h,q[4]} end tri(s,v(a),v(b),v(d),c,0,thin) end
end

-- Heads. The node SKULL lies at the end of the neck, and x points to the nose.
local heads={}
local function eyes(s,o,h,x,y,z,r)
  s.node=LID
  for d=-1,1,2 do
    ball(s,x*h,d*y*h,z*h,r*h,o.eye or 0xffb02a,true)
    dot(s,(x+.9)*h,d*(y+.5*r)*h,(z+.2)*h,ink,1.6,1,2)
  end
end
-- A light between the open jaws before a breath. Each wyrm has its own colour.
local function maw(s,o,x,z,r) s.node=MAW ball(s,x,0,z,r,o.glow or o.eye or 0xffb02a,true) ball(s,x+r*.5,0,z+r*.35,r*.66,0xffffff,true) end
-- A broad skull with a heavy brow, a crest and horns that sweep back.
function heads.wyrm(s,o,h)
  local c,c2,horn,spike=o.c,o.c2 or o.c,o.horn or bone,o.spike or o.horn or bone
  local L,E,B,D,T=scaled(s,h)
  s.node=SKULL
  E(2.5,0,1.4,6.8,5.6,4.6,c) L(6,0,1,15,0,-.4,4.4,2.9,c) E(14.6,0,.8,2.7,2.8,2,c2)
  E(8,0,-2.2,6.5,3,1.4,0x5a1422)
  for d=-1,1,2 do
    L(13.6,d*2,-1.6,14.2,d*2.2,-6,.95,.2,bone) L(10.6,d*3,-2,10.8,d*3.1,-4.4,.7,.15,bone) L(7.8,d*3.4,-2,8,d*3.5,-4,.6,.15,bone)
    if o.helm then
      -- A helmet with a guard on each cheek and a golden rim.
      E(3.4,d*5,-1.2,4.4,1.5,4.2,o.helm) L(1,d*4.8,3.6,10.4,d*3.6,3,1.3,1,o.trim)
      L(-1,d*4.6,4.4,-4,d*10,7,2.1,1.6,horn) L(-4,d*10,7,1.5,d*13.4,12.4,1.6,.25,horn)
    else
      L(1.5,d*3.6,4.8,11,d*3.1,3.2,2,1,c2) E(.5,d*4.9,-.8,4.2,1.7,3.6,c2)
      -- The horn of an old wyrm can be broken.
      if o.ram then
        -- A horn that curls around, as on a ram.
        local a={{0,3.4,4.6,2.3},{-4.6,6.4,7.2,2.2},{-8.4,8.8,5.4,1.9},{-9.4,10.6,.6,1.6},{-6.2,11.6,-3.4,1.1},{-1.4,12,-3.8,.25}}
        for i=1,5 do local p,q=a[i],a[i+1] L(p[1],d*p[2],p[3],q[1],d*q[2],q[3],p[4],q[4],horn) end
      elseif o.broken and d>0 then
        L(0,d*3.6,4.8,-4.6,d*5.4,7.6,2,1.8,horn) L(-4.8,d*4.6,8.2,-8,d*5.6,10.4,.9,.15,horn) L(-4.6,d*6.6,7.2,-7,d*8,8,.8,.15,horn)
      else L(0,d*3.6,4.8,-8,d*6.6,9.6,2,1.4,horn) L(-8,d*6.6,9.6,-17,d*7,10.4,1.4,.25,horn) end
      if not o.ram then L(-1.5,d*5.2,.8,-10,d*8.8,2.2,1.4,.25,horn) end
      if o.crown then L(-.5,d*5,-2.6,-7,d*9.4,-4,1.2,.2,horn) L(3,d*2.6,5.6,-1.4,d*4.2,11,1.1,.2,horn) end
    end
  end
  if o.helm then
    E(1.4,0,2.8,6.8,5.7,4.7,o.helm) L(8.4,0,5.4,14.4,0,2.8,1.5,1.1,o.helm) L(-4.6,0,6.6,8.6,0,6.2,1.1,1.2,o.trim)
    D(8.6,0,6.6,o.eye,3,2,2)
  else L(3.5,0,5.4,-3,0,9.6,1.4,.3,spike) L(-1.5,0,4.8,-9,0,8.4,1.4,.3,spike) end
  eyes(s,o,h,8.4,3.9,1.7,1.5)
  s.node=JAW
  L(0,0,-.6,11.5,0,-1,3.4,2.1,c) E(5,0,-1.7,6,2.5,1.5,o.belly or c)
  L(1,0,1.2,10,0,1.8,1.4,.7,0xd0455a)
  for d=-1,1,2 do L(10.8,d*1.7,0,11.2,d*1.9,3.4,.8,.2,bone) end
  if o.beard then for i=0,2 do L(8-i*3,0,-2.8,6.5-i*3.6,0,-7+i*.9,1.1,.2,o.beard) end else L(6,0,-2.6,2.5,0,-6.4,1.1,.25,spike) end
  -- Pale wood hangs between the teeth of a wyrm that eats a root.
  if o.chew then L(12,-5.6,.2,10.6,6.4,.8,1,.7,o.chew) L(9.8,5,.8,12.6,9.4,2.8,.6,.2,o.chew) L(9,-4.6,.4,7.4,-9,-2,.7,.2,o.chew) end
  maw(s,o,12.4*h,-4.3*h,2.7*h)
end
-- A blunt end without eyes. The round mouth is a ring of muscle with a crown of hooked teeth and a second row inside.
function heads.blind(s,o,h)
  local c,c2=o.c,o.c2 or o.c
  local L,E,B,D=scaled(s,h)
  s.node=SKULL
  L(-5,0,0,-3.2,0,0,6.9,7,c) L(-3.4,0,0,-2.6,0,0,7.7,7.7,c2)
  s.node=JAW
  E(2.6,0,0,1.8,6.6,6.6,o.lip) E(3.7,0,0,1.5,4.6,4.6,0x4a0c1a) E(4.6,0,0,1.2,2.5,2.5,0x14060c)
  for i=0,8 do local a=i*TAU/9 E(1.6,cos(a)*6.9,sin(a)*6.9,3.6,2.6,2.6,i%3==0 and c2 or c) end
  for i=0,8 do
    local a=(i+.5)*TAU/9
    local y,z=cos(a),sin(a)
    L(3,y*7,z*7,8,y*7.6,z*7.6,1.3,.95,bone) L(8,y*7.6,z*7.6,11.6,y*5,z*5,.95,.15,bone)
  end
  for i=0,6 do local a=i*TAU/7 L(3.6,cos(a)*5,sin(a)*5,6.2,cos(a)*2.9,sin(a)*2.9,.95,.12,0xe8d8b0) end
  maw(s,o,6.4*h,0,3.4*h)
end
-- A long muzzle with a round nose, antlers, whiskers and a mane, as on the dragons of the rivers in the east.
function heads.long(s,o,h)
  local c,c2,hair,hair2=o.c,o.c2 or o.c,o.mane,o.mane2 or o.mane
  local horn=o.horn or bone
  local L,E,B,D=scaled(s,h)
  s.node=SKULL
  E(1.6,0,1.4,5.8,4.6,4.3,c) L(5,0,.5,13,0,-.4,3.7,2.7,c)
  E(8,0,-2,6,2.6,1.2,0x5a1422)
  for d=-1,1,2 do
    B(14.4,d*1.5,.9,1.6,c2) L(6,d*2.9,-1.4,13.6,d*2.1,-1.6,.9,.8,o.belly)
    L(12.6,d*1.9,-1.8,13,d*2.1,-5,.75,.15,bone)
    L(8.4,d*2.8,3.9,1.4,d*5.4,6.4,1.5,.3,hair)
    L(1,d*2.4,5,-4,d*5,11,1.15,.9,horn) L(-4,d*5,11,-10.6,d*6.4,14.4,.9,.2,horn)
    L(-3,d*4.6,10,1.6,d*7.4,14.6,.85,.2,horn)
    L(-.5,d*4.6,2.6,-6,d*8.6,4.6,1.7,.3,c)
  end
  eyes(s,o,h,7.2,3.3,2.2,1.4)
  -- The mane has three nodes that swing one after the other.
  for i=0,2 do
    s.node=HAIR+i
    local r=2.3-i*.3
    for d=-1,1,2 do L(1,d*(3.6-i*.4),-1.6+i*2.4,-8-i,d*(7-i*1.4),-3+i*3.6,r,.2,(i+(d+1)/2)%2==0 and hair or hair2) end
  end
  s.node=HAIR+2 L(1,0,4.6,-10,0,9,2.2,.2,hair)
  s.node=JAW
  L(0,0,-.6,10,0,-.8,2.9,1.9,c) E(4.6,0,-1.4,5.4,2.2,1.3,o.belly)
  L(1,0,1.2,9,0,1.6,1.3,.7,0xe0556a)
  L(8,0,-2.2,5.4,0,-8.4,1.5,.2,hair) L(6,0,-2.4,1.4,0,-7.4,1.4,.2,hair2)
  for d=0,1 do
    bond(s,SKULL,13*h,(1-2*d)*2.6*h,-.6*h,FEEL+d*4,0,0,0,.75*h,.65*h,hair)
    for i=0,2 do bond(s,FEEL+d*4+i,0,0,0,FEEL+d*4+i+1,0,0,0,(.65-i*.13)*h,(.52-i*.13)*h,hair) end
  end
  maw(s,o,11.4*h,-3.8*h,2.3*h)
end
-- A flat shield with three furrows, two long feelers and a pair of poison pincers.
function heads.centipede(s,o,h)
  local c,c2,claw=o.shell,o.shell2,o.claw
  local L,E,B,D=scaled(s,h)
  s.node=SKULL
  E(2.4,0,.6,6.6,7.4,3.4,c) E(8.6,0,-.2,3.2,5,2.2,c2) L(-3.4,0,3.1,8.4,0,2.3,.8,.7,c2)
  for d=-1,1,2 do L(-2.4,d*3.4,2.9,8.6,d*3,1.7,.7,.6,c2) L(9.6,d*1.6,-1.8,12.6,d*.7,-2.6,.9,.3,claw) D(10.6,d*2,1.4,o.eye,2) end
  eyes(s,o,h,7.4,4.6,1.6,1.4)
  for i=0,1 do
    local d,n=1-2*i,PINCER+i
    bond(s,SKULL,1.5*h,d*5.4*h,-1.4*h,n,0,0,0,2.7*h,2.4*h,c2)
    s.node=n
    L(0,0,0,6.8,d*2.4,-.4,2.5,1.8,o.fang) L(6.8,d*2.4,-.4,13,-d*2.8,-.8,1.8,.2,claw)
    bond(s,SKULL,8.6*h,d*2.2*h,1.2*h,FEEL+i*4,0,0,0,.95*h,.85*h,o.limb)
    for k=0,2 do bond(s,FEEL+i*4+k,0,0,0,FEEL+i*4+k+1,0,0,0,(.85-k*.17)*h,(.68-k*.17)*h,k==2 and o.limb2 or o.limb) end
  end
  maw(s,o,13.4*h,-1.4*h,2.2*h)
end
-- Long jaws, fins like fans at the ears and a crest of skin.
function heads.sea(s,o,h)
  local c,c2,fin,fin2=o.c,o.c2 or o.c,o.fin,o.fin2 or o.fin
  local L,E,B,D,T=scaled(s,h,o.thin)
  s.node=SKULL
  E(2,0,1.2,6.6,5,4.3,c) L(6,0,.8,17,0,-.6,3.9,2.1,c) E(16.6,0,.2,2.2,2.3,1.7,c2)
  E(9,0,-1.9,7.5,2.7,1.2,0x5a1422)
  for d=-1,1,2 do
    L(2,d*3.2,4.4,11.6,d*2.6,2.6,1.6,.8,c2)
    for i=0,2 do L(15.4-i*3.2,d*(1.9+i*.45),-1.8,15.6-i*3.2,d*(2+i*.45),i==0 and -5.6 or -4.2,.7,.12,bone) end
  end
  -- The crest.
  local a={{5,0,4.6},{-.5,0,4.6},{-5.4,0,3}} local b={{2.4,0,12.6},{-5.6,0,14.4},{-13,0,10}}
  for i=1,3 do L(a[i][1],0,a[i][3],b[i][1],0,b[i][3],.75,.2,fin2) end
  for i=1,2 do T(a[i],b[i],b[i+1],i==1 and fin or fin2) T(a[i],b[i+1],a[i+1],i==1 and fin or fin2) end
  for i=0,1 do
    local d=1-2*i
    s.node=EAR+i
    local t={{-7.6,d*6.4,8.6},{-11.6,d*7,2.6},{-9.6,d*4.6,-3.6}}
    for k=1,3 do L(0,0,(2-k)*1.2,t[k][1],t[k][2],t[k][3],.8,.2,c2) end
    for k=1,2 do T({0,0,(2-k)*1.2},t[k],t[k+1],k==1 and fin or fin2) end
  end
  eyes(s,o,h,8.2,3.6,1.5,1.55)
  s.node=JAW
  L(0,0,-.6,13.4,0,-1,3,1.7,c) E(5.6,0,-1.6,7,2.2,1.4,o.belly)
  L(1,0,1.2,11,0,1.6,1.2,.6,0xd0455a)
  for d=-1,1,2 do L(12.6,d*1.5,0,12.8,d*1.6,3,.7,.12,bone) end
  for i=0,1 do L(10-i*4,0,-2.4,6-i*4.4,0,-7,.8,.15,fin2) end
  maw(s,o,14.4*h,-4*h,2.4*h)
end

-- Backs. Each function adds the shapes on top of one link.
local backs={}
-- How high the back rises at a link, from 0 to 1. It is highest behind the neck and low at both ends.
local function crest(i) local u=i/N return min(1,(u+.12)*4)*(1-u*.72) end
-- One tall crystal, and a small one beside it on each second link.
function backs.shard(s,o,i,r,g)
  local k=crest(i)
  local side=(i%2-.5)*2
  shard(s,-g*.05,side*r*.12,r*.6,-.5,side*.2,1,5+11*k,1+2.1*k,o.ice)
  if i%2==0 and i>2 and i<13 then shard(s,-g*.45,-side*r*.45,r*.5,-.7,-side*.75,1,3+6*k,.8+1.2*k,o.ice) end
end
function backs.spike(s,o,i,r,g)
  local k=crest(i)*(i%2==0 and 1 or .7)
  limb(s,g*.1,0,r*.75,-g*.2,0,r+4.5*k,1+1.4*k,.7+.8*k,o.spike or bone) limb(s,-g*.2,0,r+4.5*k,-g*(.4+.4*k),0,r+1+8.5*k,.7+.8*k,.15,o.spike or bone)
end
-- A sail of skin between thin spines. The skin reaches to the next link. Thin skin lets the light through, so it has no dark side.
function backs.sail(s,o,i,r,g)
  local function high(j) return girth(o,j)+2+(o.high or 9)*crest(j) end
  local h=high(i)
  limb(s,g*.1,0,r*.7,-g*.3,0,h+1.2,.8,.2,o.fin2)
  if i<N-1 and i<s.to then
    local q=girth(o,i+1)
    local a,b,d,e={g*.1,0,r*.7},{-g*.3,0,h},{-g*.3,0,high(i+1),BACK+i+1},{g*.1,0,q*.7,BACK+i+1}
    local c=i%2==0 and o.fin or o.fin3 or o.fin
    -- A cut in the edge gives the skin the form of a fin.
    tri(s,a,b,{g*.35,0,h*.66,BACK+i+1},c,0,o.thin) tri(s,a,{g*.35,0,h*.66,BACK+i+1},e,c,0,o.thin) if i>=5 then tri(s,{g*.35,0,h*.66,BACK+i+1},d,e,c,0,o.thin) end
  end
end
-- Tufts of hair.
function backs.mane(s,o,i,r,g)
  local k=.45+.75*crest(i)
  limb(s,g*.2,0,r*.7,-g*.75,0,r+5.5*k,1.9*k+.3,.2,i%2==0 and o.mane or o.mane2) limb(s,-g*.2,0,r*.75,-g*.95,0,r+2.4*k,1.7*k+.3,.2,i%2==0 and o.mane2 or o.mane)
end
-- Ragged thorns that lean to both sides, with a pale bone of the spine below them.
function backs.thorn(s,o,i,r,g)
  local k,d=crest(i),i%2==0 and 1 or -1
  egg(s,0,0,r*.92,g*.34,r*.34,r*.3,o.spike)
  limb(s,-g*.1,0,r*.9,-g*.35,d*(1+2.4*k),r+2+7.5*k,.8+k,.15,o.spike)
  if i%3~=1 then limb(s,-g*.4,-d*r*.4,r*.7,-g*.85,-d*(r*.5+2.6*k),r+4*k,.6+.7*k,.15,o.spike) end
end
-- A low ridge, and lights like stars on the back and on both flanks. Each third star is large.
function backs.star(s,o,i,r,g)
  local k=crest(i)
  limb(s,g*.3,0,r*.86,-g*.7,0,r+.8+3.4*k,.8+.8*k,.2,o.spike)
  local colours=o.stars
  for d=-1,1,2 do
    local q=(i*.618+d*.21)%1
    local a,x=d*(.75+.75*q),((i*.37+d*.3)%1-.5)*g*.9
    local y,z=sin(a)*r*1.12,cos(a)*r*1.1
    local c=colours[(i*2+d)%3+1]
    if (i+d)%3==0 then ball(s,x,y,z,1,c,true) else dot(s,x,y,z,c,2.4,2,2) end
  end
  dot(s,g*.6*((i*.7)%1-.5),(i%2-.5)*r*.8,r*.98,colours[i%3+1],2.4,2,2) dot(s,-g*.4*((i*.3)%1),(.5-i%2)*r*1.4,r*.66,colours[(i+1)%3+1],2.4,1,1)
end
function backs.none() end

-- Skins. Each function adds the body of one link.
local skins={}
-- Belly plates, a row of scales along the back and a row on each side that lies half a link behind it.
function skins.scale(s,o,i,r,g)
  egg(s,0,0,-r*.34,g*.6,r*.84,r*.7,o.belly or o.c)
  local k=min(1,r/5)
  if i>0 and i<N then for d=-1,1,2 do egg(s,-g*.45*k,d*r*.5,r*.02,g*.62,r*.56,r*.72,o.c) end end
  -- A band of another colour can lie across the back at each third link.
  egg(s,-g*.08,0,r*.42,g*.66,r*.72,r*.62,o.band and i%3==1 and o.band or o.c2 or o.c)
end
-- Soft rings.
function skins.ring(s,o,i,r,g)
  if i==0 then return end
  -- Long eggs would look like beads on the thin tail, so it has cones with two rings.
  if r<4.4 then
    limb(s,g*.6,0,0,-g*.5,0,0,girth(o,i-.6),girth(o,i+.5),o.c)
    egg(s,g*.22,0,0,1.6,girth(o,i-.22)*1.1,girth(o,i-.22)*1.08,o.c2) egg(s,-g*.28,0,0,1.5,girth(o,i+.28)*1.12,girth(o,i+.28)*1.1,o.c2)
    return
  end
  egg(s,g*.2,0,0,g*.34,r*1.02,r,o.c) egg(s,-g*.28,0,0,g*.36,r*1.06,r*1.04,o.c2)
  egg(s,0,0,-r*.36,g*.58,r*.82,r*.72,o.belly)
  if i>1 then for d=-1,1,2 do ball(s,-g*.28,d*r*.66,r*.74,r*.17,o.c3) end end
end
-- Two broad hard plates over a dark body.
function skins.plate(s,o,i,r,g)
  -- The first link shows at the back of the head when the neck bends, so it has the colour of the head.
  egg(s,0,0,-r*.2,g*.74,r*.92,r*.64,i==0 and o.shell or o.belly)
  if i==0 then return end
  egg(s,g*.2,0,r*.14,g*.32,r*1.24,r*.8,o.c) egg(s,-g*.3,0,r*.16,g*.34,r*1.3,r*.84,o.c2)
end

-- Ends of the tail.
local tails={}
function tails.point(s,o,r) limb(s,0,0,0,-14,0,0,r*1.1,.25,o.c2 or o.c) end
function tails.shard(s,o,r) limb(s,0,0,0,-6,0,0,r*1.1,.8,o.c2) shard(s,-3,0,0,-1,0,.5,13,2.2,o.ice) shard(s,-3,0,0,-1,.55,-.05,9,1.6,o.ice) shard(s,-3,0,0,-1,-.55,-.05,9,1.6,o.ice) end
-- A flat blade like the head of an arrow, with a ridge in the middle.
function tails.blade(s,o,r)
  local c=o.spike or bone
  limb(s,0,0,0,-8,0,0,r*1.1,.9,o.c2 or o.c)
  local n=s.n
  for d=-1,1,2 do s.n=n tri(s,{-8.5,0,.5},{-5,d*5.4,.2},{-20,0,.2},c) end
  limb(s,-6,0,.6,-17,0,.4,1.3,.3,c)
end
function tails.fluke(s,o,r)
  limb(s,0,0,0,-7,0,0,r*1.1,.8,o.c2)
  for d=-1,1,2 do
    limb(s,-4,0,0,-15,d*8.6,1.4,.9,.2,o.fin2)
    tri(s,{-4,0,.2},{-15,d*8.6,1.4},{-11,d*2.4,.6},o.fin,0,o.thin) tri(s,{-4,0,.2},{-11,d*2.4,.6},{-12,0,.6},o.fin3 or o.fin,0,o.thin)
  end
end
function tails.tuft(s,o,r)
  limb(s,0,0,0,-5,0,0,r*1.2,1,o.c)
  for i=-2,2 do limb(s,-3,i*.5,.4,-13+math.abs(i)*2,i*3.1,2.4-math.abs(i),1.8,.2,i%2==0 and o.mane or o.mane2) end
end
-- A star with six rays hangs at the end.
function tails.star(s,o,r)
  limb(s,0,0,0,-12,0,1.5,r*1.1,.5,o.c2)
  local n,c=s.n,o.stars[2]
  for i=0,5 do
    local a=i*TAU/6+.5
    s.n=n limb(s,-14.4,0,2.4,-14.4+cos(a)*1.2,cos(a*2)*2,2.4+sin(a)*6.4,1,.1,c,true)
  end
  ball(s,-14.4,0,2.4,1.9,o.stars[1],true)
end
-- The last pair of legs of a centipede drags behind the body.
function tails.legs(s,o,r) for d=-1,1,2 do limb(s,-1,d*r*.7,0,-9,d*(r+3.4),.6,1.5,1.1,o.limb) limb(s,-9,d*(r+3.4),.6,-19,d*(r+1.6),-r*.6,1.1,.3,o.limb) ball(s,-19,d*(r+1.6),-r*.6,1,o.glow,true) end end

-- Legs -------------------------------------------------------------------------------
-- Four short legs stand at these links.
local pairsAt={[0]=5,11}
local function legged(o) return o.legs and o.legs~='none' end
local function legs(s,o,i,g)
  local r=girth(o,i)
  if o.legs=='many' then
    -- Two pairs on each link. The first link carries the pincers.
    if i==0 or i==N then return end
    for q=i==1 and 1 or 0,1 do for d=0,1 do
      local n=LEG+(i-1)*8+q*4+d*2
      bond(s,LINK+i,g*(.22-q*.5),(1-2*d)*r*.8,-r*.1,n,0,0,0,1.5,1.3,o.limb) bond(s,n,0,0,0,n+1,0,0,0,1.3,.6,q==0 and o.limb or o.limb2)
      if q==0 then s.node=n+1 ball(s,0,0,0,.95,o.glow,true) end
    end end
  else
    local pair=i==pairsAt[0] and 0 or i==pairsAt[1] and 1
    if not pair then return end
    for d=0,1 do
      local n=LEG+(pair*2+d)*3
      local y=1-2*d
      bond(s,LINK+i,0,y*r*.62,r*.05,n,0,0,0,r*.52,r*.36,o.c2 or o.c) bond(s,n,0,0,0,n+1,0,0,0,r*.36,r*.26,o.c)
      s.node=n+1
      egg(s,1,0,-.2,2.6,2,1.2,o.c)
      for k=-1,1 do limb(s,2.4,k*1.5,-.3,5.2,k*2.4,-1.1,.8,.2,o.claw or bone) end
    end
  end
end
local function build(s,o)
  local m=s.m
  m.size,m.leg,m.stride=o.k or 1,1,{PATH,DASH,SLOW,FAST,LAPS}
  -- The figure of the rules has no shapes, because the scene draws the parts.
  if o.core then return end
  local from,to=0,N
  -- The scene uses the measures of a part for the margin of the view.
  if o.part then from,to,s.tall,s.wide=CUTS[o.part],CUTS[o.part+1],22*m.size,22*m.size
  else
    s.parts={}
    for i=1,PARTS do s.parts[i]=M.look('wyrm',setmetatable({part=i},{__index=o})) end
    s.core=M.look('wyrm',setmetatable({core=true},{__index=o}))
    s.core.whole=s
  end
  s.from,s.to=from,to
  local g=o.gap or GAP
  for i=from,to do
    local r=girth(o,i)
    s.node=LINK+i
    skins[o.skin or 'scale'](s,o,i,r,g)
    if i>0 and i<N then s.node=BACK+i backs[o.back or 'spike'](s,o,i,r,g) s.node=LINK+i end
    -- Coins stick to the flanks of a wyrm that sleeps on gold. A glint or a small coin lies beside each one.
    if o.gold and i>0 and i<12 then for d=-1,1,2 do
      local a,x=.9+.85*((i*.618+d*.2)%1),((i*.37+d*.3)%1-.5)*g*.8
      local y,z=d*sin(a)*r*1.02,-cos(a)*r*.86
      egg(s,x,y,z,1.7,.7,1.5,o.gold)
      if (i+(d+1)/2)%2==0 then dot(s,x+.4,y,z+.6,0xfff4b8,2.6,1,1) else dot(s,x-g*.45,d*sin(a-.5)*r*1.04,-cos(a-.5)*r*.95,o.gold,2.4,2,1) end
    end end
    if legged(o) and (i>from or i==0) then legs(s,o,i,g) end
  end
  -- The weak place is a band of bare skin with a crack that glows. It hides until the rules name its link.
  local r,hot=o.thick or 7,o.crack or 0xffe48a
  s.node=SOFT
  egg(s,0,0,0,g*.5,r*1.14,r*1.1,o.soft or 0xe0685c)
  s.node=SOFT+1
  limb(s,-g*.2,-r*1.2,-r*.24,g*.18,-r*.84,r*.98,r*.08,r*.19,hot,true) limb(s,g*.18,-r*.84,r*.98,-g*.2,r*.62,r*1.12,r*.19,r*.19,hot,true)
  limb(s,-g*.2,r*.62,r*1.12,g*.16,r*1.22,-r*.05,r*.19,r*.08,hot,true)
  if from==0 then heads[o.head or 'wyrm'](s,o,o.big or 1) end
  if to==N then s.node=LINK+N tails[o.tail or 'point'](s,o,girth(o,N)) end
end

-- Place the four nodes of a whisker or a feeler. Each one swings a little after the one before it.
local function feeler(o,b,i,h)
  local d,a=1-2*i,TAU*b.time
  local long=o.head=='long'
  for k=0,3 do
    local v=k+1
    if long then
      -- A whisker streams back and waves.
      local w=sin(a*2-k*.9+i)*(.6+k*.55)
      spot(FEEL+i*4+k,SKULL,(13.5-v*v*1.15-v*1.2)*h,d*(3.4+v*2.2+w*.5)*h,(-1.2-v*.9+w)*h)
    else
      -- A feeler arches forward and taps the ground.
      local w=sin(a*3-k*.7+i*2.6)*(.4+k*.7)
      spot(FEEL+i*4+k,SKULL,(9+v*3.9-k*k*.35)*h,d*(2.2+v*2.5+k*k*.5+w)*h,(1.8+v*3-k*k*1.15+w)*h)
    end
  end
end
-- Place the knee and the foot of a leg on a link. x is the foot in front of the link, y beside it and lift above the ground.
-- The legs of a dead body fold over the belly.
local function leg(n,i,b,x0,x,y,lift,r,arch)
  local f=max(b.fall>0 and ease(b.fall*2.1-1.1*i/N) or 0,ease(b.lie)*.45)
  local low=lift-min(r+2.5,b.z[i])
  low,arch=low-(r+3.5+low)*f,arch-(arch+r*1.1)*f
  x,y=x0+(x-x0)*(1-.7*f),y*(1-.62*f)
  spot(n+1,LINK+i,x,y,low)
  spot(n,LINK+i,x0+(x-x0)*.35,y*(.72+.9*f),low*.3*(1-f)+arch)
  Z[n],Z[n+1]=b.s[i],b.s[i]
end
-- The part of a step: the place of the foot from 1 to -1, and its height.
local function stride(u) u=u-floor(u) if u<.6 then return 1-u/.3,0 end u=(u-.6)/.4 return -cos(u*pi),sin(u*pi) end
-- The foot of a centipede at the link i: its place in front of the link and beside it, its height above the ground, and the bend of the knee.
-- q is the pair and d the side. The feet on both sides move against each other, and a wave runs along the legs.
local function foot(b,i,q,d)
  local f,h=stride(b.step*6-(i*2+q)*.14+d*.5)
  return b.gap*(.22-q*.5)+f*3*b.pace+(7-i)*.4,(1-2*d)*(b.r[i]*1.1+7.8*(1-i/N*.35)),h*3*b.pace+.5,b.r[i]*.42+h*b.pace*1.4
end
-- Place the nodes of a look from the state of a body.
local function place(s,b)
  local o,x,y,z,g=s.o,b.x,b.y,b.z,b.g
  for i=s.from,s.to do
    frame(LINK+i,x[i],y[i],z[i]+g[i],b.tx[i],b.ty[i],b.tz[i],b.ux[i],b.uy[i],b.uz[i])
    Z[LINK+i]=b.s[i]
    ffi.copy(NODE+(BACK+i)*12,NODE+(LINK+i)*12,48)
    -- The spikes lean to the tail. Their tips must not show below the hole.
    Z[BACK+i]=b.s[i]<1 and 0 or b.deep and z[i]-b.tz[i]*b.gap*.8+b.uz[i]*b.r[i]<0 and 0 or 1
  end
  local i=b.soft
  Z[SOFT],Z[SOFT+1]=0,0
  local pace=b.pace
  if o.legs=='many' then
    for i=max(1,s.from),min(N-1,s.to) do for q=0,1 do for d=0,1 do
      local x,y,lift,knee=foot(b,i,q,d)
      leg(LEG+(i-1)*8+q*4+d*2,i,b,b.gap*(.22-q*.5),x,y,lift,b.r[i],knee)
    end end end
  elseif legged(o) then
    for pair=0,1 do
      local i=pairsAt[pair]
      if i>=s.from and i<=s.to then for d=0,1 do
        local r=b.r[i]
        local f,h=stride(b.step*3+(pair+d)%2*.5)
        leg(LEG+(pair*2+d)*3,i,b,0,f*6.4*pace+(pair==0 and 2.5 or -1),(1-2*d)*(r+6.2),h*4*pace+1.2,r,r*.42)
      end end
    end
  end
  if s.from==0 then
    local h,jaw=o.big or 1,b.jaw
    joint(SKULL,0,x[0],y[0],z[0]+g[0],b.yaw,b.pitch-jaw*.16,b.roll)
    joint(LID,SKULL,0,0,0,0,0,0)
    if o.head=='blind' then
      -- The ring opens and closes a little with each breath.
      local w=.86+.34*jaw+.03*sin(TAU*b.time)
      spot(JAW,SKULL,0,0,0) stretch(JAW,1,w,w) spot(MAW,SKULL,0,0,0)
    else joint(JAW,SKULL,2*h,0,-2*h,0,jaw*.72,0) spot(MAW,SKULL,0,0,0) end
    if o.head=='long' then
      for i=0,2 do joint(HAIR+i,SKULL,-1.5*h,0,.5*h,.09*sin(TAU*b.time-i*.8),.12*sin(TAU*b.time-i)-.35*jaw-.12*pace,0) end
    end
    if o.head=='long' or o.head=='centipede' then
      feeler(o,b,0,h) feeler(o,b,1,h)
      if b.dig=='in' and b.tz[0]<-.3 and z[0]<26 then for n=FEEL,FEEL+7 do Z[n]=0 end end
    end
    if o.head=='centipede' then for i=0,1 do joint(PINCER+i,SKULL,5*h,(1-2*i)*7*h,-1.6*h,(1-2*i)*(.1+.75*jaw+.05*sin(TAU*b.time)),0,0) end end
    if o.head=='sea' then for i=0,1 do joint(EAR+i,SKULL,-.5*h,(1-2*i)*4.4*h,.8*h,(1-2*i)*(-.15-.5*jaw-.08*sin(TAU*b.time)),0,0) end end
    Z[MAW]=b.light
    if b.fall>.5 or b.shut then Z[LID]=0 end
    if b.s[0]*b.head==0 then for n=SKULL,LEG-1 do Z[n]=0 end end
  end
  if i and i>=s.from and i<=s.to and b.s[i]*(i>0 and 1 or b.head)>0 then
    -- The weak place beats like a heart. A node changes only the width of a line, so the crack needs a node that is smaller too.
    local h=o.big or 1
    local v=(1+.12*max(0,sin(TAU*3*b.time)))/(o.thick or 7)*(i>0 and max(b.r[i],3) or 4*h)
    if i>0 then spot(SOFT,LINK+i,0,0,0) else joint(SOFT,SKULL,5*h,0,3.4*h,0,.2,0) end
    ffi.copy(NODE+(SOFT+1)*12,NODE+SOFT*12,48)
    stretch(SOFT+1,v,v,v) Z[SOFT],Z[SOFT+1]=v,v
  end
end

-- Alone ------------------------------------------------------------------------------
-- A figure without rules has no way, so it gets one here. The sheets and the bestiary show such figures.
-- The bends stay in place while the body moves through them. The direction swings like a sine, so the links keep their distance.
-- The pitch of a head that goes over a low arch into the ground. d is the way since the start, in pixels at size 1.
local function plunge(d) if d<14 then return 1.15*ease(d/14) end return max(-1.5,1.15-(d-14)/17) end
-- The pitch of a head that shoots out of the ground, bends over and falls on it. h is the height.
local function leap(d,h,up,wide)
  if d<up then return 1.52 end
  local a=max(-1.4,1.52-(d-up)/wide)
  if a<0 and h<14 then a=max(a,-math.acos(max(-1,min(1,1-h/14)))) end
  return a
end
local ax,ay,az=ffi.new('float[?]',N+1),ffi.new('float[?]',N+1),ffi.new('float[?]',N+1)
local move
do
  local DEPTH=246            -- The largest depth of a picture, in pixels at double size.
  local solo                 -- The body of a figure that shows alone.
  local px,pz=ffi.new('float[256]'),ffi.new('float[256]')
  -- Fill px and pz with a way in steps of 2 pixels. Return the length up to the place where the head meets the ground.
  local function profile(act)
    local x,z,d=0,0,0
    for i=0,255 do
      px[i],pz[i]=x,z
      local a=act=='dig' and plunge(d) or act=='burst' and leap(d,z,38,16)
      if act=='dig' and z<-26 or act=='burst' and i>30 and z<.6 then
        for j=i,255 do px[j],pz[j]=x,z end
        return d
      end
      x,z,d=x+cos(a)*2,z+sin(a)*2,d+2
    end
    return d
  end
  local function alone(b,s,p)
    local o=s.o
    local act,k,u=p.act,p.k or 0,p.u or 0
    b.o,b.gap,b.face,b.step,b.time,b.fall,b.pace,b.run,b.loose,b.alone=o,o.gap or GAP,0,p.step*LAP/76,p.time,p.fall,min(1,p.pace),p.run or 0,1,true
    b.light=act=='breath' and k*ease((u-.1)/.1) or 0
    b.dig=act=='dig' and 'in' or nil
    local wx,wy,wz,gap=b.wx,b.wy,b.wz,b.gap
    local x,y=0,0
    for i=0,N do
      b.r[i],b.g[i]=girth(o,i),0
      wx[i],wy[i],wz[i]=x,y,0
      local a=SWING*(1+WILD*b.run)*sin(TAU*(p.step-(i+.5)*gap/LAP)+.4)*min(1,.3+i*.12)
      x,y=x-cos(a)*gap,y-sin(a)*gap
    end
    if act=='coil' or act=='sleep' then
      -- The links lie in a ring, and the head looks at the middle.
      local r=N*gap/TAU/.94
      for i=0,N do
        local a=-i*gap/r-pi/2
        wx[i],wy[i]=wx[i]+(cos(a)*r-wx[i])*k,wy[i]+(sin(a)*r-wy[i])*k
      end
      b.face=act=='coil' and pi/2*k or 0
    elseif act=='dig' or act=='burst' then
      -- The head runs ahead on the way through the hole, and each link follows it there.
      local long,dig=profile(act),act=='dig'
      if dig==(u>.5) then k=1 end
      local at=(long+N*gap)*(dig and u or 1-(1-u)^1.6)-(dig and 0 or 6)
      if not dig and at<14 then b.dig='out' end
      for i=0,N do
        local d=at-i*gap
        local v=max(0,min(254,d/2)) local j=floor(v) v=v-j
        ax[i],ay[i],az[i]=px[j]+(px[j+1]-px[j])*v,0,pz[j]+(pz[j+1]-pz[j])*v
        if d<=0 and dig then ax[i],ay[i]=curve(wx,min(N,-d/gap)),curve(wy,min(N,-d/gap))
        elseif d<=0 then az[i]=d
        elseif d>long and not dig then ax[i],ay[i]=px[255]+(d-long)*.86,sin((d-long)*.055)*14*ease((d-long)/40) end
      end
      for i=0,N do wx[i],wy[i],wz[i]=wx[i]+(ax[i]-wx[i])*k,wy[i]+(ay[i]-wy[i])*k,wz[i]+(az[i]-wz[i])*k end
      b.loose=1-k*(dig and ease(u*8) or 1-ease((u-.75)*5))
    end
    stance(b,p)
    settle(b)
    -- The figure stands around the middle of the links that show.
    local x0,y0,x1,y1=1e9,1e9,-1e9,-1e9
    for i=0,N do if b.s[i]>0 then local x,y=b.x[i],b.y[i] x0,y0,x1,y1=min(x0,x),min(y0,y),max(x1,x),max(y1,y) end end
    if x1>=x0 then for i=0,N do b.x[i],b.y[i]=b.x[i]-(x0+x1)*.5,b.y[i]-(y0+y1)*.5 end end
  end
  -- p.body is the body of a wyrm with rules. ax, ay and az then lead to the middle of the part in the picture.
  function move(s,p)
    if s.o.core then return end
    local b=p.body
    if b then NODE[3],NODE[7],NODE[11]=-p.ax,-p.ay,-p.az
    else
      solo=solo or newBody()
      b=solo
      alone(b,s,p)
      -- A shift toward the camera changes nothing in the picture. It keeps a long body inside the range of the depth.
      -- The longest bodies also get less depth.
      local low,high=1e9,-1e9
      for i=0,N do local d=NODE[8]*b.x[i]+NODE[9]*b.y[i]+NODE[10]*b.z[i] low,high=min(low,d),max(high,d) end
      local f=min(1,(DEPTH-46*s.size*max(1,s.o.big or 1))/max(1,(high-low)*.5))
      NODE[8],NODE[9],NODE[10],NODE[11]=NODE[8]*f,NODE[9]*f,NODE[10]*f,-(low+high)*.5*f
    end
    place(s,b)
  end
end

-- Ground -----------------------------------------------------------------------------
-- The ground that a wyrm breaks: a mound above it, and a hole with a dark pit and a rim of loose earth.
-- The colours of a ground: light, dark and the pit. The dust has the first two.
local soils={
  earth={0x8a6440,0x5c4028,0x140a06},snow={0xf4f8ff,0xbcd2f0,0x1c283c},sand={0xe0bc7c,0xb08a50,0x26170c},
  ash={0x6e6468,0x453d44,0x0c080c},stone={0x8c8c96,0x62626e,0x0c0a10},water={0xe8f8ff,0x9ad4ea,0x17485e}
}
local kinds={snow='snow',ice='snow',sand='sand',ash='ash',blight='ash',rock='stone',cobble='stone',water='water',murk='water',lava='stone'}
local buildGround,moveGround
do
  -- One number for each place, so that the lumps differ but always look the same.
  local function odd(i,v) return (i*.618034+v*.377)%1 end
  -- A plate of stone that leans. x and y give its place, a its direction and t its slope.
  local function slab(s,x,y,z,a,t,w,c)
    local ca,sa=cos(a),sin(a)
    local function v(i,j,k) local u=i*w*cos(t)-k*1.3*sin(t) return {x+ca*u-sa*j*w*.8,y+sa*u+ca*j*w*.8,z+i*w*sin(t)+k*1.3} end
    local n=s.n
    quad(s,v(-1,-1,1),v(1,-1,1),v(1,1,1),v(-1,1,1),c) quad(s,v(-1,-1,-1),v(-1,1,-1),v(-1,1,1),v(-1,-1,1),c)
    quad(s,v(1,-1,-1),v(1,1,-1),v(1,1,1),v(1,-1,1),c) quad(s,v(-1,-1,-1),v(1,-1,-1),v(1,-1,1),v(-1,-1,1),c) quad(s,v(-1,1,-1),v(1,1,-1),v(1,1,1),v(-1,1,1),c)
  end
  -- Foam on the water: n short lines in a ring with the radius r. side is true for the front half and false for the back half.
  local function foam(s,r,n,w,c,v,side)
    for i=0,n-1 do
      local q=odd(i,v)
      local a=(i+v*.3)*TAU/n
      local b=a+TAU/n*(.5+.35*q)
      if side==nil or (cos((a+b)*.5)>.1)==side then
        local r=r*(.93+.14*q)
        limb(s,cos(a)*r,sin(a)*r,.2,cos(b)*r,sin(b)*r,.2,w*(.55+.6*q),w*.45,c,true)
      end
    end
  end
  -- The lumps that fly out of a hole. Each one has a node of its own behind node 1.
  local LUMPS=18
  function buildGround(s,o)
    local m,c,soil=s.m,o.what,soils[o.soil]
    local light,dark,pit=soil[1],soil[2],soil[3]
    m.size,m.leg=o.k or 1,1
    s.node=1
    local wet,hard=o.soil=='water',o.soil=='stone'
    if c=='spray' then
      for i=1,LUMPS do
        local q,r=(i*.5698+o.v*.4)%1,wet and .8 or 1
        q=q*q
        s.node=1+i
        if hard then slab(s,0,0,0,q*6,q*3,1.6+2*odd(i,2),i%3==0 and dark or light)
        else egg(s,0,0,0,(1.3+2.9*q)*r,(1.1+2*q)*r,(1+1.7*q)*(wet and 1.8 or 1),i%3==0 and dark or light,wet) end
      end
      return
    end
    if c=='mound' then
      if wet then
        -- A low swell with foam around it.
        egg(s,0,0,0,11,10.5,1.5,0x24687f) egg(s,-2.4,0,.6,5.6,6,1.6,0x327e96)
        foam(s,10.6,7,.8,light,o.v,true) foam(s,5.6,5,.6,dark,o.v+2,false)
        return
      end
      egg(s,0,0,0,11.5,11,2.6,dark)
      if hard then
        -- Broken plates of stone lean against each other.
        for i=0,4 do local a,q=i*TAU/5+o.v*.9,odd(i,o.v) slab(s,cos(a)*5.6,sin(a)*5.6,2.4+1.4*q,a,-.5-.5*q,3.4+1.2*q,q<.5 and light or dark) end
        egg(s,0,0,3.4,3.4,3,2.6,light)
        return
      end
      for i=0,10 do
        local a,q=i*2.399+o.v*.8,odd(i,o.v)
        local r=2+9*sqrt((i+.5)/11)
        egg(s,cos(a)*r*.95,sin(a)*r*.95,max(.6,6.4-r*.6),2.7+1.7*odd(i,o.v+2),2.5+1.5*odd(i,o.v+3),1.8+1.2*odd(i,o.v+4),q<.55 and light or dark)
      end
      return
    end
    -- The rim lies in a ring. The back half shows behind the body, and the front half covers its end.
    local front=c=='lip'
    if wet then
      if not front then egg(s,0,0,0,9.6,9.6,.4,pit) end
      foam(s,10.4,9,1.15,light,1,front) foam(s,13.6,8,.7,dark,2,front)
      return
    end
    if not front then egg(s,0,0,0,11,11,.6,dark) egg(s,.4,0,.3,9,9.2,.6,pit) end
    for i=0,13 do
      local a,q=i*TAU/14+.2,odd(i,o.v or 0)
      local x,y=cos(a),sin(a)
      if (x>.1)==front then
        local r=10.4+1.6*q
        if hard then if i%2==0 then slab(s,x*r,y*r,1.6,a,-.55-.35*q,2.9+q,q<.5 and light or dark) else egg(s,x*r,y*r,.6,1.8+q,1.8,1.3,dark) end
        else egg(s,x*r,y*r,.9,2.6+1.5*q,2.7+1.3*odd(i,2),2+1.7*odd(i,1),q<.55 and light or dark) end
      end
    end
  end
  -- p.u is the size from 0 to 1. A mound rises, and a hole falls in. For a spray it is the time of the flight.
  function moveGround(s,p)
    local u=p.u or 1
    joint(1,0,0,0,0,0,0,0)
    if s.o.what~='spray' then stretch(1,.45+.55*u,.45+.55*u,u) return end
    for i=1,LUMPS do
      local a,q,w=(i*.8191725+s.o.v*.37)*TAU,(i*.6710436)%1,(i*.5497005+.3)%1
      -- The lumps that fly high land last.
      local v=min(1,u*(1.5-.5*w))
      local r=6+(6+40*q*q)*v
      joint(1+i,1,cos(a)*r,sin(a)*r,1+(34+190*w*w)*v*(1-v),v*(3+4*q),v*5*w,0)
      local k=min(1,.5+v*3)*(1-.75*ease((v-.72)/.28))
      stretch(1+i,k,k,k)
    end
  end
end

-- Way --------------------------------------------------------------------------------
-- The rules keep the way of the head as a list of points in tiles. The height is in pixels of the screen above the ground.
local TILE=16*sqrt(2)      -- The length of one tile on the ground, in pixels.
local UP=TILE*cos(pi/6)    -- The same length upward, in pixels of the screen.
local ROOM=256             -- The most points of one way.
local STEP=.25             -- The distance between two points, in links.
local LAG=.3               -- The head stays this far behind the place of the creature, in tiles.
local LOST=3.5             -- Beyond this distance the body starts again at the new place.
local MARKS=16             -- The number of steps of the creature that lead the head around a corner.
local DEEP=26              -- The depth of a wyrm below the ground, in pixels at size 1.
local G,World,Motion
local W={}                 -- The helpers that the packs find in G.wyrm.
local function near(a) return (a+pi)%TAU-pi end
local function mark(w)
  local i=(w.last+1)%ROOM
  w.last,w.n=i,min(ROOM,w.n+1)
  w.px[i],w.py[i],w.pz[i]=w.x,w.y,w.z
end
-- Move the head on by d tiles in its direction, and keep its way.
local function go(w,d)
  local c=cos(w.pitch)
  w.x,w.y,w.z=w.x+cos(w.yaw)*c*d,w.y+sin(w.yaw)*c*d,w.z+sin(w.pitch)*d*UP
  w.run=w.run+d
  local i=w.last
  local dx,dy,dz=w.x-w.px[i],w.y-w.py[i],(w.z-w.pz[i])/UP
  if dx*dx+dy*dy+dz*dz>=w.step*w.step then mark(w) end
end
-- Turn the head toward a direction while it covers d tiles. A long body cannot turn on the spot.
local function turn(w,a,d,radius)
  a=near(a-w.yaw)
  local most=d/radius
  w.yaw=near(w.yaw+max(-most,min(most,a)))
end
-- Turn a place in tiles into pixels at size 1 around the head, for the link i.
local function put(w,i,x,y,z)
  local b,k,dx,dy=w.body,w.k,x-w.x,y-w.y
  b.wx[i],b.wy[i],b.wz[i]=(dx+dy)*16/k,(dx-dy)*16/k,z*TILE/UP/k
  b.g[i]=(World.z(x,y)-w.base)*TILE/UP/k
end
-- Put each link on the way at its distance behind the head.
local function lay(w)
  local px,py,pz,gap=w.px,w.py,w.pz,w.gap
  local x,y,z=w.x,w.y,w.z
  w.base=World.z(x,y)
  put(w,0,x,y,z)
  local i,need=1,gap
  local ex,ey=-cos(w.yaw),-sin(w.yaw)
  for j=0,w.n-1 do
    local p=(w.last-j)%ROOM
    local dx,dy,dz=px[p]-x,py[p]-y,pz[p]-z
    local d=sqrt(dx*dx+dy*dy+dz*dz/(UP*UP))
    if d>1e-6 then
      local u=0
      while i<=N and d-u>=need do
        u=u+need
        local v=u/d
        put(w,i,x+dx*v,y+dy*v,z+dz*v)
        i,need=i+1,gap
      end
      if i>N then return end
      need=need-(d-u)
      if dx*dx+dy*dy>1e-8 then local l=sqrt(dx*dx+dy*dy) ex,ey=dx/l,dy/l end
      x,y,z=px[p],py[p],pz[p]
    end
  end
  -- Behind the first point of the way, the body lies straight.
  while i<=N do x,y=x+ex*need,y+ey*need need=gap put(w,i,x,y,z) i=i+1 end
end

-- Start ----------------------------------------------------------------------------------
local rest
do
  -- A wyrm at rest lies in a flat spiral with the head at its outer end. The numbers count in links.
  local OUTER,INNER,TURN=2.4,.4,1.24
  local function spiral(w,m,i,from,side,q)
    -- q is the angle behind the head. Return the place there.
    local r=max(INNER,OUTER-TURN*q/TAU)*w.gap
    local cx,cy=m.x-cos(from)*OUTER*w.gap,m.y-sin(from)*OUTER*w.gap
    return cx+cos(from+side*q)*r,cy+sin(from+side*q)*r,r
  end
  -- Lay the body beside the creature at a place where the fewest points are blocked.
  function rest(w,m)
    local best,from,side=99,0,1
    local r,boat=.2,m.boat
    for s=-1,1,2 do for j=0,7 do
      local a,bad=j*pi/4+.3,0
      for q=0,8,.8 do local x,y=spiral(w,m,0,a,s,q) if not World.clear(x,y,r,boat) then bad=bad+1 end end
      if bad<best then best,from,side=bad,a,s end
    end end
    w.x,w.y,w.z,w.pitch,w.mx,w.my=m.x,m.y,0,0,m.x,m.y
    w.last,w.n,w.run,w.v,w.vx,w.vy,w.loose,w.high,w.side=ROOM-1,0,w.run or 0,0,0,0,1,false,1
    w.mode,w.phase,w.on,w.steps,w.led=nil,nil,0,0,0
    for i=0,MARKS-1 do w.stepx[i],w.stepy[i]=m.x,m.y end
    w.body.past=false
    local ds=w.gap*STEP
    local count=floor(N/STEP)+4
    if best<=3 then
      local q=0
      for i=count-1,0,-1 do
        local x,y,r=spiral(w,m,0,from,side,q)
        w.px[i],w.py[i],w.pz[i]=x,y,0
        q=q+ds/r
      end
      w.yaw=near(from-side*pi/2)
    else
      -- In a narrow place the body lies back through the free tiles.
      local x,y,a=m.x,m.y,0
      local far=-1
      for j=0,15 do
        local v,n=j*pi/8,0
        while n<14 and World.clear(x+cos(v)*n*.3,y+sin(v)*n*.3,r,boat) do n=n+1 end
        if n>far then far,a=n,v end
      end
      w.yaw=near(a+pi)
      for i=count-1,0,-1 do
        w.px[i],w.py[i],w.pz[i]=x,y,0
        for j=0,8 do
          local v=a+(j%2==0 and 1 or -1)*floor((j+1)/2)*.32
          if World.clear(x+cos(v)*.45,y+sin(v)*.45,r,boat) or j==8 then if j<8 then a=v end break end
        end
        x,y=x+cos(a)*ds,y+sin(a)*ds
      end
    end
    w.last,w.n=count-1,count
  end
end
-- Lay the body below the ground, so that it can burst out.
local function bury(w,m)
  rest(w,m)
  w.z,w.loose,w.mode,w.phase,w.tx,w.ty=-DEEP*w.k,0,'dig','wait',m.x,m.y
  w.fast,w.speed,w.laid,w.s,w.there=5,0,0,0,true
  for i=0,w.n-1 do w.pz[i]=w.z end
end
-- Set the size of a wyrm and lay its body anew. A champion is q times as large as its kind.
local function grow(w,m,q)
  local o,k=w.o,(w.o.k or 1)*q
  w.grown,w.k,w.gap=q,k,w.body.gap*k/TILE
  w.step,w.wave,w.wide,w.gleam[4],w.parts=w.gap*STEP,7.5*w.gap,k*(o.thick or 7)/7,12*k,nil
  if m.under then bury(w,m) else rest(w,m) end
end
local function new(m,o)
  local b=newBody()
  b.o,b.gap=o,o.gap or GAP
  for i=0,N do b.r[i]=girth(o,i) end
  -- at holds the depth of the hole for each link that goes through the ground.
  local w={o=o,body=b,px=ffi.new('double[?]',ROOM),py=ffi.new('double[?]',ROOM),pz=ffi.new('double[?]',ROOM),
    stepx=ffi.new('double[?]',MARKS),stepy=ffi.new('double[?]',MARKS),
    at=ffi.new('double[?]',N+1),links=ffi.new('double[?]',(N+1)*3),
    pose={wind=0,hit=0,follow=0,time=0,pace=0,rise=0,held='rise',u=0,k=0},stream={0,0},air=0,sway=0,free=1,swim=0,speed=0,hx=0,hy=0,hz=0,tall=0}
  local c=o.glow or o.eye or 0xffb02a
  w.flare={floor(c/65536),floor(c/256)%256,c%256,0}
  c=o.eye or c
  w.gleam={floor(c/65536),floor(c/256)%256,c%256,0}
  m.wyrm,m.links=w,w.links
  grow(w,m,1)
end

-- Ground -------------------------------------------------------------------------------------
-- The holes and mounds of all wyrms. A hole stays open while a body goes through it.
local holes,mounds,sprays={},{},{}
local soilOf,floorOf
local function soilAt(x,y)
  local i=World.at(x,y)
  local f=World.floor[i]
  return f>0 and (floorOf[f] or 'stone') or soilOf[World.terrain[i]] or 'earth'
end
local wide={up=0,life=.75,size=2,fall=150}
local speck=0
-- Throw n lumps of the ground up from a ring with the radius r.
local function dust(x,y,n,power,up,r)
  local soil,z=soils[soilAt(x,y)],World.z(x,y)+2
  wide.up=up
  for i=1,n do
    speck=speck+2.399
    local c=soil[i%3==0 and 2 or 1]
    G.burst(x+cos(speck)*r,y+sin(speck)*r,z,1,floor(c/65536),floor(c/256)%256,c%256,power,wide)
  end
end
local function free(list,most)
  for i=1,#list do if list[i].t<=0 then return list[i] end end
  if #list<most then local q={} list[#list+1]=q return q end
end
-- Keep the hole at this place open, or make a new one. Return its depth in the scene.
local function open(x,y,k)
  for i=1,#holes do local h=holes[i] if h.t>0 and (h.x-x)^2+(h.y-y)^2<.8 then h.t=h.life return h.x+h.y end end
  local h=free(holes,32)
  if h then
    h.x,h.y,h.k,h.age,h.soil,h.made=x,y,k,0,soilAt(x,y),nil
    h.life=h.soil=='water' and .7 or 1.3
    h.t=h.life
  end
  return x+y
end
-- grows is true for the one that rises before a burst.
local heaps=0
local function heave(x,y,k,life,grows)
  local h=free(mounds,72)
  heaps=heaps%3+1
  if h then h.x,h.y,h.k,h.t,h.age,h.life,h.soil,h.v,h.grows,h.made=x,y,k,life,0,life,soilAt(x,y),heaps,grows,nil end
  return h~=nil
end

-- Throw lumps of the ground out of a hole. life is the time of their flight.
local function spout(x,y,k,life)
  local h=free(sprays,12)
  if h then h.x,h.y,h.k,h.t,h.age,h.life,h.soil,h.made=x,y,k,life,0,life,soilAt(x,y),nil end
end
-- The ground breaks with a sound of its own, and the water splashes.
local function crash(w,name) G.sound(soilAt(w.x,w.y)=='water' and 'splash' or name,w) end
-- The view shakes less when the hero is far away.
local function quake(w,v)
  local h=G.hero
  G.shake=max(G.shake,min(1,v)*max(0,1-sqrt((h.x-w.x)^2+(h.y-w.y)^2)/15))
end

-- Movement ---------------------------------------------------------------------------------------
local chase
do
  local WAVE=.95             -- The largest turn of the glide to each side.
  local HASTE=.2             -- In a run, this turn is larger by this part, and the bends follow each other more closely.
  local AHEAD=1.2            -- The head steers at a point this far ahead of a creature that moves, so there is room for the bends.
  local WIDE=.25             -- The head keeps this distance from a wall, in tiles.
  local BEHIND=2.6           -- A head that stays further behind goes through the wall.
  -- Return true when the places at both sides of the creature are free.
  local function room(m,dx,dy) return World.clear(m.x-dy,m.y+dx,.1,m.boat) and World.clear(m.x+dy,m.y-dx,.1,m.boat) end
  -- Return true when the line from the head to a place is free.
  local function sees(w,x,y,boat)
    local dx,dy=x-w.x,y-w.y
    local n=ceil(sqrt(dx*dx+dy*dy)*4)
    for i=1,n do if not World.clear(w.x+dx*i/n,w.y+dy*i/n,WIDE,boat) then return false end end
    return true
  end
  -- Return the place that the head goes to. Behind a corner it is the newest step of the creature that the head sees.
  -- The head never goes back to an older step.
  local function goal(w,m)
    local x,y,p=w.stepx,w.stepy,w.steps
    if (m.x-x[p%MARKS])^2+(m.y-y[p%MARKS])^2>.09 then p=p+1 w.steps,x[p%MARKS],y[p%MARKS]=p,m.x,m.y end
    if sees(w,m.x,m.y,m.boat) then w.led=p return m.x,m.y,true end
    w.led=max(w.led,p-MARKS+1)
    for i=p,w.led+1,-1 do if sees(w,x[i%MARKS],y[i%MARKS],m.boat) then w.led=i break end end
    if w.led<p and (w.x-x[w.led%MARKS])^2+(w.y-y[w.led%MARKS])^2<.04 then w.led=w.led+1 end
    return x[w.led%MARKS],y[w.led%MARKS],false
  end
  -- Move the head on by d tiles. A bend that meets a wall slides along it. to is the angle to the goal.
  -- When the slide leads away from the goal, the head turns on the spot.
  local function slide(w,d,boat,to)
    local x,y,yaw=w.x,w.y,w.yaw
    local c,s=cos(yaw)*d,sin(yaw)*d
    if World.clear(x+c,y+s,WIDE,boat) or not World.clear(x,y,WIDE,boat) then go(w,d) return end
    local a,l=nil,0
    if World.clear(x+c,y,WIDE,boat) then a,l=c>0 and 0 or pi,abs(c) elseif World.clear(x,y+s,WIDE,boat) then a,l=s>0 and pi/2 or -pi/2,abs(s) end
    if a and abs(near(to-a))<1.7 then
      w.yaw=a go(w,l) w.yaw=near(yaw+near(a-yaw)*min(1,d*4))
    else w.yaw=near(yaw+near(to-yaw)*.4) end
  end
  -- The head follows the creature and swings to both sides. Each link comes through the same bend.
  function chase(w,m,dt)
    local dx,dy=m.x-w.x,m.y-w.y
    local d=sqrt(dx*dx+dy*dy)
    if d>LOST then rest(w,m) return end
    local vx,vy=(m.x-w.mx)/dt,(m.y-w.my)/dt
    local l=sqrt(vx*vx+vy*vy)
    local k,f=1-exp(-dt*10),l>12 and 12/l or 1
    w.mx,w.my=m.x,m.y
    w.v,w.vx,w.vy=w.v+(l*f-w.v)*k,w.vx+(vx*f-w.vx)*k,w.vy+(vy*f-w.vy)*k
    l=sqrt(w.vx*w.vx+w.vy*w.vy)
    local ux,uy,on=w.vx/max(l,.01),w.vy/max(l,.01),min(1,l*.8)
    -- The distance that counts is the one along the way of the creature. A bend to the side does not make the head faster.
    local far=max(d+(dx*ux+dy*uy-d)*on,d-.9)
    local off=abs(near(atan2(dy,dx)-w.yaw))
    -- A creature that stands turns only its neck.
    local v=d>.04 and far>0 and (w.v>.25 or d>w.gap or off<1) and max(w.v,1)*min(2.2,far/LAG) or 0
    -- A wyrm that hunts runs: it stretches its head, swings wider and throws the ground up.
    local b=w.body
    if b.run>.6 and not m.boat and w.z==0 then
      w.laid=(w.laid or 0)+v*dt
      if w.laid>.4 then w.laid=0 dust(w.x,w.y,2+floor(2*w.k),1.1,44,.35*w.k) end
    end
    -- Beside a wall or a tree the body does not swing, and in a passage it swings less.
    local ok=room(m,ux*.6,uy*.6) and (room(m,ux*1.05,uy*1.05) and 1 or .55) or 0
    w.free=w.free+(ok-w.free)*(1-exp(-dt*8))
    local x,y,open=goal(w,m)
    if not open then w.free=0 end
    ux,uy=ux*AHEAD*on*w.free,uy*AHEAD*on*w.free
    local left=v*dt
    local swing=WAVE*(1+HASTE*b.run)*w.free*min(1,w.v*1.4)
    w.pitch=0
    while left>1e-5 do
      local q=min(left,.08)
      left=left-q
      dx,dy=x-w.x,y-w.y
      w.sway=w.sway+q/w.wave*(1+HASTE*b.run)
      local a,l=atan2(dy+uy,dx+ux),sqrt(dx*dx+dy*dy)
      turn(w,a+swing*min(1,max(0,l-.06)*5)*sin(TAU*w.sway),q,open and w.gap*.72 or min(w.gap*.72,max(.15,l*.5)))
      if d<BEHIND then slide(w,q,m.boat,a) else go(w,q) end
    end
    w.speed=v
    -- In the water the body goes up and down along its way, so it shows in bends.
    if m.boat then
      w.swim=min(1,w.swim+dt)
      w.z=(sin(TAU*w.run/(5.6*w.gap))*.8-.12)*19*w.k*w.swim
    -- The body flies through the arc of a jump. In a high jump, the head stays in the view.
    elseif (m.hop or 0)>0 then w.swim,w.z,w.high=0,min(m.hop*1.5,28+m.hop*.42),true
    else w.swim=0 if w.z>0 then w.z=max(0,w.z-(60+600*w.air)*dt) elseif w.z<0 then w.z=min(0,w.z+60*dt) end end
  end
end
-- Take the whole way along: move it and change its size around the middle of a ring.
local function gather(w,mx,my,f)
  local x,y=w.cx,w.cy
  for i=0,w.n-1 do local p=(w.last-i)%ROOM w.px[p],w.py[p]=x+(w.px[p]-x)*f+mx,y+(w.py[p]-y)*f+my end
  w.x,w.y,w.cx,w.cy=x+(w.x-x)*f+mx,y+(w.y-y)*f+my,x+mx,y+my
end
local function circle(w,m,dt)
  local mx,my=w.tx-w.cx,w.ty-w.cy
  local l=sqrt(mx*mx+my*my)
  local u=l>0 and min(1,1.5*dt/l) or 0
  local r=w.r+max(-w.close*dt,min(w.close*dt,w.want-w.r))
  if u>0 or r~=w.r then
    gather(w,mx*u,my*u,r/w.r)
    -- On a smaller ring the way is shorter than the body, so the wyrm slides on until its tail is on the ring again.
    w.on,w.r=w.on*min(1,r/w.r),r
  end
  if (m.stun or 0)>0 or (m.root or 0)>0 then w.speed=0 return end
  if w.on<N then
    w.speed=min(w.fast*((m.slow or 0)>0 and .6 or 1),w.speed+dt*8)
    local left=w.speed*dt
    w.pitch=0
    while left>1e-5 do
      local q=min(left,.08)
      left=left-q
      local dx,dy=w.x-w.cx,w.y-w.cy
      local a=atan2(dy,dx)+w.side*min(1,1.1*w.gap/r)
      turn(w,atan2(w.cy+sin(a)*r-w.y,w.cx+cos(a)*r-w.x),q,w.gap*.6)
      go(w,q)
      if abs(sqrt(dx*dx+dy*dy)-r)<.3 then w.on,w.z=min(N,w.on+q/w.gap),min(w.climb,w.z+w.climb*q/(N*w.gap)) end
    end
    m.moving=.12
    if w.on>=N and r==w.want then
      m.hold,w.closed='coil',true
      if not w.told then w.told=true if w.fn then w.fn(m,'ring') end end
    end
  else w.speed=max(0,w.speed-dt*8) end
  -- The head watches the middle of a closed ring. On a pillar it looks down at its foe.
  if not w.closed then m.fx,m.fy=cos(w.yaw),sin(w.yaw)
  elseif w.climb>0 then local t=m.target or G.hero G.face(m,t.x,t.y)
  else G.face(m,w.cx,w.cy) end
  if w.told and w.time then w.time=w.time-dt if w.time<=0 then W.free(m) end end
end
-- Points in the air sink to the ground after a burst.
local function sink(w,v)
  local most=0
  for i=0,w.n-1 do local p=(w.last-i)%ROOM local z=w.pz[p] if z>0 then z=max(0,z-v) w.pz[p]=z most=max(most,z) end end
  w.high=most>0
end
local function follows(w,m) m.x,m.y,m.z=w.x,w.y,World.z(w.x,w.y) end
-- How far the arch of a burst goes up, in pixels at size 1.
local RISE,OVER=40,17
-- Return the direction closest to a where the head of a burst lands on free ground.
local function landing(w,m,a)
  for i=0,8 do
    local b=a+(i%2==0 and 1 or -1)*ceil(i/2)*pi/4
    local x,y,ok=cos(b)*w.k,sin(b)*w.k,true
    for j=1,3 do ok=ok and World.clear(w.x+x*(.4+j*.7),w.y+y*(.4+j*.7),.2,m.boat) end
    if ok then return b end
  end
  return a
end
local function burrow(w,m,dt)
  local k,phase=w.k,w.phase
  local px=TILE/k
  if phase=='dive' then
    w.speed=min(5.5,w.speed+dt*10)
    w.loose=max(0,w.loose-dt*5)
    local left=w.speed*dt
    while left>1e-5 do
      local q=min(left,.05)
      left,w.s=left-q,w.s+q*px
      w.pitch=plunge(w.s)
      turn(w,atan2(w.ty-w.y,w.tx-w.x),q,2)
      go(w,q)
      -- The nose is in front of the head, so it breaks the ground first.
      if w.pitch<-.5 and w.z<=15*k*UP/TILE and not w.broke then
        w.broke=true
        local x,y=w.x+cos(w.yaw)*.16*k,w.y+sin(w.yaw)*.16*k
        open(x,y,w.wide) spout(x,y,k*.8,.5) dust(x,y,14,1.4,60,.42*k) quake(w,.3) crash(w,'dig')
      end
      if w.z<-DEEP*k then w.phase,w.pitch,w.there='under',0,false break end
    end
  elseif phase=='under' then
    w.loose,w.z,w.pitch=0,-DEEP*k,0
    local dx,dy=w.tx-w.x,w.ty-w.y
    local d=sqrt(dx*dx+dy*dy)
    if w.there and (d>1.8 or not w.shown and d>.35) then w.there=false end
    if not w.there and d<.3 then w.there=true end
    if w.there and not w.shown then
      w.phase,w.speed='wait',0
      if w.up then
        w.phase,w.t='shake',w.up.time or .7
        if w.up.warn then w.up.warn(m,w.x,w.y,w.t+DEEP*k/UP/12) end
      elseif w.fn then w.fn(m,'under') end
    else
      -- The head goes on in a circle until the tail is below the ground too.
      w.speed=min(w.fast,w.speed+dt*8)
      local left=w.speed*dt
      while left>1e-5 do
        local q=min(left,.08)
        left=left-q
        if w.there then w.yaw=near(w.yaw+q/.9) else turn(w,atan2(w.ty-w.y,w.tx-w.x),q,min(.5,max(.12,d*.45))) end
        go(w,q)
        w.laid=w.laid+q
        if w.laid>.42*k then w.laid=0 heave(w.x,w.y,k*(.9+.2*(w.run*7%1)),1.1) dust(w.x,w.y,2,1,34,.35*k) end
      end
    end
  elseif phase=='wait' then
    w.speed=0
    if w.up or (w.tx-w.x)^2+(w.ty-w.y)^2>.2 then w.phase='under' w.there=false end
  elseif phase=='shake' then
    -- The ground trembles and rises before the head comes.
    w.t=w.t-dt
    if not w.sign then w.sign=heave(w.x,w.y,k*1.4,w.t+DEEP*k/UP/12+.03,true) end
    w.laid=w.laid+dt
    if w.laid>.09 then
      w.laid=0
      local a=w.t*40
      heave(w.x+cos(a)*.5*k,w.y+sin(a)*.5*k,k*(.5+.4*(1-min(1,w.t))),.45) dust(w.x,w.y,3,1.2,54,.4*k)
      quake(w,.3)
    end
    if w.t<=0 then
      local up=w.up
      local t=m.target or G.hero
      w.phase,w.s,w.pitch,w.broke,w.sign='leap',0,1.52,false,nil
      w.yaw=landing(w,m,up.dx and atan2(up.dy,up.dx) or atan2(t.y-w.y,t.x-w.x))
      mark(w)
    end
  elseif phase=='slide' then
    -- The head slides on over the ground and pulls the body out of the air.
    local long=w.up.slide or 5
    w.speed=1.6+4*(1-min(1,w.s/long))
    local q=w.speed*dt
    w.yaw=near(w.yaw+.9*cos(w.s*1.3)*q*w.side)
    local c,s=cos(w.yaw),sin(w.yaw)
    if w.s<long and World.clear(w.x+c*.5,w.y+s*.5,.15,m.boat) then go(w,q) w.s=w.s+q/w.gap
    else w.mode,w.phase,w.speed,w.mx,w.my=nil,nil,0,w.x,w.y end
    sink(w,34*dt)
  else
    local high=RISE+OVER
    w.loose=0
    local h=w.z*TILE/UP/k
    w.speed=12-6.5*max(0,min(1,h/high))
    local left=w.speed*dt
    while left>1e-5 do
      local q=min(left,.05)
      left=left-q
      h=w.z*TILE/UP/k
      if h>=0 then w.s=w.s+q*px end
      w.pitch=h<0 and not w.broke and 1.52 or leap(w.s,h,RISE,OVER)
      go(w,q)
      if w.z>=0 and not w.broke then
        w.broke=true
        spout(w.x,w.y,k*1.25,.85) dust(w.x,w.y,40,2.6,150,.45*k) quake(w,.8) crash(w,'boom')
        if G.voice then G.voice(m,'call',1,true) end
        if w.up.fn then w.up.fn(m,w.x,w.y) end
      elseif w.broke and w.pitch<0 and w.z<=.8 then
        w.z,w.pitch,w.phase,w.s,w.high=0,0,'slide',0,true
        -- The head falls on a tree or a boulder and breaks it.
        if not World.free(w.x,w.y) then World.trample(w.x,w.y,k*.7,function(x,y) dust(x,y,12,1.8,60,.3*k) end) end
        dust(w.x,w.y,16,2.2,40,.35*k) quake(w,.5) crash(w,'fallbig')
        break
      end
    end
    w.gape=.95
  end
  follows(w,m)
  if w.speed>0 then m.moving=.12 if phase~='shake' then m.fx,m.fy=cos(w.yaw),sin(w.yaw) end end
end

-- Pose --------------------------------------------------------------------------------------------
-- The deeds of the game have names for movements that this body shows in its own way. A name that is not here shows a bite.
local alias={stomp='heavy',dive='heavy',rear='heavy',kick='sweep',wing='sweep',claw='sweep',raise='roar',cast='roar',howl='roar',eat='gnaw',drink='gnaw'}
-- Return the pose that a creature holds. G.act can also show such a pose for a time, and the body leaves it before the end.
local function kept(m)
  if slow[m.hold] then return m.hold end
  if (m.pose or 0)>0 and m.poseId then
    local name=alias[m.poseId] or m.poseId
    if slow[name] and m.pose>slow[name] then return name end
  end
end
-- Read the movement of the figure. The numbers are exact, because each small step of the neck shows in the links.
local still={wind=0,hit=0,follow=0,time=0,act=nil,u=0,k=0}
local function read(w,m,dt)
  local p,b=w.pose,w.body
  local a=still
  if type(m.look)=='table' then
    a=Motion.update(m,m.look,G.time,48)
    b.face=-a.heading
  else b.face=atan2(m.fx-m.fy,m.fx+m.fy) end
  -- A wyrm that sleeps lays its head along its body.
  if p.held=='sleep' then b.face=b.face+near(atan2(cos(w.yaw)-sin(w.yaw),cos(w.yaw)+sin(w.yaw))-b.face)*ease(p.rise) end
  p.act,p.u,p.k=a.act and m.look.acts[a.act] or nil,a.u,a.k
  p.wind,p.hit,p.follow,p.time=a.wind,a.hit,a.follow,a.time
  -- In a jump, the neck stretches along the arc and the jaws are open.
  w.air=w.air+(((m.hop or 0)>0 and 1 or 0)-w.air)*(1-exp(-dt*14))
  p.wind,p.hit=p.wind*(1-w.air),p.hit+(1-p.hit-p.follow)*w.air
  p.pace=p.pace+(min(1,w.speed*TILE/14)-p.pace)*(1-exp(-dt*9))
  -- In a ring, the body moves and not the creature. Below the ground, nobody sees a run.
  local v=w.mode=='ring' and w.speed or w.mode and 0 or w.v
  b.run=b.run+(ease((v*TILE/w.k-SLOW)/(FAST-SLOW))-b.run)*(1-exp(-dt*5))
  local name=kept(m)
  if name then
    if p.held~=name and p.rise>0 then p.rise=max(0,p.rise-dt/slow[p.held]) else p.held=name p.rise=min(1,p.rise+dt/slow[name]) end
  else p.rise=max(0,p.rise-dt/slow[p.held]) end
  local raised=p.rise
  p.rise=ease(raised)
  -- In a narrow place the neck is shorter while the body glides, so it does not bow into the walls.
  b.pace,b.time,b.step,b.loose=p.pace,p.time,w.run*TILE/w.k/76,w.loose*(1-.5*p.pace*(w.mode and 0 or 1-w.free))
  b.daze=max(0,min(1,b.daze+((m.stun or 0)>0 and 4 or -3)*dt))
  b.lie=max(0,min(1,b.lie+(w.lying and not w.mode and 3.2 or -2.2)*dt))
  b.light=p.act=='breath' and p.k*ease((p.u-.1)/.1) or 0
  b.dig=w.phase=='dive' and 'in' or w.phase=='leap' and w.s<14 and 'out' or nil
  -- The neck reaches from the end of the way to the place of the creature.
  local dx,dy=m.x-w.x,m.y-w.y
  local ox,oy=(dx+dy)*16/w.k,(dx-dy)*16/w.k
  local l=max(1,sqrt(ox*ox+oy*oy)/24)
  b.px,b.py=ox/l,oy/l
  local g=m.target
  if p.wind<=0 and p.hit<=0 then b.reach=nil
  elseif g and p.wind>0 then b.reach=max(6,min(42,sqrt((g.x-m.x)^2+(g.y-m.y)^2)*TILE/w.k-13)) end
  b.gape=w.gape
  if w.gape then w.gape=w.gape-dt*2.6 if w.gape<=0 then w.gape=nil end end
  stance(b,p)
  p.rise=raised
end
-- The places of the links in the world, for the rules. x0 to y1 is the ground that the body covers.
local function share(w)
  local b,l,k=w.body,w.links,w.k/32
  local shown=false
  local x0,y0,x1,y1=1e9,1e9,-1e9,-1e9
  for i=0,N do
    local X,Y=b.x[i]*k,b.y[i]*k
    local x,y=w.x+X+Y,w.y+X-Y
    l[i*3],l[i*3+1],l[i*3+2]=x,y,b.s[i]>0 and b.z[i]*w.k*UP/TILE or -DEEP*w.k
    if b.s[i]>0 then shown,x0,y0,x1,y1=true,min(x0,x),min(y0,y),max(x1,x),max(y1,y) end
  end
  w.shown,w.x0,w.y0,w.x1,w.y1=shown,x0-w.wide,y0-w.wide,x1+w.wide,y1+w.wide
end
-- The name, the ring and the bar show at the head, or at the hole while the head is below the ground.
-- Their place follows slowly, so a bite does not shake them.
local function tag(w,dt)
  local l,b,i=w.links,w.body,0
  while i<N and b.s[i]==0 do i=i+1 end
  local x,y,up=l[i*3],l[i*3+1],max(0,l[i*3+2])+(i==0 and 13*w.k or 0)-33
  local f=(dt==0 or w.lost or abs(x-w.hx)+abs(y-w.hy)>5) and 1 or 1-exp(-dt*7)
  w.hx,w.hy,w.tall=w.hx+(x-w.hx)*f,w.hy+(y-w.hy)*f,w.tall+(up-w.tall)*f
  w.hz,w.lost=World.z(w.hx,w.hy),false
end
-- Lend the creature the place of its head. A second call gives its own place back.
local function lend(m)
  local w=m.wyrm
  m.x,m.y,m.z,m.tall,w.hx,w.hy,w.hz,w.tall=w.hx,w.hy,w.hz,w.tall,m.x,m.y,m.z,m.tall
  m.metal,w.metal=w.metal,m.metal
end
-- A body that crosses itself climbs over the older links. The tail of a wyrm at rest moves a little.
local function shape(w,dt)
  local b=w.body
  local wx,wy,wz,r,lift=b.wx,b.wy,b.wz,b.r,b.lift
  local f=dt>0 and 1-exp(-dt*9) or 1
  for i=N,0,-1 do
    local top,on=0,0
    if wz[i]>-2 then for j=i+4,N do
      local dx,dy,D=wx[i]-wx[j],wy[i]-wy[j],r[i]+r[j]
      local d=(dx*dx+dy*dy)/(D*D)
      if d<1 and wz[j]>-2 then
        local h=lift[j]+D*.86*sqrt(1-d)
        if h>top then top,on=h,j end
      end
    end end
    lift[i],b.on[i]=lift[i]+(top-lift[i])*f,on
  end
  -- The body goes up over more than one link, so no gap opens between two of them.
  for i=1,N do lift[i]=max(lift[i],lift[i-1]-CLIMB) end
  for i=N-1,0,-1 do lift[i]=max(lift[i],lift[i+1]-CLIMB) end
  -- A link just below the water climbs less, and a deeper one passes below.
  for i=0,N do if lift[i]>.05 and wz[i]>-4 then wz[i]=max(wz[i],lift[i]*min(1,1+wz[i]/4)+min(0,wz[i])) end end
  if w.swim>0 then for i=0,N do wz[i]=wz[i]+1.6*sin(G.time*2-i*.5)*w.swim end end
  local calm=(1-w.pose.pace)*w.loose*(b.fall>0 and 0 or 1)
  if calm>0 then for i=10,N do
    local q=(i-9)/(N-9)
    local dx,dy=wx[i-1]-wx[i],wy[i-1]-wy[i]
    local l=max(.01,sqrt(dx*dx+dy*dy))
    local s=5.5*calm*q*q*sin(TAU*b.time-i*.6)/l
    ax[i],ay[i]=-dy*s,dx*s
  end for i=10,N do wx[i],wy[i]=wx[i]+ax[i],wy[i]+ay[i] end end
end
-- Holes open where the body goes through the ground.
local function pierce(w)
  local b=w.body
  if not b.deep then return end
  local k=w.k/32
  for i=0,N do
    if b.s[i]>0 and b.s[i]<1 then
      local X,Y=b.x[i]*k,b.y[i]*k
      w.at[i]=open(w.x+X+Y,w.y+X-Y,w.wide)
    end
  end
end
-- The stream of a deed starts at the place that its mark names in breath: tiles ahead and pixels above the ground.
-- A row cannot know this place for a head that moves, so it comes from the mouth.
local function stream(w,m)
  local marks=m.deed.marks
  if marks then for i=1,#marks do local q=marks[i] if q.breath then
    local x,y,z=W.mouth(m)
    w.stream[1],w.stream[2]=max(.3,(x-q.x)*q.dx+(y-q.y)*q.dy),max(4,z)
    q.breath=w.stream
  end end end
end
-- Move the body of a living wyrm on by dt seconds.
local Stage                -- The pictures of the figures. Only the game has them.
local function follow(m,dt)
  local w=m.wyrm
  local b,look=w.body,m.look
  if type(look)=='table' then
    if look.core then
      look=look.core m.look=look
      for name,own in pairs(alias) do look.acts[name]=look.acts[own] end
    end
    if (look.grown or 1)~=w.grown then grow(w,m,look.grown or 1) end
  end
  -- A blow wakes a wyrm that sleeps.
  if m.hold=='sleep' and (m.flash or 0)>0 then m.hold=nil end
  -- The scene draws the ring of a champion and the shadow of a large body at the place of the creature. Here the ring shows at the head.
  if m.metal then w.metal,m.metal=m.metal,nil end
  m.broad=nil
  if dt>0 then
    if w.mode=='ring' then circle(w,m,dt) follows(w,m)
    elseif w.mode=='dig' then burrow(w,m,dt)
    else chase(w,m,dt) end
    if w.mode~='dig' then w.loose=min(1,w.loose+dt*(w.high and 1.2 or 2.8)) if w.high and w.swim==0 then sink(w,46*dt) end end
  end
  -- The next frame has no new pictures when the stage has little time and this one had them. The body then moves along as a whole, and its
  -- pose makes up for the time in the frame after it.
  if dt>0 and w.shown and Stage and Stage.tight and not Stage.off and (w.owes or 0)==0 then w.owes=dt return end
  dt,w.owes=dt+(w.owes or 0),0
  lay(w)
  read(w,m,dt)
  shape(w,dt)
  settle(b)
  share(w)
  if w.shown then tag(w,dt) else w.lost=true end
  if m.deed then stream(w,m) end
  pierce(w)
  m.under=w.mode=='dig' and not w.shown or nil
  -- The hero loses a target that is below the ground. The bar of a lord stays, because it tells nothing about the place.
  if m.under and G.target==m and not (m.def.lord or m.boss) then G.target=nil end
end
-- A dead body has no rules any more. It falls from the head to the tail and then lies still.
local FALL=1.7
local function fall(w,dt)
  if w.dead>FALL+.6 then return end
  w.dead=w.dead+dt
  local b,p=w.body,w.pose
  b.fall=min(1,w.dead/FALL)
  w.loose,w.mode,w.speed=min(1,w.loose+dt*2),nil,0
  local v=(40+260*w.dead)*dt
  if w.z>0 then w.z=max(0,w.z-v) end
  sink(w,v)
  -- A wyrm that dies below the ground comes up.
  if w.z<0 then
    v=70*dt
    w.z=min(0,w.z+v)
    for i=0,w.n-1 do local p=(w.last-i)%ROOM if w.pz[p]<0 then w.pz[p]=min(0,w.pz[p]+v) end end
  end
  local k=exp(-dt*12)
  p.wind,p.hit,p.follow,p.rise,p.k,p.pace=p.wind*k,p.hit*k,p.follow*k,p.rise*k,p.k*k,p.pace*k
  b.pace,b.light,b.daze,b.gape=p.pace,0,b.daze*k,nil
  lay(w) stance(b,p) shape(w,dt) settle(b)
  share(w)
  pierce(w)
end

-- Solid links -----------------------------------------------------------------------------------------
-- Nobody walks through a wyrm. A link moves a person out of the body, and the person slides along it. World.move does this step,
-- so it ends at each wall. When a person is between a link and a wall, the body lets him through after a moment.
local HEAD=15              -- A person walks below a part that is this high above the ground, in pixels.
local TIGHT,SLIP=.3,.9     -- The seconds until the body lets a person through, and the seconds to leave it.
local function press(m,w,e,dt)
  local r=e.r or .26
  if e.x<w.x0-r or e.x>w.x1+r or e.y<w.y0-r or e.y>w.y1+r then return end
  local l,k=w.links,w.k/TILE
  local deep,nx,ny=.02,nil,nil
  for i=0,N do
    local a=i*3
    local thick=girth(w.o,i)*k
    if l[a+2]>-2 and l[a+2]-thick*UP<HEAD then
      local px,py=l[a],l[a+1]
      if i<N and l[a+5]>-2 then
        local dx,dy=l[a+3]-px,l[a+4]-py
        local u=max(0,min(1,((e.x-px)*dx+(e.y-py)*dy)/max(1e-6,dx*dx+dy*dy)))
        px,py=px+dx*u,py+dy*u
      end
      local dx,dy=e.x-px,e.y-py
      local d=sqrt(dx*dx+dy*dy)
      if thick+r*.75-d>deep then
        deep=thick+r*.75-d
        if d>.01 then nx,ny=dx/d,dy/d else nx,ny=-(e.fx or 1),-(e.fy or 0) end
      end
    end
  end
  if not nx then e.wedged=nil return end
  if (e.passes or 0)>G.time then return end
  -- A step is short, so it cannot pass through a wall.
  local left,x,y=min(deep,max(.1,16*dt)),e.x,e.y
  while left>0 do
    local q=min(.2,left)
    left=left-q
    World.move(e,nx*q,ny*q,r)
  end
  e.z=World.z(e.x,e.y)
  -- Something behind the person stops him.
  if deep>.12 and (e.x-x)*nx+(e.y-y)*ny<.02 then
    e.wedged=(e.wedged or 0)+dt
    if e.wedged>TIGHT then e.wedged,e.passes=nil,G.time+SLIP end
  else e.wedged=nil end
end
-- The hero, his pets and all small creatures on the ground feel the body.
local function solid(m,dt)
  local w,h=m.wyrm,G.hero
  if m.under or m.pet then return end
  if not (h.shade or h.boat or h.air or h.fling) and h.hp>0 then
    -- The body gives way while a mark of this wyrm lies below the hero or close to him. No body holds him in a mark or moves him into one.
    local held=false
    for i=1,#G.zones do local q=G.zones[i] if q.source==m and G.inMark(q,h.x,h.y,.9) then held=true end end
    if held then h.passes=max(h.passes or 0,G.time+.5) else press(m,w,h,dt) end
  end
  for i=1,#G.mobs do
    local q=G.mobs[i]
    if not (q.wyrm or q.dead or q.boat or q.air or q.jump) and q.r<.5 and (q.lift or 0)<=0 and not (q.deed and q.deed.from) then press(m,w,q,dt) end
  end
end

-- Helpers -----------------------------------------------------------------------------------------------
-- Lead a wyrm onto a circle around x,y with the radius r in tiles. It runs around until its body lies on the circle, and holds there.
-- A second call with another radius or another middle changes the ring, and the body slides along. W.free ends it.
-- A ring that must follow a person can get a new middle in each frame.
-- o: speed in tiles per second, close for the change of the radius per second, time until the end, fn(m,'ring') when the body lies on the circle,
-- climb for the height in pixels that the head reaches when the body winds itself around a pillar.
-- It returns false when more than a quarter of the circle is blocked.
function W.ring(m,x,y,r,o)
  local w=m.wyrm
  if not w or w.dead or w.mode=='dig' then return false end
  if w.mode~='ring' then
    local bad=0
    for i=0,15 do if not World.clear(x+cos(i*pi/8)*r,y+sin(i*pi/8)*r,.1,m.boat) then bad=bad+1 end end
    if bad>4 then return false end
  end
  if o or w.mode~='ring' or r~=w.want then w.told=false end
  w.tx,w.ty,w.want=x,y,r
  if o or w.mode~='ring' then
    w.fast,w.close,w.time,w.fn,w.climb=o and o.speed or max(3.4,m.def.speed*1.3),o and o.close or .7,o and o.time,o and o.fn,o and o.climb or 0
  end
  if w.mode~='ring' then
    w.mode,w.cx,w.cy,w.r,w.on,w.closed,m.wind='ring',x,y,r,0,false,nil
    w.side=cos(w.yaw)*(w.y-y)-sin(w.yaw)*(w.x-x)<0 and 1 or -1
  end
  return true
end
-- End a ring or a pose that stays. A wyrm below the ground stays there until W.burst.
function W.free(m)
  local w=m.wyrm
  if w and w.mode=='ring' then w.mode,w.mx,w.my,w.high=nil,w.x,w.y,w.climb>0 end
  if slow[m.hold] then m.hold=nil end
end
-- Go into the ground and move below it to x,y. A second call changes the goal.
-- m.under is true when no link shows any more. Nobody can then hit the wyrm or aim at it.
-- o: speed below the ground, fn(m,'under') when the whole body waits at the goal.
-- It returns false for a wyrm that is stunned or rooted above the ground. A dive that has begun goes on.
function W.dig(m,x,y,o)
  local w=m.wyrm
  if not w or w.dead or w.phase=='shake' or w.phase=='leap' then return false end
  if w.mode~='dig' and ((m.stun or 0)>0 or (m.root or 0)>0) then return false end
  w.tx,w.ty=x,y
  if o or w.mode~='dig' then w.fast,w.fn=o and o.speed or 5,o and o.fn end
  if w.mode~='dig' then
    W.free(m)
    w.mode,w.phase,w.s,w.broke,w.laid,w.up,w.there,m.wind,m.hold='dig','dive',0,false,0,nil,false,nil,nil
    w.speed=1
  end
  return true
end
-- Put the whole body below the ground at once, for a wyrm that waits there. W.burst brings it up.
function W.bury(m) if m.wyrm then m.under=true bury(m.wyrm,m) end end
-- Come out of the ground at x,y. A wyrm above the ground digs there first.
-- o: time of the tremble before it, dx and dy for the direction, fn(m,x,y) when the head breaks the ground,
-- warn(m,x,y,time) when the tremble starts. time is the time until the head comes, so a pack can put a mark there.
function W.burst(m,x,y,o)
  local w=m.wyrm
  if not w or w.dead or w.phase=='shake' or w.phase=='leap' then return false end
  if w.mode~='dig' and not W.dig(m,x,y) then return false end
  w.tx,w.ty,w.up,w.there,w.fast=x,y,o or {},false,max(w.fast,6.5)
  w.laid=w.laid or 0
  return true
end
-- Return the link closest to x,y, the distance to the middle line of the body in tiles, the place there and the radius of the body.
-- Links below the ground do not count, so it returns nil while m.under is true. A creature without links counts as one link.
function W.near(m,x,y)
  local l=m.links
  if not l then return 0,sqrt((m.x-x)^2+(m.y-y)^2),m.x,m.y,m.r or .3 end
  local best,link,bx,by,at=1e9
  for i=0,N do
    local a,b=i*3,i*3+3
    if l[a+2]>-2 then
      local ax,ay=l[a],l[a+1]
      local px,py,u=ax,ay,0
      -- The last link before a hole has no neighbour, so it is a point.
      if i<N and l[b+2]>-2 then
        local dx,dy=l[b]-ax,l[b+1]-ay
        u=max(0,min(1,((x-ax)*dx+(y-ay)*dy)/max(1e-6,dx*dx+dy*dy)))
        px,py=ax+dx*u,ay+dy*u
      end
      local d=(x-px)^2+(y-py)^2
      if d<best then best,link,bx,by,at=d,u<.5 and i or i+1,px,py,i+u end
    end
  end
  if not link then return end
  return link,sqrt(best),bx,by,W.girth(m,at)
end
-- The part that a blow from x,y in the direction fx,fy meets, with the results of W.near. Inside a ring, the blow meets the link in front.
-- The weak place wins when it is in front and in reach. reach is the greatest distance to the edge of the body, in tiles.
function W.aim(m,x,y,fx,fy,reach)
  local link,d,a,b,r=W.near(m,x,y)
  local l=m.links
  if not (link and l) then return link,d,a,b,r end
  local s=m.wyrm.body.soft
  if s and l[s*3+2]>-2 then
    local u,v=l[s*3]-x,l[s*3+1]-y
    local far,q=sqrt(u*u+v*v),W.girth(m,s)
    if far-q-.26<=reach and u*fx+v*fy>.25*far then return s,far,l[s*3],l[s*3+1],q end
  end
  local i,_,u,v,q=W.near(m,x+fx*.8,y+fy*.8)
  local far=sqrt((u-x)^2+(v-y)^2)
  if far-q-.26<=reach then return i,far,u,v,q end
  return link,d,a,b,r
end
-- The radius of the body at a link, in tiles.
function W.girth(m,i) local w=m.wyrm return w and girth(w.o,i)*w.k/TILE or m.r or .3 end
-- Show the link i as the weak place of the body, or none when i is nil. 0 is the forehead and 16 the end of the tail.
-- The rules find it as m.wyrm.body.soft and compare it with the link that W.near returns.
function W.soft(m,i) if m.wyrm then m.wyrm.body.soft=i end end
-- Let a wyrm lie on its side, or let it stand up again with on=nil. The rules hold it in its place with m.stun.
function W.lie(m,on) if m.wyrm then m.wyrm.lying=on or nil end end
-- The place for a sign over the head, as an entity with x, y, z and tall. It has the stun, the root and the fear of the creature too.
-- The head can lie 3 tiles away from the place of the creature. Another creature gets itself back.
function W.head(m)
  local w=m.wyrm
  if not w then return m end
  local q=w.crown or {}
  local up=not m.under
  w.crown,q.x,q.y,q.z,q.tall,q.stun,q.root,q.fear=q,w.hx,w.hy,w.hz,w.tall,up and m.stun,up and m.root,up and m.fear
  return q
end
-- The place of the open mouth: x and y in tiles and the height in pixels, then the direction of the breath.
function W.mouth(m)
  local w=m.wyrm
  if not w then return m.x,m.y,14,m.fx,m.fy end
  local b,h=w.body,13*(w.o.big or 1)
  local c=cos(b.pitch)
  local X,Y=(b.x[0]+cos(b.yaw)*c*h)*w.k/32,(b.y[0]+sin(b.yaw)*c*h)*w.k/32
  local dx,dy=cos(b.yaw)+sin(b.yaw),cos(b.yaw)-sin(b.yaw)
  return w.x+X+Y,w.y+X-Y,(b.z[0]-sin(b.pitch)*h)*w.k*UP/TILE,dx/sqrt(2),dy/sqrt(2)
end

-- Scene -------------------------------------------------------------------------------------------------
-- Each part of a wyrm is an entity of its own with its own depth, so a person can stand between two bends.
local SE,CE=.5,cos(pi/6)   -- The camera looks down at 30 degrees.
local spent,held=0,0       -- The shapes that all wyrms drew in this frame, and the shapes that the next one in turn still gets.
local lively={blind=true,long=true,centipede=true,sea=true}  -- These heads have parts that never rest.
local function floats(n) return ffi.new('float[?]',n) end
local function split(w,look)
  w.parts,w.shapes,w.late,w.new,w.shot,w.rides,w.lx,w.ly={},look.shapes,0,0,0,0,floats(N+1),floats(N+1)
  for n=1,PARTS do
    local from,to=CUTS[n],CUTS[n+1]
    local l=w.grown==1 and look.parts[n] or G.grow(look.parts[n],w.grown)
    local p={look=l,from=from,to=to,last=to-from+(n==1 and 3 or 1),fresh=true,ax=0,ay=0,seen=floats(to-from+1)}
    for _,k in ipairs{'nx','ny','ox','oy'} do p[k]=floats(p.last+1) end
    p.figure={look=p.look,key=0,angle=0,v=0,wind=0,hit=0,follow=0,fall=0,pose={body=w.body,ax=0,ay=0,az=0}}
    w.parts[n]=p
  end
end
-- Write the place of a point on the screen into the list of a part. x, y and z are pixels at size 1.
local function pin(w,p,j,x,y,z) local k=w.k p.nx[j],p.ny[j]=w.sx+y*k,w.sy+x*k*SE-z*k*CE end
-- Put the middle of the picture of a part at px,py on the screen, with the depth d in the scene.
-- z is the height of the ground below the front link, and lift is the height of the picture above it. The scene needs both for its order.
local function stand(w,p,px,py,d)
  local foot=floor(d*8-w.base+.5)
  p.px,p.py,p.x,p.y,p.depth2,p.z,p.lift=px,py,(d+px/16)/2,(d-px/16)/2,d,d*8-foot,foot-py
end
-- True while the body is around a pillar.
local function winds(w) return w.mode=='ring' and w.climb>0 end
-- A pure movement needs no new picture, so the old one moves along. A new picture follows when a link leaves its place in the old one.
local OFF=.6               -- The largest error of a link in pixels. Between two parts it is at most twice as large.
local function part(w,p,draw)
  local b,k=w.body,w.k
  local o,from,to=w.o,p.from,p.to
  local fresh=p.fresh
  local x0,y0,x1,y1,deep,front,cam,count,hole=1e9,1e9,-1e9,-1e9,0,-1e9,0,0,-1e9
  for i=from,to do
    local j=i-from
    local x,z=b.x[i],b.z[i]+b.g[i]
    pin(w,p,j,x,b.y[i],z)
    if b.s[i]~=p.seen[j] then fresh=true end
    if b.s[i]>0 then
      local sx,sy=p.nx[j],p.ny[j]
      x0,y0,x1,y1=min(x0,sx),min(y0,sy),max(x1,sx),max(y1,sy)
      deep,front,cam,count=deep+x,max(front,x),cam+x*CE+z*SE,count+1
      if b.s[i]<1 then hole=max(hole,w.at[i]) end
    end
  end
  p.on=false
  if count==0 then p.fresh,w.behind=true,nil return end
  -- The back of the middle link, the nose and the crown show how the part turns.
  local m=floor((from+to)/2)
  local r=b.r[m]*1.7
  pin(w,p,to-from+1,b.x[m]+b.ux[m]*r,b.y[m]+b.uy[m]*r,b.z[m]+b.g[m]+b.uz[m]*r)
  if from==0 then
    local cy,sy,cp,sp,cr,sr=cos(b.yaw),sin(b.yaw),cos(b.pitch),sin(b.pitch),cos(b.roll),sin(b.roll)
    local z=b.z[0]+b.g[0]
    pin(w,p,to+2,b.x[0]+cy*cp*15,b.y[0]+sy*cp*15,z-sp*15)
    pin(w,p,to+3,b.x[0]+(cy*sp*cr+sy*sr)*10,b.y[0]+(sy*sp*cr-cy*sr)*10,z+cp*cr*10)
  end
  -- Numbers that change the shapes without a movement of the links.
  local sign,feet=floor((b.fall+b.lie)*28),legged(o)
  if from==0 then sign=sign+floor(b.jaw*8)*40+floor(b.light*8)*800+b.head*2e8+(lively[o.head] and floor(b.time*32)*8000 or 0) end
  if feet then sign=sign+floor(b.pace*6)*2e6 end
  if b.shut then sign=sign+1e8 end
  if b.soft and b.soft>=from and b.soft<=to then sign=sign+(1+b.soft)*4e8+floor(max(0,sin(TAU*3*b.time))*3)*1e10 end
  if sign~=p.sign or feet and abs(b.step-p.step)*64*k*b.pace>1 then fresh=true end
  local dx,dy=0,0
  if not fresh then
    local n=to-from
    for j=0,n do dx,dy=dx+p.nx[j]-p.ox[j],dy+p.ny[j]-p.oy[j] end
    dx,dy=dx/(n+1),dy/(n+1)
    for j=0,p.last do if abs(p.nx[j]-p.ox[j]-dx)>OFF or abs(p.ny[j]-p.oy[j]-dy)>OFF then fresh=true break end end
  end
  local px,py=p.ax+dx,p.ay+dy
  if fresh then px,py=floor(x0+x1+.5)/2,floor(y0+y1+.5)/2 end
  -- The ground in front of an entity hides it, so the depth follows the front link of a long part.
  -- A part that goes into the ground stands in front of the pit.
  local d=max(w.x+w.y+max(deep/count,front-24/k)*k/16,hole-.8)
  -- At a seam, the part that is closer to the camera covers the end of the other one.
  local q=w.behind
  if q and to<N and abs(d-q)<1.6 then
    local i,j=to-1,to+1
    if (b.x[i]-b.x[j])*CE+(b.z[i]+b.g[i]-b.z[j]-b.g[j])*SE>0 then d=max(d,q+.004) else d=min(d,q-.004) end
  end
  -- A part above another one covers it, but the hero inside a ring stays in front of the part behind him.
  if not winds(w) then for i=from,to do
    local j=b.on[i]
    if j>to then for n=1,PARTS do
      local e=w.parts[n]
      if e.on and j>=e.from and j<=e.to and e.depth2>=d and not (G.hero.x+G.hero.y>d and G.hero.x+G.hero.y<e.depth2+.004) then d=e.depth2+.004 end
    end end
  end end
  w.behind=d
  p.x,p.y,p.z,p.depth2=(d+px/16)/2,(d-px/16)/2,d*8-py,d
  if not draw.visible(p) then p.fresh=true return end
  p.on=true
  stand(w,p,px,py,d)
  if fresh then
    local q=p.figure
    p.fresh,p.ax,p.ay,p.sign,p.step=false,px,py,sign,b.step
    ffi.copy(p.ox,p.nx,(p.last+1)*4) ffi.copy(p.oy,p.ny,(p.last+1)*4)
    for i=from,to do p.seen[i-from]=b.s[i] end
    local s=q.pose
    s.ax,s.ay,s.az=(px-w.sx)*2,(py-w.sy)*2,cam/count*2*k
    q.key=q.key+1
    spent,w.new=spent+p.look.shapes,w.new+1
    Stage.show(q,'soon')
  end
end
-- Lamps for the dark: one at the eyes, and one at each foot of a centipede that glows.
local function glimmer(w,draw)
  local b,k,o=w.body,w.k,w.o
  if b.fall<.5 and b.s[0]*b.head>0 and o.head~='blind' and not b.shut then
    local h=8*(o.big or 1)
    local X,Y=(b.x[0]+cos(b.yaw)*h)*k/32,(b.y[0]+sin(b.yaw)*h)*k/32
    draw.lamp(w.x+X+Y,w.y+X-Y,w.base+(b.z[0]+b.g[0])*k*CE-8,w.gleam)
  end
  if o.tips and b.fall<1 then for i=1,N-1 do if b.s[i]==1 then for d=0,1 do
    local x,y,lift=foot(b,i,0,d)
    local tx,ty,tz,ux,uy,uz=b.tx[i],b.ty[i],b.tz[i],b.ux[i],b.uy[i],b.uz[i]
    local low=lift-min(b.r[i]+2.5,b.z[i])
    local X,Y=(b.x[i]+tx*x+(uy*tz-uz*ty)*y+ux*low)*k/32,(b.y[i]+ty*x+(uz*tx-ux*tz)*y+uy*low)*k/32
    draw.lamp(w.x+X+Y,w.y+X-Y,w.base+(b.z[i]+b.g[i]+tz*x+(ux*ty-uy*tx)*y+uz*low)*k*CE-10,o.tips)
  end end end end
end
local dark=false           -- True when the light map shows lamps.
local SHARE=.8             -- The part of the budget that the wyrms can use.
local BEAT=1/45            -- A body that moves fast gets new pictures after this time, in seconds.
-- All parts of a body show the same moment. A body that waits keeps its pictures and moves along as a whole.
-- first is true for the body that waited longest for its turn. It always gets its pictures.
local function show(w,e,draw,first)
  local look=e.look
  if type(look)~='table' or not look.whole then return end
  if not w.parts then split(w,look.whole) end
  local b,k,o,parts,lx,ly=w.body,w.k,w.o,w.parts,w.lx,w.ly
  w.sx,w.sy=(w.x-w.y)*16,(w.x+w.y)*8-w.base
  -- How far the whole body moved on the screen since the last frame.
  local mx,my,count=0,0,0
  for i=0,N do
    local x,y=w.sx+b.y[i]*k,w.sy+b.x[i]*k*SE-(b.z[i]+b.g[i])*k*CE
    if b.s[i]>0 then mx,my,count=mx+x-lx[i],my+y-ly[i],count+1 end
    lx[i],ly[i]=x,y
  end
  local now,seen=first or spent+held+w.shapes<=Stage.budget*SHARE,false
  if first then held=0 end
  local late=not now
  -- In a run, all parts need new pictures all the time. So the body moves along in one frame of two. A blow and a burst show each frame.
  if w.late==0 and w.new>2 and w.rides<3 and G.time-w.shot<BEAT and w.pose.hit<.05 and w.mode~='dig' then now=false end
  -- The stage can drop a picture. The body then needs all of them again.
  for n=1,PARTS do local p=parts[n] if p.on then seen=true if p.figure.cell.key~=p.figure.key then p.fresh,now=true,true end end end
  if Stage.off then now=false end
  -- A body that comes into the view does not wait.
  if now or not seen then
    w.behind,w.late,w.new,w.rides,w.shot=nil,0,0,0,G.time
    for n=PARTS,1,-1 do part(w,parts[n],draw) end
  else
    w.rides=w.rides+1
    if late then w.late=w.late+1 end
    if count>0 then
      mx,my=mx/count,my/count
      for n=1,PARTS do local p=parts[n] if p.on then stand(w,p,p.px+mx,p.py+my,p.depth2+my/8) end end
    end
  end
  for n=PARTS,1,-1 do
    local p=parts[n]
    if p.on then
      p.flash,p.recoilX,p.recoilY,p.pushX,p.pushY,p.tint,p.alpha=e.flash,e.recoilX,e.recoilY,e.pushX,e.pushY,e.tint,e.alpha
      -- A tree in front of a foe lets it shine through. A pillar inside the body stays solid.
      p.fx,p.fy,p.side=e.fx,e.fy,not winds(w) and e.side or nil
      Stage.show(p.figure)
      draw.push(p)
    end
  end
  if b.light>.05 and e.wyrm then
    local x,y,z=W.mouth(e)
    w.flare[4]=52*b.light
    draw.lamp(x,y,w.base+z,w.flare)
  end
  -- Each link has a soft shadow. It is weak below a link that is high above the ground.
  for i=0,N do if b.s[i]>0 then
    local X,Y,high=b.x[i]*k/32,b.y[i]*k/32,b.z[i]*k
    local wide=b.r[i]*k*(i==0 and 1.3 or 1)
    if wide>1.6 then
      local q=draw.temp()
      q.x,q.y,q.z=w.x+X+Y,w.y+X-Y,w.base+b.g[i]*k*CE
      q.shadow,q.alpha,q.depth2=wide<4.5 and 1 or wide<8 and 2 or wide<13 and 3 or 4,floor(max(0,1-high/110)*(e.alpha or 255)*.36),q.x+q.y-1.4
      draw.push(q)
      if o.lamp and (i==0 or i%5==1) then draw.lamp(q.x,q.y,q.z+high,o.lamp) end
    end
  end end
  if dark then glimmer(w,draw) end
  -- The measurement of the game asks the figure of the creature for its last picture. It has none, so the turns of the body count.
  local cell=e.figure and e.figure.cell
  if cell and w.rides==0 then cell.key,cell.drawn=e.figure.key,cell.seen end
end
-- A wyrm shows through its parts only. Its creature leaves the list of the scene, because a tree in front of it becomes transparent.
local function leave(list,m,draw)
  for i=1,#list do if list[i]==m then
    local q=draw.temp()
    q.x,q.y,q.z,q.depth=m.x,m.y,m.z,m.depth
    list[i]=q
    return
  end end
end
-- Move the ring and the bar of a creature to its head. The ring lies on the ground, so it does not show while the body is around a pillar.
local function badge(w,m,draw)
  if (m.ring or w.metal) and not m.under and not winds(w) then
    local q=draw.temp()
    q.x,q.y,q.z,q.ring,q.metal,q.halo,q.depth2=w.hx,w.hy,w.hz,m.ring,w.metal,m.halo,w.hx+w.hy-1.3
    draw.push(q)
    if w.metal then draw.lamp(w.hx,w.hy,w.hz+4,w.metal.glow) end
  end
  if m.bar and not m.under then
    local q=draw.temp()
    q.x,q.y,q.z,q.bar,q.wide,q.tall,q.depth2=w.hx,w.hy,w.hz,m.bar,m.wide,w.tall,w.hx+w.hy+3
    draw.push(q)
  end
  m.ring,m.bar=nil,nil
end
local ground
do
  -- Pieces of ground. Equal pieces share one picture. The list has a picture for each of the n sizes.
  local pieces={}
  local function piece(what,soil,v,k,n)
    k=floor(k*8+.5)/8
    local id=what..soil..v..k
    local l=pieces[id]
    if not l then
      l={}
      local look=M.look('wyrm_ground',{what=what,soil=soil,v=v,k=k})
      n=n or 5
      for i=1,n do l[i]={look=look,key=i,angle=0,v=0,wind=0,hit=0,follow=0,fall=0,pose={u=i/n}} end
      pieces[id]=l
    end
    return l
  end
  local function stack(h,name,list,u,depth,draw)
    local e=h[name]
    if not e then e={look=true} h[name]=e end
    local q=list[max(1,min(#list,ceil(u*#list)))]
    e.x,e.y,e.z,e.figure,e.depth2=h.x,h.y,World.z(h.x,h.y),q,h.x+h.y+depth
    if draw.visible(e) then Stage.show(q,true) draw.push(e) end
  end
  function ground(draw)
    for i=1,#holes do local h=holes[i] if h.t>0 then
      if not h.made then h.made=true h.pits,h.lips=piece('pit',h.soil,0,h.k),piece('lip',h.soil,0,h.k) end
      local u=min(1,h.age/.12)*min(1,h.t/.6)
      stack(h,'pit',h.pits,u,-.95,draw) stack(h,'lip',h.lips,u,.42,draw)
    end end
    for i=1,#sprays do local h=sprays[i] if h.t>0 then
      if not h.made then h.made=true h.list=piece('spray',h.soil,i%2,h.k,12) end
      stack(h,'spray',h.list,h.age/h.life,.6,draw)
    end end
    for i=1,#mounds do local h=mounds[i] if h.t>0 then
      if not h.made then h.made=true h.list=piece('mound',h.soil,h.v,h.k) end
      stack(h,'mound',h.list,h.grows and min(1,.2+h.age/h.life) or min(1,h.age/.14)*min(1,h.t/(h.life*.55)),h.grows and .1 or -.35,draw)
    end end
  end
end

-- Moments -------------------------------------------------------------------------------------------------
function P.game(game,kit)
  G,World,Motion=game,require 'world',require 'motion'
  local D=require 'defs'
  soilOf,floorOf={},{field='earth',mire='earth',planks='earth',dock='water',waterpool='water',frost='snow',lavapool='ash'}
  for name,i in pairs(D.t) do soilOf[i]=kinds[name] end
  for i,name in ipairs(D.floors) do floorOf[i]=floorOf[name] or D.soils and D.soils[name] end
  G.wyrm=W
  W.follow=follow
  -- The ground is whole again in a new game.
  local function heal() for _,l in ipairs{holes,mounds,sprays} do for i=1,#l do l[i].t=0 end end end
  G.on('new',heal) G.on('load',heal)
  -- The numbers of a blow fly up from the head.
  local float=G.float
  function G.float(e,...) if e.wyrm and not e.body then lend(e) float(e,...) lend(e) else float(e,...) end end
  local Cast
  G.on('spawn',function(m)
    Cast=Cast or require 'cast'
    local c=Cast[m.def.look]
    if not c or c.model~='wyrm' then return end
    -- During a ring, a dig, a burst or a pose that stays, the creature has no will of its own. Its own rules still run first.
    if not m.def.wyrm then
      m.def.wyrm=true
      local own=m.def.update
      m.def.update=function(m,dt) local done=own and own(m,dt) return m.wyrm.mode~=nil or slow[m.hold]~=nil or done end
    end
    m.shadow=nil
    new(m,c.o)
    follow(m,0)
  end)
  -- The body on the ground keeps the figure of the creature, and the figure leads to the links.
  G.on('kill',function(m) local w=m.wyrm if w and m.figure then w.dead=0 m.figure.wyrm=w end end)
  G.on('update',function(dt)
    for i=1,#G.mobs do local m=G.mobs[i] if m.wyrm then follow(m,dt) solid(m,dt) end end
    for i=1,#G.bodies do
      local q=G.bodies[i]
      local w=q.figure and q.figure.wyrm
      if w then
        fall(w,dt)
        -- The hero can search a dead wyrm at each of its links.
        q.links,q.wyrm=w.links,w
        local link,_,x,y=W.near(q,G.hero.x,G.hero.y)
        if link then q.x,q.y,q.z=x,y,World.z(x,y) end
      end
    end
    for i=1,#holes do local h=holes[i] h.t,h.age=h.t-dt,(h.age or 0)+dt end
    for i=1,#mounds do local h=mounds[i] h.t,h.age=h.t-dt,h.age+dt end
    for i=1,#sprays do local h=sprays[i] h.t,h.age=h.t-dt,h.age+dt end
  end)
  -- The wyrms take their shapes from the budget of the frame. The stage sets a new budget after each frame.
  -- When it does not, the next frame gets the old one back.
  local whole,left
  local function some()
    for i=1,#G.mobs do if G.mobs[i].wyrm then return true end end
    for i=1,#G.bodies do local q=G.bodies[i].figure if q and q.wyrm then return true end end
    return #holes+#mounds+#sprays>0
  end
  G.on('scene',function(scene,draw)
    if left and Stage.budget==left then Stage.budget=whole end
    left=nil
    -- Without a wyrm and without broken ground, there is nothing to draw.
    if not some() then return end
    Stage=Stage or require 'stage'
    spent,dark=0,(scene.lampPower or 0)>.05
    ground(draw)
    local first,late=nil,0
    for i=1,#G.mobs do local w=G.mobs[i].wyrm if w and (w.late or 0)>late then first,late=w,w.late end end
    for i=1,#G.bodies do local w=G.bodies[i].wyrm if w and (w.late or 0)>late then first,late=w,w.late end end
    held=first and first.shapes or 0
    -- Nothing tells where a wyrm below the ground is, apart from its mound.
    for i=1,#G.mobs do local m=G.mobs[i] if m.wyrm then leave(scene.list,m,draw) badge(m.wyrm,m,draw) show(m.wyrm,m,draw,m.wyrm==first) end end
    for i=1,#G.bodies do local b=G.bodies[i] local q=b.figure if q and q.wyrm and not b.hidden then show(q.wyrm,b,draw,q.wyrm==first) end end
    whole=Stage.budget
    left=max(whole*.3,whole-spent)
    Stage.budget=left
  end)
end

-- The name, the words and the bar of a wyrm stand at its head too.
-- The small map shows no dot for a wyrm below the ground, because its place is far away while the interface draws.
local FAR=1e6
function P.ui(U)
  local hud=U.hud
  function U.hud()
    for i=1,#G.mobs do local m=G.mobs[i] if m.wyrm then lend(m) if m.under then m.x=m.x+FAR end end end
    hud()
    for i=1,#G.mobs do local m=G.mobs[i] if m.wyrm then if m.under then m.x=m.x-FAR end lend(m) end end
  end
end

function P.models(models,k)
  M,kit,Rig=models,k,k.Rig
  limb,ball,egg,tri,quad,dot,bond,joint,spot,stretch,Z,NODE=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond,Rig.joint,Rig.spot,Rig.stretch,Rig.Z,Rig.N
  M.wyrm_ground={build=buildGround,move=moveGround,acts={}}
  M.wyrm={build=build,move=move,acts={'bite','heavy','sweep','roar','breath','coil','rise','sleep','gnaw','dig','burst','flinch','look','shake','yawn'},idle={{'look',3.4},{'shake',.9},{'yawn',2.2}}}
end
function P.motion(T)
  T.others.wyrm,T.clocks.wyrm={PATH,LAPS},.22
end

-- Speed ----------------------------------------------------------------------------
-- The heaviest fight of these bodies: a ring around the hero, and two more wyrms that run, breathe and dig.
function P.trial(T)
  T.scene('wyrms','a wyrm in a ring around the hero, and two that run and dig',function()
    T.go(238,212) T.alone() T.hour(12) T.weather 'clear'
    -- This pack has no creatures of its own, so the scene makes them.
    local X=require 'data'
    for _,look in ipairs{'orm','fafnir','centipede'} do
      local id='trial_'..look
      X.creatures[id]={id=id,name='Trial',look=look,hp=900,lo=1,hi=2,ar=4,speed=2.8,time=1.4,reach=2.4,sight=9,gold=0,side='foe',size=4,xp=1}
      T.creatures(id)
    end
    local h,fight,ring,at,i=G.hero,T.fight(),G.mobs[1],3,0
    return function(t)
      fight(t)
      W.ring(ring,h.x,h.y,3)
      if t<at then return end
      i,at=i+1,at+2.5
      local m,x,y=G.mobs[2+i%2],h.x+cos(i*2)*3,h.y+sin(i*2)*3
      if i%3==0 then G.act(m,'breath',2) elseif i%3==1 then W.burst(m,x,y,{time=.6}) else G.act(m,'heavy',1.4,.8) end
    end
  end)
end

-- Looks ----------------------------------------------------------------------------
-- The options of a look. Each one is absent or has the value after its name when a row does not give it.
-- Body: thick 7 is the largest radius, neck .78 is the part of it at the head, taper .4 is the part of the body where the tail starts,
-- gap 11.5 is the distance between two links, and k is the size of the whole creature.
-- Parts: head is wyrm, blind, long, centipede or sea. big 1 is the size of the head.
-- skin is scale, ring or plate. back is spike, shard, sail, mane, thorn, star or none. tail is point, shard, blade, fluke, tuft, star or legs.
-- legs is none, short for two pairs, or many for the centipede.
-- A part has at most 70 shapes and the whole wyrm at most 260. The test of the pack counts them for each look.
-- The many legs need 112 shapes, so they fit only with the skin plate and the back none. Look at the back star and the back shard with care.
-- Stance: low keeps the head near the ground, and tilt turns the head up or down.
-- Head: crown adds horns, broken cuts one horn, ram bends the horns around the cheeks, chew is a root between the jaws, and helm with trim is a helmet.
-- Body colours: c for the sides, c2 for the back, belly, and c3 for the warts of rings. band colours each third link, and gold puts coins on the flanks.
-- soft and crack are the colours of the weak place that G.wyrm.soft shows.
-- Light: glow is the colour in the open mouth. lamp and tips are {red,green,blue,range} for the body and for the feet of a centipede.
-- The backs, heads and tails take ice, stars, fin, mane, spike, horn, beard, shell, fang, limb and claw for their colours. thin lets light through the fins.
function P.cast(add)
  -- The wyrms of the snow, the sand and the dark.
  add('rime_wyrm','wyrm',{c=0xcce0fc,c2=0x6ca2e6,belly=0xf6fbff,spike=0x8ad0ff,ice={0xe4f8ff,0x9ad8ff,0x5a9ce8},horn=0xe6f6ff,eye=0x4ae0ff,glow=0x8af0ff,back='shard',tail='shard',beard=0xbfeaff,lamp={110,190,255,36},k=1.25})
  add('blind_wyrm','wyrm',{head='blind',c=0xc08a68,c2=0x9a6650,c3=0xe0b088,belly=0xe8c8a4,lip=0xb04a50,glow=0xffd080,skin='ring',back='none',tilt=-.32,neck=1,thick=7.4,k=1.2})
  add('gloam_wyrm','wyrm',{c=0x2e2654,c2=0x1c1736,belly=0x4c3a80,spike=0x8a6ad8,horn=0x6a58a0,eye=0xf07aff,glow=0xc070ff,stars={0xf2f4ff,0xb48aff,0x8ae4ff},lamp={140,120,255,44},back='star',tail='star',k=1.25})
  -- The great ones.
  add('orm','wyrm',{c=0x4a6a4e,c2=0x34503e,belly=0xf4d480,band=0xb8923c,spike=0xd8ccb0,eye=0xffb02a,glow=0xb8f04a,crown=true,broken=true,beard=0xb8b098,tail='blade',big=1.08,k=1.76})
  add('fafnir','wyrm',{c=0x565e74,c2=0x3c4056,belly=0xc88a2c,spike=0xe0ac3c,horn=0xf1e6c8,helm=0xd89a2c,trim=0xffe48a,gold=0xffc83c,eye=0x9aff4a,glow=0x9aff4a,legs='short',claw=0x2c2620,taper=.5,thick=7.6,k=1.35})
  add('nidhogg','wyrm',{c=0x3a343c,c2=0x262028,belly=0x7a2e36,band=0x7a2e36,spike=0xcabfa0,horn=0xcabfa0,eye=0xd8ff4a,glow=0xd8ff4a,back='thorn',ram=true,chew=0xe8dcb8,tail='blade',k=1.4})
  -- The water and the east.
  add('sea_wyrm','wyrm',{head='sea',c=0x1f6a72,c2=0x175058,belly=0xb8d8a8,fin=0xa84e30,fin2=0xf0b060,fin3=0x8a3c34,thin=true,eye=0xffe14a,glow=0x7ae4ff,back='sail',tail='fluke',k=1.3})
  add('river_dragon','wyrm',{head='long',c=0x2f9a86,c2=0x1f746e,belly=0xf4e8c4,mane=0xf0b93a,mane2=0xe8603a,horn=0xe8d8b0,eye=0xffe04a,glow=0xffc040,back='mane',tail='tuft',legs='short',claw=0xf0d060,thick=6,k=1.05})
  add('centipede','wyrm',{head='centipede',shell=0xc8401c,shell2=0x5a1a14,fang=0xf0b040,soft=0xf4dcb8,c=0x6a2a22,c2=0x3a1a1c,belly=0x9a4e2a,limb=0xc86428,limb2=0xf09a44,glow=0xffd060,eye=0xffe04a,claw=0x3a1418,skin='plate',back='none',legs='many',tail='legs',tips={255,190,80,13},low=true,big=1.22,neck=.92,taper=.6,thick=6.2,k=1.3})
end
return P
