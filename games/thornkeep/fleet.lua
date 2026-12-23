-- Draw the large ships. ship.lua holds the rules, and more/ship.lua holds the looks.
-- A hull has a picture for each of 32 headings, and the masts and the things on the deck have one for each of 16.
-- A net of lines lies over the picture of the hull: the rail, the edge of the high deck, the front wall of the cabin, the widest planks and the water line.
-- The points of the net move with the true heading, the waves and the leak, so the hull turns and rocks between two pictures.
-- The net is cut into columns of at most 18 pixels. Each column has a depth of its own, so a pier, a tree and another ship cover the right part.
local ffi=require 'ffi'
local World,S,R,Stage,Models=require 'world',require 'ship',require 'render',require 'stage',require 'models'
local Looks=require 'more.ship'
local F={}
local floor,ceil,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local TAU,STEP=2*pi,pi/8
local T,UP=16*sqrt(2),cos(pi/6)        -- The length of a tile in units, and the pixels of one unit of height.
local C=16/T
local SEA,BREAK=S.SEA,S.BREAK
local HIGH=S.DECK+S.CASTLE
local RAIL=S.DECK+S.RAIL
local G
local corners,sprite,rect=R.corners,R.sprite,R.rect
local ids=R.sprites
local EMPTY={}
F.stats={ships=0,strips=0}

