-- Marks on the ground. A mark shows where a blow lands, and at the end of its time the blow hurts what stands there.
-- The rules and the renderer share this file, so the picture shows exactly the ground that hurts. It draws nothing.
local ffi=require 'ffi'
local D,World=require 'defs',require 'world'
local M={}
local floor,ceil,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local W,H=D.W,D.H
local thing=World.thing

-- Kinds ------------------------------------------------------------------------
-- color is the body of a mark and hot is its rim. lamp is its own light in the night. sound plays with the blow.
-- hit is what the kind does to a body. move is the drift, the flicker and the turn of the pattern, and how dark its trace is.
-- life is the time of the trace in seconds. With firm, the trace does not stay on water and lava.
-- shape rises from the ground at the blow, many times for each square tile, for up seconds.
M.kinds={}
local function kind(name,color,hot,lamp,sound,o) o.name,o.n,o.color,o.hot,o.lamp,o.sound=name,#M.kinds,color,hot,lamp,sound M.kinds[#M.kinds+1],M.kinds[name]=o,o end
kind('slam',{226,140,44},{255,238,184},{255,190,116},'boom',{hit={push=.5},shake=.34,move={0,0,0,1},life=2.6,firm=true,shape='stone',many=.5,up=.6})
kind('fire',{236,66,14},{255,224,112},{255,132,52},'burst',{hit={magic=true,fire=6},shake=.14,move={.32,0,0,.1},life=2,firm=true,shape='blaze',many=.8,up=.75})
kind('frost',{52,140,250},{226,248,255},{124,198,255},'burst',{hit={magic=true,cold=6},shake=.12,move={0,0,0,.15},life=1.9,shape='ice',many=.55,up=.85})
kind('thorns',{50,138,52},{216,250,134},{144,232,112},'burst',{hit={magic=true,poison=1,root=.8},shake=.12,move={0,0,0,.7},life=1.6,firm=true,shape='thorn',many=.4,up=.8})
kind('venom',{140,186,14},{242,255,128},{192,240,74},'splash',{hit={magic=true,poison=2},shake=.08,move={.04,0,0,.3},life=2,shape='splash',many=.55,up=.44})
kind('shadow',{104,42,190},{228,188,255},{176,116,255},'spell',{hit={magic=true,slow=2.4},shake=.1,move={0,0,.42,.6},life=1.4,shape='shade',many=.55,up=.8})
kind('storm',{62,84,255},{240,244,255},{156,176,255},'thunder',{hit={magic=true,stun=.35},shake=.2,move={0,.45,0,.4},life=1.2,shape='flash',many=.3,up=.22})
kind('holy',{250,184,52},{255,253,226},{255,234,164},'spell',{hit={magic=true,holy=1.5},shake=.08,move={0,0,0,0},life=1.3,shape='beam',many=.3,up=.7})
kind('water',{12,140,160},{198,255,246},{96,226,232},'splash',{hit={magic=true,push=1.2},shake=.12,move={.14,0,0,.2},life=1.3,shape='splash',many=.6,up=.46})
kind('blood',{172,12,32},{255,156,144},{255,84,84},'hit',{hit={leech=.5},shake=.1,move={0,0,0,.5},life=2,shape='splash',many=.34,up=.44})
kind('silk',{146,146,176},{255,255,255},{214,214,236},'swing',{hit={magic=true,slow=3},shake=.02,move={0,0,0,0},life=2,firm=true,many=0,up=0})
kind('wind',{104,132,150},{244,250,252},{186,208,220},'swing',{hit={push=1.6},shake=.1,move={.62,0,0,0},life=.6,many=0,up=0})

-- Forms ------------------------------------------------------------------------
-- A circle has the radius r. A ring also has the inner radius r0, and the ground inside it is safe.
-- A cone has the half angle half in radians, and a line has the half width half in tiles. Both start at x,y and point along dx,dy.
M.forms={circle=0,ring=1,cone=2,line=3}
-- The picture holds each measure in one byte, so the rules use the same steps: 1/16 tile, 1/255 of a half turn and 1/32 tile.
local TILE,TURN,WIDE=16,255/pi,32
local function byte(v,least,most) return max(least,min(most,floor(v+.5))) end
-- The hero walks this many tiles in one second, and a player needs a moment to react.
M.walk,M.react=4.7,.25
-- The longest way out of a mark, in tiles.
function M.depth(q)
  if q.n==0 then return q.r elseif q.n==1 then return (q.r-q.r0)/2 elseif q.n==3 then return q.half end
  local s=q.half<pi/2 and q.s or 1
  return q.r*s/(1+s)
