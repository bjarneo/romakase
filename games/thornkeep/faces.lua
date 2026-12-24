-- The faces of people: a skull with a jaw, a nose, ears, brows, eyes and a mouth.
-- A face is about ten pixels wide on the handheld, so each part is one or two pixels. The points sit a little inside the skin. Their
-- bias lifts them just over it, so the far eye goes away when the head turns, and nothing stands out of the outline.
local Rig,Hair=require 'rig',require 'hair'
local F={}
local egg,limb,dot=Rig.egg,Rig.limb,Rig.dot
local floor,sqrt,max=math.floor,math.sqrt,math.max
-- The measures of a face. An absent number has the value of the first row.
--   jaw     half the width of the jaw, and chin how far it stands to the front
--   low     how deep the chin is
--   nose    the length of the nose, and wide its width
--   brow    the height of the brows, thick their width in pixels, and frown lowers their inner ends
--   lips    the width of the mouth in pixels, and lip its colour against the skin from 0 to 1
--   blush   red cheeks from 0 to 1
--   mark    a thing on the skin: freckles, scar, lines, stripe or tears
F.list={
  {name='Calm',jaw=1.95,chin=.55,low=1.65,nose=.55,wide=.5,brow=1.35,thick=2,frown=0,lips=2,lip=.55,blush=.12},
  {name='Gentle',jaw=1.8,chin=.45,low=1.55,nose=.4,wide=.42,brow=1.5,thick=2,lips=2,lip=.85,blush=.4},
  {name='Stern',jaw=2.15,chin=.75,low=1.75,nose=.7,wide=.55,brow=1.1,thick=3,frown=.3,lips=3,lip=.4,blush=0},
  {name='Round',jaw=2.3,chin=.4,low=1.45,nose=.5,wide=.65,brow=1.4,thick=2,lips=3,lip=.6,blush=.45},
  {name='Narrow',jaw=1.55,chin=.6,low=1.95,nose=.8,wide=.42,brow=1.4,thick=2,lips=2,lip=.5,blush=0},
  {name='Freckled',jaw=1.85,chin=.5,low=1.6,nose=.4,wide=.45,brow=1.45,thick=2,lips=3,lip=.65,blush=.25,mark='freckles'},
  {name='Scarred',jaw=2.15,chin=.7,low=1.7,nose=.6,wide=.6,brow=1.15,thick=3,frown=.25,lips=2,lip=.4,blush=0,mark='scar'},
  {name='Old',jaw=1.8,chin=.65,low=1.8,nose=.8,wide=.6,brow=1.25,thick=3,lips=2,lip=.35,blush=.1,mark='lines'},
  {name='Blue paint',jaw=2,chin=.6,low=1.7,nose=.6,wide=.5,brow=1.2,thick=2,frown=.2,lips=2,lip=.5,blush=0,mark='stripe'},
  {name='Red paint',jaw=1.8,chin=.55,low=1.75,nose=.55,wide=.45,brow=1.4,thick=2,lips=2,lip=.7,blush=0,mark='tears'},
  {name='Bold',jaw=1.8,chin=.5,low=1.65,nose=.5,wide=.42,brow=1.5,thick=3,lips=2,lip=1.2,blush=.3},
}
for _,f in ipairs(F.list) do for k,v in pairs(F.list[1]) do if f[k]==nil then f[k]=v end end end
F.eyes={{'Brown',0x5a3218},{'Hazel',0x7a5a1c},{'Green',0x2f8a3a},{'Blue',0x2a62c0},{'Ice',0x5ab4dc},{'Grey',0x5a6472},{'Violet',0x7a3cb4},{'Amber',0xd08a18}}
local function mix(a,b,u)
  local c=0
  for _,k in ipairs{65536,256,1} do local p,q=floor(a/k)%256,floor(b/k)%256 c=c+floor(p+(q-p)*u+.5)*k end
  return c
end
-- Return the face of a look. A number counts the rows, and a table is a face of its own.
function F.of(o)
  local f=o.face
  if type(f)=='table' then return f end
  return F.list[f or o.woman and 2 or 1]
