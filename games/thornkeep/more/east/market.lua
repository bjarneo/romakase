-- The night market of the Lantern Isles. It opens on one evening of each 4 days, with paper lanterns, food, a dance and masks.
-- A stranger with a tail buys and sells there. No foe comes near while the lanterns burn.
local C=require 'more.east.core'
local R={}
local floor,min,max,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local rnd=math.random
local G,World,P
local EACH,DAYNO,FROM,TO=4,3,17.5,24
R.EACH,R.DAYNO,R.FROM,R.TO=EACH,DAYNO,FROM,TO
R.CALM=24                      -- No foe comes closer than this to the drum.
R.open=false
local forced
-- The market opens at half past 5 in the evening and closes at midnight.
function R.time() if forced~=nil then return forced end return C.day()%EACH==DAYNO and G.hour()>=FROM and G.hour()<TO end
-- The trial scene and the tests can open and close it by hand. nil gives the clock back.
function R.fair(v) forced=v end
-- The number of days until the next market. 0 is today, before the end of the evening.
function R.days() local d=(DAYNO-C.day())%EACH if d==0 and G.hour()>=TO then d=EACH end return d end
local sparks={up=22,life=1.2,fall=-14}
local function dress(v)
  for _,q in ipairs(P.stalls) do local name=v and 'stall_open' or 'stall_shut' if World.name(World.at(q[1],q[2]))~=name then World.set(q[1],q[2],name) end end
  for _,q in ipairs(P.lamps) do local name=v and 'paperlantern_lit' or 'paperlantern' if World.name(World.at(q[1],q[2]))~=name then World.set(q[1],q[2],name) end end
end
local function near(r) local h=G.hero return h.y<C.LAND and (h.x-P.x)^2+(h.y-P.y)^2<r*r end
-- The stranger does not walk home.
local function fox(m)
  G.burst(m.x,m.y,m.z+16,22,255,190,110,1.8,sparks) G.sound('spell',m)
  local f=G.spawn('fox_nine',m.x,m.y,{side='calm',summon=6,eastGone=G.time+5})
  f.angry=G.hero f.angryT=6
  R.tail=f
  C.once('fox','The stranger was a fox. She looks back one time, and nine tails go into the dark.')
end
function R.change(v)
  R.open=v
  dress(v)
  if v then
    if near(60) then G.populate() G.sound('greek_drum',{x=P.x,y=P.y},1,1.3,40) end
    if near(90) and not G.hero.shade then G.say('Paper lanterns burn on the Lantern Isles. The night market is open.',C.GOLD) end
  else
    local here=near(40)
    for i=#G.mobs,1,-1 do
      local m=G.mobs[i]
      if m.npc and m.npc.on=='east_market' then
        if here and m.npc.role=='east_stranger' and not m.dead then fox(m) end
        C.remove(m)
      end
    end
    R.dance=nil
    if here then G.say('The lanterns go out one after the other. The market comes again in 4 days.',C.PALE) end
  end
end

-- The dance --------------------------------------------------------------------------------------
-- The hero joins the circle for 8 beats. He goes around the drum with the others.
local BEAT,BEATS=.8,8
R.BEAT,R.BEATS=BEAT,BEATS
function R.join()
  local h=G.hero
  if h.mount or h.boat or R.dance then return false end
  R.dance={t=0,n=0,a=atan2(h.y-P.y-.5,h.x-P.x-.5),quiet=G.quiet}
  G.say('You step into the circle. Hold the steps for 8 beats.',C.PALE)
  return true
