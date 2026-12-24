-- Build every sound of Thornkeep without a speaker, measure it and compare it with the limits.
-- Run from the repository root:
--   luajit scripts/check-thornkeep-sounds.lua [FOLDER] [NAME[,NAME...]]
-- A name is a sound, such as wolf_call, or a family, such as wolf. Without names, the script checks all sounds.
-- With a folder, the script writes each sound as a WAV file and draws a sheet for each family. The sheets need ImageMagick.
-- To name sounds without a folder, write '' in its place.
local ffi=require 'ffi'
package.path='games/thornkeep/?.lua;'..package.path
local floor,ceil,min,max,abs,sqrt,exp,log,sin,cos,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.exp,math.log,math.sin,math.cos,math.pi
-- The synthesizer writes into the buffers of LÖVE. This stand-in gives it plain memory.
love={math={random=math.random},sound={newSoundData=function(n,rate,_,channels)
  local d={n=n,rate=rate,data=ffi.new('int16_t[?]',n*(channels or 1))}
  function d:getFFIPointer() return self.data end
  function d.release() end
  return d
end}}
local S=require 'synth'
local folder,wanted=arg[1]~='' and arg[1] or nil,arg[2]

-- Limits -----------------------------------------------------------------------
local MEMORY,TIME=3*1024,2         -- Kilobytes in the game, and seconds for all sounds together on a desktop computer.
local FAMILY=200                   -- Kilobytes for the sounds of one family.
local LONGEST=2.6                  -- Seconds.
local LOUD=-14                     -- The loudest sound that is no voice, in decibels.
-- The least part of the energy below 400 Hz for a growl, and above 1500 Hz for a screech.
local growls={wolf_blow=.65,bear_call=.6,bear_blow=.6,bear_fall=.6,giant_call=.75,giant_blow=.75,giant_hurt=.7,giant_fall=.75,daemon_call=.55,daemon_blow=.6,daemon_fall=.7,dragon_call=.65,dragon_blow=.5,drake_call=.35,drake_blow=.35,wyrm_call=.65,stone_call=.6,step_heavy=.9,step_giant=.9,mark_slam=.8}
local screeches={bird_call=.95,bird_hurt=.95,bird_blow=.95,bird_fall=.95,horse_call=.75,horse_hurt=.9,boar_hurt=.9,rat_call=.95,snake_call=.9,bug_call=.85,cat_blow=.7}

-- Measures ---------------------------------------------------------------------
-- The transform of n numbers in place. n is a power of two.
local function fft(re,im,n)
  local j=0
  for i=0,n-2 do
    if i<j then re[i],re[j],im[i],im[j]=re[j],re[i],im[j],im[i] end
    local m=n/2
    while m<=j do j=j-m m=m/2 end
    j=j+m
  end
  local l=1
  while l<n do
    local a,b=cos(pi/l),-sin(pi/l)
    local r,q=1,0
    for m=0,l-1 do
      for i=m,n-1,l*2 do
        local k=i+l
        local x,y=r*re[k]-q*im[k],r*im[k]+q*re[k]
        re[k],im[k]=re[i]-x,im[i]-y
        re[i],im[i]=re[i]+x,im[i]+y
      end
      r,q=r*a-q*b,r*b+q*a
    end
    l=l*2
  end
end
local N=1024
local re,im,power=ffi.new('double[?]',N),ffi.new('double[?]',N),ffi.new('double[?]',N/2+1)
-- Write the power spectrum around the sample at into the table power.
local function spectrum(d,at)
  for i=0,N-1 do
    local k=at-N/2+i
    re[i],im[i]=(k>=0 and k<d.n and d.data[k]/32768 or 0)*(.5-.5*cos(2*pi*i/N)),0
  end
  fft(re,im,N)
  for i=0,N/2 do power[i]=re[i]*re[i]+im[i]*im[i] end
end
-- The loudest 60 ms after a filter, in decibels below full scale. The ear hears low tones badly, and a small speaker plays them badly.
local function level(d,filter)
  local w=floor(d.rate*.06)
  local best,sum=0,0
  local ring=ffi.new('double[?]',w)
  for i=0,d.n+w-1 do
    local v=i<d.n and filter(d.data[i]/32768) or 0
    v=v*v
    sum=sum+v-ring[i%w]
    ring[i%w]=v
    if sum>best then best=sum end
  end
  return 10*math.log10(best/w+1e-12)
end
local function high(rate,hz) local k,x0,y=exp(-2*pi*hz/rate),0,0 return function(x) y=k*(y+x-x0) x0=x return y end end
local function measure(d)
  local m={seconds=d.n/d.rate,bytes=d.n*2,rate=d.rate}
  local peak,sum,flat,run=0,0,0,0
  for i=0,d.n-1 do
    local v=d.data[i]
    local a=abs(v)
    peak,sum=max(peak,a),sum+v
    -- A clipped sound stays at its limit for a time.
    if a>=29990 and i>0 and v==d.data[i-1] then run=run+1 flat=max(flat,run) else run=0 end
  end
  m.peak,m.dc,m.flat=peak/32768,abs(sum/d.n)/32768,flat
  -- A sound that starts or ends away from zero makes a click. A blow rises fast, but its first number is zero.
  local last=0
  for i=1,max(1,floor(d.rate*.0005)) do last=max(last,abs(d.data[d.n-i])) end
  m.first,m.last=abs(d.data[0])/32768,last/32768
  local a,b=high(d.rate,107.7),high(d.rate,737.9)
  m.ear=level(d,function(x) return b(a(x)) end)+2
  local c,e,f=high(d.rate,350),high(d.rate,350),high(d.rate,350)
  m.small=level(d,function(x) return f(e(c(x))) end)
  local total,centre,low,treble=0,0,0,0
  for at=0,d.n-1,N/4 do
    spectrum(d,at)
    for i=1,N/2 do
      local hz,p=i*d.rate/N,power[i]
      total,centre=total+p,centre+p*hz
      if hz<400 then low=low+p elseif hz>1500 then treble=treble+p end
    end
  end
  total=max(total,1e-12)
  m.centre,m.low,m.treble=centre/total,low/total,treble/total
  return m
