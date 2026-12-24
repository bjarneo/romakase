-- The map: eight layers, movement rules, height and changes that heal with time.
local ffi=require 'ffi'
local D,P=require 'defs',require 'places'
local M={}
local W,H,LAND=D.W,D.H,D.LAND
local floor,min,max=math.floor,math.min,math.max
-- deck holds the heights of the corners of decks, and high holds the upper byte of each thing. An older map ends before them.
local names={'terrain','height','floor','thing','region','build','deck','high'}
for _,n in ipairs(names) do M[n]=n~='high' and ffi.new(n=='thing' and 'uint16_t[?]' or 'uint8_t[?]',W*H) or nil end
M.edge=ffi.new('uint8_t[?]',W*H)    -- The sides of a tile where a deck ends: 1 at low x, 2 at low y, 4 at high x and 8 at high y.
M.shade=ffi.new('uint8_t[?]',W*H)
M.block=ffi.new('uint8_t[?]',W*H)   -- 1 blocks walkers, 2 lets a boat pass.
local terrain,height,floors,thing,region,build=M.terrain,M.height,M.floor,M.thing,M.region,M.build
local block,shade,deck,edge=M.block,M.shade,M.deck,M.edge
local T,F,K=D.t,D.f,D.things
local decks=ffi.new('uint8_t[256]')
for name in pairs(D.decks) do decks[F[name]]=1 end
M.places=P
local RIM=D.RIM
local solid,low,lit,lights=ffi.new('uint8_t[?]',D.MOST),ffi.new('uint8_t[?]',D.MOST),ffi.new('uint8_t[?]',D.MOST),{}
for i,t in ipairs(K) do solid[i]=t.solid and 1 or 0 low[i]=(t.low or t.over) and 1 or 0 if t.light then lights[i],lit[i]=t.light,1 end end
M.solid,M.low=solid,low
local lava=T.lava
local lavapool,waterpool=F.lavapool,F.waterpool
local liquid=ffi.new('uint8_t[256]')
for name in pairs(D.wet) do liquid[T[name]]=1 end
local function wet(t) return liquid[t]==1 end

-- The rule for the ground alone, without the thing on it.
local function ground(i)
  local f=floors[i]
  if f>0 then return (f==lavapool or f==waterpool) and 1 or 0 end
  local a,b,c,d=terrain[i],terrain[i+1],terrain[i+W],terrain[i+W+1]
  if a==0 then return 1 end
  if liquid[a]+liquid[b]+liquid[c]+liquid[d]>=3 then
    return (a==lava or b==lava or c==lava or d==lava) and 1 or 3
  end
  local p,q,r,s=height[i],height[i+1],height[i+W],height[i+W+1]
  local low=min(p,q,r,s)
  -- The height 0 is the dark of a gorge in a cave.
  if low==0 or max(p,q,r,s)-low>8 then return 1 end
  -- Nobody steps from a bridge down into a gorge.
  if deck[i]>p+8 or deck[i+1]>q+8 or deck[i+W]>r+8 or deck[i+W+1]>s+8 then return 1 end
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
M.caveVersion=0            -- This number grows with each change in a cave. The map of the level follows it.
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
local cover=ffi.new('uint8_t[?]',D.MOST)
for i,t in ipairs(K) do
  cover[i]=t.tall and 84 or t.wall and 65 or t.solid and 30 or 0
end
-- Two waves break up the light on the ground: sin(x*.62+y*.82) and sin(y*.43-x*.75). Tables hold their parts for each column and row.
local waves=ffi.new('double[?][8]',max(W,H))
for k=0,max(W,H)-1 do
  local w=waves[k]
  w[0],w[1],w[2],w[3]=math.sin(k*.62),math.cos(k*.62),math.sin(k*.75),math.cos(k*.75)
  w[4],w[5],w[6],w[7]=math.sin(k*.82),math.cos(k*.82),math.sin(k*.43),math.cos(k*.43)
end
-- The ground below a terrace of a cave lies in the shadow of the terrace, so the hero sees how deep a pit is.
local cave,last=LAND*W+4*W,W*H-1
local function foot(i)
  local h=height[i]+3
  local near=max(height[i-2],height[i+2],height[i-2*W],height[min(last,i+2*W)])-h
  local far=max(height[i-4],height[i+4],height[i-4*W],height[min(last,i+4*W)])-h
  return min(90,max(0,near*8,far*5))
