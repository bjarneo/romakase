-- The levels of The Sunken Court and of the shepherd's cave. Each function is a plan for levels.lua, so the rules test can draw them too.
-- The maze has 12 by 12 cells. A cell is a hall of 3 by 3 tiles, and 2 tiles of wall part two cells.
-- The hall of the minotaur takes 3 by 3 cells in the middle. The first room lies west of it, behind a gorge, so the hero sees him at once.
local M={}
local ROCK,GROUND,POOL=0,1,2
local CELLS,STEP,FIRST=12,5,3
M.CELLS=CELLS
-- The centre of a cell in tiles.
function M.at(i) return FIRST+1+i*STEP end
local ways={{1,0},{-1,0},{0,1},{0,-1}}
M.hall={34,34,7}                      -- The centre of the hall, and half of its size.
M.start={x0=13,y0=28,x1=21,y1=40}     -- The first room. The minotaur never comes in here.

function M.maze(b)
  local rnd=b.rnd
  local at=M.at
  -- What a cell is: 1 the hall, 2 the first room, 3 the gorge, 4 and more a chamber of its own.
  local kind={}
  local function set(i,j,v) kind[j*CELLS+i]=v end
  local function get(i,j) if i<0 or j<0 or i>=CELLS or j>=CELLS then return -1 end return kind[j*CELLS+i] or 0 end
  for j=5,7 do for i=5,7 do set(i,j,1) end set(4,j,3) set(2,j,2) set(3,j,2) end
  -- The chambers. The first four stand in the corners and hold a chest. The others have a pillar.
  local rooms={{0,0,'side'},{10,0,'side'},{0,10,'side'},{10,10,'side'},{5+rnd(0,1),1,'camp'},{5+rnd(0,1),9,'camp'},{9,5+rnd(0,1),'camp'}}
  for k,q in ipairs(rooms) do for j=0,1 do for i=0,1 do set(q[1]+i,q[2]+j,3+k) end end end
  -- Each cell gets a way. The halls like to run straight, so that a charge has room.
  local seen,stack,open={},{},{}
  local function join(a,b) open[a]=open[a] or {} open[b]=open[b] or {} open[a][b],open[b][a]=true,true end
  local function id(i,j) return j*CELLS+i end
  local function visit(i,j)
    local v=get(i,j)
    seen[id(i,j)]=true
    stack[#stack+1]={i,j}
    -- A chamber counts as one cell.
    if v>3 then for y=0,CELLS-1 do for x=0,CELLS-1 do if get(x,y)==v and not seen[id(x,y)] then seen[id(x,y)]=true stack[#stack+1]={x,y} end end end end
  end
  visit(8,2+rnd(0,1))
  while #stack>0 do
    local c=stack[#stack]
    local list={}
    for _,s in ipairs(ways) do
      local x,y=c[1]+s[1],c[2]+s[2]
      local v=get(x,y)
      if (v==0 or v>3) and not seen[id(x,y)] then
        local n=c[3] and c[3]==s and 4 or 1
        for _=1,n do list[#list+1]=s end
      end
    end
    if #list==0 then table.remove(stack)
    else
      local s=list[rnd(#list)]
      local x,y=c[1]+s[1],c[2]+s[2]
      join(id(c[1],c[2]),id(x,y)) visit(x,y)
      stack[#stack][3]=s
    end
  end
  -- A dead end opens into the next hall in most cases, so the maze has loops and the hero can run around a corner.
  for j=0,CELLS-1 do for i=0,CELLS-1 do if get(i,j)==0 then
    local n=0 for _ in pairs(open[id(i,j)] or {}) do n=n+1 end
    if n==1 and rnd()<.85 then
      local list={}
      for _,s in ipairs(ways) do local x,y=i+s[1],j+s[2] local v=get(x,y) if (v==0 or v>3) and not open[id(i,j)][id(x,y)] then list[#list+1]={x,y} end end
      if #list>0 then local q=list[rnd(#list)] join(id(i,j),id(q[1],q[2])) end
    end
  end end end
  -- The first room opens to the west, to the north and to the south. The hall opens to the north, to the east and to the south.
  local function gate(i,j,x,y) join(id(i,j),id(x,y)) end
  gate(2,5,2,4) gate(2,7,2,8) gate(6,5,6,4) gate(6,7,6,8) gate(7,6,8,6)
  if rnd()<.5 then gate(2,6,1,6) end
  -- Dig.
  local function dig(x0,y0,x1,y1,v) for y=y0,y1 do for x=x0,x1 do b.set(x,y,v or GROUND) end end end
  for j=0,CELLS-1 do for i=0,CELLS-1 do local v=get(i,j) if v==0 then dig(at(i)-1,at(j)-1,at(i)+1,at(j)+1) end end end
  for a,l in pairs(open) do for c in pairs(l) do if a<c then
    local i,j,x,y=a%CELLS,math.floor(a/CELLS),c%CELLS,math.floor(c/CELLS)
    dig(math.min(at(i),at(x))-1,math.min(at(j),at(y))-1,math.max(at(i),at(x))+1,math.max(at(j),at(y))+1)
  end end end
  for k,q in ipairs(rooms) do
    local x,y=at(q[1])-1,at(q[2])-1
    dig(x,y,x+7,y+7)
    b.rooms[#b.rooms+1]={x=x+4,y=y+4,rx=4,ry=4,kind=q[3]}
    if q[3]=='camp' then b.cover[#b.cover+1]={x+3,y+3} end
  end
  local h,s=M.hall,M.start
  dig(h[1]-h[3],h[2]-h[3],h[1]+h[3],h[2]+h[3])
  dig(s.x0,s.y0,s.x1,s.y1)
  dig(s.x1+1,s.y0,h[1]-h[3]-1,s.y1,POOL)
  for _,d in ipairs{{-4,-4},{4,-4},{-4,4},{4,4}} do b.cover[#b.cover+1]={h[1]+d[1],h[2]+d[2]} end
  b.up,b.look={15,34},{21,34}
  b.boss,b.guard={29,34},{29,34}
  b.hall={h[1],h[2],h[3]}
  b.far,b.turn=60,false
end

-- One large cave. A pool parts the door from the fire of the shepherd, and the pens of the sheep lie at the back.
function M.cave(b)
  local rnd=b.rnd
  b.area(39,32,14,11.5)
  b.area(13,32,6.5,6,GROUND,true)
  for y=30,34 do for x=14,29 do b.set(x,y,GROUND) end end
  for y=28,36 do for x=21,24 do b.set(x,y,POOL) end end
  b.way({{13,30},{17,23},{25,21},{32,25}},4.6) b.way({{13,34},{17,41},{25,43},{32,39}},4.6)
  b.room(49,17,5,4.4,'side') b.way({{47,20},{44,25}},4)
  b.room(50,47,5,4.4,'side') b.way({{48,44},{44,39}},4)
  b.room(30,13,4.6,4,'camp') b.way({{30,15},{33,24}},4)
  b.room(30,51,4.6,4,'camp') b.way({{30,49},{33,40}},4)
  b.up,b.look={11,32},{19,32}
  b.boss,b.guard={26,32},{26,32}
  b.hall={40,32,8}
  b.far,b.turn=10,false
end
return M
