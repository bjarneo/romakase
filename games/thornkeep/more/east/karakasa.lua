-- The karakasa: an old umbrella on one leg, with one eye and a long tongue. It hops three times, and then it opens with a snap. The snap
-- pushes the hero away, and the open paper stops arrows. While it is open, it floats down slowly and cannot turn.
-- A broken one lies near the brook. A hero who repairs it has a friend, and the friend keeps the rain off.
local C=require 'more.east.core'
local R={}
local min,max,sqrt,sin,cos,pi=math.min,math.max,math.sqrt,math.sin,math.cos,math.pi
local rnd=math.random
local G,World
local HOPS,FLOAT,RISE=3,3.2,30
R.FLOAT=FLOAT
R.OVER=16                      -- The height of the friend over the hero in the rain, in pixels.
local paper={up=30,life=.8,fall=30}
local snap,help,mine
local function wet() return G.weather.show=='rain' and G.hero.y<C.LAND end
R.wet=wet
local function state(m) local q=m.east if not q then q={hops=0,rest=0} m.east=q end return q end
local function opened(m)
  local q=state(m)
  q.open,q.last=FLOAT,-1
  m.hold='float'
  q.fx,q.fy=m.fx,m.fy
  G.sound('east_snap',m)
  G.burst(m.x,m.y,m.z+26,10,232,214,180,1.6,paper)
end
function R.opened(m) return m.east and m.east.open and true or false end
-- It floats down. It drifts to the place that it looked at, and it cannot turn.
local function float(m,q,dt)
  q.open=q.open-dt
  local u=q.open/FLOAT
  m.fx,m.fy=q.fx,q.fy
  m.hop=RISE*u*u*(3-2*u)+2*sin(G.time*3)*u
  m.hold='float'
  World.move(m,q.fx*.95*dt+sin(G.time*2.2)*.25*dt,q.fy*.95*dt,m.r) m.z=World.z(m.x,m.y)
  if q.open>0 then return true end
  q.open,m.hop,m.hold=nil,nil,nil
  q.hops=0 q.rest=G.time+1.2
  G.act(m,'shake',1.1) G.sound('east_wood',m)
  return true
end
function R.update(m,dt)
  local q=state(m)
  if q.open then return float(m,q,dt) end
  local air,landed=C.hopping(m,dt)
  if air then return true end
  if landed then q.hops=q.hops+1 G.sound('east_wood',m,.8,1+q.hops*.12) G.burst(m.x,m.y,m.z+2,4,170,190,200,1,{up=22,life=.4}) end
  if m.pose>0 then return true end
  local h=G.hero
  local t=m.target
  if t and (t.dead or t.gone or not G.hostile(m,t) or t==h and h.shade) then t,m.target=nil,nil end
  m.think=m.think-dt
  if not t and m.think<=0 then m.think=.35 t=G.eastChoose(m) if t and G.dist(m,t)<8 then m.target=t m.hold=nil G.act(m,'cheer',.9) G.voice(m,'call',1,true) return true end t=nil end
  if not t then
    -- It stands beside the way and looks like an umbrella that somebody forgot.
    m.hold='sleep'
    return true
  end
  m.hold=nil
  local d=G.dist(m,t)
  if d>12 then m.target=nil return true end
  if G.time<q.rest then G.face(m,t.x,t.y) return true end
  if q.hops>=HOPS and d<2.5 then
    G.startDeed(m,snap,t,d) q.hops=0
    C.once('snap','Three hops, and then it opens. Stay away from the paper.')
    return true
  end
  if d<1.9 and m.cool<=0 and rnd()<.5 and q.hops<HOPS then G.startDeed(m,m.def.deeds[2],t,d) m.cool=2 return true end
  -- Three small hops on one leg. The knee bends low before each one.
  local a=q.hops>=HOPS and 0 or (rnd()-.5)*1.2
  local dx,dy=t.x-m.x,t.y-m.y
  local l=max(.1,sqrt(dx*dx+dy*dy))
  dx,dy=dx/l*cos(a)-dy/l*sin(a),dx/l*sin(a)+dy/l*cos(a)
  local far=l>1.5 and min(1.35,l-.9) or .7
  if not C.hop(m,m.x+dx*far,m.y+dy*far,1.35,.22,.3,14) then
    q.hops=q.hops+1 G.act(m,'bounce',.6)
  end
  return true
end
function R.harm(m,n,source,o)
  local q=m.east
  if not (q and q.open) then return n end
  -- The open paper stops each arrow. A blade goes into the paper, but its back is only thin wood.
  if o and o.arrow then G.word(m,'Stopped','b8d8f0') G.sound('block',m,.6) C.once('arrow','The open paper stops your arrow.') return C.stop(o) end
  if source and C.front(m,source.x,source.y)>.1 then G.word(m,'Paper','e8dcc0') return n*.3 end
  if source then G.word(m,'From behind','ffda48') return n*1.7 end
  return n
end

