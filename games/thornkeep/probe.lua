-- Read the load of the device from the files of Linux: the processor, its clock and heat, the memory, and the graphics chip.
-- A file that is absent leaves its number nil, and the test then does not show this number.
-- The kernel tells the busy time of the graphics chip for each program in /proc/self/fdinfo. Panfrost does this only after its switch
-- profiling is on.
-- The kernel needs up to 2 ms for these files on a handheld. So a thread reads them, and no frame waits for it. Without threads, the
-- test reads one file in a frame.
local P={now={cores={}}}
local ffi=require 'ffi'
local floor,max,min=math.floor,math.max,math.min
local function line(path) local f=io.open(path) if not f then return end local s=f:read '*l' f:close() return s end
local function all(path) local f=io.open(path) if not f then return end local s=f:read '*a' f:close() return s end
local function list(pattern)
  local l={}
  local ok,f=pcall(io.popen,'ls -d '..pattern..' 2>/dev/null')
  if ok and f then for s in f:lines() do l[#l+1]=s end f:close() end
  return l
end
local clocks,heat,gpuHeat,gpuClock,fds,vram
local before={cores={}}
-- Find the files of this device. This can take some milliseconds, so the test does it before its first act.
function P.start()
  P.now,before={cores={}},{cores={}}
  local now=P.now
  local g=love.graphics
  local name,_,vendor,device=g.getRendererInfo()
  P.gpu=(device or ''):gsub('%([RTM]+%)',''):gsub('%s*%(.*',''):gsub('^Mesa ','') P.gpu=P.gpu~='' and P.gpu or vendor or name
  P.api=name
  local model=(line '/proc/device-tree/model' or ''):gsub('%z','')
  if model=='' then
    local a,b=line '/sys/class/dmi/id/sys_vendor' or '',line '/sys/class/dmi/id/product_version' or ''
    if not b:find '%a' or b:find 'Default' then b=line '/sys/class/dmi/id/product_name' or '' end
    model=(a..' '..b):gsub('^LENOVO','Lenovo')
  end
  P.device=model~=' ' and model or 'This device'
  local info=all '/proc/cpuinfo' or ''
  P.cpu=info:match 'model name%s*:%s*([^\n]+)'
  P.cpu=P.cpu and P.cpu:gsub('%([RTM]+%)',''):gsub('%s+CPU.*',''):gsub('%s+@.*',''):gsub('%s+',' ') or info:find 'CPU part%s*:%s*0xd03' and 'Cortex-A53' or info:find 'CPU part%s*:%s*0xd05' and 'Cortex-A55' or 'Processor'
  clocks=list '/sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq'
  heat,gpuHeat=nil,nil
  for _,d in ipairs(list '/sys/class/thermal/thermal_zone*') do
    local t=(line(d..'/type') or ''):lower()
    if t:find 'gpu' then gpuHeat=gpuHeat or d..'/temp' elseif t:find 'cpu' or t:find 'x86_pkg' or t:find 'soc' then heat=heat or d..'/temp' end
  end
  gpuClock=nil
  for _,d in ipairs(list '/sys/class/devfreq/*') do if d:find 'gpu' or d:find 'mali' then gpuClock={d..'/cur_freq',1e6} end end
  if not gpuClock then for _,f in ipairs(list '/sys/class/drm/card*/gt_act_freq_mhz') do gpuClock={f,1} end end
  -- The files that belong to the graphics chip. Two of them can tell the same numbers, and they then have the same client.
  fds={}
  local seen={}
  for _,f in ipairs(list('/proc/'..(ffi.C.getpid())..'/fdinfo/*')) do
    local s=all(f)
    if s and s:find 'drm%-driver' then
      local id=s:match 'drm%-client%-id:%s*(%d+)' or f
      if not seen[id] then seen[id]=true fds[#fds+1]=f end
    end
  end
  local _,count=info:gsub('processor%s*:','') P.count=count
  now.total=tonumber((all '/proc/meminfo' or ''):match 'MemTotal:%s*(%d+)' or 0)/1024
  for i=1,6 do P.step(i) end
end
-- Let a thread read the files. Each answer is a table with all numbers.
local ask,got,thread
local EVERY=.45
function P.away()
  P.rest()
  if not (love.thread and love.thread.newThread) then return false end
  ask,got=love.thread.newChannel(),love.thread.newChannel()
  thread=love.thread.newThread [[
    if jit then jit.on() end
    require 'love.timer'
    local ask,got,files=...
    local P=require 'probe'
    P.read(files)
    for i=1,P.JOBS do P.step(i) end
    while not ask:demand(files.every) do
      for i=1,P.JOBS do P.step(i) end
      local q=P.now
      local cores={} for i=1,q.count or 0 do cores[i]=q.cores[i] or 0 end
      got:clear() got:push{cpu=q.cpu,game=q.game,count=q.count,clock=q.clock,heat=q.heat,gpuHeat=q.gpuHeat,ram=q.ram,gpu=q.gpu,driver=q.driver,gpuClock=q.gpuClock,cores=cores}
    end
  ]]
  thread:start(ask,got,{clocks=clocks,heat=heat,gpuHeat=gpuHeat,fds=fds,clock=gpuClock and gpuClock[1],unit=gpuClock and gpuClock[2],every=EVERY})
  return true
end
-- Take the newest answer of the thread. Return false when no thread works.
function P.fetch()
  if not thread then return false end
  if not thread:isRunning() then thread=nil return false end
  local q=got:pop()
  if q then q.total=P.now.total P.now=q end
  return true
end
-- End the thread.
function P.rest() if thread then ask:push 'stop' thread=nil end end
-- The thread gets the names of the files, because it has no graphics.
function P.read(q)
  clocks,heat,gpuHeat,fds=q.clocks,q.heat,q.gpuHeat,q.fds
  gpuClock=q.clock and {q.clock,q.unit}
end
pcall(ffi.cdef,'int getpid(void);')
local units={KiB=1/1024,MiB=1,B=1/1048576}
local jobs={}
-- The load of all processors and of each one, and the part that belongs to the game.
jobs[1]=function(now)
  local s=all '/proc/stat'
  if not s then return end
  local n=0
  for id,rest in s:gmatch 'cpu(%d*)([^\n]*)' do
    local sum,idle,k=0,0,0
    for v in rest:gmatch '%d+' do k=k+1 if k<9 then sum=sum+v end if k==4 or k==5 then idle=idle+v end end
    local old=before.cores[n]
    if old and sum>old[1] then
      local v=1-(idle-old[2])/(sum-old[1])
      if n==0 then now.cpu=v else now.cores[n]=v end
      if n==0 then now.span=sum-old[1] end
    end
    before.cores[n]={sum,idle}
    n=n+1
  end
  now.count=n-1
  local own,k=0,0
  for v in (line '/proc/self/stat' or ''):gsub('^.*%) ',''):gmatch '%S+' do k=k+1 if k==12 or k==13 then own=own+v end end
  if before.own and now.span and now.span>0 then now.game=min(1,(own-before.own)/now.span) end
  before.own=own
end
jobs[2]=function(now)
  local most
  for i=1,#clocks do local v=tonumber(line(clocks[i]) or '') if v then most=max(most or 0,v) end end
  now.clock=most and most/1e6
end
jobs[3]=function(now)
  local v=heat and tonumber(line(heat) or '') now.heat=v and v/1000
  v=gpuHeat and tonumber(line(gpuHeat) or '') now.gpuHeat=v and v/1000
end
jobs[4]=function(now)
  local s=all '/proc/self/status'
  now.ram=s and tonumber(s:match 'VmRSS:%s*(%d+)' or 0)/1024 or nil
end
jobs[5]=function(now)
  -- Add the busy times of all engines. The drawing uses the largest one, because the engines work beside each other.
  local best,at,memory=0,love.timer.getTime(),0
  local sum,ticks,whole={},{},{}
  for i=1,#fds do
    local s=all(fds[i]) or ''
    for name,v in s:gmatch 'drm%-engine%-([%w%-]+):%s*(%d+) ns' do if not name:find '^capacity' then sum[name]=(sum[name] or 0)+v end end
    -- Another kind of driver counts cycles, and it tells the cycles of the whole time too.
    for name,v in s:gmatch 'drm%-total%-cycles%-([%w%-]+):%s*(%d+)' do whole[name]=max(whole[name] or 0,tonumber(v)) ticks[name]=(ticks[name] or 0)+(s:match('drm%-cycles%-'..name:gsub('%-','%%-')..':%s*(%d+)') or 0) end
    local m,u=0
    for a,b in s:gmatch 'drm%-resident%-[%w%-]+:%s*(%d+) (%a+)' do m=m+a*(units[b] or 0) end
    memory=memory+m
    if m==0 then m,u=s:match 'drm%-total%-memory:%s*(%d+) (%a+)' memory=memory+(m or 0)*(units[u] or 0) end
  end
  if before.engines then
    for k,v in pairs(sum) do best=max(best,v-(before.engines[k] or v)) end
    -- A driver without profiling keeps all times at 0.
    local any=0 for _,v in pairs(sum) do any=any+v end
    local v=any>0 and best/1e9/max(.001,at-before.at) or nil
    for k,t in pairs(whole) do local span=t-(before.whole[k] or t) if span>0 then v=max(v or 0,(ticks[k]-(before.ticks[k] or ticks[k]))/span) end end
    now.gpu=v and min(1,v)
  end
  before.engines,before.at,before.ticks,before.whole=sum,at,ticks,whole
  now.driver=memory>0 and memory or nil
end
jobs[6]=function(now)
  local v=gpuClock and tonumber(line(gpuClock[1]) or '')
  now.gpuClock=v and v>0 and v/gpuClock[2] or nil
end
P.JOBS=#jobs
-- Do one job. The test spreads them over the frames, so that no frame has all of them.
function P.step(i) jobs[(i-1)%#jobs+1](P.now) end
return P
