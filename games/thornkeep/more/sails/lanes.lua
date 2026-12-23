-- The ways over the sea. A grid of large cells tells where a ship has room, and a search finds the way from one harbour to another.
local L={}
local floor,min,max,abs,sqrt=math.floor,math.min,math.max,math.abs,math.sqrt
local CELL=6                         -- The side of a cell in tiles. A hull needs a lane of three cells.
L.CELL=CELL
-- The harbours. dock is the place of the harbour master, road is the open water before the pier, and town is the number in places.lua.
L.harbours={
  {id='gull',name='Gullhaven',town=8,road={426,404},dock={411.5,402.5}},
  {id='pike',name='Whitepike',town=4,road={118,52},dock={126.5,66.5}},
  {id='reed',name='Reedholm',town=11,road={552,374},dock={571.5,367.5}},
  {id='tide',name='Tidewick',road={64,412},dock={49.5,402.5}},
  {id='oakes',name='Redcliff Landing',road={576,64},dock={588.5,70.5}},
}
L.harbour={}
for i,q in ipairs(L.harbours) do q.n=i q.there=' tiles to '..q.name L.harbour[q.id]=q end
local World,D
local grid,cols,rows
local function sea(x,y) return World.block[y*D.W+x]>=2 end
-- Build the grid one time. A cell is open when each second tile of it is water.
local function build()
  World,D=require 'world',require 'defs'
  cols,rows=floor(D.W/CELL),floor(D.LAND/CELL)
  local open={}
  for r=0,rows-1 do for c=0,cols-1 do
    local ok=true
    for y=r*CELL,r*CELL+CELL-1,2 do for x=c*CELL,c*CELL+CELL-1,2 do if ok and not sea(x,y) then ok=false end end end
    open[r*cols+c]=ok and r>0 and c>0 and r<rows-1 and c<cols-1
  end end
  grid={}
  for r=0,rows-1 do for c=0,cols-1 do
    local i,n=r*cols+c,0
    if open[i] then for b=-1,1 do for a=-1,1 do if open[i+b*cols+a] then n=n+1 end end end end
    -- 0 is closed, 1 is a cell beside a shore, and 2 has open water on each side.
    grid[i]=open[i] and (n==9 and 2 or 1) or 0
  end end
end
function L.reset() grid=nil end
function L.cell(x,y) if not grid then build() end return floor(max(0,min(rows-1,floor(y/CELL)))*cols+max(0,min(cols-1,floor(x/CELL)))) end
function L.open(x,y) return grid and grid[L.cell(x,y)] or L.cell(x,y) and grid[L.cell(x,y)] end
local function centre(i) return (i%cols+.5)*CELL,(floor(i/cols)+.5)*CELL end
-- The closest cell with room for a ship.
function L.near(x,y)
  local at=L.cell(x,y)
  local best,b=1e9
  for r=-6,6 do for c=-6,6 do
    local q,p=floor(at/cols)+r,at%cols+c
    if q>=0 and p>=0 and q<rows and p<cols and grid[q*cols+p]>0 then
      local d=r*r+c*c-(grid[q*cols+p]>1 and 1.5 or 0)
      if d<best then best,b=d,q*cols+p end
    end
  end end
  return b
end
-- Return a list of places from one point to another, or nil. The way keeps off the shore when it can.
function L.way(x0,y0,x1,y1)
  local a,b=L.near(x0,y0),L.near(x1,y1)
  if not a or not b then return end
  local cost,from,open,done={[a]=0},{},{},{}
  -- A heap keeps the cheapest cell on top.
  local n=0
  local function push(i,f) n=n+1 local k=n open[k]={i,f} while k>1 do local p=floor(k/2) if open[p][2]<=open[k][2] then break end open[p],open[k]=open[k],open[p] k=p end end
  local function pop()
    local top=open[1] open[1]=open[n] open[n]=nil n=n-1
    local k=1
    while true do local c=k*2 if c>n then break end if c<n and open[c+1][2]<open[c][2] then c=c+1 end if open[k][2]<=open[c][2] then break end open[k],open[c]=open[c],open[k] k=c end
    return top[1]
  end
  local gx,gy=b%cols,floor(b/cols)
  local function guess(i) return sqrt((i%cols-gx)^2+(floor(i/cols)-gy)^2) end
  push(a,guess(a))
  while n>0 do
    local i=pop()
    if i==b then break end
    if not done[i] then
      done[i]=true
      for r=-1,1 do for c=-1,1 do if r~=0 or c~=0 then
        local j=i+r*cols+c
        local g=grid[j]
        if g and g>0 and not done[j] and (r==0 or c==0 or (grid[i+c]>0 and grid[i+r*cols]>0)) then
          local k=cost[i]+sqrt(r*r+c*c)*(g==1 and 2.2 or 1)
          if k<(cost[j] or 1e9) then cost[j],from[j]=k,i push(j,k+guess(j)) end
        end
      end end end
    end
  end
  if not cost[b] then return end
  local back={}
  local i=b
  while i do back[#back+1]=i i=from[i] end
  -- Leave out the places on a straight line that has open water on all its length.
  local function clear(p,q)
    local ax,ay=centre(p) local bx,by=centre(q)
    local l=sqrt((ax-bx)^2+(ay-by)^2)
    for k=0,l,3 do local u=k/max(1,l) if grid[L.cell(ax+(bx-ax)*u,ay+(by-ay)*u)]<2 then return false end end
    return l<60
  end
  local way,k={},#back
  while k>=1 do
    local x,y=centre(back[k]) way[#way+1]={x,y}
    if k==1 then break end
    local j=k-1
    for m=1,k-2 do if clear(back[k],back[m]) then j=m break end end
    k=j
  end
  way[1]={x0,y0}
  way[#way+1]={x1,y1}
  return way
end
-- The length of a way in tiles.
function L.long(way) local l=0 for i=2,#way do l=l+sqrt((way[i][1]-way[i-1][1])^2+(way[i][2]-way[i-1][2])^2) end return l end
-- The place after so many tiles, and the number of the next point.
function L.at(way,d)
  for i=2,#way do
    local a,b=way[i-1],way[i]
    local l=sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)
    if d<=l or i==#way then local u=l>0 and min(1,d/l) or 1 return a[1]+(b[1]-a[1])*u,a[2]+(b[2]-a[2])*u,i end
    d=d-l
  end
  return way[1][1],way[1][2],1
end
return L
