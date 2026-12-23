-- Draw the logo of Norn: four letters of worn gold, a spindle in the O, and the red thread of fate that weaves through them and ends cut.
--   luajit scripts/make-norn-logo.lua                       write games/thornkeep/logo.png for the title screen
--   luajit scripts/make-norn-logo.lua FILE WIDTH [dark]     write a larger one, on a clear or on a dark ground
-- Each stroke of a letter is a blade with cut faces. The nearest edge of a point gives the direction of its face, so the ridges are sharp.
local ffi=require 'ffi'
local file,width,dark=arg[1] or 'games/thornkeep/logo.png',tonumber(arg[2]) or 440,arg[3]=='dark'
local floor,ceil,min,max,abs,sqrt,sin,cos,pi,huge=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.huge
local BW,BH=1320,520                             -- The size of the drawing in its own units.
local big=max(2,ceil(1800/width))                -- The picture is this much larger before ImageMagick makes it small.
local K=width*big/BW                             -- Pixels for one unit.
local W,H=width*big,floor(BH*K+.5)
local px=ffi.new('float[?]',W*H*4)               -- Red, green, blue with the cover in them, and the cover.
local function clamp(v,a,b) return v<a and a or v>b and b or v end
local function soft(a,b,v) v=clamp((v-a)/(b-a),0,1) return v*v*(3-2*v) end
local function put(i,r,g,b,a) if a<=0 then return end local k=1-a px[i],px[i+1],px[i+2],px[i+3]=px[i]*k+r*a,px[i+1]*k+g*a,px[i+2]*k+b*a,px[i+3]*k+a end

-- A noise with soft steps, for scratches and wear.
local function hash(x,y) local v=sin(x*127.1+y*311.7)*43758.5453 return v-floor(v) end
local function noise(x,y)
  local i,j=floor(x),floor(y) local u,v=x-i,y-j u,v=u*u*(3-2*u),v*v*(3-2*v)
  local a,b,c,d=hash(i,j),hash(i+1,j),hash(i,j+1),hash(i+1,j+1)
  return a+(b-a)*u+(c-a)*v+(a-b-c+d)*u*v
end

