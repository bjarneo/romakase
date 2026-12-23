-- The upper half of a person that rises from another body: a chest with two arms, a head, and what the hands hold.
-- The spider people and the snake people use it. twofolk.lua loads this file once and gives it the helpers of models.lua.
-- A plan holds its pose in one table of numbers, q. A movement blends this table with key poses, and place() puts it on the nodes.
return function(kit)
local Rig,ROOT,reachOut=kit.Rig,kit.ROOT,kit.reachOut
local joint,aim,spot,streak,N,Z=Rig.joint,Rig.aim,Rig.spot,Rig.streak,Rig.N,Rig.Z
local sin,cos,max,min,sqrt=math.sin,math.cos,math.max,math.min,math.sqrt
-- reachOut() of models.lua needs these numbers for the chest and the arms. A pair holds the left side first.
-- RIGHT and LEFT hold a weapon or a shield. WIRE and NOCK are the middle of a bow string and the arrow. ORB is the light of a spell.
local F={HIP=1,GUT=2,CHEST=3,HEAD=4,ARM=12,FORE=14,HAND=16,RIGHT=18,LEFT=19,NOCK=20,WIRE=21,ORB=22,JAW=23}
local HIP,GUT,CHEST,HEAD,HAND,RIGHT,LEFT,NOCK,WIRE,ORB,JAW=1,2,3,4,16,18,19,20,21,22,23

-- Numbers of a pose ---------------------------------------------------------------
--   lean turn side     the chest: forward, to the left, and the left side up
--   nod gaze cock jaw  the head: down, to the left, the left side up, and the open mouth
--   ra rq ry ru        the right hand: the angle above the horizon, seen from the side, the reach from 0 to 1, the place to the
--                      left, where -1 is the right shoulder, and the elbow up. An angle above 1.57 is behind the head.
--   la lq ly lu        the left hand
--   rb re ro           the weapon in the right hand: the angle above the horizon, the turn to the left and the roll of its edge
--   lb le lo           the weapon in the left hand
--   gw far slip        1 when the left hand holds the right weapon, how far behind the right hand, and how far the shaft moves ahead
--   pull               1 for a bow that is drawn
--   stow               1 for weapons on the back
--   orb                the size of the light of a spell between the hands
--   cut hand           the strength of the streak behind a fast edge, and the hand that cuts: 1 is the right one, 2 the left one, 0 both
F.normal={lean=.04,turn=0,side=0,nod=0,gaze=0,cock=0,jaw=0,
  ra=-1.1,rq=.8,ry=-1.25,ru=0,la=-1.1,lq=.8,ly=1.25,lu=0,rb=.6,re=0,ro=0,lb=.6,le=0,lo=0,gw=0,far=3,slip=0,pull=0,stow=0,orb=0,cut=0,hand=0}
-- Make a key pose from a table. It holds only the numbers that it changes. The short forms are r and l for a hand {a,q,y,u},
-- and R and L for a weapon {b,e,o}.
local short={r={'ra','rq','ry','ru'},l={'la','lq','ly','lu'},R={'rb','re','ro'},L={'lb','le','lo'}}
function F.pose(t)
  local c={n=0}
  local function put(name,v) c[c.n+1],c[c.n+2]=name,v c.n=c.n+2 end
  for k,v in pairs(t) do
    if short[k] then for i,name in ipairs(short[k]) do put(name,v[i] or 0) end else put(k,v) end
  end
  return c
end
-- Swap the left side and the right side of a table for pose().
local sides={turn=true,side=true,gaze=true,cock=true,yaw=true,roll=true,y=true,swing=true,fs=true,ft=true}
function F.mirror(t)
  local o={}
  for k,v in pairs(t) do if not short[k] then o[k]=sides[k] and -v or v end end
  local function hand(h) return h and {h[1],h[2],-h[3],h[4]} end
  local function tool(h) return h and {h[1],-(h[2] or 0),-(h[3] or 0)} end
  o.r,o.l,o.R,o.L=hand(t.l),hand(t.r),tool(t.L),tool(t.R)
  return o
end
-- Blend the pose q with a key pose.
local function to(q,p,w)
  if w<=0 then return end
  for i=1,p.n,2 do local k=p[i] local v=q[k] q[k]=v+(p[i+1]-v)*w end
