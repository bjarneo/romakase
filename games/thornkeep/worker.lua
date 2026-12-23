-- Trace the figures on a second core. A thread records the same looks from the same options, and it writes the shapes of a pose
-- while the game goes on. This file has both sides: the game calls the functions below, and the thread runs W.serve.
--
-- The stage sends one job for each picture. A job has a number, and the number names a place in two blocks of shared memory:
-- one for the pose and the result, and one for the shapes. Three channels carry the rest:
--   ask    the numbers of the jobs. The stage can take back a job that the thread did not begin.
--   talk   the looks, their options, and the names of the fields of a pose. The thread reads this channel before each job.
--   done   the numbers of the finished jobs, the numbers of the looks that are ready, and the names of the fields that come back.
-- Only one side uses the place of a job at a time, and the channels hand it over. So the memory needs no lock.
--
-- The thread knows only what a message tells. The shapes of a pose must follow from the look, the angle and the pose alone.
-- A body plan can keep a state in the pose, such as the last movement of a body that dies. The thread sends each field that a trace
-- changed back, and the next job of the figure takes it along. motion.lua names the fields that belong to the game.
-- The stage traces a figure itself while its look is not ready, and always when a look or a pose has something that cannot travel.
local ffi=require 'ffi'
local W={}
local SLOTS,WORDS,SHAPES=64,640,400   -- The most jobs at once, and the room of each one.
local HEAD=24               -- The first words of a job: the look, the angle, the end of the pose, and then the result.
local STATE=11              -- The place of the end of the state. The state itself starts at the end of the pose.
local TELLS=12              -- The place of the numbers that a trace writes into the pose for the scene.
local READY=1000            -- Numbers above this one name a look that is ready. The next number tells that the thread cannot show it.
W.held=0                    -- The looks that the thread keeps.
-- The kinds of a value in a pose.
local NUMBER,YES,NO,TEXT,LIST,TABLE,OPTIONS,GONE=0,1,2,3,4,5,6,7

-- The functions in the options --------------------------------------------------------
-- Options can hold functions, such as the special head of an animal. Both sides find such a function by its place in the cast.
local places,codes
local function index()
  places,codes={},{}
  local function walk(path,t,depth)
    for k,v in pairs(t) do
      local at=path..'.'..tostring(k)
      if type(v)=='function' then codes[at],places[v]=v,places[v] or at
      elseif type(v)=='table' and depth<4 then walk(at,v,depth+1) end
    end
  end
  local C=require 'cast'
  for _,c in ipairs(C) do walk(c.name,c.o,0) end
  for id,o in pairs(C.mounts or {}) do walk('mount '..id,o,0) end
end

-- The side of the game ------------------------------------------------------------------
local ask,talk,done,thread
local words,sheet           -- Pointers to the shared memory.
local memory                -- The two blocks. They must live as long as the pointers.
local free,freeCount={},0
local names,nameCount={},0  -- The numbers of the names that the thread knows.
local fields={}             -- The same numbers for the fields of a pose. A field that each trace writes first has the value false.
local back={}               -- The names that the thread sends, by the numbers of the thread.
local kinds,kindCount={},0  -- The numbers of the types of the lists, such as float[27].
local arrays=setmetatable({},{__mode='k'})    -- The type of each list that a pose had.
local looks=setmetatable({},{__mode='k'})     -- What the thread knows about each look of the game.
local options=setmetatable({},{__mode='k'})   -- The numbers of the tables of options.
local entries=setmetatable({},{__mode='v'})   -- The looks by their number.
local lost={}               -- Messages about looks and options that the game does not use any more.
local last=0                -- The last number of a look or of a table of options.
local tells={}              -- The fields that a trace writes for the scene.
local function say(message) talk:push(message) end
-- Return the number of a name. The thread gets each name one time. The numbers leave room for the kind of a value.
local function word(v)
  nameCount=nameCount+8
  names[v]=nameCount
  say{name=nameCount,value=v}
  return nameCount