-- Shapes ---------------------------------------------------------------------------------
-- A shape is a list of closed lines. A second line is a hole.
local function curve(x0,y0,x1,y1,x2,y2,x3,y3,n,out) for i=1,n do local t=i/n local u=1-t
  out[#out+1]=u*u*u*x0+3*u*u*t*x1+3*u*t*t*x2+t*t*t*x3 out[#out+1]=u*u*u*y0+3*u*u*t*y1+3*u*t*t*y2+t*t*t*y3 end return out end
local function path(list)
  local out={list[1],list[2]}
  local i=3
  while i<=#list do
    local x0,y0=out[#out-1],out[#out]
    if list[i]=='c' then curve(x0,y0,list[i+1],list[i+2],list[i+3],list[i+4],list[i+5],list[i+6],70,out) i=i+7
    else out[#out+1],out[#out+2]=list[i],list[i+1] i=i+2 end
  end
  return out
end
local function shape(...)
  local s={edges={},x0=huge,y0=huge,x1=-huge,y1=-huge}
  for _,p in ipairs{...} do
    local n=#p/2
    local area=0
    for i=0,n-1 do local j=(i+1)%n area=area+p[i*2+1]*p[j*2+2]-p[j*2+1]*p[i*2+2] end
    for i=0,n-1 do
      local j=(i+1)%n
      local ax,ay,bx,by=p[i*2+1],p[i*2+2],p[j*2+1],p[j*2+2]
      local l=sqrt((bx-ax)^2+(by-ay)^2)
      if l>.01 then
        local nx,ny=(by-ay)/l,-(bx-ax)/l if area<0 then nx,ny=-nx,-ny end
        s.edges[#s.edges+1]={ax,ay,bx,by,nx,ny,l}
        s.x0,s.y0,s.x1,s.y1=min(s.x0,ax),min(s.y0,ay),max(s.x1,ax),max(s.y1,ay)
      end
    end
  end
  local e=ffi.new('double[?]',#s.edges*7) for i,q in ipairs(s.edges) do for k=1,7 do e[(i-1)*7+k-1]=q[k] end end
  s.e,s.n=e,#s.edges
  s.hole=select('#',...)>1
  return s
end
-- The distance to the nearest edge, below 0 inside, and the direction of this edge.
local function reach(s,x,y)
  local e,best,bx,by,qx,qy,inside=s.e,huge,0,0,0,0,false
  for i=0,s.n-1 do
    local q=i*7
    local ax,ay,cx,cy=e[q],e[q+1],e[q+2],e[q+3]
    local dx,dy=cx-ax,cy-ay
    local t=((x-ax)*dx+(y-ay)*dy)/(e[q+6]*e[q+6]) t=t<0 and 0 or t>1 and 1 or t
    local ux,uy=x-ax-dx*t,y-ay-dy*t
    local d=ux*ux+uy*uy
    if d<best then best,bx,by,qx,qy=d,e[q+4],e[q+5],-ux,-uy end
    if (ay>y)~=(cy>y) and x<(cx-ax)*(y-ay)/(cy-ay)+ax then inside=not inside end
  end
  best=sqrt(best)
  -- Near a corner, the way to this corner is the direction. So the faces of a ring meet in a clean line.
  if inside and best>1 then bx,by=qx/best,qy/best end
  return inside and -best or best,bx,by
end
local function each(x0,y0,x1,y1,fn)
  for j=max(0,floor(y0*K)),min(H-1,ceil(y1*K)) do for i=max(0,floor(x0*K)),min(W-1,ceil(x1*K)) do fn((i+.5)/K,(j+.5)/K,(j*W+i)*4) end end
end
local edge=.6/K

-- The letters --------------------------------------------------------------------------------
-- N: two stems like blades, and a sword from the top left to the bottom right. The outer stems are longer.
local function blade(x,w,top,low,cut,tip) return shape(path{x,top+cut, x+w,top, x+w,low-tip, x+w*.46,low, x,low-tip*1.25}) end
local function slash(x0,y0,x1,y1,w) return shape(path{x0,y0, x0+w*1.06,y0-6, x1+6,y1-58, x1,y1+16, x1-w*.72,y1-44, x0+4,y0+44}) end
local strokes={}
local function add(name,s) s.name=name strokes[#strokes+1]=s strokes[name]=s end
add('n1',blade(70,62,112,480,10,62)) add('n2',blade(268,58,66,372,30,14))
add('n3',slash(64,92,326,404,80))
-- O: a ring with a point above and below, as the eye of a needle.
add('o1',shape(
  path{500,56,'c',540,96,640,140,640,246,'c',640,352,545,396,500,440,'c',455,396,360,352,360,246,'c',360,140,460,96,500,56},
  path{500,134,'c',530,164,578,188,578,246,'c',578,304,530,334,500,364,'c',470,334,422,304,422,246,'c',422,188,470,164,500,134}))
-- R: the leg is a root that runs on below the last letter.
add('r1',blade(690,62,104,424,6,52))
add('r2',shape(path{664,112, 700,78,'c',830,62,932,90,932,176,'c',932,240,860,272,790,272, 790,236,'c',836,234,866,214,866,176,'c',866,134,800,124,700,134}))
add('r3',shape(path{754,226, 832,232,'c',868,318,900,372,960,416,'c',1010,450,1080,460,1156,440,'c',1096,492,1000,508,926,470,'c',846,428,798,346,754,276}))
add('m1',blade(984,58,112,408,10,44)) add('m2',blade(1190,62,58,480,32,62))
add('m3',slash(978,92,1246,404,80))

-- The thread ---------------------------------------------------------------------------------
local function line(points)
  local out,at={},0
  for i=1,#points-1 do
    local a,b,c,d=points[max(1,i-1)],points[i],points[i+1],points[min(#points,i+2)]
    for k=0,23 do
      local t=k/24 local t2,t3=t*t,t*t*t
      local function f(n) return .5*(2*b[n]+(c[n]-a[n])*t+(2*a[n]-5*b[n]+4*c[n]-d[n])*t2+(3*b[n]-a[n]-3*c[n]+d[n])*t3) end
      out[#out+1]={f(1),f(2)}
    end
  end
  out[#out+1]={points[#points][1],points[#points][2]}
  for i,q in ipairs(out) do if i>1 then at=at+sqrt((q[1]-out[i-1][1])^2+(q[2]-out[i-1][2])^2) end q[3]=at end
  return out
end
local RED={{.30,.02,.05},{.78,.06,.10},{1,.36,.28}}
-- A part of a longer cord has no round end, so nobody sees where it starts.
local function cord(l,from,to,r,shade)
  local x0,y0,x1,y1=huge,huge,-huge,-huge
  from,to=max(1,from),min(#l,to)
  for i=from,to do local q=l[i] x0,y0,x1,y1=min(x0,q[1]),min(y0,q[2]),max(x1,q[1]),max(y1,q[2]) end
  local near={}
  each(x0-r*3,y0-r*3,x1+r*3,y1+r*4,function(x,y,i)
    local best,side,at,back,off=huge,0,0,huge,false
    for k=from,to-1 do
      local a,b=l[k],l[k+1]
      local dx,dy=b[1]-a[1],b[2]-a[2] local len=dx*dx+dy*dy
      if len>0 then
        local w=((x-a[1])*dx+(y-a[2])*dy)/len local t=clamp(w,0,1)
        local ux,uy=x-a[1]-dx*t,y-a[2]-dy*t local d=ux*ux+uy*uy
        if d<best then off=k==from and from>1 and w<0 or k==to-1 and to<#l and w>1 best,side,at=d,(ux*dy-uy*dx)/sqrt(len),a[3]+(b[3]-a[3])*t end
        if shade then local vx,vy=ux-r*.45,uy-r*.9 vx,vy=x-r*.45-a[1]-dx*t,y-r*.9-a[2]-dy*t back=min(back,vx*vx+vy*vy) end
      end
    end
    if off then return end
    best=sqrt(best)
    if shade then put(i,.05,.01,.01,.62*(1-soft(r*.4,r*1.9,sqrt(back)))) end
    put(i,.10,.01,.02,1-soft(r+2.2-edge,r+2.2+edge,best))
    local a=1-soft(r-edge,r+edge,best)
    if a>0 then
      local u=clamp(side/r,-1,1)
      -- Two strands turn around each other, and the light comes from above.
      local turn=at/(r*2.5)+u*.42 local s=turn-floor(turn)
      local groove=min(s,1-s)
      local v=.62-u*.30+.28*(1-u*u)-.62*(1-soft(0,.2,groove))
      v=clamp(v,0,1.15)
      local c,d,t=RED[1],RED[2],v/.62 if v>.62 then c,d,t=RED[2],RED[3],(v-.62)/.5 end
      put(i,c[1]+(d[1]-c[1])*t,c[2]+(d[2]-c[2])*t,c[3]+(d[3]-c[3])*t,a)
    end
  end)
end
local R=7.5
local thread=line{{46,322},{60,300},{101,292},{146,314},{200,352},{262,344},{300,322},{350,300},{420,262},{470,238},{500,236},{560,258},{612,300},{660,330},{722,318},{790,296},{850,318},{910,334},{970,310},{1012,296},{1070,300},{1130,338},{1190,344},{1222,330},{1266,344},{1284,392},{1270,440},{1282,486}}
local function mark(x,after) for i=(after or 1),#thread do if thread[i][1]>=x then return i end end return #thread end

-- Metal ---------------------------------------------------------------------------------------
local GOLD={{.13,.05,.03},{.36,.16,.06},{.70,.38,.13},{.94,.68,.30},{1,.90,.60},{1,.985,.90}}
local function gold(v) v=clamp(v,0,.9999)*5 local i=floor(v) local a,b,t=GOLD[i+1],GOLD[i+2],v-i return a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t end
local LX,LY=-.50,-.866
local function metal(s)
  -- A shadow on the strokes below this one.
  each(s.x0-14,s.y0-14,s.x1+20,s.y1+24,function(x,y,i) if px[i+3]>.5 then
    local d=reach(s,x-4,y-7) put(i,.05,.015,.01,.6*(1-soft(-2,11,d)))
    d=reach(s,x,y) put(i,.09,.03,.02,1-soft(3.4-edge,3.4+edge,d))
  end end)
  each(s.x0-1,s.y0-1,s.x1+1,s.y1+1,function(x,y,i)
    local d,nx,ny=reach(s,x,y)
    local a=1-soft(-edge,edge,d)
    if a<=0 then return end
    local face=nx*LX+ny*LY                       -- 1 looks at the light, and -1 looks away.
    local v=.48+.36*face
    -- The gold is lighter above and darker below, and a band of light crosses all letters.
    v=v+.13*(1-soft(60,470,y))-.05
    local band=(x*.32+y-300)/34 v=v+.10*math.exp(-band*band)
    -- Wear: soft spots and a fine grain.
    v=v+(noise(x*.021,y*.021+9)-.5)*.10+(noise(x*.8,y*.8)-.5)*.045
    local e=-d
    if e<4.6 then v=v+(face>-.2 and .30 or .10)*(1-soft(1.6,4.6,e)) end                         -- The sharp border.
    if noise(x*.13+31,y*.13)>.86 and e<6 then v=v-.12*(1-soft(2,6,e)) end                        -- Small nicks.
    local r,g,b=gold(v)
    put(i,r,g,b,a)
  end)
end

-- The spindle: a rod with points, the spool of red thread, and the round weight below it.
local rod=shape(path{500,140, 507,176, 507,322, 500,358, 493,322, 493,176})
local whorl=shape(path{466,292,'c',478,276,522,276,534,292,'c',536,306,522,316,500,318,'c',478,316,464,306,466,292})
local function spool()
  local cx,cy,rx,ry=500,232,30,50
  each(cx-rx-6,cy-ry-6,cx+rx+6,cy+ry+6,function(x,y,i)
    local u,v=(x-cx)/rx,(y-cy)/ry
    local w=sqrt(max(0,1-v*v))^.8
    local d=(abs(u)-w)*rx
    put(i,.09,.01,.02,1-soft(3-edge,3+edge,abs(v)<1 and d or 9))
    local a=abs(v)<1 and 1-soft(-edge,edge,d) or 0
    if a>0 then
      local k=clamp(u/max(w,.05),-1,1)
      local s=(y+k*k*6+k*5)/8.2 s=s-floor(s)
      local t=clamp(.64-k*.34+.22*(1-k*k)-.6*(1-soft(0,.24,min(s,1-s))),0,1.15)
      local c,e,q=RED[1],RED[2],t/.62 if t>.62 then c,e,q=RED[2],RED[3],(t-.62)/.5 end
      put(i,c[1]+(e[1]-c[1])*q,c[2]+(e[2]-c[2])*q,c[3]+(e[3]-c[3])*q,a)
    end
  end)
end

-- Paint -------------------------------------------------------------------------------------------
-- First the dark border around all letters, with a soft shadow below it.
do
  local all={} for _,s in ipairs(strokes) do all[#all+1]=s end all[#all+1]=rod all[#all+1]=whorl
  each(0,0,BW,BH,function(x,y,i)
    local d,e=huge,huge
    for _,s in ipairs(all) do
      if x>s.x0-44 and x<s.x1+44 and y>s.y0-44 and y<s.y1+60 then d=min(d,(reach(s,x,y))) e=min(e,(reach(s,x-3,y-12))) end
    end
    if dark then
      local u,v=(x-BW/2)/(BW*.62),(y-BH*.5)/(BH*.95) local g=math.exp(-(u*u+v*v)*2.2)
      put(i,.035+.12*g+(noise(x*.02,y*.02)-.5)*.02,.030+.055*g,.040+.050*g,1)
    end
    put(i,.02,.01,.01,.72*(1-soft(2,28,e)))
    put(i,.075,.028,.020,1-soft(9.5-edge,9.5+edge,d))
  end)
end
local function part(a,b,shade) cord(thread,a,b,R,shade) end
-- Each part of the thread starts and ends where no letter covers it, or below a stroke that comes later.
local all=strokes
-- The end of the thread is cut, and its strands open.
do local q=thread[#thread] for i=-1,1 do cord(line{{q[1]-1,q[2]-4},{q[1]+i*5,q[2]+9},{q[1]+i*11,q[2]+20}},1,60,2.4) end end
part(1,#thread)
metal(all.n1) part(1,mark(160),true) metal(all.n2) part(mark(215),mark(400),true) metal(all.n3)
metal(all.o1) part(mark(500),mark(705),true) metal(rod) spool() metal(whorl)
metal(all.r1) metal(all.r2) metal(all.r3) part(mark(758),mark(930),true)
metal(all.m1) metal(all.m2) part(mark(930),#thread,true) metal(all.m3)
local out=ffi.new('uint8_t[?]',W*H*4)
for i=0,W*H*4-1,4 do local a=px[i+3] for k=0,2 do out[i+k]=clamp(floor((a>0 and px[i+k]/a or 0)*255+.5),0,255) end out[i+3]=clamp(floor(a*255+.5),0,255) end
ffi.cdef 'void *popen(const char*,const char*); size_t fwrite(const void*,size_t,size_t,void*); int pclose(void*);'
local pipe=ffi.C.popen(('magick -size %dx%d -depth 8 rgba:- -filter Lanczos -resize %dx -define png:compression-level=9 -define png:exclude-chunks=date,time -strip PNG32:%q'):format(W,H,width,file),'w')
assert(pipe~=nil and ffi.C.fwrite(out,4,W*H,pipe)==W*H and ffi.C.pclose(pipe)==0,'Could not write '..file)
