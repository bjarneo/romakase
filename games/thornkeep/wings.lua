-- Wings for a body that stands upright, such as a daemon, a gargoyle or a harpy. models.lua and fiends.lua use them.
-- A wing has an arm, a forearm and three or four fingers. Skin or feathers lie between them.
-- A closed wing stands behind the back: its wrist is above the shoulder, and its fingers point to the ground.
-- The options of a look:
--   wings       The colour of the skin or of the long feathers.
--   wingKind    bat, torn, stone or feather. bat is the normal one.
--   wingSpan    The size of the wings, where 1 is normal.
--   wingBone    The colour of the bones, or of the small feathers on the arm.
local Rig=require 'rig'
local W={}
local sin,cos,asin,pi,max,min,sqrt,floor=math.sin,math.cos,math.asin,math.pi,math.max,math.min,math.sqrt,math.floor
local TAU=2*pi
local egg,tri,bond=Rig.egg,Rig.tri,Rig.bond
local spot,N,Z=Rig.spot,Rig.N,Rig.Z
local CE,SE=cos(math.rad(30)),sin(math.rad(30))
local function dim(c,k) return min(255,floor(floor(c/65536)*k))*65536+min(255,floor(floor(c/256)%256*k))*256+min(255,floor(c%256*k)) end
W.dim=dim

-- The nodes of one wing, counted from its first node: the elbow, the wrist, then the joints, the tips and the edge of the skin
-- between two fingers. A wing of feathers has one node for each feather instead.
local ELBOW,WRIST,JOINT=0,1,2
local FEATHERS=9
function W.nodes(fingers) return 2+3*fingers end

-- The ways of the bones. Each row of an open wing holds two angles in radians: forward from the side of the body, and up.
-- Each row of a closed wing holds a way: forward, outward and up. A finger has two parts.
local ARM,FORE=7.6,9.2
local open={
  arm={-.55,.3},fore={-.2,.74},
  [3]={{-.12,.44,-.04,.08},{-.32,-.22,-.36,-.56},{-.52,-.92,-.62,-1.24}},
  [4]={{-.08,.6,.02,.2},{-.24,.04,-.24,-.34},{-.4,-.5,-.46,-.86},{-.56,-1.06,-.66,-1.38}}}
local shut={
  bat={arm={-.75,.55,-.05},fore={.1,.02,1},
    [3]={{-.2,.1,-.97,-.06,.05,-1},{-.32,0,-.95,-.2,-.06,-.98},{-.46,-.1,-.88,-.36,-.18,-.92}},
    [4]={{-.16,.12,-.97,-.02,.07,-1},{-.26,.04,-.96,-.14,0,-.99},{-.36,-.05,-.93,-.26,-.09,-.96},{-.48,-.14,-.87,-.38,-.2,-.9}}},
  feather={arm={-.6,.52,-.6},fore={-.1,.2,.97}}}
local long={[3]={{11,9.6},{10.6,9},{9.2,7.6}},[4]={{11.4,10},{11.2,9.6},{10.2,8.8},{8.4,7.4}}}
-- The feathers: the way between two fingers, the place on the arm bones from the wrist at 0 to the shoulder at 2, and the length.
local quills={{0,0,17},{.34,0,17.4},{.7,.02,16.8},{1.08,.05,15.8},{1.4,.28,14.2},{1.66,.52,13},{1.9,.76,12},{2.05,1.1,10.6},{2.2,1.5,9.4}}
-- The size of the notch in the edge of the skin.
local notch={bat=.2,torn=.36,stone=.12}

-- Write the measures of two wings to s.m.wing, which W.place reads. A body that draws the shapes of its wings on its own calls only this
-- function. t has the same fields as the one of W.build.
function W.frame(s,o,t)
  local kind=o.wingKind or 'bat'
  local m={n=t.n,f=t.fingers or 3,at=t.at,x=t.x,y=t.y,z=t.z,hip=t.hip,hx=t.hx,hy=t.hy,hz=t.hz,k=(o.wingSpan or 1)*(t.k or 1)}
  m.step,m.feather,m.shut,m.notch=W.nodes(m.f),kind=='feather',shut[kind] or shut.bat,notch[kind] or .2
  s.m.wing=m
  return m
