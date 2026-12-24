-- The extreme test: five acts, each one harder than the one before. The last act adds creatures until the picture is no longer smooth.
-- The numbers of the device lie on top of the picture, and a card with the results comes at the end. The title screen starts the test.
-- It plays in a realm of its own, and it never writes a save.
--   THORNKEEP_EXTREME      1 starts the test when the title screen has no more work, and ends the program after it
--   THORNKEEP_EXTREME_LOG  the file that gets the time of each frame and all numbers
-- A program can put the numbers of such a file into S.tape. The test then shows the same frames with the same numbers on another computer.
local ffi=require 'ffi'
local S={on=false}
local g,fs=love.graphics,love.filesystem
local floor,ceil,min,max,sin,cos,pi,sqrt=math.floor,math.ceil,math.min,math.max,math.sin,math.cos,math.pi,math.sqrt
local G,M,U,X,F,R,World,Stage,Probe
local LEAD=1.2             -- The first seconds of an act do not count. The new place needs its first pictures then.
local FULL,EDGE=480,.98    -- The most creatures of the last act, and the part of the full rate that still counts as smooth.
local SEED=7
local INTRO=4              -- The seconds of the card with the hardware.
local acts={}

-- The hero -------------------------------------------------------------------------------
-- No blow kills him, and he always has mana. He turns, strikes and casts.
local spells
local at,turn=0,0
local ways={{1,.5},{0,.5},{-1,.5},{-1,0},{-1,-.5},{0,-.5},{1,-.5},{1,0}}
local move={0,0}
local function cast(id)
  local h,s=G.hero,X.spell[id]
  h.spells[id],h.skills.sorcery,h.skills.focus=true,100,150
  for _,p in ipairs(s.parts) do local n=p[2]-G.count(p[1]) if n>0 then G.give(p[1],n) end end
  h.mana,h.casting,h.swingT,h.cool=h.maxMana,nil,nil,0
  G.cast(id)
end
-- The hero stays near the middle of the act, so that the numbers do not cover the fight.
local midX,midY=0,0
local function back()
  local h=G.hero
  local x,y=midX-h.x,midY-h.y
  local d=x*x+y*y
  if d<2.6 then return end
  d=sqrt(d) move[1],move[2]=(x-y)/d,(x+y)/d*.5
  return true
