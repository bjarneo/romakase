-- The map: six byte layers, movement rules, height and changes that heal with time.
local ffi=require 'ffi'
local D,P=require 'defs',require 'places'
local M={}
local W,H,LAND=D.W,D.H,D.LAND
local floor,min,max=math.floor,math.min,math.max
local names={'terrain','height','floor','thing','region','build'}
for _,n in ipairs(names) do M[n]=ffi.new('uint8_t[?]',W*H) end
M.shade=ffi.new('uint8_t[?]',W*H)
M.block=ffi.new('uint8_t[?]',W*H)   -- 1 blocks walkers, 2 lets a boat pass.
local terrain,height,floors,thing,region,build=M.terrain,M.height,M.floor,M.thing,M.region,M.build
local block,shade=M.block,M.shade
local T,F,K=D.t,D.f,D.things
M.places=P
local solid,low,lights=ffi.new('uint8_t[256]'),ffi.new('uint8_t[256]'),{}
for i,t in ipairs(K) do solid[i]=t.solid and 1 or 0 low[i]=(t.low or t.over) and 1 or 0 if t.light then lights[i]=t.light end end
M.solid,M.low=solid,low
local water,murk,lava=T.water,T.murk,T.lava
local lavapool,waterpool=F.lavapool,F.waterpool
local function wet(t) return t==water or t==murk or t==lava end

-- The rule for the ground alone, without the thing on it.
local function ground(i)
  local f=floors[i]
  if f>0 then return (f==lavapool or f==waterpool) and 1 or 0 end
  local a,b,c,d=terrain[i],terrain[i+1],terrain[i+W],terrain[i+W+1]
  if a==0 then return 1 end
  local n,sea=0,0
  if wet(a) then n=n+1 end if wet(b) then n=n+1 end if wet(c) then n=n+1 end if wet(d) then n=n+1 end
  if n>=3 then
    if a~=lava and b~=lava and c~=lava and d~=lava then sea=2 end
    return 1+sea
  end
  local p,q,r,s=height[i],height[i+1],height[i+W],height[i+W+1]
  if max(p,q,r,s)-min(p,q,r,s)>8 then return 1 end
  return 0