end
F.to=to
-- Blend with the rise, the blow and the way back at the same time. Each one gets its own weight, and the present pose gets the rest.
function F.three(q,t,w,h,f)
  if w>0 then to(q,t[1],h+f<1 and min(1,w/(1-h-f)) or 0) end
  if h>0 then to(q,t[2],f<1 and min(1,h/(1-f)) or 0) end
  if f>0 then to(q,t[3],f) end
end

-- Curves -------------------------------------------------------------------------
-- A soft step from 0 to 1 between a and b, and a step that goes back to 0 between c and d.
local function ease(a,b,u) u=(u-a)/(b-a) return u<=0 and 0 or u>=1 and 1 or u*u*(3-2*u) end
local function hump(a,b,c,d,u) return ease(a,b,u)*(1-ease(c,d,u)) end
F.ease,F.hump=ease,hump
-- The weights of the rise, the blow and the way back of a movement. Without a moment of the rules, the progress u gives them.
-- The rise gains its last part in the time until the blow, so the body never stands still at its top.
function F.stroke(p,u)
  local w,h,f=p.wind,p.hit,p.follow
  if p.free or w+h+f<=0 then
    w,h,f=hump(0,.34,.5,.6,u),u<.6 and ease(.5,.6,u) or 1-ease(.63,.73,u),hump(.63,.73,.73,1,u)
    return w*(.84+.16*ease(.1,.52,u)),h,f
  end
  local at=max(.05,p.at or 1)
  return w*(.84+.16*ease(.2,.95,u/at)),h,f
end

-- Places --------------------------------------------------------------------------
-- Return the place of a point of a node in the axes of the root.
function F.at(n,x,y,z)
  local m=N+n*12
  local a,b,c=m[0]*x+m[1]*y+m[2]*z+m[3]-N[3],m[4]*x+m[5]*y+m[6]*z+m[7]-N[7],m[8]*x+m[9]*y+m[10]*z+m[11]-N[11]
  local k=1/(N[0]*N[0]+N[4]*N[4]+N[8]*N[8])
  return (N[0]*a+N[4]*b+N[8]*c)*k,(N[1]*a+N[5]*b+N[9]*c)*k,(N[2]*a+N[6]*b+N[10]*c)*k
end
-- Return the direction to the viewer in the axes of the root.
function F.viewer() local k=1/max(1e-6,Rig.k) return N[8]*k,N[9]*k,N[10]*k end
-- A soft part of n links hangs from a point of the root axes: hair, a sash or a ribbon. Each link has the length l. back is the
-- angle of the whole part away from the vertical line, to the back, and curl adds to it for each link. A wave with the phase t runs
-- down to the free end. The nodes lie one after the other from the number first, and no link goes below the ground.
function F.hang(first,n,x,y,z,l,back,curl,side,wave,t,low)
  for i=0,n-1 do
    local a,b=back+curl*i+wave*(.35+.3*i)*sin(t-i*1.1),side*(1+.4*i)+wave*(.3+.3*i)*sin(t*.5-i*1.3+1)
    local c=cos(b)
    x,y,z=x-l*sin(a)*c,y+l*sin(b),max(low or .6,z-l*cos(a)*c)
    spot(first+i,ROOT,x,y,z)
  end
  return x,y,z
end
-- Lift a weapon that would go into the ground. x,y,z is the hand on the axes of the chest and h the height of the chest.
local function clear(q,h,x,y,z,dx,dy,dz,long)
  local a,b,c=-sin(q.lean),cos(q.lean)*sin(q.side),cos(q.lean)*cos(q.side)
  local v=a*dx+b*dy+c*dz
  local least=(1-h-a*x-b*y-c*z)/long
  if v<least and least<.9 then
    local s=sqrt((1-least*least)/max(.02,1-v*v))
    return (dx-v*a)*s+least*a,(dy-v*b)*s+least*b,(dz-v*c)*s+least*c
  end
  return dx,dy,dz
