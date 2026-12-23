-- Draw cave levels on a grid of 64 by 64 tiles. This file knows nothing of the map, so the rules test can call it alone.
--   local level=dofile('scripts/thornkeep/levels.lua').make{plan='gorge',rnd=math.random,natural=true}
-- A level always has these points, or make raises an error:
--   up        the stair to the level above, with free ground around it
--   down      the stair to the next level, or boss and hall in the last level
--   guard     the place of the creature that holds the stair, or of the boss in the last level
--   look      a place near the way from where the hero sees the guard across a gorge or a pool
--   rooms     rooms with a kind: side rooms hold a chest, camps hold creatures
-- The way from up to down is a loop. A hero can go around each narrow place that is not beside a stair.
-- A plan can also be a function of your own. It draws on the canvas b and sets the points. An example with a long pool:
--   function(b)
--     b.area(32,32,14,14)                          -- ground with this centre and this half of its size
--     b.area(32,32,2.5,10,POOL)                    -- the pool between the hero and the guard
--     b.room(11,26,4,4,'side') b.room(53,38,4,4,'side')
--     b.way({{11,26},{20,26}},3) b.way({{53,38},{44,38}},3)
--     b.up,b.look,b.guard,b.down={20,32},{28,31},{35,34},{38,33}
--   end
-- The canvas also has bridge, lift, set, get and noise. b.turn=false keeps the level from the random mirror.
-- b.own={{x,y,'name'}} holds things that the plan places. A solid one stays away when it closes a way.
-- b.far is the fewest steps from the view to the guard, 20 by default. b.passage=true is for a level without a guard, such as a road
-- below the sea: the view can then lie at its far end.
local ffi=require 'ffi'
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
local M={}
local N=64
-- The values of a cell. A pool is a gorge, water or lava. A bridge crosses a pool.
local ROCK,GROUND,POOL,BRIDGE=0,1,2,3
M.N,M.ROCK,M.GROUND,M.POOL,M.BRIDGE=N,ROCK,GROUND,POOL,BRIDGE
M.STEEP=8                  -- A tile is a cliff when its corners differ by more than this. World.load uses the same number.
local sides={{1,0},{-1,0},{0,1},{0,-1}}