end
-- k is the size of the head against the head of a person, and y its place, because an ettin has two.
-- s.m.face counts the shapes above seven, the number of a plain head. Most of them are points of one to six pixels, so limits.lua
-- does not take them from the shapes of the body.
function F.draw(s,o,f,y,k,skin)
  local before=#s.eggs+#s.limbs+#s.dots
  -- A rider is one figure with his mount, so he has only the parts that show at a glance.
  local far=o.mount
  local base=o.skull or skin
  local pale=mix(base,0xfff0d8,.22)
  local deep=mix(base,0x4a1c18,.34)
  local RX,RY,RZ,UP=2.62,2.5,2.45,.55
  egg(s,0,y,UP*k,RX*k,RY*k,RZ*k,base)
  egg(s,f.chin*k,y,-1.3*k,1.9*k,f.jaw*k,f.low*k,base)
  -- The front of the skin at a place of the face.
  local function skinAt(j,z)
    local a=1-(j/RY)^2-((z-UP)/RZ)^2
    local b=1-(j/f.jaw)^2-((z+1.3)/f.low)^2
    return max(a>0 and RX*sqrt(a) or 0,b>0 and f.chin+1.9*sqrt(b) or 0)
  end
  -- Two pixels start at their place and go to one side, so they move back by half a pixel.
  local function mark(j,z,c,w,h,bias) dot(s,(skinAt(j,z)-.2)*k,y+(j-((w or 1)-1)*.25)*k,z*k,c,bias or .6,w or 1,h or 1) end
  limb(s,2.2*k,y,.25*k,(2.2+f.nose)*k,y,-.5*k,.3*k,f.wide*k,pale)
  local hair=o.brows or o.hair and mix(o.hair%16777216,0x2a1620,.45) or 0x4a2c20
  local white,iris,lid=mix(base,0xffffff,.62),mix(o.eye or 0x3a2218,0x1a1026,.2),mix(base,0x2a1016,.72)
  local ears=Hair.ears(o)
  for d=-1,1,2 do
    if o.ear then limb(s,-.2*k,y+d*2.2*k,.2*k,-1.2*k,y+d*(2.78+o.ear*.85)*k,1.7*k,1.15*k,.25*k,skin)
    elseif ears then egg(s,-.25*k,y+d*2.5*k,-.05*k,.75*k,.42*k,.95*k,base) end
    -- The white of the eye lies to the outside of the iris. The upper lid is a dark line above both.
    mark(d*1.45,.2,white,1,1,.42)
    mark(d*.98,.25,iris,1,2,.45)
    mark(d*1.25,.8,lid,2,1,.56)
    mark(d*1.3,f.brow+.25,hair,f.thick,1,.34)
    if f.blush>.15 and not far then mark(d*1.5,-.75,mix(base,0xd8483c,f.blush*.6),2,1,.4) end
  end
  mark(0,-1.75,mix(base,0xa02830,f.lip*.6),f.lips,1)
  local m=not far and f.mark
  if m=='freckles' then for d=-1,1,2 do mark(d*1.05,-.5,mix(base,0x7a3a1c,.45),1,1,.4) mark(d*1.75,-.35,mix(base,0x7a3a1c,.4),1,1,.4) end
  elseif m=='scar' then mark(1.2,-.35,mix(base,0xfff0e6,.6),1,3,.6) mark(1.35,1.9,mix(base,0xfff0e6,.6),1,2,.4)
  elseif m=='lines' then mark(0,2,deep,4,1,.4) for d=-1,1,2 do mark(d*1.1,-.95,deep,1,1,.45) end
  elseif m=='stripe' then for d=-1,1,2 do mark(d*1.35,-.55,o.paint or 0x2a5a9a,2,1,.6) mark(d*1.5,-1.1,o.paint or 0x2a5a9a,1,2,.45) end
  elseif m=='tears' then for d=-1,1,2 do mark(d*1.1,-.4,o.paint or 0x8a2030,1,3,.55) end end
  s.m.face=(s.m.face or 0)+#s.eggs+#s.limbs+#s.dots-before-7
end
return F
