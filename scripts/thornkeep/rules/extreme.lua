-- The extreme test: each act runs with its real creatures, the horde grows and stops at the limit, and no save changes.
return function(kit)
  local G,M,X,check=kit.G,kit.M,kit.X,kit.check
  local files,wrote={},0
  local fs={read=function(n) return files[n] end,write=function(n,t) files[n]=t wrote=wrote+1 return true end,remove=function(n) files[n]=nil return true end,getInfo=function(n) return files[n] and {type='file'} end}
  local stub stub=setmetatable({},{__index=function() return stub end,__call=function() return stub end})
  local old=love
  local clock=0
  local chip={getRendererInfo=function() return 'OpenGL ES','3.1','Mesa','Mali-G31 (Panfrost)' end,getStats=function() return {texturememory=64*1048576,drawcalls=5} end,getWidth=function() return 640 end,getHeight=function() return 480 end}
  love=setmetatable({thread=false,filesystem=fs,math={random=math.random,setRandomSeed=function() end},keyboard={},timer={getTime=function() return clock end},
    graphics=setmetatable(chip,{__index=function() return stub end})},{__index=function() return stub end})
  package.loaded.stress,package.loaded.probe=nil,nil
  local S,U,Probe=require 'stress',require 'ui',require 'probe'
  local pace,title=U.pace,U.toTitle
  local ended
  U.pace,U.toTitle=nil,function() ended=true end
  local print0,write0=print,io.stdout
  local function begin(save,calling,style) G.new(calling,style) M.save() end
  files['realm.sav']='the hero of the player'
  -- slow is the number of creatures that this device can show at the full rate.
  local function play(slow)
    local seen,most={},0
    print=function() end
    S.begin(begin)
    print=print0
    check('the name of the graphics chip',S.gpu=='Mali-G31',S.gpu)
    check('the card with the hardware',S.intro and S.count>0 and S.total>0)
    print=function() end
    for _=1,60*160 do
      if S.card then break end
      local gap=#G.mobs>slow and 1/30 or 1/60
      clock=clock+gap
      local x,y=S.steer(1/60)
      G.update(1/60,x,y)
      S.frame(clock,gap*.6,1/60)
      if S.act then seen[S.i]=true if S.i==5 then most=math.max(most,#G.mobs) end end
      if G.hero.dead or G.hero.shade then break end
    end
    print=print0
    return seen,most
  end
  local seen,most=play(1e9)
  local c=S.card
  check('all five acts',seen[1] and seen[2] and seen[3] and seen[4] and seen[5])
  check('the hero lives',c and not G.hero.shade)
  check('the horde grows to the end',most>=480,most)
  check('a fast device holds the full rate',c and c.held>=460 and c.late==0 and math.abs(c.fps-60)<.5,c and c.held)
  check('no save',files['realm.sav']=='the hero of the player' and files['realm.card']==nil and wrote==1,wrote)
  check('the report',files['extreme.txt'] and files['extreme.txt']:find 'Mali%-G31')
  S.press 'b'
  check('back to the title screen',ended and not S.on and not M.locked and not G.safe)
  seen,most=play(90)
  c=S.card
  check('a slow device ends the horde early',c and most<170 and c.held>=70 and c.held<=100,c and c.held)
  check('the late frames count',c and c.late>0 and c.low<31,c and c.low)
  S.press 'a' check('the test starts again',S.on and S.intro and not S.card)
  S.press 'x' check('the numbers go away',S.hide)
  S.press 'b' check('stop in the middle',not S.on and not M.locked)
  -- With threads, another core reads the files of the device. The numbers come through a channel.
  local lines,runs,given={},true
  local function channel() local l={} lines[#lines+1]=l return {push=function(_,v) l[#l+1]=v end,pop=function() return table.remove(l,1) end} end
  love.thread={newChannel=channel,newThread=function(code) check('the code of the thread',loadstring(code)) return {start=function(_,_,_,files) given=files end,isRunning=function() return runs end} end}
  Probe.start()
  check('no thread, no answer',not Probe.fetch())
  check('a thread reads the files',Probe.away() and type(given.every)=='number' and given.fds and given.clocks)
  local total=Probe.now.total
  check('no new numbers yet',Probe.fetch() and Probe.now.total==total)
  lines[2][1]={cpu=.5,cores={.5},count=1}
  check('new numbers',Probe.fetch() and Probe.now.cpu==.5 and Probe.now.total==total)
  runs=false check('a thread that ended',not Probe.fetch())
  runs=true Probe.away() Probe.rest() check('the end of the thread',lines[3][1]=='stop' and not Probe.fetch())
  U.pace,U.toTitle=pace,title
  love=old
end
