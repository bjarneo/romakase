-- The look of weapons and shields.
-- A weapon lies on the node TOOL: x runs from the hand to the tip, z points to the back of the blade and y to its left side.
-- A shield lies on the node GUARD: x points away from the hand, y to its left edge and z to its top.
-- One unit is one pixel, so parts below half a unit get lost.
local ffi=require 'ffi'
local Rig=require 'rig'
local A={}
local sin,cos,pi,min,max,floor,sqrt,abs,atan2=math.sin,math.cos,math.pi,math.min,math.max,math.floor,math.sqrt,math.abs,math.atan2
local TAU=2*pi
local limb,ball,egg,tri,quad,box,dot,bond,streak=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.box,Rig.dot,Rig.bond,Rig.streak
local spot,joint,stretch,N,Z,SHEEN=Rig.spot,Rig.joint,Rig.stretch,Rig.N,Rig.Z,Rig.SHEEN
-- An arrow lies between the nodes NOCK and TOOL, and WIRE is the middle of the string.
-- FLAME, MIST, DROP, FROST, LINK, ARROW and WARD hold the small shapes that move by themselves. No body plan uses these nodes.
local TOOL,GUARD,NOCK,WIRE=18,19,20,21
local FLAME,MIST,DROP,FROST,LINK,ARROW,WARD=168,174,177,181,183,187,188
A.TOOL,A.GUARD,A.NOCK,A.WIRE=TOOL,GUARD,NOCK,WIRE
local ink,bone,steel,gold,wood,bark,hide,wrap,iron=0x1a1026,0xf1e6c8,0xb9c4d6,0xf0b93a,0x8a5a34,0x5a3a26,0x4a2c20,0x8c5634,0x4a4a5a
local ruby,sky,fire,venom=0xe0283a,0x7af0ff,0xff8a2a,0x9aff5a

local function mix(a,b,u)
  local c=0
  for _,k in ipairs{65536,256,1} do local p,q=floor(a/k)%256,floor(b/k)%256 c=c+floor(p+(q-p)*u+.5)*k end
  return c
end

-- The pen. These locals hold the figure and the colours of the weapon in work: the metal, its edge, its shadow and the fittings.
local s,c,e,d,f,r
-- An icon shows a shorter shaft, so that the head has more room. The part behind the place short shrinks to a third.
local short
local function behind(x) return short and x<short and short+(x-short)*.35 or x end
local function rod(a,b,p,q,col,g) limb(s,behind(a),0,0,behind(b),0,0,p,q,col,g) end
local function bar(x,z,u,w,p,q,col,g) limb(s,behind(x),0,z,behind(u),0,w,p,q,col,g) end
local function both(x,z,u,w,p,q,col,g) bar(x,z,u,w,p,q,col,g) bar(x,-z,u,-w,p,q,col,g) end
local function ring(x,p,h,col,g) egg(s,behind(x),0,0,h,p,p,col,g) end
-- A flat face of polished metal. Without the sheen it is almost black when it turns away from the light, and the metal loses its colour.
-- With lit, it is always bright, so two faces beside each other have two tones.
local function flat(lit,col,bias,a,b,q,o)
  col=col or c
  local g=lit or SHEEN
  if lit then col=mix(col,ink,.14) end
  if o then quad(s,a,b,q,o,col,bias,g) else tri(s,a,b,q,col,bias,g) end
end
-- A blade with two edges. The list holds the place and the half width of each part, and the place of the tip at the end.
-- The ridge stands out by t.
local function leaf(t,l,col)
  for i=1,#l-1,2 do
    local x,w,u,v=l[i],l[i+1],l[i+2],l[i+3]
    for k=-1,1,2 do
      if v then flat(k<0,col,0,{x,0,k*w},{u,0,k*v},{u,t,0},{x,t,0}) else flat(k<0,col,0,{x,0,k*w},{u,0,0},{x,t,0}) end
      bar(x,k*w,u,k*(v or 0),.27,v and .27 or .16,e,true)
    end
  end
end
-- A blade with one edge. Each part has its place, the back, the ridge and the edge. The place and the height of the tip end the list.
local function sabre(t,l,col)
  for i=1,#l-5,4 do
    local x,b,m,q,u,b2,m2,q2=l[i],l[i+1],l[i+2],l[i+3],l[i+4],l[i+5],l[i+6],l[i+7]
    if q2 then flat(false,col,0,{x,0,b},{u,0,b2},{u,t,m2},{x,t,m}) flat(true,col,0,{x,t,m},{u,t,m2},{u,0,q2},{x,0,q})
    else flat(false,col,0,{x,0,b},{u,0,b2},{x,t,m}) flat(true,col,0,{x,t,m},{u,0,b2},{x,0,q}) end
    bar(x,q,u,q2 or b2,.3,q2 and .3 or .18,e,true)
  end
end
-- A wavy blade. Each part has its place, its middle and its half width. Every second part catches the light.
local function wave(l,col)
  for i=1,#l-2,3 do
    local x,m,w,u,n,v=l[i],l[i+1],l[i+2],l[i+3],l[i+4],l[i+5]
    local lit=i%2==1
    if v then flat(lit,col,0,{x,0,m-w},{u,0,n-v},{u,0,n+v},{x,0,m+w}) else flat(lit,col,0,{x,0,m-w},{u,0,n},{x,0,m+w}) end
    for k=-1,1,2 do bar(x,m+k*w,u,n+k*(v or 0),.3,v and .3 or .16,e,true) end
  end
end
-- A flat plate from a list of x and z. y moves it to one side. A plate of metal is a little darker than the edge beside it.
local function plate(l,y,col,bias,g)
  col=g and col or mix(col,ink,.15)
  for i=3,#l-3,2 do tri(s,{l[1],y,l[2]},{l[i],y,l[i+1]},{l[i+2],y,l[i+3]},col,bias,g or SHEEN) end
end
-- The ground part of an axe, from the line a on the cheek to the line b of the edge. k turns it to the other side.
local function bevel(t,a,b,k,col)
  for i=1,#a-3,2 do
    flat(true,col,0,{a[i],t,k*a[i+1]},{a[i+2],t,k*a[i+3]},{b[i+2],0,k*b[i+3]},{b[i],0,k*b[i+1]})
    bar(b[i],k*b[i+1],b[i+2],k*b[i+3],.27,.27,e,true)
  end
end
local function grip(a,b,p,col,rings)
  rod(a,b,p,p,col or hide)
  for i=1,rings or 0 do ring(a+(b-a)*(i-.5)/rings,p+.16,.34,wrap) end
end

-- A stone that glows, with a facet of light on each side. The metal of a staff is the colour of its stone.
local function gem(x,p,h)
  egg(s,x,0,0,p,h,h,c,true)
  for k=-1,1,2 do quad(s,{x-p*.4,k*h*1.02,0},{x+p*.2,k*h,-h*.5},{x+p*.7,k*h*.9,0},{x+p*.2,k*h,h*.5},mix(c,0xffffff,.55),.3,true) end
end

-- A pack adds its own shapes with A.weapon and A.shield, inside its function for the models. Its draw function gets this table.
-- It also holds the figure s and the colours: the metal c, its edge e, its shadow d, the fittings f, the marks r and the field p of a shield.
local pen={limb=limb,ball=ball,egg=egg,tri=tri,quad=quad,box=box,dot=dot,rod=rod,bar=bar,both=both,ring=ring,leaf=leaf,sabre=sabre,wave=wave,plate=plate,bevel=bevel,grip=grip,gem=gem,mix=mix,ink=ink}

