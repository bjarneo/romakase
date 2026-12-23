-- The war of the two peoples. The director runs only on the level where the hero is. Each level has a row in PLAN: who guards it, who
-- attacks it, and where both stand. The spider people come from the west and the snake people from the east.
-- A side that has 2 fighters or fewer gets new ones at once, at a place that the hero cannot see. So a side never has none.
local C=require 'more.winterway.core'
local W={}
local ffi=require 'ffi'
local floor,min,max,abs,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.pi
local rnd=math.random
local G,World,D,X,P,kit
W.MOST=14                      -- The most bodies of this war on one level, with a queen.
W.HIDE=11                      -- A new fighter comes in at this distance from the hero, or farther away.
W.SHORT=24                     -- The seconds that a body without loot lies on the ground.
W.DUEL={silk=.76,coil=.4}      -- The part of the damage that a fighter of a people does to one of the other people.
W.PACK=3                       -- So many fighters of the war hunt the hero at the same time. The others go on with their war.
local SIZE=64

-- posts are the places of a guard, and he walks from one to the next. front are the goals of an attack, one lane for each fighter. gates are the ways in.
local PLAN={
  {silk={n=4,posts={{25,30},{24,35},{36,31},{39,34},{44,29},{20,33}},gates={{9,32},{12,14},{10,51}},back={{14,31},{16,34}}},
   coil={n=3,front={{41,31},{40,34},{42,28},{41,36}},gates={{54,32},{55,12},{55,51}},back={{50,31},{50,34}}}},
  {silk={n=7,posts={{45,30},{45,36},{47,33},{36,43},{28,43},{20,35},{31,20},{38,21},{22,24}},gates={{9,33},{11,12},{11,53},{33,15}},back={{16,34},{33,17},{20,28}}},
   coil={n=3,siege=6,front={{46,31},{46,35},{45,38},{45,28},{44,41},{43,24}},deep={{34,22},{31,22},{36,22},{30,20},{35,19},{37,23}},gates={{54,34},{54,13},{51,53}},back={{50,33},{50,35}}}},
  {silk={n=7,front={{33,24},{33,22},{33,26},{34,25},{34,23},{32,27},{32,21}},hold={{27,24},{27,22},{27,26},{25,25},{25,23},{24,27},{24,21}},gates={{8,27},{9,49},{10,10},{17,46}},back={{20,25},{20,23},{19,27}}},
   -- A fight between the two rails goes to the middle line.
   middle={25,39,20,29,24.5},
   coil={n=5,front={{31,24},{31,22},{31,26},{30,25},{30,23}},hold={{37,24},{37,22},{37,26},{39,25},{39,23}},gates={{56,25},{56,49},{48,13},{47,46}},back={{44,25},{44,23},{45,27}}}},
  {silk={n=4,siege=7,front={{18,30},{18,34},{19,37},{19,27},{20,40},{20,24},{17,32}},deep={{31,20},{34,21},{29,20},{33,19},{36,22},{28,22},{32,22}},gates={{9,32},{11,12}},back={{14,32},{14,34}}},
   coil={n=6,posts={{20,30},{20,36},{19,33},{27,43},{36,43},{45,35},{31,19},{26,21},{41,23}},gates={{54,33},{54,12},{33,54},{31,13}},back={{48,34},{31,16},{45,28}}}},
  {silk={n=3,front={{36,31},{36,34},{36,29}},gates={{9,31},{11,12},{10,50}},back={{15,31},{15,34}}},
   coil={n=4,posts={{38,31},{39,34},{42,29},{47,33},{27,30},{49,36}},gates={{54,33},{51,10},{34,53}},back={{49,32},{49,35}}}}
}
W.PLAN=PLAN
-- The fighters of each people, in the order in which they come.
local ranks={silk={'silk_blade','silk_drone','silk_drone','silk_blade','silk_drone','silk_drone','silk_blade'},coil={'coil_spear','coil_seer','coil_spear','coil_spear','coil_seer','coil_spear'}}
W.ranks=ranks
local people={silk_drone='silk',silk_blade='silk',silk_matron='silk',coil_spear='coil',coil_seer='coil',coil_mother='coil'}
W.people=people