end
local function groundShade(i)
  local y=floor(i/W)
  local x=i-y*W
  local dx,dy=height[i+1]-height[i-1],height[i+W]-height[i-W]
  local u,v=waves[x],waves[y]
  local n=(u[0]*v[5]+u[1]*v[4])*10+(v[6]*u[3]-v[7]*u[2])*13+((y*512+x)*7919%31)*.83
  local shadow=max(cover[thing[i]]*.35,cover[thing[i-W]]*.42,cover[thing[i-1]],cover[thing[i-W-1]]*.85,cover[thing[i-2]]*.51)
  if i>=cave then shadow=max(shadow,foot(i)) end
  return max(96,min(255,211+dx*8+dy*3+n-shadow))
end

-- A tile beside a deck draws the side of the deck, unless its own ground or its own deck goes on at the same height.
local function rims()
  ffi.fill(edge,W*H)
  for i=W+1,W*H-W-2 do if decks[floors[i]]==1 then
    local function side(j,a,b,bit)
      local own=decks[floors[j]]==1 and deck or height
      if deck[a]>own[a]+2 or deck[b]>own[b]+2 or own==height and liquid[terrain[a]]+liquid[terrain[b]]==2 then edge[j]=edge[j]+bit end
    end
    side(i+1,i+1,i+W+1,1) side(i+W,i+W,i+W+1,2) side(i-1,i,i+W,4) side(i-W,i,i+1,8)
  end end
end
local deep=ffi.new('uint16_t[?]',W)
function M.load(data)
  M.lights={}
  M.mapVersion,M.changed=M.mapVersion+1,{}
  local p=1
  -- The two bytes of a thing are in two layers of the file. They wait in block and edge, which get their own values later.
  local into={thing=block,high=edge}
  ffi.fill(deck,W*H) ffi.fill(edge,W*H)
  for _,n in ipairs(names) do
    if p>#data then break end
    local a,b,c=data:byte(p,p+2)
    local size=a*65536+b*256+c
    local out,k=into[n] or M[n],0
    local src=ffi.cast('const uint8_t*',data)+p+2
    -- Zero runs clear the floors, walls and house numbers from the last realm.
    for i=0,size-2,2 do local r,v=src[i],src[i+1] ffi.fill(out+k,r,v) k=k+r end
    p=p+3+size
  end
  M.era=M.era+1
  for i=0,W*H-1 do thing[i]=block[i]+edge[i]*256 end
  rims()
  -- An empty tile is dark and closed. Most cave places are empty.
  ffi.fill(shade,W*H) ffi.fill(block,W*H,1)
  -- Count the wet tiles in a line up to 8 rows ahead. In the middle of 17 of them the sea has its full depth.
  ffi.fill(deep,W*2)
  for y=0,H-2 do
    local along=0
    -- The land does not see the caves below it.
    local top,low=y<LAND and 0 or LAND*W,(y<LAND and LAND or H)*W-1
    for x=0,W-1 do
      local i=y*W+x
      local t=terrain[i]
      if y+8<H then deep[x]=liquid[terrain[i+8*W]]==1 and deep[x]+1 or 0 else deep[x]=0 end
      if x+8<W then along=liquid[terrain[i+8]]==1 and along+1 or 0 else along=0 end
      if t>0 or floors[i]>0 then
        if liquid[t]==1 then
          -- Water grows darker away from the shore.
          local s=212
          if along>=17 and deep[x]>=17 then s=160
          else for k=2,8,2 do if liquid[terrain[max(top,i-k)]]==1 and liquid[terrain[min(low,i+k)]]==1 and liquid[terrain[max(top,i-k*W)]]==1 and liquid[terrain[min(low,i+k*W)]]==1 then s=s-13 else break end end end
          shade[i]=s
        elseif height[i]==0 then shade[i]=16
        elseif i>W then shade[i]=groundShade(i) end
        block[i]=rule(i)
        local th=thing[i]
        if th>0 and lit[th]==1 then addLight(x,y,th) end
      end
    end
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
  if decks[floors[i]]==1 then return ((deck[i]+(deck[i+1]-deck[i])*u)*(1-v)+(deck[i+W]+(deck[i+W+1]-deck[i+W])*u)*v)*D.HEIGHT end
  local a,b,c,d=height[i],height[i+1],height[i+W],height[i+W+1]
  -- An arrow or a wing above a gorge keeps the height of the rim.
  if a*b*c*d==0 then a,b,c,d=a==0 and RIM or a,b==0 and RIM or b,c==0 and RIM or c,d==0 and RIM or d end
  return ((a+(b-a)*u)*(1-v)+(c+(d-c)*u)*v)*D.HEIGHT+D.lift[floors[i]]