-- Weapons --------------------------------------------------------------------------
-- A weapon has at most 28 shapes, or 23 when one hand holds it, and its effects add at most 9. A shield has at most 20, and its lights add 3.
-- A row holds the style of the hold, the distance from the hand to the tip, and the line of the metal: the x and z of its two ends.
-- Flames run along this line, and mist and venom fall from it. These options change a row:
--   sign    the line of the magic marks, when it is not the line of the metal. runes=true: the weapon has marks of its own.
--   deep    how far the marks stand out. fat is half the thickness of a heavy head, and low is the way down to its lower end.
--   hang    a chain or a band: the x and z of its start, the number of links and the length
--   string  the height of a bow, where the string begins. thread is its colour.
--   view    the turn and the tilt of its icon in degrees, and the place where its shaft starts to be shorter. shaft=true: it has a long shaft.
--   flame, mist   the weapon always burns, or it is always cold
--   streak  the colour of the streak behind the blade, when it is not the colour of the metal
--   stuff   the colour without a metal, for example the wood of a bow
--   wide    the factor for the width
local W={}
A.weapons,A.order=W,{}
local stuffs={bow=0xb07a44,staff=0x74e2ff}
-- Weapons are a little too large, as in heroic pictures. Only the width grows, so the reach stays correct.
local widths={sword=1.25,knife=1.25,spear=1.25,mace=1.1,axe=1.15,hammer=1.1,double=1.12,staff=1.15,bow=1.08,cross=1}
local function weapon(name,style,tip,metal,draw,o)
  o=o or {}
  o.name,o.style,o.tip,o.line,o.draw,o.stuff,o.wide=name,style,tip,metal,draw,o.stuff or stuffs[style],o.wide or widths[style]
  if not W[name] then A.order[#A.order+1]=name end
  W[name]=o
end
A.weapon=weapon

-- Knives.
weapon('dagger','knife',10.5,{2.4,0,8.5,0},function()
  leaf(.6,{1.8,1.15,6.6,.95,10.5}) rod(2,7,.32,.2,d)
  both(1.5,0,1.9,2.3,.7,.55,f) grip(-2.4,1.2,.75,hide) ball(s,-3,0,0,1.05,f)
end)
weapon('serpent_fang','knife',11,{2.4,0,9,0},function()
  wave{2,0,1.15,3.9,.75,1.1,5.8,-.65,1,7.6,.5,.8,11,-.3}
  rod(2.4,8.4,.36,.2,0x6aa84a)
  both(1.4,0,2.4,2.2,.75,.55,0x4a8a3a) both(2.4,2.2,3.4,1.8,.55,.2,0x4a8a3a)
  grip(-2.4,1.2,.75,0x2e5a34) egg(s,-3.3,0,0,1.5,.9,1.1,0x4a8a3a) dot(s,-3.6,.2,0,0xffe14a,2,2,2)
end)
weapon('widowkiss','knife',11.5,{2.6,0,10,0},function()
  local dark=0x3a2a50
  leaf(.45,{1.8,.8,5,.62,11.5},dark)
  -- A spider holds the blade with eight legs.
  egg(s,1.1,0,0,1.5,1,1.15,0x241a30) dot(s,.9,0,0,ruby,2.4,2,2)
  for k=-1,1,2 do
    bar(1.4,k*.8,2.6,k*2.5,.36,.3,0x241a30) bar(2.6,k*2.5,4.4,k*1.7,.3,.12,0x241a30)
    bar(.8,k*.8,.2,k*2.7,.36,.3,0x241a30) bar(.2,k*2.7,-1.2,k*2.5,.3,.12,0x241a30)
  end
  grip(-2.6,.4,.7,0xe8e0f4) ball(s,-3,0,0,.85,0xb08ae0,true)
end,{hang={-3,0,2,3.4},silk=true})

-- Swords.
weapon('broadsword','sword',18,{3.4,0,14,0},function()
  leaf(.8,{2.2,1.85,13.6,1.55,18}) rod(2.6,11.5,.42,.28,d)
  both(2,.4,2.2,3.7,.95,.7,f) both(2.2,3.7,2.2,3.7,1,1,f) ball(s,1.9,0,0,1.25,f)
  grip(-3,1.2,.8,hide) ring(-3.8,1.35,.95,f) dot(s,-3.8,0,0,ruby,2.4,2,2)
end)
weapon('longsword','sword',20.5,{4,0,16,0},function()
  leaf(.7,{3.2,1.45,16,1.15,20.5}) rod(3.4,14,.36,.24,d)
  rod(2,3.4,1.15,1.15,d)
  both(1.9,0,2.3,2.4,.85,.65,f) both(2.3,2.4,3.4,4,.65,.4,f)
  grip(-3.6,1.2,.75,hide,2) ball(s,-4.4,0,0,1.2,f)
end)
weapon('scimitar','sword',18.5,{3,-.4,14,.2},function()
  sabre(.7,{2.2,.9,.2,-.9,8,.5,-.3,-1.7,13.4,1.5,.1,-1.6,18.5,3.2})
  both(1.8,0,1.9,2.5,.85,.75,f) bar(1.9,-2.5,.2,-3,.6,.5,f) bar(.2,-3,-2.6,-1.6,.5,.45,f)
  grip(-2.8,1.2,.8,0x7a2430) bar(-3.2,0,-4.2,.9,1.15,.7,f) dot(s,1.9,0,0,ruby,2.4,2,2)
end)
weapon('reaver','sword',16.5,{3,-.3,13,-.6},function()
  sabre(.9,{2,1.2,.2,-1.4,6,1.5,.1,-2.1,12.6,1.9,-.2,-2.9,16.5,-2.2})
  bar(12.6,1.8,16.4,-2,.3,.25,e,true)
  for i=0,3 do tri(s,{3.4+i*2.3,.1,1.2},{5.8+i*2.3,.1,1.5},{3.3+i*2.3,0,3.1},mix(c,0xffffff,.2),0,SHEEN) end
  dot(s,8,.4,-.2,ink,2,2,2)
  both(1.7,0,1.7,2.5,.95,.7,iron) grip(-2.8,1.2,.85,0x7a2430) rod(-3,-5,.95,.15,iron)
end)
weapon('sawtooth','sword',19.5,{3,0,15,0},function()
  leaf(.75,{2.4,1.05,15.4,.9,19.5}) rod(3,14.4,.36,.26,d)
  -- The teeth stand on both edges in turn.
  for i=0,5 do local x,k=3.4+i*1.9,1-i%2*2 tri(s,{x,0,k*.9},{x+3,0,k*.8},{x+.2,0,k*(3-i*.1)},mix(c,0xffffff,.25),0,SHEEN) end
  both(1.6,0,2.4,3,.9,.4,iron) both(1.6,0,.4,2.6,.8,.2,iron) grip(-3,1,.8,0x3a3440) ball(s,-3.7,0,0,1.2,iron)
end)
weapon('runeblade','sword',20.5,{4,0,16,0},function()
  leaf(.8,{2.8,1.4,14.5,1.75,20.5},mix(c,0x1a1630,.78))
  for i=0,3 do tri(s,{4+i*3,.55,.75},{6.4+i*3,.55,0},{4+i*3,.55,-.75},r,1,true) end
  both(1.7,0,2,2.6,1,.7,d) both(2,2.6,4.4,3.7,.7,.15,d) both(1.6,.6,-.2,2.6,.7,.15,d)
  ball(s,1.8,0,0,1.15,r,true) grip(-3.2,.8,.78,0x2a2438) ball(s,-4,0,0,1.15,r,true)
end,{runes=true})
weapon('emberfang','sword',19,{3,-.6,16,1.2},function()
  local tooth,root=0xf4dfb0,0x8a3a24
  bar(2,0,8,-.6,2.1,1.85,tooth) bar(8,-.6,13.6,.5,1.85,1.15,tooth) bar(13.6,.5,19,3,1.15,.12,tooth)
  bar(2.6,-2,8,-2.3,.32,.4,fire,true) bar(8,-2.3,13.6,-.6,.4,.36,fire,true) bar(13.6,-.6,18.6,2.7,.36,.16,0xffd05a,true)
  for i=0,2 do plate({4.4+i*3.4,1.2-i*.2,5+i*3.4,-.3,7+i*3.4,.5},1.6-i*.2,fire,1.6,true) end
  -- Three claws of black iron hold the root.
  ring(1.8,2.1,1,root) both(1.2,1.2,4.4,2.6,.9,.2,iron) both(1.4,.8,.4,3.4,.9,.35,iron)
  grip(-3,1,.85,0x3a2020) bar(-3.4,0,-5,.9,1.1,.2,gold)
end,{deep=2.6,flame=true,streak=0xff8420})

-- Great swords.
weapon('greatsword','double',22,{5,0,18,0},function()
  leaf(.95,{4.6,2.65,16.8,2.25,22})
  quad(s,{4.8,1,.66},{15,1,.45},{15,1,-.45},{4.8,1,-.66},d,.5)
  rod(2,4.8,1.35,1.35,d) both(4.2,1.1,5.6,3.9,.8,.15,f)
  both(1.9,.4,2.3,4.6,1.1,.75,f) both(2.3,4.6,2.3,4.6,1.05,1.05,f) ball(s,1.8,0,0,1.5,f) dot(s,1.8,0,0,ruby,3,2,2)
  grip(-7,1,.85,hide,3) ball(s,-7.8,0,0,1.5,f)
end)
weapon('flamberge','double',23,{5,0,20,0},function()
  wave{3.6,-.2,2.2,7.3,.9,2.1,11,-.9,1.95,14.8,.85,1.75,18.5,-.6,1.4,23.2,.35}
  rod(3.4,19.4,.5,.26,d) rod(2,4.4,1.35,1.35,d)
  both(1.8,0,1.5,3.2,1.05,.8,f) both(1.5,3.2,3,5,.8,.4,f)
  grip(-7,1,.85,0x6a2028,1) ball(s,-7.8,0,0,1.5,f)
end)
weapon('thornreign','double',23.4,{5,0,19,0},function()
  local black,vine=0x443a5c,0x5a2a3e
  leaf(.9,{4,2.1,17.8,1.85,23.4},black) rod(4.4,18.4,.5,.35,0xff4a6a,true)
  for i=0,2 do for k=-1,1,2 do bar(6+i*4.2+(k+1),k*1.7,4.2+i*4.2+(k+1),k*(4.6-i*.4),.72,.1,vine) end end
  limb(s,3.6,1,-2,10.2,1,2,.54,.52,vine) limb(s,10.2,1,2,17.4,.9,-1.8,.52,.36,vine)
  -- A crown of thorns is the guard.
  both(2,0,2.6,3,1.15,.8,0x6a5f8a) both(2.6,3,5,4.7,.8,.12,0x6a5f8a) both(1.8,1.6,-.2,3.6,.7,.12,0x6a5f8a)
  ball(s,2,0,0,1.5,0xff4a6a,true) grip(-7,1,.85,0x2a2036) ball(s,-7.8,0,0,1.45,gold)
end,{streak=0xff4a6a})

-- Axes.
weapon('axe','axe',17,{8.4,-5,15.6,-4.8},function()
  rod(-4,14.8,.9,.9,wood) ring(-4.2,1.15,.7,f) ring(3.4,1.12,.4,wrap) ring(5,1.12,.4,wrap)
  plate({14.4,-.4,15.7,-4.4,12.2,-5.3,8.4,-4.6,10.4,-.4},.55,c)
  bevel(.55,{15.7,-4.4,12.2,-5.3,8.4,-4.6},{17,-5.8,12.3,-7.4,6.9,-6},1)
  bar(12.4,.8,12,4.6,1.3,.15,d) rod(10.8,14.2,1.35,1.35,d) dot(s,12.4,0,-2.6,f,2,2,2)
end,{sign={8.6,-3.2,15,-3}})
weapon('bearded_axe','axe',17,{6,-5.2,15.8,-5},function()
  rod(-4,15,.88,.88,bark) ring(-4.2,1.1,.7,f) for i=0,2 do ring(2.8+i*1.5,1.1,.4,wrap) end
  plate({15.2,-.4,15.9,-4.8,10.4,-5.4,5.6,-5,9.4,-2.4,11,-.4},.55,c)
  bevel(.55,{15.9,-4.8,10.4,-5.4,5.6,-5},{16.8,-6.4,10.2,-7.5,4,-6.2},1)
  rod(11,15.4,1.35,1.3,d) bar(13.2,.8,13.2,2.6,1.25,1.1,d)
  bar(14,-1.4,11.4,-3.6,.32,.32,f) bar(11.4,-3.6,8.2,-4,.32,.28,f)
end,{sign={7.2,-4,15,-3.4}})
weapon('crescent_axe','axe',17.6,{8,-5.8,16,-5.8},function()
  rod(-4,16,.88,.8,0x6a2f2a) ring(-4.2,1.1,.8,f) ring(3.2,1.12,.4,f) ring(8.4,1.12,.4,f)
  plate({14,-.4,13.6,-3.6,10.4,-3.6,10,-.4},.5,d)
  bevel(.6,{17,-1.6,15.4,-4,12,-5,8.6,-4,7,-1.6},{17.6,-1.4,16.4,-5.6,12,-7.7,7.6,-5.6,6.4,-1.4},1,c)
  rod(10,14,1.3,1.3,d) bar(12,.8,12.8,3.6,1,.15,f) rod(16,17.6,.8,.15,f)
end,{sign={8.4,-4.6,15.6,-4.6}})
weapon('greataxe','double',18,{13.8,-5.4,13.8,5.4},function()
  rod(-8,14.6,.95,.95,wood) ring(-8.2,1.25,.8,f) for i=0,2 do ring(-5+i*3.4,1.15,.4,wrap) end
  for k=-1,1,2 do
    plate({14.4,k*.4,15.4,k*4.4,12.2,k*5.2,9,k*4.4,10,k*.4},.6,c)
    bevel(.6,{15.4,4.4,12.2,5.2,9,4.4},{17.6,6.1,12.2,7.9,6.8,6.1},k)
  end
  egg(s,12.2,0,0,2.5,1.5,1.7,d) rod(14,18.4,1,.12,e) dot(s,12.2,0,0,f,3.2,2,2)
end,{low=6,sign={12.2,-6,12.2,6},shaft=true})

-- Maces.
weapon('mace','mace',17,{11,0,16.4,0},function()
  rod(-4,10.4,.85,.85,wood) ring(-4.3,1.2,.7,f) ring(3.2,1.05,.35,wrap) ring(4.8,1.05,.35,wrap)
  ring(9.4,1.5,.7,f) rod(10,16,1.5,1.5,d) rod(15.8,18.2,1.2,.15,f)
  -- Five flanges stand around the core. Their edges are light and the gaps are dark, so the head looks heavy from each side.
  for i=0,4 do
    local a=i*TAU/5
    local y,z=cos(a),sin(a)
    quad(s,{10,y*1.2,z*1.2},{11.6,y*4.4,z*4.4},{14.6,y*4.4,z*4.4},{16.6,y*1.4,z*1.4},c,0,SHEEN)
    limb(s,11.7,y*4.4,z*4.4,14.5,y*4.4,z*4.4,.42,.42,e,true)
  end
end,{fat=2.2,deep=4.6})
weapon('morning_star','mace',17.5,{12,0,16,0},function()
  rod(-4,10.6,.85,.85,bark) ring(-4.3,1.15,.7,f) ring(3.2,1.05,.35,wrap) ring(4.8,1.05,.35,wrap) ring(10.2,1.35,.55,f)
  ball(s,13.4,0,0,2.75,c)
  rod(15,18.2,.95,.1,e)
  for i=0,3 do local a=i*pi/2+.4 limb(s,13.4,cos(a)*2,sin(a)*2,13.4,cos(a)*5.4,sin(a)*5.4,1,.1,e) end
  for i=0,3 do local a=i*pi/2+1.2 limb(s,14.6,cos(a)*1.6,sin(a)*1.6,16.4,cos(a)*4,sin(a)*4,.85,.1,e) limb(s,12.2,cos(a)*1.6,sin(a)*1.6,10.6,cos(a)*4,sin(a)*4,.85,.1,e) end
end,{fat=2.2,deep=3.4})
weapon('war_flail','mace',19,{-1.7,0,1.7,0},function()
  rod(-5,7.4,1,.95,bark) ring(-5.2,1.35,.75,f) for i=0,2 do ring(-1.8+i*3,1.2,.45,iron) end rod(6.6,8.4,1.35,1.2,d)
  -- Light and dark links in turn show the chain at a small size.
  for i=0,2 do local dark=i==1 bond(s,LINK+i,0,0,0,LINK+i+1,0,0,0,dark and .5 or .66,dark and .5 or .66,dark and 0x3c3a4e or c,not dark and SHEEN or nil) end
  s.node=LINK+3
  ball(s,0,0,0,2.35,c)
  for i=0,3 do local a=i*pi/2+.5 limb(s,0,cos(a)*1.6,sin(a)*1.6,0,cos(a)*4.4,sin(a)*4.4,.95,.1,e) end
  for k=-1,1,2 do for i=0,1 do local a=i*pi+.5+k*pi/4 limb(s,k*1.1,cos(a)*1.1,sin(a)*1.1,k*3,cos(a)*3.1,sin(a)*3.1,.85,.1,e) end end
  s.node=TOOL
end,{fat=1.8,sign={-1.8,0,6.4,0},hang={8.4,0,3,9},heavy=true})
weapon('spiked_club','mace',16,{8,0,14.8,0},function()
  rod(-4,8,.9,1.6,wood) rod(8,13.7,1.7,2.55,wood) ring(-4,1.3,.7,bark) ring(1.8,1.35,.4,wrap) ring(3.2,1.45,.4,wrap)
  ring(8.4,2.25,.5,iron) ring(12.2,2.75,.55,iron)
  for i=0,7 do local a=i*pi/2+floor(i/4)*.78 local x=i<4 and 10.2 or 14.1 limb(s,x,cos(a)*1.6,sin(a)*1.6,x+.5,cos(a)*4.4,sin(a)*4.4,.75,.1,c) end
  rod(15.7,17.3,.8,.1,c)
end,{fat=2.5,deep=3})

-- Hammers.
weapon('warhammer','hammer',17.5,{13,-5.4,13,4},function()
  rod(-8,13,.95,.95,bark) ring(-8.2,1.3,.8,f) for i=0,2 do ring(-5+i*3.4,1.15,.4,wrap) end ring(9.4,1.5,.6,f)
  -- A dark neck carries a square plate that strikes. The edges of the plate are light.
  local function at(i,j,q,z) return {13+i*q,j*q*.92,z} end
  limb(s,13,0,-.6,13,0,-3.4,2.5,2.9,d) egg(s,13,0,-.4,3.3,3.1,.8,f)
  local i,j=1,1
  for _=1,4 do
    local u,v=-j,i
    local a,b=at(i,j,3.9,-6.7),at(u,v,3.9,-6.7)
    quad(s,at(i,j,3.5,-3.3),at(u,v,3.5,-3.3),b,a,c,0,SHEEN)
    limb(s,a[1],a[2],a[3],b[1],b[2],b[3],.42,.42,e,true)
    i,j=u,v
  end
  for k=0,1 do local q,z=3.5+k*.4,-3.3-k*3.4 quad(s,at(1,1,q,z),at(1,-1,q,z),at(-1,-1,q,z),at(-1,1,q,z),mix(c,0xffffff,k*.3),0,SHEEN) end
  egg(s,13,0,1.2,2.9,2.6,1.5,d)
  bar(13,2,12.6,5,1.9,1.4,c) bar(12.6,5,10.4,8.6,1.4,.15,c) rod(15.4,18.4,1.35,.12,d)
end,{fat=2.4,deep=4.4,sign={9.8,-5,16.2,-5}})
weapon('skull_maul','hammer',17.5,{13.6,-3.6,13.6,4.4},function()
  rod(-8,12,.95,1.05,bark) ring(-8.2,1.3,.8,f) for i=0,2 do ring(-5+i*3.4,1.15,.4,wrap) end ring(9.6,1.8,.9,c)
  egg(s,13.8,0,.5,3.3,3.1,3.7,bone) egg(s,12,0,-3,1.9,2.1,2.2,bone) egg(s,10.7,0,-3.2,.8,1.8,1.7,0xd8c49a)
  for k=-1,1,2 do
    egg(s,13.8,k*1.5,-2.6,1.05,.85,.9,ink) dot(s,13.7,k*1.5,-3.4,r,2.4,2,2) dot(s,11.5,k*.8,-5,ink,2,1,2)
    limb(s,15.4,k*2.4,.8,16.6,k*5,.2,1.25,.95,0xd8c49a) limb(s,16.6,k*5,.2,18.6,k*5.8,-2.6,.95,.15,0xd8c49a)
  end
  ring(13.8,3.45,.7,c) bar(13.8,3.4,13.6,7,1.5,.12,c)
end,{fat=2.8,deep=4,view={72,-66,5}})
weapon('earthbreaker','hammer',17.4,{13.4,-5,13.4,5},function()
  local stone=0x7a7480
  rod(-8,12,1,1.05,bark) ring(-8.2,1.35,.8,f) for i=0,2 do ring(-5+i*3.4,1.2,.4,wrap) end
  -- Four rough pieces make a block of stone, so that dark joints show between them.
  for i=0,3 do
    local x,y=13.4+(i%2*2-1)*1.7,i<2 and 1.5 or -1.5
    limb(s,x,y,-5+i%3*.5,x+.3,y,4.6-i%2*.7,2.5-i%2*.2,2.6,i%2==0 and 0x66606e or stone)
  end
  for k=-1,1,2 do egg(s,13.4,0,k*3.3,4.9,4.7,1.05,c) end
  for k=-1,1,2 do
    limb(s,16.4,k*3.4,-1.6,13.8,k*4.1,-.2,.5,.55,r,true) limb(s,13.8,k*4.1,-.2,14.8,k*4,1.7,.5,.4,r,true) limb(s,13.8,k*4.1,-.2,10.8,k*3.6,.6,.55,.3,r,true)
  end
end,{fat=3,runes=true})
weapon('slagheart','hammer',17.5,{13.4,-4,13.4,4},function()
  local black=0x453c46
  rod(-8,11,1,1.05,black) ring(-8.2,1.4,.9,fire,true) for i=0,2 do ring(-5+i*3.4,1.2,.4,0x8a3a24) end
  limb(s,13.4,0,-2.2,13.4,0,2.2,2.7,2.7,fire,true) ball(s,14.6,1,-.6,1.6,0xffe07a,true) ball(s,12.6,-1.2,.8,1.5,0xffe07a,true)
  for k=-1,1,2 do
    egg(s,13.4,0,k*4.2,3.7,3.6,1.3,black)
    limb(s,16.2,k*1.6,-3.8,16.2,k*1.6,3.8,.85,.85,black) limb(s,11,k*2.4,-3.8,11,k*2.4,3.8,.85,.85,black)
    bar(13.4,k*5,13.4,k*7.2,1.5,.15,black)
  end
  rod(16.4,18.4,1.1,.12,black)
end,{fat=3,runes=true,flame=true,streak=0xff8420})

-- Spears.
weapon('spear','spear',22,{15,0,20.6,0},function()
  rod(-9.5,15,.8,.8,wood) rod(-9.4,-11.6,.8,.1,d) rod(13.4,16,1.15,1,d)
  leaf(.75,{15.4,.7,17.4,1.85,22})
  bar(13.4,.5,10,1.5,.5,.75,0xb8232f) bar(13.4,-.4,10.4,-1,.5,.7,0xd8343a) ring(13.6,1.35,.45,f) ring(0,1,3,hide)
end,{sign={3,0,12.6,0}})
weapon('pike','spear',27.4,{19.4,0,25.8,0},function()
  rod(-9.5,20.4,.82,.8,wood) rod(-9.4,-11.6,.8,.1,d) rod(15,21,1.1,1.05,d) ring(15,1.3,.45,f)
  leaf(.7,{20.8,1.4,23.4,1.15,27.5}) both(20,.4,21,2.9,.7,.15,d)
  -- A small flag flies behind the head.
  tri(s,{18.8,0,.8},{14.4,0,.8},{15.4,.4,7},0xb8232f,0,SHEEN) tri(s,{14.4,0,.8},{12.6,0,.8},{13.4,.2,5.2},0x8a1a2a,0,SHEEN)
end,{sign={2.4,0,11.6,0}})
weapon('halberd','spear',22.4,{11,-3.6,20,-.8},function()
  rod(-9.5,17,.82,.82,bark) rod(-9.4,-11.6,.8,.1,d) rod(11.4,17.6,1.2,1.1,d)
  plate({16.8,-.5,17.4,-3.6,14.6,-4.2,11.4,-3.8,12.8,-.5},.5,c)
  bevel(.5,{17.4,-3.6,14.6,-4.2,11.4,-3.8},{18.8,-4.8,14.6,-5.9,9.8,-5.2},1)
  leaf(.6,{17.4,.95,19,.85,22.8}) bar(14.8,.6,13.2,4.8,1.1,.12,c) bar(11,.4,8.4,1.2,.5,.7,0x2f5a9a) bar(11,-.4,8.6,-1,.5,.7,0x3a6ab0)
end,{sign={2.4,0,10,0}})
weapon('trident','spear',22.5,{15,0,21,0},function()
  local shaft=0x4a6a72
  rod(-9.5,14,.82,.82,shaft) rod(-9.4,-11.4,.8,.1,d) ring(13.6,1.5,.7,f) ring(8,1.1,.4,f) ring(6.6,1.1,.4,f)
  rod(14,20.2,.95,.7,c) both(14.4,.4,16,3.3,1,.85,c) both(16,3.3,19.2,3.5,.85,.6,c)
  tri(s,{19.6,0,1.5},{19.6,0,-1.5},{23.4,0,0},e,.3,true) for k=-1,1,2 do tri(s,{18.4,0,k*2.2},{18.2,0,k*4.9},{21.6,0,k*3.6},e,.3,true) end
  ball(s,15.4,0,0,1.15,sky,true)
end,{sign={8.4,0,13.2,0}})
weapon('winged_spear','spear',23,{16.4,0,22,0},function()
  rod(-9.5,16,.82,.82,0x6a4a7a) rod(-9.4,-11.6,.8,.1,f) rod(13,17,1.15,1.05,f)
  leaf(.85,{16.4,.8,18.6,2.15,23.6})
  for k=-1,1,2 do
    tri(s,{15.6,0,k*.8},{13.4,0,k*.8},{17.4,.2,k*5.4},f,0,SHEEN) tri(s,{14.4,0,k*.8},{12.4,0,k*.8},{14.6,.2,k*4.6},mix(f,0xffffff,.3),0,SHEEN) tri(s,{13.4,0,k*.8},{11.6,0,k*.8},{12.4,.2,k*3.6},f,0,SHEEN)
  end
  ball(s,14.8,0,0,1.35,sky,true)
end,{sign={3.4,0,12,0}})
weapon('antlerfall','spear',22,{14,0,21,0},function()
  local a,b=0xf0e2be,0xc8ab78
  bar(-9.5,.5,2,-.3,.85,.9,bark) bar(2,-.3,13,.2,.9,.95,bark)
  ball(s,13,0,0,1.7,b) bar(13,0,18,.7,1.4,1.1,a) bar(18,.7,22.6,-.6,1.1,.12,a)
  bar(14,-.4,16.4,-3.6,1,.75,a) bar(16.4,-3.6,20.4,-4.4,.75,.1,a) bar(16,.6,18.6,3.9,.95,.65,a) bar(18.6,3.9,22,3.9,.65,.1,a) bar(12.6,.6,13.6,4.2,.8,.1,b)
  rod(14.6,18,.34,.3,0xa0ff5a,true) for i=0,2 do ring(10.8-i*1.3,1.2,.4,0x4f7a34) end
  tri(s,{11,0,.6},{8.4,.4,2.8},{8.6,0,.8},0x7ab04a,0,SHEEN) tri(s,{11,0,-.6},{8,.4,-2.6},{8.6,0,-.8},0x5a8a3a,0,SHEEN)
end,{sign={2.4,0,8.6,0}})
weapon('rimepike','spear',28.4,{16.6,0,27,0},function()
  local ice,deep=0xbfeaff,0x6ab4e8
  rod(-9.5,17.6,.82,.9,0x8aa2c4) rod(-9.4,-11.6,.8,.1,ice)
  leaf(1.1,{17.6,1.1,20.4,2.05,28.5},deep) rod(18.6,26.2,.55,.2,0xffffff,true)
  both(17.2,.6,20.8,4.4,1.05,.1,ice,true) both(15.6,.6,16.4,3.8,.85,.1,deep) limb(s,17,.6,0,19.6,3.4,.4,.95,.1,ice,true) limb(s,17,-.6,0,19.6,-3.4,-.4,.95,.1,ice,true)
  egg(s,16.2,0,0,1.8,1.45,1.45,0xeafaff) egg(s,12.6,.2,0,1.3,1.15,1.15,0xeafaff)
end,{sign={3,0,13.4,0},mist=true})

-- Long blades on a shaft.
weapon('glaive','double',24.4,{12,-.6,22,.6},function()
  rod(-10,11,.85,.85,0x6a2630) rod(-9.9,-12,.85,.1,d) ring(10.8,1.4,.8,f) ring(8.6,1.12,.4,f)
  sabre(.75,{11.2,1,.2,-1.1,15.8,1,-.3,-2.8,20.6,2,.1,-2.2,24.6,4.2}) tri(s,{14.4,0,.9},{17.4,0,1.2},{17.2,0,4},mix(c,0xffffff,.2),0,SHEEN)
  bar(10.2,.4,6.8,1.6,.5,.85,0xf0ecdc) bar(10.2,-.4,7.2,-1.2,.5,.8,0xd8d0c0)
end,{shaft=true})
weapon('war_scythe','double',20.6,{18.8,-2.2,14.2,-10.4},function()
  bar(-10,.8,3,-.5,.85,.88,bark) bar(3,-.5,18,.5,.88,.95,bark) ring(-10,1.2,.8,d) bar(4,-.2,4.6,-2.6,.7,.6,bark)
  -- The blade reaches forward from the end of the shaft and hangs down.
  local a,b={16,.4,16.6,-3.9,15.2,-8.4,11,-13.8},{20.2,.4,20.3,-4.7,18,-9.8}
  for i=1,5,2 do
    local x,z,u,w=b[i],b[i+1],b[i+2] or a[7],b[i+3] or a[8]
    if i<5 then flat(false,c,0,{x,0,z},{u,0,w},{a[i+2],.7,a[i+3]},{a[i],.7,a[i+1]}) else flat(false,c,0,{x,0,z},{u,0,w},{a[i],.7,a[i+1]}) end
    bar(a[i],a[i+1],a[i+2],a[i+3],.3,i<5 and .3 or .16,e,true)
  end
  rod(15.6,20.6,1.35,1.2,d) bar(18.2,.8,18.6,3.6,1.15,.12,d)
end,{sign={18.2,-1.4,15.6,-8.4},shaft=true})

-- Bows. The string joins the points at x -1.6.
weapon('bow','bow',11,{2.4,-7.6,2.4,7.6},function()
  -- The limbs bend back at the ends, so that the bow has the shape of a wide bracket.
  bar(1.8,-2,1.8,2,1.25,1.25,hide) both(1.8,1.9,2.2,2.6,1.55,1.5,f)
  both(2.2,2.6,3.4,5,1.3,1.15,c) both(3.4,5,1.4,7.8,1.15,.85,c) both(1.4,7.8,-1.6,9,.85,.65,c)
  both(-1.6,9,-.6,11.6,.75,.3,bone)
end,{deep=1.8,string=9})
weapon('longbow','bow',12,{2.8,-10,2.8,10},function()
  bar(2.4,-2,2.4,2,1.2,1.2,hide) both(2.4,1.9,2.7,2.7,1.5,1.45,f)
  both(2.7,2.7,3.6,6.4,1.2,1.1,c) both(3.6,6.4,1.8,9.8,1.1,.8,c) both(1.8,9.8,-1.6,12,.8,.55,c)
  both(3.5,6,3.4,6.9,1.3,1.3,f) both(-1.6,12,-.4,14.6,.75,.25,bone)
end,{deep=1.8,string=12})
weapon('horn_bow','bow',11,{2.8,-7.6,2.8,7.6},function()
  local horn,dark=0xe8d4a4,0x5a3e2c
  -- Two horns of a bull meet in a grip of iron.
  bar(2.2,-1.8,2.2,1.8,1.35,1.35,dark) both(2.2,1.8,2.4,2.7,1.7,1.65,f)
  both(2.4,2.7,3.6,5.6,1.55,1.3,horn) both(3.6,5.6,1.2,8.2,1.3,.95,horn) both(1.2,8.2,-1.6,8.8,.95,.8,dark) both(-1.6,8.8,-1.8,11.4,.8,.1,dark)
  ball(s,3.2,0,0,1.2,f)
end,{deep=2,string=8.8})
weapon('wyrm_bow','bow',13,{2.4,-9,2.4,9},function()
  local bony,skin=0xd8c8a4,0xa83a3a
  bar(2.4,-1.8,2.4,1.8,1.2,1.2,0x3a2028)
  both(2.4,1.8,2.8,5.6,1.35,1.1,bony) both(2.8,5.6,-1.6,11,1.1,.5,bony) both(-1.6,11,-.2,13,.6,.12,bony)
  for k=-1,1,2 do
    tri(s,{2.8,0,k*2.4},{2.2,0,k*7.2},{7.2,.3,k*6.4},skin,0,SHEEN) tri(s,{2.6,0,k*6},{.4,0,k*9.4},{4.6,.3,k*9.6},skin,0,SHEEN)
    bar(2.8,k*3,7.4,k*6.4,.6,.12,bony) bar(2.4,k*6.4,4.8,k*9.8,.5,.12,bony)
  end
  ball(s,3.4,0,0,1.3,fire,true)
end,{deep=2,string=11,glow=true})
weapon('crossbow','cross',9,{2,0,8.4,0},function()
  rod(-7,7,1.35,1.15,wood) limb(s,-6.8,0,-.2,-9.4,0,-1.6,1.35,1.6,wood) limb(s,-1.4,0,-1,-2.6,0,-3,.5,.4,d)
  limb(s,7,0,.2,5.8,3.4,.2,1.05,.85,c) limb(s,5.8,3.4,.2,3,6.8,.2,.85,.5,c) limb(s,7,0,.2,5.8,-3.4,.2,1.05,.85,c) limb(s,5.8,-3.4,.2,3,-6.8,.2,.85,.5,c)
  limb(s,3,6.8,.2,-1,0,1.2,.28,.28,bone) limb(s,3,-6.8,.2,-1,0,1.2,.28,.28,bone)
  limb(s,-1,0,1.7,8.4,0,1.6,.42,.42,0xd8b080) limb(s,8.4,0,1.6,10.6,0,1.5,.85,.1,e) ring(6.8,1.6,.7,d) dot(s,-1,0,1.4,f,2,2,1)
end,{deep=2,sign={-6.4,0,1.4,0},view={45,62}})
weapon('arbalest','cross',10,{2,0,9,0},function()
  rod(-7,8,1.7,1.45,0x4a3440) limb(s,-6.6,0,-.2,-9.8,0,-1.8,1.7,1.9,0x4a3440)
  for k=-1,1,2 do
    limb(s,8,0,.2,7.6,k*4,.2,1.4,1.15,c) limb(s,7.6,k*4,.2,3.2,k*8,.2,1.15,.7,c) limb(s,3.2,k*8,.2,4.4,k*9.8,.2,.7,.15,c)
    limb(s,3.2,k*8,.2,-1.6,0,1.6,.32,.32,bone) limb(s,-4.6,k*1.4,.2,-4.6,k*2.8,.2,.9,.9,d) limb(s,-4.6,k*2.8,.2,-6.6,k*3,1,.4,.4,d)
  end
  limb(s,-1.6,0,2.2,9,0,2,.55,.55,0xd8b080) limb(s,9,0,2,12,0,1.9,1.1,.1,e) ring(8,2.1,.8,d) limb(s,9,0,-1,11,0,-1.8,1,.12,d) limb(s,2,0,1.2,5,0,1.2,1,1,f) limb(s,-1.4,0,-1,-2.8,0,-3.4,.55,.45,d)
end,{deep=2.4,sign={-6,0,1.6,0},view={45,62}})

-- Staffs.
weapon('staff','staff',16,{11,0,16,0},function()
  bar(-9.5,.4,0,-.4,.9,.95,wood) bar(0,-.4,10.5,.3,.95,1.05,wood) ring(-9.6,1.2,.6,bark) for i=0,2 do ring(-1.6+i*1.6,1.12,.4,wrap) end
  both(10.4,.4,13,2.6,.9,.7,wood) both(13,2.6,16.8,1.6,.7,.15,wood) limb(s,10.6,.4,0,13,2.4,0,.8,.6,bark) limb(s,13,2.4,0,15.8,1.6,0,.6,.15,bark)
  gem(14,2.6,1.9)
end,{sign={2.4,0,9.6,0}})
weapon('runestaff','staff',17.5,{11.4,0,17,0},function()
  local shaft=0x4a4468
  rod(-9.5,10.4,.92,.92,shaft) ring(-9.7,1.3,.8,gold) ring(3,1.2,.5,gold) ring(-3,1.2,.5,gold) ring(9.8,1.4,.7,gold)
  for i=0,2 do plate({4.2+i*1.9,0,5+i*1.9,.6,5.8+i*1.9,0,5+i*1.9,-.6},.6,c,1.6,true) end
  -- An open ring of gold holds a stone in the air.
  for k=-1,1,2 do bar(10.4,k*.4,12,k*2.9,.8,.8,gold) bar(12,k*2.9,15,k*3.4,.8,.7,gold) bar(15,k*3.4,17.8,k*1.7,.7,.15,gold) end
  gem(14.2,2.3,1.45) both(14.2,3.8,14.2,4.8,.5,.1,gold)
end,{runes=true})
weapon('skull_staff','staff',16.5,{11.4,0,16,0},function()
  bar(-9.5,-.4,0,.5,.88,.92,0x4a3a34) bar(0,.5,10.4,0,.92,1.05,0x4a3a34) ring(-9.6,1.2,.6,bone) for i=0,1 do ring(8.6-i*1.4,1.25,.45,bone) end
  egg(s,13.2,0,.2,2.5,2.35,2.8,bone) egg(s,11.7,0,-1.9,1.2,1.6,1.6,bone)
  for k=-1,1,2 do
    egg(s,13.2,k*1.1,-2.1,.85,.7,.7,ink) dot(s,13,k*1.1,-2.8,c,2.4,2,2)
    limb(s,14,k*1.9,.4,14.8,k*4.2,0,1,.8,0xb89a6a) limb(s,14.8,k*4.2,0,17.4,k*4.4,-1.2,.8,.12,0xb89a6a)
    limb(s,8,k*.8,0,4.6,k*1.8,.6,.5,.7,k<0 and 0x9a3a3a or 0x6a7a3a)
  end
  egg(s,15.6,0,.6,1.1,1.1,1.1,c,true)
end,{sign={1.8,0,7.6,0},view={72,-66,5}})
weapon('shard_staff','staff',17.5,{11,0,17,0},function()
  local shaft=0x5a5a78
  rod(-9.5,10.8,.88,.95,shaft) ring(-9.6,1.2,.7,c,true) ring(10.4,1.6,.9,f) ring(2.6,1.15,.45,f) ring(-2.6,1.15,.45,f)
  local pale=mix(c,0xffffff,.45)
  rod(11,18,1.45,.12,c,true) both(11,.5,15.6,2.9,1.05,.1,pale,true) limb(s,11,.6,0,14.8,3,.4,1,.1,c,true) limb(s,11,-.6,0,14.8,-3,-.4,1,.1,c,true)
  both(10,.6,11.4,3.8,.8,.1,c,true) both(14.6,4.6,16.8,4.4,.55,.1,pale,true) dot(s,14,1,0,0xffffff,3,2,2)
end,{sign={3,0,10,0}})
weapon('serpent_staff','staff',16.5,{12.6,0,16.4,0},function()
  local green,belly=0x3f8f4a,0xe8d88a
  rod(-9.5,12.6,.8,.8,bark) ring(-9.6,1.15,.6,gold)
  -- The snake winds around the shaft and opens its mouth at the top.
  for i=0,4 do local a,b=i*pi*.62,(i+1)*pi*.62 limb(s,-1+i*2.4,cos(a)*1.3,sin(a)*1.3,1.4+i*2.4,cos(b)*1.3,sin(b)*1.3,.6+i*.09,.7+i*.09,i%2==0 and green or 0x5aa85a) end
  limb(s,11,-1.3,0,13.6,0,1.2,1.05,1.15,green) limb(s,13.6,0,1.2,15,0,-.6,1.25,1.5,green)
  egg(s,15.6,0,-1.8,1.15,1.6,2.1,green) limb(s,13.4,0,-1.4,12.6,0,-4,.8,.6,green) limb(s,13.7,0,-1.8,13.4,0,-3.4,.7,.5,0xa8283a)
  for k=-1,1,2 do egg(s,14,k*2,.4,1.7,.9,.9,0x5aa85a) dot(s,16.2,k*1.1,-2,0xffe14a,2.4,2,2) limb(s,15,k*.8,-3.3,13.6,k*.8,-3.6,.3,.1,bone) end
  ball(s,13.6,0,-4.2,1.5,c,true)
end,{runes=true})

-- The arms of creatures and the tools of workers. They are crude and cheap to draw.
weapon('hatchet','axe',14,{6.6,-4,12.6,-3.8},function()
  rod(-4,11.6,.95,1,wood) ring(-4.1,1.3,.7,bark)
  plate({11.6,-.4,12.2,-3.4,9.6,-3.9,6.8,-3.6,8.6,-.4},.5,c)
  bevel(.5,{12.2,-3.4,9.6,-3.9,6.8,-3.6},{13.4,-4.6,9.8,-5.6,5.6,-4.8},1)
  rod(8.4,11.8,1.5,1.5,d) bar(10.2,.8,10.2,2.2,1.5,1.3,d)
end)
weapon('cleaver','axe',17,{5,-2.4,15.4,-3},function()
  rod(-4,5,.95,.95,bark) ring(-4.2,1.3,.7,iron) ring(4.6,1.3,.8,iron)
  sabre(.8,{4.4,1.2,.4,-1.6,8,1.5,.3,-4,15.2,1.2,-.4,-5}) plate({15.2,1.2,17.4,.2,15.2,-5},0,c) bar(15.2,-5,17.4,.2,.3,.25,e,true)
  dot(s,13.8,.6,-.8,ink,2.4,3,3) tri(s,{9.4,0,-4.6},{11,0,-4.8},{10,0,-3.2},ink,1.2)
end)
weapon('crude_axe','axe',16,{8,-5,16,-4.6},function()
  rod(-4,14.6,1,1.1,wood) ring(3,1.3,.5,hide)
  plate({14.8,-.4,16.6,-4.4,12.4,-6.2,7.6,-5.8,10,-.4},.4,c) bar(16.6,-4.4,12.4,-6.2,.34,.34,e,true) bar(12.4,-6.2,7.6,-5.8,.34,.3,e,true)
  bar(13.4,.6,12,4.4,1.5,.4,c) limb(s,14,1.2,-1,11,1.2,1,.45,.45,hide) limb(s,14,1.2,1,11,1.2,-1,.45,.45,hide)
end)
weapon('worn_sword','sword',17,{3,0,14,0},function()
  local rust=mix(c,0x7a3a1c,.6)
  e=mix(c,0xffffff,.25)
  leaf(.6,{2.2,1.75,9,1.5,17.4}) rod(2.6,12,.5,.3,rust) both(1.8,0,1.8,2.8,.8,.65,0x5a3e30)
  -- Rust ate gaps into the edges.
  tri(s,{5.4,0,-2.2},{8.4,0,-2.1},{7,0,-.2},ink,1.4) tri(s,{10.6,0,1.9},{13.2,0,1.5},{11.6,0,.1},ink,1.4) dot(s,9.6,.3,.7,rust,2,2,2) dot(s,12.6,.3,-.5,rust,2,2,2)
  grip(-3,1.2,.75,0x4a3a30) ball(s,-3.4,0,0,1,0x5a3e30)
end)
weapon('forge_hammer','mace',12,{10.4,-2.4,10.4,3},function()
  rod(-4,10.4,.9,.9,wood) bar(10.4,-2.6,10.4,1.4,1.9,1.9,c) bar(10.4,1.4,10.6,4,1.7,.5,c) ring(-4,1.15,.5,hide)
end,{fat=1.4})
-- The thigh bone of a giant.
weapon('bone_club','mace',17,{9,0,16,0},function()
  rod(-4,8,1,1.05,c) rod(8,14.6,1.05,1.7,c) egg(s,15.4,0,-1.5,2.2,1.9,2.1,c) egg(s,15,0,1.7,2,1.8,1.9,c)
  egg(s,-4.4,0,0,1.1,1.5,1.7,c) ring(1.6,1.45,.5,hide) ring(2.8,1.45,.5,hide)
end,{fat=2,stuff=0xe8dcc0})
weapon('boulder_maul','hammer',17,{13.4,-4,13.4,4},function()
  rod(-8,13,1.1,1.4,wood) egg(s,13.4,0,-2.2,3.6,3.3,3.4,c) egg(s,13.8,.4,2.2,3.3,3.2,3.3,mix(c,0xffffff,.12)) egg(s,12.2,-.6,.4,3.2,3.4,2.8,d)
  limb(s,16.4,0,-1.6,11,3,1.4,.5,.5,hide) limb(s,16.4,0,1.6,11,-3,-1.4,.5,.5,hide) egg(s,13.4,0,0,3.9,3.7,.5,hide) ring(3,1.5,.6,hide)
end,{fat=3,runes=true,stuff=0x8c8794})
weapon('hell_blade','sword',19.5,{4,0,16,0},function()
  local black=0x3a2430
  sabre(.8,{2.4,1.6,.2,-1.5,8,1.1,0,-1.9,13.6,1.9,.2,-1.9,19.5,1.4},black) rod(3,14.6,.5,.4,c,true)
  tri(s,{7,0,1.1},{10,0,1.3},{6.6,0,3.4},black) tri(s,{10.6,0,1.4},{13.6,0,1.8},{10.4,0,4},black)
  both(1.6,0,3.4,3.6,1,.12,iron) grip(-3.2,1,.8,0x5a1a24) ball(s,-3.9,0,0,1.2,c,true)
end,{flame=true,stuff=fire,streak=0xff8420})
local usual={sword='broadsword',knife='dagger',mace='mace',axe='axe',double='greataxe',hammer='warhammer',spear='spear',staff='staff',bow='bow',cross='crossbow'}
A.usual=usual
-- Return the row of a shape. A style without a known shape shows the usual weapon of the style, and an unknown style shows a sword.
function A.find(style,shape) return W[shape] or W[usual[style]] or W[style] or W.broadsword end
-- Nobody holds an arrow or a bolt, so they have no icon and no place in the order. Only the ground and the air show them.
for name,l in pairs{arrow=9,bolt=6} do
  W[name]={name=name,style=name,tip=l+3,line={l-2,0,l+2,0},wide=1,draw=function()
    rod(-l,l-1,.5,.5,0xd8b080) rod(l-1.5,l+3,1.35,.1,c,true)
    for k=-1,1,2 do quad(s,{-l+3,0,0},{-l,0,0},{-l-2,0,k*2},{-l+1,0,k*2},k<0 and 0xd8343a or bone,0,SHEEN) end
  end}
end

-- The tools of people who work. The name of a tool is its style too.
for name,q in pairs{
  pick={tip=12.5,line={11,-5,11,5},draw=function()
    rod(-4,11.4,.85,.85,wood) rod(9.8,12.5,1.3,1.25,d) grip(-3.6,-.4,.8,hide)
    both(11.2,.8,10.7,3.7,1.15,.95,c) both(10.7,3.7,8.8,6.6,.95,.1,c) both(11.9,1,11.4,3.6,.3,.25,e)
  end},
  rod={tip=18,line={4,0,16,0},draw=function()
    rod(-3.6,3,.85,.75,wood) rod(3,18,.6,.18,0xc89a5e) for i=0,2 do ring(5+i*4,.75,.35,d) end
    ball(s,1.2,0,-1.3,1.05,d) dot(s,1.2,0,-2.2,e,1.6)
    limb(s,17.6,0,0,12,0,-6.8,.3,.3,0xf0f0ff) ball(s,11.4,0,-7.6,1.3,0xe04a3a)
  end},
  torch={tip=9.5,line={8.4,0,10.4,0},flame=true,draw=function()
    rod(-4,6.4,.8,1,wood) rod(5.8,8.6,1.35,1.6,0x4a3630) ring(6.2,1.55,.55,d) ball(s,8.9,0,0,1.45,0xffc050,true)
  end}} do
  q.name,q.style,q.wide=name,name,1
  W[name]=q
end

-- Shields ----------------------------------------------------------------------------
-- c is the metal of the iron parts and p the colour of the field. A dark disc closes the back, where the hand holds the shield.
-- The option ring gives the half width, the half height and the middle of the path of the magic lights, when the usual path does not fit.
-- With the option torch, it is no shield but a torch: the number is the height of its flame over the hand. hold is the place of the hand
-- before the chest. The flame uses the nodes of the magic lights.
local B={}
A.shields,A.shieldOrder=B,{}
local p
local function shield(name,field,draw,o)
  o=o or {}
  o.name,o.field,o.draw=name,field,draw
  if not B[name] then A.shieldOrder[#A.shieldOrder+1]=name end
  B[name]=o
end
A.shield=shield
local function line(x,y,z,u,v,w,a,b,col,g) limb(s,x,y,z,u,v,w,a,b,col,g) end
local function back(y,z,h) egg(s,-.35,0,h or 0,.55,y,z,0x4a3222) end
local function rivet(x,y,z,col) dot(s,x,y,z,col or e,1.4,1.5,1.5) end
-- A field with an upright ridge in the middle. The list holds the ridge and the edge at each height, from the top.
-- A list that ends with the ridge alone gives a point.
local function field(l,col,col2)
  for k=-1,1,2 do for i=1,#l-5,5 do
    local a,b,g=k<0 and col2 or col,{l[i],0,l[i+1]},{l[i+2],k*l[i+3],l[i+4]}
    if l[i+7] then quad(s,b,g,{l[i+7],k*l[i+8],l[i+9]},{l[i+5],0,l[i+6]},a) else tri(s,b,g,{l[i+5],0,l[i+6]},a) end
  end end
end
-- An iron rim along points of y and z, on both sides.
local function rim(l,a,x) for k=-1,1,2 do for i=1,#l-3,2 do line(x or 0,k*l[i],l[i+1],x or 0,k*l[i+2],l[i+3],a,a,c) end end end
shield('buckler',0x7a4a2c,function()
  back(4.8,4.8) egg(s,0,0,0,.75,6,6,c) egg(s,.5,0,0,.9,5.1,5.1,p)
  for i=0,3 do local a=i*pi/2+pi/4 line(1.5,cos(a)*1.6,sin(a)*1.6,.75,cos(a)*5.1,sin(a)*5.1,.75,.5,d) rivet(1.2,cos(a)*4.4,sin(a)*4.4) end
  egg(s,1.3,0,0,.9,2.8,2.8,d) ball(s,1.6,0,0,1.95,c) line(3,0,0,5.6,0,0,.9,.1,e)
end,{ring={5.6,5.6,0}})
shield('round_shield',0x24508a,function()
  back(6,6) egg(s,0,0,0,.8,7.1,7.1,c) egg(s,.45,0,0,1,6.3,6.3,p)
  -- Two of the four fields have a second colour.
  local function at(a,q,x) return {x,cos(a)*q,sin(a)*q} end
  for i=0,1 do local a=i*pi quad(s,{1.75,0,0},at(a,6.1,.75),at(a+pi/4,6.1,.75),at(a+pi/2,6.1,.75),0xe8dcc0,.9) end
  for i=0,7 do local a=i*pi/4+pi/8 rivet(.8,cos(a)*6.7,sin(a)*6.7,d) end
  egg(s,1.5,0,0,.8,3.1,3.1,d) ball(s,1.9,0,0,2.3,c) line(3.6,0,0,5,0,0,1.1,.2,e)
end,{ring={6.6,6.6,0}})
shield('kite',0xc8242c,function()
  back(4.6,6.6,-.6)
  field({1.3,7.4,.1,5.2,6.2, 1.9,1,.1,5.6,.8, .5,-9.5},p,p)
  rim({0,7.7,5.4,6.4,5.8,1,3,-5.6,0,-9.8},.62)
  local function twig(y,z,u,v) line(2.1-math.abs(y)*.3,y,z,2-math.abs(u)*.3,u,v,.42,.26,f) end
  twig(0,-5,0,5.2) for k=-1,1,2 do twig(0,-1.6,3*k,1.8) twig(0,1.2,2.5*k,4.6) end
end)
shield('tower_shield',0x36589c,function()
  back(4.8,8.6)
  for k=-1,1 do
    local y0,y1,x0,x1=k*4-2,k*4+2,k<0 and 0 or 1.5,k>0 and 0 or 1.5
    quad(s,{x0,y0,k>0 and 9.4 or k<0 and 8.8 or 9.4},{x1,y1,k>0 and 8.8 or 9.4},{x1,y1,-9.6},{x0,y0,-9.6},p)
  end
  rim({0,9.8,6,8.9,6,-9.7},.66,.5) line(.6,-6,-9.7,.6,6,-9.7,.66,.66,c)
  -- A broad band and two chevrons.
  line(1.7,0,8.6,1.7,0,-9,1,1,d)
  for k=-1,1,2 do line(1.7,0,-7.4,.7,k*5,-3.4,.75,.6,f) line(1.7,0,4,.7,k*5,7.4,.75,.6,f) end
  egg(s,2,0,-1,1.5,3,3,d) ball(s,2.4,0,-1,2.1,c) line(4,0,-1,6,0,-1,1,.12,e)
end,{ring={5.6,9,0}})
shield('spiked_shield',0x3a3542,function()
  back(5.6,5.6) egg(s,0,0,0,.9,6.5,6.5,c) egg(s,.5,0,0,1.1,5.6,5.6,p)
  for i=0,7 do local a=i*pi/4 line(.5,cos(a)*5.6,sin(a)*5.6,1.4,cos(a)*(i%2==0 and 9.4 or 8.4),sin(a)*(i%2==0 and 9.4 or 8.4),1.05,.1,e) end
  for i=0,3 do local a=i*pi/2+pi/4 line(1.4,cos(a)*3.3,sin(a)*3.3,3.6,cos(a)*4,sin(a)*4,.85,.1,e) end
  egg(s,1.5,0,0,.8,2.4,2.4,d) line(1.6,0,0,7.4,0,0,1.7,.12,c)
end,{ring={6.4,6.4,0}})
shield('winged_shield',0x2f6ab0,function()
  back(3.6,6,-.6) egg(s,0,0,-.8,.9,4.5,7.6,f) egg(s,.5,0,-.8,1.3,3.7,6.7,p)
  for k=-1,1,2 do for i=0,3 do
    line(.9,k*2.4,3.4-i*2.1,.2,k*(9.2-i*.6),10-i*3.1,1.25,.35,i%2==0 and mix(c,0xffffff,.5) or c)
  end end
  for k=-1,1,2 do line(1.9,0,-6.4,1.3,k*2.6,-3.4,.5,.4,f) line(1.9,0,-3.8,1.4,k*2.8,-.6,.5,.4,f) end
  ball(s,2,0,1.6,1.7,r,true) line(1.8,0,3.4,1.2,0,6.6,.8,.2,f)
end)
shield('dread_shield',0x54404c,function()
  back(5,6.6,-.4) egg(s,0,0,0,1.1,6.2,7.6,c) egg(s,.7,0,0,1.5,5.3,6.8,p)
  for k=-1,1,2 do
    -- Horns, brows and eyes that burn.
    line(.6,k*3.8,5.4,1.2,k*7,7.8,1.35,1,bone) line(1.2,k*7,7.8,2.4,k*6.6,11,1,.12,bone)
    line(2.4,k*.8,1.9,1.7,k*4.4,4.4,.95,.75,c)
    tri(s,{2.6,k*1,1.2},{1.9,k*4,2.9},{2,k*3.6,.9},fire,.8,true)
    line(1.8,k*3.2,-4.6,2.6,k*2.9,-2.2,.6,.1,bone) line(2,k*1.4,-.9,2.8,k*1.4,-2.9,.6,.1,bone)
  end
  egg(s,1.7,0,-3,.9,3.5,2.3,ink) egg(s,2.1,0,-3.4,.7,2,1.1,0xd8301a,true) line(2.4,0,1.4,2.8,0,-.2,.7,.9,c)
end)
shield('thornwood_shield',0x6a4428,function()
  back(4.8,6.2)
  for i=-2,2 do line(.4-i*i*.12,i*2.1,-7+i*i*.6,.4-i*i*.12,i*2.1+.5,7-i*i*.5,1.35,1.2,i%2==0 and p or mix(p,ink,.22)) end
  for i=0,5 do
    local a,b=i*pi/3+.3,(i+1)*pi/3+.3
    line(1.2,cos(a)*5.6,sin(a)*6.6,1.2,cos(b)*5.6,sin(b)*6.6,.72,.62,0x3a5a2a)
    line(1.4,cos(a)*5.6,sin(a)*6.6,2,cos(a-.2)*8.6,sin(a-.2)*9.8,.7,.1,c)
  end
  tri(s,{2,-3.4,3.8},{2.4,-1.2,3.4},{2.6,-1,1.9},0x7ab84a,.6)
  ball(s,1.6,0,0,1.7,0x9aff5a,true)
end)
shield('skull_shield',0x2e2a38,function()
  back(5.4,6.4,-.3) egg(s,0,0,-.4,.9,6.4,7.6,c) egg(s,.5,0,-.4,1.1,5.6,6.8,p)
  egg(s,1.9,0,1.2,2,3.9,3.7,bone) egg(s,2,0,-2.8,1.4,2.3,1.9,0xe0d0a8) line(2.6,-2.6,-.9,2.6,2.6,-.9,.9,.9,bone)
  for k=-1,1,2 do
    egg(s,3.3,k*1.6,.9,1,1.15,1.05,ink) dot(s,4,k*1.6,.9,r,2.4,2,2) dot(s,3.4,k*.75,-3,ink,2,1,2)
    line(.8,k*4.6,5.2,1,k*7.6,8.6,1.2,.12,c) line(.8,k*4.4,-5.6,1,k*6.8,-8.6,1,.12,c)
  end
  dot(s,3.6,0,-.7,ink,2.4,2,2) dot(s,3.4,0,-3,ink,2,1,2)
end)
shield('drake_shield',0xb03028,function()
  back(4.6,6.6,-.6) egg(s,-.1,0,-.4,.8,6.3,8.3,c) egg(s,.4,0,-.4,1.2,5.4,7.4,mix(p,ink,.55))
  -- Each row of scales lies on the row below it.
  local row={1,-1.6,5,1,1.6,5, 2,-3.4,1.8,2,0,1.8,2,3.4,1.8, 1,-1.8,-1.4,1,1.8,-1.4, 2,0,-4.2}
  for i=1,#row,3 do
    local k,y,z=row[i],row[i+1],row[i+2]
    local x=1.7-y*y*.07-z*z*.012
    tri(s,{x,y-2.1,z+1.7},{x,y+2.1,z+1.7},{x+.7,y*.95,z-2.9},k==1 and p or mix(p,fire,.38),.6+z*.12)
  end
  -- An eye with a slit looks out of the scales.
  egg(s,2,0,.3,1.2,3.7,3.2,0x4a1018) egg(s,2.7,0,.3,.9,2.9,2.5,0xffd23a,true) line(3.8,0,.7,3.8,0,-.1,.5,.5,ink)
  for k=-1,1,2 do line(2.9,k*.4,2.6,1.9,k*4.4,3.6,1,.6,mix(p,ink,.3)) line(.6,k*4,6,1.2,k*6.6,10.2,1.3,.12,bone) end
  line(.4,0,-7,1,0,-10.6,1.2,.12,bone)
end)
shield('sun_shield',0xf0b93a,function()
  back(4.8,4.8) egg(s,.1,0,0,.9,5.7,5.7,c)
  for i=0,11 do local a=i*pi/6 local q=i%2==0 and 9.4 or 7.8 line(.3,cos(a)*5,sin(a)*5,.6,cos(a)*q,sin(a)*q,i%2==0 and 1.3 or 1.15,.1,i%2==0 and p or c) end
  egg(s,.6,0,0,1.2,4.7,4.7,p) egg(s,1.4,0,0,1,3.1,3.1,0xfff0b0,true) egg(s,2.1,0,0,.8,1.6,1.6,0xffffff,true)
end,{ring={6.6,6.6,0}})
shield('rune_shield',0x353a5c,function()
  back(4.6,6.6,-.4)
  for k=-1,1,2 do quad(s,{1.7,0,8.2},{.1,k*4.4,6.8},{.2,k*6.1,1},{1.5,0,-8.9},k<0 and mix(p,ink,.2) or p) end
  rim({0,8.4,4.6,7,6.2,1.4,3.1,-6.2,0,-9},.6)
  for k=-1,1,2 do line(2.5,0,5.6,1.8,k*2.8,1.8,.45,.45,r,true) line(1.8,k*2.8,1.8,2.7,0,-2,.45,.45,r,true) end
  ball(s,2.2,0,1.8,1.05,r,true) line(2.4,0,-3.4,1.9,0,-6.2,.7,.2,r,true)
end)
shield('crescent_shield',0x243a6a,function()
  -- The night is a dark disc behind the moon, so that the moon stands out before light armour.
  back(5,5.6,0) egg(s,0,0,-.4,.8,7.6,7.8,d) egg(s,.3,0,-.4,1,6.9,7.1,p)
  -- The horns of the moon point up and leave the disc.
  local moon=mix(c,0xffffff,.45)
  for k=-1,1,2 do
    line(1.5,0,-4.6,1.4,k*3.9,-3,1.95,1.85,moon) line(1.4,k*3.9,-3,1.2,k*5.4,1.4,1.85,1.45,moon) line(1.2,k*5.4,1.4,1.2,k*4.2,9.8,1.45,.12,moon)
    rivet(2.9,k*2.6,-3.9,d)
  end
  -- The moon holds a pearl of light.
  egg(s,1.1,0,1.4,.7,3,3,mix(p,r,.35)) ball(s,1.6,0,1.4,1.9,r,true)
end)
-- The quiver -------------------------------------------------------------------------
-- It hangs across the back of the node in work, and t is the height of the body. Its strap runs over the chest.
function A.quiver(rec,o,t)
  s=rec
  local w,trim=s.m.w or 1,o.fit or gold
  local function at(u) return -4,-2.2+5.4*u,-t-.2+(t+1.6)*u end
  local function part(u,v,a,b,col) local x,y,z=at(u) local i,j,k=at(v) limb(s,x,y,z,i,j,k,a,b,col) end
  part(0,1,1.5,2,0x6a3c22) part(.2,.24,1.78,1.8,trim) part(.92,1,2.2,2.25,0x8c5634)
  for j=-1,1 do
    limb(s,-4,3.2+j*.8,1.4,-4,4.4+j*1.3,4.2-j%2*.6,.36,.36,bone) limb(s,-4,4.1+j*1.2,3.6-j%2*.6,-4,5.4+j*1.7,6.6-j%2,.95,.6,j==0 and 0xf1e6c8 or 0xd8343a)
  end
  -- The strap of a skeleton lies on its ribs.
  local x,y=o.bones and 2 or 4.2*w,o.bones and 3.2 or 4.6*w
  limb(s,x*.24,-y*1.1,-t+1.8,x,-y*.26,-3,.7,.7,hide) limb(s,x,-y*.26,-3,x*.57,y*.78,1.2,.7,.7,hide) dot(s,x+.6,-y*.26,-3,trim,2,2,2)
end

-- Return the row of a shield. A field without a shape makes a round shield.
function A.guard(shape) return B[shape] or B.round_shield end
local usualRing={5.6,7.4,-.3}
-- Record the shield of a figure. The options name its shape, its field, its metal and the number of its magic marks.
function A.board(rec,o)
  local w=A.guard(o.board or o.kite and 'kite')
  s=rec
  c=o.rim or steel
  local warm=floor(c/65536)>c%256
  e=o.rimGlow and (warm and 0xffd98a or 0xf4fdff) or mix(c,0xffffff,.65)
  d,f,p=mix(c,ink,.5),o.crest or gold,o.shield or w.field
  r=o.rimGlow and (warm and 0xffc04a or 0xd8faff) or sky
  local m=s.m
  m.board,s.node=.42,GUARD
  pen.s,pen.c,pen.e,pen.d,pen.f,pen.r,pen.p=s,c,e,d,f,r,p
  w.draw(pen)
  if w.torch then
    -- A torch that is out has a head of coal.
    m.torch,m.burns,s.fine=w.torch,not o.out,true
    ball(s,0,0,w.torch-.4,1.5,o.out and 0x2a2024 or 0xffd070,not o.out)
    if m.burns then
      -- The foot of the flame is yellow and wide, so each side shows it. The tongue and a small one beside it are orange.
      bond(s,WARD,0,0,-.4,WARD+2,0,0,0,2,1.95,0xffd84a,true) bond(s,WARD+2,0,0,-.3,WARD+1,0,0,0,2.05,.15,0xff8420,true)
      bond(s,WARD+2,0,0,-1.2,WARD+3,0,0,0,1.5,.1,0xff6a1a,true)
    end
    return
  end
  -- Each magic mark is a small light with a tail that circles around the shield.
  local n=min(3,o.wards or 0)
  if n>0 then
    m.wards,m.ring,s.fine=n,w.ring or usualRing,true
    for i=0,n-1 do s.node=WARD+i limb(s,0,0,0,0,-.4,-3.4,1.1,.2,r,true) end
  end
end

-- Effects ----------------------------------------------------------------------------
-- Marks, flames, mist and drops of venom. Together they have at most 9 shapes.
local function effects(w,o)
  local m,left=s.m,9
  local l,base=w.line,w.heavy and LINK+3 or TOOL
  local x,z=l[3]-l[1],l[4]-l[2]
  local long=sqrt(x*x+z*z)
  local function on(u,level) return {l[1]+x*u,0,l[2]+z*u,base,level} end
  local n=w.runes and 0 or min(3,o.runes or 0)
  if n>0 then
    local q=w.sign or l
    local x,z=q[3]-q[1],q[4]-q[2]
    local len=sqrt(x*x+z*z)
    x,z=x/len,z/len
    for i=1,n do
      -- A mark is a sharp point of light.
      local u=len*(i-.5)/n
      local a,b,p=q[1]+x*u,q[2]+z*u,min(1.5,len/n*.42)
      tri(s,{a-x*p*.8-z*.9,.3,b-z*p*.8+x*.9},{a+x*p,.3,b+z*p},{a-x*p*.8+z*.9,.3,b-z*p*.8-x*.9},r,w.deep or 1.1,true)
    end
    left=left-n
  end
  if o.flame or w.flame then
    -- A short blade has small flames, so that they do not hide it.
    m.flame,left=min(1,.35+long*.065),left-3
    for i=0,2 do bond(s,FLAME+i,0,0,0,FLAME+3+i,0,0,0,1.35,.12,i==1 and 0xffe27a or i==2 and 0xffa030 or 0xff5a1e,true) end
  end
  if o.venom and left>=2 then
    m.drip,left=true,left-2
    for i=0,1 do bond(s,DROP+i,0,0,0,DROP+2+i,0,0,0,.3,.62,venom,true) end
  end
  if o.mist or w.mist then
    -- Cold air falls from the metal as a thin curtain, and two flakes of frost sink in it.
    if left>=2 then m.mist,left=true,left-2 for i=0,1 do bond(s,FROST+i,0,0,0,FROST+i,.6,0,0,.5,.45,0xe8fbff,true) end end
    if left>=4 then
      left=left-4
      -- On a long bow the mist hangs from the middle.
      local part=min(1,11/long)
      m.part=part
      local function edge(u) return on(.5+(u-.5)*part,12) end
      for i=0,1 do
        streak(s,edge(i/2),edge(i/2+.5),{0,0,0,MIST+i,1},0xc4f0ff)
        streak(s,{0,0,0,MIST+i,1},{0,0,0,MIST+i+1,1},edge(i/2+.5),0xc4f0ff)
      end
    end
  end
  if m.flame and left>=3 then for i=0,2 do streak(s,on(i/3,6),on((i+1)/3,6),{0,0,0,FLAME+3+i,1},fire) end end
end
-- Record the weapon of a figure. The options name its style, its shape and its colours.
function A.arm(rec,o)
  local w=A.find(o.weapon,o.shape)
  s=rec
  c=o.metal or w.stuff or steel
  -- blue is how cold the colour of the metal is. The marks are pale on a metal of their own colour.
  local blue=c%256-floor(c/65536)
  e=o.glow and (blue<0 and 0xffd98a or 0xf4fdff) or mix(c,0xffffff,.65)
  d,f=mix(c,ink,.5),o.fit or gold
  -- Copper is as brown as light wood, so a warm metal gets a dark shaft.
  wood=blue<-60 and 0x573526 or 0x8a5a34
  r=o.rune or o.flame and (blue<-60 and 0xfff0a0 or 0xffa62a) or o.mist and (blue>60 and 0xe8fdff or 0x4ab4ff) or sky
  s.m.held,s.node=w,TOOL
  -- At rest the edge turns outward. These angles keep it 16 degrees or more away from the viewer in all 8 directions.
  -- A crossbow lies flat in the hand.
  local style=o.weapon
  local great=style=='double' or style=='hammer'
  if style~='cross' then s.m.roll,s.m.flat=not o.mount and (style=='sword' and -.25 or great and .14) or -.38,great and 1.05 or .72 end
  pen.s,pen.c,pen.e,pen.d,pen.f,pen.r=s,c,e,d,f,r
  w.draw(pen)
  if w.string then for k=-1,1,2 do bond(s,TOOL,-1.6,0,k*w.string,WIRE,0,0,0,.3,.3,w.thread or w.glow and fire or bone) end end
  if s.m.ranged then
    -- The head of the arrow burns, freezes or drips like the bow.
    local hot=o.venom and venom or o.flame and fire or o.mist and sky
    bond(s,NOCK,0,0,0,ARROW,0,0,0,.5,.45,bone) bond(s,ARROW,0,0,0,ARROW,3.4,0,0,1.15,.12,hot or 0xd4dcea,hot and true or nil)
  end
  s.node=TOOL
  effects(w,o)
  local m=s.m
  s.fine=s.fine or m.flame or m.mist or m.drip or w.hang~=nil or nil
end

-- Movement ---------------------------------------------------------------------------
local CE,SE=cos(pi/6),sin(pi/6)
-- Move a node on the picture: x to the right and h up against the pull of the earth.
local function lift(n,x,h)
  local q,k=N+n*12,Rig.k
  q[3],q[7],q[11]=q[3]+x*k,q[7]-h*CE*k,q[11]+h*SE*k
end
-- The air that a body meets on its way pushes flames and mist back by u pixels.
local function drift(n,u)
  local q=N+n*12
  q[3],q[7],q[11]=q[3]-N[0]*u,q[7]-N[4]*u,q[11]-N[8]*u
end
-- A chain or a band hangs from a point of the weapon. In a blow it follows the weapon.
local function hang(w,p)
  local h=w.hang
  local k=Rig.k
  local t=N+TOOL*12
  local pull=w.heavy and min(1,.3*p.wind+p.hit+.75*p.follow) or .5*p.hit
  local late=w.heavy and .7*p.wind+.35*p.hit-.25*p.follow or p.wind-p.follow
  local wave=sin(TAU*p.step)*.4*p.pace+(w.heavy and .06 or .3)*sin(TAU*p.time)
  local a,b,q=t[0]*pull+t[2]*late+wave*k,t[4]*pull+t[6]*late+CE*k*(1-pull),t[8]*pull+t[10]*late-SE*k*(1-pull)
  local l=k/sqrt(a*a+b*b+q*q)
  a,b,q=a*l,b*l,q*l
  local n,len=h[3],h[4]
  spot(LINK,TOOL,h[1],0,h[2])
  for i=1,n do
    -- The first links still follow the handle, so the chain has a bend.
    local g=len*i/n
    spot(LINK+i,TOOL,h[1]+(1-i/n)*.8,0,h[2])
    local q2=N+(LINK+i)*12
    q2[3],q2[7],q2[11]=q2[3]+a*g,q2[7]+b*g,q2[11]+q*g
  end
end
-- A blade with its edge to the viewer is a thin line. So the wrist turns it at rest until the flat side shows two thirds of its width.
-- A great weapon shows more, because its head is long.
-- The turn follows the facing and not the swing of the arm, so that the blade stays steady in a walk.
local function wrist(m)
  if not m.ux then
    -- The axes y and z of the weapon at rest, measured from the body.
    local x,y,z=m.r.dx,m.r.dy,m.r.dz
    if m.ranged then x,y,z=1,0,0 end
    local l=1/sqrt(x*x+y*y+z*z)
    x,y,z=x*l,y*l,z*l
    l=1/sqrt(max(1e-4,1-y*y))
    local a,b,q=-y*x*l,(1-y*y)*l,-y*z*l
    m.ux,m.uy,m.uz,m.wx,m.wy,m.wz=a,b,q,y*q-z*b,z*a-x*q,x*b-y*a
  end
  -- a is the angle between the flat side and the viewer, and 0 shows only the edge.
  local a=atan2(N[8]*m.ux+N[9]*m.uy+N[10]*m.uz,N[8]*m.wx+N[9]*m.wy+N[10]*m.wz)
  local t=a+m.roll
  if t>pi then t=t-TAU elseif t<-pi then t=t+TAU end
  local b=abs(t)
  local q=min(b,pi-b)
  local flat=m.flat
  if q>=flat then return m.roll end
  q=q<.28 and q*flat/.28 or flat
  if b>pi/2 then q=pi-q end
  return (t<0 and -q or q)-t+m.roll
end
-- Call this after the pose placed the nodes TOOL and GUARD.
function A.move(rec,p)
  local m=rec.m
  if m.torch then
    -- The torch leans away from the body. Its flame always rises, and it bends back when the hero walks.
    if m.board then joint(GUARD,GUARD,0,0,0,0,.2,-.2) end
    if m.burns then
      local t=p.time*4.7+p.step*2
      local wave,low,back=sin(TAU*t),sin(TAU*(t*1.7+.3)),-(1.3*p.pace+1.5*p.run)*N[0]/Rig.k
      for i=0,3 do spot(WARD+i,GUARD,0,0,m.torch) Z[WARD+i]=Z[GUARD] end
      lift(WARD+2,back*.5+wave*.25,2.3+.4*low) lift(WARD+1,wave*1.1+back*1.7,7.4+1.6*low) lift(WARD+3,back*1.3-1.5*wave,4.4-1.4*low)
    end
  elseif m.board then joint(GUARD,GUARD,1.2,-.6,0,m.board,0,0) stretch(GUARD,1,1.08,1.08) end
  if m.wards then
    local q=m.ring
    for i=0,m.wards-1 do
      local a=TAU*(p.time*.5+i/m.wards)
      joint(WARD+i,GUARD,2.2,cos(a)*q[1],sin(a)*q[2]+q[3],0,0,a)
      Z[WARD+i]=Z[GUARD]
    end
  end
  local w=m.held
  if not w then return end
  -- At rest the flat side turns a little to the viewer. In a blow the edge leads.
  local act=p.wind+p.hit+p.follow
  if m.roll and act<1 then joint(TOOL,TOOL,0,0,0,0,0,wrist(m)*(1-act)) end
  if m.ranged then
    -- ARROW is the end of the shaft. At the release it moves forward with the string.
    spot(ARROW,TOOL,6+(p.hit>0 and p.follow==0 and 8.4*(1-min(1,p.wind*1.4)) or 0),0,0) Z[ARROW]=Z[NOCK]
  end
  if w.wide~=1 then stretch(TOOL,1,.5+.5*w.wide,w.wide) end
  -- A pose can hide the weapon with Z. Its small shapes hide with it.
  local shown=Z[TOOL]
  if w.hang then hang(w,p) for i=LINK,LINK+w.hang[3] do Z[i]=shown end end
  if not (m.flame or m.mist or m.drip) then return end
  local l,base=w.line,w.heavy and LINK+3 or TOOL
  local x,z,fat,low=l[3]-l[1],l[4]-l[2],w.fat or 0,w.low or w.fat or 0
  -- up is 0 for a level blade and 1 for an upright blade. An upright blade hides what is behind it, so its effects move to the sides.
  local q=N+base*12
  local dx,dy=x*q[0]+z*q[2],x*q[4]+z*q[6]
  local up=abs(dy)/(abs(dx)+abs(dy)+.01)
  -- The slow clock starts again at 4 and the stride at 1. The shapes have made whole rounds then, so they do not jump.
  local t,slow=p.time*3+p.step,p.time*1.5+p.step
  -- The ground stops the cold air and the drops below a weapon that lies on it.
  local deep,wind=1-.4*p.fall,p.pace*(1.5+2.5*min(1,p.run))
  if m.flame then
    for i=0,2 do
      local u=(t+i*.37)%1
      local k=sin(pi*u)
      local v=u*.9+.05
      spot(FLAME+i,base,l[1]+x*v,0,l[2]+z*v) spot(FLAME+3+i,base,l[1]+x*u*.95,0,l[2]+z*u*.95)
      local side,size=(i-1)*up,m.flame
      lift(FLAME+i,1.7*side,fat*.7) lift(FLAME+3+i,3.4*side+sin(TAU*(t+i*.3)),fat+(2.6+4*k)*size) drift(FLAME+3+i,wind*(.4+.6*k)*size)
      Z[FLAME+i]=(.5+.6*k)*size*shown
    end
  end
  if m.mist then
    -- The cold air gathers at the lower end of an upright blade and spreads to both sides.
    local part=m.part or 1
    for i=0,2 do
      local u=.5+(i*.5*(1-up)+(dy>0 and up or 0)-.5)*part
      spot(MIST+i,base,l[1]+x*u,0,l[2]+z*u)
      lift(MIST+i,(i-1)*(3+4.5*up)+1.6*sin(TAU*(p.time+i*.3)),-low-(5+(i==1 and 3 or -1)*up+1.2*sin(TAU*(p.time*2+i*.4)))*deep) drift(MIST+i,wind)
      Z[MIST+i]=shown
    end
    for i=0,1 do
      local u=(slow+i*.5+.2)%1
      spot(FROST+i,base,l[1]+x*(.25+.45*i),0,l[2]+z*(.25+.45*i))
      lift(FROST+i,(i*2-1)*(1.6+2.2*u)+sin(TAU*u),-low-1-6.5*u*deep) drift(FROST+i,wind*u)
      Z[FROST+i]=shown
    end
  end
  if m.drip then
    for i=0,1 do
      local u=(slow+i*.5)%1
      local v=.25+.5*i
      spot(DROP+i,base,l[1]+x*v,0,l[2]+z*v) spot(DROP+2+i,base,l[1]+x*v,0,l[2]+z*v)
      lift(DROP+i,0,-low-.8-5*u*u*deep) lift(DROP+2+i,0,-low-1.7-5*u*u*deep)
      Z[DROP+i]=(1-u*.3)*shown
    end
  end
end

-- A weapon or a shield that lies on the ground. It is a model of its own, and it falls flat from the height of a hand.
A.lying={
  build=function(rec,o)
    local m=rec.m
    if o.weapon then
      A.arm(rec,o)
      local a,b=0,0
      for _,q in ipairs(rec.limbs) do if q[9]==TOOL and q[10]==TOOL then a,b=min(a,q[1],q[5]),max(b,q[1],q[5]) end end
      -- A heavy head lies on its side, so the shaft leans.
      local fat=m.held.fat or .6
      m.mid,m.high,m.lean=(a+b)/2,(fat+.6)/2,atan2(fat-.6,b-a)
      -- An arrow that missed sticks in the ground with its point.
      if o.stuck then m.mid,m.high,m.lean=b-1.5,0,-.95 end
    else A.board(rec,o) end
    m.roll,m.board=nil,nil
  end,
  move=function(rec,p)
    local m,up=rec.m,1-p.fall
    local w=m.held
    if not w then joint(GUARD,0,0,0,.7+13*up,0,-pi/2-1.3*up,0) A.move(rec,p) return end
    joint(TOOL,0,0,0,m.high+13*up,1.6*up,-m.lean+1.1*up,w.style=='cross' and 0 or pi/2)
    spot(TOOL,TOOL,-m.mid,0,0)
    if w.string then spot(WIRE,TOOL,-1.6,0,0) end
    -- A chain lies along the ground, as in a blow.
    local hit=p.hit
    p.hit=1 A.move(rec,p) p.hit=hit
  end,
}

-- Pictures ---------------------------------------------------------------------------
local calm={step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=.3,fall=0,roll=0,low=0,trail=0,u=0,k=0}
local shafts={spear=true,staff=true,hammer=true}
-- Lay one weapon or shield out for a picture. Return its look, the list of its shapes and their number.
local function lay(weapon,row,o,k,turn,tilt,whole)
  local view=row.view
  short=not whole and weapon and (row.shaft or shafts[row.style]) and (view and view[3] or -2) or nil
  local look=Rig.record({build=weapon and A.arm or A.board},o)
  short=nil
  Rig.view(0,k)
  local q=N+(weapon and TOOL or GUARD)*12
  local a,b=math.rad(turn or view and view[1] or (weapon and 45 or -22)),math.rad(tilt or view and view[2] or 20)
  local ca,sa,cb,sb=cos(a)*k,sin(a)*k,cos(b),sin(b)
  if weapon then
    q[0],q[1],q[2]=ca,-sa*sb,-sa*cb
    q[4],q[5],q[6]=-sa,-ca*sb,-ca*cb
    q[8],q[9],q[10]=0,-cb*k,sb*k
  else
    q[0],q[1],q[2]=sa,ca,0
    q[4],q[5],q[6]=ca*sb,-sa*sb,-cb*k
    q[8],q[9],q[10]=ca*cb,-sa*cb,sb*k
  end
  q[3],q[7],q[11]=0,0,0
  if weapon and look.m.held.string then spot(WIRE,TOOL,-1.6,0,0) end
  look.m.board,look.m.roll=nil,nil
  A.move(look,calm)
  local list=ffi.new('tk_shape[?]',max(1,look.count))
  return look,list,Rig.trace(look,list,0)
end
-- Return the scale that gives an icon this number of pixels, and the place of its middle from the hand.
-- The metal and the marks do not count, so a weapon has the same size with flames and without them.
function A.scale(kind,name,size)
  local weapon=kind=='weapon'
  local row=weapon and W[name] or B[name]
  local fit=row[size]
  if not fit then
    lay(weapon,row,weapon and {weapon=row.style,shape=name} or {board=name},1)
    local x0,y0,x1,y1=Rig.bounds()
    -- The outline takes one pixel on each side, and a thin point can take half a pixel more.
    local k=(size-2.5)/max(x1-x0,y1-y0)
    fit={k,floor((x0+x1)*k/2+.5),floor((y0+y1)*k/2+.5)}
    row[size]=fit
  end
  return fit[1],fit[2],fit[3]
end
-- Draw one weapon or shield alone, for an icon. k is the number of pixels for one unit.
-- turn lifts the tip of a weapon against the clock, and tilt turns the flat side away from the viewer, both in degrees.
-- Return the surface and the number of shapes.
function A.picture(kind,name,o,k,w,h,turn,tilt,whole)
  local S=require 'sculpt'
  local weapon=kind=='weapon'
  local row=weapon and W[name] or B[name]
  if weapon then o.shape,o.weapon=name,row.style else o.board=name end
  local look,list,n=lay(weapon,row,o,k,turn,tilt,whole)
  local x0,y0,x1,y1=Rig.bounds()
  local surface=S.new(w,h,floor(w/2-(x0+x1)/2+.5),floor(h/2-(y0+y1)/2+.5))
  S.clear(surface) S.face(surface,0)
  surface.density=2
  S.paint(surface,list,0,n) S.outline(surface)
  return surface,look.count
end
-- The branches of a pose are not worth the work of the compiler.
if jit then jit.off(A.move) end
return A