end
local function rule(i) if thing[i]>0 and solid[thing[i]]==1 then return 1 end return ground(i) end
-- A great body breaks these things in its way. The value names what is left.
local wreck={}
for i,t in ipairs(K) do if t.use=='chop' then wreck[i]='stump' end end
for _,name in ipairs{'cactus','giantcap','boulder','snowrock','barrel','crate','table','hay','fence_x','fence_y','logs','trough','tent'} do wreck[K[name].id]='rubble' end
-- Lights sit in 16 by 16 tile cells so that the renderer reads only the near ones.
M.lights={}
M.mapVersion=0
M.changed={}               -- The tiles that changed after the last full load. The maps of the interface follow them.
local function cell(x,y) return floor(y/16)*64+floor(x/16) end
local function addLight(x,y,id)
  local l=lights[id]
  if not l then return end
  local c=cell(x,y)
  local t=M.lights[c]
  if not t then t={} M.lights[c]=t end
  t[#t+1]={x=x+.5,y=y+.5,l=l,id=id}
end
local function dropLight(x,y)
  local t=M.lights[cell(x,y)]
  if t then for i=#t,1,-1 do if t[i].x==x+.5 and t[i].y==y+.5 then table.remove(t,i) end end end
end

-- Shade the tile corners once. Tall objects cast shade to the lower right.
local cover=ffi.new('uint8_t[256]')
for i,t in ipairs(K) do
  cover[i]=t.tall and 84 or t.wall and 65 or t.solid and 30 or 0
end
local function groundShade(i)
  local x,y=i%W,floor(i/W)
  local dx,dy=height[i+1]-height[i-1],height[i+W]-height[i-W]
  local n=math.sin(x*.62+y*.82)*10+math.sin(y*.43-x*.75)*13+(i*7919%31)*.83
  local shadow=max(cover[thing[i]]*.35,cover[thing[i-W]]*.42,cover[thing[i-1]],cover[thing[i-W-1]]*.85,cover[thing[i-2]]*.51)
  return max(96,min(255,211+dx*8+dy*3+n-shadow))
end

function M.load(data)
  M.lights={}
  M.mapVersion,M.changed=M.mapVersion+1,{}
  local p=1
  for _,n in ipairs(names) do
    local a,b,c=data:byte(p,p+2)
    local size=a*65536+b*256+c
    local out,k=M[n],0
    local src=ffi.cast('const uint8_t*',data)+p+2
    -- Zero runs clear the floors, walls and house numbers from the last realm.
    for i=0,size-2,2 do local r,v=src[i],src[i+1] ffi.fill(out+k,r,v) k=k+r end
    p=p+3+size
  end
  for i=W+1,W*(H-1)-2 do
    local t=terrain[i]
    if t>0 or floors[i]>0 then
      local s
      if wet(t) then
        s=212
        -- Water grows darker away from the shore.
        for k=1,4 do if wet(terrain[max(0,i-k*2)]) and wet(terrain[min(W*H-1,i+k*2)]) and wet(terrain[max(0,i-k*2*W)]) and wet(terrain[min(W*H-1,i+k*2*W)]) then s=s-13 else break end end
      else s=groundShade(i) end
      shade[i]=s
    end
    block[i]=(i<W*(H-1)) and rule(i) or 1
    if thing[i]>0 and lights[thing[i]] then addLight(i%W,floor(i/W),thing[i]) end
  end
  -- The last row of the land borders the caves, so it is closed too.
  for x=0,W-1 do block[x]=1 block[(LAND-1)*W+x]=1 block[(H-1)*W+x]=1 end
  for y=0,H-1 do block[y*W]=1 block[y*W+W-1]=1 end
end
function M.at(x,y) return floor(y)*W+floor(x) end
function M.name(i) return thing[i]>0 and K[thing[i]].name end
function M.def(i) return K[thing[i]] end
-- Return the ground height in pixels.
function M.z(x,y)
  local xi,yi=floor(x),floor(y)
  if xi<0 or yi<0 or xi>=W-1 or yi>=H-1 then return 16 end
  local i=yi*W+xi
  local u,v=x-xi,y-yi
  local a,b,c,d=height[i],height[i+1],height[i+W],height[i+W+1]
  return ((a+(b-a)*u)*(1-v)+(c+(d-c)*u)*v)*D.HEIGHT+(floors[i]==F.dock and 2 or 0)
end
local function free(x,y,boat,force)
  if x<1 or y<1 or x>=W-1 or y>=H-1 then return false end
  local i=floor(y)*W+floor(x)
  local b=block[i]
  if boat then return b>=2 end
  return b==0 or force and wreck[thing[i]]~=nil and ground(i)==0 or false
end
M.free=free
-- A body below half a tile needs four free corners. A larger one needs each tile that its circle touches,
-- so no tree or pillar can stand between its test points. With force set, trees and boulders do not count.
local function clear(x,y,r,boat,force)
  if r<.5 then return free(x-r,y-r,boat) and free(x+r,y-r,boat) and free(x-r,y+r,boat) and free(x+r,y+r,boat) end
  for j=floor(y-r),floor(y+r) do
    local v=max(j-y,y-j-1,0)
    for i=floor(x-r),floor(x+r) do
      local u=max(i-x,x-i-1,0)
      if u*u+v*v<r*r and not free(i,j,boat,force) then return false end
    end
  end
  return true
end
M.clear=clear
-- Return true when a body can go along the straight line between two points.
local function way(x1,y1,x2,y2,r,boat,force)
  local dx,dy=x2-x1,y2-y1
  local n=math.ceil(math.sqrt(dx*dx+dy*dy)*3)
  for k=1,n do if not clear(x1+dx*k/n,y1+dy*k/n,r,boat,force) then return false end end
  return true
end
M.way=way
-- A large body can stand in a blocked place, for example when a tree grows again. It walks to the closest clear place.
-- Its centre does not go through a wall. When no clear place is near, the body stays and the result is false.
local function leave(e,step,r,boat)
  local x,y=e.x,e.y
  if not (e.outX and clear(e.outX,e.outY,r,boat) and (e.outX-x)^2+(e.outY-y)^2<9) then
    local open=free(x,y,boat)
    e.outX=nil
    for k=1,8 do
      for a=0,15 do
        local u,v=x+math.cos(a*math.pi/8)*k*.25,y+math.sin(a*math.pi/8)*k*.25
        if clear(u,v,r,boat) and (not open or way(x,y,u,v,.1,boat)) then e.outX,e.outY=u,v break end
      end
      if e.outX then break end
    end
    if not e.outX then return false end
  end
  local dx,dy=e.outX-x,e.outY-y
  local k=min(1,step/max(.001,math.sqrt(dx*dx+dy*dy)))
  e.x,e.y=x+dx*k,y+dy*k
  return true
end
-- Move a round body. The body slides along walls and slips around corners.
function M.move(e,dx,dy,r,boat)
  r=r or .28
  local x,y=e.x,e.y
  if not clear(x,y,r,boat) then
    if r>=.5 then return leave(e,math.sqrt(dx*dx+dy*dy),r,boat) end
    -- Leave a blocked place by the shortest way.
    for k=1,6 do for a=0,7 do local nx,ny=x+math.cos(a*.785)*k*.25,y+math.sin(a*.785)*k*.25 if clear(nx,ny,r,boat) then e.x,e.y=nx,ny return true end end end
    -- Far from free ground, such as a shade at sea, the body moves on. It never leaves the land or the caves.
    local top,low=y<LAND and 0 or LAND,y<LAND and LAND or H
    e.x,e.y=max(1+r,min(W-1-r,x+dx)),max(top+1+r,min(low-1-r,y+dy)) return true
  end
  if e.outX then e.outX=nil end
  local ox,oy=x,y
  if clear(x+dx,y,r,boat) then x=x+dx
  elseif dy==0 or math.abs(dx)>math.abs(dy)*2 then
    local step=math.abs(dx)
    for k=1,-1,-2 do if clear(x+dx,y+k*.42,r,boat) and clear(x,y+k*step,r,boat) then y=y+k*step break end end
  end
  if clear(x,y+dy,r,boat) then y=y+dy
  elseif dx==0 or math.abs(dy)>math.abs(dx)*2 then
    local step=math.abs(dy)
    for k=1,-1,-2 do if clear(x+k*.42,y+dy,r,boat) and clear(x+k*step,y,r,boat) then x=x+k*step break end end
  end
  e.x,e.y=x,y
  return (x-ox)^2+(y-oy)^2>1e-7
end
-- A straight line of sight. Low things do not block it.
function M.sight(x1,y1,x2,y2)
  local dx,dy=x2-x1,y2-y1
  local n=math.ceil(math.sqrt(dx*dx+dy*dy)*2)
  for k=1,n-1 do
    local i=floor(y1+dy*k/n)*W+floor(x1+dx*k/n)
    local t=thing[i]
    if t>0 and solid[t]==1 and low[t]==0 and (K[t].wall or K[t].tall) then return false end
    if height[i]*2>max(M.z(x1,y1),M.z(x2,y2))+26 then return false end
  end
  return true
end
function M.refresh(x,y) local i=y*W+x block[i]=rule(i) end
M.timed={}
function M.set(x,y,id)
  local i=y*W+x
  if type(id)=='string' then id=K[id].id end
  -- What the hero builds stays. A tree that fell here before does not come back through the floor.
  M.timed[i]=nil
  -- Both surface maps show buildings, trees and the shade they cast.
  if y<LAND and cover[thing[i]]~=cover[id or 0] then M.mapVersion=M.mapVersion+1 M.changed[#M.changed+1]=i end
  dropLight(x,y)
  thing[i]=id or 0
  if id and lights[id] then addLight(x,y,id) end
  M.refresh(x,y)
  for v=y,min(y+1,H-2) do for u=x,min(x+2,W-2) do
    local k=v*W+u
    if k>W and not wet(terrain[k]) then shade[k]=groundShade(k) end
  end end
end
-- Timed changes, such as a felled tree. The map heals when the time runs out.
function M.swap(x,y,id,seconds)
  local i=y*W+x
  local old=M.timed[i] and M.timed[i].old or thing[i]
  M.set(x,y,id)
  M.timed[i]={old=old,t=seconds,x=x,y=y}
end
-- Break the trees and the boulders that a circle touches. They grow again later. fn gets the place and the thing of each one.
function M.trample(x,y,r,fn)
  for j=floor(y-r),floor(y+r) do
    local v=max(j-y,y-j-1,0)
    for i=floor(x-r),floor(x+r) do
      local u=max(i-x,x-i-1,0)
      local k=j*W+i
      if u*u+v*v<r*r and i>0 and j>0 and i<W-1 and j<H-1 then
        local t=thing[k]
        if t>0 and wreck[t] and ground(k)==0 then M.swap(i,j,wreck[t],240+k%120) fn(i+.5,j+.5,K[t]) end
      end
    end
  end
end
function M.update(dt,hx,hy)
  for i,c in pairs(M.timed) do
    c.t=c.t-dt
    if c.t<=0 and (math.abs(c.x-hx)>1 or math.abs(c.y-hy)>1) then M.timed[i]=nil M.set(c.x,c.y,c.old) return end
  end
end
function M.regionName(x,y)
  local r=region[M.at(x,y)]
  if r>200 then return P.dungeons[r-200].name,r end
  if r>100 then return P.towns[r-100].name,r end
  return r>0 and P.regions[r].name or 'The Sea',r
end
function M.dungeon(y) return y>=LAND end
function M.near(x,y,r,test)
  -- Return the closest thing that passes the test.
  local best,bx,by=1e9
  for j=floor(y-r),floor(y+r) do for i=floor(x-r),floor(x+r) do
    if i>=0 and j>=0 and i<W and j<H then
      local t=thing[j*W+i]
      if t>0 and test(K[t],i,j) then local d=(i+.5-x)^2+(j+.5-y)^2 if d<best and d<=r*r then best,bx,by=d,i,j end end
    end
  end end
  return bx,by
end
-- The maps of the interface draw all tiles of this building again.
local function remap(b)
  for y=b.y0,b.y1 do for x=b.x0,b.x1 do M.changed[#M.changed+1]=y*W+x end end
  M.mapVersion=M.mapVersion+1
end
-- Raise a building from a record. Player houses use this.
function M.raise(b)
  local list=P.buildings
  list[#list+1]=b
  local id=#list
  local base=height[b.y0*W+b.x0]
  for y=b.y0,b.y1+1 do for x=b.x0,b.x1+1 do height[y*W+x]=base end end
  for y=b.y0,b.y1 do for x=b.x0,b.x1 do
    local i=y*W+x
    build[i],floors[i]=id,F[b.floor or 'planks']
    local edge=x==b.x0 or y==b.y0 or x==b.x1 or y==b.y1
    local corner=(x==b.x0 or x==b.x1) and (y==b.y0 or y==b.y1)
    M.set(x,y,edge and ((not corner and (x+y)%2==0 and K['win_'..b.wall] and 'win_' or 'wall_')..b.wall) or nil)
  end end
  M.set(b.dx,b.dy,'door_'..b.wall)
  for _,q in ipairs(b.things or {}) do M.set(b.x0+q[2],b.y0+q[3],q[1]) end
  for y=b.y0-1,b.y1+1 do for x=b.x0-1,b.x1+1 do M.refresh(x,y) end end
  remap(b)
  return id
end
function M.raze(id)
  local b=P.buildings[id]
  for y=b.y0,b.y1 do for x=b.x0,b.x1 do local i=y*W+x build[i],floors[i]=0,0 M.set(x,y,nil) end end
  b.gone=true
  remap(b)
end
return M