end
local moves={'raise','bow','raise','bow'}
local function dance(dt)
  local q,h=R.dance,G.hero
  q.t=q.t+dt
  if h.rollX or (h.roll or 0)>0 or h.swingT or h.casting or G.quiet<q.quiet-1 or h.moving and not q.step or h.shade then R.dance=nil G.say('You leave the circle.',C.PALE) return end
  -- He moves on the circle with a small step on each beat.
  q.a=q.a+dt*.42
  local x,y=P.x+.5+cos(q.a)*1.75,P.y+.5+sin(q.a)*1.75
  World.move(h,(x-h.x)*min(1,dt*6),(y-h.y)*min(1,dt*6),.26) h.z=World.z(h.x,h.y)
  if q.t>=q.n*BEAT then
    q.n=q.n+1
    if q.n>BEATS then
      R.dance=nil
      h.cheer=true
      C.set('danced',(C.flag 'danced' or 0)+1)
      h.boost={stat='luck',n=12,t=420} G.recalc()
      h.stam=h.maxStam
      if C.flag 'dance_day'~=C.today() then C.set('dance_day',C.today()) h.honour=h.honour+3 h.fame=h.fame+3 end
      G.say('The circle claps for you. +12 Luck until the lanterns go out.',C.GOLD) G.sound('triumph')
      return
    end
    local a=q.a+(q.n%2==0 and pi or 0)
    h.fx,h.fy=cos(a),sin(a)
    G.act(h,moves[q.n%4+1],BEAT,nil,{move=true})
    G.sound('greek_drum',P.drum,.5,1.4)
    G.burst(h.x,h.y,h.z+2,4,214,190,150,.8,{up=16,life=.4})
  end
end
-- The stalls and the people -------------------------------------------------------------------------
local tune=0
function R.watch(dt)
  local v=R.time()
  if v~=R.open then R.change(v) end
  if not v then return end
  if not near(46) then return end
  -- The night of the realm sends no foe here.
  G.nightT=max(G.nightT,6)
  for i=#G.mobs,1,-1 do
    local m=G.mobs[i]
    if m and (m.side=='foe' or m.side=='hunter') and not m.dead and not m.boss and not m.raid and (m.x-P.x)^2+(m.y-P.y)^2<R.CALM*R.CALM then
      if G.dist(m,G.hero)>9 and not (m.target and G.quiet<4) then C.remove(m)
      else m.target,m.wind,m.fear=nil,nil,max(m.fear or 0,1.2) C.once('light','The dark does not like the lanterns. It turns around.') end
    elseif m and m.npc and m.npc.on=='east_market' then
      local role=m.npc.role
      m.ai=5 m.wx=nil
      if role:sub(1,11)=='east_dancer' then
        -- They dance around the drum, all in one direction.
        local a=(G.time*.42+(tonumber(role:sub(12)) or 1)*pi/2)%(2*pi)
        m.eastA=a
        m.hold='dance'
      elseif role=='east_drummer' then m.hold='drum' G.face(m,P.x+.5,P.y+.5)
      elseif role=='east_cook' then m.hold=(m.pose or 0)<=0 and 'stir' or nil m.fx,m.fy=.7,.7
      else m.fx,m.fy=.7,.7 end
    end
  end
end
local function steps(dt)
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.eastA and not m.dead then
      m.eastA=m.eastA+dt*.42
      local x,y=P.x+.5+cos(m.eastA)*2.45,P.y+.5+sin(m.eastA)*2.45
      m.x,m.y=m.x+(x-m.x)*min(1,dt*3),m.y+(y-m.y)*min(1,dt*3) m.z=World.z(m.x,m.y)
      m.fx,m.fy=-cos(m.eastA),-sin(m.eastA)
    end
  end
  tune=tune-dt
  if tune<=0 then tune=1.6 if near(20) then G.sound('greek_drum',P.drum,.35,1.5) end end