-- The way ---------------------------------------------------------------------------------
-- A field holds the steps from each tile of a level to a goal. The fields of the posts stay. A hunt around a gorge uses two others in turn.
local fields,number={},0
local queue=ffi.new('int32_t[?]',SIZE*SIZE)
local side={1,0,-1,0,0,1,0,-1}
local function flood(f,x0,y0,gx,gy)
  ffi.fill(f,SIZE*SIZE*2,255)
  if gx<0 or gy<0 or gx>=SIZE or gy>=SIZE then return f end
  local a,n=0,1
  queue[0]=gy*SIZE+gx f[gy*SIZE+gx]=0
  while a<n do
    local i=queue[a] a=a+1
    local x,y=i%SIZE,floor(i/SIZE)
    for k=1,7,2 do
      local u,v=x+side[k],y+side[k+1]
      if u>=0 and v>=0 and u<SIZE and v<SIZE then
        local j=v*SIZE+u
        if f[j]<0 and World.free(x0+u,y0+v) then f[j]=f[i]+1 queue[n]=j n=n+1 end
      end
    end
  end
  return f
end
local function field(l,gx,gy)
  local k=l*4096+gy*64+gx
  local f=fields[k]
  if not f then
    number=number+1
    f=flood(ffi.new('int16_t[?]',SIZE*SIZE),P.levels[l][1],P.levels[l][2],gx,gy)
    fields[k]=f
  end
  return f
end
W.field=field
-- Walk down a field from the place of a body, and return the farthest point that it reaches in a straight line.
local function ahead(m,f,l)
  local x0,y0=P.levels[l][1],P.levels[l][2]
  local x,y=floor(m.x)-x0,floor(m.y)-y0
  if x<0 or y<0 or x>=SIZE or y>=SIZE then return end
  local d=f[y*SIZE+x]
  if d<0 then return end
  local bx,by
  for _=1,6 do
    if d==0 then break end
    local best,u,v=d
    for k=1,7,2 do
      local p,q=x+side[k],y+side[k+1]
      if p>=0 and q>=0 and p<SIZE and q<SIZE then local e=f[q*SIZE+p] if e>=0 and e<best then best,u,v=e,p,q end end
    end
    if not u then break end
    x,y,d=u,v,best
    if World.way(m.x,m.y,x0+x+.5,y0+y+.5,m.r or .3) then bx,by=x0+x+.5,y0+y+.5 elseif bx then break end
  end
  return bx,by,d
end
W.ahead=ahead

