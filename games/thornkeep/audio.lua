-- Play the sounds and choose the music. The game stores no audio files: soundthread.lua writes the sounds and plays the pieces of score.lua.
local synth,score,life=require 'synth',require 'score',require 'life'
-- room is the number of bytes for all sounds without the music. Two sounds more can be on their way.
local M={volume=.8,music=.55,room=2912*1024}
local floor,min,max,sqrt,abs=math.floor,math.min,math.max,math.sqrt,math.abs
local dry={move=true,select=true,deny=true,coin=true,equip=true,equip_leather=true,equip_metal=true,equip_blade=true,equip_wood=true,rank=true,triumph=true}  -- The sounds of the windows and of the good news.
local specs,takes,foley=synth.specs,synth.takes,synth.foley
local sounds,last,air={},{},{}
local ask,got,tune
local decks={}             -- The two players of the music. One fades while the other one starts.
local kin={}               -- The names in each family, how many are ready, their bytes, the time of the last use, and whether the game waits for it.
local later={}             -- The names of the voices that the thread has not built yet. The next one is at the end.
local held=0               -- The bytes of all sounds.
local groups={}            -- The sounds that play now, for each voice, and for each sound of feet, wings, blades and marks.
local throat=setmetatable({},{__mode='kv'})  -- The creature that a sound comes from.
local MOST=3               -- One group plays at most this many sounds at once.
local own                  -- The family of the hero. It never makes room for another one.
local wet=setmetatable({},{__mode='k'})  -- The sources with the echo of a cave.
local below=false          -- True while the hero is in a cave.
local due={}               -- The sounds that the game asked for before the thread had built them, with their time and their numbers.
local realm                -- The game, for the ground below a step.
function M.start()
  if not love.audio or not love.thread then return end
  local new=love.thread.newChannel
  ask,got,tune=new(),new(),new()
  for i=1,2 do decks[i]={line=new(),asked=0,got=0,level=0,more='more '..i,number=i} end
  love.thread.newThread('soundthread.lua'):start(ask,got,tune,decks[1].line,decks[2].line)
  local core={}
  for k,v in pairs(specs) do
    if v.family then
      local f=kin[v.family]
      if not f then f={ready=0,bytes=0,at=0,wait=false} kin[v.family]=f end
      f[#f+1],later[#later+1]=k,k
    else core[#core+1]=k end
  end
  table.sort(core)
  for _,k in ipairs(core) do ask:push(k) end
  ask:push('loop rain') ask:push('loop wind') ask:push('loop cave')
  table.sort(later)
end
function M.stop() if ask then tune:clear() ask:clear() ask:push('stop') ask=nil end end
-- Make room for the family new. The family that was not in use for the longest time goes. The thread builds it again when the game needs it.
local function drop(new)
  local old
  for id,f in pairs(kin) do if f.bytes>0 and id~=new and id~=own and (not old or f.at<kin[old].at) then old=id end end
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
local LATE=.35             -- A sound that comes later than this many seconds after its deed does not play.
-- Store a sound that the thread sends.
local function keep(job,data)
  local src,bytes=love.audio.newSource(data),data:getSize()
  data:release()           -- The source has a copy.
  held=held+bytes
  if job:sub(1,5)=='loop ' then src:setLooping(true) src:setRelative(true) air[job:sub(6)]={src=src,at=0,side=0,idle=0,bytes=bytes} return end
  sounds[job]={src}
  local f=kin[specs[job].family]
  if f then f.bytes,f.ready=f.bytes+bytes,f.ready+1 if f.ready==#f then f.wait=false end end
  -- The thread needs a few frames for a sound, so the first one still comes in time.
  local q=due[job]
  if q then due[job]=nil if love.timer.getTime()-q.t<LATE then M.play(job,q.volume,q.pitch,q.side,q.owner) end end
end
-- Collect at most one finished sound in each frame.
function M.collect()
  if not ask then return end
  if got:getCount()>1 then keep(got:pop(),got:pop()) end
  -- The thread builds the voices in its free time, so the first sounds of the game do not wait for them.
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
-- The hero uses this family from now on.
function M.hold(family) own=family M.near(family) end
-- The ground --------------------------------------------------------------------
-- The sound of a step on each floor and each terrain. A floor of a pack that is not in foley.lua is stone.
local floors,terrains,World
local function map()
  World,floors,terrains=require 'world',{},{}
  local D=require 'defs'
  for name,i in pairs(D.f) do floors[i]=foley.ground[name:gsub('%d+$','')] or 'foot_stone' end
  for name,i in pairs(D.t) do terrains[i]=foley.ground[name] end
end
local function ground(b)
  local i=World.at(b.x,b.y)
  local f=World.floor[i]
  return f>0 and floors[f] or terrains[World.terrain[i]] or 'step'
end
-- The gear of the hero as the game saw it last. It tells which piece he puts on or takes off.
local gear={}
local function piece(h)
  local X=require 'data'
  local found
  for _,slot in ipairs(X.slots) do
    local it=h.gear[slot.id]
    local id=it and it.id
    if gear[slot.id]~=id then found=id or gear[slot.id] gear[slot.id]=id end
  end
  return found and X.items[found]
end
-- A door opens when the hero comes to its tile.
local tile
local function doors(h)
  local i=World.at(h.x,h.y)
  if i==tile then return end
  tile=i
  local d=World.def(i)
  if d and d.door and not h.wings and not h.shade then M.play 'door' end
end
-- Choose the version of a sound that fits the ground or the piece of gear.
local function fit(name,volume,owner)
  local h=realm and realm.hero
  if name=='equip' then
    local d=h and piece(h)
    return d and foley.gear(d) or name,volume
  end
  local b=owner and owner.x and owner or h
  if not b then return name,volume end
  local on=ground(b)
  if name=='hoof' then return foley.hoof[on] or name,volume end
  if b==h then
    -- The armour moves with each step, and a hero who hides walks softly.
    local d=h.gear.body and require 'data'.items[h.gear.body.id]
    if h.sneak then volume=(volume or 1)*.4 end
    if foley.mailed(d) then M.play(d.id:find 'plate' and 'gear_plate' or 'gear_mail',volume) end
  end
  return on,volume
end
-- side is the place of the sound. At -.5 and .5 only one speaker plays. owner is the creature that makes the sound.
-- Return true when the sound plays.
function M.play(name,volume,pitch,side,owner)
  if not ask or M.volume<=0 then return false end
  if name=='step' or name=='hoof' or name=='equip' then name,volume=fit(name,volume,owner) end
  local s,spec=sounds[name],specs[name]
  local t=love.timer.getTime()
  if not s then
    if not spec then return false end
    M.near(spec.family)
    -- A voice waits for the next cry. Each other sound plays when the thread has built it.
    if not spec.family or synth.families[spec.family].size then return false end
    due[name]={t=t,volume=volume,pitch=pitch,side=side,owner=owner}
    return true
  end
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
  -- Take another version than the last time.
  local list=takes[name]
  if list then
    local n=love.math.random(#list)
    if n==list.last then n=n%#list+1 end
    list.last=n
    s=sounds[list[n]] or s
  end
  local src
  for i=1,#s do if not s[i]:isPlaying() then src=s[i] break end end
  if not src then if #s<3 then src=s[1]:clone() s[#s+1]=src else src=s[1] src:stop() end end
  src:setVolume(min(1,(volume or 1)*M.volume))
  src:setPitch(pitch or .94+love.math.random()*.12)
  side=side or 0
  src:setRelative(true)
  src:setPosition(side,0,-sqrt(1-side*side))
  -- A sound in a cave has an echo. The sounds of the windows have none.
  local echo=below and not dry[name]
  if echo~=(wet[src] or false) then wet[src]=echo or nil src:setEffect('cave',echo) end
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
-- The loops of the life around the hero. The thread builds such a loop when the hero comes near its place, and it goes after REST silent seconds.
local REST=20
local asked={}
function M.hum(kind,goal,side,dt)
  local a=air[kind]
  if not a then
    if goal>.01 and ask and M.volume>0 and not asked[kind] then
      -- A loop takes up to 110 KB, so the sounds that nobody uses make room first.
      while held>=M.room-112640 and drop() do end
      asked[kind]=true ask:push('loop '..kind)
    end
    return
  end
  blow(a,goal,dt)
  if a.at>0 or goal>0 then
    a.idle=0
    -- Small changes of the side need no work.
    if abs(side-a.side)>.05 then a.side=side a.src:setPosition(side,0,-sqrt(1-side*side)) end
  else
    a.idle=a.idle+dt
    if a.idle>REST then a.src:release() held=held-a.bytes air[kind],asked[kind]=nil,nil end
  end
end
function M.updateAir(dt,rain,wind) blow(air.rain,rain,dt) blow(air.wind,wind,dt) end
-- The cave: an echo for each sound of the realm, a far wind that swells and falls, and a drop of water after 2 to 9 seconds.
-- The mixer of OpenAL makes the echo in a thread of its own, so no frame waits for it. A device without effects has no echo.
local stone={type='reverb',gain=.34,highgain=.62,density=.9,diffusion=.72,decaytime=2.1,decayhighratio=.42,earlygain=.5,earlydelay=.04,lategain=1.1,latedelay=.055,airabsorption=.99}
local dripT,gust=4,0
-- share is 0 above the ground. damp tells if water can fall here, because a cave with lava is dry.
function M.updateCave(dt,share,damp)
  local deep=share>0
  if deep~=below then
    below=deep
    -- The effect is new each time, so each source connects to it again.
    if deep then wet=setmetatable({},{__mode='k'}) M.near('cave') dripT=2+love.math.random()*4 end
    if love.audio.isEffectsSupported() then love.audio.setEffect('cave',deep and stone or false) end
  end
  gust=gust+dt
  blow(air.cave,deep and share*(.12+.05*math.sin(gust*.31)+.04*math.sin(gust*.83)) or 0,dt)
  if not deep then return end
  dripT=dripT-dt
  if dripT>0 then return end
  dripT=2+love.math.random()*7
  if damp() then M.play(love.math.random()<.7 and 'cave_drip' or 'cave_plop',share*(.35+.65*love.math.random()),.75+.6*love.math.random(),love.math.random()*.8-.4) end
end

-- Music --------------------------------------------------------------------
-- The thread plays a piece in parts of 93 ms, and the game puts them in a row behind each other. So the time between two notes is exact,
-- and a slow frame does not change it. When the hero comes to another land, the old piece fades and the other player starts the new one.
local themes,lands,towns=score.themes,score.lands,score.towns
function M.land(n) return lands[n] or 'sea' end
local LEAD,FIRST=12,4        -- The parts that wait in the row, and how many must be there before a piece starts.
local LEAVE=4.5              -- The seconds of the end after the fight with a lord.
local HOLD=2.5               -- A new land must last this long before its piece starts, because a hero can walk along a border.
local deck                   -- The player that sounds.
local song,goal,wait=nil,nil,0        -- The piece that plays, the piece that must come, and the seconds until then.
local court,chief,fierce,leave=false,nil,false,0  -- chief is the lord of the tune, and fierce is true in his last phase.
local rounds={}              -- How many times the game played each piece.
local quiet=1                -- It falls to 0 while a pack holds the breath of the world.
local function order(text) tune:push(text) ask:push('tune') end
local function free(d) return not d.name and d.asked==d.got end
local function silence(d) if d.src then d.src:stop() end d.name,d.level,d.fade=nil,0,nil end
local function play(d,name,back)
  local round=rounds[name] or 0
  rounds[name]=round+1
  if not d.src then d.src=love.audio.newQueueableSource(22050,16,2,LEAD+2) end
  d.name,d.over,d.rest,d.fade,d.level=name,false,nil,nil,1
  order('play '..d.number..' '..name..' '..round%3 ..' '..(back and 1 or 0))
end
-- Move the parts from the thread into the row, and ask for the next ones.
local function serve(d,volume)
  while d.asked>d.got do
    local data=d.line:pop()
    if not data then break end
    d.got=d.got+1
    if data=='end' then d.over=true
    else
      if d.name then d.src:queue(data) end
      data:release()
    end
  end
  if not d.name then return end
  local src=d.src
  if d.volume~=volume then d.volume=volume src:setVolume(volume) end
  local held=LEAD+2-src:getFreeBufferCount()
  if quiet<=0 then if src:isPlaying() then src:pause() end
  elseif not src:isPlaying() then
    if held>=FIRST or held>0 and d.over then src:play()
    elseif d.over then d.rest=d.rest or 0 end
  end
  if not d.over then for _=held+d.asked-d.got,LEAD-1 do d.asked=d.asked+1 order(d.more) end end
end
-- Return the lord or the boss that fights near the hero, and true for his last phase.
local function ruler(G)
  local m=G.boss
  if not m or m.dead or not m.target then return end
  local marks=m.def.phases
  if marks then return m,(m.phase or 1)>#marks end
  return m,m.hp<m.max/3
end
-- Prepare a tune before the fight, so that its first bar starts at once.
local warmed={}
function M.warm(name)
  if not themes[name] then name='boss' end
  if not ask or M.music<=0 or warmed[name] then return end
  warmed[name]=true
  order('warm  '..name)
end
-- Return the name of the piece for the place of the hero.
local function here(G)
  local h=G.hero
  local at=World.at(h.x,h.y)
  local r,own=World.region[at],World.tune(h.x,h.y)
  if own and themes[own] then return own end
  if r>200 then return 'deep' end
  if r>100 then
    local house=World.build[at]
    house=house>0 and not h.wings and require('places').buildings[house]
    return house and house.kind=='inn' and 'tavern' or towns[r-100] or 'town'
  end
  return M.land(World.land(h.x,h.y))
end
function M.updateMusic(dt,G,busy)
  if not ask then return end
  realm=G and G.hero and G
  life.update(dt,realm,busy,M)
  if realm then if not World then map() end doors(G.hero) end
  if M.music<=0 then
    if song then song,goal,court,chief,deck=nil,nil,false,nil,nil for i=1,2 do silence(decks[i]) end end
    for i=1,2 do serve(decks[i],0) end
    return
  end
  local name,lord,last='title'
  if G and G.hero then
    if not G.hero.shade then lord,last=ruler(G) end
    name=G.hero.shade and 'shade' or lord and (themes[lord.def.tune] and lord.def.tune or 'boss') or busy and 'battle' or here(G)
  end
  local hush=G and (G.hush or 0)>(G.time or 0)
  quiet=hush and max(0,quiet-dt*2.5) or min(1,quiet+dt*1.5)
  if court then
    -- The lord is dead or far away. When he comes back in this time, his tune goes on.
    if lord then
      if leave>0 then order('part '..deck.number..' 0') end
      leave=0
    else
      if leave==0 and deck then order('part '..deck.number..' 1') end
      leave=leave+dt
      if leave<LEAVE then name=song end
    end
    -- Another lord starts with his own first phase.
    local rage=fierce or last or false
    if lord and lord~=chief then chief,rage=lord,last or false end
    if rage~=fierce and deck and name==song then fierce=rage order('rage '..deck.number..(fierce and ' 1' or ' 0')) end
  end
  if name~=goal then
    -- A fight starts at once. Each other change waits, and the piece of the land goes on after a short visit.
    goal=name
    wait=(name=='battle' or lord or not song or court or song=='title' or name=='shade') and 0 or HOLD
  end
  if goal~=song then
    wait=wait-dt
    if wait<=0 then
      if deck and deck.name then
        local fight=themes[song].loop
        if not fight then order('keep '..deck.number..' '..song) end
        deck.fade=(goal=='battle' or lord) and 2.2 or fight and .7 or .55
        if court then deck.level=deck.level*(1-min(1,leave/LEAVE)) end
      end
      song,deck,court,chief,fierce,leave=goal,nil,lord~=nil,lord,false,0
      if song~='title' then M.warm('battle') end
    end
  end
  if song and not deck then
    -- The new piece needs a free player.
    for i=1,2 do if not deck and free(decks[i]) then
      deck=decks[i]
      play(deck,song,not themes[song].loop)
      if court and last then fierce=true order('rage '..deck.number..' 1') end
    end end
  end
  local soft=court and (1-min(1,leave/LEAVE))*(fierce and 1.12 or 1) or 1
  for i=1,2 do
    local d=decks[i]
    if d.fade then d.level=d.level-dt*d.fade if d.level<=0 then silence(d) end end
    serve(d,min(1,M.music*d.level*quiet*(d==deck and soft or 1)))
    -- After a piece comes the sound of the land alone, and then the piece again.
    if d.rest and d.name then
      d.rest=d.rest+dt
      if d.rest>=(themes[d.name].rest or 15) and d==deck and d.asked==d.got then local again=d.name d.name=nil play(d,again) end
    end
  end
end
return M
