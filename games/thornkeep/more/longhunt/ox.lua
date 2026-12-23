-- The thunder ox and the drum of its hide.
-- The ox lives in the sea. In heavy rain it swims to the storm coast, climbs out and jumps on its one leg. Each landing sends rings over the
-- ground, from the inner one to the outer one. The hero rolls through them, or he stands where a ring has passed. After three leaps the ox
-- stands still for a moment, and then a blow does more. When the rain ends, it goes back into the sea.
-- places.longhunt.shore holds its landing places: x,y on the land and sx,sy in the water.
local V={}
local sin,cos,pi,max,min,abs,sqrt,atan2=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.atan2
local rnd=math.random
local C=require 'more.longhunt.core'
V.id,V.region='thunder_ox','Gull Shore'
V.SOFT=1.6                    -- The factor for a blow while the ox gets its breath back.
V.FAR,V.STUN,V.WAIT=5.5,2.4,45  -- The drum: how far it goes, how long a foe is stunned, and the seconds until the skin is tight again.
V.rings={{0,1.7,.85},{1.7,3.3,1.15},{3.3,4.9,1.45},{4.9,6.5,1.75}}
local G
local function mean(m) return (m.def.lo+m.def.hi)/2 end
local function dist(a,b) return sqrt((a.x-b.x)^2+(a.y-b.y)^2) end
function V.creatures(X,kit)
  local function rings(m)
    for i=2,#V.rings do
      local q=V.rings[i]
      local z=G.mark('ring',m.x,m.y,{r=q[2],r0=q[1],time=q[3]-.35,dmg=mean(m)*1.25,source=m,kind='storm',hit={stun=.3,push=.6}})
      z.heavy=true
    end
    m.leaps=(m.leaps or 0)+1
    if G.weather then G.flash=max(G.flash or 0,.12) end
    if m.leaps>=3 then m.leaps=0 m.tired=G.time+3.4 m.root=max(m.root or 0,3.2) G.word(m,'Out of breath','9ae05a') C.once('t_ox','After three leaps the ox gets its breath back. Strike then.') end
  end
  kit.mob('thunder_ox','The Thunder Ox',900,22,35,14,3.4,1.5,2.8,13,420,'foe',{size=5,body=.7,tall=70,shock=true,force=false,light={255,210,90,60},voice='ox',pitch=.55,xp=480,gear=1,gifts=2,great=true,
    boss={days=5,title='One Leg and the Whole Storm',again='The Thunder Ox',away='The sea is quiet. The ox comes again with a heavy rain, but not before %s of play.'},
    phases={.6,.3,words={[2]='Lightning runs over the hide of the ox.',[3]='The ox stamps, and the sky answers.'}},drops={{'thunder_hide',1,1},{'meat',5,8},{'sapphire',1,2}},deeds={
    {id='leap',act='slam',opens=2,form='circle',from='target',track=true,r=1.7,leap=72,kind='slam',time=1.45,rest=.95,wait=4,near=1.2,far=9,dmg=1.8,push=1.6,throw=true,sound='lh_hoof',land=rings},
    {id='charge',act='charge',form='line',r=8,half=.9,charge=10,time=1.2,rest=1.2,wait=9,near=3,far=9,dmg=1.7,push=2,throw=true,sound='growl'},
    {id='spark',act='spark',phase=2,opens=3,form='circle',from='target',r=1.3,n=4,spread=2.6,each=.2,kind='storm',time=1.25,rest=.9,wait=9,near=1,far=10,dmg=1.2},
    {id='horns',act='heavy',form='cone',r=3.4,half=.8,time=1.15,rest=.8,wait=5,far=3,dmg=1.6,push=1.8}}})
  local c=X.creatures.thunder_ox
  -- In the water it swims. The movement starts again when it ends.
  local function paddle(m,dt)
    m.swimT=(m.swimT or 0)-dt
    if C.World.clear(m.x,m.y,.2) then if m.poseId=='swim' then m.pose,m.poseT,m.poseId,m.swimT=nil,nil,nil,0 end return end
    if m.swimT<=0 then m.swimT=1 G.act(m,'swim',1.05,nil,{move=true}) end
  end
  -- It crosses the line between the water and the land, where a walk or a boat stops.
  local function wade(m,dx,dy,speed,dt)
    local l=sqrt(dx*dx+dy*dy)
    if l<.01 then return end
    dx,dy=dx/l,dy/l
    m.x,m.y,m.fx,m.fy,m.moving=m.x+dx*speed*dt,m.y+dy*speed*dt,dx,dy,.12
    m.z=C.World.z(m.x,m.y)
    -- The game puts a body without room back. A thin body stays out of that check.
    m.boat=not C.World.clear(m.x,m.y,.2) m.r=.18
  end
  function c.harm(m,n) return (m.tired or 0)>G.time and n*V.SOFT or n end
  function c.update(m,dt)
    if m.trial then return end
    if m.landing then
      -- The way from the water to the land. The hero sees the lamp of its horn first.
      local dx,dy=m.landing[1]-m.x,m.landing[2]-m.y
      local d=sqrt(dx*dx+dy*dy)
      m.secret=true
      m.landT=(m.landT or 0)+dt
      -- On firm ground it stops in front of the hero, and it does not walk past him.
      if d<.5 or m.landT>16 or dist(m,G.hero)<3 and C.World.clear(m.x,m.y,m.def.body or .34) then
        m.landing,m.secret,m.boat,m.r=nil,nil,nil,m.def.body or .34 m.x,m.y=G.place(m.x,m.y,m.r) m.hx,m.hy=m.x,m.y m.target,m.alert=G.hero,9
        G.act(m,'roar',1.2) G.voice(m,'call',1.2,true) G.sound('thunder',m) G.flash=max(G.flash or 0,.3)
        G.say('A one-legged ox climbs out of the sea, and the thunder comes with it.',C.HUNT)
        return true
      end
      paddle(m,dt)
      wade(m,dx,dy,3.2,dt)
      return true
    end
    if m.goes then
      local dx,dy=m.goes[1]-m.x,m.goes[2]-m.y
      m.target=nil m.goneT=(m.goneT or 0)+dt
      paddle(m,dt)
      if dx*dx+dy*dy<1 or m.goneT>20 then G.sound('splash',m) G.drop(m) m.dead=true V.beast=nil return true end
      -- On the land it goes around the trees. Near the water, and when nothing else helps, it goes straight.
      if dx*dx+dy*dy<36 or m.goneT>8 or not C.World.clear(m.x,m.y,.2) then wade(m,dx,dy,3.8,dt) else C.kit.walk(m,dx,dy,3.8,dt) end
      return true
    end
  end
