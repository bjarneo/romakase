-- Test worker.lua and its use in stage.lua without LÖVE. The thread of this test is a coroutine with its own copy of the modules, so it
-- knows only what the messages tell, as in the game. The pictures of both sides must be equal, number by number.
local ffi=require 'ffi'
local Models,Rig,Motion,Cast,Hero=require 'models',require 'rig',require 'motion',require 'cast',require 'hero'
local floor,abs,pi=math.floor,math.abs,math.pi

-- A stand-in for the threads of LÖVE ------------------------------------------------
-- The modules of the game that the thread loaded for itself. Lua and its libraries have no copy.
local own={}
local shared={} for _,k in ipairs{'string','table','math','ffi','jit','bit','os','io','package','debug','coroutine','_G','jit.opt','jit.util','table.new','table.clear'} do shared[k]=true end
local function swap(to)
  local from={}
  for k,v in pairs(package.loaded) do if not shared[k] then from[k]=v package.loaded[k]=nil end end
  for k,v in pairs(to) do package.loaded[k]=v end
  return from
end
local inside=false          -- True while the thread runs.
local allowed=1e9           -- The number of messages in ask that the thread can still take.
local main
-- A channel copies a table, and it takes only values that LÖVE can send.
local function copy(v,depth)
  local kind=type(v)
  if kind=='table' then
    if v.getFFIPointer then return v end
    assert(depth<12,'a table in itself') assert(getmetatable(v)==nil,'a table with a metatable')
    local t={} for k,q in pairs(v) do t[copy(k,depth+1)]=copy(q,depth+1) end return t
  end
  assert(kind=='number' or kind=='string' or kind=='boolean','a channel cannot take a '..kind)
  return v
end
local threads={}
local function step() for _,t in ipairs(threads) do t.run() end end
local function channel()
  local c={first=1,last=0,sent=0}
  function c:push(v) self.last=self.last+1 self[self.last]=copy(v,0) self.sent=self.sent+1 end
  function c:getCount() return self.last-self.first+1 end
  function c:pop()
    if inside and self.limited and allowed<=0 then return coroutine.yield() end
    if self.last<self.first then return end
    if inside and self.limited then allowed=allowed-1 end
    local v=self[self.first] self[self.first]=nil self.first=self.first+1
    return v
  end
  function c:demand(wait)
    if inside then
      while self.last<self.first or allowed<=0 do coroutine.yield() end
      return self:pop()
    end
    step()
    return self:pop()
  end
  function c:clear() while self.last>=self.first do self[self.first]=nil self.first=self.first+1 end end
  return c