end
-- The shortest time that is fair. A mark that moves with its source or its target stands still only in the second half of its time.
function M.least(q)
  local way=M.depth(q)/M.walk+M.react
  return max(.6+.15*max(0,(q.n==3 and q.half or q.r)-1.5),way,(q.follow or q.track) and way*2 or 0)
end
function M.aim(q,dx,dy)
  local l=sqrt(dx*dx+dy*dy)
  if l>1e-6 then q.dx,q.dy=dx/l,dy/l end
end
-- Make a mark. mine tells that it cannot hurt the hero, so its time can be short.
-- The empty fields give all marks one layout, so the compiler needs its code for them only once. See crowd.lua.
function M.new(form,x,y,o,mine)
  local n=assert(M.forms[form],'No form with this name')
  local q={form=form,n=n,x=x,y=y,dx=1,dy=0,kind=o.kind or 'slam',dmg=o.dmg or 0,source=o.source,follow=o.follow,track=o.track,ahead=o.ahead or 0,
    fn=o.fn,mine=mine or false,cut=0,hand=1,shape=o.shape,age=-1,strength=0,hit={},
    look=nil,life=nil,r=nil,a=nil,b=nil,r0=nil,half=nil,c=nil,s=nil,time=nil,t=nil,tiles=nil,room=nil,walled=nil,count=nil,heavy=nil,cast=nil,streak=nil,turn=nil,breath=nil,
    held=nil,run=nil,spent=nil,out=nil,from=nil,mote=nil,minds=nil,shapes=nil,settled=nil}
  -- A wide swing goes from the right hand of its source to the left hand. A negative cut goes the other way.
  if n==2 and o.cut then q.cut,q.hand=abs(o.cut),o.cut<0 and 1 or -1 end
  local look=assert(M.kinds[q.kind],'No kind of mark with this name')
  q.look,q.life=look,look.life
  for k,v in pairs(look.hit) do q.hit[k]=v end
  if o.hit then for k,v in pairs(o.hit) do q.hit[k]=v end end
  local a=byte((o.r or 1.5)*TILE,1,255)
  q.r,q.a,q.b=a/TILE,a,0
  if n==1 then q.b=byte((o.r0 or q.r/2)*TILE,0,a-1) q.r0=q.b/TILE
  elseif n==2 then q.b=byte((o.half or .5)*TURN,1,255) q.half=q.b/TURN q.c,q.s=cos(q.half),sin(q.half)
  elseif n==3 then q.b=byte((o.half or .5)*WIDE,1,255) q.half=q.b/WIDE end
  if o.dx then M.aim(q,o.dx,o.dy) end
  q.time=max(o.time or .6,q.mine and .05 or M.least(q))
  q.t=q.time
  M.cover(q)
  return q
end
-- The way from a point to the edge of a mark, in tiles. It is negative inside. The pixel shader has the same lines.
local function edge(q,x,y)
  local a,b=x-q.x,y-q.y
  local n,l=q.n,sqrt(a*a+b*b)
  if n==0 then return l-q.r elseif n==1 then return max(l-q.r,q.r0-l) end
  local p,s=a*q.dx+b*q.dy,abs(b*q.dx-a*q.dy)
  if n==2 then return max(l-q.r,s*q.c-p*q.s) end
  return max(s-q.half,p-q.r,-p)
end
M.edge=edge

-- Walls --------------------------------------------------------------------------
-- A wall stops a mark, and an open door lets it pass. The test goes from tile to tile, so the picture and the rule agree.
local wall=ffi.new('uint8_t[?]',D.MOST)
for i,t in ipairs(D.things) do wall[i]=t.wall and not t.door and 1 or 0 end
local function open(x,y,tx,ty)
  local dx,dy=tx+.5-x,ty+.5-y
  local n=ceil(sqrt(dx*dx+dy*dy)*2)
  local ox,oy=floor(x),floor(y)
  for k=1,n-1 do
    local u,v=floor(x+dx*k/n),floor(y+dy*k/n)
    if wall[thing[v*W+u]]==1 and not (u==tx and v==ty) and not (u==ox and v==oy) then return false end
  end
  return true
end
-- True when a point is in the mark. pad widens the mark for a large body.
-- This is the only test for the damage, and the picture covers the same points.
function M.inside(q,x,y,pad)
  return edge(q,x,y)<=(pad or 0) and (not q.walled or open(q.x,q.y,floor(x),floor(y)))
end

