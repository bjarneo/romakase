-- The bull of the maze and the red thread.
-- He walks through the halls and listens. The hero hears his steps through the walls, and he hears the steps of the hero.
-- He lowers his horns, dust falls, and then he runs in one line to the next wall. At a pillar his horns stick for 3 seconds.
-- The map does not work in the maze. The thread of an old woman lies on the ground behind the hero and shows the way back.
-- The maze, the bull and the thread come from an old Greek tale. The pillars, the steps and the candles are our own rules.
local M={}
local C=require 'more.greek.core'
local floor,min,max,abs,sqrt,ceil=math.floor,math.min,math.max,math.abs,math.sqrt,math.ceil
local rnd=math.random
M.STUCK,M.WALL=3,1.2           -- The seconds of a stun at a pillar and at a wall.
M.HIDE=14                      -- The seconds in which he stays in the dark after a shot from the light.
M.LONG=600                     -- The number of tiles that the ball of thread covers.
M.live=nil                     -- The bull that lives now.

local charge={id='charge',act='scrape',form='line',r=12,half=.75,charge=12.5,time=1.45,rest=.8,wait=5,near=2.6,far=12,dmg=2.5,push=2.4,throw=true,sound='greek_scrape',share=2.4}
function M.data(X,kit)
  kit.mob('minotaur','The Minotaur',1000,52,82,14,2.7,1.5,2.6,12,520,'foe',{size=5,body=.55,view=30,voice='minotaur',sounds='greek',gear=1,gifts=1,xp=560,
    boss={days=3,title='He knows each corner, and he hears each step',away='The maze stays silent for %s of play.',again='Someone hears hooves below The Sunken Court again.'}})
  X.creatures.minotaur.deeds={charge,
    {id='gore',act='gore',form='cone',r=2.5,half=.7,time=.95,rest=.7,wait=6,far=2.6,dmg=1.9,push=1.8,throw=true},
    {id='cut',act='sweep',form='cone',r=3.2,half=1.3,time=1.2,rest=.8,wait=6,far=3,cut=2,dmg=2,push=1.2},
    {id='chop',act='heavy',form='line',r=3.9,half=.6,time=1.25,rest=1.1,wait=7,far=3.6,dmg=2.6,push=1,throw=true},
    {id='stomp',act='stomp',form='ring',r=4.2,r0=1.6,time=1.1,rest=.8,wait=11,far=4,below=.6,dmg=1.8,push=1.6,throw=true}}
  X.items.bull_horn.use=function(it,h) return M.blow(it,h) end
end