end
local function fight(t,pause)
  back()
  if t<at or G.hero.casting then return end
  turn,at=turn+1,t+(pause or .6)
  local w=ways[turn*3%8+1]
  move[1],move[2]=w[1],w[2]
  if turn%2==0 then cast(spells[turn/2%#spells+1]) else G.attack() end
end

-- The places -----------------------------------------------------------------------------------
local crowd=0
local function alone()
  for i=#G.mobs,1,-1 do G.drop(G.mobs[i]) G.mobs[i]=nil end
  G.bodies,G.shots,G.zones={},{},{}
  crowd=0
end
local function go(x,y,hour,weather)
  G.travel(x,y,true)
  midX,midY=G.hero.x,G.hero.y
  G.whereT=0 G.clock=hour*60 S.clock=G.clock
  local w=G.weather
  require 'sky'.load(w,{kind=weather,t=300,land=w.land}) w.t=1e9
end
-- Put a creature on the next free place around the hero. The places lie on a spiral.
local function put(id,o)
  local h=G.hero
  crowd=crowd+1
  local a,r=crowd*2.39996,1.5+.62*sqrt(crowd)
  local x,y=G.place(h.x+cos(a)*r,h.y+sin(a)*r)
  local c=X.creatures[id]
  local m=G.spawn(id,x,y,{alert=1e9,target=h,hp=1e6,max=1e6,angry=c.side~='foe' and c.side~='hunter' and h or nil})
  if o then for k,v in pairs(o) do m[k]=v end end
  return m
end
local function many(list) for _,q in ipairs(list) do for _=1,q[2] do put(q[1]) end end end
local FIELD={238,212}

acts[1]={name='Market day',text='A crowd in Rowanmere at noon',time=8,start=function()
  go(262,266,12,'clear') alone()
  local n=0
  for _,p in ipairs(World.places.people) do if p.town==1 and not p.on and n<20 then
    n=n+1
    local a=n*2.4
    local m=G.person(p)
    m.x,m.y=G.place(262+cos(a)*(1.6+n*.22),266+sin(a)*(1.6+n*.22)) m.hx,m.hy=m.x,m.y
  end end
end,step=function(t) local w=ways[floor(t/.5)%8+1] move[1],move[2]=w[1],w[2] end}
acts[2]={name='The night raid',text='32 raiders and a storm over the town',time=11,start=function()
  go(262,266,23,'storm') alone()
  many{{'orc',12},{'orc_shaman',4},{'orc_archer',8},{'troll',4},{'ogre',4}}
end,step=function(t) fight(t) end}
acts[3]={name='The giants',text='Ten giants and all area spells',time=11,start=function()
  go(FIELD[1],FIELD[2],15,'cloudy') alone()
  many{{'rime_giant',2},{'cyclops',2},{'ettin',2},{'daemon',2},{'oni_red',1},{'oni_blue',1}}
end,step=function(t) fight(t,.45) end}
acts[4]={name='Dragonfire',text='Twelve dragons and drakes at dusk',time=12,start=function()
  go(FIELD[1],FIELD[2],19.2,'clear') alone()
  many{{'dragon',1},{'rime_wyrm',1},{'grimbrand',1},{'balewing',1},{'drake',2},{'frost_drake',2},{'squall_drake',2},{'bog_drake',2}}
end,step=function(t) fight(t,.45) end}
-- Two armies meet. The fighters of the first one are allies of the hero.
local horde={'orc','hunt_warden','skeleton','draugr','bandit','hunt_hunter','orc_archer','imp','skeleton_archer','hunt_miner','wolf','troll'}
local function wave(n)
  for _=1,n do
    local id=horde[crowd%#horde+1]
    if #id>5 and id:sub(1,5)=='hunt_' then put(id,{fighter=true,angry=false,target=false}) else put(id) end
  end
end
acts[5]={name='The horde',text='More foes in each second',time=40,start=function()
  go(FIELD[1],FIELD[2],22,'storm') alone()
  S.wave,S.held,S.broke=LEAD+1.4,0,0
  wave(36)
end,step=function(t)
  fight(t,.4)
  if t<S.wave then return end
  -- A full second with this crowd is over. It counts when the picture was smooth.
  if S.recent()>=EDGE*S.rate then S.held,S.broke=max(S.held,#G.mobs),0 else S.broke=S.broke+1 end
  -- One slow second can come from another program. Three of them in a row are the limit of the device.
  if crowd>=FULL or S.broke>=3 then if not S.last then S.last=t+2.5 end
  else S.wave=t+1.15 wave(crowd<120 and 12 or 24) S.flash=1 end
end}

-- The numbers ------------------------------------------------------------------------------------
local ROOM=30000
local gaps,works=ffi.new('float[?]',ROOM),ffi.new('float[?]',ROOM)
local n,last,lastWork,lateN=0,nil,0,0
local STRIP=116
local strip,stripAt=ffi.new('float[?]',STRIP),0
local peak,sum,samples
local ticks,sampleAt=0,0
local log
-- The frames in one second, from the frames of the last second.
local recentN,recentT,recentAt=ffi.new('float[?]',90),0,0
function S.recent() local t=0 local k=min(60,recentAt) for i=1,k do t=t+recentN[(recentAt-i)%90] end return k>0 and k/t or 0 end
local function sample()
  local now=S.tape and S.tape.samples[S.frames] or Probe.now
  if S.tape and not S.tape.samples[S.frames] then return end
  if not S.tape then
    local s=g.getStats()
    now.vram,now.calls=s.texturememory/1048576,S.calls
    now.lua=collectgarbage 'count'/1024
    now.pixels=g.getWidth()*g.getHeight()
    if log then
      local c={} for i=1,now.count or 0 do c[i]=('%.3f'):format(now.cores[i] or 0) end
      local l={'s',S.frames} for _,k in ipairs{'cpu','game','clock','heat','ram','gpu','gpuClock','gpuHeat','driver','vram','calls','lua','total'} do l[#l+1]=k..'='..(now[k] and ('%.4f'):format(now[k]) or '-') end
      log[#log+1]=table.concat(l,' ')..' cores='..table.concat(c,',')
    end
  end
  S.now=now
  if S.act and S.t>LEAD then
    samples=samples+1
    for _,k in ipairs{'cpu','game','gpu','ram','vram','driver','heat','gpuHeat','clock'} do local v=now[k] if v then peak[k]=max(peak[k] or 0,v) sum[k]=(sum[k] or 0)+v end end
  end
end
-- main.lua tells each picture that went to the display: the moment, the time of the work and the normal time of one frame.
function S.frame(out,work,interval)
  local gap=last and out-last or nil
  last=out
  S.frames=S.frames+1
  local tape=S.tape
  if tape then local q=tape.frames[S.frames] if q then gap,work=q.gap,q.work end end
  if S.card then S.after=(S.after or 0)+(tape and tape.interval or gap or 0) if S.after>8 and (tape or os.getenv 'THORNKEEP_EXTREME'=='1') then S.over=true end return end
  S.rate=1/(tape and tape.interval or interval)
  -- The first frame has no time from the frame before it, so its gap is 0.
  if log then log[#log+1]=('f %d %.9f %.9f %.9f %d'):format(S.frames,S.step or 0,gap or 0,work,#G.mobs) end
  if not gap or gap==0 then return end
  lastWork=work
  recentN[recentAt%90],recentAt=gap,recentAt+1
  strip[stripAt%STRIP],stripAt=work*S.rate,stripAt+1
  S.gap=S.gap and S.gap*.9+gap*.1 or gap
  S.load=S.load and S.load*.9+work*.1 or work
  if S.act and S.t>LEAD and n<ROOM then
    gaps[n],works[n]=gap,work
    if gap*S.rate>1.25 then lateN=lateN+1 end
    n=n+1
  end
  if not S.act then return end
  -- One file in each fourth frame, and new numbers on the display about two times in one second.
  if not tape and S.frames%4==0 and not Probe.fetch() then ticks=ticks+1 Probe.step(ticks) end
  if S.frames%(4*Probe.JOBS+4)==0 then sample() S.stale=true end
end
-- The time of one step of the realm, and the part of a frame that the work takes. A tape gives those of the first run.
function S.dt(dt) local q=S.tape and S.tape.frames[S.frames+1] if q then dt=q.dt end S.step=dt return dt end
function S.work(work) local q=S.tape and S.tape.frames[S.frames+1] return q and q.work or work end

-- The way through the acts ---------------------------------------------------------------------------
local function result()
  local l={} for i=0,n-1 do l[i+1]=gaps[i] end
  table.sort(l,function(a,b) return a>b end)
  local total,worst,k,w=0,0,max(1,ceil(n*.01)),0
  for i=1,n do total=total+l[i] if i<=k then worst=worst+l[i] end w=w+works[i-1] end
  local function mean(id) return sum[id] and sum[id]/samples end
  S.card={frames=n,seconds=total,fps=n/max(.001,total),low=k/max(.001,worst),longest=l[1] or 0,late=lateN,work=w/max(1,n),held=S.held or 0,rate=S.rate,
    cpu=mean 'cpu',game=mean 'game',gpu=mean 'gpu',ram=peak.ram,vram=peak.vram,driver=peak.driver,heat=peak.heat,clock=peak.clock,cpuPeak=peak.cpu,gpuPeak=peak.gpu}
  local c=S.card
  local out={'Norn extreme test',S.device..', '..S.cpu..', '..S.gpu..', '..g.getWidth()..'x'..g.getHeight()}
  for _,q in ipairs{{'frames',c.frames},{'seconds',c.seconds},{'fps',c.fps},{'slowest 1 percent in fps',c.low},{'longest frame in ms',c.longest*1000},{'late frames',c.late},{'work for a frame in ms',c.work*1000},{'most creatures with a smooth picture',c.held},
    {'processor',c.cpu},{'processor, only the game',c.game},{'most processor',c.cpuPeak},{'graphics chip',c.gpu},{'most graphics chip',c.gpuPeak},{'memory of the game in MB',c.ram},{'textures in MB',c.vram},{'heat in degrees',c.heat}} do
    if q[2] then out[#out+1]=q[1]..': '..(q[2]%1==0 and q[2] or ('%.2f'):format(q[2])) end
  end
  S.report=table.concat(out,'\n')
  if not S.tape then fs.write('extreme.txt',S.report..'\n') print(S.report) io.stdout:flush() end
  if log then local f=io.open(os.getenv 'THORNKEEP_EXTREME_LOG','w') if f then f:write(('i %.12f\nd %s|%s|%s|%d|%d\n'):format(1/S.rate,S.device,S.cpu,S.gpu,S.count,S.total),table.concat(log,'\n'),'\n') f:close() end end
end
local function enter(i)
  S.i,S.act,S.t,S.last=i,acts[i],0,nil
  at,turn,move[1],move[2]=.4,0,0,0
  math.randomseed(SEED+i) love.math.setRandomSeed(SEED+i)
  S.act.start()
  G.fade=1
  S.stale=true
end
S.acts,S.enter,S.fill=acts,enter,wave         -- The tools for the speed use these.
-- start is the function of main.lua that begins a realm.
function S.begin(start)
  G,M,U,X,F,R,World,Stage,Probe=require 'game',require 'deeds',require 'ui',require 'data',require 'folio',require 'render',require 'world',require 'stage',require 'probe'
  S.again=start
  M.locked=true                -- The test never writes a save.
  if not S.on then S.safe=G.safe end
  S.slow,U.slow=U.slow,false   -- The test always asks for the full rate.
  if U.pace then U.pace() end
  S.frames,S.now,S.card,S.held,S.broke,S.gap,S.load,S.hide,S.after,S.calls,S.over=0,{},nil,0,0,nil,nil,false,nil,0,nil
  n,last,lateN,stripAt,recentAt,ticks,samples,peak,sum=0,nil,0,0,0,0,0,{},{}
  ffi.fill(strip,ffi.sizeof(strip))
  Probe.start()
  if not S.tape then Probe.away() end
  if S.tape then S.device,S.cpu,S.gpu,S.count,S.total=unpack(S.tape.device) S.total=tonumber(S.total) else S.device,S.cpu,S.gpu,S.count,S.total=Probe.device,Probe.cpu,Probe.gpu,Probe.count,Probe.now.total end
  log=not S.tape and (os.getenv 'THORNKEEP_EXTREME_LOG' or '')~='' and {} or nil
  math.randomseed(SEED) love.math.setRandomSeed(SEED)
  start(nil,1,{name='Extreme',skin=2,face=3,eye=4,cut=20,beard=5,hair=1,hue='flame3',shirt=1,tint='azure3',voice=1})
  local h=G.hero
  for _,s in ipairs(X.skills) do h.skills[s.id]=100 end
  for _,s in ipairs(X.spells) do h.spells[s.id]=true end
  h.base.might,h.base.grace,h.base.wit=120,100,110
  for _,id in ipairs{'plate','gauntlets','greaves','warboots','cloak','broadsword','kite'} do local d=X.items[id] if d then h.gear[d.slot]=G.item(id,1,{mat=d.metal and 'ember' or nil,dye=d.slot=='cloak' and 'royal3' or nil}) end end
  h.gear.head=nil
  G.recalc()
  spells={} for _,s in ipairs(X.spells) do if s.aim=='area' or s.burst then spells[#spells+1]=s.id end end
  S.on,S.intro=true,INTRO
  S.act=nil
  acts[1].start()
end
function S.stop()
  if not S.on then return end
  Probe.rest()
  S.on,S.act,S.over=false,nil,nil
  M.locked,G.safe,S.intro=nil,S.safe,nil
  U.slow=S.slow
  if U.pace then U.pace() end
  if os.getenv 'THORNKEEP_EXTREME'=='1' then love.event.quit() return end
  U.toTitle()
end
-- Return the direction of the hero for this frame.
function S.steer(dt)
  local h=G.hero
  G.safe=true
  h.hp,h.stam,h.mana,h.poison,h.poisonT,h.bleed=h.max,h.maxStam,h.maxMana,nil,0,nil
  G.raidT,G.nightT,G.spawnT=1e9,1e9,1e9
  G.clock=S.clock
  if U.top() then U.stack={} end
  if S.intro then
    S.intro=S.intro-dt
    if S.intro<=0 then S.intro=nil enter(1) end
    local w=ways[floor(G.time/.5)%8+1]
    return w[1],w[2]
  end
  if not S.act then return 0,0 end
  S.t=S.t+dt
  S.flash=max(0,(S.flash or 0)-dt*1.4)
  S.act.step(S.t)
  if S.t>=S.act.time or S.last and S.t>=S.last then
    if acts[S.i+1] then enter(S.i+1) else
      S.act=nil
      result()
      S.cardAt=G.time
    end
  end
  return move[1],move[2]
end
function S.press(b)
  if S.card then
    if b=='a' then U.slow=S.slow S.begin(S.again) elseif b=='b' or b=='start' then S.stop() end
  elseif b=='b' then S.stop()
  elseif b=='x' then S.hide=not S.hide end
end

-- The picture on top -----------------------------------------------------------------------------------
local gold,white,dim,green,red,blue,amber={1,.86,.53},{1,.95,.81},{.72,.66,.58},{.62,.9,.42},{1,.45,.4},{.5,.76,1},{1,.7,.3}
local texts={}
-- Each text stays until it changes. id names its place.
local function say(id,s,x,y,c,font,align,k)
  local q=texts[id]
  if not q or q.font~=font then q={t=g.newText(font),font=font} texts[id]=q end
  if q.s~=s then q.t:set(s) q.s,q.w=s,font:getWidth(s) end
  k=k or 1
  g.setColor(.05,.03,.03,.85) g.draw(q.t,floor(x-(align=='r' and q.w*k or align=='c' and q.w*k/2 or 0))+1,floor(y)+1,0,k,k)
  g.setColor(c) g.draw(q.t,floor(x-(align=='r' and q.w*k or align=='c' and q.w*k/2 or 0)),floor(y),0,k,k)
  return q.w*k
end
local function box(x,y,w,h) g.setColor(.05,.035,.045,.78) g.rectangle('fill',x,y,w,h,5) g.setColor(1,.8,.45,.35) g.rectangle('line',x+.5,y+.5,w-1,h-1,5) end
local function meter(x,y,w,h,v,c) g.setColor(1,1,1,.1) g.rectangle('fill',x,y,w,h) g.setColor(c) g.rectangle('fill',x,y,floor(w*min(1,max(0,v))),h) end
local function tone(v) return v>.92 and red or v>.75 and amber or green end
local function thousands(v) v=floor(v+.5) local s=tostring(v) return v>9999 and s:sub(1,-4)..' '..s:sub(-3) or s end
local function percent(v) return floor(v*100+.5)..'%' end
local points={}
local shown={}
local function frames(x,y)
  local w=262
  box(x,y,w,116)
  local fps=S.gap and 1/S.gap or 0
  shown.fps,shown.gap,shown.load=floor(fps+.5),('%.1f ms'):format((S.gap or 0)*1000),('%.1f ms'):format((S.load or 0)*1000)
  local c=fps>=EDGE*(S.rate or 60) and green or fps>40 and amber or red
  local wide=say('fps',shown.fps..'',x+12,y+4,c,F.gilt,'l',2.2)
  say('fpsl','FPS',x+18+wide,y+32,dim,F.gilt)
  say('gapl','Frame',x+w-122,y+10,dim,F.font) say('gap',shown.gap or '',x+w-10,y+10,white,F.font,'r')
  say('workl','Work',x+w-122,y+28,dim,F.font) say('work',shown.load or '',x+w-10,y+28,white,F.font,'r')
  say('latel','Late',x+w-122,y+46,dim,F.font) say('late',lateN..'',x+w-10,y+46,lateN>0 and amber or white,F.font,'r')
end
-- The line shows the work of each frame. The upper edge is the time of one frame.
local function line(x,y)
  local used=(S.load or 0)*(S.rate or 60)
  local px,py,pw,ph=x+10,y+70,242,38
  g.setColor(1,1,1,.07) g.rectangle('fill',px,py,pw,ph)
  g.setColor(1,.45,.4,.7) g.rectangle('fill',px,py+4,pw,1)
  for i=0,STRIP-1 do points[i*2+1],points[i*2+2]=px+i*pw/(STRIP-1),py+ph-min(1.1,strip[(stripAt+i)%STRIP])*(ph-4) end
  g.setColor(tone(used)) g.setLineWidth(2) g.line(points) g.setLineWidth(1)
end
local function device(x,y)
  local q=S.now or {}
  local w=262
  local cores=q.count or #(q.cores or {})
  box(x,y,w,134)
  local v=q.cpu or 0
  say('cpul','CPU',x+10,y+7,gold,F.font) meter(x+52,y+13,118,9,v,tone(v)) say('cpu',percent(v),x+w-10,y+7,white,F.font,'r')
  -- One small bar for each processor.
  local cw=floor(118/max(1,cores))
  for i=1,cores do meter(x+52+(i-1)*cw,y+26,cw-3,5,q.cores[i] or 0,blue) end
  say('cpus',(q.clock and ('%.2f GHz'):format(q.clock) or '')..(q.heat and '   '..floor(q.heat+.5)..' C' or ''),x+w-10,y+24,dim,F.font,'r',.86)
  say('gpul','GPU',x+10,y+45,gold,F.font)
  if q.gpu then meter(x+52,y+51,118,9,q.gpu,tone(q.gpu)) say('gpu',percent(q.gpu),x+w-10,y+45,white,F.font,'r') end
  say('gpun',S.gpu or '',x+52,y+62,dim,F.font,'l',.86)
  say('gpus',(q.gpuClock and floor(q.gpuClock+.5)..' MHz' or '')..(q.gpuHeat and '   '..floor(q.gpuHeat+.5)..' C' or ''),x+w-10,y+62,dim,F.font,'r',.86)
  say('raml','Memory',x+10,y+84,gold,F.font) say('ram',q.ram and floor(q.ram+.5)..(q.total and q.total>0 and ' of '..thousands(q.total)..' MB' or ' MB') or '',x+w-10,y+84,white,F.font,'r')
  say('vraml','GPU memory',x+10,y+107,gold,F.font) say('vram',(q.driver or q.vram) and floor((q.driver or q.vram)+.5)..' MB' or '',x+w-10,y+107,white,F.font,'r')
end
local function bottom(w,h)
  local x,y,bw=8,h-70,w-16
  box(x,y,bw,62)
  local a=S.act
  say('act',S.i..'. '..a.name,x+12,y+5,gold,F.gilt) say('text',a.text,x+12,y+36,dim,F.font)
  local cx=x+bw-12
  for i,q in ipairs{{'Draw calls',S.now and S.now.calls and floor(S.now.calls)..'' or ''},{'Quads',thousands(R.stats.quads)},{'Shapes',S.shapes or ''}} do
    say('v'..i,q[2]..'',cx,y+8,white,F.font,'r') say('l'..i,q[1],cx,y+32,dim,F.font,'r',.86) cx=cx-(i==1 and 88 or 70)
  end
  say('mobl','Creatures',cx-6,y+38,dim,F.font,'r',.86)
end
-- The number of creatures follows the world without a delay.
local function tally(w,h)
  local cx,y=w-20-228,h-70
  local k=1+.5*(S.flash or 0)
  say('mobs',#G.mobs..'',cx-6,y+2-10*(k-1),S.i==5 and (S.broke>0 and amber or green) or white,F.gilt,'r',1.25*k)
  if S.i==5 and S.held>0 then
    local s=floor(S.rate+.5)..' FPS with '..S.held..' creatures'
    box(w/2-150,h-106,300,30) say('held',s,w/2,h-104,S.broke>0 and amber or green,F.gilt,'c',.86)
  end
end
local function card(w,h)
  local c=S.card
  g.setColor(.04,.02,.03,.66) g.rectangle('fill',0,0,w,h)
  local pw,ph=min(w-24,600),min(h-20,446)
  local x,y=floor((w-pw)/2),floor((h-ph)/2)
  g.push() g.scale(2) U.panel(x/2,y/2,pw/2,ph/2) g.pop()
  say('c0','The extreme test',w/2,y+12,gold,F.gilt,'c',1.2)
  say('c1',S.device,w/2,y+50,white,F.font,'c') say('c2',S.cpu..', '..S.gpu..', '..g.getWidth()..' x '..g.getHeight(),w/2,y+70,dim,F.font,'c',.86)
  local big={{('%.1f'):format(c.fps),'frames per second'},{c.held..'','creatures at '..floor(c.rate+.5)..' FPS'},{('%.1f'):format(c.low),'FPS, slowest 1%'}}
  for i,q in ipairs(big) do local bx=x+pw*(i-.5)/3 say('b'..i,q[1],bx,y+96,green,F.gilt,'c',1.9) say('bl'..i,q[2],bx,y+150,dim,F.font,'c') end
  local rows={{'Work for one frame',('%.1f ms of %.1f ms'):format(c.work*1000,1000/c.rate)},{'Late frames',c.late..' of '..thousands(c.frames)},{'Longest frame',('%.0f ms'):format(c.longest*1000)},
    {'Processor',c.cpu and percent(c.cpu)..', at most '..percent(c.cpuPeak)},{'Graphics chip',c.gpu and percent(c.gpu)..', at most '..percent(c.gpuPeak)},{'Memory',c.ram and floor(c.ram+.5)..' MB'},{'Graphics memory',(c.driver or c.vram) and floor((c.driver or c.vram)+.5)..' MB'},{'Highest heat',c.heat and floor(c.heat+.5)..' C'}}
  local ry=y+186
  for i,q in ipairs(rows) do if q[2] then
    g.setColor(1,1,1,.06) g.rectangle('fill',x+24,ry+20,pw-48,1)
    say('r'..i,q[1],x+28,ry,dim,F.font) say('rv'..i,q[2],x+pw-28,ry,white,F.font,'r') ry=ry+25
  end end
  g.push() g.scale(2) local hx=U.hint('a','Again',x/2+10,(y+ph)/2-14) U.hint('b','Title',hx,(y+ph)/2-14) g.pop()
end
-- The first card names the hardware, while the first pictures of the town get ready behind it.
local function intro(w,h)
  local pw,ph=min(w-40,520),262
  local x,y=floor((w-pw)/2),floor((h-ph)/2)
  g.push() g.scale(2) U.panel(x/2,y/2,pw/2,ph/2) g.pop()
  say('c0','The extreme test',w/2,y+12,gold,F.gilt,'c',1.2) say('c1',S.device,w/2,y+54,white,F.gilt,'c',.86)
  for i,q in ipairs{{'Processor',S.cpu..', '..S.count..' cores'},{'Graphics chip',S.gpu},{'Memory',thousands(S.total)..' MB'},{'Picture',g.getWidth()..' x '..g.getHeight()..', '..floor((S.rate or 60)+.5)..' Hz'},{'Test','Five acts, each one harder'}} do
    local ry=y+88+i*27
    g.setColor(1,1,1,.06) g.rectangle('fill',x+24,ry+21,pw-48,1)
    say('i'..i,q[1],x+28,ry,dim,F.font) say('iv'..i,q[2],x+pw-28,ry,white,F.font,'r')
  end
end
-- The texts change four times in one second, so that a person can read them. Between two changes each panel is one picture, because the
-- texts and the bars take 2 ms on a handheld. The panels change in turn, so that no frame has the work of all three.
-- Each panel has its size and a function that draws it.
local panels={{262,116,frames},{262,134,device},{0,62,bottom},{262,116,line}}
local EVERY,CURVE=15,4     -- The frames between two pictures of a panel, and of the curve.
function S.panels(vw,vh)
  if S.intro or S.card or S.hide or not S.act then return end
  panels[3][1]=vw*2-16
  local k=max(1,g.getHeight()/(vh*2))
  for i,q in ipairs(panels) do
    local w,h=ceil(q[1]*k),ceil(q[2]*k)
    local new=not q.canvas or q.canvas:getWidth()~=w or q.canvas:getHeight()~=h
    if new then if q.canvas then q.canvas:release() end q.canvas=g.newCanvas(w,h) end
    if new or q.act~=S.act or i<4 and S.frames%EVERY==(i-1)*5 or i==4 and S.frames%CURVE==1 then
      q.act,q.k=S.act,k
      g.push 'all' g.reset() g.setCanvas(q.canvas) g.clear(0,0,0,0) g.scale(k)
      if i==3 then g.translate(-8,70-vh*2) q[3](vw*2,vh*2) else q[3](0,0) end
      g.pop()
    end
  end
end
local function put(q,x,y) if q.canvas then g.draw(q.canvas,x,y,0,1/q.k,1/q.k) end end
local oldShapes,oldFrames
function S.draw(vw,vh)
  -- The mean number of shapes for one frame since the last numbers.
  if S.stale then
    local s=Stage.stats.shapes
    if oldShapes and S.frames>oldFrames then S.shapes=thousands((s-oldShapes)/(S.frames-oldFrames)) end
    oldShapes,oldFrames=s,S.frames
  end
  if not S.card then S.calls=g.getStats().drawcalls+R.stats.parts end
  g.push() g.scale(.5)
  if S.intro then intro(vw*2,vh*2) elseif S.card then card(vw*2,vh*2)
  elseif not S.hide and S.act then
    g.setColor(1,1,1) g.setBlendMode('alpha','premultiplied')
    put(panels[1],8,8) put(panels[2],vw*2-270,8) put(panels[3],8,vh*2-70) put(panels[4],8,8)
    g.setBlendMode('alpha')
    tally(vw*2,vh*2)
  end
  g.pop()
  S.stale=false
end
return S
