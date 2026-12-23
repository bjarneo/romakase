-- The look of clothes, hats and hair, and the way that cloth moves.
-- A form is the shape of one piece. A look names a form for each part: armor for the body, shins for the legs, over, hands,
-- feet, mantle for a cloak and helm for the head. The colour of a part has the name of the part with a c, and its second colour an f.
-- The older options robe, apron, cloak and hair name a colour. They use the same cloth.
-- One unit is one pixel, so parts below half a unit get lost.
local ffi=require 'ffi'
local Rig=require 'rig'
local C={}
local sin,cos,pi,min,max,floor,sqrt,abs=math.sin,math.cos,math.pi,math.min,math.max,math.floor,math.sqrt,math.abs
local TAU=2*pi
local limb,ball,egg,tri,quad,dot,bond,cloth=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond,Rig.cloth
local spot,joint,aim,N,Z,W=Rig.spot,Rig.joint,Rig.aim,Rig.N,Rig.Z,Rig.weave
-- The nodes of the plan human in models.lua. A pair holds the left side first.
local ROOT,HIP,GUT,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND=0,1,2,3,4,6,8,10,12,14,16
-- Cloth, tails and long hair take the nodes from 30 to 109 and from 128 to 139, in the order in which a look needs them.
local FIRST,GAP,NEXT,LAST=30,110,128,139
local ink,linen,gold,hide,wood=0x1a1026,0xe8dfc8,0xf0b93a,0x4a2c20,0x8a5a34

-- Colours ----------------------------------------------------------------------------
-- A colour keeps its finish, which is the number above its 24 bits.
local function mix(a,b,u)
  local c=floor(a/16777216)*16777216
  for _,k in ipairs{65536,256,1} do local p,q=floor(a/k)%256,floor(b/k)%256 c=c+floor(p+(q-p)*u+.5)*k end
  return c
end
local function shade(c,k) return mix(c,ink,k) end
local function light(c,k) return mix(c,0xfff6e0,k) end
-- Give a colour the strands of hair, fur and straw. A rare dye keeps its own finish.
local function strand(c) return c>=16777216 and c or c+Rig.finish.strand*16777216 end
local function bright(c) return (floor(c/65536)%256*.3+floor(c/256)%256*.59+c%256*.11)/255 end
C.mix,C.strand,C.bright=mix,strand,bright
-- Return the second colour of a piece, or another one when it is too close to the cloth.
function C.trim(c,f)
  local a,b=c%16777216,f%16777216
  local far=0
  for _,k in ipairs{65536,256,1} do far=far+abs(floor(a/k)%256-floor(b/k)%256) end
  if far>=150 then return f end
  return bright(a)>.5 and 0x5a3a2a or 0xf0d8a0
end

-- The pen ----------------------------------------------------------------------------
-- These locals hold the figure and the colours of the piece in work: the cloth, its second colour, a light and a dark form of it.
local s,c,f,e,d
-- The scale of a place and of a radius on the node in work.
local sx,sy,sz,sr=1,1,1,1
local function on(n,x,y,z,r) s.node=n sx,sy,sz,sr=x or 1,y or 1,z or 1,r or 1 end
local function orb(x,y,z,a,b,h,col,glow) egg(s,x*sx,y*sy,z*sz,a*sx,b*sy,h*sz,col or c,glow) end
local function bar(x,y,z,i,j,k,a,b,col,glow) limb(s,x*sx,y*sy,z*sz,i*sx,j*sy,k*sz,a*sr,(b or a)*sr,col or c,glow) end
local function stud(x,y,z,col,w,h,bias) dot(s,x*sx,y*sy,z*sz,col or f,bias or 1.5,w or 1,h or 1) end
-- A panel with four corners on the node in work, or on the nodes that the corners name.
local function pane(l,col,weave,trim,bias)
  local function at(i) return {l[i]*sx,l[i+1]*sy,l[i+2]*sz,l[12+(i+2)/3]} end
  cloth(s,at(1),at(4),at(7),at(10),col or c,weave,trim or f,bias)
end
local function flat(l,col,bias,glow)
  local function at(i) return {l[i]*sx,l[i+1]*sy,l[i+2]*sz} end
  if l[10] then quad(s,at(1),at(4),at(7),at(10),col or c,bias,glow) else tri(s,at(1),at(4),at(7),col or c,bias,glow) end
end
local function pair(draw) draw(1,0) draw(-1,1) end
-- A small part of four corners that lies on the breast. y is 1 for the left side and -1 for the right side, which is its mirror.
-- The corners follow the clock on the right side, as seen from the front.
local function lapel(l,col,bias,y)
  if y>0 then l={l[4],l[5],l[6],l[1],l[2],l[3],l[10],l[11],l[12],l[7],l[8],l[9]} end
  pane(l,col,0,col,bias)
end
-- The body of a wide person moves its clothes outward.
local function body(n) local k=s.m.w/.88 on(n,k,k,1,(k+1)/2) end
local function head(k) k=k or s.m.brow on(HEAD,k,k,k,k) end
-- Take a number of nodes for loose parts.
local function nodes(n)
  local m=s.m
  local a=m.knots or FIRST
  if a<GAP and a+n>GAP then a=NEXT end
  assert(a+n-1<=LAST,'An outfit has too many loose parts')
  m.knots,m.loose=a+n,true
  return a
end

