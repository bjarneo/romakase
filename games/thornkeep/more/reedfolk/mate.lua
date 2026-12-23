-- Taru, the hunter who walks beside a hero of the kin. She fights, she waits, and she does not die: she kneels and stands up again.
-- hero.flags.reedfolk_mate is 1 while she walks with the hero, and 2 while she waits in the village.
local C=require 'more.reedfolk.core'
local M={}
local min,max,sqrt=math.min,math.max,math.sqrt
local rnd=math.random
local G,World,X,face,speak,pick
local taru,back=nil,0
local REST=9
M.NAME='Taru'
function M.body() return taru and not taru.dead and not taru.gone and taru or nil end
function M.state() return C.flag 'mate' end
local lines={fight={'On your left.','I have this one.','Now.'},quiet={'The herons are calm. So am I.','I count steps when it is quiet. We are at nine thousand.','Your boots talk a lot.','My mother is Tavren. Do not tell her about the pirates.','I know a song about this. It is long.'},
  up={'I am up.','That was a rest, not a fall.','Tell nobody.'},cave={'No reeds down here. I do not like it.','The dark smells old.'}}
function M.spawn()
  local h=G.hero
  local x,y=G.place(h.x-h.fx*1.3,h.y-h.fy*1.3)
  taru=G.spawn('ashkai_mate',x,y,{side='ally',follow=true,fighter=true,name=M.NAME,mate=true})
  M.grow() taru.hp=taru.max
  return taru
end
-- She grows with the hero, so she stays a help until the last lord.
function M.grow()
  local h,m=G.hero,taru
  local k=1+min(1.6,(G.skillTotal()/400)*.8+(h.max-60)/160)
  if m.grown==k then return end
  m.grown=k
  local share=m.hp/m.max
  local c=X.creatures.ashkai_mate
  m.def=setmetatable({hp=c.hp*k,lo=c.lo*k,hi=c.hi*k,ar=c.ar+k*3},{__index=c})
  m.max=c.hp*k m.hp=m.max*share
end
function M.join() C.set('mate',1) back=0 G.focusT=0 end
function M.wait()
  C.set('mate',2)
  local m=M.body()
  if m then speak(m,'I am at the fire.') m.follow,m.mate=nil,nil m.leaves=G.time+5 end
  taru=nil G.focusT=0
end
-- No blow kills her.
function M.harm(m,amount,source)
  if m.downT then return 0 end
  if source==G.hero then return 0 end
  if amount>=m.hp-1 then
    m.downT=REST m.hp=1 m.hold='kneel' m.meek=REST m.target,m.wind=nil,nil
    if m.deed then G.stopDeed(m) end
    G.word(m,'Down','ff9582') G.sound('thump',m)
    C.once('mate_down','Taru is down. She stands up again after a moment, or when you help her.',C.GOLD)
    return 0
  end
  return amount
end
function M.help(m) m.downT=.01 G.act(G.hero,'kneel',.7) G.sound('heal') end
function M.update(m,dt)
  if m.downT then
    m.downT=m.downT-dt m.meek=max(m.meek or 0,.2)
    if m.downT<=0 then m.downT,m.hold,m.meek=nil,nil,nil m.hp=m.max*.5 speak(m,pick(lines.up)) G.act(m,'raise',.6) end
    return true
  end
  local h=G.hero
  if m.target and not m.fought then m.fought=true if rnd()<.4 then speak(m,pick(lines.fight)) end elseif not m.target and G.quiet>5 then m.fought=nil end
  m.talkT=(m.talkT or 30+rnd()*30)-dt
  if m.talkT<=0 then m.talkT=70+rnd()*80 if G.quiet>8 and not h.shade then speak(m,pick(h.y>=C.LAND and lines.cave or lines.quiet)) end end
  -- She steps aside when the hero walks against her, so she never closes a door.
  local dx,dy=m.x-h.x,m.y-h.y
  local d=dx*dx+dy*dy
  if d<.5 and not m.target and h.moving then
    local s=(dx*-h.fy+dy*h.fx)>=0 and 1 or -1
    World.move(m,(-h.fy*s*.8+h.fx*.35)*dt*4,(h.fx*s*.8+h.fy*.35)*dt*4,.26)
    m.z=World.z(m.x,m.y)
  end
  if m.hp<m.max and not m.target then m.hp=min(m.max,m.hp+m.max*.03*dt) end
  return false
end
function M.data(X,kit)
  kit.mob('ashkai_mate','Taru',170,11,18,7,4.3,.95,2.4,8,0,'ally',{look='ashkai_huntress_spear',folk=true,voice='woman',update=M.update,harm=M.harm,xp=0,deeds={
    {id='thrust',act='heavy',form='line',r=3.2,half=.5,time=.75,rest=.35,wait=4,far=2.8,dmg=1.8,push=.6,shape=false},
    {id='sweep',act='sweep',form='cone',r=2.6,half=1.3,time=1.05,rest=.35,wait=6,far=2.3,dmg=1.2,cut=1,shape=false}}})
end
function M.cast(add,Cast)
  local o={}
  for k,v in pairs(Cast.ashkai_huntress.o) do o[k]=v end
  o.weapon,o.shape,o.quiver='spear','reed_spear',nil
  add('ashkai_huntress_spear',Cast.ashkai_huntress.model,o,60,62)
end
function M.game(g,kit)
  G,World,X,face,speak,pick=g,C.World,C.X,kit.face,kit.speak,kit.pick
  local up=C.offer('Help her up',function(f) M.help(f.mob) end)
  local talk=C.offer('Talk',function() G.open('reedmate') end)
  C.offers[#C.offers+1]=function(h,offer)
    local m=M.body()
    if not m then return end
    local d=sqrt(C.far(m,h))
    if d<1.7 then
      local q=m.downT and up or G.quiet>3 and talk
      if q then q.mob,q.x,q.y,q.name=m,m.x,m.y,m.name offer(d+(q==up and -.5 or .9),m.x,m.y,q) end
    end
  end
  G.on('update',function(dt)
    if taru and (taru.dead or taru.gone) then taru=nil end
    back=back-dt
    if back>0 then return end
    back=1.5
    local h=G.hero
    if M.state()~=1 then return end
    -- She waits ashore while the hero sits in the small boat. Somebody who is in no list any more comes back as a new body.
    local here=0
    for i=#G.mobs,1,-1 do local m=G.mobs[i] if m.mob=='ashkai_mate' and m.mate and not m.dead then if m==taru then here=1 else G.drop(m) table.remove(G.mobs,i) end end end
    if taru and here==0 and not (h.boat or h.ship or h.wings) then taru=nil end
    if taru then
      M.grow()
      -- An open quarrel with the village ends the walk.
      if C.trust.anger>G.time then M.wait() G.say('Taru looks at you, and she walks away.',C.BAD) end
      return
    end
    if h.shade or h.boat or h.ship or h.wings or h.cross or G.quiet<1 then return end
    M.spawn()
  end)
  C.onFresh[#C.onFresh+1]=function() taru,back=nil,1 end
end
return M
