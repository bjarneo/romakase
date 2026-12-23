-- Compare the Thornkeep map with an older version, tile by tile at the same coordinates.
-- The comparison fails for a changed tile outside the places in places.late, because an old save can hold a house or a hero there.
-- A place with homes=true is open for houses, so it may change only in the version that adds it.
-- Run from the repository root: luajit scripts/compare-thornkeep-world.lua OLD_DIR [NEW_DIR]
-- A folder is games/thornkeep of a version, or the root of a copy of the repository. To get version 0.6.0 into a folder, run:
--   mkdir /tmp/old && git archive v0.6.0 games/thornkeep | tar x -C /tmp/old
local ffi=require 'ffi'
local floor=math.floor

local function exists(path) local f=io.open(path) if f then f:close() return true end end
-- Read one version with its own modules. The tables of the two versions stay apart.
local function read(dir)
  dir=dir:gsub('/+$','')
  if not exists(dir..'/defs.lua') then dir=dir..'/games/thornkeep' end
  assert(exists(dir..'/defs.lua') and exists(dir..'/world.bin'),'There is no Thornkeep map in '..dir)
  local loaded,path={},package.path
  for name in pairs(package.loaded) do loaded[name]=true end
  package.path=dir..'/?.lua'
  local v={dir=dir,D=require 'defs',P=require 'places'}
  package.path=path
  for name in pairs(package.loaded) do if not loaded[name] then package.loaded[name]=nil end end
  v.W,v.H,v.LAND=v.D.W,v.D.H,v.D.LAND
  local f=assert(io.open(dir..'/world.bin','rb'))
  local data=f:read('*a') f:close()
  local p=1
  v.layers={}
  -- The seventh layer has the heights of the decks, and the eighth layer has the upper byte of each thing. An older map ends before them.
  for n=1,8 do
    if p>#data then for k=n,8 do v.layers[k]=ffi.new('uint8_t[?]',v.W*v.H) end break end
    local a,b,c=data:byte(p,p+2)
    local size=a*65536+b*256+c
    local out,k=ffi.new('uint8_t[?]',v.W*v.H),0
    for i=p+3,p+2+size,2 do local r,t=data:byte(i,i+1) assert(k+r<=v.W*v.H,'The map does not fit the sizes in '..dir..'/defs.lua') ffi.fill(out+k,r,t) k=k+r end
    assert(k==v.W*v.H,'The map does not fill the sizes in '..dir..'/defs.lua')
    v.layers[n]=out
    p=p+3+size
  end
  local thing=ffi.new('uint16_t[?]',v.W*v.H)
  for i=0,v.W*v.H-1 do thing[i]=v.layers[4][i]+v.layers[8][i]*256 end
  v.layers[4]=thing
  return v
end

local old=read(assert(arg[1],'Name the folder of the old version.'))
local new=read(arg[2] or 'games/thornkeep')
local bad=0
local function fail(...) bad=bad+1 if bad<=40 then print('CHANGED',string.format(...)) end end

-- A version can give new numbers to its ground, floors and things. No save holds these numbers, so the comparison uses the names.
local function numbers(list,what)
  local found,map={},{[0]=0}
  for i,t in ipairs(new.D[list]) do found[type(t)=='table' and t.name or t]=i end
  for i,t in ipairs(old.D[list]) do
    local name=type(t)=='table' and t.name or t
    map[i]=found[name]
    if not map[i] then fail('The %s %s is absent',what,name) end
  end
  return map
end
local maps={numbers('terrain','ground'),false,numbers('floors','floor'),numbers('things','thing'),false,false,false}
local function called(v,n,value)
  local list=n==1 and v.D.terrain or n==3 and v.D.floors or n==4 and v.D.things
  local row=list and list[value]
  return type(row)=='table' and row.name or row or tostring(value)
