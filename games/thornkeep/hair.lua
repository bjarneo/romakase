-- The cuts of hair and the beards of people. clothes.lua calls draw and beard after the hat of a figure.
-- A cut must have an outline of its own, because the head is only twelve pixels wide on the handheld. The strands of one piece share
-- a number, so no ink runs between them.
local Rig=require 'rig'
local H={}
local cos,sin,abs,pi=math.cos,math.sin,math.abs,math.pi
-- The names are the values of the options style and whiskers, in the order of the creation screen. A save holds the number of a cut,
-- so a new cut goes to the end. label is the name that the player reads.
H.styles,H.beards={},{}
local cuts,chins,label={},{},{}
H.cuts,H.label=cuts,label
local function cut(name,text,draw,o) H.styles[#H.styles+1]=name cuts[name],label[name]=o or {},text cuts[name].draw=draw end
local function chin(name,text,draw) H.beards[#H.beards+1]=name chins[name],label['beard_'..name]=draw or false,text end

local p                    -- The pen of clothes.lua.
local s,y0,k               -- The record of the figure, the place of the head, and its size against the head of a person.
local a,b,dark,plain       -- The colour of the hair, a light and a dark form of it, and its 24 bits.
local o                    -- The options of the look.
local HEAD=4
local function E(x,y,z,u,v,w,c) Rig.egg(s,x*k,y0+y*k,z*k,u*k,v*k,w*k,c or a) end
local function L(x,y,z,u,v,w,q,r,c) Rig.limb(s,x*k,y0+y*k,z*k,u*k,y0+v*k,w*k,q*k,(r or q)*k,c or a) end
-- A strand that swings. t holds the length, the number of the links, how easily the air lifts it, and how far it stands off the back.
local function T(x,y,z,len,r,c,t)
  t=t or {}
  local radii={}
  for i,v in ipairs(r) do radii[i]=v*k end
  local n=p.rope({node=t.node or HEAD,x=x*k,y=y0+y*k,z=z*k,len=len*k,links=#r-1,lift=t.lift or .7,off=t.off or .34},radii,c or a)
  s.node=HEAD
  return n+#r-1
end
-- Give all limbs after this number the same id.
local function join(first) for i=first+2,#s.limbs do s.limbs[i].id=s.limbs[first+1].id end end
local function sides(f) f(-1) f(1) end
local function ribbon() return o.ribbon or 0xc83a4a end
-- The hair on the skull. Below a hat, only its lower part shows.
local function cap(open) if open then E(-.62,0,1.2,2.95,2.86,2.62) else E(-1.05,0,.3,2.8,3,2) end end
-- Hair that lies tight on the head, for all cuts that lead it away from the brow.
local function tight(open) if open then E(-.5,0,1,2.78,2.72,2.44) else E(-1.05,0,.3,2.7,2.86,2) end end
-- Hair of a few days on a shaved head lets the skin show through.
local function shaved(open) E(-.2,0,open and .72 or .2,2.62,2.58,open and 2.46 or 1.9,p.mix(o.skin or 0xe0a878,plain,.4)) end
-- A braid of thick and thin links, with a ribbon at its end.
local function plait(x,y,z,len,r,t)
  t=t or {}
  local n=p.tail{node=t.node or HEAD,x=x*k,y=y0+y*k,z=z*k,len=len*k,links=3,lift=t.lift or .6,off=t.off}
  for i=0,2 do Rig.bond(s,n+i,0,0,-.2,n+i+1,0,0,.4,(r-i*.1)*k,(r-.15-i*.12)*k,i%2==0 and b or a) end
  Rig.bond(s,n+3,0,0,0,n+3,0,0,-1.1,(r-.4)*k,(r-.8)*k,ribbon())
  s.node=HEAD
end
-- Two curtains of hair from the parting to the shoulders.
local function curtains(open,low,r)
  sides(function(j)
    local n=#s.limbs
    if open then L(1.15,j*.55,3,.9,j*2.35,1.3,.95,1) end
    L(.7,j*2.6,1,-.1,j*2.95,low,r or 1.1,(r or 1.1)*.85)
    join(n)
  end)
end

cut('short','Short',function(open)
  cap(open)
  E(-2.2,0,-.6,1.35,2.4,1.55,dark)
  if not open then return end
  L(1.7,-1.9,2.2,2.05,.9,2.35,.7,.62,b) L(.9,-.6,3.2,1.75,1.8,2.1,.8,.55)
  sides(function(j) L(.35,j*2.62,1,.5,j*2.56,-.5,.55,.38) end)
end)
cut('long','Long',function(open)
  cap(open)
  curtains(open,-3.4)
  E(-1.95,0,-1.3,1.8,2.85,2.8)
  if o.long=='waist' then
    -- Very long hair lies on the back, and a strand falls over each shoulder.
    local g=p.strand(o.strand or p.light(plain,.14))
    Rig.bond(s,HEAD,-2.5*k,y0,-2.4*k,3,-4.7,0,-5.6,2.8*k,1.55*k,a)
    sides(function(j) Rig.bond(s,HEAD,.3*k,y0+j*2.75*k,-.2*k,3,2.7,j*3.3,-3.4,1.2*k,.6*k,g) end)
    return
  end
  -- A cloak or a blanket holds the ends of the hair.
  local short=(s.m.cape or s.m.shawl) and .5 or 1
  local n=#s.limbs
  T(-2.6,1.1,-2,5.6*short,{1.7,1.45,.6}) T(-2.6,-1.1,-2,5.2*short,{1.7,1.4,.6})
  join(n)
end,{long=true})
cut('bald','Bald')
cut('tied','Tied back',function(open)
  tight(open)
  if open then sides(function(j) L(1.75,j*1,2.35,-1.6,j*1.5,2.5,.62,.75,b) end) L(1.9,-.9,2.2,2.3,-1.9,.5,.42,.2) end
  E(-3.1,0,.7,1,1.05,1,ribbon())
  T(-3.8,0,.7,8.6,{.95,1.6,1.3,.35},a,{lift=1.2})
end,{ears=true})
cut('braids','Braids',function(open)
  cap(open)
  if open then L(1.05,-1.5,2.6,1.05,1.5,2.6,.95,.95,b) end
  sides(function(j) L(.6,j*2.5,1.5,.1,j*3,-1.4,.95,.9) plait(.2,j*3.15,-1.5,7.4,1.2) end)
end,{long=true})
cut('curls','Curls',function(open)
  cap(open)
  if open then for i=0,4 do local v=(i-2)*.72 E(.1+cos(v)*1.8,sin(v)*2.7,2.9-abs(i-2)*.4,1.25,1.3,1.2,i%2==0 and a or b) end E(-1.3,0,3.4,1.7,1.9,1.3,b) end
  sides(function(j) E(-.6,j*3.05,.1,1.5,1.15,1.5,j>0 and a or b) E(-2.1,j*2.2,-1.5,1.5,1.4,1.5,j>0 and b or dark) end)
  E(-3,0,.2,1.4,1.8,1.7)
end)
cut('topknot','Topknot',function(open)
  tight(open)
  E(-2.3,0,-.5,1.2,2.3,1.2,dark)
  if open then E(-1.2,0,3.7,1,1,.7,ribbon()) E(-1.6,0,5,1.65,1.6,1.45,b) else E(-3.5,0,-.4,1.4,1.5,1.4,b) end
end,{ears=true})
cut('crest','Crest',function(open)
  shaved(open)
  if open then
    -- The crest runs from the brow to the neck.
    local n=#s.limbs
    for i=0,5 do local v=.8+i*.42 local r=i<4 and 4.9 or 4.3 L(cos(v)*2.3-.2,0,sin(v)*2.3+.5,cos(v)*r-.7,0,sin(v)*r+.5,1.05,.62,a) end
    join(n)
    L(2.1,0,2.2,-.9,0,3.5,.55,.55,b)
  else L(-2.4,0,1,-3.4,0,-1.6,.9,.6) end
end,{ears=true})
cut('bowl','Bowl cut',function(open)
  if open then E(-.55,0,1.45,3.1,3.15,2.6) L(1.95,-1.8,2.05,1.95,1.8,2.05,.72,.72,b) end
  sides(function(j) E(-.35,j*2.05,.1,2.1,1.25,1.35) end)
  E(-1.9,0,-.1,1.5,2.75,1.6,dark)
end)
cut('buns','Two buns',function(open)
  tight(open)
  if open then
    sides(function(j) L(1.7,j*.4,2.7,.2,j*2.1,2,.8,.8,b) E(-.7,j*2.3,3.1,.9,.9,.8,ribbon()) E(-.8,j*3,4,1.6,1.6,1.55,a) end)
  else sides(function(j) E(-1.8,j*2.9,-.8,1.5,1.4,1.5,a) end) end
  E(-2.2,0,-.5,1.2,2.2,1.2,dark)
end,{ears=true})
cut('halo','Cloud',function(open)
  if open then
    E(-1,0,2.1,3.7,4.15,3.5)
    sides(function(j) E(-.9,j*2.9,.6,2.3,1.6,2.4,j>0 and a or b) end)
    E(-1.2,0,4.6,2,2.3,1.6,b) E(-2.9,0,.3,1.9,2.9,2.4,dark)
  else E(-1.4,0,-.1,2.9,3.9,2.3) end
end)
cut('thin','Thin on top',function(open)
  sides(function(j) E(-1,j*2.3,.35,1.7,.9,1.5) end)
  E(-2.05,0,-.1,1.15,2.5,1.75,dark)
  if open then L(.6,-1.2,2.95,-.8,1.5,2.95,.3,.25,b) end
end,{ears=true})
cut('tails','Two tails',function(open)
  tight(open)
  if open then sides(function(j) L(1.7,j*.4,2.7,.2,j*2.1,2,.8,.8,b) end) end
  sides(function(j)
    E(-.9,j*2.8,open and 1.9 or -.3,.9,.75,.9,ribbon())
    T(-1.1,j*3.6,open and 1.9 or -.5,7.4,{1,1.65,1.25,.3},a,{lift=.9,off=.2})
  end)
end,{ears=true})
cut('spikes','Spikes',function(open)
  cap(open)
  E(-2.2,0,-.6,1.3,2.3,1.4,dark)
  if not open then return end
  local n=#s.limbs
  L(1.2,-1.1,2.8,3.1,-1.7,4.2,.95,.12) L(1.1,1,2.9,3,.9,4.8,.95,.12) L(-.2,0,3.4,.2,-.3,6.3,1.1,.12) L(-.6,-1.8,2.6,-.9,-3.9,4.9,1,.12) L(-.6,1.8,2.6,-1,3.6,5.2,1,.12)
  L(-2.2,.4,2.5,-4.4,.9,4.6,1.1,.12) L(-2.7,0,.8,-5,-.4,1.4,1.05,.12)
  join(n)
end)
cut('mane','Mane',function(open)
  if open then E(-.9,0,1.5,3.1,3.35,2.9) L(1.1,-.3,3.4,1.9,-2.6,1.6,.9,.6,b) L(1,.4,3.5,1.6,2.8,1.4,.95,.6) else E(-1.2,0,.2,2.8,3.3,2.2) end
  local n=#s.limbs
  sides(function(j) L(.1,j*2.9,.9,.4,j*3.7,-2.2,1.35,.2) L(-1.4,j*2.9,-.2,-1.6,j*4.1,-3.6,1.5,.2) end)
  T(-2.6,0,-.6,8,{2.3,2.3,1.7,.3},a,{off=.42})
  join(n)
end,{long=true})
cut('wreath','Braided crown',function(open)
  tight(open)
  E(-2.2,0,-.6,1.2,2.2,1.3,dark)
  if open then for i=0,8 do local v=i*2*pi/9 E(-.35+cos(v)*2.35,sin(v)*2.45,2.2-cos(v)*.35,1.05,1.05,.85,i%2==0 and b or a) end
  else E(-3.2,0,-.6,1.2,1.6,1.2,b) end
end,{ears=true})
cut('swept','Swept aside',function(open)
  -- The right side is shaved, and all hair falls to the left.
  shaved(open)
  local n=#s.limbs
  if open then E(-.5,.55,1.5,2.75,2.4,2.4) L(1.6,-1,2.8,1.5,2.4,1.5,1,1,b) end
  L(.8,2.5,1.2,.7,3,-3,1.25,.55) L(-.6,2.6,.8,-.8,3.1,-3.6,1.4,.6) L(-1.9,1.6,.5,-2.3,2,-3,1.4,.6)
  join(n+(open and 1 or 0))
end,{ears=true})
cut('flowing','Flowing',function(open)
  cap(open)
  curtains(open,-2.6,.95)
  local short=(s.m.cape or s.m.shawl) and .55 or 1
  local n=#s.limbs
  for j=-1,1 do T(-2.1-.2*(1-j*j),j*1.9,.1,(13.4-1.8*j*j)*short,j==0 and {1.9,2.05,1.6,.35} or {1.9,1.95,.4},a,{lift=.75,off=.3}) end
  join(n)
end,{long=true})
cut('waves','Waves',function(open)
  cap(open)
  if open then L(1.2,-.7,3.2,1.6,2.1,1.9,1.05,.9,b) L(1.4,-1,2.9,1.2,-2.5,1.6,.9,.9) end
  sides(function(j) E(.3,j*2.9,.4,1.35,1.05,1.3,j>0 and b or a) E(-.2,j*3.4,-1.4,1.5,1.25,1.4,j>0 and a or b) E(.2,j*3.3,-3.1,1.35,1.15,1.2,j>0 and b or a) end)
  E(-2.2,0,-.8,1.7,2.9,2.2) E(-2.8,1.3,-3,1.6,1.7,1.6,dark) E(-2.8,-1.3,-3.1,1.6,1.7,1.6)
end,{long=true})
cut('warrior','Warrior braid',function(open)
  shaved(open)
  if open then
    local n=#s.limbs
    L(1.9,0,2.5,-.2,0,3.6,1.15,1.3) L(-.2,0,3.6,-2.6,0,2.1,1.3,1.2)
    join(n)
    for i=0,2 do E(1.2-i*1.5,0,3.55+(i==1 and .5 or 0)-(i==2 and .1 or 0),.75,1.25,.55,b) end
  end
  plait(-3,0,open and 1.4 or -.2,9.5,1.35,{lift=.9,off=.36})
end,{ears=true})

chin('none','None')
chin('stubble','Stubble',function() E(.62,0,-1.65,1.95,2.12,1.5,p.mix(o.skin or 0xe0a878,plain,.32)) end)
local function lips(low,wide) sides(function(j) L(2.62,j*.3,-1.05,2.2,j*wide,low,.52,.34,b) end) end
local function whole() E(1.05,0,-2.3,1.65,2.1,1.9) sides(function(j) L(.3,j*2.4,-.1,1.2,j*1.75,-1.9,.6,.8) end) end
chin('full','Full',function() whole() lips(-1.6,1.6) end)
chin('braided','Braided',function()
  whole() lips(-1.6,1.6)
  L(1.9,0,-3.4,2.1,0,-6,1.05,.7,b) E(2.1,0,-6.2,.8,.8,.8,0xf0b93a) L(2.1,0,-6.6,2,0,-7.8,.6,.3)
end)
chin('moustache','Moustache',function() lips(-1.95,2.2) end)
chin('long','Long',function()
  whole() lips(-1.8,1.8)
  -- The beard lies on the breast and swings a little.
  T(1.8,0,-2.6,8.6,{1.75,1.7,1.25,.25},a,{lift=.3,off=0})
end)
chin('goatee','Goatee',function() lips(-1.7,1.1) E(2,0,-2.75,.75,.95,1.25) end)
chin('forked','Forked',function() whole() lips(-1.7,1.8) sides(function(j) L(1.8,j*.8,-3.2,2.2,j*1.7,-6.4,1.05,.2,j>0 and a or b) end) end)
chin('whiskers','Side whiskers',function() sides(function(j) E(.75,j*2.15,-1,1.15,.72,1.6) end) lips(-1.5,1.9) end)
chin('pointed','Pointed',function() lips(-1.35,2) L(2,0,-2.4,2.35,0,-4.6,.8,.2) end)

-- Return true when the ears of a look show. The other cuts and the hats cover them.
function H.ears(look)
  local style=look.style or look.long and 'long' or 'short'
  if not look.hair or style=='bald' then return not look.helm end
  return not look.helm and cuts[style] and cuts[style].ears or false
end
-- mode is 'full' without a hat, 'low' below a hat that covers the top of the head, and 'front' in a hood.
function H.draw(pen,rec,look,y,mode)
  local c=cuts[look.style or look.long and 'long' or 'short'] or cuts.short
  if not look.hair or not c.draw then return end
  p,s,o,y0,k=pen,rec,look,y,rec.m.brow
  plain=look.hair
  a,b,dark=p.strand(plain),p.strand(p.light(plain,.14)),p.strand(p.shade(plain,.3))
  s.node=HEAD
  if mode~='front' then return c.draw(mode=='full') end
  -- Below a hood only two strands show, and a coif shows the hair above the brow.
  if o.helm=='coif' then sides(function(j) L(2.35,j*.2,2.7,1.6,j*2.3,1.5,.75,.7,b) end) end
  if c.long then
    local x=o.helm=='coif' and .3 or 1.5
    sides(function(j) L(x,j*2.7,.6,x-.1,j*3,-4.2,.85,.5) end)
  end
end
function H.beard(pen,rec,look,y)
  local kind=look.whiskers or look.beard and 'full'
  plain=look.beard or look.hair
  if not plain or not kind or not chins[kind] then return end
  p,s,o,y0,k=pen,rec,look,y,rec.m.brow
  a,b,dark=p.strand(plain),p.strand(p.light(plain,.16)),p.strand(p.shade(plain,.3))
  s.node=HEAD
  chins[kind]()
end
return H