-- Tiles ----------------------------------------------------------------------------
-- The dark line around a mark needs a little more room than the mark.
local RIM=.09
-- True for a tile over the gorge of a cave or in its cliff. A mark there is a thin line in the dark, so the picture leaves it out.
local height,floors=World.height,World.floor
local CAVES=D.LAND*W
local function deep(i) return i>=CAVES and floors[i]==0 and (height[i]==0 or height[i+1]==0 or height[i+W]==0 or height[i+W+1]==0) end
-- This number changes with the place or the size of each mark.
M.version=0
-- Find the tiles that a mark covers. Each point of a tile is at most .7072 tiles from its centre.
function M.cover(q)
  M.version=M.version+1
  local r=q.r+RIM
  local x0,y0,x1,y1=q.x-r,q.y-r,q.x+r,q.y+r
  if q.n==3 then
    local w=q.half+RIM
    local ex,ey=q.x+q.dx*q.r,q.y+q.dy*q.r
    x0,y0,x1,y1=min(q.x,ex)-w,min(q.y,ey)-w,max(q.x,ex)+w,max(q.y,ey)+w
  end
  x0,y0,x1,y1=max(0,floor(x0)),max(0,floor(y0)),min(W-2,floor(x1)),min(H-2,floor(y1))
  local room=(x1-x0+1)*(y1-y0+1)
  if not q.tiles or q.room<room then q.room=room+8 q.tiles=ffi.new('int32_t[?]',q.room) end
  local tiles,n,walled=q.tiles,0,false
  for y=y0,y1 do for x=x0,x1 do
    if edge(q,x+.5,y+.5)<=.7072+RIM and not deep(y*W+x) then
      tiles[n]=y*W+x n=n+1
      if wall[thing[y*W+x]]==1 then walled=true end
    end
  end end
  q.walled=walled
  if walled then
    local k=0
    for i=0,n-1 do local t=tiles[i] if open(q.x,q.y,t%W,floor(t/W)) then tiles[k]=t k=k+1 end end
    n=k
  end
  q.count=n
end
-- Water and lava close again after a blow. The trace leaves each tile that is half water or lava.
local terrain=World.terrain
local wet=ffi.new('uint8_t[256]')
for i,name in ipairs(D.terrain) do wet[i]=D.wet[name] and 1 or 0 end
local function liquid(i)
  local f=floors[i]
  if f>0 then return f==D.f.waterpool or f==D.f.lavapool end
  return wet[terrain[i]]+wet[terrain[i+1]]+wet[terrain[i+W]]+wet[terrain[i+W+1]]>1
end
function M.settle(q)
  q.settled=true
  if not q.look.firm then return end
  local tiles,n=q.tiles,0
  for i=0,q.count-1 do if not liquid(tiles[i]) then tiles[n]=tiles[i] n=n+1 end end
  q.count=n
end
-- Change the length of a line that has not struck yet.
function M.stretch(q,r)
  local a=byte(r*TILE,1,255)
  if a~=q.a then q.r,q.a=a/TILE,a M.cover(q) end
end
-- Return the direction of the shortest way out of a mark, and the length of this way.
function M.out(q,x,y)
  local a,b=x-q.x,y-q.y
  local l=sqrt(a*a+b*b)
  local ux,uy=q.dy,-q.dx
  if l>.02 then ux,uy=a/l,b/l else l=0 end
  if q.n==0 then return ux,uy,q.r-l end
  if q.n==1 then if l-q.r0<q.r-l and l>0 then return -ux,-uy,l-q.r0 end return ux,uy,q.r-l end
  local p,s=a*q.dx+b*q.dy,b*q.dx-a*q.dy
  local side=s<0 and -1 or 1
  local fx,fy,way
  if q.n==2 then
    way=p*q.s-abs(s)*q.c fx,fy=-q.s,side*q.c
    -- The way out of a cone wider than a half circle can go around its point. It then ends a little behind the point.
    if q.c<0 and p*q.c+abs(s)*q.s<0 then
      local u=-.1/q.s-p
      way=sqrt(u*u+s*s) fx,fy=u/way,-s/way
    end
  else way=q.half-abs(s) fx,fy=0,side end
  if q.n==3 then if q.r-p<way then return q.dx,q.dy,q.r-p end
  elseif q.r-l<way then return ux,uy,q.r-l end
  return fx*q.dx-fy*q.dy,fx*q.dy+fy*q.dx,way