end
local function mix(a,b,k) return a+(b-a)*k end
-- Place the trunk. x,y,z is the waist in the axes of the root and yaw its turn. m holds the measures: T from the waist to the
-- shoulders, sy from the middle to a shoulder, arm for one half of an arm, neck for the way to the head, and long and long2 for the
-- weapons. butt is the part of a staff below the hand. m.shield is a shield on the left arm and m.bow a bow in the left hand.
-- m.palm puts the light of a spell over the right hand. m.back holds the places of the weapons on the back: {x,y,z, dx,dy,dz} for the right and for the left one.
function F.place(m,q,x,y,z,yaw)
  local lean,side,turn=q.lean,q.side,q.turn
  local T,sy,arm=m.T,m.sy,m.arm
  joint(HIP,ROOT,x,y,z,yaw+turn*.3,lean*.4,side*.4)
  -- The spine bends on its whole length, so the chest leans to a side between the waist and the shoulders.
  local dx,dy,c,s=T*sin(lean),-T*sin(side),cos(yaw+turn*.5),sin(yaw+turn*.5)
  local cx,cy,cz=x+dx*c-dy*s,y+dx*s+dy*c,z+T*cos(lean)*cos(side)
  joint(GUT,ROOT,x+(cx-x)*.42,y+(cy-y)*.42,z+(cz-z)*.42,yaw+turn*.6,lean*.7,side*.7)
  joint(CHEST,ROOT,cx,cy,cz,yaw+turn,lean,side)
  joint(HEAD,CHEST,m.ahead or .5,0,m.neck or 5.1,q.gaze-turn*.72,q.nod-lean*.72,q.cock-side*.6)
  joint(JAW,HEAD,0,0,0,0,q.jaw*.5,0)
  local L=2*arm*.995
  -- The hands. The angles start at the horizon, and the axes of the chest lean with it.
  local a=q.ra+lean
  local rx,ry,rz=cos(a)*q.rq*L,q.ry*sy,sin(a)*q.rq*L-.6
  a=q.la+lean
  local lx,ly,lz=cos(a)*q.lq*L,q.ly*sy,sin(a)*q.lq*L-.6
  local b,e=q.rb+lean,q.re
  local ux,uy,uz=cos(e)*cos(b),sin(e),cos(e)*sin(b)
  if m.long and q.stow<1 then ux,uy,uz=clear(q,cz,rx,ry,rz,ux,uy,uz,m.long+q.slip) end
  if m.butt then
    -- The lower end of a staff stands on the ground, and the hand slides along the shaft.
    local a,b,c=-sin(lean),cos(lean)*sin(side),cos(lean)*cos(side)
    local up=a*ux+b*uy+c*uz
    local low=cz+a*rx+b*ry+c*rz+(q.slip-m.butt)*up
    if up>.15 and low<.5 then q.slip=q.slip+min(m.butt*.9,(.5-low)/up) end
  end
  if q.gw>0 then local w=q.gw lx,ly,lz=mix(lx,rx-q.far*ux,w),mix(ly,ry-q.far*uy,w),mix(lz,rz-q.far*uz,w) end
  reachOut(0,1,sy,lx,ly,lz,arm,q.lu)
  reachOut(1,-1,-sy,rx,ry,rz,arm,q.ru)
  local back,w=m.back,q.stow
  if m.long then
    local g=back and back[1]
    if g and w>0 then
      if w<1 then aim(RIGHT,CHEST,mix(rx,g[1],w),mix(ry,g[2],w),mix(rz,g[3],w),mix(ux,g[4],w),mix(uy,g[5],w),mix(uz,g[6],w))
      else aim(RIGHT,CHEST,g[1],g[2],g[3],g[4],g[5],g[6]) end
    else aim(RIGHT,HAND+1,q.slip*ux,q.slip*uy,q.slip*uz,ux,uy,uz) end
    if q.ro~=0 then joint(RIGHT,RIGHT,0,0,0,0,0,q.ro) end
  end
  if m.shield then
    -- The shield keeps its front to the foe while the chest turns.
    joint(LEFT,HAND,0,0,0,q.le-turn*.5,q.lb-lean*.8,q.lo)
  elseif m.long2 or m.bow then
    b,e=q.lb+lean,q.le
    ux,uy,uz=cos(e)*cos(b),sin(e),cos(e)*sin(b)
    if m.long2 and w<1 then ux,uy,uz=clear(q,cz,lx,ly,lz,ux,uy,uz,m.long2) end
    local g=back and back[2]
    if g and w>0 then
      if w<1 then aim(LEFT,CHEST,mix(lx,g[1],w),mix(ly,g[2],w),mix(lz,g[3],w),mix(ux,g[4],w),mix(uy,g[5],w),mix(uz,g[6],w))
      else aim(LEFT,CHEST,g[1],g[2],g[3],g[4],g[5],g[6]) end
    else aim(LEFT,HAND,0,0,0,ux,uy,uz) end
    if q.lo~=0 then joint(LEFT,LEFT,0,0,0,0,0,q.lo) end
    if m.bow then
      -- The string goes from its rest to the right hand.
      spot(WIRE,LEFT,m.bow,0,0)
      local k=w>0 and 0 or q.pull
      if k>0 then
        local h,g=(HAND+1)*12,WIRE*12
        for i=3,11,4 do N[g+i]=N[g+i]+(N[h+i]-N[g+i])*min(1,k) end
        spot(NOCK,WIRE,0,0,0)
      end
      Z[NOCK]=k>.15 and 1 or 0
    end
  end
  -- The light of a spell shines between the hands, or over the right hand when the left one holds a bow.
  if q.orb>.02 then
    if m.palm then spot(ORB,CHEST,rx+1.4,ry,rz+3.4) else spot(ORB,CHEST,(lx+rx)*.5+1.5,(ly+ry)*.5,(lz+rz)*.5+.6) end
    Z[ORB]=q.orb
  else Z[ORB]=0 end
  return cx,cy,cz