-- The net ------------------------------------------------------------------------
-- An outline is a ring of points in units. The way goes along the port side to the bow and back along the starboard side.
local function outline(list)
  local o={n=#list,x={},y={},z={},X={},Y={},Z={},px={},py={}}
  for i,p in ipairs(list) do o.x[i],o.y[i],o.z[i]=p[1],p[2],p[3] o.X[i],o.Y[i],o.Z[i],o.px[i],o.py[i]=0,0,0,0,0 end
  return o
end
local rail,water,girth,castle,wallTop,wallFoot
local step={}                          -- The points of the rail that always start a new column.
local function survey()
  local side=Looks.side
  local a,b,c,e={},{},{},{}
  local main={-1.72,-.8,.6,1.8,2.75,3.5,4.05,4.5}
  local function add(list,u,d,z,k,out) local x,y,h=side(u,d,z,k,out) list[#list+1]={x,y,h} end
  local arch,half=side(-4.5,1,44)
  -- The port side starts at the arch above the stern.
  a[1],c[1]={arch-2,half*.45,51.6},{arch-2,half*.45,51.6}
  add(a,-4.5,1,47.4,1,.6) add(c,-4.5,1,47.4,1,.6) step[1]=#a
  add(a,-2.2,1,47.4,1,.6) add(c,-2.2,1,47.4,1,.6) step[2]=#a
  add(c,-2.2,1,HIGH/UP+1.4,0,-4)
  for i=1,#main do add(a,main[i],1,30.4,1,.6) if i==1 then step[3]=#a end end
  for i=#main,1,-1 do add(a,main[i],-1,30.4,1,.6) end
  step[4]=#a
  add(c,-2.2,-1,HIGH/UP+1.4,0,-4)
  add(a,-2.2,-1,47.4,1,.6) add(c,-2.2,-1,47.4,1,.6) step[5]=#a
  add(a,-4.5,-1,47.4,1,.6) add(c,-4.5,-1,47.4,1,.6) step[6]=#a
  a[#a+1],c[#c+1]={arch-2,-half*.45,51.6},{arch-2,-half*.45,51.6}
  local n=#S.ribU
  -- The girth is the outer edge of the widest planks above the water.
  for i=1,n do add(b,S.ribU[i],1,0,0,2.4) add(e,S.ribU[i],1,10.8,.4,4.2) end
  for i=n,1,-1 do add(b,S.ribU[i],-1,0,0,2.4) add(e,S.ribU[i],-1,10.8,.4,4.2) end
  rail,castle,water,girth=outline(a),outline(c),outline(b),outline(e)
  -- The water line of a ship that sinks climbs up to the rail. These points lie on the side, 30 units higher.
  water.x2,water.y2={},{}
  for i=1,2*n do water.x2[i],water.y2[i]=side(S.ribU[i<=n and i or 2*n+1-i],i<=n and 1 or -1,30,1,2.4) end
  -- The front wall of the cabin: the edge above and the foot.
  local x,y=side(-2.2,1,HIGH/UP,0,-3)
  wallTop,wallFoot=outline{{x,y,HIGH/UP+1.2},{x,-y,HIGH/UP+1.2}},outline{{x+.6,y,S.DECK/UP},{x+.6,-y,S.DECK/UP}}
end

-- Pictures -----------------------------------------------------------------------
local looks={}
-- Return the shapes of one part of a ship. sail is the number of the colour that the hero chose, or 0.
local function look(kind,part,sail)
  local l=looks[kind]
  if not l then l={} looks[kind]=l end
  if not l[sail] then l[sail]={} end
  l=l[sail]
  if not l[part] then l[part]=Models.look(part=='hull' and 'hull' or type(part)=='number' and 'mast' or 'shipthing',Looks.options(kind,part,sail>0 and sail or nil)) end
  return l[part]
end
-- The things on a deck: name and place.
local things={{'wheel',S.WHEEL,0},{'rail',-2.24,0},{'casks',S.posts[5][1],S.posts[5][2]},{'crates',S.posts[6][1],S.posts[6][2]},{'chest',S.CHEST[1],S.CHEST[2]}}
-- One line across the picture. x is its place. The letters name the lines of the net: t top, f far rail, e edge of the high deck, g foot of the wall, n near rail and w lower end.
-- y is the height on the screen, and u and v are the texture coordinates. sf and sb are the depth of the lower end in front and of the water line behind.
-- wide tells that the planks are the lower end there, and not the water line.
-- For a ship that sinks, d0 and d1 are the height on the screen of the water on the main deck and on the high deck, df is the dry part of the far bulwark, and dw is the dry part of the front wall.
ffi.cdef[[typedef struct { float x,ty,tu,tv,fy,fu,fv,ey,eu,ev,gy,gu,gv,ny,nu,nv,wy,wu,wv,sf,sb,d0,d1,df,dw; bool wide; } tk_rib;]]
local RIBS=56
local paint,shine,mist,wave,board,proxy
local function view(s)
  local v=s.view
  local kind,sail=Looks.styleOf(s),s.sail or 0
  if v and v.kind==kind and v.colour==sail then return v end
  local old=v
  local style=Looks.styles[kind]
  v={ship=s,kind=kind,colour=sail,style=style,k=floor(s.a/STEP+.5)%16,ribs=ffi.new('tk_rib[?]',RIBS),strips={},items={},count=0,time=0,foam=0,calm=1,
    brace=0,fill=.5,set=0,lee=1,changeT=0,wheel=0,masts={},things={},fires={},lamps={},guns={},fades={0,0,0},people={},crowd=0,spots={},hoops={n=0},
    trail=old and old.trail or {n=0,next=0,t=0,x={},y={},fx={},fy={},at={},k={}}}
  v.hull={look=look(kind,'hull',sail),pose={holes=0},cell=old and old.hull.cell}
  local set=Looks.mastsOf(style)
  for n,i in ipairs(set) do
    local m=Looks.masts[i]
    v.masts[n]={mast=i,rip=0,look=look(kind,i,sail),pose={set=0,fill=0,brace=0,lee=1,rip=0},u=m.u,v=0,h=S.floorAt(m.u,0),along=m.lateen,cell=old and old.masts[n] and old.masts[n].mast==i and old.masts[n].cell or nil}
    if i==2 then v.main=v.masts[n] end
  end
  v.main=v.main or v.masts[1]
  for i,q in ipairs(things) do v.things[i]={thing=i,look=look(kind,q[1],sail),pose={turn=0},u=q[2],v=q[3],h=i==2 and HIGH or S.floorAt(q[2],q[3]),half=i==2 and 34 or 20,cell=old and old.things[i].cell} end
  v.flag={look=look(kind,'flag',sail),pose={},cell=old and old.flag.cell,paint=wave,view=v,x=0,y=0}
  v.plank,v.ramp={paint=board,view=v,x=0,y=0},{ramp=true}
  -- A plank is a little darker than the deck of its ship.
  for _,q in ipairs{v.plank,v.ramp} do q.red,q.green,q.blue=floor(style.deck/65536)*.9,floor(style.deck/256)%256*.9,style.deck%256*.9 end
  for i=1,#S.flames do v.fires[i]={fire=i} end
  for i=1,3 do v.lamps[i]={lamp=i,u=-4.72,v=(i-2)*1.05,h=(i==2 and 58 or 54)*UP} end
  -- Cold flames burn on the masts of a ghost ship.
  if style.torn then for n,i in ipairs(set) do local m=Looks.masts[i] v.lamps[3+n]={lamp=3+n,cold=true,u=m.u,v=0,h=S.floorAt(m.u,0)+m.h*UP+2} end end
  s.view=v
  return v
end
-- Record the shapes of a ship before it comes into view. One call prepares one part. Return false when all is ready. With wait, the call only tells.
local function prepare(s,wait)
  local v=s.view
  local kind,sail=Looks.styleOf(s),s.sail or 0
  if v and v.kind==kind and v.colour==sail then return false end
  if wait then return true end
  local l=looks[kind] and looks[kind][sail] or EMPTY
  if not l.hull then look(kind,'hull',sail) return true end
  for _,i in ipairs(Looks.mastsOf(Looks.styles[kind])) do if not l[i] then look(kind,i,sail) return true end end
  for _,q in ipairs(things) do if not l[q[1]] then look(kind,q[1],sail) return true end end
  view(s)
  return true
end
-- Ask for the picture of one part. A frame draws at most one hull or two masts, and the other parts keep their last picture.
local drew=0
local function ask(q,k,key)
  local c=q.cell
  local ready=c and c.id and c.key and c.look==q.look
  if ready and c.key~=key and drew>0 and drew+q.look.shapes>200 then Stage.show(q) return end
  if not ready or c.key~=key then
    if ready then drew=drew+q.look.shapes end
    q.key,q.k,q.angle=key,k,k*STEP-pi/4
    Stage.show(q,true)
    return true
  end
  Stage.show(q)
end

-- Places of one frame ------------------------------------------------------------
local A,B,ROLL,PITCH,HEAVE=1,1,0,0,0   -- A and B hold the true heading: fx-fy and fx+fy.
local EX,EY=0,0                        -- The place of the ship on the screen.
local K=1                              -- The size of its hull.
-- Return the place of a point of the ship on the screen, relative to EX and EY. h is its height above the water in pixels.
local function put(u,v,h)
  local x,y,z=u*T,v*T,h/UP
  local up=z+ROLL*y-PITCH*x+HEAVE
  x,y=x+PITCH*z,y-ROLL*z
  return (x*A+y*B)*C*K,((x*B-y*A)*C/2-up*UP)*K
end
local pa,pb=1,1                        -- The heading of the picture, as A and B.
local function move(o)
  local x,y,z,X,Y,Z,px,py=o.x,o.y,o.z,o.X,o.Y,o.Z,o.px,o.py
  for i=1,o.n do
    local a,b,c=x[i],y[i],z[i]
    local up=c+ROLL*b-PITCH*a+HEAVE
    px[i],py[i]=(a*pa+b*pb)*C*K,((a*pb-b*pa)*C/2-c*UP)*K
    a,b=a+PITCH*c,b-ROLL*c
    X[i],Y[i],Z[i]=(a*A+b*B)*C*K,((a*B-b*A)*C/2-up*UP)*K,up
  end
end
-- The water line stays level while the hull rises and sinks.
local function moveWater()
  local o=water
  for i=1,o.n do
    local x,y=o.x[i],o.y[i]
    local z=max(-9,min(34,PITCH*x-ROLL*y-HEAVE))
    local t=max(0,min(1,z/30))
    x,y=x+(o.x2[i]-x)*t,y+(o.y2[i]-y)*t
    o.X[i],o.Y[i]=(x*A+y*B)*C*K,(x*B-y*A)*C/2*K
    o.px[i],o.py[i]=(x*pa+y*pb)*C*K,((x*pb-y*pa)*C/2-z*UP)*K
  end
end
-- A chain is the near part or the far part of an outline from the left to the right.
local function newChain() local l={n=0,i=1,from=1,to=1,x={},y={},z={},px={},py={}} for i=1,24 do l.x[i],l.y[i],l.z[i],l.px[i],l.py[i]=0,0,0,0,0 end return l end
local far,near,wet,dry,edge,foot,belly=newChain(),newChain(),newChain(),newChain(),newChain(),newChain(),newChain()
local function chain(l,o,way,slack)
  local X,Y,Z,px,py,n=o.X,o.Y,o.Z,o.px,o.py,o.n
  local lo,hi=1,1
  for i=2,n do if X[i]<X[lo] then lo=i end if X[i]>X[hi] then hi=i end end
  local i,c,last=lo,0,-1e9
  while true do
    c=c+1
    last=max(last,X[i])
    l.x[c],l.y[c],l.z[c],l.px[c],l.py[c]=last,Y[i],Z[i],px[i],py[i]
    if i==hi or c==24 then break end
    i=(i-1+way)%n+1
  end
  -- An edge that points at the viewer is a vertical line. The chain starts and ends at its last point.
  -- The picture can show another corner as the end. When both are close, the chain takes the end of the picture.
  local first=1
  slack=slack or 0
  while first<c-1 do local d=l.x[first+1]-l.x[first] if d<.7 or d<slack and l.px[first+1]<l.px[first]+.3 then first=first+1 else break end end
  while c>first+1 do local d=l.x[c]-l.x[c-1] if d<.7 or d<slack and l.px[c-1]>l.px[c]-.3 then c=c-1 else break end end
  if first>1 then for i=first,c do local k=i-first+1 l.x[k],l.y[k],l.z[k],l.px[k],l.py[k]=l.x[i],l.y[i],l.z[i],l.px[i],l.py[i] end c=c-first+1 end
  l.n,l.i,l.from,l.to=c,1,lo,hi
  -- A corner that the picture shows on the wrong side of an end takes the texture of that end.
  local a,b=l.px[1],l.px[c]
  if a<b then for i=2,c-1 do l.px[i]=max(a,min(b,l.px[i])) end end
end
-- The state of a chain at x. The columns come from left to right, so the search goes on from the last place. Beyond the ends the picture moves as a whole.
local U0,V0,PU,PV,PX0,PX1,PY0,PY1=0,0,0,0,0,0,0,0
local ly,lz,lu,lv=0,0,0,0
local function at(l,x)
  local X,i,n=l.x,l.i,l.n
  local px,py
  if x<=X[1] then ly,lz,px,py=l.y[1],l.z[1],l.px[1]+x-X[1],l.py[1]
  elseif x>=X[n] then ly,lz,px,py=l.y[n],l.z[n],l.px[n]+x-X[n],l.py[n]
  else
    while i<n-1 and X[i+1]<x do i=i+1 end
    l.i=i
    local a,b=X[i],X[i+1]
    local t=b-a>1e-6 and (x-a)/(b-a) or 1
    ly,lz=l.y[i]+(l.y[i+1]-l.y[i])*t,l.z[i]+(l.z[i+1]-l.z[i])*t
    px,py=l.px[i]+(l.px[i+1]-l.px[i])*t,l.py[i]+(l.py[i+1]-l.py[i])*t
  end
  px,py=max(PX0,min(PX1,px)),max(PY0,min(PY1,py))
  lu,lv=U0+px*PU,V0+py*PV
  return py
end
-- Set ly, lu and lv to the lower end of the side at x. The widest planks reach farther out than the water line. Where the side shows its edge, they are this end.
local function low(x)
  at(wet,x)
  if belly.n<1 then return end
  local y,u,v=ly,lu,lv
  at(belly,x)
  if ly<y-.01 then ly,lu,lv=y,u,v else return true end
end
-- Let the water line end where the planks end, because the stem and the stern lean out over the sea.
local function widen()
  local a,b,n,m=wet,belly,wet.n,belly.n
  a.x0,a.x1=a.x[1],a.x[n]
  if m<1 then return end
  if b.x[m]>a.x1+.7 then n=n+1 a.x[n],a.y[n],a.px[n],a.py[n]=b.x[m],b.y[m],b.px[m],b.py[m] end
  if b.x[1]<a.x0-.7 then
    for i=n,1,-1 do a.x[i+1],a.y[i+1],a.px[i+1],a.py[i+1]=a.x[i],a.y[i],a.px[i],a.py[i] end
    n=n+1
    a.x[1],a.y[1],a.px[1],a.py[1]=b.x[1],b.y[1],b.px[1],b.py[1]
  end
  a.n=n
end
-- Columns start at the breaks. A wide gap between two breaks gets more columns.
local breaks,breakCount={},0
for i=1,24 do breaks[i]=0 end
local function mark(x)
  local n=breakCount
  local i=n
  while i>0 and breaks[i]>x do breaks[i+1]=breaks[i] i=i-1 end
  breaks[i+1]=x
  breakCount=n+1
end

-- Paint one column -----------------------------------------------------------------
-- Cut upright quads at the edges of a column, and at the sea when the ship sinks.
-- The renderer changes the last quad of a shape that rises from the ground. So such a shape always leaves a quad, also an empty one outside the column.
local cut0,cut1,flood,must=0,0,1e9
local froth                            -- Draws a quad of foam.
local function trim(x,y,w,h,u0,v0,u1,v1,r,g,b,a)
  local z,q=x+w,y+h
  if x>=cut1 or z<=cut0 or y>=flood then
    if must then corners(cut0,y,u0,v0,cut0,y,u0,v0,cut0,y,u0,v0,cut0,y,u0,v0,r,g,b,0) end
    return
  end
  local k=(u1-u0)/w
  if z>cut1 then u1=u0+(cut1-x)*k z=cut1 end
  if x<cut0 then u0=u0+(cut0-x)*k x=cut0 end
  if q>flood then v1=v0+(v1-v0)*(flood-y)/h q=flood end
  corners(x,y,u0,v0,z,y,u1,v0,z,q,u1,v1,x,q,u0,v1,r,g,b,a)
end
local blaze={}
local light=0
local ramp,planks,hoop                 -- They draw the end of a plank on a deck, a mark on the planks, and a ring below a person.
-- A mast leans with the ship, and its yards turn a little between two pictures.
local function drawMast(v,q)
  local cell=q.cell
  if not (cell and cell.id) then return end
  local s=R.S[cell.id]
  local X,Y,sx,sy,lx,ly=q.X,q.Y,q.sx,q.sy,v.lx,v.ly
  local det=1/(sx*ly+lx*sy)
  local up,low=s.oy,s.h-s.oy
  local pu,pv=(s.u1-s.u0)/s.w*det,(s.v1-s.v0)/s.h*det
  local ku,kv=s.u0+s.ox*pu/det,s.v0+s.oy*pv/det
  local lt,lb=X-sx*s.ox+lx*up,X-sx*s.ox-lx*low
  local rt,rb=lt+sx*s.w,lb+sx*s.w
  local a0,a1,b0,b1=max(cut0,min(cut1,lt)),max(cut0,min(cut1,rt)),max(cut0,min(cut1,lb)),max(cut0,min(cut1,rb))
  if a1<=a0 and b1<=b0 then return end
  local t=sy/sx
  local ta,tb=Y-ly*up+(a0-X-lx*up)*t,Y-ly*up+(a1-X-lx*up)*t
  local ba,bb=min(q.sea,Y+ly*low+(b0-X+lx*low)*t),min(q.sea,Y+ly*low+(b1-X+lx*low)*t)
  if ba<=ta and bb<=tb then return end
  local a=floor(255-q.fade*v.fades[q.mast])
  local x0,x1,x2,x3,y0,y1,y2,y3=a0-X,a1-X,b1-X,b0-X,ta-Y,tb-Y,bb-Y,ba-Y
  corners(a0,ta,ku+(ly*x0+lx*y0)*pu,kv+(sx*y0-sy*x0)*pv,a1,tb,ku+(ly*x1+lx*y1)*pu,kv+(sx*y1-sy*x1)*pv,
    b1,bb,ku+(ly*x2+lx*y2)*pu,kv+(sx*y2-sy*x2)*pv,b0,ba,ku+(ly*x3+lx*y3)*pu,kv+(sx*y3-sy*x3)*pv,v.r,v.g,v.b,a)
end
local function drawPerson(q)
  local e=q.e
  -- The figure gets its place on the screen and not in the world, so it keeps still on the planks.
  local x,y,z,gx,gy,metal=e.x,e.y,e.z,R.gx,R.gy,e.metal
  e.x,e.y,e.z,e.metal,R.gx,R.gy=0,0,0,nil,q.X,q.Y
  must=e.rise or e.grow or e.over
  R.figure(e,q.X,q.Y,light)
  must=nil
  e.x,e.y,e.z,e.metal,R.gx,R.gy=x,y,z,metal,gx,gy
end
local function drawItem(v,q)
  if q.mast then drawMast(v,q) return elseif q.ramp then ramp(q) return elseif q.spot then planks(q) return elseif q.hoop then hoop(q) return end
  flood=q.sea
  R.take(trim)
  if q.e then drawPerson(q)
  elseif q.thing then
    local c=q.cell
    if c and c.id then sprite(c.id,q.X,q.Y,v.r,v.g,v.b,255) end
  elseif q.fire then
    local k=q.size
    sprite(ids.halo,q.X,q.Y-7*k,255,140,44,96,false,k*1.5)
    sprite(blaze[floor(v.time*11+q.fire*3)%8],q.X,q.Y,250,250,250,255,q.fire%2==0,k)
  elseif q.lamp then
    local c=v.style.torn and 1 or 0
    local a=(.25+.75*light)*(1+.08*sin(v.time*9+q.lamp*4))
    if q.cold then
      local k=.9+.12*sin(v.time*5.3+q.lamp*2)
      sprite(ids.halo,q.X,q.Y,70,255,170,floor(120+70*light),false,.8*k)
      sprite(ids.halo,q.X+.7*sin(v.time*8+q.lamp),q.Y-1.5*k,170,255,214,230,false,.3*k)
    else sprite(ids.halo,q.X,q.Y,255-150*c,206+49*c,110+60*c,floor(min(255,190*a)),false,.7) end
  end
  R.take()
  flood=1e9
end
-- Draw the dry part of a deck between two ribs. w0 and w1 are the height of the water there. Foam runs along the edge.
local BULWARK=8.3                      -- The way on the screen from the rail down to the deck.
local function part(v,x0,y0,u0,v0,Y0,U0,V0,w0,x1,y1,u1,v1,Y1,U1,V1,w1)
  local h0,h1=max(.1,Y0-y0),max(.1,Y1-y1)
  local a,b=max(0,min(1,(w0-y0)/h0)),max(0,min(1,(w1-y1)/h1))
  local a0,a1,b0,b1=0,a,0,b
  if v.near then a0,a1,b0,b1=a,1,b,1 end
  if a1-a0<.002 and b1-b0<.002 then return end
  corners(x0,y0+h0*a0,u0+(U0-u0)*a0,v0+(V0-v0)*a0,x1,y1+h1*b0,u1+(U1-u1)*b0,v1+(V1-v1)*b0,x1,y1+h1*b1,u1+(U1-u1)*b1,v1+(V1-v1)*b1,x0,y0+h0*a1,u0+(U0-u0)*a1,v0+(V0-v0)*a1,v.r,v.g,v.b,255)
  if a==b and (a==0 or a==1) then return end
  local p,q,seed=y0+h0*a,y1+h1*b,floor(v.time*4)+floor(x0)
  if v.near then froth(x0,p-3,x1,q-3,x1,q+2,x0,p+2,seed,.2,.2,.75,.75) else froth(x0,p-2,x1,q-2,x1,q+3,x0,p+3,seed,.75,.75,.2,.2) end
end
-- Draw one column of a ship that sinks. The part under the water shows as a pale shape, and only the part above the water stays solid.
local function drown(c,v,p,q,x0,x1)
  local r,g,b=v.r,v.g,v.b
  local items,n=v.items,v.count
  corners(x0,p.fy,p.fu,p.fv,x1,q.fy,q.fu,q.fv,x1,q.ny,q.nu,q.nv,x0,p.ny,p.nu,p.nv,64,112,160,v.deep)
  local BULWARK=BULWARK*v.k0
  local h,d,e=BULWARK*v.pv,p.df,q.df
  if d>0 or e>0 then
    if d>0 and e>0 then corners(x0,p.ty,p.tu,p.tv,x1,q.ty,q.tu,q.tv,x1,q.fy,q.fu,q.fv,x0,p.fy,p.fu,p.fv,r,g,b,255) end
    corners(x0,p.fy,p.fu,p.fv,x1,q.fy,q.fu,q.fv,x1,q.fy+e,q.fu,q.fv+e*v.pv,x0,p.fy+d,p.fu,p.fv+d*v.pv,r,g,b,255)
  end
  if c.back then
    part(v,x0,p.fy+BULWARK,p.fu,p.fv+h,p.ey,p.eu,p.ev,p.d0,x1,q.fy+BULWARK,q.fu,q.fv+h,q.ey,q.eu,q.ev,q.d0)
    for i=1,n do local m=items[i] if not m.up and m.r>x0 and m.l<x1 then drawItem(v,m) end end
    part(v,x0,p.ey,p.eu,p.ev,p.ny,p.nu,p.nv,p.d1,x1,q.ey,q.eu,q.ev,q.ny,q.nu,q.nv,q.d1)
    for i=1,n do local m=items[i] if m.up and m.r>x0 and m.l<x1 then drawItem(v,m) end end
  else
    if c.front then
      part(v,x0,p.fy+BULWARK,p.fu,p.fv+h,p.ey,p.eu,p.ev,p.d1,x1,q.fy+BULWARK,q.fu,q.fv+h,q.ey,q.eu,q.ev,q.d1)
      local s,t=p.dw,q.dw
      if s>0 or t>0 then corners(x0,p.ey,p.eu,p.ev,x1,q.ey,q.eu,q.ev,x1,q.ey+(q.gy-q.ey)*t,q.eu+(q.gu-q.eu)*t,q.ev+(q.gv-q.ev)*t,x0,p.ey+(p.gy-p.ey)*s,p.eu+(p.gu-p.eu)*s,p.ev+(p.gv-p.ev)*s,r,g,b,255) end
      part(v,x0,p.gy,p.gu,p.gv,p.ny,p.nu,p.nv,p.d0,x1,q.gy,q.gu,q.gv,q.ny,q.nu,q.nv,q.d0)
    else part(v,x0,p.fy+BULWARK,p.fu,p.fv+h,p.ny,p.nu,p.nv,c.high and p.d1 or p.d0,x1,q.fy+BULWARK,q.fu,q.fv+h,q.ny,q.nu,q.nv,c.high and q.d1 or q.d0) end
    for i=1,n do local m=items[i] if m.r>x0 and m.l<x1 then drawItem(v,m) end end
  end
  if p.wy>p.ny or q.wy>q.ny then corners(x0,min(p.ny,p.wy),p.nu,p.nv,x1,min(q.ny,q.wy),q.nu,q.nv,x1,q.wy,q.wu,q.wv,x0,p.wy,p.wu,p.wv,r,g,b,255) end
end
function paint(c,ox,oy,power)
  local v=c.view
  light=power or 0
  local p,q=v.ribs[c.i],v.ribs[c.i+1]
  local x0,x1=p.x,q.x
  cut0,cut1=x0,x1
  local r,g,b=v.r,v.g,v.b
  local items,n=v.items,v.count
  if c.bare then for i=1,n do local e=items[i] if e.r>x0 and e.l<x1 then drawItem(v,e) end end return end
  if v.deep then return drown(c,v,p,q,x0,x1) end
  corners(x0,p.ty,p.tu,p.tv,x1,q.ty,q.tu,q.tv,x1,q.fy,q.fu,q.fv,x0,p.fy,p.fu,p.fv,r,g,b,255)
  if c.back then
    -- The stern is near, so the high deck covers the people in front of it.
    corners(x0,p.fy,p.fu,p.fv,x1,q.fy,q.fu,q.fv,x1,q.ey,q.eu,q.ev,x0,p.ey,p.eu,p.ev,r,g,b,255)
    for i=1,n do local e=items[i] if not e.up and e.r>x0 and e.l<x1 then drawItem(v,e) end end
    corners(x0,p.ey,p.eu,p.ev,x1,q.ey,q.eu,q.ev,x1,q.ny,q.nu,q.nv,x0,p.ny,p.nu,p.nv,r,g,b,255)
    for i=1,n do local e=items[i] if e.up and e.r>x0 and e.l<x1 then drawItem(v,e) end end
  else
    if c.front then
      corners(x0,p.fy,p.fu,p.fv,x1,q.fy,q.fu,q.fv,x1,q.ey,q.eu,q.ev,x0,p.ey,p.eu,p.ev,r,g,b,255)
      corners(x0,p.ey,p.eu,p.ev,x1,q.ey,q.eu,q.ev,x1,q.gy,q.gu,q.gv,x0,p.gy,p.gu,p.gv,r,g,b,255)
      corners(x0,p.gy,p.gu,p.gv,x1,q.gy,q.gu,q.gv,x1,q.ny,q.nu,q.nv,x0,p.ny,p.nu,p.nv,r,g,b,255)
    else corners(x0,p.fy,p.fu,p.fv,x1,q.fy,q.fu,q.fv,x1,q.ny,q.nu,q.nv,x0,p.ny,p.nu,p.nv,r,g,b,255) end
    for i=1,n do local e=items[i] if e.r>x0 and e.l<x1 then drawItem(v,e) end end
  end
  corners(x0,p.ny,p.nu,p.nv,x1,q.ny,q.nu,q.nv,x1,q.wy,q.wu,q.wv,x0,p.wy,p.wu,p.wv,r,g,b,255)
end

-- Water ------------------------------------------------------------------------------
local noise={}                         -- The middle of 16 pictures with noise: the left end and the top end of each.
local fw,fh=0,0                        -- The size of this part.
local wu,wv=0,0                        -- A white point of the atlas.
-- A quad of foam. The four numbers at the end tell how thick the foam is at each corner, from 0 to 1. The noise breaks it up between them.
function froth(x0,y0,x1,y1,x2,y2,x3,y3,seed,a,b,c,d)
  local i=floor(seed)%16*2
  local u,w=noise[i+1],noise[i+2]
  corners(x0,y0,u,w,x1,y1,u+fw,w,x2,y2,u+fw,w+fh,x3,y3,u,w+fh,240,248,255,30+175*a,30+175*c,30+175*b,30+175*d)
end
local function flat(x0,y0,x1,y1,x2,y2,x3,y3,r,g,b,a,a2) corners(x0,y0,wu,wv,x1,y1,wu,wv,x2,y2,wu,wv,x3,y3,wu,wv,r,g,b,a,a2) end
-- The water beside the hull: a reflection that fades, and foam.
function shine(c)
  local v=c.view
  local p,q=v.ribs[c.i],v.ribs[c.i+1]
  local x0,x1=p.x,q.x
  local y0,y1=p.wy,q.wy
  local time=v.time
  if not v.deep then
    -- The mirror picture runs up the side from the water line.
    local h=c.long
    local a,b=(p.nv-p.wv)/max(4,p.wy-p.ny)*h,(q.nv-q.wv)/max(4,q.wy-q.ny)*h
    local i=time*1.6+c.i*.9
    local w0,w1=sin(i)*.9,sin(i+.9)*.9
    corners(x0,y0-.5,p.wu,p.wv,x1,y1-.5,q.wu,q.wv,x1+w1,y1+h,q.wu,q.wv+b,x0+w0,y0+h,p.wu,p.wv+a,72,96,128,170,0)
  end
  -- The foam breaks up toward the open water. It climbs up at the bow, and it ends in a point.
  local k=v.foam
  local seed=c.i*3+floor(time*(2.4+4*k))
  local f0,f1=.5+.5*sin(c.i*2.1+time*1.7),.5+.5*sin(c.i*2.1+2.1+time*1.7)
  local n0,n1=max(0,1-abs(x0-c.bow)/40)*k*c.show,max(0,1-abs(x1-c.bow)/40)*k*c.show
  local w0,w1=c.first and .3 or 1.5+2.4*k+1.4*f0*k+3*n0,c.last and .3 or 1.5+2.4*k+1.4*f1*k+3*n1
  -- Over a side under the water, only a little foam stays.
  local g0,g1=1,1
  if v.deep then
    local calm=.4*max(0,1-v.ship.sunk/S.SINK)
    g0,g1=max(calm,min(1,(p.wy-p.ny)/7)),max(calm,min(1,(q.wy-q.ny)/7))
  end
  froth(x0,y0-1.2-4*n0,x1,y1-1.2-4*n1,x1,y1+w1,x0,y0+w0,seed,(.42+.3*k+.14*f0)*g0,(.42+.3*k+.14*f1)*g1,.1*g0,.1*g1)
end
-- The green mist around a ghost ship.
function mist(c)
  local p,q,time=c.view.ribs[c.i],c.view.ribs[c.i+1],c.view.time
  sprite(ids.halo,(p.x+q.x)/2+sin(time*.7+c.i)*3,(p.wy+q.wy)/2+1,110,255,190,floor(78+26*sin(time*1.3+c.i*2)),false,1.7)
end
-- The flag waves toward the left of the screen, where the wind goes.
function wave(e)
  local v=e.view
  local c=e.cell
  if not (c and c.id) then return end
  local s=R.S[c.id]
  local w,h=s.w/6,s.h
  local x,y=e.X-s.ox,e.Y-s.oy
  local t=v.time*(4.4+2.6*(1.3-v.calm))
  for i=0,5 do
    local a,b=1-i/6,1-(i+1)/6
    local p,q=sin(t-a*5)*2.2*a+a*a*5*v.calm,sin(t-b*5)*2.2*b+b*b*5*v.calm
    local u0,u1=s.u0+(s.u1-s.u0)*i/6,s.u0+(s.u1-s.u0)*(i+1)/6
    local k=min(255,235-30*sin(t-a*5+.9)*a)
    corners(x+i*w,y+p,u0,s.v0,x+(i+1)*w,y+q,u1,s.v0,x+(i+1)*w,y+h+q,u1,s.v1,x+i*w,y+h+p,u0,s.v1,k,k,k,255)
  end
end
-- A plank from the rail to the shore or to the rail of another ship. The end on a deck is a record of its own among the people there.
function ramp(q) board(q) end
function board(e)
  local x0,y0,x1,y1=e.x0,e.y0,e.x1,e.y1
  local wx,wy=e.wx,e.wy
  local r,g,b=e.red,e.green,e.blue
  local k=1+.9/max(1,sqrt(wx*wx+wy*wy))
  flat(x0-wx*k,y0-wy*k+1.2,x1-wx*k,y1-wy*k+1.2,x1+wx*k,y1+wy*k+1.2,x0+wx*k,y0+wy*k+1.2,48,30,28,255)
  flat(x0-wx,y0-wy,x1-wx,y1-wy,x1+wx,y1+wy,x0+wx,y0+wy,r,g,b,255)
  flat(x0-wx*.05,y0-wy*.05,x1-wx*.05,y1-wy*.05,x1+wx*.12,y1+wy*.12,x0+wx*.12,y0+wy*.12,r*.73,g*.7,b*.7,255)
  local n=floor(e.long*3.2)
  local dx,dy=(x1-x0)/max(1,n),(y1-y0)/max(1,n)
  local l=max(.1,sqrt(dx*dx+dy*dy))
  for i=1,n-1 do
    local x,y=x0+dx*i,y0+dy*i
    flat(x-wx,y-wy,x-wx+dx/l*1.3,y-wy+dy/l*1.3,x+wx+dx/l*1.3,y+wy+dy/l*1.3,x+wx,y+wy,r*.58,g*.55,b*.58,255)
  end
end

-- Add a thing to the list that a ship draws on its deck.
local function add(v,q) local n=v.count+1 v.count=n v.items[n]=q end

-- Marks on the planks ----------------------------------------------------------------
-- The ground shows where a blow lands, but the ground under a ship is the sea. So the ship paints such a mark on its deck.
-- n is the form of a mark: 0 circle, 1 ring, 2 cone and 3 line. r is its reach, r0 the inner radius, and half the half angle or the half width.
local lines={}                         -- Lines across the deck: u, half of the width, the number of the deck, and true when the deck goes on to the next line.
for k,q in ipairs{{-4.35,BREAK,11},{BREAK,2.7,24},{2.7,3.9,6}} do
  for i=0,q[3] do local u=q[1]+(q[2]-q[1])*i/q[3] lines[#lines+1]={u,S.beam(u)-.3,k,i<q[3]} end
end
local levels={HIGH,S.DECK,S.DECK+S.FORE}
local SAMPLES=20
-- The way from a point of the deck to the edge of a mark. It is negative inside. a and b start at the mark.
local function edgeOf(q,a,b,du,dv)
  local n,l=q.n,sqrt(a*a+b*b)
  if n==0 then return l-q.r elseif n==1 then return max(l-q.r,q.r0-l) end
  local p,w=a*du+b*dv,abs(b*du-a*dv)
  if n==2 then return max(l-q.r,w*cos(q.half)-p*sin(q.half)) end
  return max(w-q.half,p-q.r,-p)
end
-- Find the parts of each line that lie in the mark. A line has at most two parts.
local function measure(m,q)
  local count,part,K=m.count,m.part,K
  m.any=false
  for i=1,#lines do
    local u,b=lines[i][1]-m.u,lines[i][2]
    local gap,n,k,last,from=2*b/SAMPLES,0,(i-1)*4,0,nil
    for j=0,SAMPLES do
      local v=-b+gap*j
      local e=edgeOf(q,u*K,(v-m.v)*K,m.du,m.dv)
      if e<=0 and not from then from=j==0 and v or v+gap*e/(last-e) end
      if from and n<2 and (e>0 or j==SAMPLES) then
        n=n+1
        part[k+n*2-1],part[k+n*2]=from,e>0 and v-gap-gap*last/(e-last) or v
        from=nil
      end
      last=e
    end
    count[i]=n
    if n>0 then m.any=true end
  end
end
local plain,plainRim={255,96,52},{255,226,190}
local function placeMarks(s,v,l,n)
  for i=1,#l do
    local q=l[i]
    if q.n and (q.x-s.x)^2+(q.y-s.y)^2<(q.r+4.6)^2 then
      n=n+1
      local m=v.spots[n]
      if not m then m={count={},part={},base={},high={spot=true,up=true},main={spot=true,up=false},at={}} m.high.mark,m.main.mark=m,m v.spots[n]=m end
      local a,b=S.localOf(s,q.x,q.y)
      local du,dv=1,0
      if q.dx then du,dv=q.dx*s.fx+q.dy*s.fy,q.dx*s.fy-q.dy*s.fx end
      if m.q~=q or m.r~=q.r or abs(m.u-a)+abs(m.v-b)+abs(m.du-du)+abs(m.dv-dv)>.004 then m.q,m.r,m.u,m.v,m.du,m.dv=q,q.r,a,b,du,dv measure(m,q) end
      if m.any then
        for k=1,3 do
          local x,y=put(0,0,levels[k]) local ux,uy=put(1,0,levels[k]) local vx,vy=put(0,1,levels[k])
          local o=(k-1)*6
          m.base[o+1],m.base[o+2],m.base[o+3],m.base[o+4],m.base[o+5],m.base[o+6]=EX+x,EY+y,ux-x,uy-y,vx-x,vy-y
        end
        -- The body of a mark gets stronger until the blow. Then it flashes, and its trace fades.
        local age,power=q.age or -1,(q.strength or 1)*(q.mine and .6 or 1)
        local c,rim=q.look and q.look.color or plain,q.look and q.look.hot or plainRim
        if age<0 then
          local k=1-max(0,q.t)/max(.05,q.time or q.delay or 1)
          m.fill,m.rim,m.hot=(64+76*k)*power,(170+60*sin(v.time*(9+14*k)))*power,k>.88
        else
          local k=max(0,1-age/(q.life or .5))
          m.fill,m.rim,m.hot=(age<.16 and 225 or 74*k)*power,(age<.16 and 255 or 60*k)*power,age<.16
        end
        m.r1,m.g1,m.b1,m.r2,m.g2,m.b2=c[1],c[2],c[3],rim[1],rim[2],rim[3]
        for k=1,2 do
          local e=k==1 and m.high or m.main
          -- A mark lies below all people and things.
          e.sum,e.l,e.r=-1e3+n,EX-160,EX+160
          add(v,e)
        end
      end
    end
  end
  return n
end
-- Cut a quad at both edges of a column. Each corner has its own strength.
local ax,ay,aw,bx,by,bw={},{},{},{},{},{}
local function cutAt(n,x,way)
  -- way is 1 for the left edge and -1 for the right one.
  local c=0
  for i=1,n do
    local j=i%n+1
    local p,q=(ax[i]-x)*way,(ax[j]-x)*way
    if p>=0 then c=c+1 bx[c],by[c],bw[c]=ax[i],ay[i],aw[i] end
    if p>=0 and q<0 or p<0 and q>=0 then local t=p/(p-q) c=c+1 bx[c],by[c],bw[c]=x,ay[i]+(ay[j]-ay[i])*t,aw[i]+(aw[j]-aw[i])*t end
  end
  ax,ay,aw,bx,by,bw=bx,by,bw,ax,ay,aw
  return c
end
-- a is the strength of the first two corners and a2 the strength of the last two.
local function slice(x0,y0,x1,y1,x2,y2,x3,y3,r,g,b,a,a2)
  local lo,hi=min(x0,x1,x2,x3),max(x0,x1,x2,x3)
  if lo>=cut1 or hi<=cut0 then return end
  a2=a2 or a
  if lo>=cut0 and hi<=cut1 then flat(x0,y0,x1,y1,x2,y2,x3,y3,r,g,b,a,a2) return end
  ax[1],ay[1],ax[2],ay[2],ax[3],ay[3],ax[4],ay[4]=x0,y0,x1,y1,x2,y2,x3,y3
  aw[1],aw[2],aw[3],aw[4]=a,a,a2,a2
  local n=4
  if lo<cut0 then n=cutAt(n,cut0,1) end
  if hi>cut1 then n=cutAt(n,cut1,-1) end
  for i=2,n-1,2 do local j=min(n,i+2) corners(ax[1],ay[1],wu,wv,ax[i],ay[i],wu,wv,ax[i+1],ay[i+1],wu,wv,ax[j],ay[j],wu,wv,r,g,b,aw[1],aw[i+1],aw[i],aw[j]) end
end
local RIM=.085
function planks(e)
  local m=e.mark
  local part,count,base=m.part,m.count,m.base
  local fill,rim=floor(m.fill),floor(min(255,m.rim))
  local r,g,b=m.r1,m.g1,m.b1
  if m.hot then r,g,b=(r+255)/2,(g+255)/2,(b+255)/2 end
  for i=1,#lines-1 do
    local l=lines[i]
    local n,w=count[i],count[i+1]
    if l[4] and (l[3]==1)==e.up and n>0 and w>0 then
      local o=(l[3]-1)*6
      local x,y,ux,uy,vx,vy=base[o+1],base[o+2],base[o+3],base[o+4],base[o+5],base[o+6]
      local u0,u1=l[1],lines[i+1][1]
      local x0,y0,x1,y1=x+u0*ux,y+u0*uy,x+u1*ux,y+u1*uy
      local p,q=(i-1)*4,i*4
      for j=1,max(n,w) do
        -- One part beside two parts splits in the middle of their gap.
        local a0,b0,a1,b1
        if n>=w then a0,b0=part[p+j*2-1],part[p+j*2] else local c=(part[q+2]+part[q+3])/2 a0,b0=j==1 and part[p+1] or c,j==1 and c or part[p+2] end
        if w>=n then a1,b1=part[q+j*2-1],part[q+j*2] else local c=(part[p+2]+part[p+3])/2 a1,b1=j==1 and part[q+1] or c,j==1 and c or part[q+2] end
        slice(x0+a0*vx,y0+a0*vy,x0+b0*vx,y0+b0*vy,x1+b1*vx,y1+b1*vy,x1+a1*vx,y1+a1*vy,r,g,b,fill)
        local c,d=min(b0,a0+RIM),min(b1,a1+RIM)
        slice(x0+a0*vx,y0+a0*vy,x0+c*vx,y0+c*vy,x1+d*vx,y1+d*vy,x1+a1*vx,y1+a1*vy,m.r2,m.g2,m.b2,rim)
        c,d=max(a0,b0-RIM),max(a1,b1-RIM)
        slice(x0+c*vx,y0+c*vy,x0+b0*vx,y0+b0*vy,x1+b1*vx,y1+b1*vy,x1+d*vx,y1+d*vy,m.r2,m.g2,m.b2,rim)
      end
    end
  end
end

-- Rings on the planks -----------------------------------------------------------------
-- A champion has a ring of light, and a large body has a wide shadow and a ring. The renderer draws them on the ground as one piece.
-- A ship draws them on its deck and cuts them at each column. A ring stays inside the rail.
local TURN=24
local around={}
for i=1,TURN do around[i*2-1],around[i*2]=cos(i*TAU/TURN),sin(i*TAU/TURN) end
-- Return the place on the screen of a point beside the middle of a ring.
local function beside(q,a,b)
  a=max(q.lo,min(q.hi,q.u+a))
  local side=S.beam(a)-.3
  a,b=a-q.u,max(-side,min(side,q.w+b))-q.w
  return q.X+a*q.ux+b*q.vx,q.Y+a*q.uy+b*q.vy
end
-- Eight points turn slowly around the ring. k is the first place of their list, wide half the width of a point and far its length.
local function spikes(q,k,r,wide,far,now)
  local x,y=q.sx,q.sy
  for i=0,7 do
    local a=now*.35+i*pi/4
    local r0,r1,l,h=r-.02,r+(i%2==0 and far or far*.53),a-wide/r,a+wide/r
    x[k],y[k]=beside(q,cos(l)*r0,sin(l)*r0)
    x[k+1],y[k+1]=beside(q,cos(a)*r1,sin(a)*r1)
    x[k+2],y[k+2]=beside(q,cos(h)*r0,sin(h)*r0)
    k=k+3
  end
end
-- kind is 1 for a shadow and 2 for a ring. r is the radius.
local function placeRing(v,e,kind,u,w,h,r)
  local n=v.hoops.n+1
  v.hoops.n=n
  local q=v.hoops[n]
  if not q then q={hoop=true,x={},y={},sx={},sy={}} v.hoops[n]=q end
  local x,y=put(u,w,h)
  local ux,uy=put(u+1,w,h) local vx,vy=put(u,w+1,h)
  q.e,q.kind,q.u,q.w,q.size,q.X,q.Y,q.ux,q.uy,q.vx,q.vy=e,kind,u,w,r,EX+x,EY+y,ux-x,uy-y,vx-x,vy-y
  q.up=u<=BREAK
  if q.up then q.lo,q.hi=-4.35,BREAK else q.lo,q.hi=BREAK+.04,3.9 end
  for i=1,TURN do q.x[i],q.y[i]=beside(q,around[i*2-1]*r,around[i*2]*r) end
  local wide=r*22.63+2
  if kind==2 and e.metal then
    local hot=e.heat or 0
    spikes(q,1,r,.17,.44+.34*hot,v.time) spikes(q,25,r,.1,.3+.3*hot,v.time)
    wide=wide+18
  end
  -- A ring lies on the marks and below all people and things.
  wide=wide*K
  q.sum,q.l,q.r=-900+n,q.X-wide,q.X+wide
  add(v,q)
end
-- One band of a ring. k and h are its outer edge as a part of the outline, sideways and upright. k2 and h2 are the inner edge.
local function round(q,k,h,k2,h2,r,g,b,a,a2)
  local X,Y,x,y=q.X,q.Y,q.x,q.y
  local j=TURN
  for i=1,TURN do
    local c,d,e,f=x[j]-X,y[j]-Y,x[i]-X,y[i]-Y
    slice(X+c*k,Y+d*h,X+e*k,Y+f*h,X+e*k2,Y+f*h2,X+c*k2,Y+d*h2,r,g,b,a,a2)
    j=i
  end
end
-- A thin line at the outer edge k. thick is its width in pixels.
local function line(q,k,thick,r,g,b,a) round(q,k,k,k-thick/22.63/q.size,k-thick*.75/11.31/q.size,r,g,b,a) end
function hoop(q)
  local e=q.e
  if q.kind==1 then
    local a=(e.alpha or 255)/255*(1-min(.6,(e.lift or 0)/220))
    round(q,.389,.389,0,0,14,8,22,172*a,178*a)
    round(q,.704,.704,.389,.389,14,8,22,104*a,172*a)
    round(q,1,1,.704,.704,14,8,22,0,104*a)
    return
  end
  local c=e.metal
  if c then
    local hot,x,y=e.heat or 0,q.sx,q.sy
    local r,g,b=c[1]+(255-c[1])*.6*hot,c[2]+(255-c[2])*.6*hot,c[3]+(255-c[3])*.6*hot
    round(q,1,1,.45-.3*hot,.45-.3*hot,r,g,b,92+118*hot,0)
    for i=1,22,3 do slice(x[i],y[i],x[i+1],y[i+1],x[i+1],y[i+1],x[i+2],y[i+2],30,22,38,150) end
    line(q,1+.05/q.size,3.6+1.2*hot,30,22,38,150)
    line(q,1,1.6+1.2*hot,r,g,b,250)
    for i=25,46,3 do slice(x[i],y[i],x[i+1],y[i+1],x[i+1],y[i+1],x[i+2],y[i+2],r,g,b,250) end
  end
  -- The red ring of the target, or the yellow one of the focus.
  if e.spread and e.ring then line(q,e.r/q.size,1.9,e.ring[1],e.ring[2],e.ring[3],235) end
end

-- One ship -------------------------------------------------------------------------
local function turnTo(a,b) return (a-b+pi)%TAU-pi end
local function strip(v,i,kind)
  local c=v.strips[i]
  if not c then c={view=v,x=0,y=0,bow=0} v.strips[i]=c end
  c.paint=kind
  return c
end
-- Choose the heading of a picture. The present one stays a little longer, so it does not flicker. part is 1 for whole headings and .5 for half ones.
-- A ship that points up or down the screen shows no side, and a ship that points to the left or to the right shows no stern.
-- The pictures beside these headings have more to show, so they stay longer.
-- For the same reason, a half heading beside a ship that points up or down serves only the way to that heading.
local function heading(a,now,part)
  a=a/STEP
  local low=floor(a/part)*part
  local best,k=1e9,now
  for i=low,low+part,part do
    local n=i%16
    local d=abs(a-i)+(n==2 and .24 or n==10 and .5 or (n==6 and a>=i or n==14 and a<i) and .3 or 0)*part-(n==now and .08*part or 0)
    if (n==1.5 or n==9.5) and a<i or (n==2.5 or n==10.5) and a>i then d=d+.4 end
    if d<best then best,k=d,n end
  end
  return k
end
-- Choose the pictures of a ship.
local function pictures(s,v,dt)
  local k=heading(s.a,v.k,1)
  v.k=k
  local holes=0
  for i=1,7 do if s.holes[i] then holes=holes+2^(i-1) end end
  v.hull.pose.holes,v.hull.pose.scars=holes,s.scars or 0
  holes=holes+128*(s.scars or 0)
  -- The hull is long, so a wrong heading bends it. While the ship turns, it has a picture for each half heading.
  local half=heading(s.a,v.half or k,.5)
  v.half=half
  ask(v.hull,half,holes*32+half*2)
  local wind=G.weather and G.weather.wind or .3
  local du,dv=S.WX*s.fx+S.WY*s.fy,S.WX*s.fy-S.WY*s.fx
  v.changeT=v.changeT-dt
  if v.changeT<=0 or not v.ready then
    v.changeT,v.ready=.16,true
    -- The sails open in four steps.
    v.set=floor((s.set or 0)*4+.5)/4
    -- The yards follow the wind, and without sails they stand across the ship. Yards that point to the viewer look thin, so they turn a little further.
    -- The present place of the yards costs less, so they do not swing to and fro. Close to the wind they keep their side.
    if abs(dv)>.12 then v.lee=dv>0 and 1 or -1 end
    local brace=v.set>0 and max(-.81,min(.81,atan2(abs(dv)*v.lee,du)*.42)) or 0
    local best,turn=1e9,0
    for i=-3,3 do
      local b=i*.27
      local face=cos(k*STEP-b-pi/4)
      local cost=abs(b-brace)+3*max(0,.5-abs(face))-(face>0 and .05 or 0)-(abs(b-v.brace)<.01 and .09 or 0)
      if cost<best then best,turn=cost,b end
    end
    v.brace=turn
    -- A slow gust fills the sails.
    local fill=(du<-.55 and .3 or .55)+.25*min(1.4,wind)+.2*sin(v.time*.7+(s.id or 0))
    if abs(fill-v.fill)>.17 then v.fill=max(.25,min(1,floor(fill*4+.5)/4)) end
  end
  -- The cloth tears in three steps. One mast changes in a frame, because a new look needs time.
  local rip=s.rig>.74 and 0 or s.rig>.5 and 1 or s.rig>=S.BROKEN and 2 or 3
  local tore=false
  for i,q in ipairs(v.masts) do
    local p=q.pose
    if q.rip~=rip and not tore then tore,q.rip,q.look=true,rip,look(v.kind,q.mast+10*rip,v.colour) end
    p.rip=q.rip
    p.set,p.fill,p.brace,p.lee=v.set,v.set>0 and v.fill or 0,v.brace,v.set>0 and v.lee or 1
    if s.sunk then p.set,p.fill=min(p.set,.5),min(p.fill,.25) end
    local key=((((p.lee+1)*10+floor(p.brace/.27+4.5))*5+floor(p.fill*4+.5))*5+floor(p.set*4+.5))*16+k
    -- The pose that the picture shows sets the turn of the yards.
    if ask(q,k,key) then q.turn=p.brace end
  end
  for i,q in ipairs(v.things) do
    if i==1 then
      -- The wheel turns with the rudder.
      v.wheel=v.wheel+(s.w*3.2-v.wheel)*min(1,6*dt)
      local n=floor(v.wheel*4+.5)
      q.pose.turn=n*pi/16
      ask(q,k,(n+40)*16+k)
    else ask(q,k,k) end
  end
  local f=v.flag
  f.key,f.angle=1,0
  Stage.show(f)
end
-- Set the maps of a frame: the heading, the waves and the texture of the hull. Return false when the ship is out of sight.
local function frame(s,v,scene,dt)
  local q=R.density
  EX,EY=floor(((s.x-s.y)*16+R.w/2-scene.camx)*q+.5)/q,floor(((s.x+s.y)*8-SEA+R.h/2-scene.camy)*q+.5)/q
  if EX<-160 or EX>R.w+160 or EY<-90 or EY>R.h+190 then return false end
  pictures(s,v,dt)
  local cell=v.hull.cell
  if not cell.id then return false end
  -- A calm sea lifts the hull by whole pixels and does not tilt it, so the picture stays clear.
  local roll,pitch=s.roll,s.pitch
  local quiet=s.sunk and 0 or .0075
  ROLL=roll>quiet and roll-quiet or roll<-quiet and roll+quiet or 0
  PITCH=pitch>quiet and pitch-quiet or pitch<-quiet and pitch+quiet or 0
  HEAVE=s.sunk and s.heave or floor(s.heave*UP*K*q+.5)/q/UP/K
  local hk=v.hull.k*STEP
  local angle=s.a
  -- A ship at rest that almost has the heading of its picture takes this heading.
  if s.v==0 and s.w==0 and abs(turnTo(angle,hk))<.012 then angle=hk end
  A,B=cos(angle)-sin(angle),cos(angle)+sin(angle)
  pa,pb=cos(hk)-sin(hk),cos(hk)+sin(hk)
  local rec=R.S[cell.id]
  PU,PV=(rec.u1-rec.u0)/rec.w,(rec.v1-rec.v0)/rec.h
  U0,V0=rec.u0+rec.ox*PU,rec.v0+rec.oy*PV
  v.pv=PV
  PX0,PX1,PY0,PY1=.25-rec.ox,rec.w-rec.ox-.25,.25-rec.oy,rec.h-rec.oy-.25
  -- Tint, foam and light.
  local flash=min(1,(s.flash or 0)*6)
  v.r,v.g,v.b=235+20*flash,235-24*flash,235-34*flash
  v.foam=s.sunk and min(1,s.sunk/2) or min(1,abs(s.v)/4.2)
  v.deep=s.sunk and floor(120*max(0,1-s.sunk/(S.SINK-.5))) or nil
  v.calm=1.3-min(1.3,G.weather and G.weather.wind or .3)
  -- The lean of a mast for one pixel of height.
  v.lx,v.ly=(PITCH*A-ROLL*B)*C/UP,1-(PITCH*B+ROLL*A)*C/2/UP
  return true
end
-- Place the masts. least and most are the ends of the picture. Return the ends with the sails.
local function placeMasts(s,v,least,most)
  local q=R.density
  for _,m in ipairs(v.masts) do
    local c=m.cell
    if c and c.id then
      local X,Y=put(m.u,0,m.h)
      m.X,m.Y=EX+X,EY+Y
      if ROLL==0 and PITCH==0 then m.X,m.Y=floor(m.X*q+.5)/q,floor(m.Y*q+.5)/q end
      m.sum,m.fade=m.u*B*K,135
      m.sea=s.sunk and EY+m.sum*8+1 or 1e9
      -- The yards point to the port side. The long yard of the last mast points to the stern.
      local a,b=cos(m.k*STEP)-sin(m.k*STEP),cos(m.k*STEP)+sin(m.k*STEP)
      local sn,cs=-1,0
      if not m.along then sn,cs=sin(m.turn or 0),cos(m.turn or 0) end
      local x0,y0,x1,y1=cs*b-sn*a,-(sn*b+cs*a)/2,cs*B-sn*A,-(sn*B+cs*A)/2
      local w=x0/(x0*x0+.12)
      m.sx,m.sy=1+(x1-x0)*w,(y1-y0)*w
      if abs(m.sx-1)+abs(m.sy)<.004 then m.sx,m.sy=1,0 end
      local z=R.S[c.id]
      local lean=abs(v.lx)*z.h
      m.l,m.r=m.X-m.sx*z.ox-lean,m.X+m.sx*(z.w-z.ox)+lean
      m.t=m.Y-z.oy
      least,most=min(least,m.l-EX),max(most,m.r-EX)
      add(v,m)
    end
  end
  return least,most
end
-- Place the things and the people on the deck. left and right are the ends of the picture. Return the record of the hero and the ends with the people.
local function placeCrowd(s,v,left,right)
  local q=R.density
  for _,m in ipairs(v.things) do
    local X,Y=put(m.u,m.v,m.h)
    m.X,m.Y=floor((EX+X)*q+.5)/q,floor((EY+Y)*q+.5)/q
    m.sum,m.l,m.r=(m.u*B-m.v*A)*K,m.X-m.half,m.X+m.half
    m.up=m.u<=BREAK
    m.sea=s.sunk and EY+m.sum*8+2 or 1e9
    add(v,m)
  end
  local p=s.plank
  if p and p.t>.4 then
    -- The plank slopes from the rail to the deck.
    local m=v.ramp
    local X0,Y0=put(p.u-p.du*.2,p.v-p.dv*.2,S.DECK+1)
    local X1,Y1=put(p.u+p.du*.42,p.v+p.dv*.42,RAIL+1)
    m.x0,m.y0,m.x1,m.y1=EX+X0,EY+Y0,EX+X1,EY+Y1
    local wx,wy=(p.dv*s.fx-p.du*s.fy)*.2,(p.dv*s.fy+p.du*s.fx)*.2
    m.wx,m.wy,m.long,m.up=(wx-wy)*16,(wx+wy)*8,.7,false
    m.sum=min(p.u*B-p.v*A,(p.u+p.du*.4)*B-(p.v+p.dv*.4)*A)*K-.1
    m.l,m.r=min(m.x0,m.x1)-7,max(m.x0,m.x1)+7
    add(v,m)
  end
  -- The people came through F.carry.
  local hero
  v.hoops.n=0
  for i=1,v.crowd do
    local m=v.people[i]
    local e=m.e
    local u,w=e.u,e.v
    if e.ship~=s or not u then u,w=S.localOf(s,e.x,e.y) end
    local X,Y=put(u,w,((e.z or SEA)-SEA)/K)
    m.X,m.Y=EX+X,EY+Y
    -- A wide body shows its whole picture, also beside the hull. A person in a fight moves a little inside this width.
    local a,half=e.look and e.figure,34
    local id=a and a.cell and a.cell.id or not a and e.sprite
    if id then
      local z=R.S[id]
      local wide=max(z.ox,z.w-z.ox)*(e.scale or 1)
      half=(a or e.bar or e.shadow) and max(34,wide+14) or wide+1
      left,right=min(left,X-wide),max(right,X+wide)
    end
    local sum=(u*B-w*A)*K
    -- A mark on the planks lies below the people.
    m.sum,m.l,m.r=sum+(e.depth2 and e.depth2-e.x-e.y or 0),m.X-half,m.X+half
    m.up=u<=BREAK
    m.sea=s.sunk and EY+sum*8+2 or 1e9
    if e==G.hero then hero=m end
    -- A large body sends one more entry, which has only its shadow and its ring.
    if not e.spread then add(v,m) end
    if not s.sunk and (e.spread or e.metal and not e.broad) then
      local h=((e.z or SEA)-SEA)/K
      if e.spread then placeRing(v,e,1,u,w,h,e.spread*1.08/K) end
      if e.metal or e.ring then placeRing(v,e,2,u,w,h,(e.spread and e.r+(e.metal and .14 or 0) or e.halo or .8)/K) end
    end
  end
  return hero,left,right
end
-- Fire at the holes, and light in the lanterns.
local function placeLights(s,v,power,draw)
  local burn=s.burn or 0
  if burn>.01 and not (s.sunk and s.sunk>6) then
    for i=1,min(#S.flames,ceil(burn*8)) do
      local m,w=v.fires[i],S.flames[i]
      m.u,m.v=w[1],w[2]
      local X,Y=put(m.u,m.v,S.DECK+w[3])
      -- A small fire grows out of the deck.
      m.X,m.Y,m.sum,m.size=EX+X,EY+Y+1,(m.u*B-m.v*A)*K+(w[3]>0 and .3 or 0),K*w[4]*min(1,.45+(burn*8-i+1)*.55)*(1+.07*sin(v.time*7+i*2))
      m.l,m.r,m.up=m.X-24,m.X+24,m.u<=BREAK
      m.sea=s.sunk and EY+m.sum*8 or 1e9
      if m.Y<m.sea then
        add(v,m)
        if i%3==1 then local x,y=S.world(s,m.u,m.v) draw.lamp(x,y,SEA+24+w[3],F.fireglow) end
      end
    end
  end
  if (power>.02 or v.style.torn) and not (s.sunk and s.sunk>2.5) then
    for i=1,#v.lamps do
      local m=v.lamps[i]
      local X,Y=put(m.u,m.v,m.h)
      m.X,m.Y,m.sum,m.up=EX+X,EY+Y,(m.u*B-m.v*A)*K+.6,m.u<=BREAK
      m.l,m.r,m.sea=m.X-14,m.X+14,1e9
      add(v,m)
    end
    local torn=v.style.torn
    local x,y=S.world(s,-4.6,0)
    draw.lamp(x,y,SEA+44,torn and F.ghostglow or F.sternglow)
    x,y=S.world(s,.55,0) draw.lamp(x,y,SEA+30,torn and F.ghostdeck or F.deckglow)
    -- The sails of a ghost ship are pale in the dark.
    if torn then draw.lamp(x,y,SEA+84,F.ghostsail) end
  end
end
-- Return the ends of the columns that show the hull. A column never reads beside the picture.
-- The cannons and the head of the bow reach over the rail. Between two pictures, the end of the hull can be a different corner than in the picture. Then nothing hangs over that end.
local function loose(x) return x>60 and 4 or x<-90 and 2.5 or 1.5 end
local function ends(least,most)
  local lo,hi=1e9,-1e9
  for i=1,rail.n do lo,hi=min(lo,rail.px[i]),max(hi,rail.px[i]) end
  local a,b=far.px[1]-lo<loose(rail.x[far.from]) and least-18 or least,hi-far.px[far.n]<loose(rail.x[far.to]) and most+18 or most
  a,b=max(a,far.x[1]-far.px[1]+PX0),min(b,far.x[far.n]-far.px[far.n]+PX1)
  return min(a,least),max(b,most)
end
-- Fill the lines across the picture. h0 and h1 are the ends of the hull. Return the number of lines.
local function ribs(v,least,most,h0,h1,left,right,back)
  breakCount=0
  mark(h0) mark(least) mark(most) mark(h1) mark(wet.x[1]) mark(wet.x0) mark(wet.x1) mark(wet.x[wet.n])
  for i=1,6 do mark(rail.X[step[i]]) end
  -- The water line turns sharply at both corners of the stern.
  if back then mark(water.X[1]) mark(water.X[water.n]) end
  if left<h0-1 then mark(left) end
  if right>h1+1 then mark(right) end
  local list,c=v.ribs,0
  -- The water on a deck is a straight line on the screen, because the deck is a plane. slope tells which side of the line is dry.
  local slope=A*ROLL+B*PITCH
  if abs(slope)<1e-4 then slope=1e-4 end
  v.near=slope<0
  local tilt,more=(ROLL*B-PITCH*A)/2/C,1+ROLL*ROLL+PITCH*PITCH
  local x,i,to=breaks[1],1,breaks[1]
  while c<RIBS do
    local p=list[c]
    c=c+1
    p.x=EX+x
    local h=max(0,min(26,at(far,x)-PY0))
    p.fy,p.fu,p.fv,p.ty,p.tu,p.tv=EY+ly,lu,lv,EY+ly-h,lu,lv-h*PV
    if v.deep then
      p.df=max(0,min(BULWARK,lz*UP))*K
      local up=HEAVE+tilt*x/K+1.4*sin(x*.13+v.time*2.6)
      p.d0,p.d1=EY+K*C*(S.DECK/UP*more+up)/slope,EY+K*C*(HIGH/UP*more+up)/slope
    end
    at(near,x) p.ny,p.nu,p.nv=EY+ly,lu,lv
    p.wide=low(x) or false
    p.wy,p.wu,p.wv,p.sf=EY+ly,lu,lv,ly/8
    at(dry,x) p.sb=ly/8
    at(edge,x) p.ey,p.eu,p.ev=EY+ly,lu,lv
    if not back then
      local up=lz
      at(foot,x) p.gy,p.gu,p.gv=EY+ly,lu,lv
      if v.deep then p.dw=up<=0 and 0 or lz>=0 and 1 or up/(up-lz) end
    end
    -- Go to the next gap that is wide enough.
    if x==to then
      repeat i=i+1 until i>=breakCount or breaks[i]-x>1.2
      if i>breakCount or breaks[i]<=x then break end
      to=breaks[i]
    end
    -- Go to the next column of this gap. The sea in front covers a column that reaches down over more than two rows of tiles. So a steep water line gets narrow columns.
    local y,w,m,n=p.sf*8,(to-x)/ceil((to-x)/18),wet.i,belly.i
    low(x+w)
    local fall=abs(ly-y)
    wet.i,belly.i=m,n
    if fall>12 then w=max(1.2,w*12/fall) end
    x=x+w>to-1.2 and to or x+w
  end
  return c
end
-- Push one record for the hull of each column and one for the water beside it.
local function columns(s,v,count,h0,h1,back,draw)
  local base=s.x+s.y
  local e0,e1=EX+edge.x[1],EX+edge.x[edge.n]
  local w0,w1,l0,l1=EX+wet.x0,EX+wet.x1,EX+wet.x[1],EX+wet.x[wet.n]
  h0,h1=EX+h0,EX+h1
  -- A bow that points away from the viewer hides its wave.
  local bow,show=EX+A*4*16*K,B>0 and 1 or min(1,abs(A)*1.1)
  local used=0
  for i=0,count-2 do
    local p,o=v.ribs[i],v.ribs[i+1]
    if o.x>0 and p.x<R.w then
      -- f, b and low are the depth of the middle in front, of the middle behind and of the lowest corner.
      local f,b,low=(p.sf+o.sf)/2,(p.sb+o.sb)/2,max(p.sf,o.sf)
      local mid=(p.x+o.x)/2
      used=used+1
      local r=strip(v,used,paint)
      r.i,r.depth2=i,base+max(f-1.6,b-.6,low-1.9)
      r.bare=mid<h0 or mid>h1
      r.back=back and mid>e0 and mid<e1
      r.front=not back and mid>e0 and mid<e1
      r.high=(mid<(e0+e1)/2)==(A>0)
      draw.push(r)
      if mid>w0 and mid<w1 or p.wide and o.wide and mid>l0 and mid<l1 then
        local gx,gy=(mid-EX)/16,((p.wy+o.wy)/2-EY)/8
        if S.sea(s.x+(gy+gx+.6)/2,s.y+(gy-gx+.6)/2) then
          used=used+1
          r=strip(v,used,shine)
          r.i,r.depth2=i,base+max(f-.4,low-1.15)
          r.bow,r.show,r.first,r.last=bow,show,p.x<=(p.wide and l0 or w0)+.5,o.x>=(o.wide and l1 or w1)-.5
          -- The mirror picture ends at the shore.
          r.long=S.sea(s.x+(gy+gx+2)/2,s.y+(gy-gx+2)/2) and 16 or 7
          draw.push(r)
        end
      end
    end
  end
  -- Each patch of mist comes after all columns and cannons that it touches, so nothing cuts it.
  if v.style.torn then
    local n=used
    local far=R.S[ids.halo].w*.85+4
    for j=1,n do
      local c=v.strips[j]
      if c.paint==shine and c.i%3==0 then
        local x,depth=(v.ribs[c.i].x+v.ribs[c.i+1].x)/2,c.depth2
        for k=1,n do
          local o=v.strips[k]
          if v.ribs[o.i].x<x+far and v.ribs[o.i+1].x>x-far then depth=max(depth,o.depth2) end
        end
        for k=1,8 do
          local o=v.guns[k]
          if o and o.seen==v.time and o.l<x+far and o.r>x-far then depth=max(depth,o.depth2) end
        end
        used=used+1
        local r=strip(v,used,mist)
        r.i,r.depth2=c.i,depth
        draw.push(r)
      end
    end
  end
  F.stats.strips=F.stats.strips+used
end
-- The flag on the highest mast, and the plank. A plank starts on the rail. Two ships side by side share one plank, and the first ship draws it.
local function extras(s,v,scene,draw)
  local base=s.x+s.y
  local f,m=v.flag,v.main
  local q=R.density
  -- The hero took the flag of a ship with the field struck.
  if m and m.X and not s.struck and not (s.sunk and s.sunk>5) then
    local X,Y=put(m.u,0,m.h+Looks.masts[m.mast].h*UP-1)
    f.X,f.Y=EX+X,EY+Y
    if ROLL==0 and PITCH==0 then f.X,f.Y=floor(f.X*q+.5)/q,floor(f.Y*q+.5)/q end
    f.depth2=base+m.sum+2.5
    draw.push(f)
  end
  local p=s.plank
  if not p or p.to and p.to.id<s.id then return end
  local e=v.plank
  local X,Y=put(p.u+p.du*.42,p.v+p.dv*.42,RAIL+1)
  local x,y,z=p.x,p.y,nil
  local o=p.to and p.to.plank
  if o then x,y=S.world(p.to,o.u+o.du*.42,o.v+o.dv*.42) z=SEA+(RAIL+1+(p.to.heave or 0)*UP)*(p.to.k or 1) else z=World.z(x,y)+1 end
  local x1,y1=(x-y)*16+R.w/2-scene.camx,(x+y)*8+R.h/2-scene.camy-z
  e.x0,e.y0=EX+X,EY+Y
  e.x1,e.y1=e.x0+(x1-e.x0)*p.t,e.y0+(y1-e.y0)*p.t
  local wx,wy=(p.dv*s.fx-p.du*s.fy)*.2,(p.dv*s.fy+p.du*s.fx)*.2
  e.wx,e.wy=(wx-wy)*16,(wx+wy)*8
  e.long=max(.5,p.long-.42)*p.t
  local near=(p.u*B-p.v*A)*K
  local out=p.x+p.y
  e.depth2=(base+near+out)/2+(out>base+near and .6 or -.2)
  draw.push(e)
end
-- Test if the cloth of a mast covers a place. x and y are relative to its foot on the screen.
local function covers(m,x,y)
  local q=Looks.masts[m.mast]
  x,y=x/K,y/K
  if m.along then return x*A<4 and abs(x)<24 and y<-14 and y>-60 end
  local sn,cs=sin(m.turn or 0),cos(m.turn or 0)
  for _,l in ipairs(q.sails) do
    -- The middle of the cloth lies in front of the yard.
    local d=l.deep*m.pose.fill*.8+3
    local ex,ey=(cs*B-sn*A)*C,-(sn*B+cs*A)*C/2
    local bx,by=d*(cs*A+sn*B)*C,d*(cs*B-sn*A)*C/2
    local w=abs(ex)>.16 and (x-bx)/ex or abs(x-bx)<8 and 0 or 1e3
    local z=-(y-by-w*ey)/UP
    if abs(w)<l.w0+9 and z>l.z1-(l.z1-l.z0)*m.pose.set-20 and z<l.z1+14 then return true end
  end
  return false
end
local function muzzle(e)
  local v=e.view
  corners(e.l,e.t,e.u0,e.v0,e.r,e.t,e.u1,e.v0,e.r,e.b,e.u1,e.v1,e.l,e.b,e.u0,e.v1,v.r,v.g,v.b,255)
end
-- A side that shows its edge has its cannons in front of the sea, and a column ends below the planks. So each of these cannons gets a quad of its own.
local function guns(s,v,draw)
  for i=1,4 do for side=-1,1,2 do
    local u=S.ports[i]
    local w,o=S.beam(u)*side+.15*side,S.beam(u)*side+.57*side
    local X,Y=put(u,o,13.5)
    wet.i,belly.i=1,1
    low(X)
    if Y+2>ly then
      local k=i*2+(side>0 and 0 or -1)
      local e=v.guns[k]
      if not e then e={paint=muzzle,view=v,x=0,y=0} v.guns[k]=e end
      -- The quad reaches from the port to the mouth and from the lid to the lower edge. The same corners give its place in the picture.
      local x,y=put(u,w,13.5)
      local px,py=(u*pa+o*pb)*T*C*K,((u*pb-o*pa)*T*C/2-13.5)*K
      local qx,qy=(u*pa+w*pb)*T*C*K,((u*pb-w*pa)*T*C/2-13.5)*K
      local left=X<x
      local l,r,t,b=left and px-1.5 or qx-.5,left and qx+.5 or px+1.5,min(py,qy)-8,max(py,qy)+3.2
      e.l,e.r,e.t,e.b=left and X-1.5 or x-.5,left and x+.5 or X+1.5,min(Y,y)-8,max(Y,y)+3.2
      if l<PX0 then e.l=e.l+PX0-l l=PX0 end
      if r>PX1 then e.r=e.r+PX1-r r=PX1 end
      if t<PY0 then e.t=e.t+PY0-t t=PY0 end
      if b>PY1 then e.b=e.b+PY1-b b=PY1 end
      e.l,e.r,e.t,e.b=EX+e.l,EX+e.r,EY+e.t,EY+e.b
      e.u0,e.u1,e.v0,e.v1=U0+l*PU,U0+r*PU,V0+t*PV,V0+b*PV
      e.depth2,e.seen=s.x+s.y+max((u*B-o*A)*K,ly/8+.6),v.time
      draw.push(e)
    end
  end end
  wet.i,belly.i=1,1
end
local function prepareShip(s,scene,draw,dt)
  local v=view(s)
  K=s.k or 1
  v.time,v.k0=scene.time,K
  v.live=frame(s,v,scene,dt)
  if not v.live then v.crowd=0 return end
  F.stats.ships=F.stats.ships+1
  move(rail) moveWater()
  belly.n=0
  if not v.deep then move(girth) chain(belly,girth,-1,8) end
  local back=B<-.02
  chain(far,rail,1,back and 0 or 8) chain(near,rail,-1,8) chain(dry,water,1) chain(wet,water,-1,8)
  if back then move(castle) chain(edge,castle,1) else move(wallTop) move(wallFoot) chain(edge,wallTop,1) chain(foot,wallFoot,1) end
  widen()
  if not v.deep then guns(s,v,draw) end
  v.count=0
  local least,most=min(far.x[1],wet.x[1]),max(far.x[far.n],wet.x[wet.n])
  local h0,h1=ends(least,most)
  local left,right=placeMasts(s,v,h0,h1)
  local hero
  hero,left,right=placeCrowd(s,v,left,right)
  placeLights(s,v,scene.lampPower,draw)
  if not s.sunk then
    local n=placeMarks(s,v,G.zones,0)
    if G.traces then n=placeMarks(s,v,G.traces,n) end
    for i=n+1,#v.spots do v.spots[i].q=nil end
  end
  -- The far ones come first. Only a few things change their order between two frames.
  local items,n=v.items,v.count
  for i=2,n do local m=items[i] local j=i-1 while j>0 and items[j].sum>m.sum do items[j+1]=items[j] j=j-1 end items[j+1]=m end
  for i=n+1,#items do items[i]=nil end
  -- A sail in front of the hero lets the hero show through.
  for _,m in ipairs(v.masts) do
    local want=hero and m.X and hero.sum<m.sum and m.pose.set>.2 and covers(m,hero.X-m.X,hero.Y-14-m.Y) and (G.hero.steers and .5 or 1) or 0
    local i=m.mast
    v.fades[i]=v.fades[i]+max(-3*dt,min(3*dt,want-v.fades[i]))
  end
  if hero then
    proxy.item,proxy.x,proxy.y,proxy.z,proxy.depth2=hero,G.hero.x,G.hero.y,G.hero.z,s.x+s.y+hero.sum
    scene.hero=proxy
    draw.push(proxy)
  end
  columns(s,v,ribs(v,least,most,h0,h1,left,right,back),h0,h1,back,draw)
  extras(s,v,scene,draw)
  v.crowd=0
end
proxy={x=0,y=0,paint=function(e)
  local q=e.item
  local h=q and q.e
  if not h or not e.ghost then return end
  local shadow,ghost=h.shadow,h.ghost
  h.shadow,h.ghost=nil,e.ghost
  drawPerson(q)
  h.shadow,h.ghost=shadow,ghost
end}
F.fireglow={255,150,70,70}
F.sternglow={255,200,110,74}
F.deckglow={255,206,140,84}
F.ghostglow={110,255,180,96}
F.ghostdeck={84,214,150,96}
F.ghostsail={96,226,170,128}

-- Marks on the water ----------------------------------------------------------------------
-- One record for each piece, so that a ship and a pier cover it. The pool grows to the largest number that one frame needs.
local pool,poolCount={},0
local function piece(kind,sum)
  poolCount=poolCount+1
  local e=pool[poolCount]
  if not e then e={x=0,y=0} pool[poolCount]=e end
  e.paint,e.depth2=kind,sum
  return e
end
local function drawFlat(e,ox,oy) flat(e.a+ox,e.b+oy,e.c+ox,e.d+oy,e.e+ox,e.f+oy,e.g+ox,e.h+oy,e.r,e.k,e.j,e.t,e.o) end
-- A band of foam between two cross sections. a and b are the first point of its middle line and c and d the last one. The other letters hold half of its width there.
-- The foam is thick in the middle and breaks up toward both edges. k makes one half narrow, so a crest has a clear front.
local function drawBand(e,ox,oy)
  local x0,y0,x1,y1,p0,q0,p1,q1=e.a+ox,e.b+oy,e.c+ox,e.d+oy,e.e,e.f,e.g,e.h
  local t0,t1,n,k,seed=e.t,e.o,e.cuts,e.k,e.seed
  if e.tint then
    flat(x0,y0,x1,y1,x1+p1*1.25,y1+q1*1.25,x0+p0*1.25,y0+q0*1.25,140,206,214,floor(70*t0),0,floor(70*t1),0)
    flat(x0,y0,x1,y1,x1-p1*1.25,y1-q1*1.25,x0-p0*1.25,y0-q0*1.25,140,206,214,floor(70*t0),0,floor(70*t1),0)
  end
  local x,y,p,q,a=x0,y0,p0,q0,t0
  for i=1,n do
    local u=i/n
    local X,Y,P,Q,A=x0+(x1-x0)*u,y0+(y1-y0)*u,p0+(p1-p0)*u,q0+(q1-q0)*u,t0+(t1-t0)*u
    froth(x,y,X,Y,X+P*k,Y+Q*k,x+p*k,y+q*k,seed+i*5,a,A,0,0)
    froth(x,y,X,Y,X-P,Y-Q,x-p,y-q,seed+i*5+7,a,A,0,0)
    x,y,p,q,a=X,Y,P,Q,A
  end
end
-- Push a band of foam. The places are in the world, and w and z are the half widths along the vectors at both ends.
local function band(draw,scene,x0,y0,vx0,vy0,w,x1,y1,vx1,vy1,z,t0,t1,seed,k,over)
  if t0<.04 and t1<.04 then return end
  local ax,ay,bx,by=(x0-y0)*16,(x0+y0)*8-SEA,(x1-y1)*16,(x1+y1)*8-SEA
  local cx,cy=scene.camx,scene.camy
  local mw,mh=R.w/2+40,R.h/2+30
  if max(ax,bx)<cx-mw or min(ax,bx)>cx+mw or max(ay,by)<cy-mh or min(ay,by)>cy+mh then return end
  local e=piece(drawBand,max(x0+y0,x1+y1)+over)
  e.a,e.b,e.c,e.d=ax,ay,bx,by
  e.e,e.f,e.g,e.h=(vx0-vy0)*16*w,(vx0+vy0)*8*w,(vx1-vy1)*16*z,(vx1+vy1)*8*z
  e.t,e.o,e.seed,e.k,e.tint,e.cuts=t0,t1,seed,k,nil,abs(ax-bx)+abs(ay-by)>24 and 2 or 1
  draw.push(e)
  return e
end
-- Set the four corners of a piece from places in the world.
local function lay(e,x0,y0,x1,y1,x2,y2,x3,y3)
  e.a,e.b,e.c,e.d=(x0-y0)*16,(x0+y0)*8-SEA,(x1-y1)*16,(x1+y1)*8-SEA
  e.e,e.f,e.g,e.h=(x2-y2)*16,(x2+y2)*8-SEA,(x3-y3)*16,(x3+y3)*8-SEA
end
local function colour(e,r,g,b,a,a2) e.r,e.k,e.j,e.t,e.o=r,g,b,a,a2 end
-- The cone of the cannons that the painter draws now: the ship, the side and the two ends of the row of ports.
local dusk=false
local aimed={}
local cone
do
  -- The place on the water at the distance d from the middle of the ship. The cone gets wider with the distance.
  local function reach(u,d)
    local k,z=(u-(aimed.u0+aimed.u1)/2)/((aimed.u1-aimed.u0)/2),aimed.ship.k or 1
    local w=S.beam(max(-4,min(4,u)))*z+.45
    return S.world(aimed.ship,u+k*(d-w)*S.SPREAD*.9*aimed.wide/z,aimed.side*d/z)
  end
  local function dash(draw,x0,y0,x1,y1,r,g,b,a)
    if not S.sea((x0+x1)/2,(y0+y1)/2) then return end
    local dx,dy=x1-x0,y1-y0
    local l=max(.01,sqrt(dx*dx+dy*dy))
    dx,dy=dx/l*.05,dy/l*.05
    local e=piece(drawFlat,floor(max(x0+y0,x1+y1))-2)
    lay(e,x0-dy,y0+dx,x1-dy,y1+dx,x1+dy,y1-dx,x0+dy,y0-dx)
    colour(e,r,g,b,a,a)
    draw.push(e)
  end
  -- The four corners of an area on the water, as x-y and x+y.
  local qx,qy=ffi.new('double[4]'),ffi.new('double[4]')
  local function corner(i,u,d) local x,y=reach(u,d) qx[i],qy[i]=x-y,x+y end
  -- Return the left and the right end of the area at the height y.
  local function ends(y)
    local l,r=1e9,-1e9
    for i=0,3 do
      local j=(i+1)%4
      local a,b=qy[i],qy[j]
      if y>min(a,b)-1e-6 and y<max(a,b)+1e-6 then
        local x=qx[i]+(qx[j]-qx[i])*(abs(b-a)<1e-6 and 0 or max(0,min(1,(y-a)/(b-a))))
        l,r=min(l,x),max(r,x)
      end
    end
    return l,r
  end
  -- The colour fades with the distance from the ship. x is x-y and y is x+y.
  local function fade(x,y)
    local _,v=S.localOf(aimed.ship,(x+y)/2,(y-x)/2)
    return 1-.4*max(0,min(1,(abs(v)*(aimed.ship.k or 1)-aimed.start)/(S.RANGE-aimed.start)))
  end
  -- Colour the area. Each piece lies on one row of tiles and comes right after it, so a hull hides the part of the area below it. Land cuts the pieces.
  local function area(draw,r,g,b,a)
    local y0,low=1e9,-1e9
    for i=0,3 do y0,low=min(y0,qy[i]),max(low,qy[i]) end
    y0,low=max(y0,aimed.top),min(low,aimed.low)
    local l0,r0=ends(y0)
    while y0<low-.05 do
      local row=floor(y0+.01)
      local y1=min(row+1,low)
      -- A corner of the area starts a new piece.
      for i=0,3 do if qy[i]>y0+.2 and qy[i]<y1-.2 then y1=qy[i] end end
      local l1,r1=ends(y1)
      local l,w,y=(l0+l1)/2,(r0+r1-l0-l1)/2,(y0+y1)/2
      local n=max(1,ceil(w))
      local from
      for i=0,n do
        local x=l+w*(i+.5)/n
        local wet=i<n and S.sea((x+y)/2,(y-x)/2)
        if wet then from=from or i
        elseif from then
          local t,u=from/n,i/n
          local e=piece(drawFlat,row-2)
          e.a,e.b,e.c,e.d=(l0+(r0-l0)*t)*16,y0*8-SEA,(l1+(r1-l1)*t)*16,y1*8-SEA
          e.e,e.f,e.g,e.h=(l1+(r1-l1)*u)*16,y1*8-SEA,(l0+(r0-l0)*u)*16,y0*8-SEA
          colour(e,r,g,b,floor(a*fade(l+w*t,y)),floor(a*fade(l+w*u,y)))
          draw.push(e)
          from=nil
        end
      end
      y0,l0,r0=y1,l1,r1
    end
  end
  -- The reach of the cannons of one side. loaded goes from 0 to 1 while a crew aims.
  function cone(s,side,r,g,b,a,loaded,draw,glow,shot)
    local far=S.rangeOf(s,shot)
    aimed.wide=(S.shots[shot or s.shot] or S.shots.iron).wide or 1
    local first,last=S.gunsOf(s)
    local u0,u1=S.ports[first]-.35,S.ports[last]+.35
    local start=2.45*(s.k or 1)
    aimed.ship,aimed.side,aimed.u0,aimed.u1,aimed.start=s,side,u0,u1,start
    -- At night, a light on the water keeps the cone clear.
    if dusk then
      local x,y=reach((u0+u1)/2,4.2) draw.lamp(x,y,SEA-10,glow)
      x,y=reach((u0+u1)/2,7.4) draw.lamp(x,y,SEA-10,glow)
    end
    -- The strong colour grows from the ship to the range of the balls.
    local split=start+(far-start)*max(0,min(1,loaded))
    for k=0,1 do
      local d0,d1=k==0 and start or split,k==0 and split or far
      if d1-d0>.05 then
        corner(0,u0,d0) corner(1,u1,d0) corner(2,u1,d1) corner(3,u0,d1)
        area(draw,r,g,b,a*(k==0 and .34 or .16))
      end
    end
    -- Dashes along both edges, and an arc at the range of the balls.
    local move=(G.time*.9)%.62
    local d=start+move-.62
    while d<far do
      local p,q=max(start,d),min(far,d+.36)
      if q>p then
        local x0,y0=reach(u0,p) local x1,y1=reach(u0,q) dash(draw,x0,y0,x1,y1,r,g,b,a)
        x0,y0=reach(u1,p) x1,y1=reach(u1,q) dash(draw,x0,y0,x1,y1,r,g,b,a)
      end
      d=d+.62
    end
    local n=9
    for i=0,n-1 do
      local p,q=u0+(u1-u0)*(i+.14)/n,u0+(u1-u0)*(i+.86)/n
      local x0,y0=reach(p,far) local x1,y1=reach(q,far) dash(draw,x0,y0,x1,y1,r,g,b,a)
    end
  end
end
F.cone=cone
-- The way that a ship leaves on the water. The middle is churned, and two crests start at the bow, run along the sides and go apart behind the ship.
local TRAIL=16
local crestU,crestV={4.02,3.4,2.2,.6,-1.4,-3.2,-4.5},{}       -- The stem meets the water at 4.
local crestW,crestT={.12,.5,.56,.52,.48,.46,.46},{.7,1,.95,.85,.76,.7,.64}   -- The half width and the thickness of the foam there.
for i,u in ipairs(crestU) do crestV[i]=i==1 and .12 or S.beam(u)+.1+(4.4-u)*.2 end
local function wake(s,v,scene,draw,dt)
  local l=v.trail
  local time=G.time
  l.t=l.t-dt
  local speed=abs(s.v)
  local way=s.v>=0 and 1 or -1
  if speed>.5 and not s.sunk and l.t<=0 then
    l.t=.3
    l.next=l.next%TRAIL+1
    local i=l.next
    l.x[i],l.y[i]=S.world(s,-4.3*way,0)
    l.fx[i],l.fy[i],l.at[i],l.k[i]=s.fx*way,s.fy*way,time,min(1,speed/4.6)
    l.n=min(TRAIL,l.n+1)
  end
  local sea=S.sea
  local now=min(1,speed/4.6)
  -- The crests beside the hull. The far one lies behind the ship.
  if s.v>1 and not s.sunk then
    for side=-1,1,2 do
      local sum=side*A
      local over=sum<-.05 and -.3 or -1.9
      local nx,ny=side*s.fy,-side*s.fx
      local x0,y0=S.world(s,crestU[1],side*crestV[1])
      for i=2,#crestU do
        local x1,y1=S.world(s,crestU[i],side*crestV[i])
        if sea(x1,y1) and sea(x0,y0) then
          band(draw,scene,x0,y0,nx,ny,crestW[i-1],x1,y1,nx,ny,crestW[i],crestT[i-1]*now,crestT[i]*now,i*3+side+floor(time*5),.5,over)
        end
        x0,y0=x1,y1
      end
    end
  end
  if l.n==0 then return end
  local px,py=S.world(s,-4.3*way,0)
  local pfx,pfy,pa,pk=s.fx*way,s.fy*way,0,now
  local start=(s.v>1 and crestV[#crestV] or 1.4)*(s.k or 1)
  for j=0,l.n-1 do
    local i=(l.next-1-j)%TRAIL+1
    local x,y,fx,fy,age,k=l.x[i],l.y[i],l.fx[i],l.fy[i],time-l.at[i],l.k[i]
    if age>4.6 then if j==0 then l.n=0 end break end
    if (x-px)^2+(y-py)^2<9 then
      -- The noise of a piece stays with its place, so the foam does not run along with the ship.
      local seed=floor(l.at[i]*9.1)
      -- Each place has a width of its own.
      local a,b=max(0,1-pa/3.6)*pk,max(0,1-age/3.6)*k
      if sea(px,py) and sea(x,y) then
        local e=band(draw,scene,px,py,-pfy,pfx,1.05+.2*pa,x,y,-fy,fx,1.05+.2*age+.16*sin(l.at[i]*23),a*.86,b*.86,seed,1,-1.4)
        if e then e.tint=true end
      end
      a,b=max(0,1-pa/4.6)*pk*.64,max(0,1-age/4.6)*k*.64
      local w,z=start+.72*pa,start+.72*age
      for side=-1,1,2 do
        local x0,y0,x1,y1=px-pfy*w*side,py+pfx*w*side,x-fy*z*side,y+fx*z*side
        if sea(x0,y0) and sea(x1,y1) then band(draw,scene,x0,y0,-pfy*side,pfx*side,.46+.07*pa,x1,y1,-fy*side,fx*side,.46+.07*age,a,b,seed+side*3,.5,-1.4) end
      end
    end
    px,py,pfx,pfy,pa,pk=x,y,fx,fy,age,k
  end
end

-- Shots, smoke and splashes ---------------------------------------------------------------------
local function drawBall(e,ox,oy)
  local b=e.q
  local x,y=(b.x-b.y)*16+ox,(b.x+b.y)*8-SEA+oy
  rect(x-1.5,y-.5,3,1.5,10,16,34,120)
  y=y-b.z
  rect(x-1.5,y-2,3,4,30,26,34,255) rect(x-2,y-1.5,4,3,30,26,34,255) rect(x-1,y-1.5,1,1,150,146,160,255)
end
-- Smoke and splashes have six pictures each, and the goods in the sea have two. A picture gets a cell only while something uses it.
local rows={puff={},splash={},goods={},loads={'salvage','chest'}}
local count=0
local function picture(name,i)
  local q=rows[name][i]
  if not q then
    local goods=name=='goods'
    q={look=look('own',goods and rows.loads[i] or name..i,0),key=1,angle=goods and .5 or 0,pose={}}
    rows[name][i]=q
  end
  if q.at~=count then q.at=count Stage.show(q,true) end
  return q
end
-- Goods that float: the waves lift them, and the water hides their lower part.
local function drawGoods(e,ox,oy)
  local b=e.q
  local x,y=(b.x-b.y)*16+ox,(b.x+b.y)*8-SEA+oy
  local t=(G.time or 0)*1.7+b.x*3
  local up=1.1*sin(t)
  local s=R.S[b.sprite]
  local h=min(s.h,s.oy-2.4+up)
  -- A dark mirror picture, the part above the water, and a ring of foam.
  corners(x-s.ox,y+3,s.u0,s.v0+(s.v1-s.v0)*h/s.h,x-s.ox+s.w,y+3,s.u1,s.v0+(s.v1-s.v0)*h/s.h,x-s.ox+s.w,y+11,s.u1,s.v0+(s.v1-s.v0)*(h-8)/s.h,x-s.ox,y+11,s.u0,s.v0+(s.v1-s.v0)*(h-8)/s.h,60,88,112,150,0)
  corners(x-s.ox,y+3-h,s.u0,s.v0,x-s.ox+s.w,y+3-h,s.u1,s.v0,x-s.ox+s.w,y+3,s.u1,s.v0+(s.v1-s.v0)*h/s.h,x-s.ox,y+3,s.u0,s.v0+(s.v1-s.v0)*h/s.h,226,230,235,255)
  local w=s.w*.55
  froth(x-w,y+1.6,x+w,y+1.6,x+w,y+5.4,x-w,y+5.4,b.x*5+floor(t*1.2),.55,.55,.08,.08)
end
local function drawPuff(e,ox,oy)
  local q,c=e.q,e.pic.cell
  local x,y=(q.x-q.y)*16+ox,(q.x+q.y)*8-SEA-q.z+oy
  local u=q.t/1.9
  if q.flash and q.t<.12 then
    sprite(ids.halo,x,y,255,180,80,255,false,1.5) sprite(ids.halo,x,y,255,250,214,255,false,.7)
  end
  if c and c.id then
    local k=u<.4 and 1 or (1-u)/.6
    if q.dark then sprite(c.id,x,y,104-30*u,98-28*u,108-30*u,floor(170*k),q.k>.9) else sprite(c.id,x,y,255,255,255,floor(240*k*k),q.dy>0) end
  end
end
local function drawSplash(e,ox,oy)
  local q,c=e.q,e.pic and e.pic.cell
  local x,y=(q.x-q.y)*16+ox,(q.x+q.y)*8-SEA+oy
  -- A ring of foam runs outward under the column of water.
  local t=q.t/1.2
  local r0,r1=3+17*t,8+20*t
  local thick=.8*(1-t)
  for i=0,7 do
    local a,b=i*pi/4,(i+1)*pi/4
    local c0,s0,c1,s1=cos(a),sin(a)*.5,cos(b),sin(b)*.5
    froth(x+c0*r1,y+s0*r1,x+c1*r1,y+s1*r1,x+c1*r0,y+s1*r0,x+c0*r0,y+s0*r0,i+q.x*7,thick,thick,0,0)
  end
  if c and c.id then sprite(c.id,x,y,255,255,255,q.t<.75 and 250 or floor(250*(.9-q.t)/.15),q.k>.5) end
end
local function effects(draw)
  count=count+1
  for i=1,#S.balls do local b=S.balls[i] local e=piece(drawBall,b.x+b.y+.4) e.q=b draw.push(e) end
  for i=1,#S.smoke do
    local q=S.smoke[i]
    if q.t>0 and q.t<1.9 then
      -- The hull hides the smoke of the far side. The smoke of the near side drifts in front of everything there.
      local s=q.ship
      local e=piece(drawPuff,q.x+q.y+(s and q.side*(s.fx-s.fy)>.15 and -1.4 or 5))
      e.q,e.pic=q,picture('puff',min(6,1+floor((q.t/1.9)^.75*6)))
      draw.push(e)
      if q.flash and q.t<.14 then draw.lamp(q.x,q.y,SEA+14,F.fireglow) end
    end
  end
  for i=1,#S.splash do
    local q=S.splash[i]
    if q.t<1.2 then local e=piece(drawSplash,q.x+q.y-.4) e.q,e.pic=q,q.t<.9 and picture('splash',1+floor(q.t/.15)) or nil draw.push(e) end
  end
end

-- The scene -------------------------------------------------------------------------
local goods,goodsCount={},0
-- A new picture on a full page takes the cells that nobody asked for in this frame. So the ships in view ask for theirs first.
local fresh=true
local function keep(q) local c=q.cell if c and c.id and c.key and c.key==q.key and c.look==q.look then Stage.show(q) end end
local function touch()
  for i=1,#S.list do
    local v=S.list[i].view
    if v and v.live then
      keep(v.hull) keep(v.flag)
      for k=1,#v.masts do keep(v.masts[k]) end
      for k=1,#v.things do keep(v.things[k]) end
    end
  end
end
-- Take a figure, a shot or a mark that lies over a deck into the picture of its ship.
function F.carry(e)
  if fresh then fresh=false touch() end
  if e.paint then return false end
  if rows.loads[e.goods] then
    -- The goods of a wreck are a figure like the things on a deck.
    local c=picture('goods',e.goods).cell
    if c and c.id then e.sprite=c.id end
  end
  if e.afloat and e.sprite then goodsCount=goodsCount+1 goods[goodsCount]=e return true end
  if #S.list==0 then return false end
  local s=e.ship
  -- A person on a plank stands in front of it.
  local c=e.cross
  if e.lifted then e.lifted,e.depth2=nil,nil end
  if c and not c.deck and not s then
    local o=c.from or c.ship
    if o.plank and o.plank.to and o.plank.to.id<o.id then o=o.plank.to end
    local q=o.view and o.view.plank
    if q and q.depth2 and c.t>c.t1 and c.t<c.t1+c.time then e.lifted,e.depth2=true,max(e.x+e.y,q.depth2+.1) return false end
  end
  if not s then
    if not e.x or e.sprite and e.sprite==ids.boat then return false end
    s=S.at(e.x,e.y)
  end
  if not s or not s.ship or s.gone or s.away then return false end
  -- Nobody sees the people on a ship that is still far away.
  if not s.view and G.hero.ship~=s then return true end
  local v=view(s)
  local n=v.crowd+1
  v.crowd=n
  local m=v.people[n]
  if not m then m={} v.people[n]=m end
  m.e=e
  return true
end
-- Three ships in a fight have more than 200 pieces. The scene sorts its list with short steps, which is quick only for a list in good order.
-- So the pieces go there in the order of their depth. Pieces with the same depth keep their order.
local own,batch,spare={},{},{}
function own.push(e) own.n=own.n+1 batch[own.n]=e end
local function hand(push)
  local n,a,b,run=own.n,batch,spare,8
  for lo=1,n,run do
    for i=lo+1,min(n,lo+run-1) do
      local e=a[i]
      local d,j=e.depth2,i-1
      while j>=lo and a[j].depth2>d do a[j+1]=a[j] j=j-1 end
      a[j+1]=e
    end
  end
  while run<n do
    for lo=1,n,run*2 do
      local i,j,m,last=lo,lo+run,min(n,lo+run-1),min(n,lo+run*2-1)
      for k=lo,last do
        if j>last or i<=m and a[i].depth2<=a[j].depth2 then b[k]=a[i] i=i+1 else b[k]=a[j] j=j+1 end
      end
    end
    a,b,run=b,a,run*2
  end
  for i=1,n do push(a[i]) end
end
local tint={red={255,72,58},pale={214,236,255},gold={255,214,110},redglow={255,70,48,150},paleglow={70,84,98,110},goldglow={214,170,84,130}}
local last=0
function F.scene(scene,draw)
  local push=draw.push
  own.n,own.lamp,draw=0,draw.lamp,own
  local dt=max(0,min(.1,scene.time-last))
  last=scene.time
  drew=0
  poolCount=0
  F.stats.ships,F.stats.strips=0,0
  dusk=scene.lampPower>.05
  aimed.top,aimed.low=(scene.camy-R.h/2+SEA)/8,(scene.camy+R.h/2+SEA)/8
  local busy=false
  for i=1,#S.list do
    local s=S.list[i]
    local x,y=abs((s.x-s.y)*16-scene.camx)-R.w/2,abs((s.x+s.y)*8-scene.camy)-R.h/2
    -- One frame records at most one part of the ships that come closer.
    if s.away then
    elseif not (x<170 and y<210) and prepare(s,busy) then busy=true
    else
      prepareShip(s,scene,draw,dt)
      if x<330 and y<220 then
        wake(s,s.view,scene,draw,dt)
        local q=s.volley
        if q and not s.sunk then cone(s,q.side,tint.red[1],tint.red[2],tint.red[3],150+floor(70*sin(G.time*14)),1-q.t/q.time,draw,tint.redglow,q.shot) end
        -- The hero sees the reach of the own cannons while an enemy is near.
        if s.aims then for side=-1,1,2 do local on=s.aims==side local c=on and tint.gold or tint.pale if on or s.showBoth then cone(s,side,c[1],c[2],c[3],on and 200 or 70,s.load[side]<=0 and (on and 1 or 0) or 0,draw,on and tint.goldglow or tint.paleglow) end end end
      end
    end
  end
  for i=1,goodsCount do local b=goods[i] local e=piece(drawGoods,b.x+b.y) e.q=b goods[i]=nil draw.push(e) end
  goodsCount=0
  effects(draw)
  hand(push)
  fresh=true
end
-- Goods can float when no ship is left.
function F.waits() return goodsCount>0 end
function F.bind(game)
  G=game
  if rail then return end
  for k=0,7 do blaze[k]=ids['blaze_'..k] end
  -- The body plans set the shape of the side.
  Models.look('hull',Looks.options('own','hull'))
  survey()
  for i=0,15 do
    local s=R.S[ids['snow_'..i]]
    local u,v=s.u1-s.u0,s.v1-s.v0
    noise[i*2+1],noise[i*2+2],fw,fh=s.u0+u*.27,s.v0+v*.27,u*.46,v*.46
  end
  local s=R.S[ids.white]
  wu,wv=(s.u0+s.u1)/2,(s.v0+s.v1)/2
end
return F
