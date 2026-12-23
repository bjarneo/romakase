-- The look of armour.
-- A form is the shape of one piece. The parts are body, head, hands, shins and feet, and hero.lua gives a form for each piece that the hero wears.
-- The numbers fit the body of the hero. On another body, the places and the sizes grow with its parts.
-- One unit is one pixel, so parts below half a unit get lost.
local ffi=require 'ffi'
local Rig=require 'rig'
local P={}
local sin,cos,pi,min,max,floor,sqrt,abs=math.sin,math.cos,math.pi,math.min,math.max,math.floor,math.sqrt,math.abs
local TAU=2*pi
local limb,ball,egg,tri,quad,dot,bond,streak=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond,Rig.streak
local spot,joint,aim,stretch,N,Z=Rig.spot,Rig.joint,Rig.aim,Rig.stretch,Rig.N,Rig.Z
-- A fin and a leaf are thin, so light shines through them and their dark side keeps the colour.
local thin=Rig.SHEEN
-- The nodes of the plan human in models.lua. A pair holds the left side first.
local ROOT,HIP,GUT,CHEST,HEAD,THIGH,SHIN,FOOT,ARM,FORE,HAND=0,1,2,3,4,6,8,10,12,14,16
-- CUISSE lies along each thigh, PLUME holds the 4 links of a plume, SASH is the lower end of a cloth in front of the legs,
-- and MOTE holds the 7 small things that move around a full set. No body plan uses these nodes.
local CUISSE,PLUME,SASH,MOTE=154,156,160,161
local ink,bone,steel,gold,hide,wrap=0x1a1026,0xf1e6c8,0xb9c4d6,0xf0b93a,0x4a2c20,0x8c5634

-- Mix two colours. A finish above the 24 bits of the first colour stays.
local function mix(a,b,v)
  local c=a-a%16777216
  for _,k in ipairs{65536,256,1} do local p,q=floor(a/k)%256,floor(b/k)%256 c=c+floor(p+(q-p)*v+.5)*k end
  return c
end

P.mix=mix

-- The pen ----------------------------------------------------------------------------
-- These locals hold the figure and the colours of the piece in work: the metal, its edge, its shadow, the second metal, the light and the cloth below.
local s,c,e,d,f,g,u
-- The scale of a place and of a radius on the node in work.
local sx,sy,sz,sr=1,1,1,1
local function on(n) s.node=n end
local function orb(x,y,z,a,b,h,col,glow) egg(s,x*sx,y*sy,z*sz,a*sx,b*sy,h*sz,col or c,glow) end
local function bar(x,y,z,i,j,k,a,b,col,glow) limb(s,x*sx,y*sy,z*sz,i*sx,j*sy,k*sz,a*sr,b*sr,col or c,glow) end
local function gem(x,y,z,r,col) ball(s,x*sx,y*sy,z*sz,r*sr,col or g,true) end
local function stud(x,y,z,col,w,h,bias) dot(s,x*sx,y*sy,z*sz,col or e,bias or 1.5,w or 1,h or 1) end
-- A flat plate with 3 or 4 corners.
local function flat(l,col,bias,glow)
  local function at(i) return {l[i]*sx,l[i+1]*sy,l[i+2]*sz} end
  if l[10] then quad(s,at(1),at(4),at(7),at(10),col or c,bias,glow) else tri(s,at(1),at(4),at(7),col or c,bias,glow) end
end
-- A leaf runs from its stem x,y,z to its point. a, b and h lead from its middle to one edge.
-- The edges lie lower than the line in the middle, so the light always shows two halves.
local function leaf(x,y,z,i,j,k,a,b,h,col,col2)
  col=col or c
  local p,q,r=x+(i-x)*.42,y+(j-y)*.42,z+(k-z)*.42
  local nx,ny,nz=(j-y)*h-(k-z)*b,(k-z)*a-(i-x)*h,(i-x)*b-(j-y)*a
  local l=.75/sqrt(nx*nx+ny*ny+nz*nz)
  if nx*p+ny*q+nz*r<0 then l=-l end
  p,q,r=p-nx*l,q-ny*l,r-nz*l
  flat({x,y,z,p+a,q+b,r+h,i,j,k},col,.3,thin) flat({x,y,z,p-a,q-b,r-h,i,j,k},col2 or mix(col,ink,.2),.3,thin)
end
-- Draw a thing on both sides. y is 1 on the left side and -1 on the right side, and i is the number of the limb.
local function pair(draw) draw(1,0) draw(-1,1) end
-- The surface of the trunk at the angle v, with 0 in front, and at the height z above the node CHEST. o is the distance from it.
local function skin(v,z,o)
  local k=sqrt(max(0,1-((z+1.9)/3.9)^2))
  return (max(3.6*k,2.7)+o)*cos(v),(max(4.7*k,3.2)+o)*sin(v)
end
-- A row of n scales up to the angle v on both sides of the middle. The middle is the front, or the back with the angle pi.
-- Each scale is a small dome, so the light shows its lower edge.
local function scales(z,n,v,col,b,h,middle)
  for i=0,n-1 do local a=(2*(i+.5)/n-1)*v+(middle or 0) local x,y=skin(a,z,-.1) orb(x,y,z,.95,b or 1.4,h or 1.55,col) end
end
-- A pack adds its own forms with P.form, inside its function for the models. Its draw function gets this table.
-- It also holds the figure s and the colours: the metal c, its edge e, its shadow d, the second metal f, the light g and the cloth u.
local pen={orb=orb,bar=bar,gem=gem,stud=stud,flat=flat,leaf=leaf,pair=pair,skin=skin,scales=scales,on=on,ball=ball,mix=mix,ink=ink,bone=bone,
  HIP=HIP,GUT=GUT,CHEST=CHEST,HEAD=HEAD,CUISSE=CUISSE,ARM=ARM,FORE=FORE,HAND=HAND,SHIN=SHIN,FOOT=FOOT,SASH=SASH}