-- The friend ----------------------------------------------------------------------------------
-- hero.flags.east_umbrella is 1 while it follows the hero, and 2 while it waits at the brook.
function R.mine() return C.flag 'umbrella' end
local place
local function follow(m,dt)
  local q=state(m)
  local h=G.hero
  if q.open then
    -- It opens beside the hero in a fight.
    return float(m,q,dt)
  end
  if C.flag 'umbrella'==1 and wet() and not h.shade and not h.boat and not h.mount and not h.wings and (G.quiet>3) then
    -- In the rain it hangs in the air over the hero.
    m.eastHop,m.jump=nil,nil
    local x,y=h.x-.12,h.y-.12
    local k=min(1,dt*(q.over and 14 or 4))
    m.x,m.y=m.x+(x-m.x)*k,m.y+(y-m.y)*k
    m.z=World.z(m.x,m.y)
    if not q.over and (m.x-x)^2+(m.y-y)^2<.3 then q.over=true G.sound('east_snap',m,.5) C.once('dry','The rain drums on the paper over your head. You stay dry, and you rest well.') end
    -- The paper is just over his head, and the leg is behind him.
    q.lift=min(R.OVER,(q.lift or 0)+dt*50) m.hop=q.lift+1.5*sin(G.time*2.4)
    m.hold='float' m.fx,m.fy=h.fx,h.fy
    return true
  elseif q.lift then
    q.lift=q.lift-dt*60 q.over=nil m.hop=max(0,q.lift)
    if q.lift>0 then return true end
    q.lift,m.hop,m.hold=nil,nil,nil
    m.x,m.y=G.place(m.x+.5,m.y+.5,m.r)
  end
  local air,landed=C.hopping(m,dt)
  if air then return true end
  if landed then G.sound('east_wood',m,.4) end
  if m.pose>0 then return true end
  m.hold=nil
  -- A foe close to the hero gets the snap.
  q.look=(q.look or 0)-dt
  if q.look<=0 then
    q.look=.4
    if G.time>(q.ready or 0) then
      for i=1,#G.mobs do local e=G.mobs[i] if (e.side=='foe' or e.side=='hunter') and not e.dead and e.target==h and G.dist(e,m)<2.2 and G.hostile(e,h) then q.ready=G.time+9 G.startDeed(m,help,e,G.dist(e,m)) return true end end
    end
  end
  local gx,gy=h.x,h.y
  if C.flag 'umbrella'~=1 then gx,gy=place.x,place.y end
  local d=sqrt((gx-m.x)^2+(gy-m.y)^2)
  if d>(C.flag 'umbrella'==1 and 2.1 or .8) then
    if d>13 or (q.stuck or 0)>5 then
      q.stuck=0
      local x,y=G.place(gx-h.fx*1.2,gy-h.fy*1.2,m.r)
      G.burst(m.x,m.y,m.z+16,8,232,214,180,1,paper) m.x,m.y,m.z=x,y,World.z(x,y)
      return true
    end
    local far=min(d>5 and 2.4 or 1.5,d-1.3)
    if not C.hop(m,gx,gy,max(.5,far),d>4 and .05 or .16,.28,14) then q.stuck=(q.stuck or 0)+dt*3 G.act(m,'bounce',.5) end
    return true
  end
  q.stuck=0
  G.face(m,h.x,h.y)
  q.idle=(q.idle or 3)-dt
  if q.idle<=0 then q.idle=4+rnd()*6 G.act(m,({'look','taste','spin','cheer','bounce'})[rnd(5)],1.4) end
  return true
end
function R.repair()
  if G.count 'fabric'<2 or G.count 'log'<1 then G.say('Its paper is torn, and its leg is broken. You need 2 Fabric and 1 Log.',C.BAD) G.sound('deny') return end
  C.mkit.work(1.6,function()
    if C.flag 'umbrella' or G.count 'fabric'<2 or G.count 'log'<1 then return false end
    G.take('fabric',2) G.take('log',1)
    C.set('umbrella',1)
    World.set(place.tx,place.ty,0)
    local m=R.friend()
    G.act(m,'cheer',1.6) G.voice(m,'call',1,true)
    G.burst(place.x,place.y,World.z(place.x,place.y)+20,18,244,220,150,2,paper)
    G.sound('triumph')
    G.say('One eye opens in the paper. It hops around you two times. It wants to come along.',C.GOLD)
    G.hero.honour=G.hero.honour+4
    return false
  end)
end
R.list=nil
function R.friend()
  local h=G.hero
  local x,y
  if C.flag 'umbrella'==1 and (R.list or (h.x-place.x)^2+(h.y-place.y)^2>40) then x,y=G.place(h.x-h.fx,h.y-h.fy,.26) else x,y=G.place(place.x,place.y,.26) end
  local m=G.spawn('karakasa_friend',x,y,{follow=true})
  -- Foes leave it alone. No blow hurts it, so a foe that fights it would never come to the hero.
  m.name,m.calm,m.deeds='Your umbrella',true,mine
  R.pal=m
  return m