end

-- Pictures and files ---------------------------------------------------------------
local WIDE,HIGH=300,176
local LOW,OCTAVES=50,math.log(10000/50)/math.log(2)
local function wav(d,path)
  local head=ffi.new('uint32_t[11]',0x46464952,36+d.n*2,0x45564157,0x20746d66,16,0x10001,d.rate,d.rate*2,0x100002,0x61746164,d.n*2)
  local f=assert(io.open(path,'wb'))
  f:write(ffi.string(head,44),ffi.string(d.data,d.n*2)) f:close()
end
-- The wave stands above the spectrum. The lines mark 100, 400, 1000 and 4000 Hz.
local function draw(d,path)
  local out=ffi.new('uint8_t[?]',WIDE*HIGH*3)
  local top=44
  local function dot(x,y,r,g,b) local o=(y*WIDE+x)*3 out[o],out[o+1],out[o+2]=r,g,b end
  for x=0,WIDE-1 do
    local a,b=floor(x/WIDE*d.n),min(d.n-1,floor((x+1)/WIDE*d.n))
    local lo,hi=0,0
    for i=a,b do lo,hi=min(lo,d.data[i]),max(hi,d.data[i]) end
    for y=0,top-1 do local v=(1-(y+.5)/top*2)*32768 if v>=lo-300 and v<=hi+300 then dot(x,y,130,220,255) end end
    spectrum(d,floor((x+.5)/WIDE*d.n))
    for y=top+2,HIGH-1 do
      local hz=LOW*2^(OCTAVES*(HIGH-1-y)/(HIGH-top-3))
      local k=hz/d.rate*N
      local i=floor(k)
      if i<N/2 then
        local v=power[i]*(1-k+i)+power[i+1]*(k-i)
        v=max(0,min(1,(10*math.log10(v/(N*N/16)+1e-12)+72)/62))
        dot(x,y,min(255,v*510),max(0,min(255,v*420-140)),max(0,min(255,v<.5 and v*300 or v*560-330)))
      end
    end
  end
  for _,hz in ipairs{100,400,1000,4000} do
    local y=floor(HIGH-1-(HIGH-top-3)*math.log(hz/LOW)/math.log(2)/OCTAVES)
    for x=0,WIDE-1,5 do dot(x,y,110,190,110) end
  end
  local f=assert(io.open(path,'wb'))
  f:write(('P6\n%d %d\n255\n'):format(WIDE,HIGH),ffi.string(out,WIDE*HIGH*3)) f:close()
end