-- Forms ------------------------------------------------------------------------------
-- P.form(part,name,draw,o) adds a form. A rider has many shapes, so a body has at most 47, a helm 18, hands 10, and the shins and the feet 16.
-- A body can have 14 more on the back, and it leaves them out below a cloak.
-- These options change a row:
--   c, e, f, g, u    Colours of its own: the metal, its edge, the second metal, the light and the cloth below.
--   shirt sleeve legs boots glove   The colours of the body below an armour.
--   hands shins      The forms for the hands and the legs of a person who wears no gauntlets or greaves with this armour. plain is the normal one.
--   open             A helm that shows the face. Each other helm hides the face and the hair.
--   aura             What moves around a person who wears the body, the helm, the hands and the shins of one name.
local forms={body={},head={},hands={},shins={},feet={},barding={}}
-- The options of a look have the names of the parts, except for two of them.
P.option={body='armor',head='helm',hands='hands',shins='shins',feet='feet',barding='barding'}
P.forms,P.order=forms,{body={},head={},hands={},shins={},feet={},barding={}}
function P.form(part,name,draw,o)
  o=o or {}
  o.name,o.draw=name,draw
  if not forms[part][name] then P.order[part][#P.order[part]+1]=name end
  forms[part][name]=o
end
local form=P.form
-- The pieces of a set share these colours.
local sets={
  warden={c=0xeef2ff,f=gold,g=0x9ae0ff,u=0x2b4a96},
  dusk={c=0x332e48,e=0x7d6cae,f=0x8a7ab0,g=0xa45cf4,u=0x1c1826},
  bale={c=0x8c2226,e=0x3c2e34,f=0x33272b,g=0xff8a2a,u=0x241a1e},
  rime={c=0x9cc8ea,e=0xdcf6ff,f=0x5a8ac8,g=0x7ae8ff,u=0x34507e},
  bone={c=0xe8dcb8,e=0xfff4d8,f=0xb8a482,g=0x8aff9a,u=0x2e2430},
  leafsteel={c=0xd4e2ea,f=0x4f9a4c,g=0xb8ff8a,u=0x2c4a34},
  firstfire={c=0x3a3640,e=0x7a7482,f=0xa8722e,g=0xff9a30,u=0x1e1a20},
  wyrmscale={c=0x2a56a8,e=0xc6e8f4,f=0x4a9ac8,u=0x1a2850},
}
P.sets=sets
-- Return the colours of a set with more fields.
local function of(name,more)
  local o={}
  for k,v in pairs(sets[name]) do o[k]=v end
  for k,v in pairs(more or {}) do o[k]=v end
  return o
end

-- Body -------------------------------------------------------------------------------
-- The breast of a cuirass: two plates that lean back, so that they catch the light.
local function breast(col,k)
  k=k or 1
  pair(function(y) bar(.8,y*1.6,.7,1.7,y*1.7,-1.9,1.9*k,2.35*k,col) end)
end
local function trunk(col) on(CHEST) orb(0,0,-1.9,3.4,4.6,3.8,col) end
-- The collar around the neck, with its edge.
local function collar(col,edge) orb(-.2,0,2.3,2.6,2.8,1.3,col) orb(-.1,0,1.5,3.1,3.5,.5,edge or f) end
-- The lower edge of the breast.
local function rim(col,r) pair(function(y) bar(3.6,y*.2,-4.1,1.5,y*3.8,-3.2,r or .36,.3,col or f) end) end
-- A belt with a buckle.
local function belt(col,metal)
  on(HIP) orb(0,0,2.2,3.15,3.6,.8,col or hide) bar(3.2,-.7,2.2,3.2,.7,2.2,.75,.75,metal or f) stud(3.7,-.2,2.5,ink,2,1,2)
end
-- The waist: plates that lie over each other below the breast.
local function waist(col,col2) on(GUT) orb(0,0,2.6,3,3.5,1,col2 or d) orb(0,0,1.2,2.9,3.3,.95,col) end
-- A skirt of plates below the belt.
local function skirt(col,col2) on(HIP) orb(0,0,.9,3.4,4.1,.95,col) orb(0,0,-.5,3.6,4.6,.95,col2) end
-- A tabard, a surcoat or an apron hangs over the plates of the thighs, and a cloak lies over the back. Nobody sees the plates below them.
local open={sash=true,waistsash=true}
local function draped() local q=s.o.over return q and not open[q] or false end
local function backed() local q=s.o.mantle return s.o.cloak or q and q~='scarf' or false end
-- A short cape and a poncho end at the belt, so the plates behind the thighs show below them.
local brief={scarf=true,shortcape=true,poncho=true}
local function trailed() local q=s.o.mantle return s.o.cloak or q and not brief[q] or false end
-- Two plates that hang from the belt and follow the thighs.
local function tassets(l,w,col,edge)
  if draped() then return end
  pair(function(y,i)
    on(CUISSE+i)
    bar(.6,y*.5,1.1,l,y*.9,1.5,w,w*.86,col)
    if edge then orb(l+.4,y*.9,1.2,.5,w*1.02,w*.8,edge) end
  end)
end
-- Two short plates cover the back of the thighs. A cloak hides them, and a rider sits on them.
local function culet(w,col,edge)
  if trailed() or s.o.mount then return end
  pair(function(y,i)
    on(CUISSE+i) bar(.8,y*.4,-1.3,2.7,y*.8,-1.5,w,w*.9,col)
    if edge then orb(3.7,y*.8,-1.4,.5,w*1.04,w*.84,edge) end
  end)
end
-- A shoulder in layers. The upper plate lies on the chest, and the lower one follows the arm. k is the size, and up the height.
local function shoulder(k,col,edge,low,up,glow)
  up=up or .8
  pair(function(y,i)
    on(CHEST) orb(-.1,y*4.8,up,3.1*k,3*k,2.3*k,col) orb(-.1,y*4.9,up-1.1*k,3.45*k,3.25*k,.5,edge,glow)
    on(ARM+i) orb(1.9,y*.4,0,1.5,2.5*k,2.5*k,low or col) orb(2.9,y*.4,0,.45,2.55*k,2.45*k,edge,glow)
  end)
end
-- The end of a sash hangs before the legs. Its two halves have two shades, so that it shows a fold.
local function sash(col,edge)
  s.m.sash=true
  on(HIP)
  local a,b,m={3.5,0,1.6,HIP},{0,0,0,SASH},mix(col,0xffffff,.16)
  for y=-1,1,2 do quad(s,a,{3.1,y*1.5,1.5,HIP},{-.5,y*1.6,.4,SASH},b,y<0 and col or m,.5) end
  tri(s,{-.5,-1.6,.4,SASH},{-.5,1.6,.4,SASH},{0,0,-1.6,SASH},edge,.6)
end
-- Strips of leather that hang from the belt.
local function strips(col,edge)
  on(HIP)
  if not draped() then for j=-2,2 do local y=j*1.65 bar(3.2-abs(j)*.45,y,.8,3.5-abs(j)*.4,y*1.12,-2.6+abs(j)*.3,.95,.8,j%2==0 and col or mix(col,ink,.2)) end
  for j=-1,1 do stud(4.3-abs(j)*.4,j*1.8-.2,-2.4,edge,1,1,2) end end
  if trailed() or s.o.mount then return end
  for j=-1,1 do bar(-3+abs(j)*.4,j*2.1,.8,-3.4+abs(j)*.4,j*2.3,-2.2,1.05,.9,j==0 and col or mix(col,ink,.2)) end
end

form('body','leather',function()
  trunk() collar(mix(c,ink,.25),e)
  -- A seam with laces closes the front, and a strap runs over it.
  bar(3.1,0,1.2,3.4,0,-4.4,.3,.3,ink) for j=0,2 do stud(3.5,-.4,.2-j*1.5,e,2,1,2) end
  bar(2.2,3.4,1.2,3.5,-1.6,-3.8,.62,.62,hide) stud(3.4,.9,-1.4,f,2,2,2.5)
  pair(function(y) bar(2.1,y*3.4,-.4,1.8,y*3.1,-4.4,.3,.3,mix(c,ink,.4)) end)
  belt() strips(c,f)
  on(HIP) orb(1.1,-3.5,.9,1.4,1.1,1.6,mix(c,ink,.15)) stud(2.1,-4.1,1.2,f,1,1,2)
  pair(function(y,i)
    on(CHEST) orb(-.1,y*4.7,.5,2.7,2.7,1.9) orb(-.1,y*4.8,-.4,3,2.9,.45,e)
    on(ARM+i) orb(1.7,y*.3,0,1.2,2.2,2.2,mix(c,ink,.22))
  end)
end,{c=0x9a6438,e=0xd0a068,shirt=0x7a4c2c,legs=0x4a4238,boots=0x4a3222,glove=0x5a3a24,hands='soft',shins='soft'})

form('body','studded',function()
  trunk() collar(mix(c,ink,.25),e)
  -- Three rows of studs on each side of the seam.
  bar(3.1,0,1.2,3.4,0,-4.4,.3,.3,ink)
  for j=0,2 do for k=-3,3,2 do local x,y=skin(k*.27,.5-j*1.75,.2) stud(x,y,.5-j*1.75,mix(e,c,.18),2,1,1.8) end end
  pair(function(y) bar(2,y*3.3,1.6,2.3,y*3,-4.2,.5,.5,hide) stud(2.6,y*3.1,-.6,f,2,2,2.5) end)
  belt() strips(c,e)
  pair(function(y,i)
    on(CHEST) orb(-.1,y*4.8,.7,3,2.9,2.1) orb(-.1,y*4.9,-.4,3.3,3.1,.5,hide)
    stud(1.5,y*4.4,2.2,e,2,2,2) stud(1.2,y*6.4,1.5,e,2,2,2) stud(-1.6,y*5.6,2,e,2,2,2)
    on(ARM+i) orb(1.9,y*.4,0,1.5,2.4,2.4) orb(2.9,y*.4,0,.45,2.45,2.4,hide)
  end)
end,{c=0x74503a,e=0xdfe4ee,shirt=0x54382a,legs=0x3e362e,boots=0x3e2a1e,glove=0x4a3020,hands='soft',shins='soft'})

-- Mail with wide rings: bands in two shades.
form('body','ringmail',function()
  on(CHEST)
  for i=0,5 do local z=1.7-i*1.25 local k=sqrt(max(.42,1-((z+1.6)/4.6)^2)) orb(0,0,z,3.65*k,4.85*k,.95,i%2==0 and c or d) end
  for j=0,3 do local v=(j-1.5)*.5 local x,y=skin(v,-.4-j%2*2.4,.3) stud(x,y,-.4-j%2*2.4,e,2,1,2) end
  orb(-.2,0,2.2,2.7,3,1.3,wrap) orb(-.1,0,1.5,3.2,3.7,.5,hide)
  bar(2.2,3.2,1.4,3.5,-1.8,-3.8,.62,.62,hide) stud(3.4,.7,-1.4,f,2,2,2.5)
  belt()
  on(HIP) for i=0,2 do orb(0,0,.9-i*1.05,3.3+i*.12,3.9+i*.3,.85,i%2==0 and d or c) end
  pair(function(y,i)
    on(CHEST) orb(-.1,y*4.7,.5,2.7,2.7,1.9,wrap) orb(-.1,y*4.8,-.4,3,2.9,.45,hide) stud(1.4,y*5.2,1.8,f,2,2,2)
    on(ARM+i) orb(1.6,y*.2,0,.7,2.15,2.15) orb(2.7,y*.2,0,.7,2.1,2.1,d)
  end)
end,{shirt=0x5a6274,sleeve=false,legs=0x4a4238,boots=0x4a3222,glove=0x5a3a24,hands='soft',shins='soft'})

-- Fine mail: each dome is a group of rings. A mantle of mail covers the shoulders.
form('body','chainmail',function()
  trunk(d)
  scales(.3,5,1.35,nil,1.05,1.1) scales(-1,6,1.55,nil,1.05,1.1) scales(-2.3,5,1.35,nil,1.05,1.1) scales(-3.6,4,1.2,nil,1.05,1.1)
  orb(0,0,1.9,3.1,4,1.1) orb(0,0,1.1,3.6,4.9,.6,d) orb(-.2,0,2.8,2.5,2.7,1.2)
  belt()
  on(HIP) for i=0,3 do orb(0,0,1-i*1.05,3.3+i*.14,3.9+i*.34,.85,i%2==0 and c or d) end
  pair(function(y,i)
    on(CHEST) orb(.1,y*5,.9,2.6,2.5,1.8) orb(.1,y*5,.1,2.85,2.75,.45,f)
    on(ARM+i) for j=0,2 do orb(1.6+j*1.1,y*.2,0,.75,2.2-j*.06,2.2-j*.06,j%2==0 and c or d) end
  end)
end,{shirt=0x5a6274,sleeve=0x4e5566,legs=0x4e5566,boots=0x4a3222,glove=0x5a3a24,hands='soft',shins='plain'})

form('body','plate',function()
  trunk() breast() bar(3,0,1,3.7,0,-3,.34,.3,e) rim() collar()
  bar(-3.3,0,1,-3.2,0,-4.4,.5,.4,d)
  pair(function(y)
    bar(1.8,y*2.9,2.2,-1.8,y*2.9,2.6,.55,.5,e)
    bar(2.3,y*2.9,1.1,3.4,y*2.7,-.8,.42,.42,hide) stud(3.8,y*2.7,-.5,f,1.4,2,2.5)
  end)
  waist() skirt(c,mix(c,ink,.2)) belt()
  culet(1.9,c,f) tassets(4.2,1.9,c,f) pair(function(y,i) on(CUISSE+i) bar(1,y*.8,2.9,4,y*1,3,.28,.26,e) end)
  shoulder(1.04,c,f)
end,{shirt=0x4a4c5c,sleeve=0x545563,legs=0x3c3e4e,boots=0x4a3222,glove=0x60412c})

-- Ridges fan out over the breast, the waist is narrow, and each plate ends in a point.
form('body','fluted',function()
  trunk() breast(nil,1.04)
  bar(3,0,1.2,3.95,0,-3.6,.36,.32,e)
  pair(function(y) bar(2.8,y*1.9,1.2,3.7,y*.6,-3.4,.28,.26,e) bar(1.9,y*3.5,.4,3.1,y*1.4,-3.5,.28,.26,e) end)
  collar(nil,e) bar(-3.3,0,1,-3.2,0,-4.4,.5,.4,d)
  waist(c,d) on(HIP) orb(0,0,1,3.2,4,.8) orb(0,0,-.2,3.6,4.8,.8,mix(c,ink,.15)) orb(0,0,-1.4,3.9,5.3,.7)
  belt(nil,e) culet(1.9,c,e)
  pair(function(y,i)
    on(CUISSE+i) bar(.6,y*.5,1.1,4.6,y*.9,1.5,1.9,1.7) flat({4.2,y*-.9,2.6,4.2,y*2.8,2.2,7.8,y*1,1.9},c,.6) bar(1,y*.8,2.9,7.2,y*1,2.4,.28,.2,e)
    on(CHEST) orb(-.1,y*4.8,.9,3.2,3.1,2.4) orb(-.1,y*5,-.3,3.6,3.5,.5,e)
    for j=-1,1,2 do bar(j*1.2,y*3.4,3,j*2.2,y*7.2,1,.28,.24,e) end
    bar(-1,y*6.4,1.6,-1.6,y*9.6,3.6,1.15,.12)
    on(ARM+i) orb(1.7,y*.5,0,1.4,2.6,2.6,mix(c,ink,.2)) orb(3,y*.5,0,1.1,2.4,2.4)
  end)
end,{shirt=0x33364a,sleeve=0x3e4152,legs=0x33364a,boots=0x3a2a22,glove=0x3a3440})

form('body','warden',function()
  trunk() breast() collar() rim(f,.42)
  -- The crest on the chest is a star with wings.
  pair(function(y) flat({4.2,0,-.2,2.6,y*3.2,1.3,3.8,y*1.2,-1.7},f,.8) end)
  flat({4.2,-.8,-1.2,4.2,.8,-1.2,4.1,0,-3.6},f,.8) gem(4.2,0,-.8,.85)
  -- The back has the wings too.
  pair(function(y) flat({-4,0,-.9,-2.9,y*3.4,1.2,-3.7,y*1,-2.6},f,.8) end)
  waist(c,u) skirt(c,f) belt(u,f)
  culet(1.9,c,f) tassets(4.2,1.9,c,f) sash(u,f)
  shoulder(1.08,c,f,c,.9)
  pair(function(y) on(CHEST) for j=0,1 do bar(1.3-j*1.9,y*3.3,2.6,-.2-j*3,y*(6.5-j*.8),5.8-j*.5,.9,.16,f) end end)
end,of('warden',{shirt=0x24407e,sleeve=0x24407e,legs=0x233a70,boots=0x233a70,glove=0x2b4a96,aura='light'}))

form('body','dusk',function()
  trunk() breast()
  pair(function(y) bar(2.4,y*2.9,1.4,3.9,y*.1,-2.6,.36,.36,g,true) end)
  bar(-3.2,0,1.2,-3.5,0,-4.6,.34,.3,g,true) pair(function(y) bar(-3.4,0,-1.6,-2.2,y*3.2,1,.3,.26,e) end)
  rim(e,.4) collar(d,g) waist(c,u) skirt(c,d) belt(u,f) on(CHEST) gem(3.9,0,-3.1,.8)
  culet(1.9,c,e) tassets(5,1.8,c,e)
  shoulder(1.04,c,e,d)
  pair(function(y,i)
    -- Two blades rise from each shoulder, and one from the arm.
    on(CHEST) bar(.6,y*5.4,1.8,.2,y*9.2,5.8,1.25,.1) bar(-1.2,y*4.6,2.2,-2.4,y*7.2,6.8,1.15,.1) bar(1.2,y*5.2,2.2,.7,y*9,5.6,.34,.12,g,true)
    on(ARM+i) bar(2.4,y*2,0,1.2,y*5.2,0,.95,.1)
  end)
end,of('dusk',{shirt=0x1c1826,sleeve=0x231e30,legs=0x1e1a2a,boots=0x231e30,glove=0x231e30,aura='mist'}))

form('body','bale',function()
  trunk() breast()
  -- Cracks of fire run over the breast.
  bar(3.2,.3,.8,3.9,-.5,-1,.36,.36,g,true) bar(3.9,-.5,-1,3.9,.4,-3.4,.36,.28,g,true)
  pair(function(y) bar(3.8,-.4,-1.1,2.9,y*2.6,.1,.32,.22,g,true) end)
  bar(-3,-.6,1,-3.5,.4,-1.2,.34,.32,g,true) bar(-3.5,.4,-1.2,-3.2,-.4,-4,.32,.24,g,true)
  rim(e,.45) collar(e,e) waist(e,u) skirt(c,e) belt(u,e) gem(3.6,0,2.2,.7)
  culet(1.9,c,e) tassets(4.4,1.9,c,e)
  shoulder(1.1,c,e,e,.9)
  pair(function(y,i)
    on(CHEST)
    -- A great horn on each shoulder turns up, and a small one stands behind it.
    bar(-.2,y*6.2,1.8,-.2,y*9.4,3.1,1.4,1.1,f) bar(-.2,y*9.4,3.1,.2,y*10.2,6.8,1.1,.12,mix(f,bone,.3)) bar(-1.4,y*3.8,2.6,-2,y*4.8,5.8,1.05,.12,f)
    bar(1.8,y*3.2,2.3,2.2,y*6.4,1.5,.32,.26,g,true)
  end)
end,of('bale',{shirt=0x2c2024,sleeve=0x30242a,legs=0x2a2024,boots=0x2a2024,glove=0x30242a,aura='sparks'}))

form('body','rime',function()
  trunk() breast()
  bar(3,0,1,3.8,0,-3,.4,.3,g,true)
  pair(function(y) bar(3.8,y*.2,-1.6,2.3,y*3.1,.7,.32,.22,g,true) end)
  rim(e,.42) collar(c,e) waist(c,u) skirt(c,e) belt(u,e)
  culet(1.9,c,e) tassets(4.2,1.9,c,e)
  on(CHEST) for j=0,1 do bar(-2.8,0,1.4-j*2.6,-5.6,0,4-j*2.9,1.15,.1,e) end
  -- Icicles hang from the skirt.
  on(HIP) for j=-2,2 do bar(3.3-abs(j)*.5,j*1.7,-.9,3.5-abs(j)*.5,j*1.8,-4.2+abs(j)*.6,.8,.1,e) end
  shoulder(1.04,c,e)
  pair(function(y)
    on(CHEST)
    bar(.4,y*5.4,1.8,.9,y*8.4,6.8,1.4,.1,e) bar(-1.5,y*4.3,2.4,-2.4,y*5.9,8,1.3,.1,e) bar(-.4,y*6.4,1,-.8,y*10.4,3.6,1.15,.1,e)
  end)
end,of('rime',{shirt=0x34507e,sleeve=0x34507e,legs=0x2e4672,boots=0x34507e,glove=0x34507e,aura='frost'}))

form('body','bone',function()
  trunk(u)
  -- Ribs, a breast bone and a spine.
  for j=0,2 do pair(function(y)
    local z=.6-j*1.9
    bar(3.6-j*.05,y*.5,z-.6,2.6,y*3.1,z+.1,.72,.68) bar(2.6,y*3.1,z+.1,-.4,y*4.8-y*j*.3,z+.6,.68,.5)
  end) end
  bar(3.4,0,1.2,3.9,0,-4.4,.8,.5)
  if not backed() then bar(-3.5,0,1.4,-3.5,0,-4.4,.85,.7) end
  if not backed() then for j=0,1 do pair(function(y) bar(-3.4,y*.4,.6-j*2.2,-2.2,y*3.3,-.6-j*1.9,.62,.4) end) end end
  collar(u,c) on(GUT) orb(0,0,1.8,2.9,3.3,1.4,mix(u,c,.18))
  on(HIP) orb(0,0,.4,3.5,4.3,1.3,u) orb(0,0,2.2,3.15,3.6,.7,f)
  -- A small skull is the buckle.
  orb(3.4,0,2,1.1,1.5,1.4) stud(4.4,.8,2.3,ink,1,2,2) stud(4.4,-.6,2.3,ink,1,2,2)
  pair(function(y,i)
    on(CUISSE+i) bar(.6,y*.5,1.1,4.4,y*.9,1.5,1.8,1.6,u) bar(.8,y*.9,2.7,4.6,y*1,2.9,.62,.62)
    -- A skull lies on each shoulder and looks ahead.
    on(CHEST) orb(-.2,y*5,1.2,3,2.9,2.5) orb(1.6,y*5.1,-.7,1.6,1.9,1.2)
    orb(2.1,y*4.1,1.7,.85,.85,1,ink) orb(1.8,y*6.2,1.6,.85,.8,1,ink) stud(2.9,y*5.2,.5,ink,1,2,2) stud(2.9,y*5.1-.6,-.7,ink,3,1,2)
    on(ARM+i) orb(1.9,y*.4,0,1.3,2.3,2.3,mix(u,c,.18)) orb(2.9,y*.4,0,.5,2.4,2.4,f)
  end)
end,of('bone',{shirt=0x2e2430,sleeve=0x382c38,legs=0x2a222c,boots=0x382c38,glove=0x382c38,aura='dust'}))

-- A coat of scales on the chest, in rows of two shades.
local function coat(col,col2,edge)
  trunk(mix(col,ink,.5)) collar(mix(col,ink,.2),edge)
  scales(.5,4,1.25,col) scales(-1.1,5,1.5,col2) scales(-2.8,4,1.25,col) scales(-4.4,3,.95,col2)
  if not backed() then scales(.5,3,1,col,1.5,nil,pi) scales(-1.1,4,1.25,col2,nil,nil,pi) scales(-2.8,3,1,col,1.5,nil,pi) end
  on(GUT) orb(0,0,1.4,3,3.4,1.5,mix(col,ink,.35))
  -- A skirt covers the hip of a rider.
  if not (s.o.mount and (s.o.shins=='skirt' or s.o.shins=='kilt')) then on(HIP) orb(0,0,.4,3.5,4.3,1.3,mix(col,ink,.25)) end
end
form('body','drakescale',function()
  coat(c,mix(c,e,.3),e) belt(u,f)
  -- Spikes run down the back.
  if not backed() then on(CHEST) for j=0,2 do bar(-3,0,1.4-j*2.2,-5.2,0,2.4-j*2.3,.85,.12,f) end end
  culet(1.9,c,e) tassets(4.6,1.9,c,e)
  shoulder(1.05,c,e,mix(c,ink,.25))
  pair(function(y) on(CHEST) for j=0,1 do bar(1.3-j*2,y*(4.6+j*.5),2.6,.1-j*2.8,y*(6.8+j*.8),6-j*.7,1,.1,f) end end)
end,{c=0xc8382e,e=0xf08a3a,f=bone,u=0x4a2420,shirt=0x7a2624,sleeve=0x7a2624,legs=0x4a2224,boots=0x4a2224,glove=0x5a2a26})
form('body','wyrmscale',function()
  coat(c,mix(c,e,.2),e) belt(u,e)
  on(CHEST) flat({-2.6,0,2.4,-6.8,0,2.8,-3.4,0,-4.6},f,.2,thin)
  culet(1.9,c,e) tassets(4.6,1.9,c,e)
  shoulder(1.05,c,e,mix(c,ink,.3))
  pair(function(y,i)
    -- A fin with two spines stands on each shoulder.
    on(CHEST) flat({1.4,y*4.6,2.6,.4,y*9.2,6.6,-2.6,y*6.6,7.4},f,.2,thin)
    bar(1.3,y*4.8,2.4,.4,y*9.4,6.8,.75,.12,e) bar(-1.2,y*4.4,2.6,-2.7,y*6.8,7.8,.75,.12,e)
  end)
end,of('wyrmscale',{shirt=0x1c2e5c,sleeve=0x1c2e5c,legs=0x1a2850,boots=0x1a2850,glove=0x1c2e5c,aura='glitter'}))

form('body','leafsteel',function()
  trunk() breast() collar(c,f)
  -- Two leaves grow from the belt over the breast.
  pair(function(y) leaf(3.9,y*.3,-4.6,2.2,y*3.9,1.6,.5,y*1.3,-.9,f) end) gem(4.1,0,-1,.75)
  waist(c,u) skirt(mix(f,ink,.25),f) belt(u,c) culet(1.9,mix(f,ink,.2),c)
  pair(function(y,i)
    on(CUISSE+i) bar(.6,y*.5,1.1,3.6,y*.8,1.3,1.9,1.7) leaf(-.6,y*.9,2.9,8,y*1.5,2.6,0,2.2,0,f)
    -- Three leaves cover each shoulder.
    on(CHEST) orb(-.1,y*4.7,.6,2.9,2.8,2) orb(-.1,y*4.8,-.4,3.2,3,.45,f)
    leaf(1,y*2.8,3,4,y*7.6,-.9,-1.3,y*.9,.3,c,d) leaf(-1.4,y*2.8,3,-4.2,y*7.4,-.6,1.3,y*.9,.3,c,d) leaf(-.2,y*2.7,3.6,-.4,y*9.8,1.6,-1.7,0,.1,f)
    on(ARM+i) orb(1.9,y*.4,0,1.5,2.4,2.4,mix(f,ink,.2)) orb(3,y*.4,0,.5,2.4,2.4)
  end)
end,of('leafsteel',{shirt=0x2c4a34,sleeve=0x2c4a34,legs=0x2a4230,boots=0x4a3a26,glove=0x4a3a26,aura='leaves'}))

form('body','firstfire',function()
  trunk() breast(nil,1.05)
  -- The heart of the armour burns, and veins run from it.
  gem(3.8,0,-1,1.2,0xffe08a)
  pair(function(y)
    bar(3.9,y*.7,-.6,2.8,y*2.7,1,.36,.28,g,true) bar(3.9,y*.7,-1.6,2.5,y*3.2,-2.8,.36,.26,g,true)
  end)
  bar(3.9,0,-1.8,3.6,0,-4.6,.38,.28,g,true) bar(-3.1,0,.6,-3.4,0,-4.2,.4,.28,g,true) pair(function(y) bar(-3.4,0,-1,-2.3,y*3,1.2,.32,.24,g,true) end)
  collar(c,f) waist(c,g) skirt(c,d) belt(u,f)
  culet(1.9,c,f) tassets(4.8,2,c,f)
  shoulder(1.12,c,f,c,.9)
  pair(function(y,i)
    on(CUISSE+i) bar(1.2,y*.6,2.9,4.4,y*1.1,3.1,.3,.24,g,true)
    on(CHEST) bar(1.6,y*3.2,2.8,2.6,y*6.8,1.4,.34,.28,g,true) bar(-1,y*3.4,3.3,-.4,y*7.6,1.7,.34,.28,g,true)
    bar(.8,y*5.6,2.2,1,y*8.8,6.8,1.35,.12) bar(-1.4,y*4.6,2.6,-2.2,y*6.6,7.8,1.25,.12) bar(-1,y*7,1.6,-1.6,y*10.8,3.6,1.15,.12)
  end)
end,of('firstfire',{shirt=0x1e1a20,sleeve=0x242026,legs=0x1e1a20,boots=0x242026,glove=0x242026,aura='embers'}))

-- Head -------------------------------------------------------------------------------
-- A plume has 4 links and starts at the place x,z of the helm. len is its length, and up tells how far it rises.
local function plume(x,z,len,up,r,col)
  s.m.plume={x*sx,z*sz,len*sx,up*sx}
  local pale=mix(col,0xffffff,.2)
  bond(s,HEAD,x*sx,0,z*sz,PLUME,0,0,0,r*.75,r*1.15,col) bond(s,PLUME,0,0,0,PLUME+1,0,0,0,r*1.15,r*1.4,pale)
  bond(s,PLUME+1,0,0,0,PLUME+2,0,0,0,r*1.4,r*1.15,col) bond(s,PLUME+2,0,0,0,PLUME+3,0,0,0,r*1.15,r*.3,pale)
end
-- The dark opening of a helm with two eyes.
local function gap(col) orb(1.3,0,-.9,2.3,2.2,2.2,ink) for y=-1,1,2 do stud(3.2,y*1-.2,-.2,col or 0xf4e6c8,1,1,2) end end
form('head','helm',function()
  orb(-.2,0,.5,3.15,3.1,3.6) orb(-.3,0,1,3.7,.6,3.8,e) gap()
  pair(function(y) orb(.9,y*1.9,-1.4,2.2,1.25,2.2) end)
  orb(0,0,.6,3.45,3.4,.55,f)
  bar(3.5,0,.5,3.6,0,-1.6,.42,.35,f)
  orb(-1.4,0,-2.4,2.6,2.9,1)
end)
form('head','great',function()
  orb(-.1,0,.1,3.2,3.15,4.1) orb(-.1,0,2.8,3.2,3.15,.9)
  bar(3.25,0,3,3.35,0,-3,.4,.4,f)
  pair(function(y)
    bar(3.4,0,.75,.6,y*3.2,.75,.42,.38,f) bar(3.4,y*.6,-.05,2.2,y*2.4,-.05,.36,.3,ink)
    stud(2.8,y*1.1,-1.5,ink) stud(2.6,y*1.5,-2.2,ink)
  end)
  plume(-.6,3.4,6.8,4.4,1.05,s.o.plume or 0xc8303a)
end)
-- The visor is a long snout with a slit below the brow.
form('head','visored',function()
  orb(-.3,0,.5,3.15,3.05,3.6) orb(-.3,0,1,3.7,.6,3.8,e) orb(-1.3,0,-2.3,2.7,3,1.1)
  bar(1,0,-.6,5,0,-1.5,2.75,.7)
  pair(function(y)
    bar(3.4,y*.3,.7,1.6,y*2.7,.7,.42,.38,ink) bar(3.5,y*.2,1.4,1.4,y*3,1.4,.42,.38,f) stud(3.3,y*1.1,-1.3,ink)
    orb(-.1,y*3,.6,.9,.5,.9,f)
  end)
  plume(-2.2,2.6,5.4,2.6,1,s.o.plume or 0x3462c4)
end)
form('head','winged',function()
  orb(-.2,0,.6,3.15,3.1,3.5) gap() orb(0,0,.7,3.45,3.4,.6,f) bar(3.4,0,.9,3.6,0,-1.6,.5,.38,f)
  pair(function(y)
    orb(.9,y*1.9,-1.4,2.2,1.25,2.2)
    -- Three feathers on each side.
    bar(.4,y*3.2,1.2,-2.4,y*5.4,9,1.2,.35,0xf4f8ff) bar(-.3,y*3.3,1,-4.6,y*5.2,6.6,1.1,.35,0xc8d6ee) bar(-.8,y*3.2,.6,-5.6,y*4.8,4,1,.35,0xf4f8ff)
    orb(.3,y*3.2,1,1.1,.6,1.1,f)
  end)
end)
form('head','horned',function()
  orb(-.2,0,.6,3.15,3.1,3.5) orb(-.3,0,1,3.7,.6,3.7,f) gap() orb(0,0,.6,3.45,3.4,.6,f)
  pair(function(y)
    orb(.9,y*1.9,-1.4,2.2,1.25,2.2)
    bar(-.2,y*2.8,1.6,0,y*5.6,2.4,1.35,1.2,bone) bar(0,y*5.6,2.4,.8,y*7,5.4,1.2,.75,0xe0cfa4) bar(.8,y*7,5.4,2.2,y*6.6,8.6,.75,.1,bone)
  end)
  bar(3.5,0,.6,3.7,0,-1.6,.5,.4,f)
end)
form('head','warden',function()
  orb(-.2,0,.4,3.1,3,3.6) orb(.9,0,-.8,2.7,2.5,2.8) orb(-1.4,0,-2.4,2.6,2.9,1,f)
  bar(3.45,-1.7,.2,3.45,1.7,.2,.42,.42,ink) bar(3.65,0,1.4,3.4,0,-2.6,.38,.28,f)
  pair(function(y) bar(3.6,0,1,1.4,y*2.9,2,.45,.32,f) stud(2.7,y*1.2,-1.7,ink) end)
  -- A comb of gold carries a crest of blue hair.
  orb(-.4,0,.9,3.7,.6,3.8,f)
  for j=0,4 do local a=1.15+j*.5 bar(-.4+3*cos(a),0,.9+3.1*sin(a),-.9+5.3*cos(a+.12),0,1.2+5.7*sin(a+.12),1.1,1.35,j%2==0 and 0x2f58b8 or 0x5078cc) end
  gem(3.5,0,1.9,.8)
end,of 'warden')
form('head','dusk',function()
  orb(-.3,0,.4,3.1,2.95,3.6) bar(1.2,0,.4,3.1,0,-2,2.5,1.1) orb(-1.4,0,-2.4,2.6,2.9,1,d)
  pair(function(y)
    bar(3.7,y*.3,-.3,2.5,y*2.3,.8,.45,.34,g,true) bar(3.6,y*.1,.8,1.6,y*2.9,2.2,.6,.5,e)
    bar(-.4,y*2.6,1.4,-5,y*4.6,7,1.15,.12) bar(.1,y*2.9,1.8,-5.1,y*4.9,7.3,.34,.12,g,true)
  end)
  bar(2,0,3,-5,0,6.8,.95,.12,e)
end,of 'dusk')
form('head','bale',function()
  orb(-.3,0,.5,3.15,3.05,3.6) orb(1,0,-1,2.5,2.35,2.5,e) orb(-1.4,0,-2.4,2.7,3,1,e)
  bar(3.2,-1.3,-1.9,3.2,1.3,-1.9,.5,.5,g,true)
  pair(function(y)
    bar(3.5,y*.6,0,2.6,y*2.1,.8,.45,.32,g,true) bar(3.5,0,.9,1.4,y*3,2.1,.65,.5)
    stud(3.3,y*.7,-1.4,ink,1,3,2)
    bar(.2,y*2.6,2,.4,y*5.2,3.2,1.4,1.15,f) bar(.4,y*5.2,3.2,2,y*6.4,6,1.15,.75,mix(f,bone,.25)) bar(2,y*6.4,6,4.2,y*5.6,8.8,.75,.1,mix(f,bone,.5))
  end)
end,of 'bale')
form('head','rime',function()
  orb(-.2,0,.4,3.1,3,3.5) orb(1,0,-.8,2.6,2.4,2.7,mix(c,0xffffff,.4)) orb(0,0,1.3,3.4,3.35,.6,e)
  pair(function(y) bar(3.6,y*.5,-.1,2.7,y*2,.4,.42,.34,0x58dcff,true) end)
  -- A crown of ice, and a beard of icicles.
  for j=-2,2 do local a,l=j*.85,6.6-abs(j)*1.2 bar(2.7*cos(a),2.7*sin(a),1.4,3.6*cos(a)-.5,4*sin(a),2+l,1.3,.1,e) end
  for j=-1,1 do bar(2.9-abs(j)*.4,j*1.2,-2.2,3.2-abs(j)*.5,j*1.3,-5+abs(j),.8,.1,e) end
end,of 'rime')
form('head','bone',function()
  orb(-.6,0,.3,3.3,3.25,3.7,u) orb(-1.2,0,-2.4,3,3.2,1.2,u)
  orb(.6,0,1,3,2.8,2.7) orb(1.5,0,-1.4,1.9,1.9,1.5)
  pair(function(y) orb(3,y*1.2,.3,.8,.95,.9,ink) stud(3.7,y*1.1-.2,.3,g,1,1,2) end)
  stud(3.6,-.4,-.8,ink,1,2,2) for j=-1,1 do stud(3,j*.7-.2,-1.9,ink,1,2,2) end
  pair(function(y) bar(-.4,y*2.2,2.6,-2.6,y*4.6,7,1,.12,f) end)
end,of 'bone')
form('head','dragon',function()
  orb(-.4,0,.6,3.2,3.05,3.5) orb(1.2,0,-1.2,2.3,2.2,2,ink)
  -- The upper jaw of a drake covers the brow.
  bar(1.2,0,1.3,5.4,0,.5,2.4,1.15) bar(1,0,3.4,5.4,0,1.5,.4,.3,e)
  pair(function(y)
    bar(2.4,y*1.7,2.4,3.7,y*1.5,2,.5,.4,0xffd34a,true)
    bar(4.4,y*.9,-.2,4.6,y*.9,-1.6,.42,.1,bone) bar(3,y*1.6,-.2,3.1,y*1.6,-1.5,.42,.1,bone)
    bar(-.8,y*1.9,3,-4.4,y*3.8,6,1.15,.8,bone) bar(-4.4,y*3.8,6,-7,y*3.4,9.2,.8,.1,bone)
  end)
  for j=0,1 do bar(-1.2-j*1.6,0,3.7-j*1.2,-3.2-j*1.8,0,5-j*1.8,.8,.1,e) end
end,{c=0xc8382e,e=0xf08a3a,f=bone})
form('head','leafsteel',function()
  orb(-.3,0,.6,3.1,3.05,3.5) bar(-.8,0,2.4,-4.6,0,7.4,2.2,.12) gap(0xc8ffb0) orb(0,0,.7,3.4,3.35,.5,f) bar(3.4,0,.9,3.6,0,-1.6,.45,.32,f)
  pair(function(y)
    orb(.9,y*1.9,-1.4,2.2,1.25,2.2)
    -- Two long leaves on each side, one of them of steel.
    bar(.9,y*2.9,.9,-1.6,y*3.9,4.2,.6,1.5,f) bar(-1.6,y*3.9,4.2,-4.6,y*4.7,8.6,1.5,.1,mix(f,c,.25))
    bar(-.2,y*3.1,.2,-2.6,y*3.8,2.1,.6,1.2) bar(-2.6,y*3.8,2.1,-6.2,y*4.4,4.6,1.2,.1)
  end)
  gem(3.5,0,1.5,.7)
end,of 'leafsteel')
form('head','firstfire',function()
  orb(-.2,0,.4,3.2,3.1,3.7) orb(1,0,-.9,2.6,2.4,2.6) orb(-1.4,0,-2.4,2.7,3,1) orb(0,0,1.6,3.5,3.45,.55,f)
  bar(3.4,0,1,3.5,0,-3,.32,.28,g,true)
  pair(function(y) bar(3.6,y*.6,0,2.7,y*2.1,.6,.48,.36,0xffd86a,true) end)
  -- Fire stands between the points of a black crown.
  for j=-2,2 do local a,l=j*.75,5.2-abs(j)*.6 bar(2.9*cos(a),2.9*sin(a),1.8,4*cos(a)-.3,4*sin(a),2.4+l,1.1,.12) end
  s.m.crown=true
  for j=0,3 do local a=(j-1.5)*.75 bond(s,HEAD,2.4*cos(a)*sx,2.4*sin(a)*sx,2.4*sz,MOTE+j,0,0,0,1*sr,.12,j%2==0 and 0xffd86a or g,true) end
end,of 'firstfire')
form('head','wyrmscale',function()
  orb(-.3,0,.5,3.15,3.05,3.6) gap(0x9af0ff) orb(0,0,.9,3.4,3.35,.5,e) bar(3.4,0,1.2,3.7,0,-1.6,.5,.35,e)
  pair(function(y)
    orb(.8,y*2,-1.4,2.1,1.2,2.1)
    flat({.2,y*3,1.6,-1.6,y*6.6,6.6,-4.6,y*5.4,2.8},f,.2,thin) bar(.2,y*3,1.8,-1.6,y*6.8,7,.75,.12,e) bar(0,y*3,1,-4.8,y*5.6,2.9,.7,.12,e)
  end)
  -- A fin runs over the top.
  flat({2.4,0,3.2,-2,0,8,-4.6,0,3.4},f,.2,thin) bar(2.4,0,3,-2,0,8.2,.65,.14,e)
end,of 'wyrmscale')

-- Hands ------------------------------------------------------------------------------
-- The node FORE runs from the elbow to the wrist along x. The y axis points to the left side.
-- A gauntlet: a plate on the elbow, a cuff that opens toward the elbow, and a fist. more adds a thing on the outer side.
local function gauntlet(edge,elbow,more,glow)
  pair(function(y,i)
    on(FORE+i) orb(0,y*.2,0,1.9,2.1,2.1,elbow)
    bar(2.6,0,0,5.8,0,0,2.4,1.65) orb(2.5,0,0,.45,2.65,2.65,edge,glow)
    more(y)
    on(HAND+i) ball(s,0,0,0,2*sr,c)
  end)
end
form('hands','iron',function() gauntlet(f,nil,function(y) orb(0,y*1.9,0,1.1,.5,1.1,f) end) end)
form('hands','fluted',function() gauntlet(e,nil,function(y) bar(.2,y*1.6,0,-1.8,y*4.4,0,1.15,.12) end) end)
form('hands','warden',function() gauntlet(f,nil,function(y) bar(2.8,y*2,0,.2,y*3.8,0,.85,.12,f) end) end,of 'warden')
form('hands','dusk',function() gauntlet(e,d,function(y) bar(3.6,y*1.9,0,.4,y*4.6,0,.95,.12,g,true) end) end,of 'dusk')
form('hands','bale',function() gauntlet(e,e,function(y) bar(.2,y*1.6,0,-1.6,y*4.6,0,1.2,.12,f) end) end,of 'bale')
form('hands','rime',function() gauntlet(e,nil,function(y) bar(3.2,y*1.8,0,-.8,y*4.8,0,1.15,.1,e) end) end,of 'rime')
form('hands','bone',function()
  pair(function(y,i)
    on(FORE+i) bar(1.6,0,0,5.6,0,0,2,1.7,u) orb(0,y*.2,0,1.7,1.9,1.9) bar(1.6,y*1.6,.7,5.6,y*1.3,.6,.7,.7)
    on(HAND+i) ball(s,0,0,0,1.95*sr,u) stud(1.5,-.4,.6,c,2,2)
  end)
end,of 'bone')
form('hands','leafsteel',function() gauntlet(f,mix(f,ink,.2),function(y) flat({5,y*1.8,0,1.6,y*2.4,-1.5,-1.4,y*4.4,0},f,.4,thin) end) end,of 'leafsteel')
form('hands','firstfire',function() gauntlet(g,nil,function(y) bar(.2,y*1.7,0,-2,y*4.8,0,1.25,.12) end,true) end,of 'firstfire')
form('hands','wyrmscale',function() gauntlet(e,mix(c,ink,.3),function(y) bar(4.4,y*1.6,0,-.4,y*4.8,.4,.9,.12,e) end) end,of 'wyrmscale')
-- The simple hands of an armour, and gloves of leather with a cuff.
form('hands','plain',function()
  pair(function(_,i)
    on(FORE+i) bar(1.4,0,0,4.4,0,0,2.05,1.75) orb(1.3,0,0,.4,2.2,2.2,f)
    on(HAND+i) ball(s,0,0,0,1.9*sr,u)
  end)
end)
form('hands','soft',function()
  pair(function(_,i)
    on(FORE+i) bar(1.6,0,0,4.8,0,0,2.05,1.75,u) for j=0,1 do orb(2.4+j*1.6,0,0,.35,2.1-j*.12,2.1-j*.12,hide) end
    on(HAND+i) ball(s,0,0,0,1.85*sr,u)
  end)
end)

-- Legs -------------------------------------------------------------------------------
-- The node SHIN lies in the knee, and z runs up along the shin.
-- A greave: a plate on the knee, a shin plate with a ridge, and its upper edge. more adds a thing to the knee.
local function greave(edge,ridge,more,glow)
  pair(function(y,i)
    on(SHIN+i) orb(.5,0,.1,2.1,2.1,1.8)
    bar(.25,0,-1.4,0,0,-5.4,2.2,1.7) bar(2.4,0,-1.6,1.7,0,-5.2,.32,.26,ridge,glow) orb(.2,0,-1.3,2.4,2.35,.45,edge)
    more(y)
  end)
end
form('shins','iron',function() greave(f,e,function(y) orb(.5,y*1.9,.1,1.3,.5,1.4,f) end) end)
form('shins','fluted',function() greave(e,e,function() bar(1.6,0,.3,4.2,0,2.4,1.15,.12) end) end)
form('shins','warden',function() greave(f,f,function() bar(1.8,0,.2,2.8,0,3.4,1,.15,f) end) end,of 'warden')
form('shins','dusk',function() greave(e,g,function() bar(1.8,0,.2,3.8,0,3.4,1.1,.1) end,true) end,of 'dusk')
form('shins','bale',function() greave(e,g,function() bar(1.9,0,.2,4.4,0,2.2,1.1,.1,f) end,true) end,of 'bale')
form('shins','rime',function() greave(e,e,function() bar(1.8,0,.2,3.4,0,4,1.2,.1,e) end) end,of 'rime')
form('shins','bone',function()
  pair(function(_,i)
    on(SHIN+i) bar(.1,0,-1,0,0,-5.4,2,1.6,u) orb(.8,0,.2,1.9,1.9,1.7)
    bar(1.9,0,-1.6,1.5,0,-5.2,.7,.7)
  end)
end,of 'bone')
form('shins','leafsteel',function() greave(f,f,function() flat({2,-1.4,-.4,2,1.4,-.4,3.4,0,3.4},f,.5,thin) end) end,of 'leafsteel')
form('shins','firstfire',function() greave(f,g,function() bar(1.8,0,.3,3.8,0,3.4,1.15,.1) end,true) end,of 'firstfire')
form('shins','wyrmscale',function() greave(e,e,function() bar(1.8,0,.4,3.2,0,3.2,.95,.12,e) end) end,of 'wyrmscale')
form('shins','plain',function()
  pair(function(_,i) on(SHIN+i) orb(.4,0,.1,2.1,2.1,1.6) bar(.1,0,-1.4,0,0,-5.4,2,1.6) orb(.2,0,-1.3,2.2,2.2,.4,f) end)
end)
form('shins','soft',function()
  pair(function(_,i) on(SHIN+i) orb(.1,0,-.3,2.25,2.15,1.2,mix(u,wrap,.45)) bar(0,0,-.8,0,0,-5.4,1.95,1.6,u) orb(0,0,-2.9,2.1,2.05,.4,hide) end)
end)

-- Feet: a shoe of plates with a toe, and an edge around the ankle.
local function shoe(edge,x,z,col,sole)
  pair(function(_,i) on(FOOT+i) orb(1.1,0,-.3,2.8,1.75,1.55,sole) bar(2.6,0,-.7,x,0,z,1.15,.25,col or sole) orb(0,0,1,1.9,1.85,.45,edge) end)
end
form('feet','iron',function() shoe(f,4.6,-1.1) end)
form('feet','fluted',function() shoe(e,5.6,-1.1) end)
form('feet','warden',function() shoe(f,4.8,-1.1) end,of 'warden')
form('feet','dusk',function() shoe(e,5.6,-.3) end,of 'dusk')
form('feet','bale',function() shoe(e,5.4,.1,f) end,of 'bale')
form('feet','rime',function() shoe(e,5.6,-.6,e) end,of 'rime')
form('feet','bone',function() shoe(f,4.4,-1,nil,u) end,of 'bone')
form('feet','leafsteel',function() shoe(f,5.2,-.2) end,of 'leafsteel')
form('feet','firstfire',function() shoe(g,5.2,-.8) end,of 'firstfire')
form('feet','wyrmscale',function() shoe(e,5.2,-.8,e) end,of 'wyrmscale')
form('feet','plain',function() pair(function(_,i) on(FOOT+i) orb(1.1,0,-.4,2.7,1.7,1.5,u) orb(0,0,.9,1.9,1.8,.5) end) end)
form('feet','soft',function() pair(function(_,i) on(FOOT+i) orb(1.1,0,-.4,2.7,1.7,1.5,u) orb(0,0,.9,1.85,1.75,.6,mix(u,wrap,.45)) end) end)

-- What moves around a full set ------------------------------------------------------------
-- build records at most 8 shapes on the nodes from MOTE on, and move places them. A streak is a faint cloud without an edge.
local auras={}
P.auras=auras
-- A star on the brow flashes, and two lights rise from the crest.
auras.light={build=function()
  on(MOTE) limb(s,0,0,-2.6,0,0,2.6,.34,.34,0xffffff,true) limb(s,0,-2,0,0,2,0,.34,.34,0xd8f4ff,true)
  for i=1,2 do on(MOTE+i) ball(s,0,0,0,.5,0xfff2b0,true) end
end,move=function(p)
  local k=max(0,sin(TAU*p.time))^2
  spot(MOTE,HEAD,3.9,0,1.9) stretch(MOTE,k,k,k) Z[MOTE]=k>.04 and .6+.4*k or 0
  for i=1,2 do
    local v=(p.time+i*.5)%1
    spot(MOTE+i,HEAD,-1.5+2*cos(TAU*(v+i*.4)),3.2*sin(TAU*(v+i*.4)),5+5*v) Z[MOTE+i]=sin(pi*v)
  end
end}
-- A torn cape of dark mist hangs from the back and spreads around the legs.
auras.mist={build=function()
  for i=0,4 do streak(s,{-2.6,(i-2)*.8,0,CHEST,12},{0,0,0,MOTE+i,i%2==0 and 5 or 10},{0,0,0,MOTE+i+1,i%2==0 and 10 or 5},0x140a24) end
end,move=function(p)
  local flow=min(1,p.pace*(.35+.65*min(1,p.run)))
  for i=0,5 do
    -- The even places reach far, and the odd places lie between them.
    local a,far=(i-2.5)*.72,i%2
    local r=(far==0 and 12.5 or 8.5)+1.3*sin(TAU*(p.time+i*.37))
    spot(MOTE+i,HIP,-r*(.35+.5*cos(a))-6*flow*(1-far*.4),r*sin(a)*.95,(far==0 and -12 or -4)+5*flow+1.6*sin(TAU*(p.time+i*.21)))
  end
end}
-- Sparks rise from the shoulders.
auras.sparks={build=function() for i=0,3 do on(MOTE+i) ball(s,0,0,0,.55,i%2==0 and 0xffd05a or 0xff7a24,true) end end,move=function(p)
  for i=0,3 do
    local v=(p.time*1.5+i*.27)%1
    local y=i%2*2-1
    spot(MOTE+i,CHEST,-1+i*.7-3*v*min(1,p.pace),y*(5+2*sin(TAU*(v*.8+i*.3))),2+9*v) Z[MOTE+i]=1.15-v
  end
end}
-- Ice grows where a foot touched the ground, and melts behind the body. A roll and a jump leave none. Around a rider, two flakes fall.
auras.frost={build=function()
  for i=0,1 do
    on(MOTE+i) bar(.4,.7,0,1.1,1.5,4,1,.12,0xdcf6ff) bar(-1.2,-.9,0,-2.3,-1.8,2.9,.9,.12,0xb4e2fa)
    streak(s,{-3.6,.6,0,MOTE+i,12},{.4,2.6,0,MOTE+i,9},{3.4,-.4,0,MOTE+i,12},0xcdf0ff) streak(s,{-3.6,.6,0,MOTE+i,12},{3.4,-.4,0,MOTE+i,12},{-.8,-2.8,0,MOTE+i,9},0xcdf0ff)
  end
end,move=function(p,m)
  for i=0,1 do
    local y=1-2*i
    local v=(p.step+i*.5)%1
    if p.ride then
      v=(p.time+i*.5)%1
      spot(MOTE+i,HIP,-2,y*(6+sin(TAU*v)),4-12*v) stretch(MOTE+i,.4,.4,.4) Z[MOTE+i]=.5*sin(pi*v)
    else
      -- The ground moves back below a walker at the speed of the foot that stands.
      local gait,run=p.pace*(1-p.fall),min(1,p.run)
      local k=(max(0,min(1,.4+v*5,2*(1-v)))*gait+(1-gait)*(.85+.15*sin(TAU*(p.time+i*.5))))*(1-p.fall)
      spot(MOTE+i,ROOT,(6-(27+33*run)*v)*m.leg*gait-(1-gait)*y*2.6,y*(3.4+1.8*(1-gait)),.2)
      stretch(MOTE+i,k,k,k) Z[MOTE+i]=(p.roll>0 and p.roll<1 or (p.hop or 0)>0) and 0 or k
    end
  end
end}
-- Bone dust runs from the shoulders like sand, and each grain has a long faint tail. A step throws up a small cloud that stays behind.
auras.dust={build=function()
  for i=0,3 do streak(s,{-.5,-.5,0,MOTE+i,12},{.5,.5,0,MOTE+i,12},{0,0,7,MOTE+i,0},0xf4e8c8) end
  for i=4,5 do
    streak(s,{0,0,.4,MOTE+i,12},{1.8,1,4,MOTE+i,0},{-4.4,0,5.2,MOTE+i,0},0xf4e8c8)
    streak(s,{0,0,.4,MOTE+i,12},{-4.4,0,5.2,MOTE+i,0},{-6.4,-1,.4,MOTE+i,0},0xf4e8c8)
  end
end,move=function(p,m)
  local flow=p.pace*(.4+.6*min(1,p.run))
  local out=p.roll>0 and p.roll<1
  for i=0,3 do
    local v=(p.time+i*.25)%1
    -- The tail points to the place where the grain fell from.
    joint(MOTE+i,HIP,-2+i%3*2-12*v*flow,(i%2*2-1)*(6.6+i%3+1.8*v),12-25*v,0,.9*flow,0)
    local k=(.7+.6*sin(pi*v))*(1-p.fall) stretch(MOTE+i,k,k,k) Z[MOTE+i]=out and 0 or k
  end
  for i=0,1 do
    local v=(p.step+i*.5)%1
    local k=p.pace*(.7+1.6*v)*min(1,5*v,3*(1-v))*(1-p.fall)
    spot(MOTE+4+i,ROOT,(6-(27+33*min(1,p.run))*v)*m.leg,3.4-6.8*i,.2+2*v) stretch(MOTE+4+i,k,k,k)
    Z[MOTE+4+i]=(p.ride or out or (p.hop or 0)>0) and 0 or k
  end
end}
-- The scales are wet, so three small lights flash on them in turn.
auras.glitter={build=function() for i=0,2 do on(MOTE+i) limb(s,0,0,-1.5,0,0,1.5,.32,.32,0xffffff,true) end end,move=function(p)
  for i=0,2 do
    local k=max(0,sin(TAU*(p.time+i/3)))^3
    if i==0 then spot(MOTE,CHEST,.8,5.4,3.4) elseif i==1 then spot(MOTE+1,HEAD,1,-1.4,4.2) else spot(MOTE+2,CHEST,1.4,-6,3) end
    stretch(MOTE+i,k,k,k) Z[MOTE+i]=k>.05 and 1 or 0
  end
end}
-- Three leaves turn in the air and fall.
auras.leaves={build=function() for i=0,2 do on(MOTE+i) tri(s,{-2,0,0},{.3,1.5,.5},{2.2,0,0},i==1 and 0xc8ea7a or 0x72c25a,0,thin) end end,move=function(p)
  for i=0,2 do
    local v=(p.time*.5+i/3)%1
    joint(MOTE+i,HIP,5.5*cos(TAU*(v+i*.37)),7.5*sin(TAU*(v+i*.37)),14-26*v,TAU*(2*v+i*.2),1.1*sin(TAU*3*v),.8*cos(TAU*3*v)) Z[MOTE+i]=p.fall>0 and 0 or 1
  end
end}
-- The helm has the flames, and two sparks rise from them.
auras.embers={build=function() for i=4,5 do on(MOTE+i) ball(s,0,0,0,.5,0xffb040,true) end end,move=function(p)
  for i=4,5 do local v=(p.time*1.5+i*.5)%1 spot(MOTE+i,HEAD,-1-3*v,(i*2-9)*(1.6+sin(TAU*v)),6+7*v) Z[MOTE+i]=1.1-v end
end}

-- The pieces of a figure ---------------------------------------------------------------
-- Return the armour of a look: a row for each part, and the colours below it.
-- An option with a form that is not here belongs to another file, such as clothes.lua. That file draws the part then.
local none={}
function P.suit(o)
  local b=forms.body[o.armor]
  local t={body=b,head=forms.head[o.helm],hands=forms.hands[o.hands or b and (b.hands or 'plain')],shins=forms.shins[o.shins or b and (b.shins or 'plain')]}
  t.feet=forms.feet[o.feet or t.shins and t.shins.name]
  -- A robe covers the shins of a person on foot, and their plates would reach through the cloth.
  if o.robe and not o.mount then t.shins=nil end
  if b then t.shirt,t.legs,t.boots=b.shirt,b.legs,b.boots if b.sleeve~=false then t.sleeve=b.sleeve or b.shirt end end
  -- A full set shares one name.
  if b and b.aura and o.helm==o.armor and o.hands==o.armor and o.shins==o.armor then t.aura=auras[b.aura] end
  return next(t) and t or none
end
local function colours(row,metal,second)
  c=metal or row.c or steel
  e,d=row.e or mix(c,0xffffff,.65),mix(c,ink,.5)
  f,g,u=row.f or second or gold,row.g or 0x7af0ff,row.u or hide
  pen.s,pen.c,pen.e,pen.d,pen.f,pen.g,pen.u=s,c,e,d,f,g,u
end
-- The simple pieces of the people. A look names each one with its colour: chest, greave, bracer and pauldron.
local function pieces(o,m)
  local w,shirt,boots=m.w,o.shirt or 0x9a6a3c,o.boots or 0x4a3222
  local r=(o.bones and .95 or 1.75)*(o.arm or 1)
  if o.chest then
    on(GUT) for j=0,2 do egg(s,0,0,j*1.45,3.6*w,4.05*w,.95,j==0 and shirt or o.chest) end
    if o.greave then
      on(HIP) for j=0,3 do egg(s,0,0,-1.7+j*.92,3.4*w,(5.3-j*.2)*w,.82,j%2==0 and 0x4e505d or 0x83858c) end
      on(CHEST) for y=-1,1,2 do limb(s,2,y*3.4,.6,3.65,0,-4,.32,.27,0xd7a448) end
    end
  end
  if o.greave and not o.bones and (not o.robe or o.mount) then
    pair(function(_,i)
      on(SHIN+i) egg(s,.4,0,0,2,2.1,.65,0x53505a) ball(s,1.4,0,.3,1.4,o.greave)
      on(FOOT+i) egg(s,0,0,.7,1.95,1.85,.45,0x54331c)
    end)
  end
  if o.pauldron then
    on(CHEST)
    pair(function(y)
      egg(s,0,y*5.5*w,-2,3,2.7,1.2,o.pauldron) egg(s,0,y*5.4*w,-.6,3.25,3,.56,0x393441) egg(s,0,y*5.4*w,.35,3.1,2.9,2.1,o.pauldron)
      dot(s,1,y*7*w,.7,0xffefcb,1.5,2) dot(s,2.6,y*6.6*w,0,gold,1)
    end)
  end
  if o.bracer or o.pauldron then pair(function(_,i) on(FORE+i) limb(s,0,0,0,m.arm*.63,0,0,r*1.15,r*.95,o.bracer or boots) end) end
end
-- Record the armour of a figure. buildHuman calls it once, after the body.
function P.wear(rec,o,t)
  s=rec
  local m=s.m
  local b=t.body
  pieces(o,m)
  if t==none then return end
  m.suit=true
  if b then
    colours(b,o.armorc,o.armorf)
    local w=m.w/.88
    sx,sy,sz,sr=w,w,1,(w+1)/2
    m.cuisse,m.back=true,1.5*w
    b.draw(pen)
  end
  if t.hands then
    -- The simple hands have the colours of the armour.
    if t.hands.name==o.hands then colours(t.hands,o.handsc,o.handsf) else colours(b,o.armorc,o.armorf) u=b.glove or u end
    local k=o.arm or 1
    sx,sy,sz,sr=m.arm/6.25,k,k,k
    t.hands.draw(pen)
  end
  if t.shins then
    if t.shins.name==o.shins then colours(t.shins,o.shinsc,o.shinsf) else colours(b,o.armorc,o.armorf) u=b.boots or 0x4a3222 end
    sx,sy,sz,sr=1,1,m.shin/6.3,1
    t.shins.draw(pen)
  end
  if t.feet then
    if t.feet.name==o.feet then colours(t.feet,o.feetc,o.feetf) end
    sx,sy,sz,sr=1,1,1,1
    t.feet.draw(pen)
  end
  if t.head then
    colours(t.head,o.helmc,o.helmf)
    local k=(o.head or 1)*(m.human and 1 or 1.2)
    sx,sy,sz,sr=k,k,k,k
    on(HEAD)
    t.head.draw(pen)
  end
  sx,sy,sz,sr=1,1,1,1
  if t.aura then m.aura=t.aura t.aura.build() end
  if t.aura or m.crown then s.fine=true end
end

-- The armour of a steed ---------------------------------------------------------------
-- It has at most 40 shapes and a saddle of its own. The plates fit the shapes of the body that they cover, so each kind of beast can wear them.
-- All forms have the same plates. steel takes its metals from the options bardc and bardf, and each set has its own colours.
P.form('barding','steel',nil,{u=0x8a2430})
for _,name in ipairs{'warden','dusk','bale','rime','bone','leafsteel','firstfire','wyrmscale'} do P.form('barding',name,nil,of(name)) end
-- The boss, the ridge and the spike of these sets shine in the colour of their light.
for _,name in ipairs{'dusk','bale','rime','firstfire'} do forms.barding[name].shine=true end
function P.bard(rec,o)
  s=rec
  local m=s.m
  local TRUNK,RUMP,FRONT,NECK,SKULL,HAUNCH,REIN,STIRRUP=1,2,3,4,5,8,146,148
  local L,R=m.L,m.R
  local row=forms.barding[o.barding] or forms.barding.steel
  colours(row,o.bardc,o.bardf)
  local cloth,shine,glow=row.u or 0x8a2430,row.shine and g or f,row.shine
  sx,sy,sz,sr=1,1,1,1
  -- The largest egg of a node, the limb of the back, and the limb of the muzzle.
  local function bulk(n)
    local q
    for _,p in ipairs(s.eggs) do if p[7]==n and not (q and p[5]*p[6]<=q[5]*q[6]) then q=p end end
    if q then return q[1],q[3],q[4],q[5],q[6] end
    return 0,0,R*1.15,R*1.05,R*1.1
  end
  local wide,nose,drop=R,0,0
  for _,p in ipairs(s.limbs) do
    if p[9]==RUMP and p[10]==FRONT then wide=max(p[4],p[8])
    elseif p[9]==SKULL and p[10]==SKULL and p[2]==0 and p[6]==0 and p[7]<=0 and p[5]>nose then nose,drop=p[5],p[7] end
  end
  local top=wide*(o.back and 1.16 or 1)+((o.rump or 0)+(o.hump or 0)*.5)*.5
  local hr,nx,nz,nr=o.head or 3,o.neck or 4,o.neckz or 3,o.nr or R*.62
  -- The chest: a plate with an edge and a boss, and a plate on each shoulder.
  on(FRONT)
  local x,z,a,b,h=bulk(FRONT)
  orb(x+a*.24,0,z-h*.04,a*.94,b*1.08,h*.88) orb(x+a*.24,0,z-h*.5,a*.86,b*1.02,.55,f) gem(x+a*1.12,0,z,.95,shine)
  pair(function(y) orb(x-a*.1,y*b*.72,z+h*.22,a*.72,b*.48,h*.62) end)
  -- The croup: a plate with an edge, three bands over it, and a ridge.
  on(RUMP)
  x,z,a,b,h=bulk(RUMP)
  orb(x-a*.08,0,z+h*.04,a*1.06,b*1.1,h*.92,mix(c,ink,.24)) orb(x-a*.08,0,z-h*.36,a*1.06,b*1.1,.55,f)
  for j=0,2 do orb(x+a*(.44-.46*j),0,z+h*(.44-.08*j),a*.52,b*(1.14-.04*j),h*(.84-.07*j),j==1 and mix(c,ink,.2) or c) end
  orb(x-a*.06,0,z+h*.32,a*1.03,.45,h*.87,shine,glow)
  -- A plate on each haunch moves with the leg. It covers the thickest shape of the thigh.
  for n=HAUNCH,HAUNCH+1 do
    local q,r,round=nil,0,false
    for _,p in ipairs(s.limbs) do if p[9]==n and p[4]>r then q,r=p,p[4] end end
    for _,p in ipairs(s.eggs) do if p[7]==n and p[5]>r then q,r,round=p,p[5],true end end
    on(n)
    if round then orb(q[1],q[2],q[3],q[4]*1.12,r*1.14,q[6]*.94)
    elseif q and q[10]==n then local v=.72 bar(q[1],q[2],q[3],q[1]+(q[5]-q[1])*v,q[2]+(q[6]-q[2])*v,q[3]+(q[7]-q[3])*v,r*1.13,(r+(q[8]-r)*v)*1.13)
    elseif q then orb(q[1],q[2],q[3],r*1.2,r*1.16,r*1.4) end
  end
  -- The flanks and the cloth below the saddle.
  on(TRUNK)
  orb(-.6,0,top*.1,L*.56,wide+.75,top*.96,f) orb(-.6,0,top*.2,L*.44,wide+.95,top*.9,cloth)
  pair(function(y) orb(-.2,y*(wide+.2),-R*.22,L*.4,.85,R*.58) orb(-.2,y*(wide+.3),-R*.66,L*.38,.9,.45,f) end)
  -- A saddle for war, with a high rise behind the rider.
  orb(-.6,0,top-.1,2.9,R*.6,1.25,hide) orb(-3.5,0,top+.9,.75,R*.62,2) orb(2,0,top+.6,.7,R*.42,1.7) gem(2.2,0,top+2,.62,f)
  -- With the field tack, the stirrups hang on nodes that follow the feet of a rider, and the reins go to his hands.
  m.tack=true
  for i=0,1 do bond(s,TRUNK,.3,(1-2*i)*(wide+1),top*.4,STIRRUP+i,0,0,0,.34,.66,ink) end
  -- Plates over the neck, with a ridge.
  on(NECK)
  for j=0,3 do local v=.08+j*.25 orb(nx*v-.4,0,nz*v+nr*.34,nr*(1.3-.05*j),nr*(1.24-.05*j),nr*(1.12-.05*j),j%2==0 and c or mix(c,ink,.22)) end
  -- The head: a plate with a spike, plates on the cheeks, and a plume. A beast with a horn on its forehead has no spike.
  on(SKULL)
  bar(hr*.3,0,hr*.46,nose-hr*.12,0,drop+hr*.42,hr*.62,hr*.36) bar(hr*.5,0,hr*1.06,nose-hr*.1,0,drop+hr*.78,.4,.32,f)
  if not m.horned then bar(hr*.7,0,hr*.8,hr*1.5,0,hr*2.1,hr*.2,.1,shine,glow) end
  pair(function(y) orb(hr*.12,y*hr*.6,-hr*.2,hr*.6,hr*.34,hr*.56) end)
  bar(0,0,hr*1,-hr*.4,0,hr*2,.6,.95,cloth) bar(-hr*.4,0,hr*2,-hr*1.35,0,hr*1.6,.95,.3,mix(cloth,0xffffff,.2))
  -- The reins go around the plates of the neck.
  for i=0,1 do
    local y=1-2*i
    bond(s,SKULL,nose*.8,y*hr*.5,drop,NECK,nx*.34,y*nr*1.36,nz*.34+nr*.3,.34,.32,0x2c1a18)
    bond(s,NECK,nx*.34,y*nr*1.36,nz*.34+nr*.3,REIN+i,0,0,0,.32,.34,0x2c1a18)
  end
end

-- Movement -----------------------------------------------------------------------------
-- Lay the node n along a bone: x runs from the node a to the node b, and y stays close to the y axis of the node r.
local function along(n,a,b,r)
  local q,p,o,m=N+n*12,N+a*12,N+b*12,N+r*12
  local k=Rig.k
  local x1,x2,x3=o[3]-p[3],o[7]-p[7],o[11]-p[11]
  local l=1/max(1e-4,sqrt(x1*x1+x2*x2+x3*x3))
  x1,x2,x3=x1*l,x2*l,x3*l
  local y1,y2,y3=m[1],m[5],m[9]
  -- The axes of the picture turn the other way than the axes of the model.
  local z1,z2,z3=y2*x3-y3*x2,y3*x1-y1*x3,y1*x2-y2*x1
  l=k/max(1e-4,sqrt(z1*z1+z2*z2+z3*z3))
  z1,z2,z3=z1*l,z2*l,z3*l
  q[0],q[4],q[8]=x1*k,x2*k,x3*k
  q[1],q[5],q[9]=x2*z3-x3*z2,x3*z1-x1*z3,x1*z2-x2*z1
  q[2],q[6],q[10]=z1,z2,z3
  q[3],q[7],q[11]=p[3],p[7],p[11]
end
-- How far the knee i is in front of the hip, in units.
local function ahead(i)
  local q,a,b=N+HIP*12,N+(THIGH+i)*12,N+(SHIN+i)*12
  return ((b[3]-a[3])*q[0]+(b[7]-a[7])*q[4]+(b[11]-a[11])*q[8])/(Rig.k*Rig.k)
end
-- Call this after the pose placed the body.
function P.move(rec,p)
  local m=rec.m
  if m.cuisse then along(CUISSE,THIGH,SHIN,HIP) along(CUISSE+1,THIGH+1,SHIN+1,HIP) end
  if m.sash then
    -- The cloth hangs down and lies on the thigh that is in front.
    local x=max(0,ahead(0),ahead(1))
    spot(SASH,HIP,3.7+.66*x+.3*sin(TAU*p.time)+.9*p.pace*sin(2*TAU*p.step),.5*sin(TAU*p.step)*p.pace,-6.4+.06*x*x)
  end
  local h=m.plume
  if h then
    -- A plume rises from the helm and falls behind it. The air of a runner pulls it back.
    local flow=min(1,p.pace*(.25+.75*min(1,p.run))+.3*(p.hit+p.follow))
    local x,z,l,up=h[1],h[2],h[3],h[4]
    for i=0,3 do
      local v=(i+1)/4
      local wave=(sin(TAU*p.time-1.6*i)*.4+sin(2*TAU*p.step-1.8*i)*.9*flow)*v
      spot(PLUME+i,HEAD,x-l*(v*v*(1+.12*(1-v))*(1-.1*flow)+.5*flow*v),wave,z+up*(4.2*v*(1-v)*(1-.35*flow)-(.75-.7*flow)*v*v*v)+wave*.4)
    end
  end
  if m.crown then
    -- The flames of a crown flicker and lean back.
    local k=m.human and 1 or 1.2
    for i=0,3 do
      local a=(i-1.5)*.75
      local v=sin(TAU*(p.time*3+i*.37))
      spot(MOTE+i,HEAD,(2.6*cos(a)-.8-2.4*p.pace*min(1,p.run))*k,(2.6*sin(a)+.4*v)*k,(6.9-abs(i-1.5)*.8+1.1*v)*k)
    end
  end
  if m.aura then m.aura.move(p,m) end
end

-- A piece on its own -------------------------------------------------------------------
-- A piece that lies on the ground, and the same piece in an icon. Its options are the ones of a person who wears nothing else, and piece names the part.
local OPTIONS=P.option
-- The armour of a steed without the steed: its plates lie over each other, and the plate of the head lies on top.
local function pile(rec,o)
  s=rec
  local row=forms.barding[o.barding] or forms.barding.steel
  colours(row,o.bardc,o.bardf)
  sx,sy,sz,sr=1,1,1,1
  local cloth=row.u or 0x8a2430
  on(HIP)
  orb(-1,0,1.4,5.2,5.6,2.5,mix(c,ink,.2)) orb(-1,0,.7,5.5,5.9,.6,f)
  orb(-1.4,0,3.2,4.4,4.8,1.9) orb(-1.4,0,2.5,4.7,5.1,.5,f)
  orb(4.2,0,2.1,1.5,3.7,2.3) orb(4.4,0,.9,1.5,3.6,.5,f) gem(5.7,0,2.3,.95,f)
  for j=0,2 do orb(-4.6+j*1.7,0,5.2+j*.35,1.3,2.7-j*.12,1.6,j==1 and mix(c,ink,.22) or c) end
  bar(.9,0,6.4,5.2,0,4.6,1.8,1) bar(1.2,0,7.9,5.1,0,5.5,.42,.34,f) bar(2.4,0,7.4,4.4,0,11,.6,.15,f)
  bar(.2,0,7.6,-1,0,10.6,.6,1,cloth) bar(-1,0,10.6,-3.9,0,9.6,1,.3,mix(cloth,0xffffff,.2))
end
P.piece={
  build=function(rec,o)
    local m,t=rec.m,P.suit(o)
    local part=o.piece
    if part=='barding' then pile(rec,o) return end
    m.w,m.arm,m.shin,m.leg,m.human=.88,6.25,6.3,1,true
    -- The cloth below a coat fills its waist, and the neck is open.
    if part=='body' then bond(rec,HIP,0,0,1.6,CHEST,0,0,-1.6,2.7,3.3,t.body.shirt or hide) s=rec on(CHEST) orb(.1,0,3.4,2,2.2,.8,ink) end
    P.wear(rec,o,{[part]=t[part],feet=(part=='shins' or part=='feet') and t.feet or nil})
    -- A glove without a hand shows its fingers, and a boot shows its shaft. Both are open at the end.
    pair(function(y,i)
      if part=='hands' then
        on(FORE+i) orb(-1.75,0,0,.4,1.55,1.55,ink)
        on(HAND+i)
        for j=-1,1 do bar(.6,j*1.05,0,3.7-abs(j)*.5,j*1.25,-.2,.78,.62) end bar(-.2,-y*1.3,.2,1.6,-y*2.7,.2,.72,.55)
      elseif part=='feet' then
        on(FOOT+i) orb(-.3,0,2,1.8,1.8,1.5) orb(-.4,0,3.4,1.95,1.95,1.4) orb(-.4,0,4.4,2.3,2.25,.5,e) orb(-.4,0,4.8,1.65,1.6,.35,ink)
      end
    end)
  end,
  -- It falls from the height of a hand.
  move=function(rec,p)
    local part,z=rec.o.piece,11*(1-p.fall)
    if part=='barding' then joint(HIP,ROOT,0,0,z,0,0,0) return end
    if part=='head' then joint(HEAD,ROOT,0,0,z+3.5,0,0,0)
    elseif part=='body' then
      joint(HIP,ROOT,0,0,z+3.2,0,0,0) spot(GUT,HIP,0,0,2.4) spot(CHEST,HIP,0,0,8.8)
    end
    for i=0,1 do
      local y=1-2*i
      if part=='body' then
        spot(THIGH+i,HIP,0,y*2.1,0) spot(SHIN+i,HIP,0,y*2.6,-7.3)
        aim(ARM+i,CHEST,0,y*4.7,-.6,-.06,y*.24,-1)
      elseif part=='hands' then
        aim(FORE+i,ROOT,-3.4,y*3.4,z+2,1,-y*.12,0) spot(HAND+i,FORE+i,6,0,0)
      else
        joint(SHIN+i,ROOT,-.2,y*2.5,z+7.8,y*.12,0,0) joint(FOOT+i,ROOT,-.2,y*2.5,z+1.7,y*.12,0,0)
      end
    end
    P.move(rec,p)
    -- A coat that stands on the ground hides the plates of the thighs, and its sash is short.
    Z[CUISSE],Z[CUISSE+1]=0,0
    if rec.m.sash then spot(SASH,HIP,3.8,0,-.6) end
  end,
}
-- The turn of a piece in its icon and the height of the camera, both in degrees.
local views={body={24,12},head={32,14},hands={205,68},shins={34,16},feet={42,30},barding={64,14}}
local calm={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=.3,fall=1,roll=0,low=0,trail=0,u=0,k=0}
-- The icon of the armour of a steed shows the head and the neck of a horse. These are the nodes of the neck, the skull, the mane, the jaw, the eyes and the ears.
local bust={[4]=true,[5]=true,[6]=true,[7]=true,[25]=true,[26]=true,[27]=true}
local function charger(o)
  local q={}
  for a,b in pairs(require'cast'.mounts.horse) do q[a]=b end
  for a,b in pairs(o) do q[a]=b end
  q.saddle,q.pack,q.reins=nil,nil,nil
  q.more=function(rec) P.bard(rec,q) end
  local look=require'models'.look('beast',q)
  return look,require'motion'.update({x=0,y=0,fx=1,fy=0},look,0,8).pose
end
local function lay(part,name,o,k)
  o[OPTIONS[part]],o.piece=name,part
  local v,look,pose=views[part],nil,calm
  if part=='barding' then look,pose=charger(o) else look=Rig.record(P.piece,o) end
  local list=ffi.new('tk_shape[?]',max(1,look.count))
  Rig.camera(v[2]) Rig.view(math.rad(v[1]),k)
  look:move(pose)
  Rig.camera(30)
  if part=='barding' then for i=1,191 do if not bust[i] then Z[i]=0 end end end
  local n=Rig.trace(look,list,0)
  Rig.grow(list,n,k*.5)
  return look,list,n
end
-- Return the scale that gives an icon this number of pixels.
function P.scale(part,name,size)
  local row=forms[part][name]
  if not row[size] then
    lay(part,name,{},1)
    local x0,y0,x1,y1=Rig.bounds()
    row[size]=(size-2.5)/max(x1-x0,y1-y0)
  end
  return row[size]
end
-- Draw one piece alone, for an icon. k is the number of pixels for one unit. Return the surface and the number of shapes.
function P.picture(part,name,o,k,w,h)
  local S=require 'sculpt'
  local look,list,n=lay(part,name,o,k)
  local x0,y0,x1,y1=Rig.bounds()
  local surface=S.new(w,h,floor(w/2-(x0+x1)/2+.5),floor(h/2-(y0+y1)/2+.5))
  S.clear(surface) S.face(surface,0)
  surface.density=2
  S.paint(surface,list,0,n) S.outline(surface)
  return surface,look.count
end
if jit then jit.off(P.move) jit.off(P.piece.move) jit.off(along) for _,a in pairs(auras) do jit.off(a.move) end end
return P