end
function R.data(X,kit)
  local supply=kit.supply
  supply('skewer','Fish on a Stick','skewer',7,.3,{food=34,boost={'might',4},text='Hot, salty and gone in a moment.'})
  supply('rice_ball','Rice Ball','rice_ball',5,.3,{food=28,boost={'grace',4},text='It has a plum inside. Everybody warns you about the stone.'})
  supply('lantern_cake','Lantern Cake','lantern_cake',9,.3,{food=40,boost={'wit',5},text='It is round and warm, and it shines a little. Nobody asks why.'})
  supply('paper_lantern','Paper Lantern','paper_lantern',30,.2,{text='Light it. For some minutes, no night is dark for you.'})
  X.items.paper_lantern.use=function(_,h) h.lamp=max(h.lamp or 0,240) G.take('paper_lantern',1) G.act(h,'raise',1) G.sound('spell',h) G.say('You hang the lantern on your belt. It shines for some minutes.',C.GOLD) return true end
  local function mask(id,name,form,value,c,f,fixed,text) kit.armour(id,name,id,'head',value,3,.4,{form=form,hue=c,trim=f,named=true,fixed=fixed,text=text}) end
  mask('fox_mask','Fox Mask','foxmask',260,0xf6f0e4,0xd8402c,{luck=14,grace=5},'Who wears it hears one joke more than the others.')
  mask('oni_mask','Oni Mask','onimask',260,0xc83a2e,0xf0d060,{might=6,crit=5},'The horns are paper. The bad mood is real.')
  mask('frog_mask','Mask of the Brook','frogmask',260,0x6aa84e,0xe8b84a,{regen=2,flow=12},'Do not bow with it. The dish is only paint, but still.')
  local S=X.shops
  S.east_cook={sell={'skewer','rice_ball','lantern_cake','cooked_fish','berry_pie'},buy={'use','fish'}}
  S.east_farmer={sell={'cucumber','red_beans','berries','bread'},buy={'use','herb'}}
  S.east_lampman={sell={'paper_lantern','fox_mask','oni_mask','frog_mask','fabric','old_paper'},buy={'good','armor'}}
  S.east_stranger={sell={'rooster_whistle','red_beans','cucumber','strong_wine','moonbell','cure_potion','night_potion','treasure_map','sapphire','pearl'},buy={'good','herb','use','weapon','armor','jewel','map','ammo','tool','gem','fish','metal'}}
end
function R.game(g)
  G,World=g,C.World
  P=C.P.market
  R.P=P
  P.drum={x=P.x+.5,y=P.y+.5}
  G.gates.east_market=function() return R.time() end
  function G.marketOpen() return R.open end
  local slow=0
  G.on('update',function(dt)
    slow=slow-dt
    if slow<=0 then slow=.4 R.watch(.4) end
    if R.open and near(30) then steps(dt) end
    if R.dance then dance(dt) end
    local f=R.tail
    if f and (f.gone or f.dead or G.time>(f.eastGone or 0)) then if not f.gone and not f.dead then G.burst(f.x,f.y,f.z+10,10,255,190,110,1,sparks) C.remove(f) end R.tail=nil end
  end)
end
function R.deeds()
  local row={kind='east',label='Join the dance',name='The circle',run=function() R.join() end}
  local beat={kind='east',label='Beat the drum',name='The drum of the market',run=function()
    G.act(G.hero,'raise',.6) G.sound('greek_drum',P.drum) G.hero.gather=nil
    if not C.once('drummed','You beat the drum. Somewhere behind the hill, a goose answers.') then G.say(R.open and 'Little Bo looks at you. That was his beat.' or 'The drum sounds deep over the empty square.',C.PALE) end
  end}
  G.on('focus',function(h,offer)
    if h.shade or h.mount or R.dance then return end
    local d=sqrt((h.x-P.x-.5)^2+(h.y-P.y-.5)^2)
    if d>3.4 then return end
    if R.open then row.x,row.y=P.x+.5,P.y+.5 offer(C.front(h,row.x,row.y)>.4 and .3 or d,row.x,row.y,row) elseif d<1.9 then beat.x,beat.y=P.x+.5,P.y+.5 offer(max(.4,d-.8),beat.x,beat.y,beat) end
  end)
end
function R.fresh() forced=nil R.dance,R.tail,tune=nil,nil,0 R.open=false dress(false) local v=R.time() if v then R.open=true dress(true) end end
return R