end
-- Record two wings. t tells where they are:
--   n fingers    The first node and the number of fingers. The wings take W.nodes(fingers) nodes on each side.
--   at x y z     The node of the chest and the place of the left shoulder on it.
--   hip hx hy hz The node and the place where the skin ends on the back.
--   bent         The number of fingers that have a joint, counted from the front edge.
function W.build(s,o,t)
  local m=W.frame(s,o,t)
  local kind,skin,bone=o.wingKind or 'bat',o.wings,o.wingBone or dim(o.wings,.6)
  local F,bent=m.f,t.bent or t.fingers or 3
  local thick=(t.thick or 1)*(kind=='stone' and 1.3 or 1)
  for i=0,1 do
    local d,n=1-2*i,m.n+i*m.step
    local function at(j) return {0,0,0,n+j} end
    local root={m.x,d*m.y,m.z,m.at}
    if m.feather then
      -- Long feathers of two tones, and small ones that cover their roots.
      local tone={skin,dim(skin,.82)}
      for j=1,FEATHERS do
        s.node=n+JOINT+j-1
        local l=quills[j][3]*m.k
        egg(s,l*.5,0,-.06*j,l*.52,1.95,.36,tone[j%2+1])
        if j%2==1 then egg(s,l*.2,.6,0,l*.26,2.3,.75,j%4==1 and bone or dim(bone,.86)) end
      end
      bond(s,m.at,m.x,d*m.y,m.z,n+ELBOW,0,0,0,1.7,1.5,bone) bond(s,n+ELBOW,0,0,0,n+WRIST,0,0,0,1.5,1,bone)
    else
      bond(s,m.at,m.x,d*m.y,m.z,n+ELBOW,0,0,0,1.45*thick,1.05*thick,bone) bond(s,n+ELBOW,0,0,0,n+WRIST,0,0,0,1.05*thick,.85*thick,bone)
      local claw=o.wingClaw or bone
      if kind=='stone' then bond(s,n+WRIST,0,0,0,n+WRIST,.9,d*.4,3.2,.95*thick,.3,claw)
      else bond(s,n+WRIST,0,0,0,n+WRIST,1.4,d*.5,3.4,.72*thick,.12,claw) end
      local J,T,E=JOINT-1,JOINT+F-1,JOINT+2*F-1
      -- The end of a finger on a small body keeps the width of a pixel, or it breaks into dots.
      local fine=max(.18,.4/(o.k or 1))
      for j=1,F do
        local r=(.72-.05*j)*thick
        if j<=bent then
          bond(s,n+WRIST,0,0,0,n+J+j,0,0,0,r,r*.8,bone) bond(s,n+J+j,0,0,0,n+T+j,0,0,0,r*.8,fine,bone)
        else bond(s,n+WRIST,0,0,0,n+T+j,0,0,0,r,fine,bone) end
      end
      -- The skin. The triangles of one piece share a number, so there is no ink between them.
      -- Light comes through thin skin, so it stays red in the shadow, and its folds have two tones. Stone has a normal shadow.
      local tone=kind=='stone' and {skin,dim(skin,.86),dim(skin,1.1)} or {skin,dim(skin,.72),dim(skin,.88)}
      local thin=kind~='stone' and Rig.SHEEN or nil
      local function sheet(c,first,a,b,e) if not first then s.n=s.n-1 end tri(s,a,b,e,c,-.3,thin) end
      for j=1,F do
        local c=tone[(j-1)%3+1]
        local edge=at(E+j)
        if j<=bent then sheet(c,true,edge,at(T+j),at(J+j)) sheet(c,false,edge,at(J+j),at(WRIST))
        else sheet(c,true,edge,at(T+j),at(WRIST)) end
        if j<F then
          if j+1<=bent then
            -- A torn wing has a hole between the bones here.
            if not (kind=='torn' and j%2==i) then sheet(c,false,edge,at(WRIST),at(J+j+1)) end
            sheet(c,false,edge,at(J+j+1),at(T+j+1))
          else sheet(c,false,edge,at(WRIST),at(T+j+1)) end
        else
          local back={m.hx,d*m.hy,m.hz,m.hip}
          sheet(c,false,edge,at(WRIST),at(ELBOW)) sheet(c,false,edge,at(ELBOW),back) sheet(c,false,back,at(ELBOW),root)
        end
      end
      tri(s,root,at(ELBOW),at(WRIST),tone[2],-.3,thin)
    end
  end
