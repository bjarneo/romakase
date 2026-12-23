-- Tools for body plans that blend key poses. fiends.lua, gloomkin.lua and hound.lua use them.
local Rig=require 'rig'
local P={}
local sin,cos,pi,max,min,sqrt,floor=math.sin,math.cos,math.pi,math.max,math.min,math.sqrt,math.floor
local TAU=2*pi
local aim,spot,stretch,N,ROOT=Rig.aim,Rig.spot,Rig.stretch,Rig.N,0

-- A soft step from 0 to 1 between a and b, and a step that goes back to 0 between c and d.
local function ease(a,b,u) u=max(0,min(1,(u-a)/(b-a))) return u*u*(3-2*u) end
function P.bump(a,b,c,d,u) return ease(a,b,u)*(1-ease(c,d,u)) end
function P.mix(a,b,k) return a+(b-a)*k end
P.ease=ease
-- A pose is a list of numbers with names, and normal has the numbers of a body at rest.
-- pose makes a key pose from the numbers that differ. to blends a pose into q, and start sets q to the normal pose.
function P.poser(normal)
  local names={}
  for n in pairs(normal) do names[#names+1]=n end
  table.sort(names)
  local count=#names
  local function pose(t,base)
    local q={}
    for n,v in pairs(base or normal) do q[n]=v end
    for n,v in pairs(t) do assert(q[n],n) q[n]=v end
    return q
  end
  local function to(q,p,w)
    if w<=0 then return end
    for i=1,count do local n=names[i] local v=q[n] q[n]=v+(p[n]-v)*w end
  end
  local function start(q) for i=1,count do local n=names[i] q[n]=normal[n] end end
  return pose,to,start
end
-- Blend the rise, the blow and the way back into q. The present pose gets what the three weights leave.
function P.strike(to,q,rise,w,hit,h,after,f)
  local left=1-f
  if w>0 and left-h>0 then to(q,rise,min(1,w/(left-h))) end
  if h>0 and left>0 then to(q,hit,min(1,h/left)) end
  to(q,after,f)
end
-- The weights of a blow that comes without a moment in the rules, from the progress of the movement.
function P.swing(u) return ease(0,.3,u)*(1-ease(.4,.5,u)),ease(.4,.5,u)*(1-ease(.56,.7,u)),ease(.56,.7,u)*(1-ease(.74,1,u)) end
-- The weights of the moment before this one. The phase of a blow goes from -1 for the rise over 0 for the blow to 1 for the way back.
-- step is a part of this way. Return the three weights and the phase.
function P.before(w,h,f,step)
  local all=w+h+f
  local phase=(w>0 and -w or f)/all-step
  if phase<0 then return min(1,-phase)*all,max(0,1+phase)*all,0,phase end
  return 0,(1-phase)*all,phase*all,phase
end

-- The place of a point of a node in the axes of the root.
function P.place(n,x,y,z)
  n=n*12
  local a=N[n]*x+N[n+1]*y+N[n+2]*z+N[n+3]-N[3]
  local b=N[n+4]*x+N[n+5]*y+N[n+6]*z+N[n+7]-N[7]
  local c=N[n+8]*x+N[n+9]*y+N[n+10]*z+N[n+11]-N[11]
  local k=1/(N[0]*N[0]+N[4]*N[4]+N[8]*N[8])
  return (N[0]*a+N[4]*b+N[8]*c)*k,(N[1]*a+N[5]*b+N[9]*c)*k,(N[2]*a+N[6]*b+N[10]*c)*k
end
-- Bend two bones of the lengths a and b from one point to another one, in the axes of the root. The middle joint turns
-- to px,py,pz. The x axes of the nodes n1 and n2 lie along the bones. Return the place of the end.
function P.reach(n1,n2,sx,sy,sz,x,y,z,a,b,px,py,pz)
  local vx,vy,vz=x-sx,y-sy,z-sz
  local D=max(.1,sqrt(vx*vx+vy*vy+vz*vz))
  local most=(a+b)*.995
  if D>most then local k=most/D vx,vy,vz,D=vx*k,vy*k,vz*k,most end
  local ux,uy,uz=vx/D,vy/D,vz/D
  local k=px*ux+py*uy+pz*uz
  px,py,pz=px-k*ux,py-k*uy,pz-k*uz
  local u=max(-a,min(a,(a*a-b*b+D*D)/(2*D)))
  local h=sqrt(max(0,a*a-u*u))/max(.05,sqrt(px*px+py*py+pz*pz))
  local ex,ey,ez=ux*u+px*h,uy*u+py*h,uz*u+pz*h
  aim(n1,ROOT,sx,sy,sz,ex,ey,ez)
  aim(n2,ROOT,sx+ex,sy+ey,sz+ez,vx-ex,vy-ey,vz-ez)
  return sx+vx,sy+vy,sz+vz
end
-- Turn a node up until a point on its x axis at the way l has the height least above the ground, such as the tip of a claw.
-- The node keeps its place, its size and its turn around the x axis.
function P.above(n,l,least)
  local i=n*12
  local k=N[2]*N[2]+N[6]*N[6]+N[10]*N[10]
  local h=(N[2]*(N[i+3]-N[3])+N[6]*(N[i+7]-N[7])+N[10]*(N[i+11]-N[11]))/k
  local ax,ay,az=N[i],N[i+4],N[i+8]
  local d=(N[2]*ax+N[6]*ay+N[10]*az)/k
  if h+d*l>=least then return end
  -- The rise of the axis for one unit. The part that lies flat changes, so that the length of the axis stays.
  local a=(ax*ax+ay*ay+az*az)/k
  local up=min((least-h)/l,.98*sqrt(a))
  local flat=sqrt(max(0,a-up*up)/max(1e-4,a-d*d))
  ax,ay,az=(ax-d*N[2])*flat+up*N[2],(ay-d*N[6])*flat+up*N[6],(az-d*N[10])*flat+up*N[10]
  N[i],N[i+4],N[i+8]=ax,ay,az
  -- Bring the two other axes back to a right angle: first z, then y.
  a=1/max(1e-9,ax*ax+ay*ay+az*az)
  for j=2,1,-1 do
    local x,y,z=N[i+j],N[i+4+j],N[i+8+j]
    local was=x*x+y*y+z*z
    local e=(x*ax+y*ay+z*az)*a
    x,y,z=x-e*ax,y-e*ay,z-e*az
    if j==1 then
      local u,v,w=N[i+2],N[i+6],N[i+10]
      e=(x*u+y*v+z*w)/max(1e-9,u*u+v*v+w*w)
      x,y,z=x-e*u,y-e*v,z-e*w
    end
    e=sqrt(was/max(1e-9,x*x+y*y+z*z))
    N[i+j],N[i+4+j],N[i+8+j]=x*e,y*e,z*e
  end
end
-- Smoke and mist: soft spots without an outline, which join into one cloud. Each solid shape hides them.
-- A puff faces the camera. The half axis u,v of its ellipse lies in the picture, and w is the other half axis. All three are pixels.
-- power is 1 for a dense puff. Record its shape with Rig.mist at the middle of the node n and with the radius 1.
function P.puff(n,u,v,w,power)
  local l=w/max(1e-6,sqrt(u*u+v*v))
  n=n*12
  N[n],N[n+1],N[n+2],N[n+4],N[n+5],N[n+6],N[n+8],N[n+9],N[n+10]=u,-v*l,0,v,u*l,0,0,0,Rig.k
  Rig.Z[n/12]=power
end
-- Mist on the ground: a wide spot, and puffs that leave its rim, rise and fade. It uses the nodes n to n+count.
function P.mist(s,n,count,c) for i=0,count do s.node=n+i Rig.mist(s,0,0,0,1,1,c) end end
-- Place the mist around a point of the root. wide is its radius, back the way that it stays behind, and t a clock from 0 to 4.
function P.drift(n,count,x,y,wide,back,power,t)
  local slow,k=TAU*t*.25,Rig.k
  for i=0,count-1 do
    local v=t*.5+i*.37
    v=v-floor(v)
    local a,r=i*TAU/count+.4+.5*sin(slow+i),wide*(.7+.42*v)
    spot(n+i,ROOT,x-back*(.6+1.4*v)+r*cos(a),y+r*sin(a),.8+.2*wide*v)
    P.puff(n+i,wide*(.42+.3*v)*k,0,wide*(.17+.1*v)*k,power*sin(pi*v))
  end
  n=n+count
  spot(n,ROOT,x-.5*back,y,.3) stretch(n,wide*(1+.07*sin(slow*2))+.4*back,wide*(1-.05*sin(slow*2)),1)
  Rig.Z[n]=power
end
-- A flame starts at a point of a node and burns along a way in the axes of the root. l is its length and w its width.
-- The x axis of the node n goes to the tip. The y axis lies in the picture, so a flat shape on both shows its broad side.
-- t is the clock of the flame.
function P.flame(n,parent,x,y,z,l,w,dx,dy,dz,t)
  n,parent=n*12,parent*12
  dx,dy=dx+.24*sin(t),dy+.3*cos(t*2+1)
  l=l*(1+.2*sin(t+2)+.1*sin(t*3))/sqrt(dx*dx+dy*dy+dz*dz)
  local a,b,c=(N[0]*dx+N[1]*dy+N[2]*dz)*l,(N[4]*dx+N[5]*dy+N[6]*dz)*l,(N[8]*dx+N[9]*dy+N[10]*dz)*l
  local k=Rig.k*w/max(.01,sqrt(a*a+b*b))
  local px,py,pz=N[parent]*x+N[parent+1]*y+N[parent+2]*z+N[parent+3],N[parent+4]*x+N[parent+5]*y+N[parent+6]*z+N[parent+7],N[parent+8]*x+N[parent+9]*y+N[parent+10]*z+N[parent+11]
  N[n],N[n+1],N[n+2],N[n+3]=a,-b*k,0,px
  N[n+4],N[n+5],N[n+6],N[n+7]=b,a*k,0,py
  N[n+8],N[n+9],N[n+10],N[n+11]=c,0,Rig.k*w,pz
end
return P
