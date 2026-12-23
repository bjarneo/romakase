-- Play the sounds and write the music. The game stores no audio files.
local synth=require 'synth'
-- room is the number of bytes for all sounds without the music. Two sounds more can be on their way.
local M={volume=.8,music=.55,room=2960*1024}
local floor,min,max,sqrt=math.floor,math.min,math.max,math.sqrt
local specs=synth.specs
local sounds,last,notes,air={},{},{},{}
local ask,got
local kin={}               -- The names in each family, how many are ready, their bytes, the time of the last use, and whether the game waits for it.
local later={}             -- The names of the voices that the thread has not built yet. The next one is at the end.
local held=0               -- The bytes of all sounds.
local groups={}            -- The sounds that play now, for each voice, and for each sound of feet, wings, blades and marks.
local throat=setmetatable({},{__mode='kv'})  -- The creature that a sound comes from.
local MOST=3               -- One group plays at most this many sounds at once.
function M.start()
  if not love.audio or not love.thread then return end
  ask,got=love.thread.newChannel(),love.thread.newChannel()
  love.thread.newThread([[
    if jit then jit.on() end
    require 'love.sound'
    local synth=require 'synth'
    local ask,got=...
    while true do
      local job=ask:demand()
      if job=='stop' then return end
      local kind,n=job:match('^note (%a+) (%-?%d+)$')
      got:push(job)
      local loop=job:match('^loop (%a+)$')
      local data=loop and synth.loop(loop) or kind and synth.note(kind,tonumber(n)) or synth.effect(job)
      got:push(data)
      data:release()
    end]]):start(ask,got)
  for k,v in pairs(specs) do
    if v.family then
      local f=kin[v.family]
      if not f then f={ready=0,bytes=0,at=0,wait=false} kin[v.family]=f end
      f[#f+1],later[#later+1]=k,k
    else ask:push(k) end
  end
  ask:push('loop rain') ask:push('loop wind')
  table.sort(later)
end
function M.stop() if ask then ask:clear() ask:push('stop') ask=nil end end
-- Make room for the family new. The family that was not in use for the longest time goes. The thread builds it again when the game needs it.
local function drop(new)
  local old
  for id,f in pairs(kin) do if f.bytes>0 and id~=new and (not old or f.at<kin[old].at) then old=id end end
  if not old then return false end
  groups[old]=nil
  for _,name in ipairs(kin[old]) do
    for _,src in ipairs(sounds[name] or {}) do src:stop() src:release() end
    if sounds[name] then sounds[name],groups[name]=nil,nil table.insert(later,1,name) end
  end
  local f=kin[old]
  held,f.bytes,f.ready,f.wait=held-f.bytes,0,0,false
  return true
end
-- Store a sound or a note that the thread sends.
local function keep(job,data)
  local src,bytes=love.audio.newSource(data),data:getSize()
  data:release()           -- The source has a copy.
  if job:sub(1,5)=='note ' then notes[job]=src return end
  held=held+bytes
  if job:sub(1,5)=='loop ' then src:setLooping(true) air[job:sub(6)]={src=src,at=0} return end
  sounds[job]={src}
  local f=kin[specs[job].family]
  if f then f.bytes,f.ready=f.bytes+bytes,f.ready+1 if f.ready==#f then f.wait=false end end
end
-- Collect at most one finished sound in each frame.
function M.collect()
  if not ask then return end
  if got:getCount()>1 then keep(got:pop(),got:pop()) end
  -- The thread builds the voices in its free time, so a note of the music does not wait for them.
  local top=later[#later]
  if top and ask:getCount()==0 and got:getCount()<2 then
    local id=specs[top].family
    while kin[id].wait and held>=M.room and drop(id) do end
    if held<M.room then ask:push(table.remove(later)) end
  end
end
-- The game needs a family soon. When it is not complete, the thread builds it next.
function M.near(family)
  local f=kin[family]
  if not f then return end
  f.at=love.timer.getTime()
  if f.ready==#f then return end
  for i=#later,1,-1 do
    local name=later[i]
    if specs[name].family==family then table.remove(later,i) later[#later+1]=name f.wait=true end
  end
end
-- side is the place of the sound. At -.5 and .5 only one speaker plays. owner is the creature that makes the sound.
-- Return true when the sound plays.
function M.play(name,volume,pitch,side,owner)
  if not ask or M.volume<=0 then return false end
  local s,spec=sounds[name],specs[name]
  if not s then if spec then M.near(spec.family) end return false end
  local t=love.timer.getTime()
  if last[name] and t-last[name]<.045 then return false end
  local g
  if spec.family then
    -- The cries of a family count together. Each kind of foot and mark counts alone, so paws do not silence a dragon.
    local voice=synth.families[spec.family].size
    local id=voice and spec.family or name
    g=groups[id]
    if not g then g={} groups[id]=g end
    for i=#g,1,-1 do
      -- A creature has one throat, so its new cry breaks off the last one.
      if voice and owner and throat[g[i]]==owner then g[i]:stop() end
      if not g[i]:isPlaying() then table.remove(g,i) end
    end
    if #g>=MOST then
      -- The player must hear a death and his own deeds, so they take the place of the oldest sound.
      if owner and spec.part~='fall' then return false end
      table.remove(g,1):stop()
    end
    -- A creature that calls soon needs its other sounds.
    M.near(spec.family)
  end
  last[name]=t
  local src
  for i=1,#s do if not s[i]:isPlaying() then src=s[i] break end end
  if not src then if #s<3 then src=s[1]:clone() s[#s+1]=src else src=s[1] src:stop() end end
  src:setVolume(min(1,(volume or 1)*M.volume))
  src:setPitch(pitch or .94+math.random()*.12)
  side=side or 0
  src:setRelative(true)
  src:setPosition(side,0,-sqrt(1-side*side))
  src:play()
  if g then g[#g+1]=src throat[src]=owner end
  return true
end

-- Bring the sound of the rain or the wind to a volume. The change takes a moment.
local function blow(a,goal,dt)
  if not a then return end
  goal=goal*M.volume
  if a.at==goal then return end
  a.at=a.at<goal and min(goal,a.at+dt*.25) or max(goal,a.at-dt*.4)
  a.src:setVolume(min(1,a.at))
  if a.at<=0 then a.src:stop() elseif not a.src:isPlaying() then a.src:play() end
end
function M.updateAir(dt,rain,wind) blow(air.rain,rain,dt) blow(air.wind,wind,dt) end

-- Music --------------------------------------------------------------------
-- Each land has a scale, a root, a tempo and voices. A seed writes the tune, so each land keeps its own.
local scales={major={0,2,4,7,9},dorian={0,2,3,5,7,9,10},minor={0,2,3,5,7,8,10},phrygian={0,1,3,5,7,8,10},lydian={0,2,4,6,7,9,11},mixo={0,2,4,5,7,9,10}}
local themes={
  town={'major',50,.27,'harp',11,{0,3,4,0,5,3,4,4}},vale={'dorian',50,.3,'flute',23,{0,3,0,4,5,3,4,0}},hills={'mixo',47,.28,'harp',37,{0,6,3,0,0,6,4,4}},fen={'phrygian',45,.4,'flute',41,{0,1,0,5,0,1,4,0}},
  frost={'lydian',52,.38,'bell',53,{0,1,0,4,5,1,4,0}},ash={'phrygian',43,.3,'horn',61,{0,0,1,0,5,1,0,4}},blight={'phrygian',41,.42,'bell',71,{0,1,0,0,5,1,4,1}},weald={'minor',48,.34,'flute',83,{0,5,3,4,0,5,6,4}},
  sand={'dorian',48,.27,'harp',97,{0,0,3,4,0,6,3,0}},sea={'major',52,.3,'flute',101,{0,3,4,3,0,5,3,4}},deep={'minor',38,.5,'bell',113,{0,0,5,0,3,0,4,0}},battle={'minor',45,.155,'horn',127,{0,0,5,6,0,3,4,4}},shade={'lydian',40,.6,'bell',131,{0,1,0,1,0,1,0,1}}
}
local lands={'vale','hills','fen','frost','ash','blight','weald','sand','sea','blight','sea','sea'}
require('more').each('music',themes,lands)
local keys={}
-- Ask the thread for a note the first time. The tune goes on without it until the note is ready.
local function ring(kind,n,vol)
  local k=keys[kind]
  if not k then k={} keys[kind]=k end
  local key=k[n]
  if not key then key='note '..kind..' '..n k[n]=key ask:push(key) return end
  local s=notes[key]
  if s then s:stop() s:setVolume(vol*M.music) s:play() end
end
local song,tune,step,wait,rest=nil,nil,0,0,0
local function write(t)
  -- Two motifs answer each other over eight bars of eight steps.
  local seed=t[5]
  local function r(n) seed=(seed*16807+11)%2147483647 return floor(seed/2147483647*n) end
  local scale=scales[t[1]]
  local out={}
  local a,b={},{}
  local at=2+r(3)
  for i=1,8 do at=max(0,min(9,at+r(5)-2)) a[i]=(i==1 or r(10)<6) and at or false end
  for i=1,8 do at=max(0,min(9,at+r(5)-2)) b[i]=(i==1 or r(10)<5) and at or false end
  for bar=0,7 do
    local m=(bar%4==1 or bar%4==3) and b or a
    for i=1,8 do local v=m[i] if v and bar>3 and i>4 then v=v+(r(3)-1) end out[bar*8+i]=v and max(0,v) or false end
  end
  t.scale,t.tune=scale,out
end
local function degree(t,d) local s=t.scale return t[2]+s[d%#s+1]+floor(d/#s)*12 end
function M.updateMusic(dt,G,busy)
  if not ask or M.music<=0 then return end
  local name='town'
  if G and G.hero then
    local h=G.hero
    local W=require 'world'
    local r,own=W.region[W.at(h.x,h.y)],W.tune(h.x,h.y)
    name=h.shade and 'shade' or busy and 'battle' or own and themes[own] and own or r>200 and 'deep' or r>100 and 'town' or lands[W.land(h.x,h.y)] or 'sea'
  end
  if name~=song then
    if song and wait>0 and name~='battle' then wait=wait-dt return end
    song=name tune=themes[name] step=0 wait=name=='battle' and 0 or .8 rest=0
    if not tune.tune then write(tune) end
  end
  wait=wait-dt
  if wait>0 then return end
  wait=max(-.05,wait)+tune[3]
  if rest>0 then rest=rest-1 return end
  local bar,i=floor(step/8)%8,step%8
  local root=tune[6][bar+1]
  if i==0 then ring('bass',degree(tune,root)-12,.34) elseif i==4 then ring('bass',degree(tune,root+(#tune.scale>5 and 4 or 3))-12,.22) end
  if song=='battle' and i%2==0 then ring('drum',i%4==0 and 38 or 45,.4) end
  local v=tune.tune[bar*8+i+1]
  if v then ring(tune[4],degree(tune,v+(song=='battle' and root or 0))+12,.22) end
  if song=='town' and i%2==1 then ring('harp',degree(tune,root+(i%4))+12,.07) end
  step=step+1
  -- Quiet lands leave a pause between verses.
  if step%128==0 and song~='battle' then rest=48 end
end
return M