-- The fighters -------------------------------------------------------------------------------
local now                      -- The state of the level where the hero is: l, and a row for each side with n, waves and the goals.
W.state=function() return now end
local function alive(k) local n=0 for i=1,#G.mobs do local m=G.mobs[i] if not m.dead and m.people==k and not m.npc then n=n+1 end end return n end
W.alive=alive
-- Give a fighter its place in the war. slot chooses the post or the lane.
local function order(m)
  local row=now[m.people]
  local goals=m.stage and row[m.stage] or row.posts or row.front
  local q=goals[(m.slot-1)%#goals+1]
  m.gx,m.gy=q[1],q[2]
end
local function free(k)
  local used={}
  for i=1,#G.mobs do local m=G.mobs[i] if m.people==k and m.slot and not m.dead then used[m.slot]=true end end
  local n=1 while used[n] do n=n+1 end
  return n
end
-- Bring a fighter in at x,y, in tiles of the level.
local function recruit(k,x,y,id)
  local l=now.l
  local o=P.levels[l]
  local u,v=G.place(o[1]+x+.5+rnd()*1.6-.8,o[2]+y+.5+rnd()*1.6-.8,.3)
  local slot=free(k)
  local m=G.spawn(id or ranks[k][(slot-1)%#ranks[k]+1],u,v)
  m.people,m.slot,m.stage=k,slot,now[k].stage
  m.ai,m.wx=0,nil
  order(m)
  W.side(m)
  now[k].came=now[k].came+1
  return m
end
-- The side of a fighter follows the mood of its people.
function W.side(m)
  local k=m.people
  local mood=C.mood(k)
  if mood=='peace' then m.clan,m.side=nil,'calm'
  else
    m.clan=k
    m.side=mood=='war' and 'foe' or 'calm'
  end
  if mood=='peace' then
    -- The last blow of the war does not land. Without this, a fighter with an old anger goes on.
    m.angry,m.angryT,m.duel,m.target,m.hunt=nil,nil,nil,nil,nil
    G.stopDeed(m)
  elseif m.side=='calm' then
    if m.angry==G.hero then m.angry,m.angryT=nil,nil end
    if m.target==G.hero then m.target,m.hunt=nil,nil end
    if m.deed and m.deed.target==G.hero then G.stopDeed(m) end
  end
end
local function far(x,y) local h=G.hero return (x-h.x)^2+(y-h.y)^2 end
-- True when a place is in the picture of the largest screen, in pixels from the hero.
local function seen(x,y)
  local h=G.hero
  x,y=x-h.x,y-h.y
  return abs(x-y)*16<360 and abs(x+y)*8<300
end
-- Return the way in where a new fighter comes from: outside of the picture, and closest to its people.
-- The second value is true when all of them are close to the hero.
local function entry(k)
  local o=P.levels[now.l]
  local list=now[k].gates
  local best,top
  for i=1,#list do
    local q=list[i]
    local x,y=o[1]+q[1]+.5,o[2]+q[2]+.5
    if not seen(x,y) then return q end
    local d=far(x,y)
    if not top or d>top then best,top=q,d end
  end
  return best,top<W.HIDE*W.HIDE
end
-- The days of a siege: the snake people attack The Silk Camp on one day of four, and the spider people attack The Coil Camp two days later.
function W.siege(l)
  if C.flag 'end' or C.bearer() then return false end
  local d=floor(G.clock/G.DAY)%4
  return l==2 and d==1 or l==4 and d==3
end
-- How many fighters each side has on a level. The end of the war changes the numbers.
function W.numbers(l)
  local row,e=PLAN[l],C.flag 'end'
  local s,c=row.silk.n,row.coil.n
  if e=='peace' then return ({3,5,4,2,2})[l],({2,2,3,5,3})[l] end
  -- The people that won holds the whole road, and the other people comes only in small groups.
  if e=='silk' then return max(4,s),l==4 and 4 or 3 elseif e=='coil' then return l==2 and 4 or 3,max(4,c) end
  if W.siege(l) then s,c=l==4 and row.silk.siege or s,l==2 and row.coil.siege or c if l==2 then s=6 else c=5 end end
  return s,c
end
-- The siege starts or ends, also while the hero is on the level.
local function besiege(l)
  local on=W.siege(l)
  if on==now.siege then return end
  now.siege=on
  for _,k in ipairs{'silk','coil'} do now[k].stage=on and now[k].deep and 'deep' or nil end
  if not on then return end
  G.say(l==2 and 'Horns call in the east. The snake people attack The Silk Camp today.' or 'Horns call in the west. The spider people attack The Coil Camp today.',C.tone[l==2 and 'coil' or 'silk']) G.sound('horn',nil,.7)
end
-- Prepare the two sides for a level, and put the fighters on it.
local function arrive(l)
  local plan=PLAN[l]
  now={l=l,siege=false}
  local s,c=W.numbers(l)
  for k,n in pairs{silk=s,coil=c} do
    local p=plan[k]
    now[k]={n=n,came=0,wave=6+rnd()*6,posts=p.posts,front=p.front,hold=p.hold,deep=p.deep,back=p.back,gates=p.gates}
  end
  besiege(l)
  -- The first fighters stand at their places. The others come through the gates.
  local o=P.levels[l]
  for _,k in ipairs{'silk','coil'} do
    local row=now[k]
    local list=row.hold or row.posts or row.front
    for i=1,row.n do
      local q=list[(i-1)%#list+1]
      if far(o[1]+q[1]+.5,o[2]+q[2]+.5)>64 then recruit(k,q[1],q[2])
      else q=entry(k) recruit(k,q[1],q[2]) end
    end
  end
end
W.arrive=arrive
-- A hero between two armies has at most W.PACK hunters. The others fight the closest enemy in reach, so the war goes on around him.
-- The field duel marks such a fighter, and its enemy stands in the field angry. A fighter that the hero hit stays on him.
local function closest(m)
  local best,q=144,nil
  for i=1,#G.mobs do
    local e=G.mobs[i]
    if e.people and e.clan and e.clan~=m.clan and not e.dead and not e.npc then
      local d=(e.x-m.x)^2+(e.y-m.y)^2
      if d<best then best,q=d,e end
    end
  end
  return q
end
local function share()
  local h=G.hero
  local n,off,on,low,high=0,nil,nil,1e9,-1
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.people and not m.queen and not m.dead and not m.npc then
      if m.duel and (not m.angry or m.angry==h or m.angry.dead or h.shade) then m.duel=nil if m.angry~=h then m.angry=nil end end
      local d=far(m.x,m.y)
      if m.target==h then
        n=n+1
        if d>high and not (m.tagged and G.time-m.tagged<5) then high,off=d,m end
      elseif m.duel and d<low then low,on=d,m end
    end
  end
  if n>W.PACK and off then
    local e=closest(off)
    if e then off.duel,off.angry,off.hunt,off.think=true,e,nil,0 end
  elseif n<W.PACK and on then on.duel,on.angry=nil,nil end
end
W.share=share
-- Look after both sides. This runs two times in a second.
local function direct(dt)
  local l=C.level(G.hero)
  if not l then now=nil return end
  if not now or now.l~=l then arrive(l) end
  besiege(l)
  -- The number of hunters can fall by three in one call, because a whole army can see the hero at once.
  for _=1,3 do share() end
  local s,c=W.numbers(l)
  now.silk.n,now.coil.n=s,c
  local total=0
  for i=1,#G.mobs do local m=G.mobs[i] if m.people and not m.dead and not m.npc then total=total+1 end end
  for _,k in ipairs{'silk','coil'} do
    local row=now[k]
    local n=alive(k)
    row.wave=row.wave-dt
    local most=n<row.n and total<W.MOST
    if most and (n<=2 or row.wave<=0) then
      local q,near=entry(k)
      -- A place in the view of the hero is the last choice.
      if not near or n<=2 then
        for _=1,min(row.n-n,n<=2 and 3 or 2,W.MOST-total) do recruit(k,q[1],q[2]) total=total+1 end
      end
      row.wave=9+rnd()*8
    end
  end
end
-- Where a fighter without a target goes. A guard changes his post, and an attacker stays in his lane.
local function march(m,dt)
  local l=now.l
  m.planT=(m.planT or rnd()*.4)-dt
  if m.planT>0 then return end
  m.planT=.35
  local row=now[m.people]
  if not row then return end
  if m.stage~=row.stage then m.stage=row.stage order(m) end
  local o=P.levels[l]
  local gx,gy=o[1]+m.gx+.5,o[2]+m.gy+.5
  local d=(gx-m.x)^2+(gy-m.y)^2
  if d<2.2 then
    m.wx=nil
    m.stayT=(m.stayT or 5+rnd()*9)-.35
    if m.stayT<=0 and (row.posts or C.flag 'end'=='peace') and not m.stage then
      m.stayT=nil
      local list=row.posts or row.hold or row.front
      local q=list[rnd(#list)]
      -- Two guards do not share a post.
      for i=1,#G.mobs do local e=G.mobs[i] if e~=m and e.people==m.people and e.gx==q[1] and e.gy==q[2] and not e.dead then return end end
      m.gx,m.gy=q[1],q[2]
    end
    m.ai=1
    return
  end
  local x,y=ahead(m,field(l,m.gx,m.gy),l)
  if x then m.wx,m.wy,m.ai,m.run=x,y,1.2,min(m.def.speed,(row.posts and not row.stage) and 1.9 or 2.7) end
end
-- A target behind the gorge or behind a tent needs a way around. Each frame allows one search.
local hunts,turn,searched={ffi.new('int16_t[?]',SIZE*SIZE),ffi.new('int16_t[?]',SIZE*SIZE)},1,-1
local function hunt(m,dt)
  local t=m.target
  if m.wind or (m.pose or 0)>0 or (m.after or 0)>0 then return end
  local d=(t.x-m.x)^2+(t.y-m.y)^2
  if d<4 then m.viaX=nil return end
  m.viaT=(m.viaT or 0)-dt
  if m.viaT<=0 then
    if World.way(m.x,m.y,t.x,t.y,m.r*.9) then m.viaT,m.viaX=.4,nil return end
    if searched==G.time then return end
    searched,m.viaT=G.time,.8
    turn=3-turn
    local l=now.l
    local o=P.levels[l]
    local f=flood(hunts[turn],o[1],o[2],floor(t.x)-o[1],floor(t.y)-o[2])
    local x,y,left=ahead(m,f,l)
    -- A foe on the far side is not worth a long way.
    if not x or left>26 then m.target,m.viaX=nil,nil m.think=1.2 return true end
    m.viaX,m.viaY=x,y
  end
  if m.viaX then
    local a,b=m.viaX-m.x,m.viaY-m.y
    if a*a+b*b<.12 then m.viaT=0 return end
    G.walk(m,a,b,m.def.speed,dt)
    return true
  end
end
-- Fighters of one people keep a step between them, so that the player can count them. A blow or a leap holds a body where it is.
local ROOM,HERO=1.5,3.4         -- The room between two of one people, and the room that a duel leaves to the hero.
local function spread(m,dt)
  if m.deed or (m.root or 0)>0 then return end
  local ax,ay=0,0
  for i=1,#G.mobs do
    local e=G.mobs[i]
    if e~=m and e.people==m.people and not e.dead and not e.npc then
      local x,y=m.x-e.x,m.y-e.y
      local d=x*x+y*y
      if d<ROOM*ROOM then
        d=sqrt(d)
        -- Two bodies on one point leave it in different directions.
        if d<.02 then x,y,d=cos(m.slot or i),sin(m.slot or i),1 end
        local k=(ROOM-d)/ROOM/d
        ax,ay=ax+x*k,ay+y*k
      end
    end
  end
  -- A duel moves away from the hero, so that the player sees himself and those who hunt him.
  local h=G.hero
  if m.target and m.target~=h and not h.shade then
    local x,y=m.x-h.x,m.y-h.y
    local d=x*x+y*y
    if d<HERO*HERO and d>.01 then d=sqrt(d) local k=(HERO-d)/HERO/d*.9 ax,ay=ax+x*k,ay+y*k end
  end
  local q=PLAN[now.l].middle
  if q and m.target then
    local o=P.levels[now.l]
    local x,y=m.x-o[1],m.y-o[2]
    if x>q[1] and x<q[2] and y>q[3] and y<q[4] and abs(y-q[5])>.8 then ay=ay+(q[5]-y)*.09 end
  end
  if ax==0 and ay==0 then return end
  local x,y=m.x+ax*3.4*dt,m.y+ay*3.4*dt
  if World.clear(x,m.y,m.r) then m.x=x end
  if World.clear(m.x,y,m.r) then m.y=y end
end
-- The step of each fighter. The hero as a target needs nothing here, because the game leads each creature to him.
function W.step(m,dt)
  if not m.people or not now or m.npc then return end
  if m.queen then return W.queen and W.queen(m,dt) end
  spread(m,dt)
  local t=m.target
  if t and not t.dead and t~=G.hero then return hunt(m,dt) end
  if not t then march(m,dt) end
end

-- A queen can call more hands than the level has room for. The fighter that is farthest from the hero then leaves.
local function room()
  local n,off,top=0,nil,-1
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.people and not m.dead and not m.npc then
      n=n+1
      local d=far(m.x,m.y)
      if d>top and not m.queen and not m.caller then top,off=d,m end
    end
  end
  if n<=W.MOST or not off then return end
  if seen(off.x,off.y) then G.burst(off.x,off.y,off.z+10,10,150,140,150,1.4) end
  G.stopDeed(off) off.dead=true
end

function W.game(g,k)
  G,kit=g,k
  World,D,X,P=C.World,C.D,C.X,C.P
  -- crowd.lua gives each creature one layout. Its table gets room for the fields of the war too.
  local Crowd=package.loaded.crowd
  if Crowd and Crowd.fields then Crowd.fields[#Crowd.fields+1]='clan people slot stage gx gy planT stayT viaX viaY viaT queen goX goY duel back2 gazeT sipT far drunk wordT melts warmT rod' end
  -- The hero does not hit a neutral fighter by accident. Beside an enemy the blow goes past, and in a quiet place the first one is a warning.
  local warned={silk=-99,coil=-99}
  local function careful(m,n,source)
    if source.pet then return 0 end
    for i=1,#G.mobs do local e=G.mobs[i] if e~=m and (e.x-m.x)^2+(e.y-m.y)^2<36 and G.hostile(e,G.hero) then return 0 end end
    local t=G.time-warned[m.people]
    if t>.35 and t<6 then return n end
    if t>.35 or t<0 then warned[m.people]=G.time G.say('Careful. The '..C.names[m.people]..' let you walk. Strike again to break this.',C.BAD) end
    return 0
  end
  -- A blow of the other people hurts less than one of the hero, so that a duel lasts long enough for somebody who watches.
  local function duel(m,n,source)
    if not source then return n end
    if source.clan then return n*W.DUEL[source.clan] end
    if m.side=='calm' and m.angry~=G.hero and (source==G.hero or source.pet) then return careful(m,n,source) end
    return n
  end
  for id,_ in pairs(people) do X.creatures[id].update,X.creatures[id].harm=W.step,duel end
  -- A creature of one of the peoples that comes on another way, such as a drone that its queen calls.
  G.on('spawn',function(m)
    local k=people[m.mob]
    if not k or m.npc then return end
    m.people=k
    if now and not m.slot then m.slot=free(k) m.stage=now[k].stage order(m) end
    if C.mood then W.side(m) end
    if m.caller and now then room() end
  end)
  G.on('winterway',function() for i=1,#G.mobs do local m=G.mobs[i] if m.people and not m.npc then W.side(m) end end end)
  local t=0
  G.on('update',function(dt)
    if G.hero.y<D.LAND then now=nil return end
    t=t-dt
    if t<=0 then t=.5 direct(.5) end
  end)
  -- A new cave or a new level gets its fighters before the picture opens.
  G.on('visit',function() if G.hero.y>=D.LAND and C.level(G.hero) and (not now or now.l~=C.level(G.hero)) then direct(0) end end)
  G.on('new',function() now=nil end) G.on('load',function() now=nil end)
  -- The bodies of the war. Nobody searches a fighter that the hero did not hit, so it does not lie there for long.
  G.on('kill',function(m,source,mine)
    if not m.people then return end
    if mine and not m.queen then C.victory(m.people) end
    W.fallen=(W.fallen or 0)+1
  end)
  local tidyT=0
  G.on('update',function(dt)
    if not now then return end
    tidyT=tidyT-dt
    if tidyT>0 then return end
    tidyT=1
    local n=0
    for i=#G.bodies,1,-1 do
      local b=G.bodies[i]
      if b.look and not b.hero and not b.prize and (not b.items or #b.items==0) then
        n=n+1
        if b.t>W.SHORT and b.t<=110 then b.t=W.SHORT end
        -- The last 6 lie there, and an older one goes into the ground.
        if n>6 and b.t>1.5 then b.t=1.5 end
      end
    end
  end)
end
return W