end
-- Return the height in pixels of the ground or the deck below a thing on the tile i.
function M.base(i)
  local h=decks[floors[i]]==1 and deck or height
  return (h[i]+h[i+W+1])*D.HEIGHT/2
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
  if r<.5 then
    local x0,y0,x1,y1=x-r,y-r,x+r,y+r
    if x0<1 or y0<1 or x1>=W-1 or y1>=H-1 then return false end
    x0,y0,x1,y1=floor(x0),floor(y0)*W,floor(x1),floor(y1)*W
    if boat then return min(block[y0+x0],block[y0+x1],block[y1+x0],block[y1+x1])>=2 end
    if block[y0+x0]+block[y0+x1]+block[y1+x0]+block[y1+x1]>0 then return false end
    return true
  end
  local x0,x1=floor(x-r),floor(x+r)
  for j=floor(y-r),floor(y+r) do
    local v=max(j-y,y-j-1,0)
    local row=j*W
    -- Most tiles around a body are open, so only the others need the exact test.
    local safe=j>=1 and j<H-1 and x0>=1 and x1<W-1 and not boat
    for i=x0,x1 do
      if not safe or block[row+i]~=0 then
        local u=max(i-x,x-i-1,0)
        if u*u+v*v<r*r and not free(i,j,boat,force) then return false end
      end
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
    -- The short slip leads a wide body into a gap of one tile.
    for k=1,-1,-2 do if (clear(x+dx,y+k*.42,r,boat) or clear(x+dx,y+k*.14,r,boat)) and clear(x,y+k*step,r,boat) then y=y+k*step break end end
  end
  if clear(x,y+dy,r,boat) then y=y+dy
  elseif dx==0 or math.abs(dy)>math.abs(dx)*2 then
    local step=math.abs(dy)
    for k=1,-1,-2 do if (clear(x+k*.42,y+dy,r,boat) or clear(x+k*.14,y+dy,r,boat)) and clear(x+k*step,y,r,boat) then x=x+k*step break end end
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
-- Return true when a body can walk on the straight line between two points. A gorge or a pool on the line does not stop the sight.
function M.straight(x1,y1,x2,y2)
  local dx,dy=x2-x1,y2-y1
  local n=math.ceil(math.sqrt(dx*dx+dy*dy)*2)
  for k=1,n-1 do if block[floor(y1+dy*k/n)*W+floor(x1+dx*k/n)]~=0 then return false end end
  return true
end
-- render.lua keeps the finished ground of each diagonal of tiles. stamps holds the last change of each one, and era the last change of the whole map.
-- So each change of the ground, the floor or a thing must go through M.set or M.refresh.
local stamps=ffi.new('int32_t[?]',W+H+16)
M.stamps,M.era=stamps,0
local change=0
function M.refresh(x,y)
  local i=y*W+x
  block[i]=rule(i)
  change=change+1
  -- A tile shows the ground and the light of its neighbours too.
  for s=max(0,x+y-3),x+y+4 do stamps[s]=change end