end
function V.items(X,kit)
  kit.supply('thunder_hide','Thunder Hide','thunder_hide',420,3,{kind='good',text='Blue hide with small lightning in it. Pull it over a ring of wood, and you have a drum that a whole valley hears.'})
  kit.add('thunder_drum','Thunder Drum','thunder_drum','tool',1600,3,{named=true,text='Beat it, and each foe near you stands still. In heavy rain it carries further. A great foe only stumbles.',use=function() return V.beat() end})
  kit.make('thunder_drum',1,'bench','carpentry',30,{{'thunder_hide',1},{'board',4},{'hide',2}})
end
function V.game(g,kit,P)
  G=g
  local World=require 'world'
  function V.storm() local w=G.weather return w and w.show=='rain' and (w.power or 0)>1.25 end
  -- Beat the drum. Bosses only slow down.
  function V.beat()
    local h=G.hero
    if (h.drumT or 0)>G.time then G.say('The skin of the drum still trembles. Wait a moment.',C.BAD) G.sound('deny') return false end
    if h.hp<=0 or h.shade or h.rollX or h.casting then return false end
    h.drumT=G.time+V.WAIT
    local far=V.storm() and V.FAR*1.4 or V.FAR
    G.act(h,'cheer',.7) G.sound('lh_drum',h) G.shake=min(1,G.shake+.5)
    G.mark('ring',h.x,h.y,{r=far,r0=.4,time=.25,dmg=0,source=h,kind='storm',hit={stun=0,push=0},fn=function()
      local n=0
      for i=1,#G.mobs do
        local m=G.mobs[i]
        if not m.dead and G.hostile(m,h) and not m.under and dist(m,h)<=far+(m.def.body or 0) and World.sight(h.x,h.y,m.x,m.y) then
          n=n+1
          if m.boss or m.def.lord or (m.def.size or 2)>4 then m.slow=max(m.slow or 0,3) G.word(m,'Slow','a8c8ff')
          else m.stun=max(m.stun or 0,V.STUN) G.word(m,'Stun','65faff') end
        end
      end
      if n==0 then G.say('The drum rolls over the land, and nobody is there to hear it.') end
    end})
    if G.noise then G.noise(h.x,h.y,14,'drum') end
    return true
  end
  -- The coast: one landing place near the hero in each heavy rain.
  local lookT=0
  G.on('update',function(dt)
    lookT=lookT-dt
    if lookT>0 then return end
    lookT=1.5
    local h=G.hero
    local m=V.beast
    if m and (m.dead or m.gone) then V.beast=nil m=nil end
    if m then
      if not V.storm() and not m.landing and not m.goes and not (m.target and dist(m,h)<9) then
        m.goes=m.sea G.say('The rain gets thin. The ox looks at the sea.',C.HUNT)
      end
      return
    end
    if not V.storm() or h.y>=C.D.LAND or h.wings or h.shade or not G.bossReady(V.id) then V.wait=nil return end
    for _,q in ipairs(C.places.shore or {}) do
      local d=(q.x-h.x)^2+(q.y-h.y)^2
      if d<20^2 and d>4^2 then
        -- The sea needs some seconds before it gives the ox away.
        V.wait=(V.wait or 0)+1.5
        if V.wait==1.5 then G.say('Far out in the rain, something jumps from wave to wave.',C.HUNT) G.sound('lh_hoof',{x=q.sx,y=q.sy}) end
        if V.wait>=6 then
          V.wait=nil
          m=G.spawn(V.id,q.x,q.y,{landing={q.x,q.y},sea={q.sx,q.sy},secret=true})
          -- It starts in the water. G.spawn puts each body on firm ground.
          m.boat,m.x,m.y=true,q.sx,q.sy m.z=World.z(m.x,m.y)
          V.beast=m
        end
        return
      end
    end
    V.wait=nil
  end)
  for _,name in ipairs{'reset','new','load'} do G.on(name,function() V.beast,V.wait=nil,nil end) end
  G.on('load',function(h) h.drumT=nil end)
end
return V