-- Skirts, robes and coats --------------------------------------------------------------
-- The cloth hangs in two halves with a seam in front and behind, so it splits over the back of a mount. t holds
--   r z       the radius of the waist and its height on the hip
--   rows      for each row of panels its lower edge, from 0 at the hip to 1 at the ankle, and the radius there
--   from to   the angles of the left half, from 0 in front to pi behind. The right half is its mirror.
--   half      the number of panels in each half
--   w e       the weave and the lower edge
--   seam rim  the second colour on the front seams, and on the outer edges of a flap
--   out       the room for the pieces below it
-- Nobody sees the rows below a surcoat, the front and the back below a tabard, and more than the front of a skirt below an open coat.
-- These parts stay away.
local layer                -- The part in work.
local function skirt(t)
  local m=s.m
  local under,flaps=layer~='over' and m.hem or 0,layer~='over' and m.flaps or 0
  if under>t.rows[#t.rows][1] then return end
  local half,a,b=t.half or 4,t.from or 0,t.to or pi
  if layer=='shins' and m.coat then half,b=2,1.2 end
  local k,out=m.w/.88,t.out or 0
  local col,trim=t.c or c,t.f or f
  local lefts={}
  m.rings=m.rings or {}
  for side=1,-1,-2 do
    local dirs={}
    for j=0,half do
      local v=a+(b-a)*(side>0 and j or half-j)/half
      dirs[j]={cos(v),side*sin(v)}
    end
    local last
    for i,row in ipairs(t.rows) do
      local n=nodes(half+1)
      local g={n=n,count=half,v=row[1],r=(row[2]+out)*k,side=side,open=a>0 and b>2 and 1 or 0,whole=b>2.8,shut=a==0,top=t.rows[1][1],more=i<#t.rows and 1 or 0,kl=0,kr=0,tl=0,tr=0,ql=0,qr=0}
      if side>0 then lefts[i]=g else g.other=lefts[i] end
      -- give holds 4 numbers for each column: how much it follows the left foot, the right foot, the left knee and the right knee.
      g.give={}
      for j=0,half do
        local X,Y=dirs[j][1],dirs[j][2]
        g[j*2+1],g[j*2+2]=X,Y
        local part=1+Y*(1.5-.5*Y*Y)
        local l,r,fore,aft=min(1,part),min(1,2-part),max(0,min(1,1.5*X)),max(0,min(1,-1.5*X))
        g.give[j*4+1],g.give[j*4+2],g.give[j*4+3],g.give[j*4+4]=l*aft,r*aft,l*fore,r*fore
      end
      m.rings[#m.rings+1]=g
      for j=0,under>row[1] and -1 or half-1 do
        local w=(t.w or W.fold1)+(i==1 and W.top or 0)+(i==#t.rows and (t.e or W.hem) or 0)
        local front,back=side>0 and j==0 or side<0 and j==half-1,side>0 and j==half-1 or side<0 and j==0
        local hidden=flaps>=row[1] and (front and a==0 or back and b==pi)
        if t.seam and front then w=w+(side>0 and W.left or W.right) end
        if t.rim and back then w=w+(side>0 and W.right or W.left) end
        local p,q={0,0,0,last and last+j},{0,0,0,last and last+j+1}
        if i==1 then
          local r,z=((t.r or 3.7)+out)*k,t.z or 1.6
          p,q={dirs[j][1]*r,dirs[j][2]*r*1.15,z,HIP},{dirs[j+1][1]*r,dirs[j+1][2]*r*1.15,z,HIP}
        end
        if not hidden then cloth(s,p,q,{0,0,0,n+j+1},{0,0,0,n+j},col,w,trim,t.bias) end
      end
      last=n
    end
  end
  -- Long cloth shortens the steps.
  if t.rows[#t.rows][1]>.8 and not (a>.2) and not s.o.mount then m.robe=true end
end
-- A cloak hangs from the shoulders. t holds
--   long wide  its length and the half of its width at the shoulders. flare adds to the width at the hem.
--   rows       the places of its rows from 0 at the top to 1 at the hem
--   w e        the weave and the lower edge. seam puts the second colour on its two front edges.
local function cape(t)
  local m=s.m
  local k=m.w/.88
  local rows=t.rows or {0,.22,.6,1}
  local n=nodes(#rows*5)
  -- arc is the half of the angle that the cloak covers, as seen from above.
  local arc=t.arc or 1.38
  m.cape={n=n,rows=rows,long=t.long or 20,wide=(t.wide or 4.9)*k,flare=(t.flare or 1.5)*k,out=(t.out or 0)+(s.o.chest and .5 or 0)+(s.o.pauldron and .3 or 0)+(m.back or 0),
    X={[0]=cos(arc),cos(arc/2),1,cos(arc/2),cos(arc)},Y={[0]=sin(arc),sin(arc/2),0,-sin(arc/2),-sin(arc)}}
  for i=1,#rows-1 do
    for j=0,3 do
      local a,b=n+(i-1)*5+j,n+i*5+j
      local w=(t.w or W.fold1)+(i==1 and W.top or 0)+(i==#rows-1 and (t.e or W.hem) or 0)
      -- The columns go from the left side to the right, which is from left to right for a person who stands behind.
      if t.seam then w=w+(j==0 and W.left or j==3 and W.right or 0) end
      cloth(s,{0,0,0,a},{0,0,0,a+1},{0,0,0,b+1},{0,0,0,b},t.c or c,w,t.f or f,t.bias)
    end
  end
end
-- A thing that hangs from one point: a braid, the end of a sash or a scarf. t holds the node and the place of the point,
-- the length and the number of its links, how easily the air lifts it, and off, which leads it away from the back. Return its first node.
local function tail(t)
  local m=s.m
  m.tails=m.tails or {}
  t.links=t.links or 2
  t.n=nodes(t.links+1)
  t.lift=t.lift or 1
  m.tails[#m.tails+1]=t
  return t.n
end
-- The end of a sash is a band on such a tail. The width lies along x for a knot at the side, and along y for one in front or behind.
local function band(t,wide,w,e,col,trim)
  local n=tail(t)
  -- The outer side is the one that looks away from the body.
  local x,y=t.across and (t.y<0 and -wide or wide) or 0,t.across and 0 or t.x>0 and -wide or wide
  for i=0,t.links-1 do
    local k=1+.18*i
    cloth(s,{x*k,y*k,0,n+i},{-x*k,-y*k,0,n+i},{-x*(k+.18),-y*(k+.18),0,n+i+1},{x*(k+.18),y*(k+.18),0,n+i+1},col or c,(w or W.fold1)+(i==t.links-1 and (e or W.hem) or 0),trim or f,t.bias or .3)
  end
end
-- A strand of hair or a feather on a tail, with the radii of its links.
local function rope(t,r,col)
  local n=tail(t)
  for i=0,t.links-1 do bond(s,n+i,0,0,0,n+i+1,0,0,0,r[i+1],r[i+2],col) end
  return n
end
-- A blanket around the shoulders. Its hem hangs around both arms, and the elbows push it out. t holds
--   long out   the length below the shoulders, and how far the hem stands out
--   w e        the weave and the lower edge
local function shawl(t)
  local m=s.m
  local k=m.w/.88
  local n=nodes(8)
  m.shawl={n=n,long=t.long or 8.4,x=3.7+(t.out or 1.3),y=(6.5+(t.out or 1.3)*1.3)*k}
  for i=0,7 do
    local a,b=(i-.5)*TAU/8,(i+.5)*TAU/8
    local p,q={cos(a)*3.8*k,sin(a)*6.7*k,.9,CHEST},{cos(b)*3.8*k,sin(b)*6.7*k,.9,CHEST}
    cloth(s,{cos(a)*2.4,sin(a)*2.7,2.5,CHEST},{cos(b)*2.4,sin(b)*2.7,2.5,CHEST},q,p,t.c or c,W.top,f,.2)
    cloth(s,p,q,{0,0,0,n+(i+1)%8},{0,0,0,n+i},t.c or c,(t.w or W.fold1)+(t.e or W.hem),t.f or f,.2)
  end
end
-- The back of a piece stays close to the body below a cloak. Without a cloak it stands away, so that no skin comes through it.
local function caped() return s.o.mantle or s.o.cloak end
-- The long cloak of a rider lies on his back and on his mount. Nobody sees the back of the piece below it.
local brief={scarf=true,shortcape=true,poncho=true}
local function ridden() return s.o.mount and caped() and not brief[s.o.mantle] end
-- The belt over a tabard shows only in front and behind. x is the distance of the cloth from the middle.
local function strap(x,z,col,metal)
  body(HIP)
  for d=ridden() and 1 or -1,1,2 do bar(d*x,-3,z,d*x,3,z,.75,.75,col) end
  stud(x+.8,0,z,metal,3,3)
end
-- A piece over the others brings a belt of its own, so nobody sees the belt below it. A sash hangs across the breast and leaves the belt open.
local function belted() local o=s.o.over return o and o~='sash' or false end
local function belt(col,metal,z,r)
  body(HIP)
  r=r or 0
  orb(.1,0,z or 2.1,3.62+r,4.1+r,.85,col or hide)
  if metal then stud(3.9+r,0,z or 2.1,metal,3,3) end
end
-- A cuff or a wide sleeve on the lower arm, from the place a to its open end at b. The end has a ring of the colour edge.
local function cuff(a,b,r1,r2,col,edge)
  local L,k=s.m.arm,s.o.arm or 1
  pair(function(_,i)
    s.node=FORE+i
    limb(s,L*a,0,0,max(L*a+.1,L*b-r2*k*.8),0,0,r1*k,r2*k,col or c)
    if edge then egg(s,L*b-r2*k*.45,0,0,.55*k,r2*k*1.02,r2*k*1.02,edge) end
  end)
end
-- A collar that stands around the neck, from the angle a to b measured from the front.
local function collar(a,b,n,z,h,r1,r2,col,weave,trim)
  body(CHEST)
  for i=0,n-1 do
    local u,v=a+(b-a)*i/n,a+(b-a)*(i+1)/n
    pane({cos(u)*r2,sin(u)*r2*1.08,z+h,cos(v)*r2,sin(v)*r2*1.08,z+h,cos(v)*r1,sin(v)*r1*1.08,z,cos(u)*r1,sin(u)*r1*1.08,z},col or c,weave or 0,trim or f)
  end
end
-- A hood lies where the collar of a coat stands, so the collar stays away.
local function hooded() return s.o.mantle=='hoodcloak' or s.o.helm=='hood' end
-- The shirt between the two sides of an open coat.
local function front(col) body(CHEST) orb(1,0,-2.8,2.72,1.9,4.6,col) end
-- Two panels on the breast or on the back, from the shoulders to the waist. x is 1 in front and -1 behind. The outer edges
-- lie bend units closer to the body than the middle.
local function plate(x,bend,out,z1,z2,top,low,col,weave,trim,bias)
  body(CHEST)
  for a=-1,0 do
    -- As seen from outside, the left panel comes first.
    local b,r1,r2=a+1,3.05+out,3.75+out
    local p,q=a*a*bend,b*b*bend
    pane({(r1-p)*x,a*top*x,z1,(r1-q)*x,b*top*x,z1,(r2-q)*x,b*low*x,z2,(r2-p)*x,a*low*x,z2,CHEST,CHEST,HIP,HIP},col or c,weave or 0,trim or f,bias or .3)
  end
end

-- Cloth that lies on the breast or on the back. x is 1 in front and -1 behind. Each row has a height above the shoulders,
-- and the sides of the cloth there, from the right side of the body to the left side.
local function bodice(x,rows,cols,out,col,weave,edge,trim)
  local m=s.m
  local k,T=m.w/.88,m.sh-m.hip
  body(CHEST)
  local function point(row,u)
    local z,y=row[1],row[2]+(row[3]-row[2])*u
    -- The breast is round, and the waist is a little smaller.
    local a=1-(y/4.75)^2-((z+1.9)/4)^2
    local r=3.55-max(0,-1.6-z)*.1
    local far=max(a>0 and 3.5*sqrt(a) or 0,z<0 and sqrt(max(0,r*r-y*y*.72)) or 0,z>=0 and 2.6 or 0)+out
    if z<-6 then return {far*x*k,y*k,z+T,HIP} end
    return {far*x*k,y*k,z,CHEST}
  end
  for i=1,#rows-1 do
    for j=0,cols-1 do
      local u,v=j/cols,(j+1)/cols
      if x<0 then u,v=1-u,1-v end
      cloth(s,point(rows[i],u),point(rows[i],v),point(rows[i+1],v),point(rows[i+1],u),col or c,(weave or 0)+(i==#rows-1 and edge or 0),trim or f,.3)
    end
  end
end

-- A ring that is open in the middle, for the icons of circlets and crowns.
local function ring(r,far,n,col)
  on(HEAD)
  for i=0,n-1 do
    local a,b=i*TAU/n,(i+1)*TAU/n
    limb(s,cos(a)*far,sin(a)*far,0,cos(b)*far,sin(b)*far,0,r,r,col(i))
  end
end

-- A pack adds its own pieces with C.form, inside its function for the models. Its draw function gets this table.
-- It also holds the figure s and the colours: the cloth c, its second colour f, a light form e and a dark form d.
local pen={on=on,body=body,head=head,orb=orb,bar=bar,stud=stud,pane=pane,flat=flat,pair=pair,nodes=nodes,skirt=skirt,cape=cape,tail=tail,band=band,rope=rope,
  ring=ring,bodice=bodice,belt=belt,strap=strap,shawl=shawl,cuff=cuff,collar=collar,plate=plate,mix=mix,shade=shade,light=light,strand=strand,cloth=cloth,limb=limb,egg=egg,ball=ball,bond=bond,quad=quad,W=W,
  ink=ink,linen=linen,gold=gold,hide=hide,HIP=HIP,GUT=GUT,CHEST=CHEST,HEAD=HEAD,THIGH=THIGH,SHIN=SHIN,FOOT=FOOT,ARM=ARM,FORE=FORE,HAND=HAND}

C.pen=pen

-- Forms ------------------------------------------------------------------------------
-- C.form(part,name,draw,o) adds a form. draw gets the pen. These options change a row:
--   c f              The colours of the piece without a dye.
--   base             A function that gets the cloth, its second colour and the look. It returns the colours of the body below:
--                    shirt sleeve fore hip legs shin boots glove neck. thigh and calf hide these parts of the legs.
--   long             A piece that covers the legs, so the thighs stay away. A body piece of this kind also hides the piece for the legs.
--   coat             A long body piece that is open in front.
--   hem              A piece over the others that hides the skirts below it down to this place, from 0 at the hip to 1 at the ankle.
--   flaps            A piece over the others that hides only the front and the back down to this place.
--   back             The thickness of a piece on the back. A cloak hangs outside of it.
--   hair             A hat over the hair: 'low' shows the hair below it, and 'none' hides it.
--   up               The height of a hat above the head, for the picture in the menu.
--   icon             A function that draws the piece for its icon in another way than on a figure. bare then hides the body
--                    below the piece, and turn gives the view another direction in degrees.
local forms={body={},shins={},over={},hands={},feet={},mantle={},head={}}
C.forms,C.order=forms,{body={},shins={},over={},hands={},feet={},mantle={},head={}}
-- The option of a look that holds the form of each part, and the option with its colour.
C.option={body='armor',shins='shins',over='over',hands='hands',feet='feet',mantle='mantle',head='helm'}
function C.form(part,name,draw,o)
  o=o or {}
  o.draw,o.name,o.part=draw,name,part
  if not forms[part][name] then C.order[part][#C.order[part]+1]=name end
  forms[part][name]=o
  return o
end
local form=C.form

-- Body.
form('body','tunic',function()
  -- A kilt or a skirt holds the lower end of a tunic.
  if s.o.shins~='kilt' and s.o.shins~='skirt' then
    skirt{r=3.7,z=1.7,rows={{.36,5}}}
    belt(hide,gold)
  end
  body(CHEST)
  flat({2.1,1.7,1.7,2.1,-1.7,1.7,3.6,0,-1.6},linen,.35)
  for y=-1,1,2 do bar(1.9,y*2.1,1.8,3.62,0,-1.9,.46,.4,f) end
  pair(function(_,i) s.node=FORE+i egg(s,.3,0,0,.75,2.2,2.2,f) end)
end,{c=0x5f8a4a,f=0xe6cf8a,base=function(c) return {shirt=c,sleeve=c,fore=linen} end})
form('body','shirt',function()
  -- The plain shirt of the first days: an open collar with a lace, and a short hem below the belt.
  if s.o.shins~='kilt' and s.o.shins~='skirt' then skirt{r=3.6,z=1.4,half=3,rows={{.2,4.6}},e=W.cut} end
  belt(hide,gold)
  body(CHEST)
  flat({2.2,1.3,1.6,2.2,-1.3,1.6,3.5,0,-1.2},s.o.skin or 0xe0a878,.35)
  for y=-1,1,2 do bar(1.9,y*1.7,1.8,3.5,y*.2,-1.4,.42,.36,e) end
  bar(3.3,.5,-.4,3.4,-.5,-.8,.28,.28,f) bar(3.3,-.5,-.4,3.4,.5,-.8,.28,.28,f)
  cuff(.68,.86,1.75,1.9,d)
end,{c=0xc8b088,f=0x8a6a4a,base=function(c) return {shirt=c,sleeve=c,fore=c} end})
form('body','doublet',function()
  skirt{r=3.7,z=2,half=3,rows={{.2,5}},w=W.stripes,e=0}
  belt(shade(c,.55),f,2.2)
  body(CHEST)
  orb(-.1,0,2.2,2.75,2.95,1.05,d) orb(0,0,3.1,3,3.1,.5,linen)
  bar(3.35,0,1.2,3.25,0,-6.4,.42,.42,d)
  for i=0,2 do stud(3.75,0,-.1-i*2.1,f,2,2) end
  -- The sleeves have puffs with slashes of the second colour.
  pair(function(y,i)
    on(ARM+i) orb(.9,0,0,2.7,2.55,2.55,c)
    for j=-1,1,2 do bar(-.6,y*1.9*cos(j*.55),-1.9*sin(j*.55),2.4,y*2.05*cos(j*.55),-2.05*sin(j*.55),.45,.45,f) end
  end)
  pair(function(_,i) s.node=FORE+i egg(s,s.m.arm*.84,0,0,.7,2,2,linen) end)
end,{c=0x7a2f4a,f=0xe8c060,base=function(c) return {shirt=c,sleeve=c} end})
form('body','longdress',function()
  skirt{r=3.4,z=2.2,rows={{.5,5.3},{1,7.2}},e=W.wide}
  body(HIP) orb(0,0,2.6,3.2,3.5,1.7,d) stud(3.6,0,3.4,f,1,2) stud(3.6,0,2.2,f,1,2)
  body(CHEST)
  orb(.35,0,.5,2.85,3.3,1.5,s.o.skin or 0xe0a878)
  orb(.1,0,-.75,3.55,4.45,.5,f)
  pair(function(_,i) on(ARM+i) orb(.5,0,0,2.3,2.25,2.25,c) end)
  cuff(.3,.94,1.55,2.75,c,f)
end,{c=0x4f7fae,f=0xf0e0b8,long=true,base=function(c,_,o) return {shirt=c,sleeve=c,fore=c,neck=o.skin or 0xe0a878} end})
form('body','finerobe',function()
  skirt{r=4,z=2.4,rows={{.5,5.2},{1,6.5}},seam=true,e=W.wide}
  body(HIP) orb(.1,0,2.5,3.85,4.3,1.05,f) stud(4.1,0,2.5,light(f,.6),2,3)
  body(CHEST)
  orb(-.1,0,.6,3.35,4.95,1.35,d) orb(-.1,0,-.3,3.5,5.1,.5,f)
  for y=-1,1,2 do bar(3.3,y*.55,.2,3.7,y*.5,-6.6,.5,.5,f) end
  orb(0,0,2.5,2.7,2.9,.7,f)
  cuff(.15,.96,1.8,3.2,c,f)
end,{c=0x7a2440,f=0xf0c850,long=true,base=function(c) return {shirt=c,sleeve=c,fore=c} end})
form('body','magecoat',function()
  skirt{r=3.8,z=2.3,half=3,rows={{.5,5.4},{.95,7}},from=.4,e=W.cut+W.runes+W.bright}
  belt(hide,f,2.3,.1)
  body(HIP) orb(.8,-4.1,.6,1.1,1,1.5,wood)
  body(CHEST)
  front(mix(c,linen,.8))
  orb(-.4,0,.4,3.4,5.25,1.5,d) orb(-.4,0,-.45,3.5,5.35,.45,f)
  if not hooded() then collar(1.15,TAU-1.15,3,.9,4.1,2.9,4.2,c) end
  for y=-1,1,2 do lapel({3.75,y*2.7,-.6,2.6,y*1.2,1.5,3.35,y*.25,-1,3.75,y*.6,-6.8},d,.5,y) end
  cuff(.6,.95,1.9,2.7,d,f)
end,{c=0x3f3f92,f=0x8ae8ff,coat=true,base=function(c) return {shirt=c,sleeve=c,fore=c} end})
-- Forms for the people of other lands. The packs of the later parts give them to their folk.
form('body','leafgown',function()
  -- A gown of leaves from the woods of the elves.
  skirt{r=3.3,z=2.2,rows={{.46,5},{.98,7}},w=W.fold1+W.leaf,e=W.tips}
  body(HIP) orb(0,0,2.7,3.05,3.4,1.5,d) orb(.1,0,1.6,3.4,3.8,.45,f)
  body(CHEST)
  orb(.35,0,.7,2.8,3.2,1.4,s.o.skin or 0xe0a878)
  for i=-2,2 do local a=i*.62 flat({cos(a-.33)*3.1,sin(a-.33)*4,-.1,cos(a+.33)*3.1,sin(a+.33)*4,-.1,cos(a)*4,sin(a)*4.9,-3.4},i%2==0 and c or d,.4) end
  pair(function(_,i) on(ARM+i) orb(.5,0,0,2.2,2.1,2.1,c) end)
end,{c=0x6f9a4a,f=0xe8dc9a,long=true,base=function(c,_,o) return {shirt=c,sleeve=o.skin or 0xe0a878,neck=o.skin or 0xe0a878} end})
form('body','longcoat',function()
  -- The coat of a captain: open in front, with wide cuffs, broad lapels and two rows of buttons.
  skirt{r=3.8,z=2.3,half=3,rows={{.42,5.4},{.84,7}},from=.5,seam=true,e=W.hem}
  body(HIP) orb(.1,0,2.4,3.7,4.2,1.3,shade(f,.15)) stud(4,0,2.4,light(f,.5),3,3)
  body(CHEST)
  front(linen)
  if not hooded() then collar(1.2,TAU-1.2,3,1,2.6,2.9,3.7,d,W.hem) end
  for y=-1,1,2 do
    lapel({3.35,y*3.6,-.4,2.4,y*1.1,1.7,3.3,y*.2,-1.4,3.8,y*.7,-6.8},d,.5,y)
    for i=0,1 do stud(3.5,y*2.4,-2.2-i*2.4,f,2,2,2.4) end
  end
  cuff(.5,.86,2.1,2.75,d,f)
end,{c=0x2f4a7a,f=0xf0c850,coat=true,base=function(c) return {shirt=c,sleeve=c,fore=c} end})
form('body','dustcoat',function()
  -- A long coat against the dust of a dry land.
  skirt{r=3.8,z=2.3,half=3,rows={{.46,5.4},{.9,7.2}},from=.45,e=W.cut}
  belt(hide,nil,2.3)
  body(CHEST)
  front(0xcfc0a0)
  orb(-.6,0,.3,3.3,5.2,1.6,d)
  if not hooded() then collar(1.3,TAU-1.3,3,1,1.7,3,4.1,d) end
  for y=-1,1,2 do bar(2.7,y*1.6,1.2,3.5,y*1,-6.6,.5,.5,d) end
  cuff(.72,.92,1.8,2,d)
end,{c=0xa8845a,f=0x6a4a30,coat=true,base=function(c) return {shirt=c,sleeve=c,fore=c} end})
form('body','vest',function()
  -- An open vest over a shirt. A skirt has its own waist, so the vest ends above it.
  if s.o.shins~='kilt' and s.o.shins~='skirt' then
    skirt{r=3.7,z=1.9,half=3,from=.4,rows={{.14,4.7}},e=W.hem}
    belt(hide,gold)
  end
  body(CHEST)
  for y=-1,1,2 do pane({1.6,y>0 and .9 or -3.3,1.7,1.6,y>0 and 3.3 or -.9,1.7,3.3,y>0 and 3.9 or -1.1,-6.5,3.3,y>0 and 1.1 or -3.9,-6.5},c,W.fold1+(y>0 and W.left or W.right),f,.7) end
  pair(function(y) orb(-.3,y*4.6,.1,2.2,1.5,1.7,c) end)
end,{c=0x6a4a30,f=0xc8a060,base=function(c,_,o) return {shirt=c,sleeve=o.shirt or linen,fore=o.shirt or linen,neck=o.skin} end})
form('body','striped',function()
  -- The shirt of a sailor, with bands across the breast and the sleeves.
  body(CHEST)
  orb(0,0,-.6,3.55,4.75,.55,f) orb(0,0,-3.1,3.4,4.5,.5,f) orb(0,0,1.9,2.7,2.9,.7,f)
  body(GUT) orb(0,0,2.4,3.15,3.75,.5,f)
  belt(hide,gold)
  pair(function(_,i) on(ARM+i) for j=1,2 do limb(s,j*2.1,0,0,j*2.1+.7,0,0,1.98,1.94,f) end end)
end,{c=0xe8e4d8,f=0x3a5a8a,base=function(c) return {shirt=c,sleeve=c,fore=c} end})
form('body','wrap',function()
  -- A garment of woven grass that leaves one shoulder bare.
  skirt{r=3.8,z=1.9,rows={{.62,5.4}},w=W.fold1+W.straw,e=W.fringe}
  body(HIP) orb(.1,0,2.2,3.75,4.2,1,f)
  bodice(1,{{1.7,1,3.6},{-1.9,-1.6,4.4},{-8.8,-3.6,3.9}},2,.3,c,W.straw)
  bodice(-1,{{caped() and -1 or 1.7,1,3.6},{-1.9,-1.6,4.4},{-5.4,-2.8,4.4},{-8.8,-3.6,3.9}},2,caped() and .3 or .8,c,W.straw)
  body(CHEST) bar(2.7,.6,1.6,3.75,-2.2,-2.4,.45,.45,f) bar(3.75,-2.2,-2.4,3.1,-4,-8.2,.45,.45,f)
end,{c=0xc8b070,f=0x7a4a2a,back=1,base=function(_,_,o) return {shirt=o.skin or 0xe0a878,sleeve=o.skin or 0xe0a878,fore=o.skin or 0xe0a878,neck=o.skin} end})

-- Legs.
form('shins','kilt',function()
  skirt{r=3.75,z=1.5,rows={{.52,5}},w=W.fold2+W.checks,e=W.cut}
  if belted() then return end
  belt(hide,gold,1.9)
  body(HIP) orb(3.9,0,-.9,.9,1.3,1.5,hide) stud(4.8,0,-.4,gold,2)
end,{c=0x9a3a3a,f=0x2f4a3a,base=function(c,_,o) return {legs=o.skin or 0xe0a878,hip=c} end,bare=true})
form('shins','skirt',function()
  skirt{r=3.65,z=1.7,rows={{.45,5.1},{.88,6.8}},e=W.wide}
  body(HIP) orb(.1,0,1.9,3.6,4.05,.7,f)
end,{c=0x8a4a6a,f=0xf0dcb0,long=true})
form('shins','trousers',function()
  local m=s.m
  pair(function(y,i)
    bond(s,THIGH+i,0,0,0,SHIN+i,0,0,.3,2.15*m.w/.88,2.45,c)
    -- High boots hold the ends of the legs, and armour covers them.
    if s.o.feet~='highboots' and not s.o.greave then
      bond(s,SHIN+i,0,0,.3,FOOT+i,0,0,2.4,2.45,1.95,c)
      s.node=FOOT+i egg(s,0,0,2.2,2.05,1.95,.55,f)
    end
  end)
  if not s.o.armor then
    -- The shirt ends in the trousers, so the hip must not come through it.
    body(HIP) orb(0,0,3.3,3.45,4.1,1.3,s.o.shirt or c)
    if not belted() then belt(hide,gold,1.9,.1) end
  end
end,{c=0x5a6a8a,f=0xc8b48a,base=function(c) return {legs=c,shin=c,thigh=true,calf=true} end,bare=true,icon=function()
  forms.shins.trousers.draw(pen)
  body(HIP) orb(0,0,.2,3.4,4.1,2.4,c) belt(hide,gold,1.7) orb(0,0,2.4,3,3.5,.5,shade(c,.7)%16777216)
end})

-- Over the other pieces.
form('over','apron',function()
  skirt{r=3.9,z=1.9,to=1.15,half=2,rows={{.56,5.4}},rim=true,out=.55,bias=.4,e=W.hem}
  plate(1,.7,.5,.4,2.2,2.3,2.9,light(c,.1),W.fold1+W.top,f,.6)
  for y=-1,1,2 do bar(2.9,y*2.2,.5,-1,y*2.7,2,.5,.45,f) end
  belt(f,nil,2,.35)
  if ridden() then return end
  -- A bow holds it behind.
  body(HIP) for y=-1,1,2 do orb(-4,y*1.3,2.2,.7,1.4,.9,c) end
  band({node=HIP,x=-4.1,y=0,z=1.8,len=5,links=1},.9,0,0)
end,{c=0xe8dcc0,f=0xb89a6a})
form('over','tabard',function()
  local out=s.o.chest and .7 or .1
  plate(1,1.15,.5+out,.6,2.4,3,3.7,c,W.halves)
  if not ridden() then plate(-1,1.3,.35+out,.8,2.4,3,3.7,c) end
  skirt{r=3.95,z=2,to=.8,half=1,rows={{.6,6}},w=W.fold1,rim=true,out=out,bias=.3}
  if not ridden() then skirt{r=3.95,z=2,from=pi-.8,half=1,rows={{.6,6}},w=W.fold1,out=out,bias=.3} end
  belt(hide,nil,2.2) strap(4.15+out,2.2,hide,gold)
  C.sign(s.o.sign or 'star',4.25+out)
end,{c=0x2f6a8a,f=0xe8d8a8,flaps=.6,back=.9})
form('over','surcoat',function()
  local out=s.o.chest and .7 or .1
  -- The skirt looks up to the light and the breast does not, so the breast has a lighter tone.
  plate(1,1.15,.5+out,.8,2.4,3.4,3.9,light(c,.1),W.fold1+W.top)
  if not ridden() then plate(-1,1.3,(caped() and .35 or .8)+out,1,2.4,3.4,3.9,light(c,.05),W.fold1+W.top) end
  skirt{r=4,z=2,from=.12,to=pi-.12,rows={{.68,6.6}},out=out,bias=.2,e=W.wide}
  belt(hide,nil,2.2,.35) strap(4.15+out,2.2,hide,gold)
  C.sign(s.o.sign or 'star',4.25+out)
end,{c=0xe8e0d0,f=0xb03a3a,hem=.6,back=.9})
form('over','sash',function()
  body(CHEST)
  local out=s.o.chest and .7 or .1
  -- The band goes from the left shoulder to the right hip, in front and behind. Its lower edge stands away from the body, so the
  -- band looks up to the light.
  pane({2.3,4.4,1.5,2.5,1.5,2.1,3.7+out,-1.5,-2.8,4.8+out,1.5,-4.6},c,W.left+W.right,f,.6)
  pane({4.8+out,1.5,-4.6,3.7+out,-1.5,-2.8,2.3+out,-4.3,2.3,3.8+out,-1.9,.1,CHEST,CHEST,HIP,HIP},c,W.left+W.right,f,.6)
  if not ridden() then
    pane({-2.3,1.5,2.3,-1.9,4.4,1.5,-4.6-out,1.1,-4.8,-3.4-out,-1.9,-3},c,W.left+W.right,f,.6)
    pane({-3.4-out,-1.9,-3,-4.6-out,1.1,-4.8,-3.6-out,-2.1,.3,-1.9-out,-4.2,2.5,CHEST,CHEST,HIP,HIP},c,W.left+W.right,f,.6)
  end
  body(HIP) orb(.9+out,-4.3-out,1.3,1.5,1.1,1.4,c)
  band({node=HIP,x=1.9,y=-4.8-out,z=.9,len=7.5,across=true},1,W.fold1,W.fringe)
  band({node=HIP,x=-.2,y=-4.9-out,z=.9,len=6,across=true,links=s.o.mount and 1 or 2},.9,W.fold1,W.fringe)
end,{c=0xc83a4a,f=0xf0c850,icon=function()
  -- A loop with a knot and two ends.
  local function at(i,w) local a=i*TAU/12 return {cos(a)*4.2,sin(a)*5.6+w*.45,sin(a)*2.6+w,HEAD} end
  for i=0,11 do cloth(s,at(i,-1.3),at(i,1.3),at(i+1,1.3),at(i+1,-1.3),c,W.fold1+W.left+W.right,f) end
  on(HEAD)
  for i=0,1 do
    local x,y=1.4+i*.6,-5-i*2.2
    local function down(z,w) return {x+.3,y+w-(z+3)*-.12*(i==0 and -1 or 1),z,HEAD} end
    cloth(s,down(-3,-.9),down(-3,.9),down(-6.6,1.2),down(-6.6,-1.2),c,W.fold1,f)
    cloth(s,down(-6.6,-1.2),down(-6.6,1.2),down(-10+i*1.4,1.35),down(-10+i*1.4,-1.35),c,W.fold1+W.fringe,f)
  end
  orb(1.8,-5.7,-2.6,1.5,1.7,1.6,e)
end})
form('over','waistsash',function()
  -- A broad sash around the waist, as sailors wear it.
  body(HIP) orb(.1,0,2.4,3.85,4.35,1.75,c) orb(.1,0,1.5,3.95,4.45,.45,d) orb(.1,0,3.2,3.8,4.3,.4,d)
  orb(1.6,4.1,1.6,1.4,1,1.3,c)
  band({node=HIP,x=2.3,y=4.4,z=1.1,len=7,across=true},1.1,W.fold1,W.fringe)
  band({node=HIP,x=.6,y=4.6,z=1.1,len=5.4,across=true},1,W.fold1,W.fringe)
end,{c=0xb8323a,f=0xf0c850})

-- Hands and feet.
form('hands','softgloves',function()
  -- A bracer covers the cuff of a glove.
  if not s.o.bracer then cuff(.46,.78,1.7,2.2,c,f) end
end,{c=0x9a6a44,f=0xe0c08a,base=function(c) return {glove=c} end,icon=function()
  -- Two gloves with fingers. The second one lies behind the first.
  on(HIP)
  for i=1,0,-1 do
    local x,y,z,col=-i*4,i==0 and -2.2 or 2.8,i*2.2,i==0 and c or d
    local way=i==0 and 1 or -1
    egg(s,x,y,z,1.5,2.5,2.7,col)
    for j=0,3 do limb(s,x+.2,y+way*(j*1.25-1.9),z+1.6,x+.4,y+way*(j*1.55-2.4),z+({5.6,6.6,6.4,5})[j+1],.72,.62,i==0 and (j%2==0 and c or e) or d) end
    limb(s,x+.6,y+way*1.8,z-.6,x+1.2,y+way*4.4,z+2.4,.95,.7,i==0 and e or d)
    limb(s,x,y,z-1.8,x,y,z-5.2,1.9,2.5,col)
    egg(s,x,y,z-5.6,2.7,2.8,.65,f) egg(s,x,y,z-2.2,2.05,2.35,.4,f)
  end
end})
form('feet','highboots',function()
  -- Plates cover the leg of a boot.
  if s.o.greave then return end
  pair(function(_,i)
    bond(s,SHIN+i,0,0,-.4,FOOT+i,0,0,.8,2.3,1.75,c)
    -- A long dress hides the rest of a boot.
    if s.m.robe then return end
    s.node=SHIN+i egg(s,0,0,-1,2.65,2.55,1.15,e)
    s.node=FOOT+i egg(s,0,0,1,2.05,1.95,.5,d) dot(s,2,0,1,gold,1.5,2,2)
  end)
end,{c=0x5a3a28,f=0xb0804a,base=function(c) return {boots=c,calf=true} end,icon=function()
  -- An empty boot is dark inside.
  pair(function(_,i)
    bond(s,SHIN+i,0,0,-2.4,FOOT+i,0,0,.8,2.3,1.85,c)
    s.node=SHIN+i egg(s,0,0,-1.2,2.75,2.65,1.2,e) egg(s,0,0,-.35,2.15,2.05,.6,shade(c,.7)%16777216)
    s.node=FOOT+i egg(s,1.1,0,-.4,3,1.95,1.6,c) egg(s,0,0,1,2.1,2,.5,d) dot(s,2,0,1,gold,1.5,2,2) egg(s,1,0,-1.45,3.2,2,.5,ink)
  end)
end})
form('feet','sandals',function()
  pair(function(_,i)
    s.node=FOOT+i
    egg(s,1,0,-1.35,3,1.85,.6,c) egg(s,1.7,0,-.1,.55,1.75,1.25,c) egg(s,.1,0,.8,1.75,1.65,.45,c)
    s.node=SHIN+i egg(s,0,0,-2.7,1.92,1.86,.42,c)
  end)
end,{c=0x8a5a34,f=0xd8b070,base=function(_,_,o) return {boots=o.skin or 0xe0a878,shin=o.skin or 0xe0a878} end,bare=true,icon=function()
  -- A pair of soles with their straps.
  on(HIP)
  for i=1,0,-1 do
    local x,y=i*-1.4,i==0 and 2.7 or -2.7
    egg(s,x,y,-.5,4.6,2.15,.6,d) egg(s,x,y,0,4.4,2,.45,i==0 and f or mix(f,ink,.2))
    local function strap(x1,h,r) for j=0,3 do local a,b=j*pi/4,(j+1)*pi/4 limb(s,x1,y+cos(a)*2,.1+sin(a)*h,x1,y+cos(b)*2,.1+sin(b)*h,r,r,c) end end
    strap(x+1.9,1.9,.62) strap(x-.4,2.4,.55)
    limb(s,x+1.9,y,2,x-.4,y,2.5,.5,.5,e)
    for d=-1,1,2 do limb(s,x-.4,y+d*1.9,.6,x-3,y+d*1.3,3.6,.45,.45,c) end
    limb(s,x-3,y-1.3,3.6,x-4,y,3.8,.5,.5,c) limb(s,x-4,y,3.8,x-3,y+1.3,3.6,.5,.5,c)
  end
end})

-- Cloaks.
local function clasp(x,z,col) body(CHEST) bar(x,-1.7,z,x,1.7,z,.45,.45,col) stud(x+.6,0,z+.1,light(col,.5),2,2) end
form('mantle','furcloak',function()
  cape{long=20.5,wide=5.2,flare=2,e=W.furred}
  local fur=strand(f)
  body(CHEST)
  orb(-1.1,0,1.5,3.3,4.9,1.75,fur)
  pair(function(y) orb(1.3,y*3.1,.7,2,2.1,1.5,fur) end)
  clasp(3,.9,gold)
end,{c=0x6a2f3a,f=0xd8cdb8})
form('mantle','shortcape',function()
  cape{long=12,wide=5.1,arc=1.5,rows={0,.4,1},seam=true}
  body(CHEST) orb(-.7,0,.7,3.1,4.9,1.3,c)
  collar(1.5,TAU-1.5,2,.8,2.6,2.9,4,c,W.lined+W.hem,f)
  clasp(3,.8,gold)
end,{c=0x3a5a8a,f=0xe8c860})
form('mantle','hoodcloak',function()
  cape{long=20,wide=5}
  body(CHEST) orb(-.4,0,.6,3.5,5,1.6,c) stud(3.1,0,.6,gold,3,3)
  if s.o.helm or s.o.hoodless then orb(-2.6,0,2,2.1,3.1,1.5,d)
  else forms.head.hood.draw(pen,true) end
end,{c=0x4a6a4a,f=0x2f4634,hood=true,turn=22,icon=function()
  -- As seen from the front, with the dark opening of the hood and the dark inner side of the cloak.
  cape{long=19,wide=6.4}
  on(HEAD)
  bar(-2.2,0,2.6,-4.6,0,1.4,2.2,.7,c) orb(-1,0,.4,3.4,3.7,3.7,c) orb(.7,0,.2,1.5,3.4,3.6,e) orb(1.7,0,0,1.05,2.6,2.9,shade(c,.78)%16777216)
  body(CHEST) orb(-.2,0,.7,3.5,5.1,1.5,c) stud(3.3,0,.4,gold,3,3)
end})
form('mantle','leafcloak',function()
  -- The cloak of the elves is a coat of leaves.
  cape{long=19,wide=5,w=W.fold1+W.leaf,e=W.tips}
  body(CHEST)
  for i=-2,2 do local a=pi+i*.84 flat({cos(a-.44)*3,sin(a-.44)*4.4,1.6,cos(a+.44)*3,sin(a+.44)*4.4,1.6,cos(a)*4.7,sin(a)*6.1,-2},i%2==0 and c or d,.6) end
  orb(-.2,0,1.6,2.9,3.3,.8,d) stud(3,0,1,f,3,3)
end,{c=0x5f8a3e,f=0xe8dc9a})
form('mantle','poncho',function()
  -- A blanket with a hole for the head.
  shawl{w=W.fold1+W.bands,e=W.fringe}
  body(CHEST) orb(0,0,2.1,2.75,3,.75,f)
end,{c=0xb0583a,f=0xf0d8a0})
form('mantle','scarf',function()
  body(CHEST)
  orb(.1,0,1.9,3.1,3.4,1.15,c) orb(.2,0,1.1,3.3,3.6,.45,f) orb(-2.2,1.6,1.7,1.2,1.2,1.1,d)
  band({node=CHEST,x=-3.2,y=1.6,z=1.3,len=9,links=3,lift=1.6,off=.42},1.15,W.fold1+W.bands,W.fringe)
end,{c=0xc8463a,f=0xf0dcb0})

-- Hats. The middle of the head is the point 0, the eyes are at .4 and the hair ends at 4.
form('head','hood',function(_,cloak)
  head()
  orb(-1,0,.75,3.2,3.35,3.3,c) orb(.7,0,.55,1.05,3.12,3.42,d)
  bar(-2.4,0,2.8,-5.2,0,.6,2.1,.7,c)
  if not cloak and not s.o.cloak and not s.o.mantle then body(CHEST) orb(-.1,0,.6,3.3,4.6,1.5,c) orb(-.1,0,-.3,3.45,4.75,.4,d) end
end,{c=0x5a6a4a,f=0x3a4632,hair='front',icon=function()
  on(HEAD)
  bar(-2.2,0,2.6,-5,0,1.4,2.2,.7,c)
  orb(-1,0,.6,3.3,3.5,3.7,c) orb(.9,0,.4,1.5,3.3,3.6,e) orb(1.9,0,.2,1.05,2.5,2.9,shade(c,.78)%16777216)
  orb(-.2,0,-3.6,3.6,4.9,1.5,c) orb(-.2,0,-4.6,3.8,5.1,.45,d) stud(3.4,0,-3.6,gold,3,3)
end})
form('head','cap',function()
  head()
  orb(-.5,0,2.5,3.25,3.25,1.7,c) orb(-.25,0,1.6,3.1,3.05,.65,d) orb(2.1,0,1.6,1.9,2.1,.4,d)
  orb(-.8,0,4.1,.6,.6,.45,f)
end,{c=0x7a5238,f=0xd8a860,hair='low',up=1})
form('head','featherhat',function()
  head()
  orb(-.2,0,2.2,5,4.6,.6,c) orb(-.4,0,3.4,2.85,2.8,1.75,c) orb(-.35,0,2.85,3,2.95,.6,f)
  -- The brim turns up on one side, and the feather nods with each step.
  pane({3,4.3,4.2,-3.2,4.4,4.6,-3.6,3.4,1.9,3.4,3.3,1.9},d,W.hem,f)
  local n=nodes(1)
  s.m.feather={n,-.6,2.9,2.8}
  s.node=n
  local col=s.o.plume or 0xf4efe0
  limb(s,0,0,0,-2.6,.9,3.4,.6,1.15,strand(col)) limb(s,-2.6,.9,3.4,-6,.9,3.9,1.15,1.05,strand(col)) limb(s,-6,.9,3.9,-8.2,.4,1.9,1.05,.35,strand(shade(col,.12)))
end,{c=0x5a3a50,f=0xe8c060,hair='low',up=3})
form('head','strawhat',function()
  head()
  local straw=strand(c)
  orb(0,0,2,5.4,5.2,.5,straw) orb(-.1,0,3.1,2.85,2.85,2,straw) orb(-.05,0,2.6,3,3,.6,f)
end,{c=0xdcb860,f=0xb84a3a,hair='low',up=2})
-- A band around a bald head is smaller, and the skull shows inside of it. Return true for a bald head.
local function skull(z)
  local bald=s.o.style=='bald' or not s.o.hair
  if bald then orb(-.1,0,z+.35,2.5,2.42,1.35,s.o.skin or 0xe0a878) end
  return bald
end
form('head','circlet',function()
  head()
  if skull(1.5) then orb(-.1,0,1.5,2.85,2.75,.6,c) else orb(-.45,0,2.2,3.5,3.42,.62,c) end
  orb(2.75,0,s.o.style=='bald' and 1.9 or 2.45,.6,.75,.95,s.o.gem or 0x7af0ff,true)
end,{c=0xe8b84a,f=0x7af0ff,hair='full',icon=function()
  ring(.42,3.4,14,function(i) return i%2==0 and c or e end)
  for y=-1,1,2 do bar(3.2,y*.9,.1,3.1,0,2.1,.36,.36,e) end
  orb(3.6,0,.7,.5,.75,.95,s.o.gem or 0x7af0ff,true)
end})
form('head','tricorn',function()
  head()
  orb(-.2,0,3,2.8,2.8,1.9,c)
  -- Three corners, and the brim stands up between them. The lace lies on its upper edge.
  local corner={{5.6,0,2.6,3.1,0,1.7},{1.7,3.7,4.9,1.1,2.7,1.8},{-3.9,4.4,3.3,-1.9,2.7,1.8},{-3.7,0,5,-3,0,1.8},{-3.9,-4.4,3.3,-1.9,-2.7,1.8},{1.7,-3.7,4.9,1.1,-2.7,1.8}}
  for i=1,6 do
    local a,b=corner[i],corner[i%6+1]
    pane({b[4],b[5],b[6],a[4],a[5],a[6],a[1],a[2],a[3],b[1],b[2],b[3]},c,W.hem,f)
  end
  orb(1.5,3.6,3.7,.9,.5,.9,s.o.cockade or 0xf0ead8)
end,{c=0x2f2a3a,f=0xf0c850,hair='low',up=2})
form('head','widehat',function()
  head()
  orb(-.1,0,2.1,5.9,5.6,.6,c)
  bar(-.2,0,2.6,-.8,0,5.4,2.75,1.95) bar(-.8,0,5.4,-2.5,0,8,1.95,1.15) bar(-2.5,0,8,-5.4,0,8.7,1.15,.35)
  orb(-.25,0,2.95,2.98,2.98,.7,f) stud(2.75,0,3,light(f,.7),3,3)
end,{c=0x3f3f92,f=0xe8c050,hair='low',up=6})
form('head','flowercrown',function()
  head()
  skull(2.4)
  orb(-.5,0,2.4,3.3,3.2,.55,0x5a8a3e)
  local petals={c,0xffffff,f,mix(c,0xffffff,.5)}
  for i=-2,2 do local a=i*.72 ball(s,-.5*sx+cos(a)*3.35*sx,sin(a)*3.3*sy,(2.6+(i%2)*.35)*sz,1.02*sr,petals[(i+2)%4+1]) end
  if not s.o.mount then for y=-1,1,2 do orb(-3.4,y*1.5,2.5,.9,1,.8,petals[y>0 and 1 or 3]) end end
end,{c=0xe87a9a,f=0xf0d050,hair='full',icon=function()
  ring(.5,3.5,12,function(i) return i%2==0 and 0x5a8a3e or 0x3f6a34 end)
  local petals={c,0xffffff,f,mix(c,0xffffff,.5)}
  for i=0,9 do
    local a=i*TAU/10
    local col=petals[i%4+1]
    local x,y,z=cos(a)*3.7,sin(a)*3.7,.3+(i%2)*.3
    orb(x,y,z,1,1,.85,col) stud(x*1.12,y*1.12,z+.5,i%4==2 and 0xb8602a or 0xf8d860,2,2)
  end
end})
form('head','bandana',function()
  -- A cloth around the head, with a knot behind.
  head()
  orb(-.6,0,1.9,3.15,3.2,2.15,c) orb(-.4,0,1.25,3.25,3.15,.5,d)
  for i=-1,1 do stud(1.4-abs(i)*.4,i*1.7,3.1-abs(i)*.3,f,1,1) end
  orb(-3.6,.8,.9,.9,.9,.8,c)
  band({node=HEAD,x=-3.9*sx,y=.9*sy,z=.6*sz,len=4.6,links=1,lift=1.4},.8,0,0)
end,{c=0xb8323a,f=0xf4ead0,hair='low'})
form('head','ranchhat',function()
  -- A hat of a dry land. The brim turns up at the sides, and the crown has a dent.
  head()
  orb(.1,0,1.9,5.9,4,.5,c)
  for y=-1,1,2 do
    local l={4.6,y*2.6,1.9,-4.4,y*2.6,1.9,-3.3,y*5,2.9,3.5,y*5,2.9}
    if y>0 then pane({l[4],l[5],l[6],l[1],l[2],l[3],l[10],l[11],l[12],l[7],l[8],l[9]},c,W.hem,d) else pane(l,c,W.hem,d) end
  end
  orb(-.1,0,3.3,2.9,2.7,2.1,c) orb(-.1,0,5,2.2,1.1,.5,d) orb(-.05,0,2.6,3,2.8,.6,f)
end,{c=0xa07a50,f=0x4a2c20,hair='low',up=2})
form('head','headwrap',function()
  -- Long cloth around the head against sun and sand.
  head()
  orb(-.5,0,2.2,3.4,3.45,2.2,c) orb(-.3,0,1.35,3.5,3.4,.85,light(c,.25)) orb(-.6,.5,3.5,2.6,2.7,1.2,light(c,.18)) orb(2.6,0,2.3,.6,.8,.9,f)
  band({node=HEAD,x=-3*sx,y=1.9*sy,z=.9*sz,len=6.4,links=2,lift=1.2},1.1,W.fold1,W.fringe)
end,{c=0xe8dcc0,f=0x3aa0a0,hair='none',up=1})
form('head','coif',function()
  -- A linen cap that covers the hair.
  head()
  orb(-1.2,0,.9,2.95,3.25,3,c) orb(.35,0,1.35,.75,3.25,2.75,light(c,.5)) bar(-3.4,0,-.6,-3.6,0,-2.6,1.2,.7,d)
end,{c=0xe8e0d0,f=0xffffff,hair='front',icon=function()
  on(HEAD)
  orb(-1.1,0,.6,3,3.3,3.2,c) orb(.6,0,.6,.9,3.3,3.15,light(c,.5)) orb(1.2,0,.2,.85,2.55,2.6,shade(c,.7)%16777216)
  for y=-1,1,2 do bar(.8,y*2.6,-1.6,1.6,y*.9,-4.6,.4,.4,f) bar(1.6,y*.9,-4.6,1.4,y*1.6,-7,.4,.25,f) end
end})
form('head','bakerhat',function()
  head()
  orb(-.3,0,2.4,3.05,3.05,1.1,light(c,.3)) orb(-.4,0,4.3,3.5,3.5,1.7,c)
end,{c=0xf4f0e6,f=0xffffff,hair='low',up=2})
-- The hats of the older looks.
form('head','brim',function(o) forms.head.strawhat.draw(o) end,{c=0xd9b45a,f=0x8a5a34,hair='low',up=2})
form('head','hat',function(o) forms.head.widehat.draw(o) end,{c=0x4a4a9a,f=0xe8c050,hair='low',up=6})
form('head','crown',function()
  head()
  skull(2.1)
  orb(-.4,0,2,3.4,3.3,.75,c)
  for i=0,6 do local a=i*TAU/7 bar(-.4+cos(a)*3.1,sin(a)*3,2.2,-.4+cos(a)*3.9,sin(a)*3.8,i%2==0 and 6 or 4.6,.85,.4,c,s.o.crownGlow) end
  orb(2.9,0,2.1,.5,.7,.7,s.o.gem or 0xe0283a)
end,{c=0xf0c040,f=0xe0283a,hair='full',up=3,icon=function()
  ring(.75,3.3,14,function(i) return i%2==0 and c or d end)
  for i=0,6 do local a=i*TAU/7 bar(cos(a)*3.3,sin(a)*3.3,.3,cos(a)*4.1,sin(a)*4.1,i%2==0 and 4.4 or 3,.85,.4,i%2==0 and c or e) end
  for i=-1,1 do orb(cos(i*.8)*3.9,sin(i*.8)*3.9,.1,.5,.7,.7,i==0 and f or 0x6ad0ff) end
end})

-- Signs on a tabard. They lie on the breast at the distance x, and a town names its own.
local signs={}
C.signs=signs
function C.sign(name,x)
  body(CHEST)
  local draw=signs[name]
  if draw then draw(x-.35,-1.9,light(f,.1)) end
end
function signs.star(x,z,col) flat({x,0,z+2.3,x,.9,z,x,0,z-2.3,x,-.9,z},col,1,true) flat({x,2,z,x,0,z-.8,x,-2,z,x,0,z+.8},col,1,true) end
function signs.sun(x,z,col) orb(x,0,z,.5,1.5,1.5,col) for i=0,3 do local a=i*pi/2+pi/4 bar(x+.2,cos(a)*1.6,z+sin(a)*1.6,x+.2,cos(a)*2.3,z+sin(a)*2.3,.4,.3,col) end end
function signs.hammer(x,z,col) bar(x+.2,0,z-2,x+.2,0,z+1,.42,.42,col) bar(x+.2,-1.5,z+1.3,x+.2,1.5,z+1.3,.75,.75,col) end
function signs.wave(x,z,col) for i=0,1 do local h=z+.9-i*1.9 bar(x+.2,-2,h-.4,x+.2,-.6,h+.4,.45,.45,col) bar(x+.2,-.6,h+.4,x+.2,.6,h-.4,.45,.45,col) bar(x+.2,.6,h-.4,x+.2,2,h+.4,.45,.45,col) end end
function signs.tree(x,z,col) bar(x+.2,0,z-2.2,x+.2,0,z,.5,.5,col) orb(x,0,z+.9,.5,1.8,1.5,col) end
function signs.peak(x,z,col) flat({x,-2.1,z-1.4,x,.7,z-1.4,x,-.7,z+1.9},col,1,true) flat({x,-.2,z-1.4,x,2.3,z-1.4,x,1,z+.8},col,1,true) end
function signs.flame(x,z,col) flat({x,-1.3,z-.6,x,1.3,z-.6,x,.3,z+2.4},col,1,true) orb(x,0,z-.9,.4,1.35,1.1,col) end
function signs.coin(x,z,col) orb(x,0,z,.5,1.8,1.8,col) orb(x+.35,0,z,.3,.9,.9,shade(col,.35)) end
function signs.anchor(x,z,col) bar(x+.2,0,z-1.6,x+.2,0,z+1.8,.42,.42,col) bar(x+.2,-1,z+1,x+.2,1,z+1,.36,.36,col) for y=-1,1,2 do bar(x+.2,0,z-1.7,x+.2,y*1.7,z-.5,.42,.36,col) end end

-- The older options -------------------------------------------------------------------
-- A robe, an apron and a cloak that name only a colour. The people, the lords and the foes of the first lands use them.
local function robe(o)
  c,f=o.robe,o.trim or shade(o.robe,.28)
  skirt{r=3.95,z=1.2,rows={{.5,4.95},{1,6.1}},e=o.trim and W.hem or W.cut}
end
local function apron(o)
  c,f=o.apron,shade(o.apron,.22)
  skirt{r=3.9,z=1.7,to=1.05,half=2,rows={o.robe and {.62,5.7} or {.55,5.4}},rim=true,out=.55,bias=.4}
  body(CHEST)
  pane({3.1,-2.4,.3,3.1,2.4,.3,4.1,2.9,2,4.1,-2.9,2,CHEST,CHEST,HIP,HIP},c,W.left+W.right,f,.7)
  for y=-1,1,2 do bar(2.8,y*2.3,.4,-1,y*2.8,1.8,.5,.45,c) end
end
local function cloak(o)
  c,f=o.cloak,o.cloakf or shade(o.cloak,.3)
  cape{e=o.tatter and W.torn or W.hem,w=W.fold1+(o.leafy and W.leaf or 0)}
  body(CHEST) orb(-.35,0,.3,3.6,5.2,1.75,c)
end

-- Hair ---------------------------------------------------------------------------------
-- The styles of the hair and of the beard, in the order of the creation screen. The names are the values of the options
-- style and whiskers. y is the place of the head, because an ettin has two.
C.styles={'short','long','bald','tied','braids','curls','topknot'}
C.beards={'none','stubble','full','braided','moustache'}
-- A pack adds a cut with C.cuts. Its function gets the pen, the options, the place y of the head and the mode of the hat.
C.cuts={}
local function hair(o,y)
  local h=o.helm and forms.head[o.helm]
  local mode=h and h.hair or o.helm and 'none' or o.mantle=='hoodcloak' and not o.hoodless and 'front' or 'full'
  if not o.hair or mode=='none' then return end
  local style=o.style or o.long and 'long' or 'short'
  if style=='bald' then return end
  pen.s=s
  if C.cuts[style] then return C.cuts[style](pen,o,y,mode) end
  local k=s.m.brow
  local a,b,dark=strand(o.hair),strand(light(o.hair,.14)),strand(shade(o.hair,.3))
  local function lock(x,j,z,p,q,h,col) egg(s,x*k,y+j*k,z*k,p*k,q*k,h*k,col or a) end
  local function line(x,j,z,u,v,w,p,q,col) limb(s,x*k,y+j*k,z*k,u*k,y+v*k,w*k,p*k,q*k,col or a) end
  s.node=HEAD
  local open=mode=='full'
  if mode=='front' then
    -- Below a hood only two strands show, and a coif shows the hair above the brow.
    if o.helm=='coif' then for j=-1,1,2 do line(2.35,j*.2,3,1.6,j*2.4,1.7,.75,.7,b) end end
    if style=='long' or style=='braids' then
      local x=o.helm=='coif' and .3 or 1.5
      for j=-1,1,2 do line(x,j*2.7,.6,x-.1,j*3,-4.2,.85,.5) end
    end
    return
  end
  if open then
    lock(-1,0,1.35,2.95,3,2.65)
    if style~='topknot' and style~='tied' then line(.55,-1.7,3.1,1.2,1.7,2.5,1,.75,b) else line(.5,-1.7,2.9,.5,1.7,2.9,.9,.9,b) end
  else lock(-1.1,0,.3,2.8,3.02,2) end
  if style=='short' then
    lock(-2.4,0,-.8,1.3,2.5,1.5,dark)
    if open then for j=-1,1,2 do line(.4,j*2.75,1.2,.6,j*2.7,-.4,.75,.5) end end
  elseif style=='long' then
    -- The hair falls to the shoulders, and its ends swing.
    for j=-1,1,2 do line(.1,j*2.6,1,-.9,j*2.9,-3.2,1.15,1.05) end
    lock(-2.1,0,-1.4,1.7,2.9,2.7)
    if o.long=='waist' then
      -- Very long hair lies on the back, and a strand falls over each shoulder.
      local g=strand(o.strand or light(o.hair,.14))
      bond(s,HEAD,-2.5*k,y,-2.4*k,CHEST,-4.7,0,-5.6,2.8*k,1.55*k,a)
      for j=-1,1,2 do
        line(1.3,j*.35,3.5,.15,j*3,.1,.95,1.1,g)
        bond(s,HEAD,.3*k,y+j*2.75*k,-.2*k,CHEST,2.7,j*3.3,-3.4,1.2*k,.6*k,g)
      end
      return
    end
    -- A cloak or a blanket holds the ends of the hair.
    local short=(s.m.cape or s.m.shawl) and .5 or 1
    rope({node=HEAD,x=-2.7*k,y=y+1*k,z=-2*k,len=5.6*short,links=2,lift=.7,off=.36},{1.7*k,1.45*k,.6*k},a)
    rope({node=HEAD,x=-2.7*k,y=y-1*k,z=-2*k,len=5.2*short,links=2,lift=.7,off=.36},{1.7*k,1.4*k,.6*k},dark)
  elseif style=='tied' then
    lock(-3.2,0,.4,1,1,1,o.ribbon or 0xc83a4a)
    rope({node=HEAD,x=-3.9*k,y=y,z=.4*k,len=8,links=3,lift=1.2},{.9*k,1.55*k,1.25*k,.4*k},a)
  elseif style=='braids' then
    for j=-1,1,2 do
      line(-.2,j*2.7,.8,-.6,j*3,-1.6,1,.95)
      local n=tail{node=HEAD,x=-.5*k,y=y+j*3.1*k,z=-1.6*k,len=6.6,links=3,lift=.6}
      for i=0,2 do bond(s,n+i,0,0,-.2,n+i+1,0,0,.4,(1.15-i*.1)*k,(1-i*.12)*k,i%2==0 and b or a) end
      bond(s,n+3,0,0,0,n+3,0,0,-1,.7*k,.35*k,o.ribbon or 0xc83a4a)
    end
  elseif style=='curls' then
    if open then for i=0,4 do local v=(i-2)*.72 lock(.2+cos(v)*1.7,sin(v)*2.6,3-abs(i-2)*.35,1.3,1.35,1.25,i%2==0 and a or b) end end
    for j=-1,1,2 do lock(-.6,j*3,.1,1.45,1.15,1.5,j>0 and a or b) lock(-2.2,j*2.2,-1.5,1.5,1.4,1.5,j>0 and b or dark) end
    lock(-3,0,.2,1.4,1.8,1.7)
  elseif style=='topknot' then
    lock(-2.3,0,-.4,1.3,2.5,1.3,dark)
    if open then lock(-1.3,0,4,1,1,.7,o.ribbon or 0xc83a4a) lock(-1.7,0,5.2,1.55,1.5,1.4,b) else lock(-3.6,0,-.6,1.4,1.5,1.4,b) end
  end
end
local function beard(o,y)
  local kind=o.whiskers or o.beard and 'full'
  local col=o.beard or o.hair
  if not col or not kind or kind=='none' then return end
  local k=s.m.brow
  local a,b=strand(col),strand(light(col,.16))
  local function lock(x,j,z,p,q,h,c) egg(s,x*k,y+j*k,z*k,p*k,q*k,h*k,c or a) end
  local function line(x,j,z,u,v,w,p,q,c) limb(s,x*k,y+j*k,z*k,u*k,y+v*k,w*k,p*k,q*k,c or a) end
  s.node=HEAD
  -- Short hair lets the skin show through.
  if kind=='stubble' then lock(.72,0,-1.6,1.95,2.3,1.35,mix(o.skin or 0xe0a878,col%16777216,.32)) return end
  if kind~='moustache' then
    lock(1.2,0,-2.2,1.65,2.15,2)
    for j=-1,1,2 do line(.3,j*2.35,-.2,1.3,j*1.7,-1.9,.6,.8) end
  end
  for j=-1,1,2 do line(2.75,j*.3,-1,2.3,j*(kind=='moustache' and 2.2 or 1.6),kind=='moustache' and -1.9 or -1.6,.55,.35,b) end
  if kind=='braided' then
    bond(s,HEAD,1.9*k,y,-3.4*k,HEAD,2.1*k,y,-6*k,1.05*k,.7*k,b)
    ball(s,2.1*k,y,-6.2*k,.8*k,gold)
    bond(s,HEAD,2.1*k,y,-6.6*k,HEAD,2*k,y,-7.8*k,.6*k,.3*k,a)
  end
end

-- The pieces of a figure ---------------------------------------------------------------
-- Return the clothes of a look: a row for each part, and the colours of the body below them.
local none={}
local function colour(row,o,name) return o[name..'c'] or row.c,o[name..'f'] or row.f end
function C.suit(o)
  local t={}
  for part,name in pairs(C.option) do t[part]=o[name] and forms[part][o[name]] or nil end
  if not next(t) and not o.alone then return none end
  -- A long dress hides a skirt below it. A piece with a waist brings its own belt.
  if t.body and t.body.long then t.shins=nil end
  t.covered=t.body and t.body.long or t.shins and t.shins.long
  t.belt=t.body or t.over or t.shins
  for _,part in ipairs{'shins','feet','hands','body'} do
    local row=t[part]
    if row and row.base then
      local a,b=colour(row,o,part=='body' and 'armor' or part)
      for k,v in pairs(row.base(a,b,o)) do t[k]=v end
    end
  end
  -- The neck of a piece without a person is a dark hole.
  if o.alone then t.neck=shade(t.shirt or o.shirt or o.robe or linen,.62)%16777216 end
  return t
end
-- An icon shows one piece without the person. Each row holds
--   turn       the direction of the view in degrees. 0 is the front.
--   keep       the nodes of the body that stay, because the piece covers them. The other shapes of the body go away.
--   wide       how far the sleeves hang to the sides
local trunk={[HIP]=true,[GUT]=true,[CHEST]=true,[ARM]=true,[ARM+1]=true}
local sleeves={[HIP]=true,[GUT]=true,[CHEST]=true,[ARM]=true,[ARM+1]=true,[FORE]=true,[FORE+1]=true,[HAND]=true,[HAND+1]=true}
local stands={body={turn=16,keep=trunk,wide=.55},shins={turn=22,keep={[HIP]=true}},over={turn=22,keep={}},hands={turn=0,keep={}},
  feet={turn=40,keep={[FOOT]=true,[FOOT+1]=true}},mantle={turn=150,keep={}},head={turn=30,keep={}}}
C.stands=stands
local function strip(rec,keep)
  for _,q in ipairs{{rec.limbs,9,10},{rec.eggs,7,7},{rec.faces,11,13},{rec.dots,7,7}} do
    local l,n=q[1],0
    for i=1,#l do
      local p=l[i]
      l[i]=nil
      -- A shape on a hand alone is the hand.
      local ok=p[q[2]]<HAND
      for k=q[2],q[3] do ok=ok and keep[p[k]] end
      if ok then n=n+1 l[n]=p end
    end
  end
end
-- Record the clothes, the hat and the hair of a figure. buildHuman calls it once, after the body and the armour.
-- closed is true for a helm that hides the face.
function C.wear(rec,o,t,closed)
  s=rec
  local m=s.m
  -- The size of the head against the head of a person.
  m.brow=(o.head or 1)*(m.human and 1 or 1.2)
  local function piece(part)
    local row=t[part]
    if not row then return end
    layer=part
    local name=part=='body' and 'armor' or part=='head' and 'helm' or part
    c,f=colour(row,o,name)
    if not f then f=shade(c,.3) end
    e,d=light(c,.22),shade(c,.24)
    pen.s,pen.c,pen.f,pen.e,pen.d=s,c,f,e,d
    if o.alone and row.icon then row.icon(pen) else row.draw(pen) end
  end
  if o.alone then
    local row=t[o.alone]
    strip(rec,row and row.bare and none or o.alone=='body' and (t.fore or t.sleeve or o.shirt)~=o.skin and sleeves or stands[o.alone].keep)
  end
  m.hem,m.flaps,m.coat=t.over and t.over.hem or 0,t.over and t.over.flaps or 0,t.body and t.body.coat
  m.back=max(m.back or 0,t.over and t.over.back or 0)+(t.body and t.body.back or 0)
  piece('shins')
  if o.robe then layer='body' robe(o) end
  piece('body')
  piece('hands') piece('feet')
  if o.apron then layer='over' apron(o) end
  piece('over')
  if o.cloak then cloak(o) end
  piece('mantle')
  if not (o.alone or closed) then for _,y in ipairs(o.twin and {-4.4,4.4} or {0}) do hair(o,y) beard(o,y) end end
  piece('head')
end

-- Movement -----------------------------------------------------------------------------
-- Return the place of a node, or of a point on it, in the axes of ROOT. I is one through the square of the size.
local I=1
local function at(n,x,y,z)
  local q=N+n*12
  local a,b,c=q[3]-N[3],q[7]-N[7],q[11]-N[11]
  if x then a,b,c=a+q[0]*x+q[1]*y+q[2]*z,b+q[4]*x+q[5]*y+q[6]*z,c+q[8]*x+q[9]*y+q[10]*z end
  return (N[0]*a+N[4]*b+N[8]*c)*I,(N[1]*a+N[5]*b+N[9]*c)*I,(N[2]*a+N[6]*b+N[10]*c)*I
end
-- Return the direction of an axis of a node: 0 is forward, 1 is to the left and 2 is up.
local function way(n,i)
  local q=N+n*12+i
  local a,b,c=q[0],q[4],q[8]
  return (N[0]*a+N[4]*b+N[8]*c)*I,(N[1]*a+N[5]*b+N[9]*c)*I,(N[2]*a+N[6]*b+N[10]*c)*I
end
-- What the air does with the cloth in this pose. flow is the air of the way ahead, and swing is the lag in a turn.
-- gust is the strength of the wind, and gx and gy are its direction. flap is the phase of its waves.
local flow,swing,gust,gx,gy,flap=0,0,0,0,0,0
local tuck=0               -- 1 in the middle of a dodge roll. The cloth then lies close to the body.
local function ground(v,low) return v>low and v or low end

-- back holds the skirt below a cloak, from the waist down. Each ring has 5 numbers: its place behind the body, its height,
-- the half of its width, and its middle.
local back={n=0}
local function level(i,x,z,w,mx,my) back[i+1],back[i+2],back[i+3],back[i+4],back[i+5],back.n=x,z,w,mx,my,i+5 end
-- The rings of a skirt follow the legs. A ring between two joints lies on the line from one to the other.
-- Return how far a leg reaches behind the cloth of a ring at the height h, and how far its foot lifts that cloth. x1 z1 is the knee,
-- x2 z2 is the foot, and rest is the place of the cloth without the leg. more is 1 for a ring with cloth below it. Such a ring also
-- gives way to a foot below it, because the cloth between two rings is straight.
local function heel(h,more,rest,x1,z1,x2,z2)
  local u=z2>=z1 and 1 or max(0,min(1,(z1-h)/(z1-z2)))
  local foot,d=rest-x2+2.9,z2+1-h
  local far=max(h<z1+2 and rest-x1-(x2-x1)*u+2.7 or 0,more*foot*max(0,1-max(0,-d-1)/9))*(1-min(1,max(0,d-3)/7))
  if far<=0 then return 0,0 end
  return far,max(0,d)*max(0,min(1,(8-d)/4))*max(0,min(1,foot*.4))
end
-- Return how far the cloth of a closed skirt gives way to a knee in front. rest is the place of the cloth without the leg, and top is the
-- height of the waist. first is true for the row that hangs from the waist: below the knee it reaches farther, because the cloth from the
-- waist to it is straight. Lower rows hang down from the knee.
local function knee(h,first,rest,top,x1,z1,x2,z2)
  local far=x1+3.1
  if h>=z1 then far=far-max(0,h-z1-2)
  elseif first then far=3.9+(far-3.9)*min(1.8,(top-h)/max(1,top-z1))
  else far=max(far-.35*max(0,z1-h-3),x1+(x2-x1)*min(1,(z1-h)/max(.1,z1-z2))+2.2) end
  return max(0,far-rest)
end
local function rings(m,p)
  local ride=p.ride
  local hx,hy,hz=at(HIP)
  local ax1,ay1,az1=at(SHIN) local ax2,ay2,az2=at(FOOT)
  local bx1,by1,bz1=at(SHIN+1) local bx2,by2,bz2=at(FOOT+1)
  local slow=TAU*p.time
  local spread=max(0,m.hip-hz)*.22
  back.n=0
  if m.cape then level(0,hx-3.8,hz+1,3.9,hx,hy) end
  for _,g in ipairs(m.rings) do
    local v,r,n,side=g.v,g.r,g.n,g.side
    local u=v*2
    local lx,ly,lz,rx,ry,rz
    if u<=1 then
      lx,ly,lz,rx,ry,rz=hx+(ax1-hx)*u,hy+(ay1-hy)*u,hz+(az1-hz)*u,hx+(bx1-hx)*u,hy+(by1-hy)*u,hz+(bz1-hz)*u
    else
      u=u-1
      lx,ly,lz,rx,ry,rz=ax1+(ax2-ax1)*u,ay1+(ay2-ay1)*u,az1+(az2-az1)*u,bx1+(bx2-bx1)*u,by1+(by2-by1)*u,bz1+(bz2-bz1)*u
    end
    local k=v*v
    local open=g.open*v*(.12+.3*max(0,flow)+.2*gust)*side
    if ride then
      -- One half of the cloth lies over each leg, and its end lies on the back of the mount. It stays above the saddle, also when
      -- the rider leans forward for a blow.
      local x0,y0,z0=lx,abs(ly),lz
      if side<0 then x0,y0,z0=rx,abs(ry),rz end
      local sink=max(0,m.hip-.5-hz)
      for j=0,g.count do
        local X,Y=g[j*2+1],g[j*2+2]*side
        local w=X>0 and 1 or .96*(1+X)
        local wave=sin(flap-1.2*j)*(.1+.4*flow+.5*gust)*k
        spot(n+j,ROOT,w*x0+(1-w)*(hx-1.5-3.6*v)+X*r*.5-1.6*flow*k*(1-w*.6)+gx*gust*k,
          side*(w*y0+(1-w)*(2.6+4.2*v)+Y*r*.42+.6)+gy*gust*k+wave,
          w*(z0+2.3-1.6*v+sink*(1-v))+(1-w)*(hz+sink-.1-2.4*v)+(.8*flow+.6*gust)*k*(1-X)+wave*.6)
      end
    else
      local z0=hz+1.1-v*(hz-.8)
      local mid,b=hx+((lx+rx)*.5-hx)*.78,(lx-rx)*.5
      local wide=abs(b)*.5
      local ul,ur=max(0,lz-z0),max(0,rz-z0)
      local sl,sr=max(-1,min(1,(lx-hx)*.3)),max(-1,min(1,(rx-hx)*.3))
      local y0=hy*(1-v*.5)
      r=r+spread*v
      -- A foot that kicks up behind pushes the cloth outward.
      local rest=r+wide+3.75*max(0,flow)*k
      -- The right half uses the results of the left half, because both have the same rows.
      local o=g.other or g
      if o==g then
        g.kl,g.tl=heel(z0,g.more,mid-rest,ax1,az1,ax2,az2)
        g.kr,g.tr=heel(z0,g.more,mid-rest,bx1,bz1,bx2,bz2)
        if g.shut then
          local front,first=mid+r+wide-1.65*flow*k,v<=g.top
          g.ql,g.qr=knee(z0,first,front,hz+1.6,ax1,az1,ax2,az2),knee(z0,first,front,hz+1.6,bx1,bz1,bx2,bz2)
        end
      end
      local kl,kr,tl,tr,ql,qr,give=o.kl,o.kr,o.tl,o.tr,o.ql,o.qr,g.give
      local push=kl+kr+ql+qr>0
      for j=0,g.count do
        local X,Y=g[j*2+1],g[j*2+2]
        -- The front edges of an open coat move apart.
        if open~=0 then local w=open*(1+X) X,Y=X-Y*w,Y+X*w end
        -- part is 1 for the cloth on the left leg and 0 for the cloth on the right leg.
        local part=.5+.5*Y*(1.5-.5*Y*Y)
        local up=(X<0 and .75 or 1.2)*(part*ul*max(0,.2+.8*X*sl)+(1-part)*ur*max(0,.2+.8*X*sr))
        if tuck>0 then up=up+(max(up,part*ul+(1-part)*ur)-up)*tuck end
        -- lee is 1 on the side away from the wind.
        local lee=.5+.5*(gx*X+gy*Y)
        local wave=sin(flap-1.25*j*side+v*1.5)*(.1+.45*abs(flow)+.75*gust*lee)*k+.2*k*sin(slow+j*1.3)
        local back=X<0 and 1.25 or .55
        -- The ends of the ring are round, also when long steps stretch it.
        local far=X*(1.24-.24*abs(X))
        -- kick moves the cloth behind to a foot, and the cloth in front to a knee.
        local kick=0
        if push then
          local i=j*4
          kick=max(give[i+1]*kl,give[i+2]*kr)-max(give[i+3]*ql,give[i+4]*qr)
          up=max(up,give[i+1]*tl,give[i+2]*tr)
        end
        spot(n+j,ROOT,mid+(part*2-1)*b*.8+far*(r+wide+wave)-3*flow*k*back+gx*gust*3.4*k*lee-kick,
          y0+Y*(r+wave)+2.4*swing*k+gy*gust*3.4*k*lee,
          ground(z0+up+k*(1.5*abs(flow)*(X<0 and 1 or .3)+1.8*gust*lee)+wave*.5,1))
      end
      -- The last column of the left half is the seam behind the body. The cloak lies on it.
      if m.cape and side>0 and g.whole then
        local i=back.n
        local x,w=mid-rest-max(kl,kr),r+wide*.3
        local my=y0+2.4*swing*k+gy*gust*1.7*k
        -- Two rings at the same height count as one.
        if i>5 and back[i-3]<=z0+.5 then i=i-5 x,w=min(back[i+1],x),max(back[i+3],w) end
        level(i,x,z0,w,mid,my)
      end
    end
  end
end
-- Return the skirt at the height h: its place behind the body, the half of its width, and its middle.
local function behind(h)
  local i=0
  while i<back.n-5 and h<back[i+7] do i=i+5 end
  if i==back.n-5 or h>=back[2] then return back[i+1],back[i+3],back[i+4],back[i+5] end
  local u=(back[i+2]-h)/max(.1,back[i+2]-back[i+7])
  local v=1-u
  return back[i+1]*v+back[i+6]*u,back[i+3]*v+back[i+8]*u,back[i+4]*v+back[i+9]*u,back[i+5]*v+back[i+10]*u
end
-- The rows of a cloak hang from the shoulders and lie on a back that bends forward.
local function drape(m,p)
  local t=m.cape
  local rows,n=t.rows,t.n
  local ride,fall=p.ride,p.fall
  local cx,cy,cz=at(CHEST)
  local hx,hy,hz=at(HIP)
  local ux,uy,uz=way(CHEST,2)
  local lx,ly=way(CHEST,1)
  local mx,my=way(HIP,1)
  local T=m.sh-m.hip
  local air=flow+.3*(p.hit+p.follow)
  -- The wind from the front lifts the cloak like a run, and the wind from behind presses it to the back.
  local head=-(gx*my-gy*mx)*gust
  air=max(-.18,min(1.15,air+max(0,head)*.4))
  local press=max(0,-head)
  local side=(gx*mx+gy*my)*gust
  local drop=t.long*(1-.33*air*air)*(1-.36*tuck)
  local walk=2*TAU*p.step
  for i=1,#rows do
    local u=rows[i]
    local v=u*u
    local long=u*drop
    local on=min(long,T)
    local px,py,pz=cx,cy-uy*on,cz-long
    if ux>0 then px,pz=cx-ux*on,cz-uz*on-(long-on) end
    px=px+tuck*u*u*4
    -- The lower rows keep the direction of the hip, and they come late in a turn.
    local ax,ay=lx+(mx-lx)*u,ly+(my-ly)*u
    local bulge=sin(u*pi)
    local away=3.3+.9*min(1,u*4.5)+t.out+u+.5*bulge+(11.5*v+1.4*bulge)*air-1.1*press*u
    local wide=t.wide+t.flare*u*(1-.3*max(0,air))
    local bx,bw,bm,bn=0,0,0,0
    if back.n>0 and u>0 then
      -- The cloak lies on the skirt below it. A row takes the skirt from halfway to the next row, because the cloth between two
      -- rows is straight and the skirt is not.
      bx,bw,bm,bn=behind(pz-.5*drop*((rows[i+1] or u)-u))
      away,wide=max(away,(px-bx)+.8),max(wide,bw+.7)
      bw=bw+1
    end
    for j=0,4 do
      local q=1-j*.5
      local wave=sin(walk-4.6*u+j*1.5)*max(0,air)*1.5+sin(flap-3*u+j*1.35)*(.35+1.5*gust)
      local x=.3+(q*q)*(1.4*(1-u)+2.4*press*u)-away*t.X[j]+wave*u
      local y=wide*t.Y[j]+(side*5.5+3.2*swing)*v+wave*.3*u
      local z=1.7-q*q*1.2*(1-u)+bulge*2.2*max(0,air)+wave*.45*v+gust*v*(q*side>0 and 1.6 or .3)
      local X,Y,H=px+ay*x+ax*y,py-ax*x+ay*y,pz+z
      if bw>0 then
        -- Cloth that the wind or a turn moves to one side still stays outside of the skirt.
        local q=(Y-bn)/bw
        if q*q<1 then X=min(X,bm-(bm-bx+.8)*sqrt(1-q*q)) end
      end
      if ride and X<hx-1 and H<hz-2.2 and abs(Y-hy)<5 then
        -- The cloth lies on the back of the mount, and the rest of it reaches behind.
        X,H=X-(hz-2.2-H)*.6,hz-2.2
      end
      if fall>0 then X,Y=X*(1-fall)+max(X,hx-3.1)*fall,hy+(Y-hy)*(1+.35*fall*u) end
      spot(n+(i-1)*5+j,ROOT,X,Y,ground(H,1.2))
    end
  end
end
-- The hem of a blanket hangs around both arms. An elbow that moves takes the cloth with it.
local function hem(m,p)
  local t=m.shawl
  local n=t.n
  local mx,my=way(CHEST,1)
  local lx,ly=at(FORE) local rx,ry=at(FORE+1)
  local walk=TAU*2*p.step
  for i=0,7 do
    local a=(i-.5)*TAU/8
    local X,Y=cos(a),sin(a)
    local x,y,z=at(CHEST,X*t.x,Y*t.y,.9)
    local ex,ey=lx,ly
    if Y<0 then ex,ey=rx,ry end
    -- out is the way of the elbow to its side, measured from this point.
    local ax,ay=(ex-x)*my-(ey-y)*mx,((ex-x)*mx+(ey-y)*my)*(Y<0 and -1 or 1)
    local w=Y*Y
    x,y=x+my*ax*.55*w,y-mx*ax*.55*w
    local out=max(0,ay+1.9)*w*(Y<0 and -1 or 1)
    x,y=x+mx*out,y+my*out
    local lee=.5+.5*(gx*X+gy*Y)
    local wave=sin(walk+i*1.9)*p.pace*.35+sin(flap-1.3*i)*(.15+.8*gust*lee)
    spot(n+i,ROOT,x-2.6*flow*(X<0 and 1.2 or .5)+gx*gust*2.6*lee+X*wave,y+gy*gust*2.6*lee+1.6*swing+Y*wave,
      ground(z-t.long+max(0,ax*X)*.25+(1.4*max(0,flow)*(X<0 and 1 or .3)+2*gust*lee)+.4*wave,1.2))
  end
end
-- A tail hangs down from its point. The air of a run and the wind lift it.
local function hang(m,p)
  local walk=TAU*p.step
  for _,t in ipairs(m.tails) do
    local x,y,z=at(t.node,t.x,t.y,t.z)
    local n,links=t.n,t.links
    local lift=t.lift
    local back=max(-.3,min(1.3,(1.05*flow+.25*(p.hit+p.follow))*lift))
    local ex,ey=-back+gx*gust*.8*lift,gy*gust*.8*lift+swing*.55
    local ez=-1/(1+.8*(ex*ex+ey*ey))
    -- The first link leads the tail away from the body.
    if t.off and ex>-t.off then ex=ex-(t.off+ex)*.9 end
    local l=t.len/links/sqrt(ex*ex+ey*ey+ez*ez)
    spot(n,ROOT,x,y,z)
    for i=1,links do
      local u=i/links
      local wave=sin(walk-1.9*i+t.y)*p.pace*.55*u+sin(flap-1.4*i+t.y)*(.12+.8*gust+.35*abs(flow))*u
      x,y,z=x+ex*l*(.55+.45*u),y+ey*l*(.55+.45*u)+wave*.8,ground(z+ez*l,.9)
      spot(n+i,ROOT,x+wave*.4,y,z)
    end
  end
end
-- Call this after the pose placed the body.
function C.move(rec,p)
  local m=rec.m
  if not m.loose then return end
  I=1/max(1e-9,N[0]*N[0]+N[4]*N[4]+N[8]*N[8])
  local ride=p.ride
  tuck=not ride and p.roll>0 and p.roll<1 and min(1,7*p.roll,5*(1-p.roll)) or 0
  local run=min(1,p.run)
  -- motion.lua gives the cloth its lag. A pose without it moves as in a steady walk.
  flow=(p.flow or (ride and p.pace*(.35+.55*min(1,p.run*.6)) or p.pace*(1-p.fall)*(.28+.72*run)))*(1-tuck)+.1*tuck
  swing=p.swing or 0
  gust=(p.gust or 0)*(1-p.fall)
  flap=TAU*(p.flap or p.time)
  -- The wind of a scene blows to the left side of the picture.
  local l=sqrt(N[0]*N[0]+N[1]*N[1])
  if l>1e-6 and Rig.k>0 then gx,gy=-N[0]/l,-N[1]/l else gx,gy=0,0 end
  if m.rings then rings(m,p) else back.n=0 end
  if m.cape then drape(m,p) end
  if m.shawl then hem(m,p) end
  if m.tails then hang(m,p) end
  local q=m.feather
  if q then joint(q[1],HEAD,q[2],q[3],q[4],0,-.32*flow-.2*gust*gx+.1*sin(2*TAU*p.step)*p.pace+.05*sin(TAU*p.time),.12*sin(TAU*p.time+1)) end
end

-- A piece of cloth that lies on the ground, as a plan for M.look. The option alone names its part. Hats, shoes and gloves lie
-- as they are, and the other pieces lie folded. It falls from the height of a hand.
C.folded={
  build=function(rec,o)
    local m=rec.m
    local part=o.alone
    local name=C.option[part]
    local row=forms[part][o[name] or '']
    s=rec
    m.w,m.brow,m.human,m.arm=.88,1,true,6.3
    if row then c,f=colour(row,o,part=='body' and 'armor' or part=='head' and 'helm' or part) else c=o.robe or o.cloak or o.shirt f=o.trim end
    f=f or shade(c,.3)
    e,d=light(c,.22),shade(c,.24)
    pen.s,pen.c,pen.f,pen.e,pen.d=s,c,f,e,d
    m.part=part
    if row and part=='head' or part=='hands' or part=='feet' then (row.icon or row.draw)(pen) return end
    on(HIP)
    Rig.box(s,0,0,1,7,9,2,d) Rig.box(s,.2,.1,2.9,6.4,8.3,1.8,c)
    -- The second colour lies across the pile, and one corner hangs down.
    flat({3.45,1.6,3.95,3.45,2.9,3.95,-3,2.9,3.95,-3,1.6,3.95},f,.4)
    flat({3.9,-3.4,3,3.9,-1.2,3,3.9,-1.2,.9,3.9,-3.4,.9},e,.4) flat({3.9,-3.4,.9,3.9,-1.2,.9,3.9,-1.2,.2,3.9,-3.4,.2},f,.4)
  end,
  move=function(rec,p)
    local part,up=rec.m.part,1-p.fall
    if part=='head' then joint(HEAD,ROOT,0,0,13*up-1.4,0,-.12-.5*up,.1)
    elseif part=='hands' then joint(HIP,ROOT,0,0,1.6+13*up,.3,-pi/2+.2-.6*up,0)
    elseif part=='feet' then
      joint(HIP,ROOT,0,0,1+13*up,0,-.6*up,0)
      for i=0,1 do joint(FOOT+i,ROOT,i*-.8,2.3-4.6*i,2+13*up,.25-.5*i,-.6*up,0) spot(SHIN+i,FOOT+i,0,0,6.3) end
    else joint(HIP,ROOT,0,0,13*up,.2,-.4*up,0) end
    spot(CHEST,ROOT,0,0,8)
    C.move(rec,p)
  end,
}

-- Pictures -----------------------------------------------------------------------------
-- Draw the piece of one part alone, for an icon. o holds the options of a look with this piece, and size is the length of
-- its longer side in pixels. Return a surface with the piece in its middle, and the number of its shapes.
function C.picture(part,o,size)
  local S,M,Motion=require 'sculpt',require 'models',require 'motion'
  local row,form=stands[part],forms[part][o[C.option[part]] or '']
  -- The skin has the dark colour of the inner side.
  o.alone,o.skin=part,shade(form and part=='body' and (o.armorc or form.c) or o.shirt or linen,.55)%16777216
  local look=Rig.record(M.human,o)
  local m=look.m
  -- A cloak spreads its hem.
  if m.cape then m.cape.flare=m.cape.flare+1.6 end
  -- The compiler must not learn the pose code from these calls. See M.measure in models.lua.
  local compile=jit and jit.status()
  if compile then jit.off() end
  local e={x=0,y=0,fx=.7,fy=.7,def={}}
  look.size,look.leg,look.shapes=1,m.leg*13.6,look.count
  local pose=Motion.update(e,look,0,8).pose
  pose.gaze,pose.ride,pose.under=0,false,0
  -- The breath of the figure and the wind of a storm have no place in an icon.
  pose.time,pose.step,pose.flow,pose.swing,pose.gust,pose.flap=0,0,0,0,0,0
  local list=ffi.new('tk_shape[?]',max(1,look.count))
  local function lay(k)
    Rig.view(math.rad(form and form.turn or row.turn),k)
    look:move(pose)
    if row.wide then
      local L=m.arm
      for i=0,1 do
        local d=1-2*i
        local y=d*4.9*m.w
        aim(ARM+i,CHEST,0,y,-.6,.05,d*row.wide,-.8)
        aim(FORE+i,CHEST,.05*L,y+d*row.wide*L,-.6-.8*L,.3,d*row.wide*.7,-.85)
        spot(HAND+i,FORE+i,L*.8,0,0)
      end
    end
    return Rig.trace(look,list,0)
  end
  lay(1)
  local x0,y0,x1,y1=Rig.bounds()
  -- The outline takes one pixel on each side.
  local n=lay((size-2.5)/max(1e-6,x1-x0,y1-y0))
  if compile then jit.on() end
  x0,y0,x1,y1=Rig.bounds()
  local side=size+2
  local surface=S.new(side,side,floor(side/2-(x0+x1)/2+.5),floor(side/2-(y0+y1)/2+.5))
  S.clear(surface) S.face(surface,0)
  surface.density=2
  S.paint(surface,list,0,n) S.outline(surface)
  return surface,look.count
end
if jit then for _,q in ipairs{C.move,C.folded.move,rings,drape,hem,hang,at,way,C.picture} do jit.off(q) end end
return C