end
-- Return point i of n points that spread evenly over a mark.
function M.point(q,i,n)
  local u,v=(i-.5)/n,i*.618034%1
  if q.n==3 then
    local p,s=q.r*u,(v*2-1)*q.half*.8
    return q.x+q.dx*p-q.dy*s,q.y+q.dy*p+q.dx*s
  end
  local l,a
  if q.n==1 then l,a=sqrt(q.r0*q.r0+(q.r*q.r-q.r0*q.r0)*u),i*2.399963
  elseif q.n==2 then l,a=q.r*sqrt(u),(v*2-1)*q.half*.92
  else l,a=q.r*sqrt(u)*.95,i*2.399963 end
  local c,s=cos(a)*l,sin(a)*l
  return q.x+q.dx*c-q.dy*s,q.y+q.dy*c+q.dx*s
end
-- The part of the way that the blow has gone when it comes to a point: 0 at its start and 1 at its end.
function M.part(q,x,y)
  local a,b=x-q.x,y-q.y
  local l=sqrt(a*a+b*b)
  if q.n==1 then return max(0,(l-q.r0)/(q.r-q.r0)) elseif q.n==3 then return max(0,(a*q.dx+b*q.dy)/q.r) end
  if q.cut>0 then return max(0,min(1,.5+q.hand*atan2(b*q.dx-a*q.dy,a*q.dx+b*q.dy)/(2*q.half))) end
  return l/q.r
end
-- A rock, a bolt or an arrow flies to its mark. It leaves the hand after this part of the time.
-- A breath leaves the mouth this many seconds before the blow.
M.LEAVE,M.BREATH=.42,.3
-- Return the place of what flies, and its height above the ground in pixels.
function M.flight(q)
  local f=q.from
  local u=1-max(0,q.t)/f.t
  local far=sqrt((q.x-f.x)^2+(q.y-f.y)^2)
  return f.x+(q.x-f.x)*u,f.y+(q.y-f.y)*u,f.high*(1-u)+(16+far*7)*4*u*(1-u),u
end
-- The size of a mark in square tiles.
function M.area(q)
  if q.n==0 then return pi*q.r*q.r elseif q.n==1 then return pi*(q.r*q.r-q.r0*q.r0) elseif q.n==2 then return q.half*q.r*q.r end
  return 2*q.half*q.r
end

-- Picture ----------------------------------------------------------------------------
-- The vertices of a mark carry the point relative to its start, turned so that x points forward and y to the side at which
-- a swing ends. The rest of the coordinates holds the kind and the form, and the colour holds the progress, the two measures
-- and the strength.
-- A texture coordinate below 64 belongs to a picture, so the kinds start at 1.
M.SPAN=64
ffi.cdef[[typedef struct { float x,y,dx,dy,ex,ey,u,v; uint8_t r,g,b,a; } tk_mark;]]
local SPAN=M.SPAN
-- Until the blow, the first byte runs from 0 to 200. The flash of the blow runs from 201 to 215, and its trace fades until 255.
local FLASH=.16
M.FLASH=FLASH
function M.write(q,p)
  p.x,p.y=q.x,q.y
  if q.n>1 then p.dx,p.dy=q.dx,q.dy else p.dx,p.dy=1,0 end
  p.ex,p.ey=p.dx*q.hand,p.dy*q.hand
  -- While a creature runs along a line, the byte holds the part that lies behind it. The row of a cut tells this to the shader.
  local run=q.age<0 and q.run
  p.u,p.v=SPAN*(q.look.n+1)+SPAN/2,SPAN*(q.n+(q.mine and 4 or 0)+(run and 1 or q.cut)*8)+SPAN/2
  if run then p.r=byte(run*200,0,200)
  elseif q.age<0 then p.r=byte((1-max(0,q.t)/q.time)*200,0,200)
  elseif q.age<FLASH then p.r=201+floor(q.age/FLASH*14)
  else p.r=byte(215+(q.age-FLASH)/(q.life-FLASH)*40,215,255) end
  p.g,p.b,p.a=q.a,q.b,byte(q.strength*255,0,255)
end
-- The coordinates of a point on the map.
function M.corner(p,x,y)
  local a,b=x-p.x,y-p.y
  return p.u+a*p.dx+b*p.dy,p.v+b*p.ex-a*p.ey
end
-- The edge as the pixel shader finds it, from the numbers of a vertex. The rules test compares it with the rule.
function M.pixel(u,v,g,b)
  local form=floor(v/SPAN)%4
  local x,y=u%SPAN-SPAN/2,v%SPAN-SPAN/2
  local l,s=sqrt(x*x+y*y),abs(y)
  local r=g/TILE
  if form==0 then return l-r elseif form==1 then return max(l-r,b/TILE-l) end
  if form==2 then local h=b/TURN return max(l-r,s*cos(h)-x*sin(h)) end
  return max(s-b/WIDE,x-r,-x)