end

-- Keep a node above the ground. The third row of a node points to the camera and the second one down, so both give the height.
local function above(n,least)
  local i,k=n*12,Rig.k
  local up=least*k-(N[i+11]*SE-N[i+7]*CE)
  if up>0 then N[i+7],N[i+11]=N[i+7]-CE*up,N[i+11]+SE*up end
end
-- Place a feather. Its x axis points along the first way, and its flat side lies along the second one.
local function vane(n,parent,x,y,z,dx,dy,dz,ux,uy,uz)
  local l=1/max(1e-6,sqrt(dx*dx+dy*dy+dz*dz))
  dx,dy,dz=dx*l,dy*l,dz*l
  l=ux*dx+uy*dy+uz*dz
  ux,uy,uz=ux-l*dx,uy-l*dy,uz-l*dz
  l=1/max(1e-6,sqrt(ux*ux+uy*uy+uz*uz))
  ux,uy,uz=ux*l,uy*l,uz*l
  local wx,wy,wz=dy*uz-dz*uy,dz*ux-dx*uz,dx*uy-dy*ux
  local m,q=n*12,parent*12
  for i=0,8,4 do
    local a,b,c,d=N[q+i],N[q+i+1],N[q+i+2],N[q+i+3]
    N[m+i],N[m+i+1],N[m+i+2],N[m+i+3]=a*dx+b*dy+c*dz,a*ux+b*uy+c*uz,a*wx+b*wy+c*wz,a*x+b*y+c*z+d
  end
end
local tx,ty,tz={},{},{}
-- Return the way of a feather. g is its place in the fan, from 0 at the front edge to 2.2 at the body, and d is the side of the wing.
-- A closed fan of feathers points back and down, and an open one goes from the front edge to the body.
local function plume(g,d,wide,late,ahead,ct,st)
  local fold=1-wide
  local a,e=-.1-.24*g+ahead,.5-.95*g+late
  local c=cos(a)*wide
  local u,v,w=sin(a)*wide+(-.24-.11*g)*fold,(c*cos(e)+(.2-.16*g)*fold)*d,c*sin(e)+(-.96+.05*g)*fold
  return u*ct-w*st,v,w*ct+u*st