function M.game(G,kit)
  local World,D,P=C.World,C.D,C.P
  local W=D.W
  local q=P.maze
  local s=q.start
  local x0,y0=q.x0,q.y0
  function M.inside(x,y) return x>=x0 and y>=y0 and x<x0+64 and y<y0+64 end
  -- The first room is safe. pad is the radius of a body.
  function M.safe(x,y,pad) pad=pad or 0 return x>s[1]-pad and x<s[3]+pad and y>s[2]-pad and y<s[4]+pad end
  local safe=M.safe

  -- The way through the halls --------------------------------------------------------------
  -- One field of distances leads to a goal. It changes only when the goal is on another tile.
  local dist,list,open={},{},nil
  local goal
  local function build()
    open={}
    for y=0,63 do for x=0,63 do
      local u,v=x0+x+.5,y0+y+.5
      open[y*64+x]=World.clear(u,v,.55) and not safe(u,v,.7) or false
    end end
  end
  function M.flow(x,y)
    if not open then build() end
    local i=(floor(y)-y0)*64+floor(x)-x0
    if goal==i then return end
    -- A goal at a wall uses the closest open tile.
    if not open[i] then
      local best,k=1e9
      for b=-3,3 do for a=-3,3 do local j=i+b*64+a if open[j] and a*a+b*b<best then best,k=a*a+b*b,j end end end
      if not k then return end
      i=k
      if goal==i then return end
    end
    goal=i
    for k in pairs(dist) do dist[k]=nil end
    list[1],dist[i]=i,0
    local n,at=1,1
    while at<=n do
      local j=list[at] at=at+1
      local d=dist[j]+1
      for k=1,4 do
        local e=k==1 and j+1 or k==2 and j-1 or k==3 and j+64 or j-64
        if open[e] and not dist[e] then n=n+1 list[n]=e dist[e]=d end
      end
    end
  end
  -- The steps from a place to the goal, or nil when no way leads there.
  function M.steps(x,y) return dist[(floor(y)-y0)*64+floor(x)-x0] end
  -- The direction of the next step of a body. It looks some tiles ahead, so the body does not turn at each tile.
  local function lead(m)
    local i=(floor(m.y)-y0)*64+floor(m.x)-x0
    if not dist[i] then
      local best for b=-1,1 do for a=-1,1 do local j=i+b*64+a if dist[j] and (not best or dist[j]<dist[best]) then best=j end end end
      if not best then return end
      return x0+best%64+.5-m.x,y0+floor(best/64)+.5-m.y
    end
    local j,x,y=i
    for _=1,5 do
      local d,e=dist[j]
      if d==0 then break end
      for k=1,4 do local o=k==1 and j+1 or k==2 and j-1 or k==3 and j+64 or j-64 if dist[o] and dist[o]<d then e=o break end end
      if not e then break end
      local u,v=x0+e%64+.5,y0+floor(e/64)+.5
      if x and not World.way(m.x,m.y,u,v,m.r) then break end
      j,x,y=e,u,v
    end
    if x then return x-m.x,y-m.y end
  end
  M.lead=lead

  -- The run -------------------------------------------------------------------------------------
  -- How far he can run, and what ends the way: a pillar, a wall, or nothing.
  local function ahead(m,dx,dy,far)
    for k=1,ceil(far*4) do
      local l=min(far,k*.25)
      local x,y=m.x+dx*l,m.y+dy*l
      if safe(x,y,m.r+.1) then return max(0,l-.25),false end
      if not World.clear(x,y,m.r) then return max(0,l-.25),true end
    end
    return far,false
  end
  M.ahead=ahead
  local function pillar(m,dx,dy)
    for i=1,#P.pillars do
      local e=P.pillars[i]
      local a,b=e[1]-m.x,e[2]-m.y
      local f,w=a*dx+b*dy,abs(a*dy-b*dx)
      if f>0 and f<m.r+1.5 and w<m.r+.55 then return e end
    end
  end
  M.dust={up=6,fall=60,life=1.1,size=3}
  local function rain(x,y,n) for _=1,n do local a,b=x+rnd()*5-2.5,y+rnd()*5-2.5 G.burst(a,b,World.z(a,b)+58+rnd()*14,1,176,164,140,.5,M.dust) end end
  local Marks=require 'marks'
  local function run(m,dt)
    local d=m.deed
    if d and d.row==charge then
      local e=d.marks[1]
      if d.running then
        m.hold,m.pose='charge',0
        m.ran=e
        -- He does not stop where the mark ends. The mark goes on with him to the next wall.
        if d.far>5 then
          e.x,e.y,d.far=e.x+e.dx*4,e.y+e.dy*4,d.far-4
          local far,wall=ahead(m,e.dx,e.dy,15.5-d.far)
          d.blocked=wall
          Marks.stretch(e,max(d.far+.05,d.far+far))
        end
        if safe(m.x+e.dx*.4,m.y+e.dy*.4,m.r+.15) then e.r=d.far end
        m.trackT=(m.trackT or 0)-dt
        if m.trackT<=0 then m.trackT=.16 G.sound('greek_hoof',m,1.2,1.1,26) rain(m.x,m.y,1) G.shake=min(1,G.shake+.05*max(0,1-sqrt(C.far(m,G.hero))/12)) end
      elseif not d.done and e then
        -- The mark ends at the wall, and never in the first room.
        local far,wall=ahead(m,m.fx,m.fy,15.5)
        d.blocked=wall
        if d.t>d.time/2 and abs(e.r-far-m.r)>.2 then Marks.stretch(e,max(.8,far+m.r)) end
        m.dustT=(m.dustT or 0)-dt
        if m.dustT<=0 then m.dustT=.09 rain(m.x,m.y,2) end
      end
      if not d.done then return end
    end
    -- The run is over. m.ran is its mark.
    if m.ran then
      local e=m.ran
      m.ran=nil
      if m.hold=='charge' then m.hold=nil end
      if m.dead then return end
      local far,wall=ahead(m,e.dx,e.dy,.6)
      if not wall then return end
      if m.deed then G.stopDeed(m) end
      local p=pillar(m,e.dx,e.dy)
      m.fx,m.fy=e.dx,e.dy
      m.hold,m.pose='stuck',0
      if p then
        m.stun,m.stuckT=M.STUCK,G.time+M.STUCK
        G.word(m,'Stuck','ffda48') G.sound('greek_crack',m,1,1,24)
        rain(p[1],p[2],14) G.burst(p[1],p[2],World.z(p[1],p[2])+22,18,196,150,110,2.6)
        G.shake=min(1,G.shake+.5)
        p.hit=G.time
        C.once('know_bull','His horns are in the stone. Now is the time.')
        C.set('stuck',(C.flag 'stuck' or 0)+1)
      else m.stun=M.WALL m.stuckT=G.time end
    end
  end
  -- What he does when he does not see the hero.
  local function wander(m,dt)
    local h=G.hero
    if m.hold=='stuck' then m.hold=nil G.act(m,'free',.9) end
    if m.pose>0 then return true end
    local x,y,t,kind=G.listen(m,m.heard or -9)
    if x and not safe(x,y) then
      m.heard=t
      -- A new sound calls him. A small sound far away takes some time.
      m.goX,m.goY,m.goT,m.fast=x,y,G.time+14,true
      if G.time>(m.cockT or 0) then m.cockT=G.time+7 G.face(m,x,y) G.act(m,'listen',.9) return true end
    end
    if not m.goX or G.time>m.goT then
      -- A hall that is not far from the hero. So his steps are always somewhere in the dark.
      local best,bx,by=1e9
      for _=1,6 do
        local r=P.rooms[rnd(#P.rooms)]
        local d=abs(sqrt((r[1]-h.x)^2+(r[2]-h.y)^2)-9-rnd()*6)
        -- A room where he stands is no new goal.
        if d<best and (r[1]-m.x)^2+(r[2]-m.y)^2>49 and not safe(r[1]+.5,r[2]+.5,1) then best,bx,by=d,r[1]+.5,r[2]+.5 end
      end
      if not bx then local r=P.rooms[rnd(#P.rooms)] bx,by=r[1]+.5,r[2]+.5 end
      m.goX,m.goY,m.goT,m.fast=bx,by,G.time+30,nil
    end
    M.flow(m.goX,m.goY)
    local n=M.steps(m.x,m.y)
    if n and n<2 then
      m.goX,m.fast=nil,nil
      G.act(m,rnd()<.5 and 'listen' or 'sniff',2.6)
      return true
    end
    local dx,dy=lead(m)
    if dx then kit.walk(m,dx,dy,m.fast and 3 or 1.7,dt) else m.goX=nil end
    return true
  end
  -- A hunt goes through the halls too, so he does not stand at a wall.
  local function hunt(m,t,dt)
    if m.hold=='stuck' then m.hold=nil G.act(m,'free',.9) return true end
    if t~=G.hero then
      -- He leaves the woman and the beasts of the hero alone while they are in the light.
      if safe(t.x,t.y,.4) then m.target=nil m.coldT=G.time+3 return true end
      return false
    end
    if safe(t.x,t.y,.4) then
      -- The hero is in the light of the candles. He waits at its edge for a moment, and then he goes away.
      m.target=nil m.coldT=G.time+5
      if G.time>(m.snortT or 0) then m.snortT=G.time+8 G.act(m,'snort',1.6) G.say('He stops at the edge of the light. He does not come in.',C.PALE) end
      m.goX=nil
      return true
    end
    m.seenT=World.sight(m.x,m.y,t.x,t.y) and G.time or m.seenT or G.time
    if G.time-m.seenT>.35 then
      -- He lost sight of the hero. He goes to the place where he heard him last.
      if G.time-m.seenT>3.5 or t.sneak then m.target=nil m.goX,m.goY,m.goT,m.fast=t.x,t.y,G.time+9,true return true end
      if m.pose<=0 then M.flow(t.x,t.y) local dx,dy=lead(m) if dx then kit.walk(m,dx,dy,m.def.speed*1.1,dt) end end
      return true
    end
    -- A straight hall is the best place for a run.
    local d=sqrt(C.far(m,t))
    if not m.wind and m.pose<=0 and (m.ability or 0)<=.4 and d>3.2 and d<14 and (m.waits and m.waits.charge or 0)<G.time then
      local far=ahead(m,(t.x-m.x)/d,(t.y-m.y)/d,d)
      if far>=d-1 then m.ability=0 G.startDeed(m,charge,t,d) return true end
    end
    return false
  end
  -- A hero can shoot over the gorge from the light. Then the bull goes to a far room, and his wounds close there.
  local closes={up=34,life=1,fall=6,size=3}
  local function hide(m)
    if not m.hideX then
      local far=0
      for i=1,#P.rooms do
        local r=P.rooms[i]
        local d=(r[1]-s[1])^2+(r[2]-s[2])^2
        if d>far and not World.sight(r[1]+.5,r[2]+.5,G.hero.x,G.hero.y) then far,m.hideX,m.hideY=d,r[1]+.5,r[2]+.5 end
      end
      G.say('He goes back into the dark, and his wounds close there. Nobody beats him from the light.','f0c0ff')
    end
    m.hideT=G.time+M.HIDE
    if m.hideX then m.goX,m.goY,m.goT,m.fast=m.hideX,m.hideY,m.hideT,true end
  end
  local function update(m,dt)
    M.live=m
    if not M.inside(m.x,m.y) then return false end
    if m.hideT then
      local h=G.hero
      if G.time>m.hideT or not safe(h.x,h.y,.4) then m.hideT,m.hideX,m.goX=nil,nil,nil
      else
        m.target,m.heard=nil,G.time
        if m.hideX and not m.goX then m.goX,m.goY,m.goT=m.hideX,m.hideY,m.hideT end
        if m.hp<m.max and not World.sight(m.x,m.y,h.x,h.y) then
          m.hp=min(m.max,m.hp+m.max*.08*dt)
          if rnd()<dt*12 then G.burst(m.x,m.y,m.z+rnd()*60,1,150,240,130,1.1,closes) end
        end
        return wander(m,dt)
      end
    end
    if (m.coldT or 0)>G.time then m.target=nil end
    -- A step into the light never happens. He goes back to the hall.
    if safe(m.x,m.y,m.r) then
      m.goX,m.goY,m.goT=q.boss[1],q.boss[2],G.time+20 M.flow(m.goX,m.goY)
      local best,bx,by=1e9 for i,o in pairs(open) do if o then local x,y=x0+i%64+.5,y0+floor(i/64)+.5 local d=(x-m.x)^2+(y-m.y)^2 if d<best then best,bx,by=d,x,y end end end
      if bx then m.x,m.y=bx,by m.z=World.z(bx,by) end
      return true
    end
    if m.target and hunt(m,m.target,dt) then return true end
    if not m.target then
      -- Look for the hero each quarter of a second, as the other creatures do.
      m.think=m.think-dt
      if m.think<=0 then
        m.think=.25
        local h=G.hero
        local d=sqrt(C.far(m,h))
        if (m.coldT or 0)<G.time and G.hostile(m,h) and not safe(h.x,h.y,.4) and d<(h.sneak and 4.5 or 13) and World.sight(m.x,m.y,h.x,h.y) then
          m.target,m.alert,m.seenT=h,6,G.time
          if not m.met then m.met=true G.face(m,h.x,h.y) G.act(m,'roar',1.2) G.shake=min(1,G.shake+.4) C.set('seen_bull',true) return true end
          G.voice(m,'call')
        end
      end
      if not m.target then return wander(m,dt) end
      return true
    end
    return false
  end
  -- While the horns are in the stone, each blow is hard, and a blow from behind is harder.
  local function harm(m,amount,source,o)
    if m.hold=='stuck' and (m.stuckT or 0)>G.time and source then
      local back=C.front(m,source.x,source.y)<-.2
      if G.time>(m.wordAt or 0) then m.wordAt=G.time+.8 G.word(m,back and 'Behind x2' or 'Stuck x1.5','ffda48') end
      return amount*(back and 2 or 1.5)
    end
    if source and source==G.hero and safe(source.x,source.y) then hide(m) return amount end
    if source and source==G.hero then m.heard=nil m.goX,m.goY,m.goT,m.fast=source.x,source.y,G.time+12,true end
    return amount
  end
  local c=C.X.creatures.minotaur
  c.update,c.harm=update,harm

  -- His steps -----------------------------------------------------------------------------------
  local px,py,way=0,0,0
  G.on('update',function(dt)
    local h=G.hero
    if h.y<C.LAND or not M.inside(h.x,h.y) then M.live=nil return end
    local m
    for i=1,#G.mobs do local e=G.mobs[i] if e.mob=='minotaur' and not e.dead then m=e break end end
    M.live=m
    if not m then return end
    run(m,dt)
    if m.hold=='stuck' and (m.stun or 0)<=0 and m.stuckT and G.time>m.stuckT+.1 and not m.deed and m.pose<=0 then m.hold=nil G.act(m,'free',.9) end
    -- One step for each 1.3 tiles. Stone carries the sound, so it comes through the walls, and dust falls close to him.
    local d=sqrt((m.x-px)^2+(m.y-py)^2)
    px,py=m.x,m.y
    if d<2 and not (m.deed and m.deed.running) then way=way+d end
    if way>1.3 then
      way=0
      local l=sqrt(C.far(m,h))
      G.sound('greek_hoof',m,1.1,.9+rnd()*.14,34)
      if l<9 then
        G.shake=min(1,G.shake+.05*(1-l/9))
        if rnd()<.7 then rain(h.x+(m.x-h.x)*.3,h.y+(m.y-h.y)*.3,1) end
      end
    end
  end)
  G.on('kill',function(m,_,mine)
    if m.mob~='minotaur' then return end
    m.hold=nil
    if not mine then return end
    C.set('bull',(C.flag 'bull' or 0)+1)
    M.prize={x=m.x,y=m.y}
  end)
  G.on('update',function()
    local e=M.prize
    if not e then return end
    M.prize=nil
    local gifts={}
    if not (G.hero.named and G.hero.named.maze_axe) then gifts[#gifts+1]=G.relic 'maze_axe' end
    gifts[#gifts+1]=G.item('bull_horn')
    for _,b in ipairs(G.bodies) do if b.prize=='minotaur' and abs(b.x-e.x)+abs(b.y-e.y)<.1 then for _,it in ipairs(gifts) do b.items[#b.items+1]=it end return end end
    C.trove(e.x,e.y,'The Minotaur',gifts)
  end)

  -- The horn ----------------------------------------------------------------------------------------
  function M.blow(it,h)
    local wait=(C.flag 'hornT' or 0)-h.play
    if wait>0 then G.say('Your lungs need '..G.span(wait)..' more.',C.BAD) G.sound('deny') return false end
    C.set('hornT',floor(h.play+180))
    G.act(h,'whistle',1.4) G.sound('greek_horn',h) G.shake=min(1,G.shake+.5)
    local n=0
    for _,m in ipairs(G.mobs) do
      if not m.dead and not m.pet and G.hostile(m,h) and C.far(m,h)<72 and not (m.boss or m.def.lord or m.def.boss) then m.fear=4.5 m.target=nil n=n+1 end
    end
    G.burst(h.x,h.y,h.z+20,26,230,210,160,4)
    G.say(n>0 and 'They hear a bull, and they run.' or 'It sounds like something large that is very alone.',C.GOLD)
    return true
  end

  -- The thread ---------------------------------------------------------------------------------------
  -- hero.flags.greek_thread is a list with the numbers of tiles. Each tile lies beside the one before it, so the line has no gap.
  local lastTile
  function M.thread() local f=G.hero.flags return f and f.greek_thread end
  local function near(a,b) local d=abs(a%W-b%W)+abs(floor(a/W)-floor(b/W)) return d==1 end
  local function add(l,i)
    for k=#l,1,-1 do if l[k]==i then for j=#l,k+1,-1 do l[j]=nil end return true end end
    if #l>=M.LONG then
      if not M.told then M.told=true G.say('The ball of thread is empty. Follow the thread back, and it is full again.',C.BAD) end
      return false
    end
    l[#l+1]=i
    return true
  end
  -- Join two tiles over open ground, for a hero who rolls or jumps.
  local back,row={},{}
  local function bridge(l,a,b)
    if not open then build() end
    for k in pairs(back) do back[k]=nil end
    row[1],back[a]=a,a
    local n,at=1,1
    while at<=n and not back[b] and n<2400 do
      local j=row[at] at=at+1
      for k=1,4 do
        local e=k==1 and j+1 or k==2 and j-1 or k==3 and j+W or j-W
        if not back[e] and M.inside(e%W,floor(e/W)) and World.free(e%W+.5,floor(e/W)+.5) then back[e]=j n=n+1 row[n]=e end
      end
    end
    if not back[b] then return false end
    local way={} local j=b while j~=a do way[#way+1]=j j=back[j] end
    for k=#way,1,-1 do if not add(l,way[k]) then return false end end
    return true
  end
  function M.lay(x,y)
    local l=M.thread()
    local i=World.at(x,y)
    if not l or i==lastTile then return end
    lastTile=i
    if not World.free(floor(x)+.5,floor(y)+.5) then return end
    if #l==0 then l[1]=i return end
    local e=l[#l]
    if e==i then return end
    if near(e,i) then add(l,i) return end
    if not bridge(l,e,i) and safe(x,y) then for k=#l,1,-1 do l[k]=nil end l[1]=i end
  end
  function M.give()
    G.hero.flags=G.hero.flags or {}
    G.hero.flags.greek_thread={}
    C.set('yarn',true) M.told=nil lastTile=nil
  end
  G.on('update',function()
    local h=G.hero
    if h.y>=C.LAND and not h.shade and M.thread() and M.inside(h.x,h.y) then
      M.lay(h.x,h.y)
      if safe(h.x,h.y) then M.told=nil end
    end
  end)
  -- A damaged list keeps the part that has no gap.
  G.on('load',function(h)
    lastTile=nil
    local l=h.flags and h.flags.greek_thread
    if l==nil then return end
    if type(l)~='table' then h.flags.greek_thread=C.flag 'yarn' and {} or nil return end
    local good={}
    for k=1,M.LONG do
      local i=l[k]
      if type(i)~='number' or i~=floor(i) or not M.inside(i%W,floor(i/W)) or not World.free(i%W+.5,floor(i/W)+.5) or k>1 and not near(good[k-1],i) then break end
      good[k]=i
    end
    h.flags.greek_thread=good
  end)
end
function M.fresh() M.live,M.prize,M.told=nil,nil,nil if C.P then for _,p in ipairs(C.P.pillars) do p.hit=nil end end end
return M