end
local channels={}
local function threading()
  return {newChannel=function() local c=channel() channels[#channels+1]=c c.limited=#channels%3==1 return c end,
    newThread=function(code)
      local t={}
      function t:start(...)
        local args={...}
        local co=coroutine.create(function() assert(loadstring(code))(unpack(args)) end)
        local mine={['love.data']=true}
        function t.loaded(name) return mine[name] end
        function t.run()
          if coroutine.status(co)=='dead' then return end
          main=swap(mine)
          inside=true
          -- The types of the shapes exist already. In the game each thread has its own list of types.
          local cdef=ffi.cdef
          ffi.cdef=function(text) pcall(cdef,text) end
          local ok,why=coroutine.resume(co)
          ffi.cdef=cdef
          inside=false
          mine=swap(main)
          assert(ok,why)
        end
        threads[#threads+1]=t
      end
      function t:wait() step() end
      return t
    end}
end
local function bytes(n) local b=ffi.new('uint8_t[?]',n) return {getFFIPointer=function() return b end,keep=b} end

-- Pictures --------------------------------------------------------------------------------
local fields={'ax','ay','az','aw','bx','by','bz','bw','cx','cy','cz','cw','r','g','b','a'}
-- The fields that a limb and a spot use. The other kinds use all of them.
local used={[0]=9,[3]=5}
local NODES=192
local mine,other=ffi.new('tk_shape[?]',2048),ffi.new('tk_shape[?]',2048)
-- Return the first difference between two lists of n shapes.
local function differs(a,b,n)
  for i=0,n-1 do
    if a[i].a~=b[i].a then return i..' kind' end
    local most=used[floor(a[i].a/32)] or 12
    for k,f in ipairs(fields) do if (k<=most or k>12) and a[i][f]~=b[i][f] then return i..' '..f..' '..a[i][f]..' '..b[i][f] end end
  end
end

return function(kit)
  local check,G,X=kit.check,kit.G,kit.X
  local before=love
  local thing
  thing=setmetatable({},{__index=function() return function() return thing end end})
  local graphics={getSupported=function() return {instancing=true} end,getSystemLimits=function() return {multicanvas=4} end}
  love={graphics=setmetatable(graphics,{__index=function() return function() return thing end end}),data={newByteData=bytes,newDataView=function() return thing end},image={newImageData=function() return thing end}}
  package.loaded.stage,package.loaded.worker=nil,nil
  local Stage,Worker=require 'stage',require 'worker'
  local records=setmetatable({},{__index=function(t,k) local q={} rawset(t,k,q) return q end})
  Stage.load(records,1)
  check('a stage with a graphics chip',Stage.gpu)
  check('no thread without love.thread',not Stage.start() and not Worker.on and not Worker.why)
  love.thread=threading()

  -- Each look and each pose give the same picture in the thread.
  assert(Worker.start(),Worker.why)
  -- In the game, the thread draws the pictures of a figure and the game draws none. So the thread gets a pose of its own here, with the
  -- name far. It holds only what motion.lua writes and what the thread sends back. A new pose holds all fields.
  local pictures,away=0,{}
  local function compare(name,look,angle,pose,far)
    if far then for k in pairs(Motion.writes) do far[k]=pose[k] end
    else far={} for k,v in pairs(pose) do far[k]=v end end
    local n=Worker.post(look,angle,far)
    if not n then
      -- The first job of a look tells the thread to record it.
      step() assert(not Worker.next()) check('the thread works',Worker.on,Worker.why)
      n=Worker.post(look,angle,far)
    end
    if not n then away[name]=true return end
    step()
    check('the thread draws '..name,Worker.next()==n)
    -- A picture must not depend on the figure before it, and the two sides draw the figures in another order.
    for i=0,NODES*12-1 do Rig.N[i]=777 end
    for i=0,NODES-1 do Rig.Z[i]=7 end
    local count=Models.trace(look,angle,pose,mine,0)
    local x0,y0,x1,y1=Rig.bounds()
    local c,a,b,d,e,turn,side,top=Worker.result(n,far)
    check('the shapes of '..name,c==count,('%s and not %d'):format(c,count))
    check('the bounds of '..name,a==x0 and b==y0 and d==x1 and e==y1 and turn==Rig.turn and side==Rig.side and top==Rig.top)
    for i,k in ipairs(Models.tells) do check('the field '..k..' of '..name,far[k]==pose[k]) end
    Worker.copy(n,other,0,c)
    local wrong=differs(mine,other,c)
    if wrong then error('FAILED: the picture of '..name..' in the thread ('..wrong..')') end
    Worker.free(n)
    pictures=pictures+1
  end
  -- The names of the plans that keep a state in the pose, and the fields of these states.
  local states,kept={},{}
  for _,l in ipairs{Models.tells,Models.own} do for _,k in ipairs(l) do kept[k]=false end end
  -- Move a figure as the rules do: rest, walk, run, each movement, a blow in it, a flight and a fall.
  local function film(name,look,o)
    local e={x=0,y=0,z=0,fx=1,fy=0,cool=0,def={time=1.2}}
    for k,v in pairs(o or {}) do e[k]=v end
    local now,far=0,{}
    local function go(seconds,speed,change)
      for i=1,seconds*30 do
        now=now+1/30
        e.x,e.y=e.x+(speed or 0)/30,e.y+(speed or 0)*.4/30
        if change then change(1/30) end
        local a=Motion.update(e,look,now,48)
        if i%4==0 then compare(name,look,a.angle,a.pose,far) end
      end
    end
    Motion.update(e,look,0,48)
    go(.3) go(.5,1.7) go(.5,6) e.fx,e.fy=-.6,.8 go(.3,2)
    for _,id in ipairs(look.acts) do e.poseId,e.poseT,e.poseAt,e.pose=id,.8,.4,.8 e.goal,e.extra={2.5,-.5},3 go(.9,0,function(dt) e.pose=math.max(0,e.pose-dt) end) end
    e.wind=.5 go(.7,0,function(dt) if e.wind then e.wind=e.wind-dt if e.wind<=0 then e.wind=nil end end end)
    if e.hero then e.swingT,e.swingAt,e.form=1.1,.25,2 go(.7,0,function(dt) e.swingAt=e.swingAt-dt end) e.swingT,e.swingAt=nil,nil end
    e.air,e.glide,e.bank=60,.4,.5 go(.4,5) e.air=nil
    e.sneak=true go(.2,1) e.sneak=nil
    local function die() e.body,e.age=true,0 go(.5,0,function(dt) e.age=e.age+dt end) end
    die()
    -- A plan with a state remembers its last movement. Show each one also as a pose that stays, and let the body die in it.
    local state
    for k in pairs(far) do if not Motion.writes[k] and kept[k]==nil then kept[k]=true end state=state or kept[k] end
    if not state or states[look.model] then return end
    states[look.model]=true
    for _,id in ipairs(look.acts) do for k=1,3 do
      e={x=0,y=0,z=0,fx=1,fy=0,cool=0,def={time=1.2},extra=k==3 and 2 or nil} now,far=0,{}
      go(.2)
      if k==2 then
        e.hold=id go(1) e.hold=nil go(.3) e.hold=id go(.4)
      else e.poseId,e.poseT,e.poseAt,e.pose=id,1,.5,1 go(k==3 and .8 or .4,0,function(dt) e.pose=e.pose-dt end) end
      die()
    end end
  end
  -- motion.lua names each field that it writes. Nothing traces this figure, so its pose has no other fields.
  local function named(name,look)
    local e,now={x=0,y=0,z=0,fx=1,fy=0,cool=0,def={time=1.2}},0
    local function go() for _=1,4 do now=now+.1 e.x=e.x+.1 Motion.update(e,look,now,48) end end
    go()
    for _,id in ipairs(look.acts) do e.poseId,e.poseT,e.poseAt,e.pose,e.goal,e.which=id,1,.5,.9,{1,1},1 go() e.pose=nil end
    e.wind,e.air,e.extra=.5,60,2 go() e.wind,e.air=nil,nil e.body,e.age=true,.1 go()
    for k in pairs(e.figure.pose) do check('a field of motion.lua in the list writes',Motion.writes[k],k..' of '..name) end
  end
  local count=0
  for _,c in ipairs(Cast) do
    local look=Models.look(c.model,c.o)
    count=count+1
    named(c.name,look)
    film(c.name,look)
    film('a large '..c.name,Models.grow(look,1.2),{fx=0,fy=1})
  end
  local bare={hero=true,style={skin=1,cut=2,hair=3,shirt=2},gear={},def={time=1.2}}
  local full={hero=true,style={skin=2,cut=5,hair=1,shirt=4},gear={},def={time=1.2}}
  for id,d in pairs(X.items) do if d.slot and (not full.gear[d.slot] or id<full.gear[d.slot].id) then full.gear[d.slot]={id=id,mat='ember',n=1,marks={fire=10}} end end
  for i,h in ipairs{bare,full} do
    film('hero '..i,Models.look('human',Hero.options(h)),h)
    for k,m in ipairs(X.mounts) do film('hero '..i..' on '..m.id,Models.look('human',Hero.options(h,k)),h) end
  end
  do
    local l={} for name in pairs(away) do l[#l+1]=name end table.sort(l)
    check('each look can go to the thread',#l==0,table.concat(l,', '))
    l={} for name in pairs(states) do l[#l+1]=name end table.sort(l)
    print('plans with a state in the pose: '..table.concat(l,', '))
  end
  -- A plan can keep a number, a text and a boolean in the pose, and a field can go away again.
  do
    local old={}
    for i,m in ipairs{Models,threads[1].loaded 'models'} do
      local move=m.slime.move
      old[m]=move
      m.slime.move=function(s,p)
        p.count=(p.count or 0)+1
        p.even,p.third=p.count%2==0,p.count%3==0 and 'third' or nil
        move(s,p)
      end
    end
    local o={} for k,v in pairs(Cast.slime.o) do o[k]=v end
    local look,far,e=Models.look('slime',o),{},{x=0,y=0,fx=1,fy=0}
    for i=1,12 do
      local p=Motion.update(e,look,i*.1,48).pose
      compare('a slime with a state',look,0,p,far)
      check('the state of a plan',far.count==i and far.even==p.even and far.third==p.third,i)
    end
    for m,move in pairs(old) do m.slime.move=move end
  end
  -- The body of a wyrm has a state of its own.
  kit.new() kit.clean()
  local named,made,wyrms=G.look,{},0
  function G.look(name) made[name]=made[name] or Models.look(Cast[name].model,Cast[name].o) return made[name] end
  local h=kit.hero()
  for _,c in ipairs(Cast) do
    if c.model=='wyrm' then
      wyrms=wyrms+1
      X.creatures.trial={id='trial',name='Trial',look=c.name,hp=500,lo=4,hi=8,ar=4,speed=2.6,time=1.4,reach=2.4,sight=9,gold=0,side='foe',size=4,xp=10}
      local m=G.spawn('trial',h.x+4,h.y)
      for i=1,60 do
        m.x,m.y=m.x+.05,m.y+.02
        G.wyrm.follow(m,1/30)
        if i%6==0 then for n,l in ipairs((m.look.whole or m.look).parts) do compare(c.name,l,0,{body=m.wyrm.body,ax=n*3,ay=-n,az=0}) end end
      end
    end
  end
  G.look,X.creatures.trial=named,nil
  kit.clean()
  check('a wyrm in the thread',wyrms>0 and not next(away),wyrms..' '..tostring((next(away))))
  print(('the thread drew the same %d pictures of %d looks'):format(pictures,count))

  -- What cannot travel stays with the game.
  local look=Models.look(Cast.farmer.model,Cast.farmer.o)
  local p=Motion.update({x=0,y=0,fx=1,fy=0},look,0,48).pose
  compare('farmer',look,0,p)
  p.odd=function() end
  check('a pose with an unknown value',not Worker.post(look,0,p) and Worker.on)
  p.odd=nil
  check('its look stays with the game',not Worker.post(look,0,p))
  local strange={} for k,v in pairs(Cast.farmer.o) do strange[k]=v end strange.hidden=function() end
  look=Models.look('human',strange)
  Worker.post(look,0,p) step() Worker.next()
  check('options with a function from nowhere',not Worker.post(look,0,p) and Worker.on)

  -- The thread forgets what the game forgets.
  local function sizes()
    for _=1,4 do collectgarbage() end
    Worker.clean() step() Worker.next()
    return Worker.held
  end
  look=nil
  local a=sizes()
  local many={}
  for i=1,40 do many[i]=Models.look('human',{skin=0x808080+i,shirt=0x404040}) Worker.post(many[i],0,p) end
  step() Worker.next()
  local b=sizes()
  many=nil
  local c=sizes()
  check('new looks go to the thread',b==a+40,b-a)
  -- The code that records a look can still hold the last one.
  check('old looks leave the thread',c<=a+1,c-a)
  -- The game can forget looks while it tells the thread about older ones.
  do
    local l={{},{}}
    for i=1,40 do local s=Models.look('human',{skin=0x808080+i,shirt=0x606060}) Worker.post(s,0,p) l[i%2+1][i]=s end
    step() Worker.next()
    l[1]=nil for _=1,4 do collectgarbage() end
    local talk=channels[2]
    local push=talk.push
    function talk:push(v) talk.push=push push(self,v) l[2]=nil for _=1,4 do collectgarbage() end end
    Worker.clean() talk.push=push
    c=sizes() c=sizes()
    check('looks that go away at the same time leave the thread',c<=a+1,c-a)
  end
  Worker.stop()
  check('the thread ends',not Worker.on)

  -- The stage. Each figure keeps a picture in each frame, whatever the thread does.
  local function stage()
    package.loaded.stage,package.loaded.worker=nil,nil
    threads,channels,allowed={},{},1e9
    Stage,Worker=require 'stage',require 'worker'
    Stage.load(records,1)
    check('the stage starts its thread',Stage.start() and Worker.on)
    local crowd={}
    for i,name in ipairs{'farmer','orc','wolf','wraith','troll','slime','spider','guard','bat','ogre'} do
      if Cast[name] then crowd[#crowd+1]={x=i,y=0,fx=1,fy=0,look=Models.look(Cast[name].model,Cast[name].o),def={time=1.2}} end
    end
    crowd[1].hero=true
    return crowd
  end
  local now,traced=0,0
  local trace=Models.trace
  Models.trace=function(...) traced=traced+1 return trace(...) end
  -- Show one frame. Return the age of the oldest picture in frames, and the number of pictures that the game traced itself.
  local count=0
  local function frame(crowd,run)
    now,traced,count=now+1/60,0,count+1
    Stage.begin()
    for i,e in ipairs(crowd) do
      e.x=e.x+2.4/60
      local a=Motion.update(e,e.look,now,48)
      e.seen=e.seen or {}
      e.seen[a.key]=count
      Stage.show(a,e.hero and 'soon')
    end
    if run then step() end
    Stage.finish()
    if run then step() end
    local wait=0
    for i,e in ipairs(crowd) do
      local c=e.figure.cell
      check('a figure has a picture',c.id and c.key,i)
      e.late=count-e.seen[c.key]
      if i>1 then wait=math.max(wait,e.late) end
    end
    check('the hero has the picture of this frame',crowd[1].late==0)
    return wait,traced
  end
  local crowd=stage()
  frame(crowd,true)
  check('the first pictures come from the game',traced==#crowd,traced)
  for _=1,8 do frame(crowd,true) end
  local sum=0
  for _=1,40 do local wait,n=frame(crowd,true) sum=sum+n check('one frame between a pose and its picture',wait<=1,wait) end
  check('the thread does all the work',sum==0,sum)
  -- Without time for the thread, the stage takes the jobs back.
  allowed=0
  local worst=0
  for _=1,30 do local wait=frame(crowd,true) worst=math.max(worst,wait) end
  check('a thread without time',worst<=6 and Worker.on,worst)
  allowed=1e9
  for _=1,10 do frame(crowd,true) end
  sum=0 for _=1,20 do local _,n=frame(crowd,true) sum=sum+n end
  check('the thread comes back',sum==0,sum)
  -- When a frame has little free time, a pose can rest while the thread draws the last one. The figures still move.
  check('no pose rests while there is time',Stage.budget==Stage.most and not Stage.rests(crowd[2].figure))
  for _=1,40 do Stage.share(1) end
  frame(crowd,true)
  check('a pose rests when a frame has little time',Stage.budget<Stage.most and Stage.rests(crowd[2].figure))
  worst=0
  for _=1,60 do
    now,count=now+1/60,count+1
    Stage.begin()
    for i,e in ipairs(crowd) do
      e.x=e.x+2.4/60
      local a=e.figure
      if i==1 or not Stage.rests(a) then a=Motion.update(e,e.look,now,24) e.seen[a.key]=count end
      Stage.show(a,e.hero and 'soon')
    end
    step() Stage.finish() step()
    for _,e in ipairs(crowd) do
      if e.figure.cell.key==e.figure.key then e.waits=0 else e.waits=(e.waits or 0)+1 worst=math.max(worst,e.waits) end
    end
  end
  check('a pose that rests waits for one frame',worst<=2,worst)
  -- The game then gets the new pictures in one frame of two. In the other one, each figure keeps its picture, and no pass runs.
  local offs,news,was=0,0,nil
  for i=1,40 do
    now,count=now+1/60,count+1
    Stage.begin(true)
    if i>1 then check('each second frame has no new picture',Stage.off~=was,i) end
    was=Stage.off
    local cells=Stage.stats.cells
    for _,e in ipairs(crowd) do
      e.x=e.x+2.4/60
      local a=Motion.update(e,e.look,now,24)
      e.seen[a.key]=count
      Stage.show(a,e.hero and 'soon')
    end
    step() Stage.finish() step()
    if was then offs=offs+1 check('no pass without new pictures',Stage.stats.cells==cells,i) else news=news+Stage.stats.cells-cells end
    if not was then check('the hero gets a new picture in the other frames',crowd[1].figure.cell.key==crowd[1].figure.key,i) end
  end
  check('the pictures come in one frame of two',offs==20 and news>=40,news)
  for _=1,600 do Stage.share(0) end
  check('the poses go on when there is time again',Stage.budget==Stage.most)
  for _=1,3 do frame(crowd,true) end
  -- A new window clears the page, and each figure gets its picture at once.
  Stage.reset() frame(crowd,true)
  for i,e in ipairs(crowd) do check('a picture after a new window',e.late==0,i) end
  -- The page can also go away while a thread without time has the pose of a figure that stands still.
  allowed=0 frame(crowd,true)
  Stage.reset() Stage.begin()
  for _,e in ipairs(crowd) do Stage.show(e.figure) end
  Stage.finish()
  for i,e in ipairs(crowd) do check('a picture after a new window beside a late thread',e.figure.cell.key==e.figure.key,i) end
  allowed=1e9
  for _=1,3 do frame(crowd,true) end
  -- A figure can change its look while the thread draws the old one.
  local change=Models.look(Cast.knight.model,Cast.knight.o)
  crowd[2].look=change frame(crowd,true) frame(crowd,true) frame(crowd,true) frame(crowd,true)
  check('a new look',crowd[2].figure.cell.look==change and crowd[2].late<=2)
  -- A thread that hangs with a job.
  local take=channels[3].push
  channels[3].push=function() end
  frame(crowd,true)
  for _=1,200 do frame(crowd,true) end
  check('the stage goes on without a thread that hangs',not Worker.on and Worker.why=='no answer',Worker.why)
  sum=0 for _=1,10 do local wait,n=frame(crowd) sum=sum+n check('all pictures without the thread',wait==0) end
  check('the game does all the work',sum>0)
  -- A thread that goes away without a word. The stage takes all jobs back, and then it stops to ask.
  crowd=stage()
  for _=1,10 do frame(crowd,true) end
  allowed,worst=0,0
  for _=1,190 do worst=math.max(worst,(frame(crowd,true))) end
  check('the stage goes on after the thread went away',not Worker.on and Worker.why=='no answer' and worst<=6,worst)
  for _=1,10 do check('no picture is late without the thread',frame(crowd)==0) end
  -- A pose that has a fault in the thread. The game traces this look itself, and the thread goes on.
  crowd=stage()
  for _=1,10 do frame(crowd,true) end
  threads[1].loaded('models').trace=function() error 'a fault in a pose' end
  for _=1,3 do frame(crowd,true) end
  for _=1,10 do local wait,n=frame(crowd,true) check('a fault in a pose',wait==0 and n==#crowd and Worker.on,wait..' '..n) end
  -- A thread with a fault.
  crowd=stage()
  for _=1,10 do frame(crowd,true) end
  channels[3]:push('a fault')
  frame(crowd,true) check('the stage goes on after a fault',not Worker.on and Worker.why=='a fault',Worker.why)
  for _=1,10 do check('no picture is late after a fault',frame(crowd)==0) end
  -- The end of the game.
  crowd=stage() for _=1,5 do frame(crowd,true) end
  Stage.stop() check('the end of the game stops the thread',not Worker.on)
  frame(crowd)
  Models.trace=trace
  package.loaded.stage,package.loaded.worker=nil,nil
  love=before
end