end
-- Place the wing i, where 0 is the left one. wide is 0 for a closed wing and 1 for an open one.
-- rise lifts the arm and late the fingers, in radians. ahead turns the wing forward, and cup bends the tips forward.
-- With low, no part goes below the ground. tilt turns the whole wing so that its top goes back, because the camera looks from above.
-- A chest that leans forward needs a tilt too, or the wings show only their front edge.
function W.place(m,i,wide,rise,late,ahead,cup,low,tilt)
  local d,n,F,k,at,S=1-2*i,m.n+i*m.step,m.f,m.k,m.at,m.shut
  local fold,fan=1-wide,1
  tilt=tilt or 0
  local ct,st=cos(tilt),sin(tilt)
  local x,y,z=m.x,m.y*d,m.z
  local a,e,A=open.arm[1]+.8*ahead,open.arm[2]+rise,S.arm
  local c=cos(a)*wide
  local u,v,w=sin(a)*wide+A[1]*fold,c*cos(e)+A[2]*fold,c*sin(e)+A[3]*fold
  local l=ARM*k/sqrt(u*u+v*v+w*w)
  u,w=u*ct-w*st,w*ct+u*st
  x,y,z=x+u*l,y+v*l*d,z+w*l
  local ex,ey,ez=x,y,z
  spot(n+ELBOW,at,x,y,z)
  a,e,A=open.fore[1]+ahead,open.fore[2]+.6*rise+.4*late,S.fore
  c=cos(a)*wide
  u,v,w=sin(a)*wide+A[1]*fold,c*cos(e)+A[2]*fold,c*sin(e)+A[3]*fold
  l=FORE*k/sqrt(u*u+v*v+w*w)
  u,w=u*ct-w*st,w*ct+u*st
  x,y,z=x+u*l,y+v*l*d,z+w*l
  spot(n+WRIST,at,x,y,z)
  if low then above(n+ELBOW,.8) above(n+WRIST,.8) end
  if m.feather then
    local fx,fy,fz=plume(0,d,wide,late,ahead,ct,st)
    local gx,gy,gz=plume(2.2,d,wide,late,ahead,ct,st)
    -- A closed fan has all feathers in nearly the same way, so its flat side follows the back.
    gx,gy,gz=gx-fx,gy-fy-.3*d*fold,gz-fz
    for j=1,FEATHERS do
      local q=quills[j]
      u,v,w=plume(q[1],d,wide,late,ahead,ct,st)
      -- The root lies on the forearm or on the arm.
      local g=q[2]
      local rx,ry,rz
      if g<1 then rx,ry,rz=x+(ex-x)*g,y+(ey-y)*g,z+(ez-z)*g else g=g-1 rx,ry,rz=ex+(m.x-ex)*g,ey+(m.y*d-ey)*g,ez+(m.z-ez)*g end
      local f=n+JOINT+j-1
      vane(f,at,rx,ry,rz,u,v,w,gx,gy,gz)
      if low then
        above(f,.5)
        -- Turn the feather so that its tip also stays above the ground.
        local h=f*12
        local size=Rig.k
        local tip=q[3]*k
        local up=.4*size-((N[h+11]*SE-N[h+7]*CE)+(N[h+8]*SE-N[h+4]*CE)*tip)
        if up>0 then up=up/tip N[h+4],N[h+8]=N[h+4]-CE*up,N[h+8]+SE*up end
      end
    end
    return
  end
  local O,L=open[F],long[F]
  A=S[F]
  local thin=1-.35*fold
  for j=1,F do
    local o,f=O[j],A[j]
    a,e=o[1]+ahead,o[2]*fan+late
    c=cos(a)*wide
    u,v,w=sin(a)*wide+f[1]*fold,c*cos(e)+f[2]*fold,c*sin(e)+f[3]*fold
    l=L[j][1]*k/sqrt(u*u+v*v+w*w)
    u,w=u*ct-w*st,w*ct+u*st
    local px,py,pz=x+u*l,y+v*l*d,z+w*l
    spot(n+JOINT+j-1,at,px,py,pz)
    a,e=o[3]+ahead+cup,o[4]*fan+late*1.25
    c=cos(a)*wide
    u,v,w=sin(a)*wide+f[4]*fold,c*cos(e)+f[5]*fold,c*sin(e)+f[6]*fold
    l=L[j][2]*k/sqrt(u*u+v*v+w*w)
    u,w=u*ct-w*st,w*ct+u*st
    px,py,pz=px+u*l,py+v*l*d,pz+w*l
    spot(n+JOINT+F+j-1,at,px,py,pz)
    Z[n+JOINT+j-1],Z[n+JOINT+F+j-1]=thin,thin
    tx[j],ty[j],tz[j]=px,py,pz
    if low then above(n+JOINT+j-1,.5) above(n+JOINT+F+j-1,.3) end
  end
  -- The edge of the skin hangs in a curve between two tips. The last curve ends at the body.
  tx[F+1],ty[F+1],tz[F+1]=ex+(m.x-ex)*.5,ey+(m.y*d-ey)*.5,ez-9*k*wide-6*k*fold
  local g=m.notch
  for j=1,F do
    local hx,hy,hz=x,y,z
    if j==F then hx,hy,hz=ex,ey,ez end
    local f=n+JOINT+2*F+j-1
    spot(f,at,(tx[j]+tx[j+1])*.5*(1-g)+hx*g,(ty[j]+ty[j+1])*.5*(1-g)+hy*g,(tz[j]+tz[j+1])*.5*(1-g)+hz*g)
    if low then above(f,.3) end
  end
