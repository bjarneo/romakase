-- Fire that all bodies of the court share: a tongue of flame with two joints, the great sword and the chain.
-- surtar.lua holds the sword and the chain in its hands, and props.lua makes bodies of their own from the same shapes.
local Rig,dim=require 'rig',require 'wings'.dim
local F={}
local sin,cos,max,min,sqrt=math.sin,math.cos,math.max,math.min,math.sqrt
local limb,tri,quad,ball,egg=Rig.limb,Rig.tri,Rig.quad,Rig.ball,Rig.egg
local N,Z=Rig.N,Rig.Z

-- A tongue of flame takes the nodes n and n+1. It is thin at its foot, wide in the middle and thin at its end. c, c2 and c3 are the
-- colours from the outside to the inside. Without c2, the tongue has no bright heart and needs one shape less.
function F.tongue(s,n,c,c2,foot)
  s.node=n limb(s,0,0,0,1,0,0,foot or .72,.92,c,true)
  -- All parts share a number, so there is no ink between them.
  s.n=s.n-1 s.node=n+1 limb(s,0,0,0,1,0,0,.92,.06,c,true)
  if c2 then s.n=s.n-1 tri(s,{.05,-.6,.3,n},{.05,.6,.3,n},{.42,0,.3,n+1},c2,1.5,true) end
end
-- Put a node with the x axis along a way in the picture axes. The y axis lies in the picture, so a flat shape shows its broad side.
local function lie(n,x,y,z,a,b,c,w)
  local k=Rig.k*w/max(.01,sqrt(a*a+b*b))
  N[n],N[n+1],N[n+2],N[n+3]=a,-b*k,0,x
  N[n+4],N[n+5],N[n+6],N[n+7]=b,a*k,0,y
  N[n+8],N[n+9],N[n+10],N[n+11]=c,0,Rig.k*w,z
end
-- Place a tongue. It starts at a point of a node and burns along a way in the axes of the root. l is its length and w its width.
-- ex,ey,ez is the way of its upper half, which comes late and swings more. t is the clock of the flame. The clock must run through a
-- whole number of circles, so that the flame does not jump when the slow clock starts again.
function F.lick(n,parent,x,y,z,l,w,dx,dy,dz,ex,ey,ez,t)
  Z[n],Z[n+1]=w,w
  n,parent=n*12,parent*12
  dx,dy=dx+.16*sin(t),dy+.2*cos(t*2+1)
  ex,ey=ex+.4*sin(t-1.2),ey+.42*cos(t*2-.4)
  local g=l*.46*(1+.1*sin(t+2))/sqrt(dx*dx+dy*dy+dz*dz)
  local h=l*.6*(1+.2*sin(t+1)+.12*sin(t*3))/sqrt(ex*ex+ey*ey+ez*ez)
  local a,b,c=(N[0]*dx+N[1]*dy+N[2]*dz)*g,(N[4]*dx+N[5]*dy+N[6]*dz)*g,(N[8]*dx+N[9]*dy+N[10]*dz)*g
  local px,py,pz=N[parent]*x+N[parent+1]*y+N[parent+2]*z+N[parent+3],N[parent+4]*x+N[parent+5]*y+N[parent+6]*z+N[parent+7],N[parent+8]*x+N[parent+9]*y+N[parent+10]*z+N[parent+11]
  lie(n,px,py,pz,a,b,c,w)
  px,py,pz=px+a,py+b,pz+c
  a,b,c=(N[0]*ex+N[1]*ey+N[2]*ez)*h,(N[4]*ex+N[5]*ey+N[6]*ez)*h,(N[8]*ex+N[9]*ey+N[10]*ez)*h
  lie(n+12,px,py,pz,a,b,c,w)
end
-- The great sword. The grip lies on the node n, and the blade on the node edge. The x axis of the edge is as long as the blade, so the
-- blade can grow. The colours are those of the look. spine is the node of the black iron in the fire.
F.TIP=29                                         -- The way from the hand to the end of the sword.
F.GRIP=3.4                                       -- The way from the hand to the start of the blade.
F.LINK=3.7                                       -- The length of one link of the chain.
function F.sword(s,n,edge,spine,o)
  s.node=n
  limb(s,-4.6,0,0,2.2,0,0,1.15,.95,o.horn) ball(s,-5,0,0,1.6,o.edge)
  for d=-1,1,2 do limb(s,2.2,0,d*.4,5.4,0,d*5,1.5,.2,o.edge) end
  s.node=edge
  quad(s,{0,0,-1.9},{0,0,1.9},{.74,0,2.5},{.74,0,-2.5},o.fire,0,true) s.n=s.n-1 tri(s,{.74,0,-2.5},{.74,0,2.5},{1.02,0,0},o.fire,0,true)
  limb(s,.02,0,0,.95,0,0,1.4,.3,o.fire3,true)
  -- The iron is a dark line in the fire from every side, so no light falls on it.
  s.node=spine tri(s,{-.02,0,-.8},{-.02,0,.8},{.66,0,0},dim(o.c,.6),2.2,true)
end
-- A link of the chain. Every second link shows its flat side as two bars.
function F.link(s,n,i,o)
  s.node=n
  if i%2==0 then for d=-1,1,2 do limb(s,.1,d,0,F.LINK-.1,d,0,.55,.55,o.fire2,true) end
  else limb(s,-.5,0,0,F.LINK+.5,0,0,.72,.72,o.fire,true) end
end
-- The hook at the end of the chain.
function F.hook(s,n,c)
  s.node=n limb(s,0,0,0,4.6,0,0,1.1,1.4,c) for d=-1,1,2 do limb(s,4.6,0,0,1.2,d*4,.4,1.4,.2,c) end
end
-- Put a sword at a place, with its turn to the left and its rise. The blade turns its flat side to the camera, so it looks broad from
-- every direction.
function F.hang(n,x,y,z,yaw,rise)
  Rig.joint(n,0,x,y,z,yaw,-rise,0)
  local o=n*12
  Rig.joint(n,0,x,y,z,yaw,-rise,math.atan(N[o+10]/(math.abs(N[o+9])<1e-4 and 1e-4 or N[o+9])))
end
-- A picture has a depth of 250 to both sides, and a part that goes farther vanishes. Bring the parts of the nodes 0 to last that are
-- deeper than from closer. They keep their order. part is what stays of the way behind from.
function F.closer(last,from,part)
  for i=11,last*12+11,12 do
    local v=N[i]
    if v>from then N[i]=from+(v-from)*part elseif v<-from then N[i]=-from+(v+from)*part end
  end
end
return F