end
-- The marks of one frame. The grid holds the first entry of each tile, and it is large enough for the widest view.
local GRID,MOST,ROOM=128,96,8192
M.GRID=GRID
M.grid=ffi.new('uint16_t[?]',GRID*GRID)
M.after,M.owner=ffi.new('uint16_t[?]',ROOM),ffi.new('uint8_t[?]',ROOM)
M.list=ffi.new('tk_mark[?]',MOST)
M.on=false
local place=ffi.new('uint16_t[?]',ROOM)
local grid,after,owner,list=M.grid,M.after,M.owner,M.list
local marks,entries=0,0
-- A tree can hide the marks of foes until the end of their blows. The tiles with one x-y lie in one column of the screen.
-- first and last are the least and the largest x+y of such a mark in each column, so most trees need only a look at 3 columns.
local first,last=ffi.new('int16_t[?]',W+H+1,32767),ffi.new('int16_t[?]',W+H+1,-1)
local left,right,most=W+H,0,0            -- The columns in use, and the strength of the strongest mark in them.
local function lay(q)
  if marks>=MOST or entries+q.count>=ROOM then return end
  local p=list[marks]
  M.write(q,p)
  local foe=not q.mine and p.r<215
  if foe then most=max(most,p.a*min(1,(215-p.r)/14)) end
  local tiles=q.tiles
  for i=0,q.count-1 do
    local t=tiles[i]
    if foe then
      local x,y=t%W,floor(t/W)
      local d,s=x-y+H,x+y
      if s<first[d] then first[d]=s end
      if s>last[d] then last[d]=s end
      if d<left then left=d end
      if d>right then right=d end
    end
    local at=floor(t/W)%GRID*GRID+t%W%GRID
    entries=entries+1
    after[entries],owner[entries],place[entries],grid[at]=grid[at],marks,at,entries
  end
  marks=marks+1
end
-- Fill the grid for one frame. near tells whether a mark can be in the view.
-- A tile draws its newest entry first, so the marks of friends and the traces of old blows lie below the marks of foes.
function M.lay(zones,traces,near)
  for i=1,entries do grid[place[i]]=0 end
  for d=left,right do first[d],last[d]=32767,-1 end
  marks,entries,left,right,most=0,0,W+H,0,0
  for i=#zones,1,-1 do local q=zones[i] if not q.mine and near(q) then lay(q) end end
  for i=#zones,1,-1 do local q=zones[i] if q.mine and near(q) then lay(q) end end
  for i=#traces,1,-1 do local q=traces[i] if near(q) then lay(q) end end
  M.on=entries>0
  return marks,entries
end
-- Return the alpha of a tree at x,y. A crown that hides a mark of a foe becomes thin, and it comes back with the blow.
-- In dense woods, 5 crowns can lie over one point, so a tenth of each crown is left.
-- high is the height of the tree in pixels. The ground that lies k tiles behind its foot is 16*k pixels higher on the screen.
-- The branches of a pine start low, so they also hide the ground beside its foot.
function M.veil(x,y,high)
  local best,far,d,s=0,floor(high/16),x-y+H,x+y
  local e=s-2*far
  if (s<first[d] or e>last[d]) and (s<=first[d-1] or e>last[d-1]+1) and (s<=first[d+1] or e>last[d+1]+1) then return 255 end
  for k=0,far do
    for side=-1,1 do
      local i=grid[(y-k-max(0,side))%GRID*GRID+(x-k+min(0,side))%GRID]
      while i>0 do
        local p=list[owner[i]]
        if p.r<215 and p.v%(SPAN*8)<SPAN*4 then best=max(best,p.a*min(1,(215-p.r)/14)) end
        i=after[i]
      end
    end
    if best>=most then break end
  end
  return 255-floor(best*.9)
end
-- Tell how strong the marks are at a point, from 0 to 1. The value falls to 0 at 1.4 tiles from the edge and with the age of a trace.
-- In the dark, the warm glow around the hero gives way to a mark near him. The mark then keeps the colour of its kind.
function M.strength(zones,traces,x,y)
  local best=0
  for i=1,#zones+#traces do
    local q=zones[i] or traces[i-#zones]
    if q.age<1 then best=max(best,min(1,q.strength)*min(1,1.25-q.age*1.25)*min(1,2-edge(q,x,y)*1.43)) end
  end
  return best
end
return M
