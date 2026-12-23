-- The rings of the trial in the sky. Each ring stands upright across the way, and it has two halves: one behind the flyer and one before him.
local World=require 'world'
local ffi=require 'ffi'
local floor,max,min,abs,sqrt,sin,cos,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.pi
local N=20                 -- The parts of one ring.
return function(G,P)
local R,U,V
local ca,sa=ffi.new('float[?]',N+1),ffi.new('float[?]',N+1)
for i=0,N do ca[i],sa[i]=cos(i*2*pi/N),sin(i*2*pi/N) end
-- The direction across the way at each ring, and its height above the sea.
local function measure()
  local l=P.rings
  for i,q in ipairs(l) do
    local a,b=l[max(1,i-1)],l[min(#l,i+1)]
    local dx,dy=b.x-a.x,b.y-a.y
    local d=max(.01,sqrt(dx*dx+dy*dy))
    -- A ring across a way from left to right shows only its edge. It turns to the viewer until he sees its opening.
    local t=math.atan2(dx/d,-dy/d)
    local side=cos(t)-sin(t)<0 and -1 or 1
    local turn=(cos(t+.02)-sin(t+.02))*side>(cos(t)-sin(t))*side and .02 or -.02
    for _=1,60 do if (cos(t)-sin(t))*side>=.62 then break end t=t+turn end
    q.px,q.py=cos(t),sin(t)
    -- The first half is the one that is closer to the viewer.
    if q.px+q.py<0 then q.px,q.py=-q.px,-q.py end
    q.z=World.z(q.x,q.y)+P.HIGH+22
  end
  l.ready=true
end
local SIZE,TALL=1.72,40    -- The radius along the ground in tiles, and the height in pixels.
-- Draw the part of the ring from i0 to i1. w is half of its width.
local function hoop(q,ox,oy,i0,i1,k,w,r,g,b,a,lift)
  local ax,ay,bx,by
  local cx,cy=(q.x-q.y)*16+ox,(q.x+q.y)*8-q.z+oy
  local ux,uy=(q.px-q.py)*16*SIZE*k,(q.px+q.py)*8*SIZE*k
  local v=TALL*k
  -- The width runs along the radius on the screen.
  for i=i0,i1 do
    local c,s=ca[i%N],sa[i%N]
    local x,y=ux*c,uy*c-v*s
    local l=max(4,sqrt(x*x+y*y))
    local o,n=1+w/l,1-w/l
    local px,py,qx,qy=cx+x*o,cy+y*o+lift,cx+x*n,cy+y*n+lift
    if ax then R.corners(ax,ay,U,V,px,py,U,V,qx,qy,U,V,bx,by,U,V,r,g,b,a,a) end
    ax,ay,bx,by=px,py,qx,qy
  end
end
local function half(e,ox,oy)
  local q,a,near=e.ring,e.alpha,e.near
  -- The half close to the viewer runs from -90 to 90 degrees.
  local i0=near and -N/4 or N/4
  local i1=i0+N/2
  i0,i1=i0+N,i1+N
  local k=e.size
  hoop(q,ox,oy,i0,i1,k,4.4,26,14,30,a*.85,0)
  if e.bright then
    hoop(q,ox,oy,i0,i1,k,3,214,138,38,a,0)
    hoop(q,ox,oy,i0,i1,k,1.5,255,214,96,a,-.7)
    hoop(q,ox,oy,i0,i1,k,.6,255,248,206,a,-1.3)
  else
    hoop(q,ox,oy,i0,i1,k,2.8,120,104,116,a,0)
    hoop(q,ox,oy,i0,i1,k,1,196,184,186,a,-.7)
  end
  -- Three ribbons of blue cloth hang below the ring.
  if near and not e.gone then
    local cx,cy=(q.x-q.y)*16+ox,(q.x+q.y)*8-q.z+oy
    for i=-1,1 do
      local x=cx+(q.px-q.py)*16*SIZE*k*.36*i
      local y=cy+(q.px+q.py)*8*SIZE*k*.36*i+TALL*k*(i==0 and 1 or .93)
      for j=1,4 do
        local t=e.time*5+i*2-j*.8
        local x0,x1=sin(t+.8)*(j-1)*1.1,sin(t)*j*1.1
        P.line(x+x0,y+(j-1)*5,x+x1,y+j*5,4.6-j*.7,j%2==0 and 60 or 78,j%2==0 and 128 or 154,j%2==0 and 188 or 214,a,a)
      end
    end
  end
end
-- The way of a ring to the ground, so that the player sees where it stands.
local function foot(e,ox,oy)
  local q=e.ring
  local sx,sy=(q.x-q.y)*16+ox,(q.x+q.y)*8-e.z+oy
  local ux,uy=(q.px-q.py)*16*SIZE,(q.px+q.py)*8*SIZE
  P.line(sx-ux,sy-uy,sx+ux,sy+uy,5,14,8,22,e.alpha*.5,e.alpha*.5)
end
function P.showTrial(scene,draw,SKY)
  local T=P.trial
  if not T then return end
  local l=P.rings
  if not l.ready then measure() end
  if not R then
    R=require 'render'
    local s=R.S[R.sprites.white]
    U,V=(s.u0+s.u1)*.5,(s.v0+s.v1)*.5
  end
  local h=G.hero
  for i=max(1,T.n-1),min(#l,T.n+2) do
    local q=l[i]
    local gone=i<T.n
    if abs(q.x-h.x)+abs(q.y-h.y)<46 and not (gone and T.flash<=0) then
      local next=i==T.n
      local a=gone and 255*T.flash or next and 255 or i==T.n+1 and 170 or 110
      local size=gone and 1+(1-T.flash)*.5 or next and 1+.03*sin(G.time*6) or 1
      for s=0,1 do
        local e=draw.temp()
        e.x,e.y,e.z,e.ring,e.near,e.alpha,e.size,e.bright,e.gone,e.time=q.x,q.y,q.z,q,s==1,a,size,next or gone,gone,G.time
        e.depth2,e.paint=SKY+q.x+q.y+(s==1 and .9 or -.9),half
        draw.push(e)
      end
      if not gone then
        local e=draw.temp()
        e.x,e.y,e.ring,e.alpha=q.x,q.y,q,a
        e.z=World.z(q.x,q.y)+P.cover(q.x,q.y)
        e.depth2,e.paint=P.GROUND+q.x+q.y,foot
        draw.push(e)
      end
      if next and scene.lampPower>.05 then draw.lamp(q.x,q.y,q.z,P.shine) end
    end
  end
end
end