-- The canvas ---------------------------------------------------------------------
-- A plan draws with these functions. natural=true draws uneven caves, and false draws straight halls.
local function canvas(rnd,natural)
  local b={rnd=rnd,natural=natural,c=ffi.new('uint8_t[?]',N*N),h=ffi.new('float[?]',(N+1)*(N+1)),rooms={},cover={},own={},turn=true}
  local grid={}
  for i=0,1023 do grid[i]=rnd() end
  -- Smooth random numbers from 0 to 1.
  function b.noise(x,y)
    local i,j=floor(x),floor(y)
    local u,v=x-i,y-j
    u,v=u*u*(3-2*u),v*v*(3-2*v)
    local function at(a,c) return grid[(c%32)*32+a%32] end
    local p,q=at(i,j)+(at(i+1,j)-at(i,j))*u,at(i,j+1)+(at(i+1,j+1)-at(i,j+1))*u
    return p+(q-p)*v
  end
  function b.get(x,y) return x>=0 and y>=0 and x<N and y<N and b.c[y*N+x] or ROCK end
  -- Two tiles at the edge of the place stay rock.
  function b.set(x,y,v) if x>=2 and y>=2 and x<=61 and y<=61 then b.c[y*N+x]=v end end
  -- Fill the area around cx,cy. only=true changes rock and nothing else.
  function b.area(cx,cy,rx,ry,v,only)
    for y=floor(cy-ry-2),floor(cy+ry+2) do for x=floor(cx-rx-2),floor(cx+rx+2) do
      local p,q=(x+.5-cx)/rx,(y+.5-cy)/ry
      local inside
      if natural then inside=p*p+q*q<1+(b.noise(x*.37+cx,y*.37+cy)-.5)*.8 else inside=abs(p)<1 and abs(q)<1 end
      if inside and (not only or b.get(x,y)==ROCK) then b.set(x,y,v or GROUND) end
    end end
  end
  -- Call step(x,y,w) along a line of points: a curve in a cave, straight parts in a hall. In a straight part, along is true when x changes.
  local function trace(points,w,step)
    if natural then
      for k=1,#points-1 do
        local p0,p1,p2,p3=points[max(1,k-1)],points[k],points[k+1],points[min(#points,k+2)]
        local n=max(2,floor(sqrt((p2[1]-p1[1])^2+(p2[2]-p1[2])^2)*2.5))
        for q=0,n do
          local t=q/n
          local function mix(a,c,d,e) return .5*(2*c+(d-a)*t+(2*a-5*c+4*d-e)*t*t+(3*c-a-3*d+e)*t*t*t) end
          local x,y=mix(p0[1],p1[1],p2[1],p3[1]),mix(p0[2],p1[2],p2[2],p3[2])
          step(x,y,w*(1.12+b.noise(x*.3+7,y*.3+3)*.4))
        end
      end
    else
      for k=1,#points-1 do
        local x,y,u,v=floor(points[k][1])+.5,floor(points[k][2])+.5,floor(points[k+1][1])+.5,floor(points[k+1][2])+.5
        -- The longer part comes first, so that a corner lies near the goal.
        local flat=abs(u-x)>abs(v-y)
        for part=1,2 do
          local along=(part==1)==flat
          local from,to=along and x or y,along and u or v
          local s=from<to and 1 or -1
          for q=from,to,s do if along then x=q else y=q end step(x,y,w,along) end
          if along then x=to else y=to end
          step(x,y,w,along)
        end
      end
    end
  end
  local function stamp(x,y,w,from,to)
    local r=w/2
    for j=floor(y-r),floor(y+r) do for i=floor(x-r),floor(x+r) do
      local p,q=i+.5-x,j+.5-y
      if (natural and p*p+q*q<=r*r+.1 or not natural and abs(p)<r and abs(q)<r) and b.get(i,j)==from then b.set(i,j,to) end
    end end
  end
  -- Dig a way of w tiles through the rock. It never fills a pool.
  function b.way(points,w) trace(points,w or 3.4,function(x,y,k) stamp(x,y,k,ROCK,GROUND) end) end
  -- Lay a bridge of w tiles across a pool. A row of planks always has the full width, so the ends are straight at an uneven bank too.
  function b.bridge(points,w)
    local old=natural
    natural=false
    trace(points,w or 3,function(x,y,k,along)
      local r=math.ceil(k/2)-1
      for q=-r,r do
        local over=false
        for pass=1,2 do for p=-r,r do
          local i,j=floor(x)+(along and q or p),floor(y)+(along and p or q)
          local c=b.get(i,j)
          if pass==1 then over=over or c==POOL elseif over and (c==POOL or c==GROUND) then b.set(i,j,BRIDGE) end
        end end
      end
    end)
    natural=old
  end
  -- Dig a room and keep it in the list. kind is side, camp or way. A room of a cave gets two lobes.
  function b.room(cx,cy,rx,ry,kind)
    b.area(cx,cy,rx,ry,GROUND,true)
    if natural then for _=1,2 do local a=rnd()*6.28 b.area(cx+cos(a)*rx*.8,cy+sin(a)*ry*.8,rx*(.45+rnd()*.25),ry*(.45+rnd()*.25),GROUND,true) end end
    local r={x=floor(cx),y=floor(cy),rx=rx,ry=ry,kind=kind or 'way'}
    b.rooms[#b.rooms+1]=r
    return r
  end
  -- Raise the ground: f(x,y) returns the height of a corner. One step is 2 pixels.
  function b.lift(f) for y=0,N do for x=0,N do b.h[y*(N+1)+x]=f(x,y) end end end
  function b.steep(x,y)
    local h,i=b.h,y*(N+1)+x
    local p,q,r,s=h[i],h[i+1],h[i+N+1],h[i+N+2]
    return max(p,q,r,s)-min(p,q,r,s)
  end
  function b.top(x,y) local h,i=b.h,y*(N+1)+x return max(h[i],h[i+1],h[i+N+1],h[i+N+2]) end
  -- Return true when a body can stand on the cell.
  function b.free(x,y) local v=b.get(x,y) return v==BRIDGE or v==GROUND and b.steep(x,y)<=M.STEEP end
  return b
end

-- Shuffle a list and return its first n rows.
local function some(list,n,rnd)
  for i=#list,2,-1 do local j=rnd(i) list[i],list[j]=list[j],list[i] end
  for i=#list,n+1,-1 do list[i]=nil end
  return list
end

-- The plans ----------------------------------------------------------------------
local plans={}
M.plans=plans
-- A gorge splits the level. The hero arrives on one bank and sees the guard on the other bank. Two bridges stand far apart.
function plans.gorge(b)
  local rnd=b.rnd
  local p1,p2=rnd()*6.28,rnd()*6.28
  local g=b.wide and 3 or 2.4
  local function line(x) return b.natural and 32+2.2*sin(x*.1+p1)+1.1*sin(x*.27+p2) or 32 end
  local function bank(x,k) return 4.6+(b.natural and (b.noise(x*.17,k)-.5)*3 or 0) end
  for x=3,60 do
    local y=line(x+.5)
    local n,s=bank(x,3.5),bank(x,9.5)
    for v=floor(y-g-n),floor(y+g+s) do
      local d=v+.5-y
      if abs(d)<g then b.set(x,v,POOL) elseif x>4 and x<59 then b.set(x,v,GROUND) end
    end
  end
  local w=b.bridges or 3
  for _,x in ipairs{rnd(9,13),rnd(49,53)} do
    b.bridge({{x+.5,line(x)-g-2},{x+.5,line(x)+g+2}},w)
    for _,s in ipairs{-1,1} do b.rooms[#b.rooms+1]={x=x,y=floor(line(x)+s*(g+2.4)),rx=3,ry=2,kind='camp'} end
  end
  local ex=rnd(27,36)
  local near=line(ex)-g
  local top=near-bank(ex,3.5)
  b.area(ex+.5,top-2.4,4.6,4.4,GROUND,true)
  b.up,b.look={ex,floor(top-2.5)},{ex,floor(near-1.1)}
  -- The guard stands 3 tiles to the side, so that the screen shows it near its middle and not in a corner.
  local dx=ex+3
  local far=line(dx)+g
  local low=far+bank(dx,9.5)
  b.area(dx+.5,low+1.6,5.2,4.6,GROUND,true)
  b.down,b.guard={dx,floor(low+.6)},{dx,floor(far+1.4)}
  local list=some({{rnd(12,17),-1},{rnd(46,51),-1},{rnd(12,18),1},{rnd(45,51),1}},rnd(3,4),rnd)
  local behind={}
  for _,q in ipairs(list) do
    local x,s=q[1],q[2]
    local edge=s<0 and line(x)-g-bank(x,3.5) or line(x)+g+bank(x,9.5)
    local rx,ry=4.4+rnd()*1.8,3.8+rnd()*1.6
    local y=edge+s*(ry+3+rnd()*2.5)
    b.room(x,y,rx,ry,'side')
    b.way({{x,y},{x+rnd(-2,2),(y+edge)/2},{x+rnd(-2,2),edge-s*2}},3)
    -- A tunnel joins two rooms on one bank behind the chamber of the stair.
    if behind[s] and rnd()<.75 then local p=behind[s] b.way({{p[1],p[2]},{(p[1]+x)/2+rnd(-2,2),(s<0 and min(p[2],y) or max(p[2],y))+s*3},{x,y}},2.8) end
    behind[s]={x,y}
  end
end
-- The stair stands on an island in a wide pit. The ring way around the pit leads to two bridges on the other sides.
function plans.isle(b)
  local rnd=b.rnd
  local cx,cy=32+rnd(-2,2),32+rnd(-2,2)
  b.area(cx,cy,14.4,14.4,GROUND)
  b.area(cx,cy,9,9,POOL)
  b.area(cx,cy,4.1,4.1,GROUND)
  -- The hero comes from the west, and the bridges lie in the north and in the south.
  b.bridge({{cx+.5,cy-10},{cx+.5,cy}},3) b.bridge({{cx+.5,cy},{cx+.5,cy+10}},3)
  b.area(cx-17.5,cy,4.4,4.2,GROUND,true)
  b.way({{cx-17.5,cy},{cx-12,cy}},4)
  b.up,b.look={cx-18,cy},{cx-10,cy-1}
  b.down,b.guard={cx+1,cy},{cx-3,cy+2}
  b.rooms[#b.rooms+1]={x=cx,y=cy-12,rx=3,ry=2,kind='camp'} b.rooms[#b.rooms+1]={x=cx,y=cy+12,rx=3,ry=2,kind='camp'}
  b.rooms[#b.rooms+1]={x=cx+12,y=cy,rx=2,ry=3,kind='camp'}
  -- The side rooms stand in the corners and in the east. A tunnel joins two of them behind the ring.
  local list=some({{-16,-18},{16,-18},{16,18},{-16,18},{22,0}},rnd(3,4),rnd)
  local last
  for _,q in ipairs(list) do
    local x,y=cx+q[1]+rnd(-1,1),cy+q[2]+rnd(-1,1)
    local l=sqrt(q[1]^2+q[2]^2)
    b.room(x,y,4.2+rnd()*1.4,4+rnd()*1.4,'side')
    b.way({{x,y},{cx+q[1]/l*12,cy+q[2]/l*12}},3)
    if last and (x-last[1])^2+(y-last[2])^2<1100 and (x==last[1] or abs(x-last[1])<8 or abs(y-last[2])<8) then b.way({{x,y},{last[1],last[2]}},2.8) end
    last={x,y}
  end
end
-- Chambers stand around a hall in the middle. The first and the last one lie beside each other, and a pool parts them.
function plans.warren(b)
  local rnd=b.rnd
  local list={}
  -- The first two rows are the entry and the exit. The other chambers go around the hall.
  for k,a in ipairs{-112,-68,-8,42,90,138,188} do
    local e=(a+(k>2 and rnd(-7,7) or 0))*pi/180
    local r=k<3 and 19.5 or 18+rnd()*3.4
    local s=k<3 and 4.6 or 3.7+rnd()*1.8
    list[k]={32+cos(e)*r,32+sin(e)*r,s,s*(.85+rnd()*.25)}
  end
  local x1,x2,y=list[1][1],list[2][1],list[1][2]
  b.area(32,33,6+rnd(),5.4+rnd(),GROUND)
  b.rooms[1]={x=32,y=33,rx=5,ry=5,kind='camp'}
  for k,q in ipairs(list) do b.room(q[1],q[2],q[3],q[4],k>2 and (k%2==1 and 'side' or 'camp') or 'way') end
  local order={1,7,6,5,4,3,2}
  for k=1,6 do
    local p,q=list[order[k]],list[order[k+1]]
    b.way({{p[1],p[2]},{(p[1]+q[1])/2+rnd(-2,2),(p[2]+q[2])/2+rnd(-2,2)},{q[1],q[2]}},3)
  end
  -- The middle hall is the short way. A third tunnel joins it to the far side.
  b.way({{x1,y},{x1-2,y+9},{29,31}},3.6) b.way({{x2,y},{x2+2,y+9},{35,31}},3.6)
  local q=list[rnd(4,6)] b.way({{32,33},{(32+q[1])/2+rnd(-2,2),(33+q[2])/2+rnd(-2,2)},{q[1],q[2]}},3)
  -- The pool lies between the entry and the exit.
  b.area((x1+x2)/2,y,3.1,3.6,POOL)
  b.up,b.down={floor(x1-1.5),floor(y)},{floor(x2+.5),floor(y)}
  b.look,b.guard={floor((x1+x2)/2-4),floor(y-1)},{floor((x1+x2)/2+3),floor(y+2)}
  b.gap={(x1+x2)/2,y}
end
-- Three terraces go down to a floor. The hero looks down on the floor from the rim and walks around to get there.
function plans.pit(b)
  local rnd=b.rnd
  local cx,cy=32+rnd(-2,2),32+rnd(-2,2)
  local r1,r2,r3=5,10,15.4          -- The edges of the floor, of the middle terrace and of the rim.
  local step=b.step or 9
  -- The hero comes from the west. The terraces are narrow there, so that the screen shows the floor from the rim.
  local function far(x,y,k) local p,q=x-cx,y-cy if p<0 then p=p*k end return b.natural and sqrt(p*p+q*q)+(b.noise(x*.22,y*.22)-.5)*.5 or max(abs(p),abs(q)) end
  -- The ramps of the upper terrace lie across from each other. The ramps to the floor lie on the far side.
  local ramps={{0,-1,r2,2},{0,1,r2,2},{1,.5,r1,1},{1,-.5,r1,1}}
  if rnd()<.5 then ramps[3],ramps[4]={.5,1,r1,1},{.5,-1,r1,1} end
  b.lift(function(x,y)
    local h=far(x,y,1.06)>r2 and 2 or far(x,y,.71)>r1 and 1 or 0
    for _,q in ipairs(ramps) do
      local l=sqrt(q[1]^2+q[2]^2)
      local along,side=((x-cx)*q[1]+(y-cy)*q[2])/l,abs((x-cx)*q[2]-(y-cy)*q[1])/l
      if side<=(b.natural and 2.9 or 2.6) and along>q[3]-3 and along<q[3]+2 then h=q[4]-1+max(0,min(1,(along-q[3]+2.4)/3.8)) end
    end
    return h*step
  end)
  b.area(cx,cy,r3,r3,GROUND)
  b.area(cx-r3-2,cy,4.6,4.4,GROUND,true) b.way({{cx-r3-2,cy},{cx-r3+2,cy}},4)
  b.up,b.look={floor(cx-r3-2.6),cy},{cx-11,cy-1}
  b.down,b.guard={cx-2,cy},{cx-6,cy+1}
  b.rooms[#b.rooms+1]={x=cx+12,y=cy,rx=2,ry=3,kind='camp'}
  b.rooms[#b.rooms+1]={x=cx,y=cy-8,rx=2,ry=1,kind='camp'} b.rooms[#b.rooms+1]={x=cx,y=cy+8,rx=2,ry=1,kind='camp'}
  local list=some({{-16,-18.5},{16,-18.5},{16,18.5},{-16,18.5},{22.5,0}},rnd(3,4),rnd)
  for _,q in ipairs(list) do
    local x,y=cx+q[1]+rnd(-1,1),cy+q[2]+rnd(-1,1)
    local l=sqrt(q[1]^2+q[2]^2)
    b.room(x,y,4+rnd()*1.4,3.8+rnd()*1.4,'side')
    b.way({{x,y},{cx+q[1]/l*13,cy+q[2]/l*13}},3)
  end
end
-- Nine rooms in rows. A moat parts the middle hall, and the stair stands behind it. The ways through the north hall and
-- through the south hall lead around. The three rooms in the east are not on the way.
function plans.halls(b)
  local rnd=b.rnd
  local col,row={11.5,32,52.5},{12,32,52}
  local size={}
  for j=1,3 do size[j]={} for i=1,3 do size[j][i]={5.5+rnd(0,2)*.5,5+rnd(0,2)*.5} end end
  for j=1,3 do for i=1,3 do
    local s=size[j][i]
    if i==2 and j==2 then b.area(32,32,8,5.5) else b.room(col[i],row[j],s[1],s[2],(i==2 or i==3 and j==2) and 'camp' or 'way') end
  end end
  -- The hero enters in the west room, crosses the doorway and stands at the moat.
  b.way({{col[1],row[2]+.5},{25,row[2]+.5}},3)
  for _,j in ipairs{1,3} do
    b.way({{col[1]+.5,row[2]},{col[1]+.5,row[j]},{col[2],row[j]+.5}},3)
    b.way({{36.5,row[j]},{36.5,row[2]}},3)
    b.way({{col[2],row[j]+.5},{col[3]+.5,row[j]}},3)
    if j==1 or rnd()<.5 then b.way({{col[3]+.5,row[j]},{col[3]+.5,row[2]}},3) end
  end
  if rnd()<.6 then b.way({{col[3],row[2]+.5},{39,row[2]+.5}},3) end
  b.area(31,32,2.5,5.5,POOL)
  b.up,b.look={floor(col[1]+1),32},{27,31}
  b.down,b.guard={37,32},{34,34}
  -- Two to four small vaults open from the outer rooms.
  for k,q in ipairs(some({{21.5,20.5,21.5,12.5},{43.5,20.5,43.5,12.5},{21.5,43.5,21.5,51.5},{43.5,43.5,43.5,51.5}},rnd(2,4),rnd)) do
    b.room(q[1],q[2],3,3,'side')
    b.way({{q[1],q[2]},{q[3],q[4]}},2)
  end
  -- Pillars stand in two rows in the north hall and in the south hall.
  for _,j in ipairs{1,3} do for x=28,36,4 do for _,s in ipairs{-2.5,2.5} do b.cover[#b.cover+1]={x,floor(row[j]+s)} end end end
  b.far=60
end
-- The last level: a hall behind a moat. The hero sees the lord from the first room, and two ways lead around to the hall.
function plans.arena(b)
  local rnd=b.rnd
  local rx,ry=11+rnd()*2,10+rnd()*1.4
  local cx,cy=36,32
  local west=cx-rx
  b.area(cx,cy,rx+5,ry+3.4,POOL)
  b.area(cx,cy,rx,ry,GROUND)
  -- The moat is open only in the west. Rock closes it on the other sides.
  for y=0,N-1 do for x=0,N-1 do if b.get(x,y)==POOL and (x>west+4 or abs(y-cy)>7) then b.c[y*N+x]=ROCK end end end
  local fx=west-5
  b.area(fx-4.6,cy,5.4,5.6,GROUND,true)
  b.area(west-2.4,cy,2.8,5.6,POOL,true)
  b.up,b.look={floor(fx-6),cy},{floor(west-5.4),cy-1}
  b.boss,b.guard={floor(west+2),cy+2},{floor(west+2),cy+2}
  b.hall={floor(cx+1),cy,ry}
  -- Two ways around the moat. Each one passes a room. Two tiles of rock part them from the hall.
  for _,s in ipairs{-1,1} do
    local x,y=cx-3+rnd(-2,2),cy+s*(ry+9)
    b.room(x,y,5+rnd()*1.5,4,'camp')
    b.way({{fx-4,cy+s*2},{fx-5,cy+s*(ry+3.6)},{fx+5,cy+s*(ry+7)},{x,y}},3.6)
    b.way({{x,y},{cx+4,cy+s*(ry+4)},{cx+4,cy+s*(ry-3)}},3.6)
    local u,v=cx+15+rnd(-1,1),cy+s*(ry+8)
    b.room(u,v,4.2,4,'side')
    b.way({{x,y},{u,v}},3)
  end
  -- The treasure lies behind the hall.
  b.area(cx+rx+8,cy,4.6,4.8,GROUND,true)
  b.way({{cx+rx-2,cy},{cx+rx+8,cy}},3)
  b.vault={floor(cx+rx+8),cy}
  for k=0,5 do local a=k*pi/3+pi/6 b.cover[#b.cover+1]={floor(cx+1+cos(a)*(rx-3.4)),floor(cy+sin(a)*(ry-3.2))} end
  b.far=55
end

-- Checks ---------------------------------------------------------------------------
local queue=ffi.new('int32_t[?]',N*N)
-- Count the steps from x,y to each cell that ok allows. A cell without a way has -1.
local function flood(x,y,ok,out)
  out=out or ffi.new('int16_t[?]',N*N)
  ffi.fill(out,N*N*2,255)
  if not ok(x,y) then return out end
  local a,n=0,1
  queue[0]=y*N+x out[y*N+x]=0
  while a<n do
    local i=queue[a] a=a+1
    local u,v=i%N,floor(i/N)
    for _,s in ipairs(sides) do
      local p,q=u+s[1],v+s[2]
      if p>=0 and q>=0 and p<N and q<N and out[q*N+p]<0 and ok(p,q) then out[q*N+p]=out[i]+1 queue[n]=q*N+p n=n+1 end
    end
  end
  return out,n
end
M.flood=flood
-- Return the cells of a shortest way from the start of a flood to x,y.
local function back(d,x,y)
  local list={{x,y}}
  while d[y*N+x]>0 do
    for _,s in ipairs(sides) do
      local p,q=x+s[1],y+s[2]
      if p>=0 and q>=0 and p<N and q<N and d[q*N+p]==d[y*N+x]-1 then x,y=p,q break end
    end
    list[#list+1]={x,y}
  end
  return list
end
-- Walk like a large creature on the hunt, and return the cells of its way. It looks at a window of 23 tiles and goes to the place there with
-- the fewest steps of a small body. After each step it looks again. So a gap for small bodies can stop it, although a longer way is open.
-- s has the steps of a small body to the goal, and wide(x,y) is true where a body of three tiles can stand. most limits the steps.
local open,from,line=ffi.new('uint8_t[?]',N*N),ffi.new('int16_t[?]',N*N),ffi.new('int16_t[?]',N*N)
local eight=ffi.new('int[16]',{1,0,-1,0,0,1,0,-1,1,1,-1,1,1,-1,-1,-1})
local function hunt(s,wide,x,y,most)
  for v=0,N-1 do for u=0,N-1 do open[v*N+u]=u>1 and v>1 and u<N-2 and v<N-2 and wide(u,v) and 1 or 0 end end
  local way={}
  for _=1,most do
    local here=y*N+x
    way[#way+1]={x,y}
    if s[here]>=0 and s[here]<=5 then return way end
    ffi.fill(from,N*N*2,255)
    from[here],line[0]=here,here
    local a,b,goal,best=0,1,here,s[here]<0 and 1e9 or s[here]
    while a<b do
      local i=line[a] a=a+1
      local u,v=i%N,floor(i/N)
      if s[i]>=0 and s[i]<best then best,goal=s[i],i end
      if abs(u-x)<23 and abs(v-y)<23 then for k=0,14,2 do
        local p,q=u+eight[k],v+eight[k+1]
        local j=q*N+p
        if open[j]==1 and from[j]<0 and (k<8 or open[v*N+p]==1 and open[q*N+u]==1) then from[j],line[b]=i,j b=b+1 end
      end end
    end
    if goal==here then return end
    while from[goal]~=here do goal=from[goal] end
    x,y=goal%N,floor(goal/N)
  end
end
M.hunt=hunt
-- Return true when nothing but open cells and pools lies on the line between two cells.
local function clear(b,p,q)
  local dx,dy=q[1]-p[1],q[2]-p[2]
  local n=math.ceil(sqrt(dx*dx+dy*dy)*3)
  for k=0,n do if b.get(floor(p[1]+.5+dx*k/n),floor(p[2]+.5+dy*k/n))==ROCK then return false end end
  return true
end
-- Return true when the screen of 320 by 240 pixels shows a figure on the cell q while the hero stands on the cell p.
-- The portrait covers the upper left corner, the small map the upper right one, and the slots the lower right one.
-- rise is the height of q above p in pixels.
local function shows(p,q,rise)
  local dx,dy=q[1]-p[1],q[2]-p[2]
  local x,y=160+(dx-dy)*16,135+(dx+dy)*8-(rise or 0)
  return x>=32 and x<=288 and y>=46 and y<=232 and not (x>236 and y<104 or x>226 and y>200) and not (x<120 and y<78)
end
local function rise(b) return (b.top(b.guard[1],b.guard[2])-b.top(b.look[1],b.look[2]))*2 end
M.shows=shows
-- Return nil for a good level, or the reason why it is not good.
function M.check(b)
  local free=b.free
  local goal=b.down or b.boss
  if not (b.up and goal and b.guard and b.look) then return 'a point is absent' end
  local function round(p,r) for y=p[2]-r,p[2]+r do for x=p[1]-r,p[1]+r do if not free(x,y) then return false end end end return true end
  if not round(b.up,1) or not round(goal,1) then return 'a stair has no room' end
  local d=flood(b.up[1],b.up[2],free)
  local function at(f,p) return f[p[2]*N+p[1]] end
  if at(d,goal)<0 then return 'no way to the end' end
  if at(d,goal)<30 then return 'the way is short' end
  if at(d,b.guard)<0 or at(d,b.look)<0 then return 'the guard or the view has no way' end
  if (b.guard[1]-goal[1])^2+(b.guard[2]-goal[2])^2>30 then return 'the guard is far from the stair' end
  -- The view.
  if not shows(b.look,b.guard,rise(b)) or not clear(b,b.look,b.guard) then return 'no view of the guard' end
  if at(d,b.look)>16 and not b.passage then return 'the view is far from the way' end
  local s=flood(b.look[1],b.look[2],free)
  local steps=at(s,b.guard)
  if steps<(b.far or 20) then return 'the guard is too near' end
  -- A body of three tiles passes to the end.
  local function wide(x,y) return free(x,y) and round({x,y},1) end
  local w=flood(b.up[1],b.up[2],wide)
  if at(w,goal)<0 then return 'the way is narrow' end
  -- It also walks from the guard to the view, and its way is not much longer than the way of a small body.
  local function room(p)
    local best,u,v=1e9
    for y=p[2]-3,p[2]+3 do for x=p[1]-3,p[1]+3 do
      local l=(x-p[1])^2+(y-p[2])^2
      if l<best and wide(x,y) then best,u,v=l,x,y end
    end end
    return u and {u,v}
  end
  local q=room(b.guard)
  local way1=q and hunt(s,wide,q[1],q[2],floor(steps*1.3+8))
  if not way1 then return 'a large guard has no good way' end
  -- Close 7 tiles around each place of the shortest way in turn. A second way must stay.
  local way=back(d,goal[1],goal[2])
  local n=#way
  for k=10,n-9,2 do
    local x,y=way[k][1],way[k][2]
    local f=flood(b.up[1],b.up[2],function(p,q) return free(p,q) and (p-x)^2+(q-y)^2>9 end)
    if at(f,goal)<0 then return 'only one way' end
  end
  local side=0
  for _,r in ipairs(b.rooms) do
    if d[r.y*N+r.x]<0 then return 'a room has no way' end
    if r.kind=='side' then side=side+1 end
  end
  if side<2 then return 'side rooms are absent' end
  if b.hall then
    local x,y=b.hall[1],b.hall[2]
    for q=-6,6 do for p=-6,6 do if p*p+q*q<=36 and not free(x+p,y+q) then return 'the hall is small' end end end
  end
  -- The main way of the level, the way of a large guard and the steps from the first stair.
  b.way0,b.way1,b.d=back(w,goal[1],goal[2]),way1,d
end

-- Turn the level by a random mirror, so that two levels with one plan differ. The hero must see the guard after it.
-- The best view has the guard above the hero: then the rock on the far side of a gorge shows. A guard on lower ground stands
-- best below the hero, because then the rock below the feet of the hero shows. Texts cover the lower left corner.
local function turn(b)
  local rnd=b.rnd
  local fx,fy,swap
  local function cell(x,y) if fx then x=N-1-x end if fy then y=N-1-y end if swap then x,y=y,x end return x,y end
  local function mirror(v) fx,fy,swap=v%2==1,floor(v/2)%2==1,v>3 end
  local top,best=-1,0
  for v=0,7 do
    mirror(v)
    local s=rnd()*2
    if b.look and b.guard then
      local p,q={cell(b.look[1],b.look[2])},{cell(b.guard[1],b.guard[2])}
      local up,right=p[1]+p[2]-q[1]-q[2],q[1]-q[2]-p[1]+p[2]
      if shows(p,q,rise(b)) then s=s+4 end
      if rise(b)<-16 then up=-up end
      if up>0 then s=s+.5 elseif right<0 then s=s-1 end
    end
    if s>top then top,best=s,v end
  end
  mirror(best)
  local c,h,wet=ffi.new('uint8_t[?]',N*N),ffi.new('float[?]',(N+1)*(N+1)),ffi.new('uint8_t[?]',(N+1)*(N+1))
  for y=0,N-1 do for x=0,N-1 do local u,v=cell(x,y) c[v*N+u]=b.c[y*N+x] end end
  for y=0,N do for x=0,N do
    local u,v=fx and N-x or x,fy and N-y or y
    if swap then u,v=v,u end
    h[v*(N+1)+u],wet[v*(N+1)+u]=b.h[y*(N+1)+x],b.wet[y*(N+1)+x]
  end end
  b.c,b.h,b.wet=c,h,wet
  for _,k in ipairs{'up','down','boss','guard','look','hall','vault'} do local p=b[k] if p then p[1],p[2]=cell(p[1],p[2]) end end
  for _,r in ipairs(b.rooms) do r.x,r.y=cell(r.x,r.y) if swap then r.rx,r.ry=r.ry,r.rx end end
  for _,p in ipairs(b.cover) do p[1],p[2]=cell(p[1],p[2]) end
  for _,p in ipairs(b.own) do p[1],p[2]=cell(p[1],p[2]) end
end
-- Smooth the rock. Single blocks in a room look like crates, and a notch of one tile looks like an error.
local function smooth(b)
  local function sum(x,y) local rock,pool=0,0 for _,s in ipairs(sides) do local v=b.get(x+s[1],y+s[2]) if v==ROCK then rock=rock+1 elseif v==POOL then pool=pool+1 end end return rock,pool end
  if b.natural then for _=1,3 do for y=2,61 do for x=2,61 do
    local v=b.get(x,y)
    local rock,pool=sum(x,y)
    if v==ROCK and rock<=1 then b.set(x,y,pool>=2 and POOL or GROUND) elseif v==GROUND and rock>=3 then b.set(x,y,ROCK) end
  end end end end
  -- A small group of rock goes. A large one stays as a pillar.
  local seen=ffi.new('uint8_t[?]',N*N)
  for y=2,61 do for x=2,61 do if b.get(x,y)==ROCK and seen[y*N+x]==0 then
    local list,k,pools={{x,y}},1,0
    seen[y*N+x]=1
    while list[k] do
      local q=list[k] k=k+1
      for _,s in ipairs(sides) do
        local u,v=q[1]+s[1],q[2]+s[2]
        if u>=0 and v>=0 and u<N and v<N then
          if b.get(u,v)==ROCK then if seen[v*N+u]==0 then seen[v*N+u]=1 list[#list+1]={u,v} end elseif b.get(u,v)==POOL then pools=pools+1 end
        end
      end
    end
    if #list<(b.natural and 9 or 3) then for _,q in ipairs(list) do b.set(q[1],q[2],pools>#list and POOL or GROUND) end end
  end end end
end
-- Close ground without a way.
local function fill(b)
  local d=flood(b.up[1],b.up[2],b.free)
  for i=0,N*N-1 do if b.c[i]==GROUND and d[i]<0 and b.free(i%N,floor(i/N)) then b.c[i]=ROCK end end
end
-- Close pools that no ground touches, and ground without a way. A lone patch of ground in a pool sinks.
local function clean(b)
  local d=flood(b.up[1],b.up[2],b.free)
  for _=1,3 do for y=2,61 do for x=2,61 do if b.get(x,y)==GROUND and d[y*N+x]<0 and b.free(x,y) then
    for _,s in ipairs(sides) do if b.get(x+s[1],y+s[2])==POOL then b.set(x,y,POOL) break end end
  end end end end
  local near=flood(b.up[1],b.up[2],function(x,y) return b.get(x,y)~=ROCK end)
  for i=0,N*N-1 do if near[i]<0 then b.c[i]=ROCK end end
  fill(b)
end
-- The map holds its ground at the corners of the tiles. So the edge of a pool on the map differs from the cells of a plan. Find the
-- wet corners, and then make the cells equal to the tiles that the map closes. The checks below are then true on the map.
-- A gorge is deep at a corner between four pool cells, and one deep corner closes a tile. Water, mire and lava wet each corner of
-- a pool, also at a wall, and three wet corners close a tile. A pool that is a floor has no wet corner.
local function border(b,edge)
  local wet=ffi.new('uint8_t[?]',(N+1)*(N+1))
  b.wet=wet
  if not edge then return end
  for y=1,N-1 do for x=1,N-1 do
    local n=0
    for q=y-1,y do for p=x-1,x do if b.get(p,q)==POOL then n=n+1 end end end
    if n==4 or edge=='water' and n>0 then wet[y*(N+1)+x]=1 end
  end end
  for y=2,61 do for x=2,61 do
    local v,i=b.get(x,y),y*(N+1)+x
    if v==POOL or v==GROUND then b.set(x,y,wet[i]+wet[i+1]+wet[i+N+1]+wet[i+N+2]>=(edge=='water' and 3 or 1) and POOL or GROUND) end
  end end
end
-- Uneven rock or water can reach a point of the plan. Move the point to the closest cell with room, at most 2 tiles away.
local function nudge(b)
  local function near(p,r)
    local best,bx,by=1e9
    for y=p[2]-2,p[2]+2 do for x=p[1]-2,p[1]+2 do
      local d,ok=(x-p[1])^2+(y-p[2])^2,true
      if d<best then
        for v=y-r,y+r do for u=x-r,x+r do if not b.free(u,v) then ok=false end end end
        if ok then best,bx,by=d,x,y end
      end
    end end
    if bx then p[1],p[2]=bx,by end
  end
  for _,name in ipairs{'up','down','boss'} do if b[name] then near(b[name],1) end end
  -- The boss is its own guard, so the view shows the place where it stands.
  if b.boss then b.guard={b.boss[1],b.boss[2]} end
  for _,name in ipairs{'look','guard'} do if b[name] then near(b[name],0) end end
end

-- Things -----------------------------------------------------------------------------
-- Place the chests, the lamps, the rope and the decor. Nothing solid stands on the main way or on the way of a large guard, and
-- nothing solid cuts a way.
local ring={{-1,-1},{0,-1},{1,-1},{1,0},{1,1},{0,1},{-1,1},{-1,0}}
local rim={}
for k=-2,1 do rim[k+3],rim[k+7],rim[k+11],rim[k+15]={k,-2},{2,k},{-k,2},{-2,-k} end
local function furnish(b,o)
  local rnd=b.rnd
  local free=b.free
  local taken={}             -- 1 keeps a cell open, and 2 is a cell with a solid thing.
  b.props={}
  local function open(x,y) return free(x,y) and taken[y*N+x]~=2 end
  local function keep(p,r) for y=p[2]-r,p[2]+r do for x=p[1]-r,p[1]+r do if not taken[y*N+x] then taken[y*N+x]=1 end end end end
  for _,w in ipairs{b.way0,b.way1} do for _,q in ipairs(w) do keep(q,1) end end
  -- The hero arrives beside a stair, on the side of the viewer.
  keep(b.up,2) keep(b.down or b.boss,2) keep(b.look,1) keep(b.guard,1)
  -- The hero and the guard see each other. No solid thing stands between them or covers the picture of the guard.
  local p,q=b.look,b.guard
  for k=1,19 do keep({floor(p[1]+.5+(q[1]-p[1])*k/20),floor(p[2]+.5+(q[2]-p[2])*k/20)},1) end
  for k=1,3 do keep({q[1]+k,q[2]+k},0) keep({q[1]+k,q[2]+k-1},0) keep({q[1]+k-1,q[2]+k},0) end
  -- A body of three tiles can stand on a wide cell.
  local function wide(x,y) for k=1,8 do if not open(x+ring[k][1],y+ring[k][2]) then return false end end return open(x,y) end
  local function joined(list,ok,x,y)
    local m=#list
    local n,last=0,ok(x+list[m][1],y+list[m][2])
    for k=1,m do local v=ok(x+list[k][1],y+list[k][2]) if v and not last then n=n+1 end last=v end
    return n<=1
  end
  -- A solid thing may fill a cell when the open cells around it stay joined, and the wide cells too. So a large creature
  -- never meets a lamp or a rock in the middle of its way.
  local function fits(x,y)
    if taken[y*N+x] or not free(x,y) or b.get(x,y)==BRIDGE then return false end
    return joined(ring,open,x,y) and joined(rim,wide,x,y)
  end
  local function wall(x,y) local n=0 for _,s in ipairs(sides) do if b.get(x+s[1],y+s[2])==ROCK then n=n+1 end end return n end
  local function shore(x,y) for _,s in ipairs(ring) do if b.get(x+s[1],y+s[2])==POOL then return true end end end
  local function put(x,y,name,solid)
    b.props[#b.props+1]={x,y,name}
    taken[y*N+x]=solid and 2 or 1
    -- The cells beside a thing with a use stay free. No plant stands beside a rope or a shaft, so that the button names the climb.
    if name=='chest' or name=='rope' or name=='shaft' then for _,s in ipairs(name=='chest' and sides or ring) do local i=(y+s[2])*N+x+s[1] if not taken[i] then taken[i]=1 end end end
    return {x,y}
  end
  -- Return the best cell around p. score returns a number or nil.
  local function best(p,r,score)
    local top,bx,by=-1e9
    for y=p[2]-r,p[2]+r do for x=p[1]-r,p[1]+r do
      if fits(x,y) then local s=score(x,y) if s and s+rnd()*.01>top then top,bx,by=s,x,y end end
    end end
    if bx then return bx,by end
  end
  local solid=o.solid or function() return true end
  -- A chest stands at the back wall of each side room.
  b.chests={}
  for _,r in ipairs(b.rooms) do if r.kind=='side' then
    local x,y=best({r.x,r.y},floor(max(r.rx,r.ry))+1,function(x,y) if wall(x,y)>0 and b.d[y*N+x]>0 then return b.d[y*N+x]+wall(x,y)*1.5 end end)
    if x then b.chests[#b.chests+1]=put(x,y,'chest',true) r.chest={x,y} end
  end end
  if b.vault then
    for k=1,2 do
      local x,y=best(b.vault,6,function(x,y) if wall(x,y)>0 and b.d[y*N+x]>0 then return b.d[y*N+x] end end)
      if x then b.chests[#b.chests+1]=put(x,y,'chest',true) b.chests[#b.chests].rich=true end
    end
  end
  -- The rope hangs near the end of the level, beside a wall when there is one.
  if o.rope then
    local p=b.vault or b.down
    local x,y
    for _,r in ipairs{5,7,10} do
      if not x then x,y=best(p,r,function(x,y) local d=sqrt((x-p[1])^2+(y-p[2])^2) if d>2.8 and open(x+1,y+1) and b.d[y*N+x]>0 then return min(1,wall(x,y))*3-abs(d-4) end end) end
    end
    if x then b.rope=put(x,y,'rope',false) end
  end
  -- A free place for the upper end of a rope from below, near the first stair.
  if o.shaft then
    b.shafts={}
    for _=1,o.shaft do
      local x,y=best(b.up,8,function(x,y) local d=sqrt((x-b.up[1])^2+(y-b.up[2])^2) if d>2.8 and open(x+1,y+1) and open(x,y+1) and open(x+1,y) then return -abs(d-4)+wall(x,y)*.4 end end)
      if x then b.shafts[#b.shafts+1]=put(x,y,'shaft',true) end
    end
  end
  for _,p in ipairs(b.cover) do if o.cover and fits(p[1],p[2]) and (not b.boss or (p[1]-b.boss[1])^2+(p[2]-b.boss[2])^2>9) then put(p[1],p[2],o.cover,true) end end
  for _,p in ipairs(b.own) do local x,y,name=p[1],p[2],p[3] if solid(name) and fits(x,y) or not solid(name) and free(x,y) and not taken[y*N+x] then put(x,y,name,solid(name)) end end
  -- Lamps stand at the guard, beside both stairs and along the way.
  if o.lamp then
    local function lamp(p,r,lo) local x,y=best(p,r,function(x,y) local d=sqrt((x-p[1])^2+(y-p[2])^2) if d>=lo then return -d+wall(x,y)*.7 end end) if x then put(x,y,type(o.lamp)=='table' and o.lamp[rnd(#o.lamp)] or o.lamp,true) end end
    if b.boss then lamp(b.boss,7,3) lamp(b.boss,7,3) else lamp(b.guard,3,1.4) lamp(b.down,5,1.5) end
    lamp(b.up,5,2)
    local w=b.way0
    for k=12,#w-10,o.lampStep or 15 do lamp(w[k],5,1) end
    for _,r in ipairs(b.rooms) do if r.kind~='way' and rnd()<.6 then lamp({r.x,r.y},floor(max(r.rx,r.ry))+1,2) end end
  end
  -- Clusters: things such as webs or roots grow in patches at the walls.
  for _,f in ipairs(o.features or {}) do
    local name=type(f)=='table' and f[1] or f
    local many=type(f)=='table' and f.n or 9
    for _=1,many do
      local x,y
      for _=1,60 do local p,q=rnd(3,60),rnd(3,60) if b.d[q*N+p]>5 and wall(p,q)>0 then x,y=p,q break end end
      if x then for _=1,f.size or 9 do
        local p,q=x+rnd(-3,3),y+rnd(-3,3)
        local near=wall(p,q)>0 or type(f)=='table' and f.open
        if free(p,q) and not taken[q*N+p] and near and b.get(p,q)==GROUND and (not solid(name) or fits(p,q)) then put(p,q,name,solid(name)) end
      end end
    end
  end
  -- Decor. Solid things stand at the walls or beside a pool. Low things lie on the ground.
  if o.decor and #o.decor>0 then
    local cells={}
    for y=2,61 do for x=2,61 do if b.d[y*N+x]>4 and b.get(x,y)==GROUND then cells[#cells+1]={x,y} end end end
    for _=1,floor(#cells/(o.rare or 15)) do
      local q=cells[rnd(#cells)]
      local x,y=q[1],q[2]
      local name=o.decor[rnd(#o.decor)]
      if not taken[y*N+x] and (solid(name) and fits(x,y) and (wall(x,y)>0 or shore(x,y) or rnd()<.25) or not solid(name)) then put(x,y,name,solid(name)) end
    end
  end
end

-- Make a level. o has these fields:
--   plan      gorge isle warren pit halls arena, or a function that draws on the canvas
--   rnd       math.random or a function like it
--   natural   true for a cave and false for a building
--   rope      true hangs a rope near the end
--   shaft     the number of upper rope ends near the start
--   lamp cover decor features   the names of things
--   solid     a function that returns true for a solid thing
--   bridges   the width of the bridges, 3 or more. wide makes a wider gorge. step is the height of a terrace, from 9 to 16.
--   edge      gorge or water when natural ground forms the edge of a pool. Without it a pool is a floor with straight sides.
function M.make(o)
  local why={}
  for try=1,o.tries or 80 do
    local b=canvas(o.rnd,o.natural)
    b.bridges,b.wide,b.step=o.bridges,o.wide,o.step
    local plan=type(o.plan)=='function' and o.plan or assert(plans[o.plan],'No plan '..tostring(o.plan))
    plan(b)
    smooth(b)
    clean(b)
    border(b,o.edge)
    nudge(b)
    fill(b)                  -- The edge of a pool can cut off a corner of a room.
    if b.turn then turn(b) end
    local bad=M.check(b)
    if not bad then
      furnish(b,o)
      if o.rope and not b.rope then bad='no place for the rope' elseif o.shaft and #b.shafts<o.shaft then bad='no place for a shaft'
      else
        local side,with=0,0
        for _,r in ipairs(b.rooms) do if r.kind=='side' then side=side+1 if r.chest then with=with+1 end end end
        if with<2 then bad='chests are absent' end
      end
    end
    if not bad then b.tries=try return b end
    why[bad]=(why[bad] or 0)+1
  end
  local s={} for k,n in pairs(why) do s[#s+1]=k..' ('..n..')' end table.sort(s)
  error('No good level with the plan '..tostring(o.plan)..': '..table.concat(s,', '))
end
return M