end
-- Tell the thread when the game forgets a table, so that its memory does not grow.
local function watch(message) return ffi.gc(ffi.new 'char[1]',function() lost[#lost+1]=message end) end
-- Return the type of a list of numbers in C, such as float[27], or nil for other data.
local function typeOf(v)
  local text=tostring(ffi.typeof(v)):match '^ctype<([%a_%d ]+)%[[%d?]+%]>$'
  return text and text..'['..ffi.sizeof(v)/ffi.sizeof(text)..']'
end
local share
-- Return a copy of options that can go through a channel, or nil when a part of them cannot.
local function pack(t,depth)
  local out={}
  local m=getmetatable(t)
  if m then
    -- Options can take the rest of their fields from other options.
    if type(m.__index)~='table' then return end
    out=pack(m.__index,depth)
    if not out then return end
  end
  for k,v in pairs(t) do
    local kind=type(v)
    -- A plan writes its movements into the field acts when it records a look, and the thread does the same.
    if k=='acts' then v=nil
    elseif kind=='function' then
      if not places then index() end
      if not places[v] then return end
      v={code=places[v]}
    elseif kind=='cdata' then
      local text=typeOf(v)
      if not text then return end
      local l={}
      for i=0,tonumber(text:match '%[(%d+)')-1 do l[i+1]=tonumber(v[i]) end
      v={list=text,values=l}
    elseif kind=='table' then
      if depth>4 then return end
      if k=='mount' then v={table=share(v)} if not v.table then return end
      else v={copy=pack(v,depth+1)} if not v.copy then return end end
    elseif kind~='number' and kind~='string' and kind~='boolean' then return end
    if type(k)~='number' and type(k)~='string' then return end
    out[k]=v
  end
  return out
end
-- Return the number of a table of options, or false when it cannot travel. Options never change, so the thread gets them one time.
function share(t)
  local q=options[t]
  if not q then
    q={n=false}
    options[t]=q
    local copy=pack(t,0)
    if copy then
      last=last+1
      q.n,q.gone=last,watch{drop=last}
      say{options=last,value=copy}
    end
  end
  return q.n
end
local function introduce(s)
  local e={}
  looks[s]=e
  -- A person can show a few shapes more than the look counts.
  if s.shapes+8>SHAPES then return e end
  local o=share(s.o)
  if not o then return e end
  last=last+1
  e.id,e.gone=last,watch{forget=last}
  entries[last],W.held=e,W.held+1
  say{look=last,model=s.model,options=o,size=s.size,grown=s.grown}
  -- A thread without a job waits for a number.
  ask:push(0)
  return e
end
-- Write a table of a pose from the word i on. Return the next free word, or nil when the thread cannot get this pose.
local function write(w,i,p,depth)
  for k,v in pairs(p) do
    local id=fields[k]
    if id==nil then id=names[k] or word(k) fields[k]=id end
    if id then
      if i>WORDS-4 then return end
      local kind=type(v)
      if kind=='number' then w[i],w[i+1]=id+NUMBER,v i=i+2
      elseif kind=='boolean' then w[i]=id+(v and YES or NO) i=i+1
      elseif kind=='string' then w[i],w[i+1]=id+TEXT,names[v] or word(v) i=i+2
      elseif kind=='cdata' then
        local a=arrays[v]
        if not a then
          local text=typeOf(v)
          if not text then return end
          a=kinds[text]
          if not a then
            kindCount=kindCount+1
            a=kindCount
            kinds[text]=a
            say{list=a,value=text}
          end
          arrays[v]=a
        end
        local bytes=ffi.sizeof(v)
        local to=i+2+math.ceil(bytes/8)
        if to>WORDS-4 then return end
        w[i],w[i+1]=id+LIST,a
        ffi.copy(w+i+2,v,bytes)
        i=to
      elseif kind=='table' then
        if k=='o' then
          -- The state of a long body names its options.
          local n=share(v)
          if not n then return end
          w[i],w[i+1]=id+OPTIONS,n i=i+2
        else
          if depth>2 then return end
          w[i]=id+TABLE
          i=write(w,i+1,v,depth+1)
          if not i then return end
          w[i]=-1 i=i+1
        end
      else return end
    end
  end
  return i
end
-- Send one job. Return its number, or nil when the thread cannot do it now.
function W.post(look,angle,pose)
  local e=looks[look] or introduce(look)
  if not e.ready or freeCount==0 then return end
  local n=free[freeCount]
  local w=words+n*WORDS
  local to=write(w,HEAD,pose,0)
  -- A pose with an unknown value stays with the game.
  if not to then e.ready=false return end
  freeCount=freeCount-1
  w[0],w[1],w[2]=e.id,angle,to
  ask:push(n)
  return n
end
-- Take back one job that the thread did not begin. Return its number, or nil when the thread has them all.
function W.take()
  local n,woke=ask:pop(),false
  while n==0 do n,woke=ask:pop(),true end
  -- The thread must still read what the last messages told.
  if woke then ask:push(0) end
  return n
end
-- Return the number of the next finished job, or nil. wait is the longest time for it in seconds.
function W.next(wait)
  while W.on do
    local n
    if wait then n=done:demand(wait) else n=done:pop() end
    if not n then return end
    W.awake=true
    if type(n)=='string' then
      -- The thread stopped. The game does all the work from now on.
      W.on,W.why=false,n
    elseif type(n)=='table' then back[n.name]=n.value
    elseif n<READY then return n
    else
      local id=math.floor((n-READY)/2)
      local e=entries[id]
      if e then e.ready=n%2==0 end
      if n%2==1 then W.refused=(W.refused or 0)+1 end
    end
  end
end
-- Return the result of a finished job: the number of shapes, the ends of the picture, and the ship beside it. The pose gets
-- what the scene needs and the state of the body plan. A negative number of shapes tells that the pose has a fault in the thread.
function W.result(n,pose)
  local w=words+n*WORDS
  local count=w[3]
  if count<0 then local e=entries[w[0]] if e then e.ready=false end return count end
  for i=1,#tells do pose[tells[i]]=w[TELLS+i] end
  local i,to=w[2],w[STATE]
  while i<to do
    local q=w[i]
    local kind=q%8
    local k=back[q-kind]
    if kind==NUMBER then pose[k]=w[i+1] i=i+2
    elseif kind==TEXT then pose[k]=back[w[i+1]] i=i+2
    elseif kind==GONE then pose[k]=nil i=i+1
    else pose[k]=kind==YES i=i+1 end
  end
  return count,w[4],w[5],w[6],w[7],w[8],w[9],w[10]
end
-- Copy the shapes of a finished job.
function W.copy(n,to,at,count) ffi.copy(to+at,sheet+n*SHAPES,count*ffi.sizeof 'tk_shape') end
-- Give the place of a job back.
function W.free(n) freeCount=freeCount+1 free[freeCount]=n end
-- Tell the thread what the game forgot. Call this from time to time.
function W.clean()
  if #lost==0 then return end
  -- The game can forget more tables while this loop runs, so they go to a new list.
  local l=lost
  lost={}
  for i=1,#l do
    if l[i].forget then W.held=W.held-1 end
    say(l[i])
  end
  ask:push(0)
end
-- Start the thread. Return false when this computer has none. The game then does all the work.
function W.start()
  if W.on or W.why or not (love and love.thread and love.data) then return false end
  local M=require 'models'
  local ok,why=pcall(function()
    ask,talk,done=love.thread.newChannel(),love.thread.newChannel(),love.thread.newChannel()
    memory={love.data.newByteData((SLOTS+1)*WORDS*8),love.data.newByteData((SLOTS+1)*SHAPES*ffi.sizeof 'tk_shape')}
    words,sheet=ffi.cast('double*',memory[1]:getFFIPointer()),ffi.cast('tk_shape*',memory[2]:getFFIPointer())
    thread=love.thread.newThread "require 'love.data' require('worker').serve(...)\n"
    thread:start(memory[1],memory[2],ask,talk,done)
  end)
  if not ok then W.why=tostring(why) return false end
  for i=1,SLOTS do free[i]=i end
  freeCount=SLOTS
  for _,k in ipairs(M.own) do fields[k]=false end
  for i,k in ipairs(M.tells) do tells[i]=k fields[k]=false end
  assert(HEAD-TELLS>#tells)
  W.on=true
  return true
end
-- Stop the thread. At the end of the game, wait for its last job. A thread that hangs must not hold the game.
function W.stop(why)
  if not W.on then return end
  W.on,W.why=false,why or 'stopped'
  ask:clear() ask:push 'stop'
  if not why and W.awake then thread:wait() end
end

-- The side of the thread ------------------------------------------------------------------
function W.serve(wordData,sheetData,ask,talk,done)
  -- Each thread has a compiler of its own. conf.lua has the reasons for these numbers.
  if jit then jit.on() jit.opt.start('maxtrace=30000','maxmcode=40000','hotexit=40') end
  local ok,why=pcall(function()
    local Rig,M=require 'rig',require 'models'
    require 'cast'
    local words,sheet=ffi.cast('double*',wordData:getFFIPointer()),ffi.cast('tk_shape*',sheetData:getFFIPointer())
    local names,types,tables,bases,looks,waiting={},{},{},{},{},{}
    local tells=M.tells
    local serial=0
    -- The numbers of the names that go back to the game, and the fields that never go back as a state.
    local numbers,numberCount,fixed={},0,{}
    local function number(v)
      local n=numbers[v]
      if not n then
        numberCount=numberCount+8
        n=numberCount
        numbers[v]=n
        done:push{name=n,value=v}
      end
      return n
    end
    for k in pairs(require('motion').writes) do fixed[k]=true end
    for _,l in ipairs{M.own,tells} do for _,k in ipairs(l) do fixed[k]=true end end
    local function unpack(t)
      local out={}
      for k,v in pairs(t) do
        if type(v)=='table' then
          if v.code then if not codes then index() end v=assert(codes[v.code],v.code)
          elseif v.table then v=assert(tables[v.table])
          elseif v.list then v=ffi.new(v.list,v.values)
          else v=unpack(v.copy) end
        end
        out[k]=v
      end
      return out
    end
    local function hear()
      local q=talk:pop()
      while q do
        if q.name then names[q.name]=q.value
        elseif q.list then types[q.list]=q.value
        elseif q.look then waiting[#waiting+1]=q
        elseif q.options then tables[q.options],bases[q.options]=unpack(q.value),{}
        elseif q.drop then tables[q.drop],bases[q.drop]=nil,nil
        elseif q.forget then looks[q.forget]=nil end
        q=talk:pop()
      end
    end
    -- Record a look. Two sizes of one look share their shapes.
    local function record(q)
      local l=bases[q.options]
      local s=l[q.model]
      if not s then s=M.look(q.model,tables[q.options]) l[q.model]=s end
      if q.grown then s=M.grow(s,q.grown) s.grown=q.grown end
      s.size=q.size
      looks[q.look]=s
    end
    -- Each table of a pose keeps its place, so that a job makes no garbage.
    -- at holds the job that wrote a field last. A field without a value in this job goes away.
    local function box() return {v={},at={},lists={},kinds={},boxes={}} end
    local root=box()
    local function read(w,i,to,b)
      local v,at=b.v,b.at
      while i<to do
        local q=w[i]
        if q<0 then i=i+1 break end
        local kind=q%8
        local k=names[q-kind]
        at[k]=serial
        if kind==NUMBER then v[k]=w[i+1] i=i+2
        elseif kind==YES then v[k]=true i=i+1
        elseif kind==NO then v[k]=false i=i+1
        elseif kind==TEXT then v[k]=names[w[i+1]] i=i+2
        elseif kind==OPTIONS then v[k]=tables[w[i+1]] i=i+2
        elseif kind==LIST then
          local a=b.lists[k]
          if b.kinds[k]~=w[i+1] then a=ffi.new(types[w[i+1]]) b.lists[k],b.kinds[k]=a,w[i+1] end
          local bytes=ffi.sizeof(a)
          ffi.copy(a,w+i+2,bytes)
          v[k]=a
          i=i+2+math.ceil(bytes/8)
        else
          local c=b.boxes[k]
          if not c then c=box() b.boxes[k]=c end
          v[k]=c.v
          i=read(w,i+1,to,c)
        end
      end
      for k in pairs(v) do if at[k]~=serial then v[k]=nil end end
      return i
    end
    -- Write the state of the body plan behind the pose from the word i on: the fields that differ from the ones of the job.
    local was={}
    local function state(w,i)
      local v=root.v
      for k,x in pairs(v) do if x~=was[k] and not fixed[k] then
        assert(i<WORDS-2,'a state is too long')
        local kind=type(x)
        local id=number(k)
        if kind=='number' then w[i],w[i+1]=id+NUMBER,x i=i+2
        elseif kind=='boolean' then w[i]=id+(x and YES or NO) i=i+1
        elseif kind=='string' then w[i],w[i+1]=id+TEXT,number(x) i=i+2
        else error('a state with a '..kind) end
      end end
      for k in pairs(was) do if v[k]==nil and not fixed[k] then assert(i<WORDS-2) w[i]=number(k)+GONE i=i+1 end end
      return i
    end
    local function trace(n)
      local w=words+n*WORDS
      serial=serial+1
      read(w,HEAD,w[2],root)
      local p,first=root.v,n*SHAPES
      for k in pairs(was) do was[k]=nil end
      for k,x in pairs(p) do was[k]=x end
      local to=M.trace(looks[w[0]],w[1],p,sheet,first)
      w[STATE]=state(w,w[2])
      w[4],w[5],w[6],w[7]=Rig.bounds()
      w[8],w[9],w[10]=Rig.turn,Rig.side,Rig.top
      for i=1,#tells do w[TELLS+i]=p[tells[i]] or 0 end
      w[3]=to-first
    end
    -- The pictures of a frame go first. The looks use the time between them.
    while true do
      local n
      if #waiting>0 then n=ask:pop() else n=ask:demand() end
      if n=='stop' then return end
      hear()
      if n and n>0 then
        -- After a fault, the game traces this look itself and shows the message.
        if not pcall(trace,n) then words[n*WORDS+3]=-1 end
        done:push(n)
      elseif not n and #waiting>0 then
        local q=table.remove(waiting,1)
        local fine=pcall(record,q)
        done:push(READY+q.look*2+(fine and 0 or 1))
      end
    end
  end)
  -- The stage reads this text and goes on alone.
  if not ok then done:push(tostring(why)) end
end
return W