end
if new.LAND~=old.LAND or new.W<old.W or new.H<old.H then fail('The old tiles do not keep their coordinates: %dx%d to %dx%d',old.W,old.H,new.W,new.H) end

-- Tiles.
local late={}
for _,r in ipairs(new.P.late or {}) do
  local open=r.homes
  if open then
    open=false
    for _,q in ipairs(old.P.late or {}) do if q.homes and q.x0<=r.x1 and q.x1>=r.x0 and q.y0<=r.y1 and q.y1>=r.y0 then open=true end end
  end
  if not open then late[#late+1]=r end
end
local function within(x,y)
  for k=1,#late do local r=late[k] if x>=r.x0 and x<=r.x1 and y>=r.y0 and y<=r.y1 then return r end end
end
local names={'terrain','height','floor','thing','region','building','deck'}
local tiles,count,order=0,{},{}
if new.LAND==old.LAND and new.W>=old.W and new.H>=old.H then
  for y=0,old.H-1 do for x=0,old.W-1 do
    local i,j=y*old.W+x,y*new.W+x
    local which
    for n=1,7 do
      local a=old.layers[n][i]
      if maps[n] then a=maps[n][a] end
      if a~=new.layers[n][j] then which=n break end
    end
    if which then
      tiles=tiles+1
      local r=within(x,y)
      if r then
        if not count[r.name] then count[r.name]={0,x,y,x,y} order[#order+1]=r.name end
        local c=count[r.name]
        c[1],c[2],c[3],c[4],c[5]=c[1]+1,math.min(c[2],x),math.min(c[3],y),math.max(c[4],x),math.max(c[5],y)
      else fail('tile %d,%d: %s was %s and is %s',x,y,names[which],called(old,which,old.layers[which][i]),called(new,which,new.layers[which][j])) end
    end
  end end
end

-- Lists. A save holds the numbers of these rows, so each old row keeps its number and its contents.
-- A treasure map holds only the number of its dig place, so a dig place below a new house or new water may move.
local function same(a,b)
  if type(a)~='table' or type(b)~='table' then return a==b end
  for k,v in pairs(a) do if not same(v,b[k]) then return false,k end end
  return true
end
for _,list in ipairs{'towns','arches','dungeons','digs','regions','buildings','start','pier'} do
  for i,row in ipairs(old.P[list]) do
    local now=new.P[list][i]
    local ok,field=same(row,now)
    if not ok and not (list=='digs' and now and within(row[1],row[2])) then
      fail('%s %d %s: %s',list,i,type(row)=='table' and row.name or '',now==nil and 'the row is absent' or field and 'the field '..tostring(field)..' changed' or 'the row changed')
    end
  end
end
-- The order of these rows does not matter. A row can go only when its place changed.
for _,list in ipairs{'people','sites','chests','spawns'} do
  local left={}
  for _,row in ipairs(new.P[list]) do local k=floor(row.x)..','..floor(row.y) left[k]=left[k] or {} table.insert(left[k],row) end
  for _,row in ipairs(old.P[list]) do
    local found
    for _,q in ipairs(left[floor(row.x)..','..floor(row.y)] or {}) do if same(row,q) then found=true break end end
    if not found and not within(floor(row.x),floor(row.y)) then fail('%s at %d,%d is not in the new list',list,row.x,row.y) end
  end
end

if bad>40 then print(('and %d more'):format(bad-40)) end
print(('%s: %dx%d with %d rows of land. %s: %dx%d with %d rows of land.'):format(old.dir,old.W,old.H,old.LAND,new.dir,new.W,new.H,new.LAND))
print(('%d of %d old tiles changed. %d places may differ.'):format(tiles,old.W*old.H,#late))
for _,name in ipairs(order) do local c=count[name] print(('  %-28s %6d tiles from %d,%d to %d,%d'):format(name,c[1],c[2],c[3],c[4],c[5])) end
if bad>0 then print(bad..' differences break old saves.') os.exit(1) end
print('Old saves keep their places.')