end
M.timed={}
function M.set(x,y,id)
  local i=y*W+x
  if type(id)=='string' then id=K[id].id end
  -- What the hero builds stays. A tree that fell here before does not come back through the floor.
  M.timed[i]=nil
  -- Both surface maps show buildings, trees and the shade they cast.
  if y>=LAND then M.caveVersion=M.caveVersion+1
  elseif cover[thing[i]]~=cover[id or 0] then M.mapVersion=M.mapVersion+1 M.changed[#M.changed+1]=i end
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
-- A thing comes back when its time is over and nobody stands on its tile. taken(x,y) tells if a creature is there.
function M.update(dt,hx,hy,taken)
  for i,c in pairs(M.timed) do
    c.t=c.t-dt
    if c.t<=0 and (math.abs(c.x-hx)>1 or math.abs(c.y-hy)>1) then
      if not taken or not taken(c.x,c.y) then M.timed[i]=nil M.set(c.x,c.y,c.old) return end
      c.t=2
    end
  end
end
function M.regionName(x,y)
  local r=region[M.at(x,y)]
  if r>200 then return P.dungeons[r-200].name,r end
  if r>100 then return P.towns[r-100].name,r end
  return r>0 and P.regions[r].name or 'The Sea',r
end
function M.dungeon(y) return y>=LAND end
-- Each cave level has a square place of its own below the land. The number of the place finds its cave and its level.
local SLOT=D.SLOT
local across=W/SLOT
local levels={}
local function slot(x,y) return floor((y-LAND)/SLOT)*across+floor(x/SLOT) end
for _,d in ipairs(P.dungeons) do for l,v in ipairs(d.levels) do levels[slot(v.ux,v.uy)]={d,l} end end
-- Return the row of the cave and the number of the level, or nil on the land.
function M.level(x,y)
  local q=y>=LAND and levels[slot(x,y)]
  if q then return q[1],q[2] end
end
-- A level with the field nomap has no map. Return its text for the player, or nil.
function M.nomap(x,y) local d,l=M.level(x,y) return d and d.levels[l].nomap end
-- Return the door on the land that is closest to a level of a cave, or nil. A point on the land is its own door.
function M.door(x,y)
  while y>=LAND do
    local d,l=M.level(x,y)
    if not d then return end
    x,y=d.ex,d.ey
    local best=l-1
    for _,q in ipairs(d.doors or {}) do local far=math.abs(q.level-l) if far<best then best,x,y=far,q.x,q.y end end
  end
  return x,y
end
-- Return the row of the town, the land or the cave at a point, and the number of its region.
local function place(x,y)
  local r=region[floor(y)*W+floor(x)]
  return r>200 and P.dungeons[r-200] or r>100 and r<200 and P.towns[r-100] or r>0 and r<100 and P.regions[r] or nil,r
end
-- Return the number of the region that gives the weather and the music. A new land borrows them from an old one with its field like.
function M.land(x,y) local p,r=place(x,y) return p and p.like or r end
-- Return the name of a tune that belongs to this place, or nil. A level of a cave can have a tune of its own.
function M.tune(x,y)
  local d,l=M.level(x,y)
  local p=place(x,y)
  return l and d.levels[l].tune or p and p.tune
end
-- The land is one space, and each cave level is another one. Return true when both points lie in the same space.
function M.together(ax,ay,bx,by)
  if ay<LAND or by<LAND then return ay<LAND and by<LAND end
  return slot(ax,ay)==slot(bx,by)
end
-- Return the edges of the space around a point.
function M.bounds(x,y)
  if y<LAND then return 0,0,W-1,LAND-1 end
  local x0,y0=floor(x/SLOT)*SLOT,LAND+floor((y-LAND)/SLOT)*SLOT
  return x0,y0,x0+SLOT-1,y0+SLOT-1
end
-- Find the closest free land at any distance, or the closest open water when boat is true. The place is never a closed yard
-- or a pond: the way on from it reaches at least 40 tiles. The search stays in the space of the point.
local spread={}
local function roomy(x,y,boat)
  local known,n,at={},1,1
  spread[1]=y*W+x known[spread[1]]=true
  while at<=n and n<40 do
    local i=spread[at] at=at+1
    for k=0,3 do
      local u,v=i%W+(k==0 and 1 or k==1 and -1 or 0),floor(i/W)+(k==2 and 1 or k==3 and -1 or 0)
      local j=v*W+u
      if not known[j] and clear(u+.5,v+.5,.3,boat) then known[j]=true n=n+1 spread[n]=j end
    end
  end
  return n>=40
end
function M.shore(x,y,boat)
  local x0,y0,x1,y1=M.bounds(x,y)
  local cx,cy=max(x0,min(x1,floor(x))),max(y0,min(y1,floor(y)))
  local best,bx,by=1e9
  for r=0,max(cx-x0,x1-cx,cy-y0,y1-cy) do
    -- A tile of the ring r is at least r-1 tiles away.
    if (r-1)*(r-1)>best then break end
    for v=max(y0,cy-r),min(y1,cy+r) do
      local step=(v==cy-r or v==cy+r) and 1 or max(1,2*r)
      for u=cx-r,cx+r,step do
        if u>=x0 and u<=x1 and clear(u+.5,v+.5,.3,boat) then
          local d=(u+.5-x)^2+(v+.5-y)^2
          if d<best and roomy(u,v,boat) then best,bx,by=d,u+.5,v+.5 end
        end
      end
    end
  end
  return bx,by
end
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
-- One byte of the map holds the number of a building. A new house takes the number of a house that the hero sold.
-- Return nil when no number is free.
function M.number()
  local list=P.buildings
  for i=1,#list do if list[i].gone then return i end end
  return #list<255 and #list+1 or nil
end
-- Raise a building from a record. Player houses use this.
function M.raise(b)
  local id=M.number() or 255
  P.buildings[id]=b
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