end
function R.data(X,kit)
  snap={id='snap',act='snap',form='circle',r=2.3,kind='wind',time=.75,rest=.3,wait=9,far=2.2,dmg=.7,push=3,hit={magic=false},sound='east_creak',land=opened}
  help={id='snap',act='snap',form='circle',r=2.3,kind='wind',time=.75,rest=.3,wait=9,far=2.2,dmg=.8,push=2.6,hit={magic=false},land=opened}
  R.snap,R.help=snap,help
  -- The friend has its blow in a list of its own, because it never fights the hero.
  mine={help}
  kit.mob('karakasa','Karakasa',92,8,14,4,3.6,1.2,1.4,8,16,'foe',{size=2,xp=46,voice='karakasa',light={255,190,120,26},update=R.update,harm=R.harm,drops={{'fabric',1,3},{'log',1,1},{'old_paper',1,1,.35}},
    deeds={snap,{id='lick',act='lick',form='cone',r=2.5,half=.4,kind='water',time=.8,rest=.35,wait=4,far=2.4,dmg=.8,hit={magic=false,push=0,slow=1.2}}}})
  kit.mob('karakasa_friend','Karakasa',9999,8,13,4,4,1.2,1.4,6,0,'ally',{size=2,xp=0,voice='karakasa',light={255,214,140,54},update=follow,harm=function() return 0 end})
  kit.supply('old_paper','Oiled Paper','old_paper',28,.1,{kind='good',text='Rain runs off it. It twitches when you laugh.'})
end
function R.game(g)
  G,World=g,C.World
  local q=C.P.umbrella
  for _,f in ipairs(C.P.finds) do if f.key=='umbrella' then q=f end end
  place={x=q.x+.5,y=q.y+.5,tx=q.x,ty=q.y}
  R.place=place
  -- One that dies in the air falls down from there.
  G.on('kill',function(m) if m.mob=='karakasa' and m.east and m.east.open then m.lift=(m.lift or 0)+(m.hop or 0) end end)
  G.gates.east_rain=function() return G.weather.show=='rain' and (C.hour()>19.5 or C.hour()<5.5) end
  C.acts.umbrella={r=1.8,label='Repair',able=function() return not C.flag 'umbrella' end,use=function() R.repair() end}
  local slow=0
  G.on('update',function(dt)
    local h=G.hero
    local m=R.pal
    if m and m.east and m.east.over and wet() and not h.shade and (h.poisonT or 0)<=0 and h.hp<h.max then
      -- Dry clothes: the wounds close faster, and the breath comes back.
      if not (require('more.east.ushi').fevered()) then h.hp=min(h.max,h.hp+dt*2.2) end
      h.stam=min(h.maxStam,h.stam+dt*8)
    end
    slow=slow-dt
    if slow>0 then return end
    slow=.5
    if m and (m.dead or m.gone) then m,R.pal=nil,nil end
    local u=C.flag 'umbrella'
    if u and World.name(World.at(place.tx,place.ty))=='oldumbrella' then World.set(place.tx,place.ty,0) end
    if not u or h.shade then if m then C.remove(m) R.pal=nil end return end
    local away=h.boat or h.mount or h.wings or h.ship
    if u==1 then
      if away then if m then C.remove(m) R.pal=nil end R.list=true
      elseif not m then R.friend() R.list=true
      elseif not World.together(m.x,m.y,h.x,h.y) or (m.x-h.x)^2+(m.y-h.y)^2>600 then C.remove(m) R.pal=nil end
    else
      local near=(h.x-place.x)^2+(h.y-place.y)^2<700
      if near and not m then R.friend() elseif m and not near then C.remove(m) R.pal=nil end
    end
  end)
end
function R.deeds()
  local row={kind='east',label='Wait at the brook',name='Your umbrella',run=function(f)
    local m=f.mob
    G.face(m,G.hero.x,G.hero.y)
    if C.flag 'umbrella'==1 then C.set('umbrella',2) G.act(m,'look',1.2) G.say('It hops to its place at the brook and waits there.',C.PALE)
    else C.set('umbrella',1) R.list=nil G.act(m,'cheer',1.4) G.voice(m,'call',1,true) G.say('It comes along again.',C.GOLD) end
  end}
  G.on('focus',function(h,offer)
    local m=R.pal
    if not m or m.dead or m.gone or G.quiet<3 or m.east and (m.east.lift or m.east.open) then return end
    local d=G.dist(m,h)
    if d<1.35 and C.front(h,m.x,m.y)>.5 then
      row.mob,row.x,row.y,row.label=m,m.x,m.y,C.flag 'umbrella'==1 and 'Wait at the brook' or 'Come along'
      offer(d+1.2,m.x,m.y,row)
    end
  end)
end
function R.fresh() R.pal,R.list=nil,nil if place then if C.flag 'umbrella' then World.set(place.tx,place.ty,0) else World.set(place.tx,place.ty,'oldumbrella') end end end
return R