end

-- Streaks -------------------------------------------------------------------------
-- A fast edge leaves a faint band behind it. An edge is {node, x,y,z, u,v,w, node2}: its outer point, and the inner end of the band.
-- node2 is the node of the inner end, when it is another one.
-- The nodes from TRAIL on hold the places of each outer point in four earlier moments of the blow. The newest place comes first.
local TRAIL,AGES=100,4
function F.streaks(s,edges,c)
  s.m.edges=edges
  for e,g in ipairs(edges) do
    local tip,root={g[2],g[3],g[4],g[1],12},{g[5],g[6],g[7],g[8] or g[1],2}
    for j=1,AGES do
      local old={0,0,0,TRAIL+(e-1)*AGES+j-1,12*(1-j/AGES)}
      streak(s,old,tip,root,c)
      tip=old
    end
  end
end
-- The strength of the band. It is short at the start of the blow, and it ends before the weapon stands still.
function F.cut(h,f) return h<=0 and 0 or f>0 and min(1,h*2.4) or 1 end
-- Find the earlier places of the edges. q is the present pose, was the pose before its blow, and old a table for the poses of the past.
-- fight(q,p,m) blends a pose with the blow, and trunk(m,q) places the trunk. The present picture places it again after this.
function F.trail(m,q,p,names,was,old,fight,trunk)
  local edges,cut,hand=m.edges,q.cut,q.hand
  for e=1,#edges do
    local on=cut>.15 and (hand==0 or hand==e) and 1 or 0
    for j=0,AGES-1 do Z[TRAIL+(e-1)*AGES+j]=on end
  end
  if cut<=.15 then return end
  local u,w,h,f=p.u or 0,p.wind,p.hit,p.follow
  for j=1,AGES do
    for i=1,#names do local n=names[i] old[n]=was[n] end
    if h>0 then
      -- The way of a blow goes from 0 at the top of the rise over 1 at the hit to 2 at the end of the swing.
      local t=max(0,h+2*f-j*.21*cut)
      if t<1 then p.wind,p.hit,p.follow=1-t,t,0 else p.wind,p.hit,p.follow=0,2-t,t-1 end
    end
    p.u=max(0,u-j*.019*cut)
    fight(old,p,m)
    trunk(m,old)
    for e=1,#edges do
      if hand==0 or hand==e then local g=edges[e] spot(TRAIL+(e-1)*AGES+j-1,ROOT,F.at(g[1],g[2],g[3],g[4])) end
    end
  end
  p.u,p.wind,p.hit,p.follow=u,w,h,f
end
return F
end