end

local function mix(a,b,k) return a+(b-a)*k end
-- Move the wings of a person. q holds the sums of the key poses: q.wing is 1 for wide open wings and -1 for a beat down,
-- and q.sail turns them forward. mass is the weight of the movement, and air tells whether the wings carry the body.
function W.person(s,p,q,mass,air,gait,wind,hit,follow,fall,tuck)
  local m=s.m.wing
  local slow=TAU*p.time
  local still=(1-fall)*(1-tuck)
  -- Closed wings follow the breath, and each step shakes them.
  local wide,rise,late,ahead,cup=.03+.02*sin(slow),0,.04*sin(slow),0,0
  local run=min(1,p.run)
  local step=sin(2*TAU*p.step)
  wide,rise,late=wide+gait*(.05+.2*run+.03*step),rise+gait*(.05+.1*run)*step,late+gait*.12*run*step
  -- A foe in sight: the wings stand up behind the shoulders, half open.
  local rage=(p.anger or 0)*still*(1-.45*gait*run)*(1-mass)
  local sway=sin(slow*2)
  wide,rise,late,ahead=mix(wide,.62,rage),mix(rise,.44+.04*sway,rage),mix(late,.34+.07*sway,rage),mix(ahead,.16,rage)
  if air>0 then
    -- The wing beats down open and comes up half closed. Its outer part follows later. A glide holds it still.
    local beat=(p.air or 0)>0 and TAU*p.step or slow
    local flap=1-(p.glide or 0)*(p.air or 0)
    local up,go=sin(beat),cos(beat)
    wide=mix(wide,1-.45*max(0,go)*flap,air)
    rise=mix(rise,.14+.6*up*flap+.05*sin(slow)*(1-flap),air)
    late=mix(late,.1+.72*sin(beat-.9)*flap,air)
    ahead=mix(ahead,(-.12*up-.3*min(0,go))*flap,air)
  end
  -- The normal blow. The wings rise with the arm and beat down with it.
  local act=1-wind-hit-follow
  wide=wide*act+max(wide,.55)*wind+max(wide,.5)*hit+max(wide,.35)*follow
  rise,late,ahead=rise+.4*wind-.25*hit-.1*follow,late+.45*wind-.35*hit-.15*follow,ahead-.2*wind+.35*hit+.2*follow
  -- The movements. A wide open wing also trembles a little.
  local g=max(0,min(1,q.wing))
  if g>0 then
    local shake=sin((p.u or 0)*70)*g
    wide,rise,late,ahead=mix(wide,1,g),mix(rise,.52,g)+.025*shake,mix(late,.36,g)+.05*shake,mix(ahead,.14,g)
  end
  g=max(0,min(1,-q.wing))
  if g>0 then wide,rise,late,ahead=mix(wide,max(wide,.82),g),mix(rise,-.38,g),mix(late,-.5,g),mix(ahead,.4,g) end
  if q.sail~=0 then ahead,cup=ahead+q.sail*.95,cup+max(0,q.sail)*.35 end
  if tuck>0 then wide=wide*(1-tuck) end
  -- A dead body lies on its open wings.
  if fall>0 then wide,rise,late,ahead=mix(wide,.95,fall),mix(rise,.1,fall),mix(late,-.1,fall),mix(ahead,.2,fall) end
  local bank=(p.bank or 0)*air
  local low=air<.5
  -- The wings lean less than the chest, so their broad side stays in view.
  local o=m.at*12
  local lean=asin(max(-1,min(1,(N[o+2]*N[0]+N[o+6]*N[4]+N[o+10]*N[8])/(Rig.k*Rig.k))))
  local tilt=(.16+.7*max(0,lean))*wide*(1-fall)
  W.place(m,0,wide,rise+.28*bank,late+.2*bank,ahead,cup,low,tilt)
  -- The two wings do not move in step at rest.
  W.place(m,1,wide-.02*sin(slow+1)*(1-air),rise-.28*bank,late-.2*bank,ahead,cup,low,tilt)
end
return W
