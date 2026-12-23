-- The hydra of the Lantern Mire.
--   Necks   Each blow meets the neck that is closest to the hero. A neck that loses its health falls off, and its stump swells and glows. After
--           5 seconds two heads grow from it. Fire on the stump closes it for ever. She has at most nine necks.
--   Fire    A blade that burns cuts and closes at the same time. A torch in the other hand, a spell of fire, burning ground and a pet with fire
--           close a stump too. Wick Fenn of Reedholm carries a torch and helps who asks him.
--   Gold    No blade bites the gold head. When all other necks are closed, the hero lures it under one of the two rocks and cuts the rope.
-- m.extra holds the state of all heads. It goes into the flags of the hero during the fight, so a save keeps the fight.
local Y={}
local floor,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local rnd=math.random
Y.START,Y.NECK=6,130         -- The necks at the start with the gold one, and the health of one neck.
Y.CLOSE=.09                 -- The part of her health that each closed neck takes.
Y.LAST=.2                    -- Her health does not fall below this part while the gold head lives.
Y.UNDER=1.75                 -- The distance between the rock and her gold neck at which the rock hits.
Y.WIND=16                    -- The seconds until a rock hangs again.
Y.HELP=5.5                   -- The seconds between two stumps that a helper closes.
function Y.game(G,C)
  local World,X,D=C.World,C.X,C.D
  local N,def=G.necks,X.creatures.hydra
  local q=C.places.hydra
  if not q then return end
  local GOLDHEAD
  local function gold(m) GOLDHEAD=GOLDHEAD or N.gold(m) return GOLDHEAD end
  -- Heads ----------------------------------------------------------------------------------------------
  -- Count the necks, without the gold one, that are not closed.
  function Y.open(m) local n=0 for i=1,9 do if i~=gold(m) then local s=N.state(m,i) if s=='awake' or s=='small' or s=='asleep' or s=='stump' then n=n+1 end end end return n end
  function Y.live(m) local n=0 for i=1,9 do local s=N.state(m,i) if s=='awake' or s=='small' or s=='asleep' then n=n+1 end end return n end
  local function keep(m) if m.spawner then C.set('hydra_e',m.extra) C.set('hydra_hp',floor(m.hp)) C.set('hydra_on',true) end end
  local function forget() C.set('hydra_e',nil) C.set('hydra_hp',nil) C.set('hydra_on',nil) end
  Y.keep,Y.forget=keep,forget
  function Y.burn(m,i)
    if not N.burn(m,i) then return false end
    m.closed=(m.closed or 0)+1
    local x,y,z=N.middle(m,i)
    G.sound('root_sear',m) G.burst(x,y,z,14,90,80,90,1,{up=40,life=1.3})
    m.hp=max(m.max*Y.LAST,m.hp-m.max*Y.CLOSE)
    C.word(m,'Closed',C.GOOD,x,y,z-4)
    if Y.open(m)==0 then
      m.hp=min(m.hp,m.max*Y.LAST)
      G.say('Only the gold head is left, and no blade bites it. Lure it under a rock, and cut the rope.',C.GOLD) G.voice(m,'call',1.1,true) G.shake=min(1,G.shake+.4)
      G.act(m,'roar',1.4)
    end
    keep(m)
    return true
  end
  -- The stump that is closest to a place, and its distance.
  -- A stump is close when its wound or the place of its old head is close.
  function Y.stump(m,x,y)
    local best,far
    for i=1,9 do
      if N.state(m,i)=='stump' then
        local a,b=N.middle(m,i)
        local c,d=N.place(m,i)
        local l=min((a-x)^2+(b-y)^2,(c-x)^2+(d-y)^2)
        if not far or l<far then best,far=i,l end
      end
    end
    return best,far and sqrt(far)
  end
  function Y.cut(m,i,hot)
    if not N.cut(m,i) then return false end
    m.neckHP[i]=nil
    G.sound('root_cut',m) G.shake=min(1,G.shake+.25) G.voice(m,'hurt',.9,true)
    if hot then Y.burn(m,i) else
      local x,y,z=N.middle(m,i)
      -- The word Closed can follow at once, and it has its place below this one.
      C.word(m,'A neck falls','ffb46a',x,y,z+24)
      C.once('t_neck','The stump swells and glows. In 5 seconds two heads grow. Bring fire to it.')
    end
    keep(m)
    return true
  end
  -- Blows --------------------------------------------------------------------------------------------------
  def.harm=function(m,amount,source,o)
    if o.root==true then return amount end
    m.neckHP=m.neckHP or {}
    local least=max(0,m.hp-m.max*Y.LAST)
    if m.hold=='sleep' and source then Y.wake(m) amount=amount*1.5 end
    if not source then return min(amount*.5,least) end
    local x,y=source.x+(source.fx or 0)*.8,source.y+(source.fy or 0)*.8
    local hot=C.hot(source,o) or source.pet and (source.def.fire or 0)>0
    -- Fire goes to a stump first, when one is close.
    if hot then
      local i,d=Y.stump(m,x,y)
      if i and d<3.4 then Y.burn(m,i) return min(amount*.4,max(0,m.hp-m.max*Y.LAST)) end
    end
    local i=N.near(m,x,y,'awake',gold(m)) or N.near(m,x,y,'small',gold(m)) or N.near(m,x,y,'asleep',gold(m))
    if i then
      m.neckHP[i]=(m.neckHP[i] or Y.NECK)-amount
      local a,b,z=N.middle(m,i)
      G.burst(a,b,z,4,170,40,44,1.4)
      if m.neckHP[i]<=0 then Y.cut(m,i,hot) end
      return min(amount*.32,max(0,m.hp-m.max*Y.LAST)),a,b
    end
    if source==G.hero then
      local k=Y.stump(m,x,y)
      if k then if (m.toldT or 0)<G.time then m.toldT=G.time+3 local a,b,z=N.middle(m,k) C.word(m,'The stumps need fire','ffb46a',a,b,z+12) end
      elseif (m.toldT or 0)<G.time then m.toldT=G.time+2.5 local a,b,z=N.middle(m,gold(m)) C.word(m,'Gold',C.GOLD,a,b,z+4) G.sound('root_gold',m) end
    end
    return min(amount*.1,least)
  end
  -- The rocks -------------------------------------------------------------------------------------------------
  -- state: up hangs, drop falls, down lies on the ground, wind goes up again. t is the time in this state.
  local rocks={}
  Y.rocks=rocks
  for i,r in ipairs(q.rocks) do rocks[i]={x=r.x,y=r.y,px=r.post[1]+.5,py=r.post[2]+.5,tx=r.post[1],ty=r.post[2],state='up',t=0,z=0} end
  Y.HIGH,Y.FALL=62,.42
  local function post(r,name) World.set(r.tx,r.ty,name) G.focusT=0 end
  function Y.drop(r)
    if r.state~='up' then G.say('The rock is not up yet.','c8d8e8') return false end
    r.state,r.t='drop',0 post(r,'rope_loose')
    G.sound('root_rope',{x=r.px,y=r.py}) G.burst(r.px,r.py,World.z(r.px,r.py)+22,10,220,190,130,1.6)
    return true
  end
  -- The distance from a rock to the gold neck: the line from the body to the place of the head.
  function Y.under(m,r)
    local x,y=N.place(m,gold(m))
    local dx,dy=x-m.x,y-m.y
    local u=max(.35,min(1,((r.x-m.x)*dx+(r.y-m.y)*dy)/max(.01,dx*dx+dy*dy)))
    return sqrt((m.x+dx*u-r.x)^2+(m.y+dy*u-r.y)^2)
  end
  local function land(r)
    G.sound('root_rock',r) G.shake=1
    for i=0,2 do G.burst(r.x,r.y,World.z(r.x,r.y)+4+i*8,16,160,150,150,3) end
    local h=G.hero
    if not h.shade and not G.aloft(h) and (h.x-r.x)^2+(h.y-r.y)^2<1.9 then G.hurt(h,h.max*.3,r,{pure=true}) G.shove(h,h.x-r.x,h.y-r.y,2) end
    for i=#G.mobs,1,-1 do
      local m=G.mobs[i]
      if m and not m.dead and m.mob=='hydra' and Y.under(m,r)<Y.UNDER then
        if Y.open(m)==0 then
          C.set('rock',true)
          G.word(m,'The gold head falls',C.GOLD)
          G.hurt(m,m.hp+1,h,{pure=true,root=true,crit=true})
        else
          G.stopDeed(m) m.wind=nil
          m.stun=max(m.stun or 0,3.6)
          G.hurt(m,min(130,max(1,m.hp-m.max*Y.LAST)),h,{pure=true,root=true})
          G.word(m,'She staggers',C.GOLD) G.voice(m,'hurt',1.1,true)
          C.once('t_rock','The rock stuns her, but the other necks hold her up. Close them all first.')
          keep(m)
        end
      elseif m and not m.dead and m.side=='foe' and (m.x-r.x)^2+(m.y-r.y)^2<2.6 then G.hurt(m,120,h,{pure=true}) end
    end
  end
  local function rockStep(dt)
    for i=1,#rocks do
      local r=rocks[i]
      r.t=r.t+dt
      if r.state=='drop' then
        r.z=Y.HIGH*(1-min(1,r.t/Y.FALL)^2)
        if r.t>=Y.FALL then r.state,r.t,r.z='down',0,0 land(r) end
      elseif r.state=='down' then r.z=0 if r.t>=Y.WIND*.6 then r.state,r.t='wind',0 G.sound('root_rope',r,.5) end
      elseif r.state=='wind' then r.z=Y.HIGH*min(1,r.t/(Y.WIND*.4)) if r.t>=Y.WIND*.4 then r.state,r.t='up',0 post(r,'rope_post') end
      else r.z=Y.HIGH end
    end
  end
  G.on('swing',function() local h=G.hero for _,r in ipairs(rocks) do if r.state=='up' and (r.px-h.x-h.fx*.8)^2+(r.py-h.y-h.fy*.8)^2<1.5 then Y.drop(r) end end end)
  G.on('fire',function(x,y,rad) for _,r in ipairs(rocks) do if r.state=='up' and (r.px-x)^2+(r.py-y)^2<(rad+.4)^2 then Y.drop(r) end end end)
  -- The fight ----------------------------------------------------------------------------------------------------
  function Y.wake(m)
    if m.hold~='sleep' then return end
    N.wake(m)
    m.hold=nil
    m.target,m.alert,m.met=G.hero,9,true
    G.voice(m,'call',1,true) G.shake=min(1,G.shake+.5)
    G.face(m,G.hero.x,G.hero.y)
    G.say(C.flag 'hydra' and 'The hydra lifts her heads. She knows you.' or 'The hill of reeds lifts six heads and looks at you with all of them.','c8f06a')
  end
  local function rest(m)
    m.hold='sleep' m.target,m.wind=nil,nil
    N.start(m,Y.START)
    m.hp,m.neckHP,m.closed=m.max,{},0
    forget()
  end
  Y.rest=rest
  -- The fire that runs from the mouth of a pet to a stump. t is the time that is left, and p is the pet.
  local jet,SPARK={t=0},{up=14,life=.45}
  local function breathe(dt)
    jet.t=jet.t-dt
    local p=jet.p
    local x,y,z=p.x+p.fx*(.5+(p.r or .3)),p.y+p.fy*(.5+(p.r or .3)),(p.z or 0)+(p.air or 0)+14+(p.tall or 20)*.4
    for _=1,3 do
      local u=rnd()
      G.burst(x+(jet.x-x)*u,y+(jet.y-y)*u,z+(jet.z-z)*u,1,255,120+rnd(110),50,.5+u,SPARK)
    end
    if jet.t<=0 then jet.p=nil end
  end
  local saveT=0
  def.update=function(m,dt)
    local h=G.hero
    m.neckHP=m.neckHP or {}
    local home=m.spawner and (m.x-q.x)^2+(m.y-q.y)^2<26^2
    m.secret=m.hold=='sleep' or nil
    if m.hold=='sleep' then
      m.target=nil
      local d=sqrt((h.x-m.x)^2+(h.y-m.y)^2)
      if C.here(m) and not h.boat and d<(h.sneak and 4 or 7.6) then Y.wake(m) end
      return true
    end
    if home then
      local gone=not C.here(m) or (h.x-q.x)^2+(h.y-q.y)^2>19^2 or h.boat
      if gone then
        m.goneT=(m.goneT or 0)+dt
        if m.goneT>5 then
          m.target=nil
          local dx,dy=m.hx-m.x,m.hy-m.y
          if dx*dx+dy*dy<1 or m.goneT>20 then m.goneT=nil rest(m) return true end
          C.kit.walk(m,dx,dy,def.speed*1.4,dt)
          return true
        end
      else m.goneT=nil m.target,m.alert=h,6 end
      saveT=saveT-dt if saveT<=0 then saveT=1 keep(m) end
    end
    -- More heads bite more often.
    m.cool=max(0,(m.cool or 0)-dt*max(0,Y.live(m)-4)*.13)
    -- A pet that breathes fire closes a stump beside it.
    m.petT=(m.petT or 2)-dt
    if m.petT<=0 then
      m.petT=.5
      local p=C.firePet()
      if p then
        local i=Y.stump(m,p.x,p.y)
        local x,y,z if i then x,y,z=N.middle(m,i) end
        if i and (x-p.x)^2+(y-p.y)^2<9 then
          G.face(p,x,y) G.act(p,'breath',.9,.25)
          jet.t,jet.p,jet.x,jet.y,jet.z=.7,p,x,y,z
          G.sound('root_flare',p,.7)
          Y.burn(m,i) m.petT=Y.HELP
        end
      end
    end
    -- Only the gold head is left: she no longer turns away from the hero, and she goes after him under the rock.
    return false
  end
  -- Wick Fenn ------------------------------------------------------------------------------------------------------
  local wick={}
  Y.wick=wick
  local wdef=X.creatures.torch_bearer
  wdef.harm=function(m,amount,source)
    if m.downT then return 0 end
    if amount>=m.hp-1 then
      m.downT=9 m.hp=max(1,m.hp-amount) m.hold='kneel' m.target,m.wind=nil,nil
      G.speak(m,'I need a breath.')
      return 0
    end
    return amount
  end
  local function hydra() for i=1,#G.mobs do local m=G.mobs[i] if m.mob=='hydra' and not m.dead then return m end end end
  Y.find=hydra
  local function walkTo(m,x,y,near,speed,dt)
    local dx,dy=x-m.x,y-m.y
    local d=sqrt(dx*dx+dy*dy)
    if d<=near then return true end
    C.kit.walk(m,dx,dy,min(speed,d/dt),dt)
  end
  local lines={'Cut it. I burn it.','Five seconds. I count them.','My mother told me to stay in the boat.','Leave the gold one. The rock is for that one.','Behind you.'}
  wdef.update=function(m,dt)
    local h=G.hero
    m.target,m.wind=nil,nil
    if m.downT then
      m.downT=m.downT-dt
      if m.downT<=0 then m.downT,m.hold=nil,nil m.hp=m.max G.speak(m,'Up again. Where is it?') end
      return true
    end
    m.hp=min(m.max,m.hp+6*dt)
    if m.sayT then m.sayT=m.sayT-dt if m.sayT<=0 then m.sayT=nil G.speak(m,'It was one. In the end, it was only one.') G.act(m,'cheer',2) end end
    local b=hydra()
    m.waitT=max(0,(m.waitT or 0)-dt)
    if m.burnAt then
      m.burnAt=m.burnAt-dt
      if m.burnAt<=0 then
        m.burnAt=nil
        if b then
          -- He burns the stump that he chose, and another one when that one has new heads.
          local i=N.state(b,m.burnI)=='stump' and m.burnI or Y.stump(b,m.x,m.y)
          if i then Y.burn(b,i) m.waitT=Y.HELP if rnd()<.4 then G.speak(m,lines[rnd(#lines)]) end end
        end
      end
      return true
    end
    if not wick.with then
      -- He waits beside his fire until the hero asks him.
      if walkTo(m,q.wait[1],q.wait[2],.4,2.6,dt) and (m.x-h.x)^2+(m.y-h.y)^2<30 then G.face(m,h.x,h.y) end
      return true
    end
    if b and b.hold~='sleep' and World.together(b.x,b.y,m.x,m.y) and (b.x-m.x)^2+(b.y-m.y)^2<16^2 then
      local i=m.waitT<=0 and Y.stump(b,m.x,m.y)
      if i then
        local x,y=N.middle(b,i)
        if walkTo(m,x,y,2.1,def.speed+2.4,dt) then G.face(m,x,y) G.act(m,'heavy',.9,.55) m.burnAt,m.burnI=.55,i end
        return true
      end
      -- Between two stumps he stays behind the hero, away from the mouths.
      local dx,dy=m.x-b.x,m.y-b.y
      local d=max(.1,sqrt(dx*dx+dy*dy))
      if d<5.4 then C.kit.walk(m,dx,dy,3.6,dt) elseif d>7.5 then C.kit.walk(m,-dx,-dy,3.6,dt) else G.face(m,b.x,b.y) end
      return true
    end
    if (h.x-q.x)^2+(h.y-q.y)^2>32^2 then wick.with=nil return true end
    walkTo(m,h.x,h.y,2.4,5,dt)
    return true
  end
  local talk={kind='root_wick',label='Talk'}
  G.on('focus',function(h,offer)
    local m=wick.m
    if not m or m.dead or m.gone or m.downT or h.shade or h.boat then return end
    local d=sqrt((m.x-h.x)^2+(m.y-h.y)^2)
    if d<2.4 then talk.x,talk.y,talk.mob=m.x,m.y,m offer(d,m.x,m.y,talk) end
  end)
  function Y.talk()
    local m=wick.m
    if not m then return end
    G.face(m,G.hero.x,G.hero.y)
    if not G.bossReady 'hydra' then G.open('say',{who=m.name,text={'It is quiet here now. I listen to it for a while.'}}) return end
    if wick.with then G.open('say',{who=m.name,text={'I stay close to you. You cut, I burn.'},yes='Wait here',ask=function() wick.with=nil end}) return end
    local text=C.flag 'wick' and {'She is back. Reeds, heads and all. Do we go?'} or
      {'Do not go past the last tussock with a sword alone. My brother did.','He cut one head off. Then there were two. He was proud of that for five seconds.','A stump that burns stays a stump. I have a torch, and I am quick. I am not brave, so you go first.','And leave the gold head. Our grandfathers hung two rocks above her bed for that one. Stand behind a rock, let her look at you, and cut the rope.'}
    G.open('say',{who=m.name,text=text,yes='Come with me',ask=function() wick.with=true C.set('wick',true) G.say('Wick Fenn comes with you. He closes a stump each few seconds.',C.GOLD) end})
  end
  local lookT=0
  local function campfire(dt)
    lookT=lookT-dt
    if lookT>0 then return end
    lookT=.8
    local h=G.hero
    local d=(h.x-q.wait[1])^2+(h.y-q.wait[2])^2
    local m=wick.m
    if m and (m.dead or m.gone) then m,wick.m=nil,nil end
    local near=h.y<D.LAND and d<34^2
    if near and not m then
      m=G.spawn('torch_bearer',q.wait[1],q.wait[2],{side='ally',peace=true,fighter=true})
      m.hx,m.hy=q.wait[1],q.wait[2]
      wick.m=m
    elseif m and not near and (h.y>=D.LAND or (m.x-h.x)^2+(m.y-h.y)^2>34^2) then
      G.drop(m) for i=#G.mobs,1,-1 do if G.mobs[i]==m then table.remove(G.mobs,i) end end
      wick.m,wick.with=nil,nil
    end
  end
  -- Moments ------------------------------------------------------------------------------------------------------------
  G.on('spawn',function(m)
    if m.mob~='hydra' then return end
    m.neckHP={}
    local e,hp=C.flag 'hydra_e',C.flag 'hydra_hp'
    if m.spawner and C.flag 'hydra_on' and type(e)=='number' and type(hp)=='number' and e==e and e>=0 and e<3^9*8^9 and hp>0 then
      -- A save in the fight: each head has the state that it had.
      N.start(m,Y.START)
      m.extra,m.hp=floor(e),min(m.max,max(1,hp))
      if N.state(m,gold(m))~='awake' then N.set(m,gold(m),'awake') end
      m.target,m.alert,m.met=G.hero,9,true
    else N.start(m,Y.START) if m.spawner then m.hold='sleep' end end
  end)
  G.on('fire',function(x,y,r) local m=hydra() if m and m.hold~='sleep' then for i=1,9 do if N.state(m,i)=='stump' then local a,b=N.middle(m,i) if (a-x)^2+(b-y)^2<(r+1.1)^2 then Y.burn(m,i) end end end end end)
  -- The stumps swell also during a blow, so 5 seconds stay 5 seconds. Only a rock on her back stops them.
  G.on('update',function(dt) local b=hydra() if b and (b.stun or 0)<=0 then N.update(b,dt) end end)
  G.on('update',function(dt)
    local h=G.hero
    if h.y>=D.LAND or (h.x-q.x)^2+(h.y-q.y)^2>60^2 then if wick.m then campfire(1) end return end
    rockStep(dt) campfire(dt)
    if jet.p then breathe(dt) end
    for i=#G.shots,1,-1 do
      local s=G.shots[i]
      for _,r in ipairs(rocks) do if s.friend and r.state=='up' and (s.x-r.px)^2+(s.y-r.py)^2<.6 then Y.drop(r) table.remove(G.shots,i) break end end
    end
  end)
  G.on('kill',function(m,_,mine)
    if m.mob~='hydra' then return end
    forget() wick.with=nil
    if mine then
      C.set('hydra',true)
      G.say('The mire is still. For the first time in years, you hear frogs.','c8f06a')
      if wick.m and not wick.m.dead then wick.m.sayT=2.4 end
    end
  end)
  local function fresh() jet.p=nil wick.m,wick.with,GOLDHEAD=nil,nil,GOLDHEAD for _,r in ipairs(rocks) do r.state,r.t,r.z='up',0,Y.HIGH post(r,'rope_post') end end
  G.on('new',fresh) G.on('load',fresh)
end
return Y