local names={}
for name in pairs(S.specs) do
  local ok=not wanted
  if wanted then for q in wanted:gmatch('[^,]+') do if name==q or S.specs[name].family==q then ok=true end end end
  if ok then names[#names+1]=name end
end
table.sort(names,function(a,b)
  local p,q=S.specs[a].family or '',S.specs[b].family or ''
  if p~=q then return p<q end
  return a<b
end)
local all={}
local time=0
for _,name in ipairs(names) do
  local t=os.clock()
  local d=S.effect(name)
  t=os.clock()-t
  time=time+t
  all[name]=measure(d)
  all[name].data,all[name].time=d,t
end
print(('%-14s %5s %5s %5s %6s %6s %6s %6s %5s %5s %5s %5s %4s %5s'):format('sound','sec','KB','rate','peak','ear','small','centre','low','high','first','last','flat','ms'))
local bytes=0
for _,name in ipairs(names) do
  local m=all[name]
  bytes=bytes+m.bytes
  print(('%-14s %5.2f %5.1f %5d %6.2f %6.1f %6.1f %6d %5.2f %5.2f %5.3f %5.3f %4d %5.1f'):format(name,m.seconds,m.bytes/1024,m.rate,m.peak,m.ear,m.small,m.centre,m.low,m.treble,m.first,m.last,m.flat,m.time*1000))
end
print(('%d sounds, %.0f KB, %.3f s'):format(#names,bytes/1024,time))
if folder then
  os.execute(('mkdir -p %q'):format(folder))
  local sheets,order={},{}
  for _,name in ipairs(names) do
    local m=all[name]
    local base=folder..'/'..name
    wav(m.data,base..'.wav') draw(m.data,base..'.ppm')
    local group=S.specs[name].family or 'other'
    if group:sub(1,3)=='fx_' then group='other' end
    if not sheets[group] then sheets[group]={} order[#order+1]=group end
    table.insert(sheets[group],("-label '%s  %.2f s  %d Hz' %q"):format(name,m.seconds,m.centre,base..'.ppm'))
  end
  for _,group in ipairs(order) do
    os.execute(("magick montage -background '#181420' -fill '#fff8df' -font \"$(fc-match -f '%%{file}' sans)\" -pointsize 13 %s -tile %dx -geometry +4+3 %q"):format(table.concat(sheets[group],' '),group=='other' and 6 or 4,folder..'/sheet-'..group..'.png'))
  end
  for _,name in ipairs(names) do os.remove(folder..'/'..name..'.ppm') end
  print(('%d sheets in %s'):format(#order,folder))
end

-- Compare with the limits ----------------------------------------------------------
local failed=0
local function check(name,ok,...) if not ok then failed=failed+1 print('FAILED: '..name:format(...)) end end
for _,name in ipairs(names) do
  local m,spec=all[name],S.specs[name]
  check('%s starts at %.3f',m.first==0,name,m.first)
  check('%s ends at %.3f',m.last<.002,name,m.last)
  check('%s has a peak of %.2f',m.peak<.92 and m.flat==0,name,m.peak)
  check('%s leaves the middle by %.3f',m.dc<.01,name,m.dc)
  check('%s has a length of %.2f s',m.seconds>=.05 and m.seconds<=LONGEST,name,m.seconds)
  -- A voice must come through a small speaker, and no voice hurts the ear.
  local voice=spec.family and S.families[spec.family].size
  check('%s has a loudness of %.1f dB',m.ear<(voice and -13.5 or LOUD) and m.ear>(voice and -24.5 or -39),name,m.ear)
  if voice then check('%s has %.1f dB on a small speaker',m.small>-27,name,m.small) end
  if growls[name] then check('%s has %.2f of its energy below 400 Hz',m.low>=growls[name],name,m.low) end
  if screeches[name] then check('%s has %.2f of its energy above 1500 Hz',m.treble>=screeches[name],name,m.treble) end
end
if wanted then os.exit(failed==0 and 0 or 1) end
for id,f in pairs(S.families) do if f.size then
  -- The voice of the hero has parts of its own.
  check('the family %s has no call, no hurt or no fall',f.hurt and f.fall and (f.call or f.hero and f.blow and f.roll and f.low),id)
  check('the family %s names an unknown step or wing',(not f.step or S.specs[f.step]) and (not f.wing or S.specs[f.wing]),id)
end end

-- The sound module -------------------------------------------------------------------
-- This stand-in has a clock of its own. A source plays for its length. The real thread of the game runs beside it, and the function work
-- does one job of it.
local clock,queues=0,{}
local jobs,budget={},0      -- The names that the thread built, and the number of jobs that it may take now.
local function channel()
  local q={}
  local c={push=function(_,v) q[#q+1]=v end,pop=function() return table.remove(q,1) end,getCount=function() return #q end,clear=function() for i=#q,1,-1 do q[i]=nil end end}
  function c.demand() while #q==0 or budget==0 do coroutine.yield() end budget=budget-1 if q[1]~='tune' then jobs[#jobs+1]=q[1] end return table.remove(q,1) end
  queues[#queues+1]=c
  return c
end
local released=0
local function size(name)
  local l=S.foley.loops[name:match '^loop (.+)$' or '']
  return all[name] and all[name].bytes or l and l.len*l.rate*2 or 3*2*11025
end
local function data(name) return {name=name,release=function() released=released+1 end,getSize=function() return size(name) end} end
local function length(name) return all[name] and all[name].seconds or 1 end
-- made holds all sources. A copy of a source shares its memory.
local made,used,peak={},0,0
local function source(name,copy)
  local s={name=name,over=0,speed=1}
  made[#made+1]=s
  if not copy then used=used+size(name) peak=max(peak,used) end
  function s:clone() return source(name,true) end
  function s:release() self.over=0 self.gone=true if not copy then used=used-size(name) end end
  function s:isPlaying() check('%s plays after its end',not self.gone,name) return clock<self.over end
  function s:play() self.over=self.loop and 1e9 or clock+length(name)/self.speed end
  function s:stop() self.over=0 end
  function s:setPitch(p) self.speed=p end
  function s:setPosition(x) self.side=x end
  function s:setVolume(v) self.volume=v end
  function s:setEffect(name,on) self.echo=on and name or nil end
  function s:setLooping(on) self.loop=on end
  s.setRelative=function() end
  return s
end
-- The music plays its parts in a row. heard holds each part with its time and its volume. gaps counts the moments without a part.
local rows,heard,gaps={},{},0
local function newRow(rate,_,_,count)
  local s={list={},at=0,on=false,volume=1}
  rows[#rows+1]=s
  local function run()
    while s.on and s.list[1] and clock>=s.at+s.list[1].n/rate do s.at=s.at+s.list[1].n/rate table.remove(s.list,1) if s.list[1] then heard[#heard+1]={t=s.at,d=s.list[1],v=s.volume,row=s} end end
    if s.on and not s.list[1] then s.on=false gaps=gaps+1 end
  end
  function s:queue(d) run() check('the row of the music is full',#self.list<count) self.list[#self.list+1]=d end
  function s:getFreeBufferCount() run() return count-#self.list end
  function s:isPlaying() run() return self.on end
  function s:play() if not self.on then self.on,self.at=true,clock if self.list[1] then heard[#heard+1]={t=clock,d=self.list[1],v=self.volume,row=self} end end end
  function s:pause() run() self.on=false end
  function s:stop() self.on=false self.list={} end
  function s:setVolume(v) self.volume=v end
  return s
end
love.timer={getTime=function() return clock end}
local thread
love.thread={newChannel=channel,newThread=function(file) return {start=function(_,...)
  local run=assert(loadfile('games/thornkeep/'..file))
  thread=coroutine.create(run)
  assert(coroutine.resume(thread,...))
end} end}
package.loaded['love.sound']=true
local effect
love.audio={newSource=function(d) return source(d.name) end,newQueueableSource=newRow,isEffectsSupported=function() return true end,setEffect=function(_,t) effect=t end}
-- The thread of this stand-in does not build the sounds again.
local loop=S.loop
S.effect,S.loop=function(name) return data(name) end,function(name) return data('loop '..name) end
-- Start a new copy of the module. room is the number of bytes for its sounds.
local A,ask,got
local function start(room)
  package.loaded.audio=nil
  for i=#queues,1,-1 do queues[i]=nil end
  A=require 'audio'
  A.room=room
  used,peak,jobs=0,0,{}
  A.start()
  ask,got=queues[1],queues[2]
end
-- The thread takes one job.
local function work()
  if ask:getCount()==0 then return end
  budget=1
  local ok,e=coroutine.resume(thread)
  if not ok then error(debug.traceback(thread,e)) end
end
local GAME=require('audio').room
-- The sounds of all packs together can be larger than the room in the game. Here each sound fits.
local ALL=2^30
start(ALL)
local waiting=ask:getCount()
check('a voice waits behind a sound of the game',waiting<#names)
for _=1,waiting do work() A.collect() end
for _,job in ipairs(jobs) do check('%s comes too early',not (S.specs[job] and S.specs[job].family),job) end
-- A voice that the game needs now comes before the others.
A.collect()
check('%d jobs wait for the thread',ask:getCount()<=1,ask:getCount())
check('a voice plays before it is ready',not A.play('dragon_call'))
work()
local at=#jobs
for _=1,4 do A.collect() work() end
for i=at+1,at+4 do check('the thread builds %s and not a dragon',jobs[i] and jobs[i]:find('^dragon_'),tostring(jobs[i])) end
for _=1,#names*2 do A.collect() work() end
check('the thread built %d of %d sounds',#jobs==#names+3 and released==#jobs*2,#jobs,#names+3)
-- One family plays three sounds at once. A death takes the place of the oldest sound.
local function call(name) clock=clock+.05 return A.play(name,1,1,0,{}) end
clock=100
check('three wolves call',call('wolf_call') and call('wolf_call') and call('wolf_blow'))
check('a fourth wolf waits',not call('wolf_call') and not call('wolf_hurt'))
check('another family is free',call('bear_call'))
check('a death comes first',call('wolf_fall') and not call('wolf_call'))
clock=110
check('the wolves are free again',call('wolf_call') and call('wolf_call') and call('wolf_call') and not call('wolf_call'))
check('two equal sounds in one moment',A.play('bear_blow',1,1) and not A.play('bear_blow',1,1))
-- A creature has one throat. Its death breaks off its howl, and the howl of another wolf goes on.
-- The name of a sound without the number of its version.
local function plain(name) return (name:gsub('~%d+$','')) end
local function now(name) local n=0 for _,s in ipairs(made) do if plain(s.name)==name and s:isPlaying() then n=n+1 end end return n end
clock=120
local one,two={},{}
A.play('wolf_call',1,1,0,one) clock=clock+.1 A.play('wolf_call',1,1,0,two) clock=clock+.1 A.play('step_paw',1,1,0,one)
check('two wolves howl',now('wolf_call')==2)
clock=clock+.05 A.play('step_giant',1,1,0,one) check('the feet of one body',now('step_paw')==1 and now('step_giant')==1)
A.play('wolf_fall',1,1,0,one) check('one wolf still howls',now('wolf_call')==1 and now('wolf_fall')==1)
A.volume=0 clock=130 check('silence',not A.play('bear_call',1,1))
A.stop() A.collect() check('a stop ends the work',ask:pop()=='stop')
-- The hero's own sounds come first. The paws of a crowd do not take the place of another kind of foot, and one mark does not silence another.
start(ALL) for _=1,#names*3 do A.collect() work() end
clock=200
local function foot(name,owner) clock=clock+.05 return A.play(name,1,.1,0,owner) end
check('three paws sound',foot('step_paw',{}) and foot('step_paw',{}) and foot('step_paw',{}) and not foot('step_paw',{}))
check('the feet of a dragon sound between paws',foot('step_giant',{}))
check('the hero hears his own mount',foot('step_paw'))
check('each kind of mark sounds',foot('mark_fire',{}) and foot('mark_fire',{}) and foot('mark_fire',{}) and not foot('mark_fire',{}) and foot('mark_slam',{}))
-- The hero knows his cave: each sound of the realm has an echo, the windows have none, and water falls only in a wet cave.
local function sound(name) for i=#made,1,-1 do if not made[i].gone and plain(made[i].name)==name and made[i]:isPlaying() then return made[i] end end end
local function wait(seconds,f) for _=1,seconds*60 do clock=clock+1/60 f(1/60) end end
clock=300 A.updateCave(1/60,0) A.play('chop') check('no echo above the ground',not effect and not sound('chop').echo)
local fell=0 local function wet() fell=fell+1 return true end
wait(40,function(dt) A.updateCave(dt,1,wet) end)
check('%d drops fall in 40 seconds',fell>=4 and fell<=20,fell) check('the far wind blows',sound('loop cave') and sound('loop cave').volume>.02)
clock=clock+3 A.play('chop') A.play('select') check('an echo in the cave',effect and effect.type=='reverb' and sound('chop').echo=='cave' and not sound('select').echo)
wait(4,function(dt) A.updateCave(dt,0) end) check('the wind of the cave ends',not effect and not sound('loop cave'))
clock=clock+3 A.play('chop') check('the echo ends',not sound('chop').echo)
-- The music. The thread plays the real pieces here, and a spy writes down each note that it starts.
local Band=require 'band'
local struck={}
local player=Band.player
Band.player=function()
  local p=player()
  function p:strike(q,wait,sps,up,...) struck[#struck+1]={as=q.as,up=up,sps=sps,name=self.name,t=clock} return getmetatable(p).strike(p,q,wait,sps,up,...) end
  return p
end
local place={region=101,tune=nil,land=1}
local zero=setmetatable({},{__index=function() return 0 end})
package.loaded.world={floor=zero,terrain=zero,build=zero,def=function() end,region=setmetatable({},{__index=function() return place.region end}),at=function(x,y) return math.floor(y)*768+math.floor(x) end,tune=function() return place.tune end,land=function() return place.land end}
local lord={def={lord=1},hp=100,max=100}
local G={hero={x=1,y=1,gear={}},boss=lord,time=0,clock=720,weather={show='clear'}}
local title=true
local function music(seconds,step)
  step=step or 1/60
  for _=1,seconds/step do
    clock=clock+step
    A.updateMusic(step,not title and G or nil,lord.target~=nil and not lord.dead)
    while ask:getCount()>0 do work() end
    for _=1,3 do A.collect() end
  end
end
-- Count the notes of an instrument in a time, and return the pitch and the tempo of the last one, its piece and the loudest volume.
local function rings(as,seconds)
  local from,part=#struck,#heard
  music(seconds)
  local n,up,sps,name,loud=0,0,0,nil,0
  for i=from+1,#struck do local q=struck[i] name=q.name if q.as==as then n,up,sps=n+1,q.up,q.sps end end
  for i=part+1,#heard do loud=max(loud,heard[i].v) end
  return n,up,sps,name,loud
end
local function piece() return struck[#struck] and struck[#struck].name end
start(ALL)
for _=1,#names*3 do A.collect() work() end
heard,gaps={},0
local from=clock
music(20)
check('the title starts after %.2f s',heard[1] and heard[1].t-from<.8 and piece()=='title',heard[1] and heard[1].t-from or 99)
check('%d gaps in the title',gaps==0,gaps)
title=false music(6) check('the town plays %s',piece()=='town',piece())
-- A slow frame makes no gap, and a walk along a border changes nothing.
clock=clock+.7 music(2) check('%d gaps after a slow frame',gaps==0,gaps)
place.region=1 for _=1,6 do place.region=place.region==1 and 101 or 1 music(1.2) end check('a walk along a border changes the town into %s',piece()=='town',piece())
place.region=1 music(7) check('the vale plays %s',piece()=='vale',piece())
place.region=106 music(7) check('the village plays %s',piece()=='town_green',piece())
place.region=101 music(7)
-- The tune of a lord starts when he has seen the hero. It rises in his last phase, and it ends softly after his death.
A.warm() music(1) check('no drums before the lord sees the hero',rings('kettle',6)==0)
lord.target=G.hero
local n,up,sps,name,loud=rings('kettle',10) check('%d drums of %s in 10 seconds',n>=25 and name=='boss',n,tostring(name)) check('the tone of the first phase',up==0)
music(2)
n=rings('kettle',8)
lord.hp=20 music(4) local n2,up2,sps2,_,loud2=rings('kettle',8) check('the last phase: %d and %d drums, %d half tones',n2>n*1.3 and loud2>=loud and up2==2 and sps2>sps*1.1,n,n2,up2)
lord.dead=true music(1) local n3=rings('kettle',1.5) local n4,_,sps3,_,loud4=rings('bass',1.5)
check('%d drums sound after the fight',n3==0,n3) check('the end is soft: %d notes, %.3f',n4>0 and loud4<loud*.6 and sps3<sps2*.9,n4,loud4)
music(8) n=rings('kettle',8) check('the tune of the town comes back',n==0 and rings('lute',8)>0 and piece()=='town')
-- A lord who sees the hero again in the first seconds goes on with his tune.
lord.dead,lord.hp=nil,100 music(3) lord.target=nil music(2) lord.target=G.hero check('the drums come back',rings('kettle',3)>5)
lord.hp=20 music(3) local _,high=rings('kettle',3) G.boss={def={boss={}},hp=100,max=100,target=G.hero} music(3) local _,tone=rings('kettle',3)
check('another lord starts with his first phase: %d and %d',high==2 and tone==0,high,tone)
G.boss=nil lord={} music(9) check('the town plays after the fight',piece()=='town')
-- A pack can hold the breath of the world. The music stops and goes on at the same place.
gaps=0 G.time,G.hush=0,1 music(3) local silent=#heard music(2) check('the music goes on in the silence',#heard==silent)
G.hush=nil music(3) check('the music comes back',#heard>silent+10 and gaps==0)
-- After its end, a piece rests, and then it plays again.
local seen=0 for _=1,30 do music(8,1/20) if gaps>0 and seen==0 then seen=clock end end
check('the town ends and starts again',gaps>=1 and piece()=='town' and #heard>silent+400)
A.music=0 music(1) silent=#heard music(3) check('no music',#heard==silent)
A.music=.55 music(3) check('the music comes back after the change of the volume',#heard>silent+10)
local Places,X=require 'places',nil
for _,list in ipairs{Places.towns,Places.regions,Places.dungeons} do for id,v in pairs(list) do
  if v.tune then check('%s has no piece %s',Band.themes[v.tune],tostring(v.name),v.tune) end
  for _,l in ipairs(v.levels or {}) do if l.tune then check('%s has no piece %s',Band.themes[l.tune],tostring(v.name),l.tune) end end
  if list==Places.regions and not v.tune then check('the land %s has no piece',Band.themes[A.land(v.like or id)],tostring(v.name)) end
end end
-- The everyday sounds. A step fits the ground, armour moves with it, and no version comes twice in a row.
A.music=0 music(1)
local ground,D=package.loaded.world,require 'defs'
local tiles={floor=0,terrain=D.t.grass}
for name in pairs(tiles) do ground[name]=setmetatable({},{__index=function() return tiles[name] end}) end
local function walked(name,owner)
  local from=clock
  for _=1,40 do clock=clock+.05 A.collect() work() end
  for _,q in ipairs(made) do q.over=0 end
  A.play(name,1,nil,0,owner)
  for _=1,20 do clock=clock+1/60 A.collect() work() end
  local q={} for _,m in ipairs(made) do if m.over>from then q[#q+1]=plain(m.name) q[plain(m.name)]=m.name end end
  return q
end
local hero=G.hero
for floor,want in pairs{planks='foot_wood',flag='foot_stone',carpet='foot_soft',loomrose3='foot_soft',ringfloor='foot_stone'} do tiles.floor=D.f[floor] check('a step on %s',walked('step')[want],floor) end
tiles.floor=0
for land,want in pairs{grass='step',snow='foot_snow',sand='foot_sand',forest='foot_leaf',mud='foot_mud',cobble='foot_stone'} do tiles.terrain=D.t[land] check('a step on %s',walked('step')[want],land) end
tiles.terrain=D.t.cobble check('a hoof on stone',walked('hoof')['hoof_stone']) tiles.terrain=D.t.grass check('a hoof on grass',walked('hoof')['hoof'])
check('no armour sounds without armour',#walked('step')==1)
for id,want in pairs{plate='gear_plate',chainmail='gear_mail'} do hero.gear.body={id=id} check('the steps in %s',walked('step')[want],id) end
check('another body wears no armour of the hero',#walked('step',{x=2,y=2})==1)
walked('equip')
for _,q in ipairs{{'body','robe','equip'},{'body','leather','equip_leather'},{'body','plate','equip_metal'},{'weapon','longsword','equip_blade'},{'weapon','bow','equip_wood'},{'shield','buckler','equip_wood'},{'shield','kite','equip_metal'}} do
  hero.gear[q[1]]={id=q[2]} check('the sound of %s',walked('equip')[q[3]],q[2])
end
hero.gear={}
local before,same=nil,0
for _=1,40 do local now=walked('step')['step'] if now==before then same=same+1 end before=now end
check('a step comes twice in a row %d times',same==0,same)
for name in pairs(S.foley.specs) do check('no sound %s',walked(name)[name] or name=='step' or name=='equip',name) end
-- A sound that is not in the memory plays a moment after the deed, and not when it is late.
start(1000*1024) for _=1,200 do A.collect() work() end check('the anvil is not in the memory',now('anvil')==0) check('a sound comes in time',walked('anvil')['anvil'])
start(1000*1024) for _=1,200 do A.collect() work() end A.play('anvil') clock=clock+1 for _=1,9 do A.collect() work() end check('a late sound stays silent',now('anvil')==0)
-- The blows fit the body.
local Foley=S.foley
local function blow(id,o,weapon) local X=require 'data' local c=X.creatures[id] return Foley.blow({def=c,look=require 'cast'[c.look]},o or {},weapon and X.items[weapon]) end
for _,q in ipairs{{'wolf','hit_cut','longsword'},{'wolf','hit','warhammer'},{'wolf','hit_arrow','bow'},{'skeleton','hit_bone','longsword'},{'golem','hit_stone','warhammer'},{'pale_knight','hit_plate','axe'},{'draugr','hit_mail','axe'},{'slime','hit_slime','dagger'},{'treant','hit_wood','axe'},{'spider','hit_shell','axe'},{'wraith','hit_mist','axe'}} do
  local s=blow(q[1],nil,q[3]) check('a blow with %s on %s sounds like %s',s==q[2],q[3],q[1],s)
end
check('the spells hit',blow('wolf',{magic=true,fire=5})=='hit_fire' and blow('golem',{magic=true,cold=4})=='hit_ice' and blow('wolf',{magic=true})=='hit_spark')
for _,list in ipairs{Foley.ground,Foley.hoof,Foley.swing,Foley.body,Foley.cast} do for key,name in pairs(list) do check('%s has no sound %s',S.specs[name],key,name) end end
-- The order of the loudness: the ground, the air, the body, and then the large sounds.
local function mean(...) local s,n=0,0 for _,name in ipairs{...} do s,n=s+all[name].ear,n+1 end return s/n end
local feet,air,body=mean('step','foot_stone','foot_wood','foot_snow'),mean('swing','stab','heavy'),mean('hit','hit_cut','hit_plate','block')
check('steps %.1f, weapons %.1f, blows %.1f dB',feet+6<air and air+1.5<body and body+1<all.boom.ear and body<all.thunder.ear,feet,air,body)
-- The life around the hero. The map of this test has one ground, and a few things near the hero.
start(ALL) for _=1,#names*3 do A.collect() work() end
local Places,things,houses=require 'places',{},{}
ground.def=function(i) return things[i] end
ground.build=setmetatable({},{__index=function(_,i) return houses[i] or 0 end})
hero.x,hero.y,G.weather,G.boss,place.region=100.5,100.5,{show='clear'},nil,1
-- Stay at one place for some seconds. Return how many times each sound started, and the volume and the side of each loop at the end.
local function stay(seconds,hour,o)
  o=o or {}
  G.clock,tiles.terrain,tiles.floor,place.region,G.weather.show,G.hush=hour*60,D.t[o.on or 'grass'],0,o.region or 1,o.sky or 'clear',o.hush and G.time+1e5 or nil
  hero.shade=o.shade
  for i in pairs(things) do things[i]=nil end
  for i in pairs(houses) do houses[i]=nil end
  for _,q in ipairs(o.things or {}) do things[ground.at(hero.x+q[2],hero.y+q[3])]=D.things[q[1]] end
  if o.house then for y=-3,3 do for x=-3,3 do houses[ground.at(hero.x+x,hero.y+y)]=o.house end end end
  local real,count=A.play,{}
  -- The first 12 seconds belong to the last place: a phrase ends, and a loop fades.
  local from=clock+12
  A.play=function(name,...) if name~='door' and clock>from then count[name]=(count[name] or 0)+1 end return real(name,...) end
  for _=1,(seconds+12)*20 do
    clock=clock+.05
    if not o.window then G.time=G.time+.05 end
    A.updateMusic(.05,G,o.fight or false)
    while ask:getCount()>0 do work() end
    A.collect()
  end
  A.play=real
  for _,kind in ipairs{'fire','surf','brook','crickets','tavern'} do local q=sound('loop '..kind) if q then count[kind],count[kind..'X']=q.volume,q.side end end
  return count
end
local forest={} for x=-6,6,2 do for y=-6,6,3 do if x~=0 or y~=0 then forest[#forest+1]={'oak',x,y} end end end
local songs={'robin','finch','wren','thrush','dove','cuckoo','crow','gull'}
local function total(c,list) local n=0 for _,name in ipairs(list) do n=n+(c[name] or 0) end return n end
local function loops(c) return (c.fire and 1 or 0)+(c.surf and 1 or 0)+(c.brook and 1 or 0)+(c.crickets and 1 or 0)+(c.tavern and 1 or 0) end
local c=stay(300,10) check('%d birds sing in a meadow by day',total(c,songs)>30 and total(c,songs)<200 and not c.crow and not c.gull and not c.owl and loops(c)==0,total(c,songs))
local many=total(c,songs)
c=stay(300,6) check('%d and %d birds sing in the morning and by day',total(c,songs)>many,total(c,songs),many)
c=stay(300,23,{things=forest}) check('the night of a forest has %d owls and %d birds',(c.owl or 0)>=5 and total(c,songs)==0 and (c.crickets or 0)>.05,c.owl or 0,total(c,songs))
c=stay(300,23,{sky='rain'}) check('a night with rain',loops(c)==0 and not c.owl)
c=stay(120,10,{sky='rain'}) check('a day with rain',total(c,songs)==0)
c=stay(200,23,{on='snow',things=forest}) check('no cricket sings in the snow',loops(c)==0)
c=stay(300,12,{on='ash'}) check('only crows live in the ash',(c.crow or 0)>5 and total(c,songs)==c.crow)
c=stay(300,22,{on='mud'}) check('frogs call from the mud',(c.frog or 0)>20)
c=stay(200,12,{on='water'}) check('waves and gulls at the sea',(c.surf or 0)>.1 and (c.gull or 0)>5)
c=stay(20,12,{things={{'campfire',2,0}}}) check('a fire crackles at the right side',(c.fire or 0)>.1 and c.fireX>.2)
c=stay(20,12,{things={{'campfire',-6,0}}}) check('a far fire at the left side is quiet',(c.fire or 1)<.1 and c.fireX<-.2)
c=stay(20,12,{things={{'fountain',0,-2}},region=101}) check('a fountain runs',(c.brook or 0)>.05)
c=stay(200,12,{things={{'forge',3,1}},region=101}) check('the smith works by day',(c.anvil or 0)>20)
c=stay(200,22,{things={{'forge',3,1}},region=101}) check('the smith sleeps at night',not c.anvil and (c.dog or 0)>=2)
c=stay(200,6,{region=101}) check('a cock crows in the morning',(c.cock or 0)>=2)
local inn for i,b in ipairs(Places.buildings) do if b.kind=='inn' then inn=inn or i end end
c=stay(100,21,{house=inn,region=101}) check('the guests of the inn talk',(c.tavern or 0)>.3 and (c.mug or 0)>3 and (c.laugh or 0)>2)
local loud=c.tavern
c=stay(100,11,{house=inn,region=101}) check('the inn is quieter by day',(c.tavern or 0)>.1 and c.tavern<loud*.8)
c=stay(60,21,{fight=true,things=forest}) check('the animals are silent in a fight',total(c,songs)+(c.owl or 0)+(c.frog or 0)==0)
c=stay(60,10,{window=true}) check('the animals wait behind a window',total(c,songs)==0)
for _,o in ipairs{{hush=true,things={{'campfire',1,0}}},{shade=true,things={{'campfire',1,0}}}} do c=stay(30,22,o) check('the world holds its breath',loops(c)==0 and total(c,songs)+(c.owl or 0)==0) end
local isle=Places.alvey c=stay(100,22,{region=isle.wood,things=forest}) check('the pack of the isle has its own birds',not c.owl and not c.crickets)
hero.y=700.5 c=stay(100,12,{on='water',things={{'brazier',2,0}}}) check('a cave has water and fire and no bird',c.brook and c.fire and not c.surf and total(c,songs)==0) hero.y=100.5
-- The loops go when the hero is far from their places.
stay(60,12) local left=0 for _,m in ipairs(made) do if m.name:find '^loop' and not m.gone and m.name~='loop rain' and m.name~='loop wind' and m.name~='loop cave' then left=left+1 end end
check('%d loops stay in the memory',left==0,left)
-- A frame makes no table and no text.
do
  local Life=require 'life'
  local quiet={play=function() return true end,hum=function() end}
  tiles.terrain=D.t.grass
  for _=1,600 do G.time=G.time+1/60 Life.update(1/60,G,false,quiet) end
  collectgarbage() collectgarbage 'stop'
  local from,t=collectgarbage 'count',os.clock()
  for _=1,6000 do G.time=G.time+1/60 Life.update(1/60,G,false,quiet) end
  local grown,ms=(collectgarbage 'count'-from)*1024/6000,(os.clock()-t)/6
  collectgarbage 'restart'
  check('the life around the hero leaves %.0f bytes in a frame',grown<40,grown)
  check('the life around the hero takes %.3f ms',ms<.05,ms)
  print(('The life around the hero leaves %.1f bytes and takes %.4f ms in a frame.'):format(grown,ms))
end
-- With little memory, the module holds the families that the game uses, and it builds the others again when a creature needs them.
local large,fixed=0,0
for _,name in ipairs(names) do large=max(large,all[name].bytes) if not S.specs[name].family then fixed=fixed+all[name].bytes end end
local room=fixed+3*size('loop rain')+600*1024
A.stop() start(room)
-- The thread is much faster than the frames here, so many sounds could wait for the module at once.
for _=1,#names*3 do A.collect() while ask:getCount()>0 do work() end end
check('the module takes %.0f of %.0f KB',used<=room+2*large and used>=room-large,used/1024,room/1024)
for _,o in ipairs{{house=inn,region=101,things={{'hearth',2,1}}},{things={{'fountain',2,0},{'campfire',-2,1}}},{on='water'}} do stay(6,22,o) check('the module and the loops take %.0f of %.0f KB',used<=room+2*large,used/1024,room/1024) end
stay(40,12)
local quiet=#jobs
for _=1,50 do A.collect() work() end
check('the thread builds sounds that nobody needs',#jobs==quiet)
local order={}
for id,f in pairs(S.families) do if f.size and f.call then order[#order+1]=id end end
table.sort(order)
for round=1,2 do for _,id in ipairs(order) do
  clock=clock+5
  local heard=A.play(id..'_call',1,1,0,{})
  for _=1,20 do A.collect() work() end
  clock=clock+.1
  check('the voice of %s is not ready again',heard or A.play(id..'_call',1,1,0,{}),id)
  for _,part in ipairs{'hurt','fall'} do clock=clock+.1 check('%s_%s is not ready',A.play(id..'_'..part,1,1,0,{}),id,part) end
end end
check('the module took %.0f of %.0f KB',peak<=room+2*large,peak/1024,room/1024)
-- Creatures of four kinds appear together. Their voices are ready before the first of them calls.
for _,id in ipairs{'wolf','bear','dead','horse'} do clock=clock+.001 A.near(id) end
A.near(false) A.near('a family without a sound')
for _=1,30 do A.collect() work() end
for _,id in ipairs{'wolf','bear','dead','horse'} do for _,part in ipairs{'call','hurt','blow','fall'} do clock=clock+3 check('%s_%s is late',A.play(id..'_'..part,1,1,0,{}),id,part) end end
quiet=#jobs
for _=1,50 do A.collect() work() end
check('the thread rests again',#jobs==quiet and used<=room+2*large)

-- The loops of the weather and of the caves take memory too. The voices share the rest, and no family can take too much of it.
for _,kind in ipairs{'rain','wind','cave','fire','surf','brook','crickets','tavern'} do
  local t=os.clock()
  local d=loop(kind)
  local n=d.n*2
  bytes,fixed,time=bytes+n,fixed+n,time+os.clock()-t
  -- The last number of a loop and its first one are neighbours. Their step must be as small as the other steps.
  local x,most,top,sum=d.data,0,0,0
  for i=1,d.n-1 do most,top,sum=max(most,math.abs(x[i]-x[i-1])),max(top,math.abs(x[i])),sum+x[i]*x[i] end
  local step=math.abs(x[0]-x[d.n-1])
  check('the loop %s has a gap of %d',step<=most*.6,kind,step)
  check('the loop %s has the peak %d',top<30200,kind,top)
  print(('loop %-9s %5.1f s %4.0f KB  peak %.2f  level %.1f dB'):format(kind,d.n/d.rate,n/1024,top/32768,10*math.log10(sum/d.n)-90.3))
end
check('the game can hold %.0f KB',(GAME+2*large)/1024<=MEMORY,(GAME+2*large)/1024)
check('the sounds without a family take %.0f KB',fixed<=GAME*.5,fixed/1024)
local families={}
for _,name in ipairs(names) do local id=S.specs[name].family if id then families[id]=(families[id] or 0)+all[name].bytes end end
for id,n in pairs(families) do check('the family %s takes %.0f KB',n<=FAMILY*1024,id,n/1024) end
check('the thread works for %.2f s',time<=TIME,time)
print(('With the loops: %.0f KB, %.2f of %d s. The game holds at most %.0f KB. %s'):format(bytes/1024,time,TIME,(GAME+2*large)/1024,failed==0 and 'All sounds keep the limits.' or failed..' checks failed.'))
os.exit(failed==0 and 0 or 1)
